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
                Section("Xác thực Xiaomi") {
                    SecureField("Auth key 32 ký tự hex", text: $bluetooth.authKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Lưu khóa và xác thực") {
                        bluetooth.saveAuthKeyAndAuthenticate()
                    }
                    Text(bluetooth.authStatus)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let battery = bluetooth.batteryLevel {
                        LabeledContent("Pin vòng", value: "\(battery)%")
                    }
                    Text("Khóa 16 byte được lưu trong iPhone Keychain theo UUID của thiết bị. Không gửi khóa lên GitHub hoặc chia sẻ qua tin nhắn.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Trạng thái kết nối") {
                    Text(bluetooth.connectionNote)
                    Text(bluetooth.channelNote)
                    Text("Xác thực và đọc pin mới là bước kiểm tra giao thức ban đầu. Chức năng cài RPK và màn hình điều hướng thường trực của BandNav chưa được triển khai.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Thiết bị")
        }
    }
}
