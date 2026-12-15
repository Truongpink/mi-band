import Combine
import CoreBluetooth
import Foundation

struct DeviceCandidate: Identifiable {
    let peripheral: CBPeripheral
    let rssi: Int
    var id: UUID { peripheral.identifier }
    var name: String { peripheral.name ?? "Thiết bị Bluetooth" }
}

@MainActor
final class BluetoothCentral: NSObject, ObservableObject {
    @Published private(set) var stateText = "Đang khởi tạo Bluetooth…"
    @Published private(set) var devices: [DeviceCandidate] = []
    @Published private(set) var isScanning = false
    @Published private(set) var connectedName: String?
    @Published private(set) var connectionNote = "Chưa kết nối thiết bị."

    private var central: CBCentralManager!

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
        stateText = "Đang tìm thiết bị BLE ở gần…"
        central.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])
    }

    func stopScan() {
        central.stopScan()
        isScanning = false
        if central.state == .poweredOn { stateText = "Đã dừng tìm kiếm." }
    }

    func connect(_ candidate: DeviceCandidate) {
        stopScan()
        connectionNote = "Đang kết nối \(candidate.name)…"
        central.connect(candidate.peripheral, options: nil)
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
        guard !devices.contains(where: { $0.id == peripheral.identifier }) else { return }
        devices.append(DeviceCandidate(peripheral: peripheral, rssi: RSSI.intValue))
        devices.sort { $0.rssi > $1.rssi }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectedName = peripheral.name ?? "Thiết bị Bluetooth"
        connectionNote = "Đã thiết lập BLE cơ bản với \(connectedName ?? "thiết bị"). Chưa xác thực Xiaomi và chưa gửi dữ liệu điều hướng."
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        connectionNote = "Không kết nối được: \(error?.localizedDescription ?? "lỗi không xác định")."
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        connectedName = nil
        connectionNote = error.map { "Đã ngắt kết nối: \($0.localizedDescription)" } ?? "Thiết bị đã ngắt kết nối."
    }
}
