import Combine
import CoreLocation
import MapKit
import Foundation

@MainActor
final class NavigationViewModel: NSObject, ObservableObject {
    @Published var destinationQuery = ""
    @Published private(set) var searchResults: [MKMapItem] = []
    @Published private(set) var selectedDestination: MKMapItem?
    @Published private(set) var route: MKRoute?
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var statusMessage = "Nhập điểm đến để tìm đường."
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSearching = false
    @Published private(set) var isCalculatingRoute = false
    @Published private(set) var isNavigating = false
    @Published private(set) var currentInstruction = ""
    @Published private(set) var distanceToNextTurn: CLLocationDistance = 0
    @Published private(set) var navigationUpdateID = 0
    @Published private(set) var navigationInstructionID = 0
    @Published private(set) var navigationFinishedID = 0

    private let locationManager = CLLocationManager()
    private var currentStepIndex = 0
    private var lastSentDistanceBucket: Int?
    private var lastSentCueStage: Int?
    private var offRouteSamples = 0
    private var isRecalculatingRoute = false

    private var navigableSteps: [MKRoute.Step] {
        route?.steps.filter {
            !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.polyline.pointCount > 0
        } ?? []
    }

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5
        locationManager.activityType = .automotiveNavigation
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    func requestLocationAccess() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            locationManager.requestLocation()
        case .authorizedAlways:
            configureBackgroundLocationUpdates()
            locationManager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Quyền vị trí bị từ chối. Hãy bật quyền Vị trí và chọn Luôn luôn trong Cài đặt iPhone."
        @unknown default:
            break
        }
    }

    private func configureBackgroundLocationUpdates() {
        let hasAlwaysAccess = locationManager.authorizationStatus == .authorizedAlways
        locationManager.allowsBackgroundLocationUpdates = hasAlwaysAccess
        locationManager.showsBackgroundLocationIndicator = hasAlwaysAccess
    }

    private func stopNavigationLocationUpdates() {
        locationManager.stopUpdatingLocation()
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.showsBackgroundLocationIndicator = false
    }

    func searchDestination() async {
        let query = destinationQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            errorMessage = "Hãy nhập tên địa điểm hoặc địa chỉ."
            return
        }
        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        if let currentLocation {
            request.region = MKCoordinateRegion(
                center: currentLocation.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)
            )
        }
        do {
            let response = try await MKLocalSearch(request: request).start()
            searchResults = response.mapItems
            statusMessage = response.mapItems.isEmpty ? "Không tìm thấy địa điểm phù hợp." : "Chọn điểm đến trong danh sách kết quả."
        } catch {
            errorMessage = "Tìm địa điểm thất bại: \(error.localizedDescription)"
        }
    }

    func calculateRoute(to destination: MKMapItem) async {
        guard let currentLocation else {
            selectedDestination = destination
            errorMessage = "Cần cấp quyền vị trí và chờ iPhone xác định vị trí hiện tại trước khi tính tuyến đường."
            requestLocationAccess()
            return
        }
        selectedDestination = destination
        isCalculatingRoute = true
        errorMessage = nil
        defer { isCalculatingRoute = false }

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: currentLocation.coordinate))
        request.destination = destination
        request.transportType = .automobile
        do {
            let response = try await MKDirections(request: request).calculate()
            route = response.routes.first
            guard route != nil else {
                statusMessage = "Không tìm thấy tuyến đường phù hợp."
                return
            }
            startNavigation()
        } catch {
            errorMessage = "Tính tuyến đường thất bại: \(error.localizedDescription)"
        }
    }

    func startLocationUpdates() {
        locationManager.startUpdatingLocation()
    }

    private func startNavigation() {
        currentStepIndex = 0
        lastSentDistanceBucket = nil
        lastSentCueStage = nil
        offRouteSamples = 0
        currentInstruction = ""
        isNavigating = true
        statusMessage = "Đang theo dõi hành trình. Chỉ dẫn sẽ tự cập nhật khi đến gần điểm rẽ."
        if locationManager.authorizationStatus == .authorizedWhenInUse {
            locationManager.requestAlwaysAuthorization()
        }
        configureBackgroundLocationUpdates()
        locationManager.startUpdatingLocation()
        if let currentLocation { updateNavigation(at: currentLocation, forceSend: true) }
    }

    func clearRoute() {
        stopNavigationLocationUpdates()
        isNavigating = false
        route = nil
        selectedDestination = nil
        searchResults = []
        currentInstruction = ""
        distanceToNextTurn = 0
        lastSentDistanceBucket = nil
        lastSentCueStage = nil
        offRouteSamples = 0
        navigationFinishedID += 1
        statusMessage = "Đã xóa hành trình."
    }

    private func updateNavigation(at location: CLLocation, forceSend: Bool = false) {
        guard isNavigating, let destination = selectedDestination else { return }
        let destinationDistance = location.distance(from: CLLocation(
            latitude: destination.placemark.coordinate.latitude,
            longitude: destination.placemark.coordinate.longitude
        ))
        if destinationDistance <= 30 {
            isNavigating = false
            stopNavigationLocationUpdates()
            statusMessage = "Đã đến điểm đến."
            currentInstruction = "Đã đến \(destination.name ?? "điểm đến")."
            navigationFinishedID += 1
            return
        }

        if !isRecalculatingRoute, let route {
            let offRouteThreshold = max(80, location.horizontalAccuracy * 1.5)
            if distance(from: location, to: route.polyline) > offRouteThreshold {
                offRouteSamples += 1
                if offRouteSamples >= 3 {
                    recalculateRoute(from: location)
                    return
                }
            } else {
                offRouteSamples = 0
            }
        }

        let steps = navigableSteps
        guard !steps.isEmpty else {
            statusMessage = "Tuyến đường không có dữ liệu chỉ dẫn rẽ."
            return
        }

        var advanced = false
        while currentStepIndex < steps.count - 1 {
            guard let end = endpoint(of: steps[currentStepIndex]) else {
                currentStepIndex += 1
                advanced = true
                continue
            }
            let endDistance = location.distance(from: end)
            let currentLineDistance = distance(from: location, to: steps[currentStepIndex].polyline)
            let nextLineDistance = distance(from: location, to: steps[currentStepIndex + 1].polyline)
            let transitionRadius = max(35, location.horizontalAccuracy)
            let passedTurn = nextLineDistance <= transitionRadius && nextLineDistance + 10 < currentLineDistance
            guard endDistance <= max(25, location.horizontalAccuracy * 0.7) || passedTurn else { break }
            currentStepIndex += 1
            advanced = true
        }

        guard let step = steps[safe: currentStepIndex],
              let end = endpoint(of: step) else { return }
        let distance = location.distance(from: end)
        distanceToNextTurn = distance
        let bucket = Int(distance / 25)
        guard forceSend || advanced || bucket != lastSentDistanceBucket else { return }

        lastSentDistanceBucket = bucket
        let distanceText = Measurement(value: distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
        let nextStep = steps[safe: currentStepIndex + 1]
        let cueStage = nextStep == nil ? 0 : (distance <= 50 ? 2 : (distance <= 150 ? 1 : 0))
        if let nextStep {
            switch cueStage {
            case 2:
                currentInstruction = "Sắp đến: \(nextStep.instructions)"
            case 1:
                currentInstruction = "\(nextStep.instructions) · trong \(distanceText)"
            default:
                currentInstruction = "\(step.instructions) · còn \(distanceText) đến điểm rẽ"
            }
        } else {
            currentInstruction = "\(step.instructions) · còn \(distanceText) đến điểm đến"
        }
        statusMessage = "Đang dẫn đường · bước \(currentStepIndex + 1)/\(steps.count)"
        navigationUpdateID += 1
        if forceSend || advanced || cueStage != lastSentCueStage {
            lastSentCueStage = cueStage
            navigationInstructionID += 1
        }
    }

    private func recalculateRoute(from location: CLLocation) {
        guard !isRecalculatingRoute, let destination = selectedDestination else { return }
        isRecalculatingRoute = true
        offRouteSamples = 0
        errorMessage = nil
        statusMessage = "Đã lệch khỏi tuyến đường. Đang tự tính lại…"

        let destinationCoordinate = destination.placemark.coordinate
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        request.destination = destination
        request.transportType = .automobile

        Task {
            defer { isRecalculatingRoute = false }
            do {
                let response = try await MKDirections(request: request).calculate()
                guard isNavigating,
                      selectedDestination?.placemark.coordinate.latitude == destinationCoordinate.latitude,
                      selectedDestination?.placemark.coordinate.longitude == destinationCoordinate.longitude,
                      let updatedRoute = response.routes.first else { return }
                route = updatedRoute
                errorMessage = nil
                currentStepIndex = 0
                lastSentDistanceBucket = nil
                lastSentCueStage = nil
                statusMessage = "Đã cập nhật tuyến đường mới."
                updateNavigation(at: location, forceSend: true)
            } catch {
                errorMessage = "Không thể tính lại tuyến đường: \(error.localizedDescription)"
                statusMessage = "Đang giữ tuyến đường cũ; hãy kiểm tra vị trí và đường đi."
            }
        }
    }

    private func distance(from location: CLLocation, to polyline: MKPolyline) -> CLLocationDistance {
        let count = polyline.pointCount
        guard count > 0 else { return .infinity }
        let origin = location.coordinate
        let latitudeScale = 110_540.0
        let longitudeScale = 111_320.0 * max(0.01, cos(origin.latitude * .pi / 180))
        let points = polyline.points()

        func meters(_ point: MKMapPoint) -> (x: Double, y: Double) {
            (x: (point.coordinate.longitude - origin.longitude) * longitudeScale,
             y: (point.coordinate.latitude - origin.latitude) * latitudeScale)
        }

        if count == 1 {
            let point = meters(points[0])
            return hypot(point.x, point.y)
        }

        var nearest = CLLocationDistance.infinity
        for index in 0..<(count - 1) {
            let a = meters(points[index])
            let b = meters(points[index + 1])
            let dx = b.x - a.x
            let dy = b.y - a.y
            let lengthSquared = dx * dx + dy * dy
            let projection = lengthSquared > 0
                ? max(0, min(1, -(a.x * dx + a.y * dy) / lengthSquared))
                : 0
            nearest = min(nearest, hypot(a.x + projection * dx, a.y + projection * dy))
        }
        return nearest
    }

    private func endpoint(of step: MKRoute.Step) -> CLLocation? {
        let line = step.polyline
        guard line.pointCount > 0 else { return nil }
        let coordinate = line.points()[line.pointCount - 1].coordinate
        return CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}

extension NavigationViewModel: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            configureBackgroundLocationUpdates()
            statusMessage = manager.authorizationStatus == .authorizedAlways
                ? "Đã cấp quyền vị trí Luôn luôn; có thể tiếp tục dẫn đường khi chạy nền."
                : "Đã cấp quyền khi dùng ứng dụng. Chọn Luôn luôn để dẫn đường khi khóa màn hình."
            manager.requestLocation()
            if isNavigating {
                manager.startUpdatingLocation()
            }
        case .denied, .restricted:
            errorMessage = "Quyền vị trí bị từ chối hoặc bị giới hạn. Hãy kiểm tra Cài đặt iPhone."
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= 50,
              abs(location.timestamp.timeIntervalSinceNow) <= 15 else { return }
        currentLocation = location
        if isNavigating {
            updateNavigation(at: location)
        } else if route == nil {
            statusMessage = "Đã xác định vị trí. Có thể tìm và tính tuyến đường."
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = "Không lấy được vị trí: \(error.localizedDescription)"
    }
}

private extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
