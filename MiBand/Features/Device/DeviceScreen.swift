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
                            bluetooth.isScanning ? "Dừng tìm kiếm" : "Tìm thiết bị Xiaomi",
                            systemImage: bluetooth.isScanning ? "stop.circle" : "dot.radiowaves.left.and.right"
                        )
                    }
                }
                Section("Thiết bị tìm thấy") {
                    if bluetooth.devices.isEmpty {
                        Text("Chưa tìm thấy thiết bị FE95. Hãy bật Bluetooth, để vòng gần iPhone và đóng Mi Fitness nếu nó đang giữ kết nối.")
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
                                    Text(device.rssi.map { "\($0) dBm" } ?? "Đã kết nối iOS")
                                        .font(.caption.monospacedDigit())
                                }
                            }
                        }
                    }
                }
                Section("Trạng thái kết nối") {
                    Text(bluetooth.connectionNote)
                    Text(bluetooth.channelNote)
                    Text("Có FE95 và 005E/005F chỉ xác nhận được kênh GATT V2. Ứng dụng vẫn cần xác thực bằng auth key, hoàn tất mã hóa và kiểm thử lệnh trước khi gửi chỉ dẫn.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Thiết bị")
        }
    }
}
