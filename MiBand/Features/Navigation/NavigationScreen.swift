import MapKit
import SwiftUI

struct NavigationScreen: View {
    @ObservedObject var viewModel: NavigationViewModel
    @ObservedObject var bluetooth: BluetoothCentral

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                RouteMapView(route: viewModel.route, currentLocation: viewModel.currentLocation)
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .padding(.horizontal)

                HStack {
                    TextField("Nhập điểm đến…", text: $viewModel.destinationQuery)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.search)
                        .onSubmit { Task { await viewModel.searchDestination() } }
                    Button {
                        Task { await viewModel.searchDestination() }
                    } label: {
                        Image(systemName: "magnifyingglass").font(.headline).padding(11)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isSearching)
                }
                .padding(.horizontal)

                HStack {
                    Button("Lấy vị trí") {
                        viewModel.requestLocationAccess()
                        viewModel.startLocationUpdates()
                    }
                    .buttonStyle(.bordered)
                    if viewModel.route != nil {
                        Button("Xóa hành trình", role: .destructive) {
                            viewModel.clearRoute()
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red).padding(.horizontal)
                } else {
                    Text(viewModel.statusMessage).font(.footnote).foregroundStyle(.secondary).padding(.horizontal)
                }

                if !viewModel.searchResults.isEmpty {
                    List(Array(viewModel.searchResults.enumerated()), id: \.offset) { _, item in
                        Button {
                            Task { await viewModel.calculateRoute(to: item) }
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.name ?? "Địa điểm").foregroundStyle(.primary)
                                Text(item.placemark.title ?? "").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .frame(maxHeight: 130)
                }

                if let route = viewModel.route {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(viewModel.selectedDestination?.name ?? "Tuyến đường").font(.headline)
                        Text("Còn \(Measurement(value: route.distance, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road))) · khoảng \(Int(route.expectedTravelTime / 60)) phút")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if viewModel.isNavigating {
                            Label("Đang dẫn đường tự động", systemImage: "location.north.line.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.cyan)
                            Text(viewModel.currentInstruction.isEmpty ? "Đang xác định bước rẽ tiếp theo…" : viewModel.currentInstruction)
                                .font(.footnote)
                                .foregroundStyle(.primary)
                            Text(bluetooth.authStatus)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Text("Các bước rẽ:").font(.subheadline.weight(.semibold))
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(Array(route.steps.enumerated()), id: \.offset) { _, step in
                                    if !step.instructions.isEmpty {
                                        HStack(alignment: .top) {
                                            Image(systemName: "arrow.turn.up.right").foregroundStyle(.cyan)
                                            VStack(alignment: .leading) {
                                                Text(step.instructions)
                                                Text(Measurement(value: step.distance, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road)))
                                                    .font(.caption).foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 105)
                    }
                    .padding(.horizontal)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 8)
            .navigationTitle("Mi Band Navigator")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Text("Band 9").font(.caption.weight(.semibold)).foregroundStyle(.cyan)
                }
            }
            .onChange(of: viewModel.navigationInstructionID) { _ in
                guard viewModel.isNavigating else { return }
                bluetooth.sendNavigationNotification(
                    title: viewModel.selectedDestination?.name ?? "Dẫn đường",
                    body: viewModel.currentInstruction
                )
            }
            .onChange(of: viewModel.navigationFinishedID) { _ in
                bluetooth.disconnectAfterNavigation()
            }
        }
    }
}

private struct RouteMapView: UIViewRepresentable {
    let route: MKRoute?
    let currentLocation: CLLocation?

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.userTrackingMode = .none
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        map.removeOverlays(map.overlays)
        if let route {
            map.addOverlay(route.polyline)
            map.setVisibleMapRect(
                route.polyline.boundingMapRect,
                edgePadding: UIEdgeInsets(top: 36, left: 28, bottom: 36, right: 28),
                animated: true
            )
        } else if let currentLocation {
            map.setRegion(
                MKCoordinateRegion(
                    center: currentLocation.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
                ),
                animated: true
            )
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let polyline = overlay as? MKPolyline else {
                return MKOverlayRenderer(overlay: overlay)
            }
            let renderer = MKPolylineRenderer(polyline: polyline)
            renderer.strokeColor = .systemCyan
            renderer.lineWidth = 6
            return renderer
        }
    }
}
