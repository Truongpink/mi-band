import Combine
import CoreBluetooth
import Foundation
import Security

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
    @Published private(set) var isConnecting = false
    @Published private(set) var connectingDeviceID: UUID?
    @Published private(set) var activePeripheralID: UUID?
    @Published private(set) var isConnected = false
    @Published private(set) var connectedName: String?
    @Published private(set) var connectionNote = "Chưa kết nối thiết bị."
    @Published private(set) var channelNote = "Chưa kiểm tra dịch vụ FE95."
    @Published private(set) var authStatus = "Chưa xác thực Xiaomi."
    @Published private(set) var isAuthenticated = false
    @Published private(set) var batteryLevel: Int?
    @Published private(set) var deviceModel: String?
    @Published private(set) var serialNumber: String?
    @Published private(set) var firmwareVersion: String?
    @Published private(set) var deviceInfoNote = "Chưa đọc thông tin thiết bị."
    private var importedKeys: [BandKey] = []
    @Published private(set) var keyImportStatus = "Chưa chọn thư mục Mi Fitness."
    @Published private(set) var diagnosticEvents: [String] = []

    private func logEvent(_ name: String, _ detail: String) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        diagnosticEvents.append("[\(formatter.string(from: Date()))] \(name): \(detail)")
        if diagnosticEvents.count > 80 {
            diagnosticEvents.removeFirst(diagnosticEvents.count - 80)
        }
    }

    private static let xiaomiService = CBUUID(string: "FE95")
    private static let rxUUID = CBUUID(string: "005E")
    private static let txUUID = CBUUID(string: "005F")
    private static let keychainService = "com.truongpink.mi-band.auth"
    private static let preferredPeripheralKey = "com.truongpink.mi-band.preferred-peripheral"
    private static let miFitnessBookmarkKey = "com.truongpink.mi-band.mi-fitness-folder-bookmark"

    private var central: CBCentralManager!
    private var activePeripheral: CBPeripheral?
    private var rxCharacteristic: CBCharacteristic?
    private var txCharacteristic: CBCharacteristic?
    private var txWriteType: CBCharacteristicWriteType = .withoutResponse
    private var writeQueue: [Data] = []
    private var awaitingWriteResponse = false
    private var receiveBuffer: [UInt8] = []
    private var txSequence: UInt8 = 0
    private var phoneNonce = Data()
    private var authKey: Data?
    private var sessionKeys: MiAuth.SessionKeys?
    private var sessionReady = false
    private var isAuthenticating = false
    private var pendingNavigation: (title: String, body: String)?
    private var isNavigationConnectionRequested = false
    private var pendingImportedKey: BandKey?
    private var activeDeviceName: String?

    init(restoreIdentifier: String = "com.truongpink.MiBand.central") {
        super.init()
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: restoreIdentifier]
        )
        restoreMiFitnessFolderBookmark()
    }

    func startScan() {
        guard central.state == .poweredOn else {
            stateText = "Bluetooth chưa sẵn sàng."
            return
        }
        devices.removeAll()
        isScanning = true
        stateText = "Đang quét thiết bị Xiaomi FE95…"
        // Scanning does not open a connection; connect locally only after selection or a navigation send.
        central.scanForPeripherals(withServices: [Self.xiaomiService], options: nil)
    }

    func stopScan() {
        central.stopScan()
        isScanning = false
        if central.state == .poweredOn { stateText = "Đã dừng tìm kiếm." }
    }

    /// Broad discovery for the Watch tab; navigation keeps its existing FE95-filtered scan.
    func startWatchScan() {
        guard central.state == .poweredOn else {
            stateText = "Bluetooth chưa sẵn sàng."
            return
        }
        devices.removeAll()
        let systemConnected = central.retrieveConnectedPeripherals(withServices: [Self.xiaomiService])
        for peripheral in systemConnected {
            addCandidate(peripheral, rssi: nil, advertisedName: peripheral.name)
            logEvent("system_connected_discovered", "name=\(peripheral.name ?? "Unknown"); id=\(peripheral.identifier.uuidString)")
        }
        if let savedID = UserDefaults.standard.string(forKey: Self.preferredPeripheralKey),
           let identifier = UUID(uuidString: savedID),
           !devices.contains(where: { $0.id == identifier }),
           let knownPeripheral = central.retrievePeripherals(withIdentifiers: [identifier]).first {
            addCandidate(knownPeripheral, rssi: nil, advertisedName: knownPeripheral.name)
            logEvent("saved_peripheral_restored", "name=\(knownPeripheral.name ?? "Unknown"); id=\(identifier.uuidString); state=\(knownPeripheral.state.rawValue)")
        }
        isScanning = true
        logEvent("scan_started", "centralState=\(central.state.rawValue); systemConnectedCount=\(systemConnected.count)")
        stateText = systemConnected.isEmpty
            ? "Chưa thấy vòng đang kết nối hệ thống. Đang tìm thiết bị BLE…"
            : "Đã tìm thấy thiết bị iOS đang duy trì kết nối. Chọn Kết nối để mở phiên riêng cho MiBand."
        central.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])
    }

    func disconnect() {
        stopScan()
        guard let peripheral = activePeripheral else { return }
        connectionNote = "Đang ngắt kết nối phiên BLE của tab Đồng hồ…"
        central.cancelPeripheralConnection(peripheral)
    }

    func connect(_ candidate: DeviceCandidate) {
        guard central.state == .poweredOn else {
            connectionNote = "Bluetooth chưa sẵn sàng."
            return
        }
        if let previous = activePeripheral, previous.identifier != candidate.id {
            logEvent("previous_connection_cancelled", "id=\(previous.identifier.uuidString)")
                central.cancelPeripheralConnection(previous)
        }
        let alreadyLocal = activePeripheral?.identifier == candidate.id && candidate.peripheral.state == .connected
        let systemConnected = central.retrieveConnectedPeripherals(withServices: [Self.xiaomiService])
            .first(where: { $0.identifier == candidate.id })
        let peripheral = systemConnected ?? candidate.peripheral
        logEvent("connect_requested", "name=\(candidate.name); id=\(candidate.id.uuidString); candidateState=\(candidate.peripheral.state.rawValue); systemConnectedMatch=\(systemConnected != nil); selectedState=\(peripheral.state.rawValue)")

        stopScan()
        resetProtocol()
        isNavigationConnectionRequested = false
        activePeripheral = peripheral
        activePeripheralID = candidate.id
        activeDeviceName = candidate.name
        connectedName = nil
        peripheral.delegate = self
        channelNote = "Chưa kiểm tra dịch vụ FE95. Giai đoạn này chỉ thiết lập BLE."
        connectionNote = "Đang mở kết nối với \(candidate.name)…"
        // A peripheral returned by retrieveConnectedPeripherals may be connected
        // to iOS through another app. Apple still requires this app to call connect()
        // to establish its own local CoreBluetooth connection.
        isConnecting = !alreadyLocal
        connectingDeviceID = alreadyLocal ? nil : candidate.id
        isConnected = alreadyLocal

        if alreadyLocal {
            UserDefaults.standard.set(candidate.id.uuidString, forKey: Self.preferredPeripheralKey)
            connectionNote = "BLE đã kết nối. Đã lưu nhận diện đồng hồ trên iPhone."
            logEvent("ble_connection_reused", "id=\(peripheral.identifier.uuidString); state=\(peripheral.state.rawValue)")
        } else {
            connectionNote = "Đang yêu cầu iOS mở kết nối BLE riêng…"
            central.connect(peripheral, options: nil)
            logEvent("connect_api_called", "id=\(peripheral.identifier.uuidString); state=\(peripheral.state.rawValue)")
        }
    }

    /// Cancel this app's local CoreBluetooth connection after navigation ends.
    /// iOS keeps the underlying system link when another app still uses the peripheral.
    func disconnectAfterNavigation() {
        stopScan()
        pendingNavigation = nil
        isNavigationConnectionRequested = false
        guard let peripheral = activePeripheral else { return }
        connectionNote = "Đang đóng phiên BLE của MiBand sau dẫn đường…"
        central.cancelPeripheralConnection(peripheral)
    }

    func forgetMiFitnessFolder() {
        UserDefaults.standard.removeObject(forKey: Self.miFitnessBookmarkKey)
        importedKeys = []
        pendingImportedKey = nil
        keyImportStatus = "Đã quên thư mục Mi Fitness."
    }

    func reportKeyImportError(_ message: String) {
        keyImportStatus = message
    }

    func reportKeyImportEvent(_ message: String) {
        keyImportStatus = message
    }

    func importMiFitnessFolder(from url: URL, saveBookmark: Bool = true) {
        importedKeys = []
        pendingImportedKey = nil
        keyImportStatus = "Đã chọn thư mục ‘\(url.lastPathComponent)’. Đang duyệt toàn bộ thư mục và các thư mục con…"

        var bookmarkNote = " Đang dùng quyền thư mục đã lưu."
        if saveBookmark {
            do {
                try persistMiFitnessFolderBookmark(for: url)
                bookmarkNote = " Đã lưu bookmark quyền truy cập."
            } catch {
                bookmarkNote = " Lưu bookmark thất bại: \(error.localizedDescription)"
            }
        }

        let finalBookmarkNote = bookmarkNote
        Task { [weak self] in
            let result = await Task.detached(priority: .userInitiated) {
                () -> Result<MiFitnessScanReport, Error> in
                do {
                    return .success(try KeyLoader.scan(from: url))
                } catch {
                    return .failure(error)
                }
            }.value

            guard let self else { return }
            self.finishMiFitnessImport(
                result,
                sourceLabel: url.lastPathComponent,
                note: finalBookmarkNote,
                eventName: "mi_fitness_folder_scanned"
            )
        }
    }

    /// Imports the temporary copies returned by the multi-select document picker.
    /// No bookmark is stored because asCopy URLs are not a persistent Mi Fitness location.
    func importMiFitnessManifestFiles(from urls: [URL]) {
        importedKeys = []
        pendingImportedKey = nil
        let names = urls.map(\.lastPathComponent).sorted()
        let sourceLabel = names.joined(separator: ", ")
        keyImportStatus = "Đã nhận \(sourceLabel). Đang ghép manifest.sqlite với WAL nếu có…"

        Task { [weak self] in
            let result = await Task.detached(priority: .userInitiated) {
                () -> Result<MiFitnessScanReport, Error> in
                do {
                    return .success(try KeyLoader.scanSelectedManifestFiles(urls))
                } catch {
                    return .failure(error)
                }
            }.value

            guard let self else { return }
            self.finishMiFitnessImport(
                result,
                sourceLabel: sourceLabel,
                note: " Đã xử lý bản sao tạm; không lưu bookmark đến file nhập.",
                eventName: "mi_fitness_manifest_files_scanned"
            )
        }
    }

    private func finishMiFitnessImport(
        _ result: Result<MiFitnessScanReport, Error>,
        sourceLabel: String,
        note: String,
        eventName: String
    ) {
        switch result {
        case .success(let report):
            importedKeys = report.keys
            let scanSummary = report.summary + note
            if report.keys.count == 1 {
                pendingImportedKey = report.keys[0]
                keyImportStatus = scanSummary + " Đã tìm thấy một khóa; sẽ ghép với đồng hồ khi xác định được thiết bị."
                applyBestImportedKeyIfPossible()
                autoConnectSystemPeripheralIfNeeded()
            } else if report.keys.count > 1 {
                pendingImportedKey = nil
                keyImportStatus = scanSummary + " Đang chờ xác định đúng thiết bị để ghép khóa."
                applyBestImportedKeyIfPossible()
                autoConnectSystemPeripheralIfNeeded()
            } else {
                pendingImportedKey = nil
                keyImportStatus = scanSummary + " Không tìm thấy Auth Key có định dạng được hỗ trợ. File mã hóa/định dạng riêng chưa giải mã được sẽ không bị nhận nhầm là khóa."
            }
            logEvent(eventName, "files=\(report.fileCount); sqlite=\(report.sqliteCount); json=\(report.jsonCount); plist=\(report.plistCount); xml=\(report.xmlCount); other=\(report.otherCount); unreadable=\(report.unreadableCount); keys=\(report.keys.count)")
        case .failure(let error):
            importedKeys = []
            pendingImportedKey = nil
            keyImportStatus = "Không quét được ‘\(sourceLabel)’: \(error.localizedDescription).\(note)"
            logEvent("mi_fitness_import_failed", error.localizedDescription)
        }
    }

    private func autoConnectSystemPeripheralIfNeeded() {
        guard central.state == .poweredOn, activePeripheral == nil, !isConnecting else { return }
        let systemConnected = central.retrieveConnectedPeripherals(withServices: [Self.xiaomiService])
        if let peripheral = systemConnected.first {
            let candidate = DeviceCandidate(peripheral: peripheral, rssi: nil, advertisedName: peripheral.name)
            addCandidate(peripheral, rssi: nil, advertisedName: peripheral.name)
            logEvent("auto_connect_system_peripheral", "name=\(candidate.name); id=\(candidate.id.uuidString)")
            connect(candidate)
        }
    }

    func rescanSavedMiFitnessFolder() {
        guard let bookmark = UserDefaults.standard.data(forKey: Self.miFitnessBookmarkKey) else {
            keyImportStatus = "Chưa có thư mục Mi Fitness đã lưu. Hãy chọn toàn bộ thư mục trước."
            return
        }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale { try persistMiFitnessFolderBookmark(for: url) }
            importMiFitnessFolder(from: url, saveBookmark: false)
        } catch {
            keyImportStatus = "Không mở lại được thư mục đã lưu. Hãy chọn lại toàn bộ thư mục Mi Fitness: \(error.localizedDescription)"
        }
    }

    private func persistMiFitnessFolderBookmark(for url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else {
            throw NSError(
                domain: "MiBand.MiFitnessFolder",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "iOS không cấp quyền truy cập thư mục đã chọn."]
            )
        }
        defer { url.stopAccessingSecurityScopedResource() }
        let bookmark = try url.bookmarkData(
            options: .minimalBookmark,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        UserDefaults.standard.set(bookmark, forKey: Self.miFitnessBookmarkKey)
    }

    private func restoreMiFitnessFolderBookmark() {
        guard let bookmark = UserDefaults.standard.data(forKey: Self.miFitnessBookmarkKey) else { return }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                try persistMiFitnessFolderBookmark(for: url)
            }
            importMiFitnessFolder(from: url, saveBookmark: false)
        } catch {
            keyImportStatus = "Không khôi phục được quyền thư mục Mi Fitness. Hãy chọn lại thư mục: \(error.localizedDescription)"
        }
    }

    private func useImportedKey(_ candidate: BandKey) {
        pendingImportedKey = candidate
        guard let activePeripheral else {
            authStatus = "Đã tìm thấy dữ liệu Mi Fitness. Kết nối vòng để tự xác thực."
            return
        }
        guard saveImportedKey(candidate, for: activePeripheral.identifier) else { return }
        pendingImportedKey = nil
    }

    /// Prefer a single imported key. With multiple devices, auto-select only an exact normalized
    /// name match; CoreBluetooth does not expose the BLE MAC address for safe MAC-based matching.
    private func applyBestImportedKeyIfPossible() {
        guard authKey == nil, activePeripheral != nil else { return }
        if let pendingImportedKey {
            useImportedKey(pendingImportedKey)
            return
        }
        if importedKeys.count == 1 {
            useImportedKey(importedKeys[0])
            return
        }
        let deviceName = activePeripheral?.name ?? activeDeviceName ?? connectedName ?? ""
        let normalizedName = Self.normalizedDeviceName(deviceName)
        guard !normalizedName.isEmpty else { return }
        let matches = importedKeys.filter { Self.normalizedDeviceName($0.name) == normalizedName }
        if matches.count == 1 {
            useImportedKey(matches[0])
        } else if importedKeys.count > 1 {
            authStatus = "Mi Fitness có nhiều thiết bị nhưng chưa xác định được khóa khớp duy nhất. Hãy kiểm tra vòng đang ghép nối trong Mi Fitness rồi chọn lại thư mục."
        }
    }

    private static func normalizedDeviceName(_ value: String) -> String {
        value.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    private func saveImportedKey(_ candidate: BandKey, for deviceID: UUID) -> Bool {
        let normalized = candidate.hex.lowercased()
        guard normalized.count == 32, let key = Self.decodeHex(normalized), key.count == 16 else {
            authStatus = "Dữ liệu bảo mật trong Mi Fitness không hợp lệ."
            return false
        }
        var query = keychainQuery(for: deviceID)
        let value = Data(normalized.utf8)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: value] as CFDictionary)
        if status == errSecItemNotFound {
            query[kSecValueData as String] = value
            query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(query as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                authStatus = "Không lưu được thông tin kết nối an toàn trên iPhone (\(addStatus))."
                return false
            }
        } else if status != errSecSuccess {
            authStatus = "Không lưu được thông tin kết nối an toàn trên iPhone (\(status))."
            return false
        }
        authKey = key
        authStatus = "Đã chuẩn bị xác thực bảo mật cho thiết bị."
        if sessionReady { startAuthentication() }
        return true
    }

    /// Queue the latest turn instruction and connect only to the band selected previously by the user.
    func sendNavigationNotification(title: String, body: String) {
        pendingNavigation = (title, body)
        if isAuthenticated, sessionReady, activePeripheral?.state == .connected {
            flushPendingNavigation()
        } else {
            connectForPendingNavigation()
        }
    }

    private func connectForPendingNavigation() {
        guard pendingNavigation != nil, !isNavigationConnectionRequested else { return }
        guard central.state == .poweredOn else {
            authStatus = "Bluetooth chưa sẵn sàng. Chỉ dẫn đang chờ kết nối."
            return
        }
        if isAuthenticated, sessionReady, activePeripheral?.state == .connected {
            flushPendingNavigation()
            return
        }
        if let peripheral = activePeripheral {
            if peripheral.state == .connected {
                isNavigationConnectionRequested = true
                if rxCharacteristic == nil {
                    peripheral.delegate = self
                    peripheral.discoverServices([Self.xiaomiService])
                } else if sessionReady, authKey != nil {
                    startAuthentication()
                }
                return
            }
            if peripheral.state == .connecting {
                isNavigationConnectionRequested = true
                return
            }
            isNavigationConnectionRequested = true
            connectionNote = "Đang kết nối lại vòng đã chọn để gửi chỉ dẫn…"
            central.connect(peripheral, options: nil)
            return
        }
        guard let savedID = UserDefaults.standard.string(forKey: Self.preferredPeripheralKey),
              let identifier = UUID(uuidString: savedID) else {
            authStatus = "Hãy kết nối và xác thực Mi Band 9 một lần trong tab Thiết bị để bật tự kết nối."
            return
        }
        if let connected = central.retrieveConnectedPeripherals(withServices: [Self.xiaomiService])
            .first(where: { $0.identifier == identifier }) {
            activePeripheral = connected
            connected.delegate = self
            loadSavedAuthKey()
            isNavigationConnectionRequested = true
            connectionNote = "Đang kết nối cục bộ tới vòng mà iOS đang duy trì kết nối…"
            central.connect(connected, options: nil)
            return
        }

        guard let peripheral = central.retrievePeripherals(withIdentifiers: [identifier]).first else {
            authStatus = "iOS chưa tìm thấy vòng đã lưu. Mở tab Thiết bị, quét và kết nối lại vòng."
            return
        }
        activePeripheral = peripheral
        peripheral.delegate = self
        loadSavedAuthKey()
        isNavigationConnectionRequested = true
        connectionNote = "Đang mở phiên BLE riêng để gửi chỉ dẫn…"
        if peripheral.state == .connected {
            peripheral.discoverServices([Self.xiaomiService])
        } else {
            central.connect(peripheral, options: nil)
        }
    }

    private func flushPendingNavigation() {
        guard isAuthenticated,
              sessionReady,
              activePeripheral?.state == .connected,
              txCharacteristic != nil,
              let pending = pendingNavigation else { return }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd'T'HHmmss"
        var n3 = PBWriter()
        n3.string(1, "com.truongpink.MiBand")
        n3.string(2, "Mi Band Navigator")
        n3.string(3, pending.title)
        n3.string(4, "")
        n3.string(5, pending.body)
        n3.string(6, formatter.string(from: Date()))
        n3.varint(7, UInt64(UInt32(truncatingIfNeeded: Int(Date().timeIntervalSince1970))))
        var n2 = PBWriter()
        n2.message(1, n3)
        var notification = PBWriter()
        notification.message(3, n2)
        var command = PBWriter()
        command.varint(1, 7)
        command.varint(2, 0)
        command.message(9, notification)
        pendingNavigation = nil
        sendCommand(command.data, encrypted: true)
        authStatus = "Đã gửi yêu cầu chỉ dẫn lên vòng. Cần xác nhận hiển thị thực tế."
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

    private func keychainQuery(for id: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: id.uuidString
        ]
    }

    private func loadSavedAuthKey() {
        guard let activePeripheral else { return }
        var query = keychainQuery(for: activePeripheral.identifier)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let text = String(data: data, encoding: .utf8),
              let key = Self.decodeHex(text), key.count == 16 else {
            authKey = nil
            authStatus = "Chưa có thông tin xác thực cho thiết bị này. Hãy chọn thư mục Mi Fitness."
            return
        }
        authKey = key
        authStatus = "Đã nạp thông tin xác thực bảo mật."
    }

    private static func decodeHex(_ text: String) -> Data? {
        let bytes = Array(text.utf8)
        guard bytes.count == 32 else { return nil }
        var output = Data()
        for index in stride(from: 0, to: bytes.count, by: 2) {
            let pair = String(decoding: bytes[index..<(index + 2)], as: UTF8.self)
            guard let value = UInt8(pair, radix: 16) else { return nil }
            output.append(value)
        }
        return output
    }

    private func resetProtocol() {
        authKey = nil
        authStatus = "Chưa xác thực Xiaomi."
        rxCharacteristic = nil
        txCharacteristic = nil
        writeQueue.removeAll()
        awaitingWriteResponse = false
        receiveBuffer.removeAll()
        txSequence = 0
        phoneNonce.removeAll()
        sessionKeys = nil
        sessionReady = false
        isAuthenticating = false
        isAuthenticated = false
        batteryLevel = nil
        deviceModel = nil
        serialNumber = nil
        firmwareVersion = nil
        deviceInfoNote = "Chưa đọc thông tin thiết bị."
    }

    private func startSession() {
        guard rxCharacteristic?.isNotifying == true else { return }
        sessionReady = false
        txSequence = 0
        receiveBuffer.removeAll()
        connectionNote = "Đã mở kênh FE95. Đang thương lượng phiên Xiaomi V2…"
        logEvent("xiaomi_v2_handshake_started", "session config sent")
        sendFrame(MiFrame.encode(kind: MiFrame.kindSessionConfig, seq: 0, payload: MiFrame.startSessionPayload))
    }

    private func startAuthentication() {
        guard sessionReady, let authKey, !isAuthenticating, !isAuthenticated else { return }
        var nonce = Data(count: 16)
        let randomStatus = nonce.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        guard randomStatus == errSecSuccess else {
            authStatus = "Không tạo được nonce bảo mật."
            return
        }
        phoneNonce = nonce
        isAuthenticating = true
        logEvent("xiaomi_authentication_started", "nonce exchange started; key omitted")
        authStatus = "Đang xác thực Xiaomi…"
        sendCommand(MiAuth.nonceCommand(phoneNonce: phoneNonce), encrypted: false)
    }

    private func sendCommand(_ protobuf: Data, encrypted: Bool) {
        var body = protobuf
        if encrypted {
            guard let sessionKeys else { return }
            body = MiCrypto.ctr(key: sessionKeys.encryptionKey, protobuf)
        }
        let payload = Data([0x01, encrypted ? 0x02 : 0x01]) + body
        let frame = MiFrame.encode(kind: MiFrame.kindData, seq: txSequence, payload: payload)
        txSequence &+= 1
        sendFrame(frame)
    }

    private func sendFrame(_ frame: Data) {
        guard let peripheral = activePeripheral, txCharacteristic != nil else {
            connectionNote = "Chưa có đặc tính TX để gửi dữ liệu."
            return
        }
        let maximum = max(20, peripheral.maximumWriteValueLength(for: txWriteType))
        for offset in stride(from: 0, to: frame.count, by: maximum) {
            let end = min(offset + maximum, frame.count)
            writeQueue.append(frame.subdata(in: offset..<end))
        }
        pumpWrites()
    }

    private func pumpWrites() {
        guard let peripheral = activePeripheral, let txCharacteristic else { return }
        if txWriteType == .withoutResponse {
            while !writeQueue.isEmpty && peripheral.canSendWriteWithoutResponse {
                peripheral.writeValue(writeQueue.removeFirst(), for: txCharacteristic, type: .withoutResponse)
            }
        } else if !awaitingWriteResponse, !writeQueue.isEmpty {
            awaitingWriteResponse = true
            peripheral.writeValue(writeQueue.removeFirst(), for: txCharacteristic, type: .withResponse)
        }
    }

    private func receive(_ chunk: Data) {
        receiveBuffer.append(contentsOf: chunk)
        for packet in MiFrame.drain(&receiveBuffer) {
            switch packet.kind {
            case MiFrame.kindSessionConfig:
                sessionReady = true
                logEvent("xiaomi_v2_session_ready", "session config accepted")
                connectionNote = "Đã thương lượng phiên Xiaomi V2."
                if authKey != nil {
                    startAuthentication()
                } else {
                    authStatus = "Kênh BLE sẵn sàng. Đang chờ dữ liệu Mi Fitness để xác thực tự động."
                }
            case MiFrame.kindData:
                sendFrame(MiFrame.encode(kind: MiFrame.kindAck, seq: packet.seq, payload: Data()))
                decodeCommand(packet)
            default:
                break
            }
        }
    }

    private func decodeCommand(_ packet: MiFrame.Packet) {
        guard packet.payload.count >= 2 else { return }
        let channel = packet.payload[0] & 0x0F
        let opcode = packet.payload[1]
        guard channel == 1 else { return }
        var body = Data(packet.payload.dropFirst(2))
        if opcode == 2 {
            guard let sessionKeys else { return }
            body = MiCrypto.ctr(key: sessionKeys.decryptionKey, body)
        }
        guard let command = PBMessage(body) else { return }
        let type = command.varints[1] ?? 0
        let subtype = command.varints[2] ?? 0

        if type == MiAuth.commandTypeAuth && subtype == MiAuth.subtypeNonce {
            guard let verify = command.message(3)?.message(31),
                  let watchNonce = verify.blobs[1],
                  let watchHmac = verify.blobs[2],
                  let authKey else {
                authStatus = "Phản hồi xác thực không hợp lệ hoặc vòng từ chối phiên."
                isAuthenticating = false
                return
            }
            guard let result = MiAuth.confirmCommand(
                authKey: authKey,
                phoneNonce: phoneNonce,
                watchNonce: watchNonce,
                watchHmac: watchHmac,
                deviceName: "Mi Band Navigator"
            ) else {
                logEvent("xiaomi_auth_rejected", "band nonce response did not validate with selected key")
                authStatus = "Auth key không khớp với vòng. Kiểm tra lại khóa từ Mi Fitness."
                isAuthenticating = false
                return
            }
            sessionKeys = result.keys
            sendCommand(result.command, encrypted: false)
            return
        }

        if type == MiAuth.commandTypeAuth && subtype == MiAuth.subtypeAuth {
            isAuthenticated = true
            isAuthenticating = false
            logEvent("xiaomi_v2_authenticated", "authentication accepted; secret omitted")
            authStatus = "Xác thực Xiaomi thành công. Đang đọc pin và thông tin thiết bị…"
            isNavigationConnectionRequested = false
            sendCommand(MiAuth.batteryCommand(), encrypted: true)
            sendCommand(MiAuth.systemGet(2), encrypted: true)
            flushPendingNavigation()
            return
        }

        if type == 2 && subtype == 1, let level = MiAuth.batteryLevel(command) {
            batteryLevel = Int(level)
            authStatus = "Đã xác thực và đọc được pin vòng: \(level)%."
            return
        }

        if type == 2 && subtype == 2 {
            guard let info = MiAuth.deviceInfo(command) else {
                deviceInfoNote = "Vòng đã phản hồi nhưng dữ liệu thông tin thiết bị không đúng định dạng."
                return
            }
            deviceModel = info.model.isEmpty ? nil : info.model
            serialNumber = info.serial.isEmpty ? nil : info.serial
            firmwareVersion = info.firmware.isEmpty ? nil : info.firmware
            let available = [deviceModel, firmwareVersion].compactMap { $0 }
            deviceInfoNote = available.isEmpty ? "Thiết bị không trả về model hoặc firmware." : "Đã nhận thông tin thiết bị từ Xiaomi V2."
        }
    }
}

extension BluetoothCentral: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        logEvent("central_state", "state=\(central.state.rawValue)")
        switch central.state {
        case .poweredOn:
            stateText = "Bluetooth đã bật. Có thể tìm thiết bị."
            if pendingNavigation != nil { connectForPendingNavigation() }
        case .poweredOff:
            stateText = "Bluetooth đang tắt."
            isConnecting = false
            isConnected = false
            isNavigationConnectionRequested = false
        case .unauthorized: stateText = "Ứng dụng chưa được cấp quyền Bluetooth."
        case .unsupported: stateText = "Thiết bị này không hỗ trợ Bluetooth LE."
        case .resetting:
            stateText = "Bluetooth đang đặt lại."
            isNavigationConnectionRequested = false
        case .unknown: fallthrough
        @unknown default: stateText = "Trạng thái Bluetooth chưa xác định."
        }
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        let peripherals = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] ?? []
        logEvent("will_restore_state", "peripheralCount=\(peripherals.count)")
        guard let peripheral = peripherals.first else { return }
        activePeripheral = peripheral
        activePeripheralID = peripheral.identifier
        activeDeviceName = peripheral.name
        peripheral.delegate = self
        connectedName = peripheral.name
        isConnected = peripheral.state == .connected
        isConnecting = peripheral.state == .connecting
        if peripheral.state == .connected {
            UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: Self.preferredPeripheralKey)
            connectionNote = "Đã khôi phục kết nối BLE và lưu nhận diện đồng hồ."
            logEvent("ble_connection_restored", "id=\(peripheral.identifier.uuidString)")
        } else if peripheral.state == .connecting {
            connectingDeviceID = peripheral.identifier
            connectionNote = "iOS đang khôi phục yêu cầu kết nối BLE…"
        } else {
            connectionNote = "Đã khôi phục thiết bị đã chọn; BLE hiện chưa kết nối."
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let isNew = !devices.contains(where: { $0.id == peripheral.identifier })
        addCandidate(peripheral, rssi: RSSI.intValue, advertisedName: name)
        if isNew { logEvent("device_discovered", "name=\(peripheral.name ?? name ?? "Unknown"); id=\(peripheral.identifier.uuidString); rssi=\(RSSI)") }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard activePeripheral?.identifier == peripheral.identifier else {
            logEvent("did_connect_ignored", "unexpected id=\(peripheral.identifier.uuidString)")
            return
        }
        logEvent("did_connect", "name=\(peripheral.name ?? "Unknown"); id=\(peripheral.identifier.uuidString)")
        activePeripheral = peripheral
        activePeripheralID = peripheral.identifier
        activeDeviceName = peripheral.name ?? activeDeviceName
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: Self.preferredPeripheralKey)
        isConnecting = false
        connectingDeviceID = nil
        isConnected = true
        if pendingNavigation != nil { isNavigationConnectionRequested = true }
        peripheral.delegate = self
        connectedName = peripheral.name ?? "Thiết bị Bluetooth"
        connectionNote = "Đã kết nối BLE với Mi Band 9. Đã lưu nhận diện đồng hồ trên iPhone."
        channelNote = "Chưa kiểm tra FE95. Đang ưu tiên xác nhận và duy trì BLE."
        applyBestImportedKeyIfPossible()
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard activePeripheral?.identifier == peripheral.identifier else {
            logEvent("did_fail_ignored", "unexpected id=\(peripheral.identifier.uuidString)")
            return
        }
        logEvent("did_fail_to_connect", "id=\(peripheral.identifier.uuidString); error=\(error?.localizedDescription ?? "nil")")
        activePeripheral = nil
        activePeripheralID = nil
        activeDeviceName = nil
        connectedName = nil
        isConnecting = false
        connectingDeviceID = nil
        isConnected = false
        isNavigationConnectionRequested = false
        connectionNote = "Không kết nối được: \(error?.localizedDescription ?? "lỗi không xác định")."
        channelNote = "Chưa đọc được GATT."
        resetProtocol()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard activePeripheral?.identifier == peripheral.identifier else {
            logEvent("did_disconnect_ignored", "unexpected id=\(peripheral.identifier.uuidString)")
            return
        }
        logEvent("did_disconnect", "id=\(peripheral.identifier.uuidString); error=\(error?.localizedDescription ?? "nil")")
        activePeripheral = nil
        activePeripheralID = nil
        activeDeviceName = nil
        connectedName = nil
        isConnecting = false
        connectingDeviceID = nil
        isConnected = false
        resetProtocol()
        isNavigationConnectionRequested = false
        connectionNote = error.map { "Đã ngắt kết nối: \($0.localizedDescription)" } ?? "Thiết bị đã ngắt kết nối."
        channelNote = "Kết nối đã đóng."
    }
}

extension BluetoothCentral: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error {
            logEvent("discover_services_failed", error.localizedDescription)
            channelNote = "Đọc dịch vụ thất bại: \(error.localizedDescription)"
            return
        }
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.xiaomiService }) else {
            logEvent("FE95_not_found", "services=\(peripheral.services?.map { $0.uuid.uuidString }.joined(separator: ",") ?? "none")")
            channelNote = "Không tìm thấy dịch vụ Xiaomi FE95."
            return
        }
        logEvent("FE95_found", "service=\(service.uuid.uuidString)")
        peripheral.discoverCharacteristics([Self.rxUUID, Self.txUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error {
            logEvent("discover_characteristics_failed", error.localizedDescription)
            channelNote = "Đọc đặc tính thất bại: \(error.localizedDescription)"
            return
        }
        let characteristics = service.characteristics ?? []
        rxCharacteristic = characteristics.first(where: { $0.uuid == Self.rxUUID })
        txCharacteristic = characteristics.first(where: { $0.uuid == Self.txUUID })
        logEvent("characteristics_discovered", "RX=\(rxCharacteristic != nil); TX=\(txCharacteristic != nil); UUIDs=\(characteristics.map { $0.uuid.uuidString }.joined(separator: ","))")
        guard let rx = rxCharacteristic, let tx = txCharacteristic else {
            channelNote = "FE95 có mặt nhưng thiếu RX 005E hoặc TX 005F."
            return
        }
        if tx.properties.contains(.writeWithoutResponse) {
            txWriteType = .withoutResponse
        } else if tx.properties.contains(.write) {
            txWriteType = .withResponse
        } else {
            channelNote = "TX 005F không có quyền ghi."
            return
        }
        let rxReady = rx.properties.contains(.notify) || rx.properties.contains(.indicate)
        guard rxReady else {
            channelNote = "RX 005E không hỗ trợ notify/indicate."
            return
        }
        channelNote = "Tìm thấy kênh BLE V2 FE95 / 005E / 005F. Đang bật nhận dữ liệu…"
        logEvent("rx_tx_found", "enabling RX notify")
        peripheral.setNotifyValue(true, for: rx)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == Self.rxUUID else { return }
        if let error {
            logEvent("rx_notify_failed", error.localizedDescription)
            channelNote = "Không bật được RX notify: \(error.localizedDescription)"
            return
        }
        guard characteristic.isNotifying else {
            logEvent("rx_notify_inactive", "isNotifying=false")
            return
        }
        logEvent("rx_notify_enabled", "RX 005E")
        channelNote = "RX notify đã bật. Đang khởi tạo phiên Xiaomi V2…"
        startSession()
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error {
            connectionNote = "Nhận dữ liệu BLE lỗi: \(error.localizedDescription)"
            return
        }
        guard characteristic.uuid == Self.rxUUID, let value = characteristic.value else { return }
        receive(value)
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == Self.txUUID, txWriteType == .withResponse else { return }
        awaitingWriteResponse = false
        if let error {
            connectionNote = "Ghi BLE lỗi: \(error.localizedDescription)"
        } else {
            pumpWrites()
        }
    }

    func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {
        pumpWrites()
    }
}
