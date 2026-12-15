import SwiftUI

struct DeviceScreen: View {
    @ObservedObject var bluetooth: BluetoothCentral

    var body: some View {
        NavigationStack {
            List {
                Section("Bluetooth") {
                    Text(bluetooth.stateText)
                    Button {
                        bluetooth.isScanning ? bluetooth.stopScan() : bluetooth.startScan()
                    } label: {
                        Label(
                            bluetooth.isScanning ? "Dừng tìm kiếm" : "Tìm thiết bị ở gần",
                            systemImage: bluetooth.isScanning ? "stop.circle" : "dot.radiowaves.left.and.right"
                        )
                    }
                }
                Section("Thiết bị tìm thấy") {
                    if bluetooth.devices.isEmpty {
                        Text("Chưa tìm thấy thiết bị. Hãy bật Bluetooth và để vòng đeo ở gần iPhone.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(bluetooth.devices) { device in
                            Button {
                                bluetooth.connect(device)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(device.name).foregroundStyle(.primary)
                                        Text(device.id.uuidString).font(.caption2).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(device.rssi) dBm").font(.caption.monospacedDigit())
                                }
                            }
                        }
                    }
                }
                Section("Trạng thái kết nối") {
                    Text(bluetooth.connectionNote)
                    Text("Giai đoạn này chỉ kiểm tra phát hiện và kết nối BLE. Chưa có xác thực/mã hóa Xiaomi, giao thức ứng dụng trên vòng hoặc lệnh gửi chỉ dẫn.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Thiết bị")
        }
    }
}
