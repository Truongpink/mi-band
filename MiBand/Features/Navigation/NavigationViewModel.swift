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

    private let locationManager = CLLocationManager()

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestLocationAccess() {
        locationManager.requestWhenInUseAuthorization()
        locationManager.requestLocation()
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
            statusMessage = route == nil ? "Không tìm thấy tuyến đường phù hợp." : "Đã tính tuyến đường. Chỉ dẫn hiện hiển thị trong ứng dụng."
        } catch {
            errorMessage = "Tính tuyến đường thất bại: \(error.localizedDescription)"
        }
    }

    func startLocationUpdates() {
        locationManager.startUpdatingLocation()
    }

    func clearRoute() {
        route = nil
        selectedDestination = nil
        searchResults = []
        statusMessage = "Đã xóa hành trình."
    }
}

extension NavigationViewModel: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            statusMessage = "Đã cấp quyền vị trí."
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Quyền vị trí bị từ chối hoặc bị giới hạn. Hãy kiểm tra Cài đặt iPhone."
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        currentLocation = location
        if route == nil { statusMessage = "Đã xác định vị trí. Có thể tìm và tính tuyến đường." }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = "Không lấy được vị trí: \(error.localizedDescription)"
    }
}
