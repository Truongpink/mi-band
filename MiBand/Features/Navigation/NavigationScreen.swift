import MapKit
import SwiftUI

struct NavigationScreen: View {
    @ObservedObject var viewModel: NavigationViewModel
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Map(position: $cameraPosition) {
                    if let route = viewModel.route {
                        MapPolyline(route.polyline).stroke(.cyan, lineWidth: 6)
                    }
                    if let location = viewModel.currentLocation {
                        Annotation("Vị trí hiện tại", coordinate: location.coordinate) {
                            Circle().fill(.blue).frame(width: 14, height: 14)
                                .overlay(Circle().stroke(.white, lineWidth: 3))
                        }
                    }
                }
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
                            cameraPosition = .automatic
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
                            Task {
                                await viewModel.calculateRoute(to: item)
                                if let route = viewModel.route {
                                    cameraPosition = .rect(route.polyline.boundingMapRect)
                                }
                            }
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
                        if let firstStep = route.steps.first(where: { !$0.instructions.isEmpty }) {
                            Button {
                                let distance = Measurement(value: firstStep.distance, unit: UnitLength.meters)
                                    .formatted(.measurement(width: .abbreviated, usage: .road))
                                bluetooth.sendNavigationNotification(
                                    title: viewModel.selectedDestination?.name ?? "Dẫn đường",
                                    body: "\(firstStep.instructions) · \(distance)"
                                )
                            } label: {
                                Label("Gửi bước rẽ đầu tiên lên vòng (thử nghiệm)", systemImage: "arrow.up.circle")
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!bluetooth.isAuthenticated)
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
                ToolbarItem(placement: .topBarTrailing) {
                    Text("Band 9").font(.caption.weight(.semibold)).foregroundStyle(.cyan)
                }
            }
        }
    }
}
