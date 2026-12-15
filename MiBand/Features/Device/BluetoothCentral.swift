import Combine
import CoreBluetooth
import Foundation

struct DeviceCandidate: Identifiable {
    let peripheral: CBPeripheral
    let rssi: Int?
    let advertisedName: String?

    var id: UUID { peripheral.identifier }
    var name: String { peripheral.name ?? advertisedName ?? "Thiết bị Bluetooth" }
}

@MainActor
final class BluetoothCentral: NSObject, ObservableObject {
    @Published private(set) var stateText = "Đang khởi tạo Bluetooth…"
    @Published private(set) var devices: [DeviceCandidate] = []
    @Published private(set) var isScanning = false
    @Published private(set) var connectedName: String?
    @Published private(set) var connectionNote = "Chưa kết nối thiết bị."
    @Published private(set) var channelNote = "Chưa kiểm tra dịch vụ FE95."

    private static let xiaomiService = CBUUID(string: "FE95")
    private static let rxUUID = CBUUID(string: "005E")
    private static let txUUID = CBUUID(string: "005F")

    private var central: CBCentralManager!
    private var activePeripheral: CBPeripheral?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func startScan() {
        guard central.state == .poweredOn else {
            stateText = "Bluetooth chưa sẵn sàng."
            return
        }
        devices.removeAll()
        isScanning = true
        stateText = "Đang kiểm tra thiết bị iOS đã kết nối và tìm FE95…"

        // iOS may already own the connection on behalf of Mi Fitness. A normal
        // scan won't necessarily rediscover a peripheral that is already connected.
        let systemConnected = central.retrieveConnectedPeripherals(withServices: [Self.xiaomiService])
        for peripheral in systemConnected {
            addCandidate(peripheral, rssi: nil, advertisedName: nil)
        }

        central.scanForPeripherals(withServices: [Self.xiaomiService], options: nil)
    }

    func stopScan() {
        central.stopScan()
        isScanning = false
        if central.state == .poweredOn { stateText = "Đã dừng tìm kiếm." }
    }

    func connect(_ candidate: DeviceCandidate) {
        stopScan()
        activePeripheral = candidate.peripheral
        connectedName = candidate.name
        channelNote = "Đang kiểm tra dịch vụ và đặc tính BLE…"
        connectionNote = "Đang mở kết nối với \(candidate.name)…"

        if candidate.peripheral.state == .connected {
            candidate.peripheral.delegate = self
            candidate.peripheral.discoverServices([Self.xiaomiService])
        } else {
            central.connect(candidate.peripheral, options: nil)
        }
    }

    private func addCandidate(_ peripheral: CBPeripheral, rssi: Int?, advertisedName: String?) {
        if let index = devices.firstIndex(where: { $0.id == peripheral.identifier }) {
            let old = devices[index]
            devices[index] = DeviceCandidate(
                peripheral: peripheral,
                rssi: rssi ?? old.rssi,
                advertisedName: advertisedName ?? old.advertisedName
            )
        } else {
            devices.append(DeviceCandidate(peripheral: peripheral, rssi: rssi, advertisedName: advertisedName))
        }
        devices.sort { ($0.rssi ?? -100) > ($1.rssi ?? -100) }
    }
}

extension BluetoothCentral: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: stateText = "Bluetooth đã bật. Có thể tìm thiết bị."
        case .poweredOff: stateText = "Bluetooth đang tắt."
        case .unauthorized: stateText = "Ứng dụng chưa được cấp quyền Bluetooth."
        case .unsupported: stateText = "Thiết bị này không hỗ trợ Bluetooth LE."
        case .resetting: stateText = "Bluetooth đang đặt lại."
        case .unknown: fallthrough
        @unknown default: stateText = "Trạng thái Bluetooth chưa xác định."
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        addCandidate(peripheral, rssi: RSSI.intValue, advertisedName: name)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        activePeripheral = peripheral
        peripheral.delegate = self
        connectedName = peripheral.name ?? "Thiết bị Bluetooth"
        connectionNote = "Đã kết nối BLE. Đang đọc dịch vụ FE95…"
        peripheral.discoverServices([Self.xiaomiService])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        connectionNote = "Không kết nối được: \(error?.localizedDescription ?? "lỗi không xác định")."
        channelNote = "Chưa đọc được GATT."
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if activePeripheral?.identifier == peripheral.identifier {
            activePeripheral = nil
            connectedName = nil
        }
        connectionNote = error.map { "Đã ngắt kết nối: \($0.localizedDescription)" } ?? "Thiết bị đã ngắt kết nối."
        channelNote = "Kết nối đã đóng."
    }
}

extension BluetoothCentral: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error {
            channelNote = "Đọc dịch vụ thất bại: \(error.localizedDescription)"
            return
        }
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.xiaomiService }) else {
            channelNote = "Không tìm thấy dịch vụ Xiaomi FE95."
            return
        }
        channelNote = "Đã thấy FE95. Đang kiểm tra RX 005E và TX 005F…"
        peripheral.discoverCharacteristics([Self.rxUUID, Self.txUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error {
            channelNote = "Đọc đặc tính thất bại: \(error.localizedDescription)"
            return
        }
        let characteristics = service.characteristics ?? []
        let rx = characteristics.first(where: { $0.uuid == Self.rxUUID })
        let tx = characteristics.first(where: { $0.uuid == Self.txUUID })
        let rxReady = rx.map { $0.properties.contains(.notify) || $0.properties.contains(.indicate) } ?? false
        let txReady = tx.map { $0.properties.contains(.write) || $0.properties.contains(.writeWithoutResponse) } ?? false

        if rxReady && txReady {
            channelNote = "Tìm thấy kênh BLE V2: RX 005E và TX 005F. Đây mới là xác nhận GATT, chưa xác thực Xiaomi."
        } else {
            channelNote = "FE95 có mặt nhưng chưa đủ RX 005E (notify) và TX 005F (write). Cần kiểm tra kênh khác/firmware."
        }
    }
}
