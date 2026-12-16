import Combine
import CoreBluetooth
import Foundation
import SwiftUI

struct WatchBLECandidate: Identifiable {
    let peripheral: CBPeripheral
    let rssi: Int?
    let advertisedName: String?

    var id: UUID { peripheral.identifier }
    var name: String { peripheral.name ?? advertisedName ?? "Thiết bị BLE chưa đặt tên" }
}

struct WatchBLECharacteristicRow: Identifiable {
    let serviceUUID: String
    let uuid: String
    let properties: String

    var id: String { "\(serviceUUID)-\(uuid)" }
}

@MainActor
final class WatchBluetoothTestService: NSObject, ObservableObject {
    @Published private(set) var bluetoothStatus = "Đang khởi tạo Bluetooth…"
    @Published private(set) var canScan = false
    @Published private(set) var isScanning = false
    @Published private(set) var devices: [WatchBLECandidate] = []
    @Published private(set) var isConnected = false
    @Published private(set) var connectingIdentifier: UUID?
    @Published private(set) var connectedName: String?
    @Published private(set) var connectedIdentifier: String?
    @Published private(set) var connectedRSSI: Int?
    @Published private(set) var connectionStatus = "Chưa kết nối thiết bị."
    @Published private(set) var gattStatus = "Chưa khám phá GATT."
    @Published private(set) var services: [String] = []
    @Published private(set) var characteristics: [WatchBLECharacteristicRow] = []
    @Published private(set) var batteryLevel: Int?
    @Published private(set) var batteryStatus = "Chưa thử đọc pin."

    private let batteryServiceUUID = CBUUID(string: "180F")
    private let batteryLevelUUID = CBUUID(string: "2A19")
    private var central: CBCentralManager!
    private var activePeripheral: CBPeripheral?
    private var pendingServiceCount = 0
    private var foundBatteryCharacteristic = false
    private var requestedBatteryRead = false

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func startScan() {
        guard central.state == .poweredOn else {
            bluetoothStatus = "Bluetooth chưa sẵn sàng hoặc chưa được cấp quyền."
            return
        }
        devices.removeAll()
        isScanning = true
        bluetoothStatus = "Đang quét các thiết bị Bluetooth LE lân cận…"
        central.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])
    }

    func stopScan() {
        central.stopScan()
        isScanning = false
        if central.state == .poweredOn {
            bluetoothStatus = "Đã dừng quét Bluetooth."
        }
    }

    func connect(_ candidate: WatchBLECandidate) {
        guard central.state == .poweredOn else {
            connectionStatus = "Bluetooth chưa sẵn sàng."
            return
        }

        guard !isConnected, connectingIdentifier == nil else {
            connectionStatus = "Đang có một yêu cầu kết nối hoặc thiết bị đã kết nối."
            return
        }

        stopScan()
        connectingIdentifier = candidate.id
        services.removeAll()
        characteristics.removeAll()
        batteryLevel = nil
        batteryStatus = "Đang chờ khám phá Battery Service 180F…"
        gattStatus = "Đang chờ khám phá GATT…"
        connectionStatus = "Đang kết nối tới \(candidate.name)…"
        connectedName = candidate.name
        connectedIdentifier = candidate.id.uuidString
        connectedRSSI = candidate.rssi
        isConnected = false
        pendingServiceCount = 0
        foundBatteryCharacteristic = false
        requestedBatteryRead = false

        activePeripheral = candidate.peripheral
        candidate.peripheral.delegate = self
        central.connect(candidate.peripheral, options: nil)
    }

    func disconnect() {
        guard let activePeripheral else { return }
        connectionStatus = "Đang ngắt kết nối…"
        central.cancelPeripheralConnection(activePeripheral)
    }

    private func finishCharacteristicDiscovery() {
        guard pendingServiceCount == 0, batteryLevel == nil else { return }

        if !services.contains(batteryServiceUUID.uuidString) {
            batteryStatus = "Thiết bị không công bố Battery Service tiêu chuẩn 180F."
        } else if !foundBatteryCharacteristic {
            batteryStatus = "Có Battery Service 180F nhưng không thấy characteristic 2A19."
        } else if !requestedBatteryRead {
            batteryStatus = "Có 2A19 nhưng characteristic không cấp quyền Read."
        }
    }

    private static func propertyDescription(_ properties: CBCharacteristicProperties) -> String {
        var values: [String] = []
        if properties.contains(.broadcast) { values.append("Broadcast") }
        if properties.contains(.read) { values.append("Read") }
        if properties.contains(.writeWithoutResponse) { values.append("Write Without Response") }
        if properties.contains(.write) { values.append("Write") }
        if properties.contains(.notify) { values.append("Notify") }
        if properties.contains(.indicate) { values.append("Indicate") }
        if properties.contains(.authenticatedSignedWrites) { values.append("Signed Write") }
        if properties.contains(.extendedProperties) { values.append("Extended") }
        return values.isEmpty ? "Không công bố quyền" : values.joined(separator: " · ")
    }
}

extension WatchBluetoothTestService: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            canScan = true
            bluetoothStatus = "Bluetooth đã bật. Có thể quét thiết bị."
        case .poweredOff:
            canScan = false
            isScanning = false
            bluetoothStatus = "Bluetooth đang tắt."
        case .unauthorized:
            canScan = false
            bluetoothStatus = "Ứng dụng chưa được cấp quyền Bluetooth."
        case .unsupported:
            canScan = false
            bluetoothStatus = "Thiết bị này không hỗ trợ Bluetooth LE."
        case .resetting:
            canScan = false
            bluetoothStatus = "Bluetooth đang khởi động lại."
        case .unknown:
            canScan = false
            bluetoothStatus = "Đang chờ trạng thái Bluetooth."
        @unknown default:
            canScan = false
            bluetoothStatus = "Trạng thái Bluetooth chưa xác định."
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let signal = RSSI.intValue == 127 ? nil : RSSI.intValue

        if let index = devices.firstIndex(where: { $0.id == peripheral.identifier }) {
            let previous = devices[index]
            devices[index] = WatchBLECandidate(
                peripheral: peripheral,
                rssi: signal ?? previous.rssi,
                advertisedName: advertisedName ?? previous.advertisedName
            )
        } else {
            devices.append(WatchBLECandidate(
                peripheral: peripheral,
                rssi: signal,
                advertisedName: advertisedName
            ))
        }
        devices.sort { ($0.rssi ?? -127) > ($1.rssi ?? -127) }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectingIdentifier = nil
        activePeripheral = peripheral
        peripheral.delegate = self
        isConnected = true
        connectedName = peripheral.name ?? connectedName
        connectedIdentifier = peripheral.identifier.uuidString
        connectionStatus = "Đã kết nối Bluetooth LE. Đang khám phá toàn bộ GATT…"
        gattStatus = "Đang đọc danh sách service và characteristic."
        peripheral.readRSSI()
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        connectingIdentifier = nil
        isConnected = false
        connectionStatus = "Kết nối thất bại: \(error?.localizedDescription ?? "không rõ nguyên nhân")."
        gattStatus = "Chưa khám phá được GATT."
        activePeripheral = nil
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard activePeripheral?.identifier == peripheral.identifier else { return }
        activePeripheral = nil
        connectingIdentifier = nil
        isConnected = false
        batteryLevel = nil
        batteryStatus = "Đã ngắt kết nối; không còn dữ liệu pin trực tiếp."
        connectionStatus = error.map {
            "Đã ngắt kết nối: \($0.localizedDescription)"
        } ?? "Đã ngắt kết nối Bluetooth."
    }
}

extension WatchBluetoothTestService: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard error == nil, RSSI.intValue != 127 else { return }
        connectedRSSI = RSSI.intValue
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error {
            gattStatus = "Khám phá service thất bại: \(error.localizedDescription)"
            return
        }

        services = (peripheral.services ?? [])
            .map { $0.uuid.uuidString }
            .sorted()

        guard let discovered = peripheral.services, !discovered.isEmpty else {
            gattStatus = "Thiết bị không trả về GATT service nào."
            batteryStatus = "Không có service để kiểm tra pin."
            return
        }

        gattStatus = "Đã tìm thấy \(discovered.count) service. Đang khám phá characteristic…"
        pendingServiceCount = discovered.count
        for service in discovered {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        defer {
            pendingServiceCount = max(0, pendingServiceCount - 1)
            finishCharacteristicDiscovery()
            if pendingServiceCount == 0 {
                gattStatus = "Đã khám phá xong \(services.count) service và \(characteristics.count) characteristic."
            }
        }

        if let error {
            characteristics.append(WatchBLECharacteristicRow(
                serviceUUID: service.uuid.uuidString,
                uuid: "Lỗi khám phá",
                properties: error.localizedDescription
            ))
            return
        }

        for characteristic in service.characteristics ?? [] {
            characteristics.append(WatchBLECharacteristicRow(
                serviceUUID: service.uuid.uuidString,
                uuid: characteristic.uuid.uuidString,
                properties: Self.propertyDescription(characteristic.properties)
            ))

            guard service.uuid == batteryServiceUUID,
                  characteristic.uuid == batteryLevelUUID else { continue }

            foundBatteryCharacteristic = true
            if characteristic.properties.contains(.read) {
                requestedBatteryRead = true
                batteryStatus = "Đã tìm thấy 180F/2A19. Đang đọc pin qua GATT tiêu chuẩn…"
                peripheral.readValue(for: characteristic)
            } else {
                batteryStatus = "Đã tìm thấy 2A19 nhưng không có quyền Read."
            }
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        guard characteristic.uuid == batteryLevelUUID else { return }

        if let error {
            batteryStatus = "Đọc pin thất bại: \(error.localizedDescription)"
            return
        }
        guard let value = characteristic.value,
              let rawLevel = value.first,
              rawLevel <= 100 else {
            batteryStatus = "Phản hồi pin không hợp lệ hoặc không đúng định dạng chuẩn."
            return
        }

        batteryLevel = Int(rawLevel)
        batteryStatus = "Đã đọc pin thực tế qua BLE Battery Service tiêu chuẩn."
    }
}

struct WatchBluetoothTestScreen: View {
    @StateObject private var tester = WatchBluetoothTestService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox("Bluetooth") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(tester.bluetoothStatus)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack {
                            Button {
                                tester.startScan()
                            } label: {
                                Label(tester.isScanning ? "Quét lại" : "Quét thiết bị", systemImage: "dot.radiowaves.left.and.right")
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!tester.canScan)

                            if tester.isScanning {
                                Button("Dừng") { tester.stopScan() }
                                    .buttonStyle(.bordered)
                            }
                        }
                    }
                }

                GroupBox("Thiết bị tìm thấy (\(tester.devices.count))") {
                    if tester.devices.isEmpty {
                        Text("Chưa tìm thấy thiết bị. Hãy bật Bluetooth và đặt đồng hồ gần iPhone.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(tester.devices) { device in
                                HStack(alignment: .center, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(device.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(device.id.uuidString)
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(.secondary)
                                            .textSelection(.enabled)
                                        Text("RSSI: \(device.rssi.map { String($0) } ?? "Không có") dBm")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 8)
                                    Button {
                                        tester.connect(device)
                                    } label: {
                                        Group {
                                            if tester.connectingIdentifier == device.id {
                                                ProgressView()
                                                    .frame(width: 44, height: 44)
                                            } else if tester.isConnected && tester.connectedIdentifier == device.id.uuidString {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.title2)
                                                    .frame(width: 44, height: 44)
                                            } else {
                                                Image(systemName: "link")
                                                    .font(.title2)
                                                    .frame(width: 44, height: 44)
                                            }
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.blue)
                                    .disabled(tester.connectingIdentifier != nil || tester.isConnected)
                                    .accessibilityLabel(tester.connectingIdentifier == device.id ? "Đang kết nối với \(device.name)" : "Kết nối với \(device.name)")
                                }
                                Divider()
                            }
                        }
                    }
                }

                GroupBox("Trạng thái kết nối") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tester.connectionStatus)
                        if let name = tester.connectedName {
                            Text("Thiết bị: \(name)")
                            Text("Identifier: \(tester.connectedIdentifier ?? "Không có")")
                                .font(.caption2.monospaced())
                                .textSelection(.enabled)
                            Text("RSSI: \(tester.connectedRSSI.map { String($0) } ?? "Chưa đo") dBm")
                        }
                        if tester.isConnected {
                            Button(role: .destructive) {
                                tester.disconnect()
                            } label: {
                                Label("Ngắt kết nối", systemImage: "xmark.circle")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("GATT") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tester.gattStatus)
                        if !tester.services.isEmpty {
                            Text("Services (\(tester.services.count))")
                                .font(.headline)
                            ForEach(tester.services, id: \.self) { uuid in
                                Text(uuid)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
                            }
                        }
                        if !tester.characteristics.isEmpty {
                            Divider()
                            Text("Characteristics (\(tester.characteristics.count))")
                                .font(.headline)
                            ForEach(tester.characteristics) { item in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(item.serviceUUID) / \(item.uuid)")
                                        .font(.caption.monospaced())
                                        .textSelection(.enabled)
                                    Text(item.properties)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 3)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("Pin — BLE tiêu chuẩn") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tester.batteryLevel.map { "\($0)%" } ?? "Chưa có dữ liệu pin")
                            .font(.title2.bold())
                        Text(tester.batteryStatus)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text("Kiểm tra service 180F và characteristic 2A19. Không nhập hoặc gửi Auth Key trong bài test này.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("Xác thực Xiaomi") {
                    Text("Chưa thử. Tool này chỉ kiểm tra kết nối BLE và quyền GATT tiêu chuẩn; không tự gửi lệnh Xiaomi V2 và không dùng Auth Key.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Tool test Bluetooth")
        .navigationBarTitleDisplayMode(.inline)
    }
}
