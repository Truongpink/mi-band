import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct DeviceScreen: View {
    @ObservedObject var folderStore: MiFitnessFolderStore
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var showFolderPicker = false
    @State private var showFilePicker = false
    @State private var showLogAlert = false
    @State private var logAlertMessage = ""
    @State private var pickerDiagnostic = "Chưa mở trình chọn file Auth Key."

    private func statusLine(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.footnote)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                Image(systemName: folderStore.hasSelectedFolder ? "doc.badge.gearshape" : "doc")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(.blue)
                Text(folderStore.hasSelectedFolder ? "Dữ liệu Mi Fitness" : "Chọn manifest.sqlite")
                    .font(.title2.weight(.bold))
                Text(folderStore.folderStatus)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(pickerDiagnostic)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)
                if let name = folderStore.folderName {
                    Label(name, systemImage: "folder.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                }
                Button {
                    pickerDiagnostic = "Đã yêu cầu iOS mở trình chọn thư mục Mi Fitness."
                    showFolderPicker = true
                } label: {
                    Label(folderStore.hasSelectedFolder ? "Chọn lại thư mục Mi Fitness" : "Cách 1: Chọn thư mục Mi Fitness", systemImage: "folder")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    pickerDiagnostic = "Đã yêu cầu iOS mở trình chọn file manifest.sqlite."
                    showFilePicker = true
                } label: {
                    Label("Cách 2: Chọn manifest.sqlite + WAL", systemImage: "doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 46)
                }
                .buttonStyle(.bordered)
                if folderStore.hasSelectedFolder {
                    Button {
                        bluetooth.rescanSavedMiFitnessFolder()
                    } label: {
                        Label("Đọc lại manifest.sqlite", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        folderStore.forgetFolder()
                        bluetooth.forgetMiFitnessFolder()
                    } label: {
                        Label("Quên thư mục Mi Fitness", systemImage: "trash")
                    }
                }
                Text("Trong Files, mở Mi Fitness → MHWCahe → mã tài khoản Xiaomi → VirtualDevice_registerList. Chọn manifest.sqlite và chọn thêm manifest.sqlite-wal nếu file này xuất hiện. MiBand sẽ nhập bản sao tạm của các file đã chọn, ghép WAL với SQLite rồi đọc Auth Key. Cách chọn cả thư mục Mi Fitness vẫn được giữ riêng.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                GroupBox("Kết nối Bluetooth Mi Band") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(bluetooth.stateText)
                            .font(.footnote)
                        HStack {
                            Button {
                                bluetooth.startWatchScan()
                            } label: {
                                Label(bluetooth.isScanning ? "Quét lại" : "Tìm đồng hồ đã kết nối", systemImage: "dot.radiowaves.left.and.right")
                            }
                            .buttonStyle(.borderedProminent)

                            if bluetooth.isScanning {
                                Button("Dừng") { bluetooth.stopScan() }
                                    .buttonStyle(.bordered)
                            }
                        }

                        if bluetooth.devices.isEmpty {
                            Text("Chưa có thiết bị BLE. Hãy bật Bluetooth và đặt Mi Band gần iPhone.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(bluetooth.devices) { device in
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(device.name)
                                            .font(.subheadline.weight(.semibold))
                                        Text("RSSI: \(device.rssi.map { String($0) } ?? "—") dBm")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button {
                                        bluetooth.connect(device)
                                    } label: {
                                        if bluetooth.connectingDeviceID == device.id {
                                            ProgressView()
                                                .frame(minWidth: 72)
                                        } else {
                                            Text(
                                                bluetooth.activePeripheralID == device.id
                                                    ? (bluetooth.isAuthenticated ? "Đã xác thực" : bluetooth.isConnected ? "BLE đã mở" : "Kết nối")
                                                    : "Kết nối"
                                            )
                                            .frame(minWidth: 72)
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                    .disabled(
                                        bluetooth.connectingDeviceID == device.id ||
                                        (bluetooth.activePeripheralID == device.id && bluetooth.isConnected)
                                    )
                                }
                                Divider()
                            }
                        }

                        Divider()
                        statusLine("BLE", bluetooth.connectionNote)
                        statusLine("Xiaomi FE95", bluetooth.channelNote)
                        statusLine("Xác thực", bluetooth.authStatus)
                        statusLine("Mi Fitness", bluetooth.keyImportStatus)

                        DisclosureGroup("Nhật ký kết nối BLE (\(bluetooth.diagnosticEvents.count))") {
                            Button {
                                guard !bluetooth.diagnosticEvents.isEmpty else {
                                    logAlertMessage = "Chưa có nhật ký để sao chép."
                                    showLogAlert = true
                                    return
                                }
                                UIPasteboard.general.string = bluetooth.diagnosticEvents.joined(separator: "\n")
                                logAlertMessage = "Đã sao chép toàn bộ nhật ký (\(bluetooth.diagnosticEvents.count) sự kiện)."
                                showLogAlert = true
                            } label: {
                                Label("Sao chép toàn bộ nhật ký", systemImage: "doc.on.doc")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.bordered)

                            if bluetooth.diagnosticEvents.isEmpty {
                                Text("Chưa có sự kiện. Hãy quét và thử kết nối Mi Band 9.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                ScrollView {
                                    LazyVStack(alignment: .leading, spacing: 6) {
                                        ForEach(Array(bluetooth.diagnosticEvents.suffix(30).enumerated()), id: \.offset) { item in
                                            Text(item.element)
                                                .font(.system(.caption2, design: .monospaced))
                                                .textSelection(.enabled)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                    }
                                }
                                .frame(maxHeight: 190)
                            }
                        }
                        .font(.footnote.weight(.semibold))

                        if let battery = bluetooth.batteryLevel {
                            Label("Pin thực tế: \(battery)%", systemImage: "battery.100percent")
                                .font(.subheadline.weight(.semibold))
                        }
                        if let model = bluetooth.deviceModel {
                            statusLine("Model", model)
                        }
                        if let firmware = bluetooth.firmwareVersion {
                            statusLine("Firmware", firmware)
                        }
                        if bluetooth.isConnected || bluetooth.isConnecting {
                            Button(role: .destructive) {
                                bluetooth.disconnect()
                            } label: {
                                Label(bluetooth.isConnecting ? "Hủy yêu cầu kết nối" : "Ngắt kết nối", systemImage: "xmark.circle")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                }
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Kết nối đồng hồ")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showFolderPicker) {
                MiFitnessFolderPicker(
                    allowsMultipleSelection: false,
                    asCopy: false,
                    onPick: { urls in
                        showFolderPicker = false
                        guard let url = urls.first else {
                            bluetooth.reportKeyImportError("Files không trả về thư mục Mi Fitness.")
                            return
                        }
                        pickerDiagnostic = "iOS đã bàn giao thư mục ‘\(url.lastPathComponent)’. Đang kiểm tra quyền truy cập…"
                        folderStore.selectFolder(url)
                        pickerDiagnostic = "Đã nhận ‘\(url.lastPathComponent)’. Trạng thái: \(folderStore.folderStatus)"
                        if folderStore.hasSelectedFolder {
                            bluetooth.importMiFitnessFolder(from: url)
                        } else {
                            bluetooth.reportKeyImportError("Chưa được cấp quyền truy cập thư mục \(url.lastPathComponent).")
                        }
                    },
                    onCancel: {
                        showFolderPicker = false
                        pickerDiagnostic = "Đã hủy chọn thư mục Mi Fitness."
                    }
                )
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showFilePicker) {
                MiFitnessFolderPicker(
                    contentTypes: [.data],
                    allowsMultipleSelection: true,
                    asCopy: true,
                    onPick: { urls in
                        showFilePicker = false
                        let names = urls.map(\.lastPathComponent).sorted()
                        pickerDiagnostic = "Đã nhận bản sao: \(names.joined(separator: ", ")). Đang xử lý manifest và WAL…"
                        guard names.contains("manifest.sqlite") else {
                            bluetooth.reportKeyImportError("Cần chọn đúng manifest.sqlite; nếu có manifest.sqlite-wal, hãy chọn kèm.")
                            return
                        }
                        bluetooth.importMiFitnessManifestFiles(from: urls)
                    },
                    onCancel: {
                        showFilePicker = false
                        pickerDiagnostic = "Đã hủy chọn file manifest.sqlite."
                    }
                )
                .ignoresSafeArea()
            }
            .alert("Nhật ký kết nối BLE", isPresented: $showLogAlert) {
                Button("Đóng", role: .cancel) {}
            } message: {
                Text(logAlertMessage)
            }
        }
    }
}

// MARK: - Native iOS folder picker

private struct MiFitnessFolderPicker: UIViewControllerRepresentable {
    var contentTypes: [UTType] = [.folder]
    var allowsMultipleSelection = false
    var asCopy = false
    let onPick: ([URL]) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: asCopy)
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {
        context.coordinator.onPick = onPick
        context.coordinator.onCancel = onCancel
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onPick: ([URL]) -> Void
        var onCancel: () -> Void

        init(onPick: @escaping ([URL]) -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !urls.isEmpty else {
                onCancel()
                return
            }
            onPick(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onCancel()
        }
    }
}

// MARK: - Native iOS SQLite manifest picker presenter

/// Presents the system SQLite file picker from a real UIKit view controller.
/// This avoids embedding UIDocumentPickerViewController as the root of a SwiftUI sheet.
private struct MiFitnessManifestPickerPresenter: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (URL) -> Void
    let onCancel: () -> Void
    let onEvent: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIViewController {
        let presenter = UIViewController()
        presenter.view.isUserInteractionEnabled = false
        presenter.view.backgroundColor = .clear
        return presenter
    }

    func updateUIViewController(_ presenter: UIViewController, context: Context) {
        context.coordinator.parent = self
        guard isPresented else { return }
        context.coordinator.presentPicker(from: presenter)
    }

    static func dismantleUIViewController(_ presenter: UIViewController, coordinator: Coordinator) {
        // SwiftUI calls dismantle while tearing down its view graph. Do not
        // invoke callbacks that mutate SwiftUI state from this lifecycle hook.
        // The active document picker remains retained by Coordinator.
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        // UIDocumentPickerViewController.delegate is weak. Keep the coordinator
        // alive independently of SwiftUI's representable lifecycle until the
        // picker reports selection or cancellation.
        private static var activeCoordinator: Coordinator?

        var parent: MiFitnessManifestPickerPresenter
        private weak var presenter: UIViewController?
        private var picker: UIDocumentPickerViewController?
        private var isPresentationPending = false

        init(parent: MiFitnessManifestPickerPresenter) {
            self.parent = parent
        }

        func presentPicker(from presenter: UIViewController) {
            guard picker == nil, !isPresentationPending else { return }
            self.presenter = presenter
            isPresentationPending = true

            // Wait until SwiftUI has attached the representable to a real window.
            DispatchQueue.main.async { [weak self, weak presenter] in
                guard let self else { return }
                self.isPresentationPending = false
                guard let presenter,
                      let window = presenter.view.window,
                      self.parent.isPresented,
                      self.picker == nil,
                      let root = window.rootViewController else {
                    self.parent.onEvent("Không tìm được view controller gốc trong cửa sổ iOS.")
                    return
                }

                // Present from the window's visible root controller, not from the
                // zero-sized child controller embedded in SwiftUI's view hierarchy.
                let anchor = Self.topViewController(from: root)
                guard anchor.viewIfLoaded?.window != nil,
                      anchor.presentedViewController == nil else {
                    self.parent.onEvent("View controller chính chưa sẵn sàng để mở Files.")
                    return
                }

                let documentPicker = UIDocumentPickerViewController(
                    forOpeningContentTypes: [UTType.folder],
                    asCopy: false
                )
                documentPicker.allowsMultipleSelection = false
                // Match the full-screen presentation used by the verified UIKit
                // folder-picker example for iOS 16/17. Avoid adaptive sheet behavior.
                documentPicker.modalPresentationStyle = .overFullScreen
                documentPicker.delegate = self
                self.picker = documentPicker
                Self.activeCoordinator = self
                self.parent.onEvent("Picker created; Coordinator được giữ sống; delegate đã gắn.")
                anchor.present(documentPicker, animated: true) {
                    self.parent.onEvent("Files đã được trình bày. Hãy chọn thư mục Mi Fitness rồi nhấn Mở.")
                }
            }
        }

        private static func topViewController(from root: UIViewController) -> UIViewController {
            if let presented = root.presentedViewController {
                return topViewController(from: presented)
            }
            if let navigation = root as? UINavigationController,
               let visible = navigation.visibleViewController {
                return topViewController(from: visible)
            }
            if let tab = root as? UITabBarController,
               let selected = tab.selectedViewController {
                return topViewController(from: selected)
            }
            return root
        }

        private func endPickerSession() {
            picker = nil
            if Self.activeCoordinator === self {
                Self.activeCoordinator = nil
            }
        }

        func documentPicker(
            _ controller: UIDocumentPickerViewController,
            didPickDocumentsAt urls: [URL]
        ) {
            guard let folderURL = urls.first else {
                finish(cancelled: true)
                return
            }
            endPickerSession()
            parent.isPresented = false
            parent.onEvent("Delegate đã nhận URL thư mục: \(folderURL.lastPathComponent).")
            parent.onPick(folderURL)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            finish(cancelled: true)
        }

        private func finish(cancelled: Bool) {
            endPickerSession()
            parent.isPresented = false
            if cancelled { parent.onCancel() }
        }
    }
}

// MARK: - Watch overview (Mi Fitness folder)

struct WatchOverviewScreen: View {
    @ObservedObject var folderStore: MiFitnessFolderStore
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var showConnectionSheet = false
    @State private var showCustomizationSheet = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .center) {
                        Text("Đồng hồ")
                            .font(.system(size: 34, weight: .bold))
                        Spacer(minLength: 8)
                        Button {
                            showConnectionSheet = true
                        } label: {
                            HStack(spacing: 8) {
                                Text("B")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 24, height: 24)
                                    .background(Color.orange, in: Circle())
                                Text("Bands").font(.headline)
                                Image(systemName: "chevron.down").font(.caption.weight(.bold))
                            }
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.white, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Quản lý kết nối đồng hồ")
                        .accessibilityHint("Mở màn hình quét và kết nối Mi Band")
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text(bluetooth.connectedName ?? (bluetooth.isAuthenticated ? "Xiaomi Smart Band 9" : "Chưa kết nối đồng hồ"))
                            .font(.system(size: 20, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 8)
                        Button {
                            showConnectionSheet = true
                        } label: {
                            HStack(spacing: 6) {
                                Text(bluetooth.isAuthenticated ? "Đã kết nối" : bluetooth.isConnected ? "BLE đã mở" : "Chưa kết nối")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(bluetooth.isAuthenticated ? Color.secondary : Color.secondary)
                                Image(systemName: "ellipsis.circle")
                                    .font(.body)
                                    .foregroundStyle(.blue)
                            }
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                    }

                    HStack(alignment: .top, spacing: 12) {
                        BandOverviewPreview()
                            .frame(width: 112, height: 248)
                        LazyVGrid(columns: columns, spacing: 12) {
                            OverviewMetricCard(title: "Pin", value: bluetooth.batteryLevel.map { "\($0)%" } ?? "—", symbol: "battery.100", tint: .green)
                            Button { showCustomizationSheet = true } label: {
                                OverviewMetricCard(title: "Tùy chỉnh\ngiao diện", value: "", symbol: "paintbrush.pointed.fill", tint: .orange, showsChevron: true)
                            }
                            .buttonStyle(.plain)
                            OverviewMetricCard(title: "Ứng dụng", value: "—", symbol: "square.grid.2x2.fill", tint: .blue, showsChevron: true)
                            OverviewMetricCard(title: "Bộ nhớ", value: "—", symbol: "externaldrive.fill", tint: .purple)
                        }
                    }

                    HStack(spacing: 14) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(.gray, in: Circle())
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Phần mềm").font(.subheadline).foregroundStyle(.secondary)
                            Text(bluetooth.firmwareVersion ?? "Chưa đọc phiên bản")
                                .font(.headline)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24))

                    Button { showConnectionSheet = true } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.title3)
                            Text("Kiểm tra cập nhật Gnavi")
                                .font(.headline)
                            Spacer()
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button { showConnectionSheet = true } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "questionmark.circle")
                                .font(.title3)
                            Text("Hướng dẫn kết nối")
                                .font(.headline)
                            Spacer()
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Text("Mi Fitness không đồng bộ được? Vuốt tắt rồi mở lại Mi Fitness.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.light)
        .environment(\.colorScheme, .light)
        .sheet(isPresented: $showConnectionSheet) {
            DeviceScreen(folderStore: folderStore, bluetooth: bluetooth)
                .preferredColorScheme(.light)
        }
        .sheet(isPresented: $showCustomizationSheet) {
            WatchCustomizationScreen(deviceName: bluetooth.connectedName ?? "Xiaomi Smart Band 9")
                .preferredColorScheme(.light)
        }
    }
}

private struct BandOverviewPreview: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 42)
                .fill(Color.black)
                .overlay {
                    RoundedRectangle(cornerRadius: 42)
                        .stroke(Color(white: 0.28), lineWidth: 3)
                }

            VStack(spacing: 10) {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    Text(context.date, format: .dateTime.hour().minute())
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 4)
                Image(systemName: "applewatch")
                    .font(.system(size: 42, weight: .light))
                    .foregroundStyle(.white.opacity(0.9))
                Text("Mi Band 9")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Xiaomi")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer(minLength: 4)
            }
            .padding(.vertical, 24)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Minh họa Xiaomi Smart Band 9")
    }
}

private struct OverviewMetricCard: View {
    let title: String
    let value: String
    let symbol: String
    let tint: Color
    var showsChevron: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(tint, in: Circle())
                Spacer(minLength: 4)
                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            if value.isEmpty {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 24))
    }
}


// MARK: - Watch customization (Phase 5)

private enum WatchCustomizationTab: String, CaseIterable {
    case text = "Chữ"
    case map = "Bản đồ"
}

private struct WatchCustomizationScreen: View {
    let deviceName: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage("watch.customization.mapQuality") private var mapQuality = "Sắc nét"
    @AppStorage("watch.customization.mapZoom") private var mapZoom = "Gần"
    @AppStorage("watch.customization.routeColor") private var routeColor = "blue"
    @AppStorage("watch.customization.turnColor") private var turnColor = "pink"
    @AppStorage("watch.customization.locationIcon") private var locationIcon = "location.north.fill"
    @AppStorage("watch.customization.turnArrowScale") private var turnArrowScale = 1.5
    @AppStorage("watch.customization.distanceScale") private var distanceScale = 1.3
    @AppStorage("watch.customization.streetScale") private var streetScale = 1.3
    @AppStorage("watch.customization.etaScale") private var etaScale = 0.9
    @AppStorage("watch.customization.backgroundScale") private var backgroundScale = 0.6
    @AppStorage("watch.customization.speedScale") private var speedScale = 1.2
    @AppStorage("watch.customization.speedLimitScale") private var speedLimitScale = 1.45
    @AppStorage("watch.customization.cameraScale") private var cameraScale = 1.0
    @AppStorage("watch.customization.clockScale") private var clockScale = 1.75
    @AppStorage("watch.customization.positionScale") private var positionScale = 1.0
    @AppStorage("watch.customization.showCurrentTime") private var showCurrentTime = true
    @AppStorage("watch.customization.showETA") private var showETA = true
    @AppStorage("watch.customization.showSpeedAndLimit") private var showSpeedAndLimit = true
    @AppStorage("watch.customization.showCamera") private var showCamera = true
    @AppStorage("watch.customization.positionOffsetX") private var positionOffsetX = 0.0
    @AppStorage("watch.customization.positionOffsetY") private var positionOffsetY = 0.0

    @State private var selectedTab: WatchCustomizationTab = .text

    private let palette: [(id: String, color: Color)] = [
        ("blue", .blue), ("green", .green), ("purple", .purple),
        ("orange", .orange), ("red", .red)
    ]
    private let turnPalette: [(id: String, color: Color)] = [
        ("white", .white), ("yellow", .yellow), ("orange", .orange),
        ("green", .green), ("pink", .pink)
    ]
    private let locationIcons: [(title: String, symbol: String)] = [
        ("Mũi tên", "location.north.fill"),
        ("Chấm tròn", "record.circle.fill"),
        ("Xe đạp", "bicycle"),
        ("Mô tô", "motorcycle"),
        ("Xe thể thao", "car.side.fill"),
        ("SUV", "car.rear.fill"),
        ("Bán tải", "truck.pickup.fill")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("Kiểu tùy chỉnh", selection: $selectedTab) {
                        ForEach(WatchCustomizationTab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    HStack(alignment: .top, spacing: 14) {
                        WatchCustomizationPreview(
                            tab: selectedTab,
                            routeColor: color(for: routeColor),
                            turnColor: color(for: turnColor),
                            locationIcon: locationIcon,
                            turnScale: turnArrowScale,
                            distanceScale: distanceScale,
                            streetScale: streetScale,
                            clockScale: clockScale,
                    mapQuality: mapQuality,
                    mapZoom: mapZoom,
                    etaScale: etaScale,
                    backgroundScale: backgroundScale,
                    speedScale: speedScale,
                    speedLimitScale: speedLimitScale,
                    cameraScale: cameraScale,
                    positionScale: positionScale,
                    showCurrentTime: showCurrentTime,
                    showETA: showETA,
                    showSpeedAndLimit: showSpeedAndLimit,
                    showCamera: showCamera,
                    positionOffsetX: $positionOffsetX,
                    positionOffsetY: $positionOffsetY
                        )
                        .frame(width: 150, height: 370)

                        VStack(spacing: 12) {
                            if selectedTab == .text {
                                NavigationLink {
                                    sizeAndPositionScreen
                                } label: {
                                    customizationRow("Cỡ & vị trí", detail: "Mặc định", symbol: "textformat.size", tint: .orange)
                                }
                                .buttonStyle(.plain)
                                NavigationLink {
                                    infoSettingsScreen
                                } label: {
                                    customizationRow("Thông tin", detail: "Giờ · Giờ đến", symbol: "clock", tint: .cyan)
                                }
                                .buttonStyle(.plain)
                                NavigationLink {
                                    speedSettingsScreen
                                } label: {
                                    customizationRow("Tốc độ", detail: "Tốc độ · Camera", symbol: "speedometer", tint: .red)
                                }
                                .buttonStyle(.plain)
                            } else {
                                NavigationLink {
                                    mapSettingsScreen
                                } label: {
                                    customizationRow("Bản đồ", detail: "\(mapQuality) · \(mapZoom)", symbol: "map", tint: .blue)
                                }
                                .buttonStyle(.plain)
                                NavigationLink {
                                    sizeAndPositionScreen
                                } label: {
                                    customizationRow("Cỡ & vị trí", detail: "Mặc định", symbol: "textformat.size", tint: .orange)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    Button(role: .destructive) {
                        restoreDefaults()
                    } label: {
                        Text("Khôi phục mặc định")
                            .font(.headline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)

                    Text("Các lựa chọn được lưu trên iPhone và cập nhật bản xem trước. Việc gửi cấu hình hiển thị xuống vòng cần giao thức thiết bị được xác minh ở giai đoạn tích hợp.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)
                }
                .padding(.vertical, 16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Tùy chỉnh giao diện")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Tùy chỉnh giao diện").font(.headline)
                        Text(deviceName).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .tint(.blue)
        .preferredColorScheme(.light)
    }

    private var mapSettingsScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                WatchCustomizationPreview(
                    tab: .map,
                    routeColor: color(for: routeColor),
                    turnColor: color(for: turnColor),
                    locationIcon: locationIcon,
                    turnScale: turnArrowScale,
                    distanceScale: distanceScale,
                    streetScale: streetScale,
                    clockScale: clockScale,
                    mapQuality: mapQuality,
                    mapZoom: mapZoom,
                    etaScale: etaScale,
                    backgroundScale: backgroundScale,
                    speedScale: speedScale,
                    speedLimitScale: speedLimitScale,
                    cameraScale: cameraScale,
                    positionScale: positionScale,
                    showCurrentTime: showCurrentTime,
                    showETA: showETA,
                    showSpeedAndLimit: showSpeedAndLimit,
                    showCamera: showCamera,
                    positionOffsetX: $positionOffsetX,
                    positionOffsetY: $positionOffsetY
                )
                .frame(height: 250)
                .padding(.horizontal, 80)

                VStack(alignment: .leading, spacing: 14) {
                    settingTitle("Độ nét bản đồ")
                    optionPicker(["Tiết kiệm", "Cân bằng", "Sắc nét"], selection: $mapQuality)
                    Divider()
                    settingTitle("Mức zoom")
                    optionPicker(["Rộng", "Chuẩn", "Gần"], selection: $mapZoom)
                }
                .padding(18)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 16) {
                    settingTitle("Trên bản đồ")
                    settingTitle("Đường đi")
                    colorPicker(palette, selection: $routeColor)
                    Divider()
                    settingTitle("Mũi tên ở cua")
                    colorPicker(turnPalette, selection: $turnColor)
                }
                .padding(18)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 14) {
                    settingTitle("Biểu tượng vị trí")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], spacing: 12) {
                        ForEach(locationIcons, id: \.symbol) { item in
                            Button {
                                locationIcon = item.symbol
                            } label: {
                                VStack(spacing: 7) {
                                    Image(systemName: item.symbol)
                                        .font(.title2)
                                        .frame(height: 32)
                                    Text(item.title).font(.caption)
                                }
                                .foregroundStyle(locationIcon == item.symbol ? .blue : .secondary)
                                .frame(maxWidth: .infinity, minHeight: 76)
                                .background(locationIcon == item.symbol ? Color.blue.opacity(0.1) : Color.clear, in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Bản đồ")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var infoSettingsScreen: some View {
        ScrollView {
            VStack(spacing: 16) {
                WatchCustomizationPreview(
                    tab: .text,
                    routeColor: color(for: routeColor),
                    turnColor: color(for: turnColor),
                    locationIcon: locationIcon,
                    turnScale: turnArrowScale,
                    distanceScale: distanceScale,
                    streetScale: streetScale,
                    clockScale: clockScale,
                    mapQuality: mapQuality,
                    mapZoom: mapZoom,
                    etaScale: etaScale,
                    backgroundScale: backgroundScale,
                    speedScale: speedScale,
                    speedLimitScale: speedLimitScale,
                    cameraScale: cameraScale,
                    positionScale: positionScale,
                    showCurrentTime: showCurrentTime,
                    showETA: showETA,
                    showSpeedAndLimit: showSpeedAndLimit,
                    showCamera: showCamera,
                    positionOffsetX: $positionOffsetX,
                    positionOffsetY: $positionOffsetY
                )
                .frame(height: 250)
                .padding(.horizontal, 80)

                VStack(spacing: 0) {
                    Toggle("Giờ hiện tại", isOn: $showCurrentTime)
                        .padding(.vertical, 16)
                    Divider()
                    Toggle("Giờ đến và quãng đường", isOn: $showETA)
                        .padding(.vertical, 16)
                }
                .font(.system(size: 17, weight: .medium))
                .padding(.horizontal, 20)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Thông tin")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var speedSettingsScreen: some View {
        ScrollView {
            VStack(spacing: 16) {
                WatchCustomizationPreview(
                    tab: .text,
                    routeColor: color(for: routeColor),
                    turnColor: color(for: turnColor),
                    locationIcon: locationIcon,
                    turnScale: turnArrowScale,
                    distanceScale: distanceScale,
                    streetScale: streetScale,
                    clockScale: clockScale,
                    mapQuality: mapQuality,
                    mapZoom: mapZoom,
                    etaScale: etaScale,
                    backgroundScale: backgroundScale,
                    speedScale: speedScale,
                    speedLimitScale: speedLimitScale,
                    cameraScale: cameraScale,
                    positionScale: positionScale,
                    showCurrentTime: showCurrentTime,
                    showETA: showETA,
                    showSpeedAndLimit: showSpeedAndLimit,
                    showCamera: showCamera,
                    positionOffsetX: $positionOffsetX,
                    positionOffsetY: $positionOffsetY
                )
                .frame(height: 250)
                .padding(.horizontal, 80)

                VStack(spacing: 0) {
                    Toggle("Tốc độ và biển giới hạn", isOn: $showSpeedAndLimit)
                        .padding(.vertical, 16)
                    Divider()
                    Toggle("Camera", isOn: $showCamera)
                        .padding(.vertical, 16)
                }
                .font(.system(size: 17, weight: .medium))
                .padding(.horizontal, 20)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Tốc độ")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sizeAndPositionScreen: some View {
        ScrollView {
            VStack(spacing: 16) {
                WatchCustomizationPreview(
                    tab: selectedTab,
                    routeColor: color(for: routeColor),
                    turnColor: color(for: turnColor),
                    locationIcon: locationIcon,
                    turnScale: turnArrowScale,
                    distanceScale: distanceScale,
                    streetScale: streetScale,
                    clockScale: clockScale,
                    mapQuality: mapQuality,
                    mapZoom: mapZoom,
                    etaScale: etaScale,
                    backgroundScale: backgroundScale,
                    speedScale: speedScale,
                    speedLimitScale: speedLimitScale,
                    cameraScale: cameraScale,
                    positionScale: positionScale,
                    showCurrentTime: showCurrentTime,
                    showETA: showETA,
                    showSpeedAndLimit: showSpeedAndLimit,
                    showCamera: showCamera,
                    positionOffsetX: $positionOffsetX,
                    positionOffsetY: $positionOffsetY
                )
                .frame(height: 260)
                .padding(.horizontal, 90)

                Text("Điều chỉnh kích thước bằng thanh trượt hoặc kéo trực tiếp nội dung trên bản xem trước để đổi vị trí. Các thay đổi được lưu tự động.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 0) {
                    scaleRow("Mũi tên rẽ", value: $turnArrowScale)
                    scaleRow("Khoảng cách", value: $distanceScale)
                    scaleRow("Tên đường", value: $streetScale)
                    scaleRow("Giờ đến và quãng đường", value: $etaScale)
                    scaleRow("Nền bảng chỉ đường", value: $backgroundScale)
                }
                .padding(.horizontal, 16)
                .background(.white, in: RoundedRectangle(cornerRadius: 22))

                VStack(spacing: 0) {
                    scaleRow("Tốc độ", value: $speedScale)
                    scaleRow("Biển giới hạn", value: $speedLimitScale)
                    scaleRow("Camera", value: $cameraScale)
                    scaleRow("Giờ hiện tại", value: $clockScale)
                    scaleRow("Vị trí của bạn", value: $positionScale)
                }
                .padding(.horizontal, 16)
                .background(.white, in: RoundedRectangle(cornerRadius: 22))
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Cỡ & vị trí")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func customizationRow(_ title: String, detail: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(tint, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
    }

    private func settingTitle(_ title: String) -> some View {
        Text(title).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
    }

    private func optionPicker(_ options: [String], selection: Binding<String>) -> some View {
        Picker("Lựa chọn", selection: selection) {
            ForEach(options, id: \.self) { Text($0).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    private func colorPicker(_ options: [(id: String, color: Color)], selection: Binding<String>) -> some View {
        HStack(spacing: 14) {
            ForEach(options, id: \.id) { item in
                Button {
                    selection.wrappedValue = item.id
                } label: {
                    Circle()
                        .fill(item.color)
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(selection.wrappedValue == item.id ? Color.blue : Color.black.opacity(0.12), lineWidth: selection.wrappedValue == item.id ? 3 : 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func scaleRow(_ title: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.body.weight(.medium))
                Spacer()
                Text("\(Int(value.wrappedValue * 100))%")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: value, in: 0.5...2.0, step: 0.05)
            Divider()
        }
        .padding(.vertical, 8)
    }

    private func color(for key: String) -> Color {
        switch key {
        case "green": return .green
        case "purple": return .purple
        case "orange": return .orange
        case "red": return .red
        case "yellow": return .yellow
        case "white": return .white
        case "pink": return .pink
        default: return .blue
        }
    }

    private func restoreDefaults() {
        mapQuality = "Sắc nét"
        mapZoom = "Gần"
        routeColor = "blue"
        turnColor = "pink"
        locationIcon = "location.north.fill"
        turnArrowScale = 1.5
        distanceScale = 1.3
        streetScale = 1.3
        etaScale = 0.9
        backgroundScale = 0.6
        speedScale = 1.2
        speedLimitScale = 1.45
        cameraScale = 1.0
        clockScale = 1.75
        positionScale = 1.0
        showCurrentTime = true
        showETA = true
        showSpeedAndLimit = true
        showCamera = true
        positionOffsetX = 0
        positionOffsetY = 0
    }
}

private struct WatchCustomizationPreview: View {
    let tab: WatchCustomizationTab
    let routeColor: Color
    let turnColor: Color
    let locationIcon: String
    let turnScale: Double
    let distanceScale: Double
    let streetScale: Double
    let clockScale: Double
    let mapQuality: String
    let mapZoom: String
    let etaScale: Double
    let backgroundScale: Double
    let speedScale: Double
    let speedLimitScale: Double
    let cameraScale: Double
    let positionScale: Double
    let showCurrentTime: Bool
    let showETA: Bool
    let showSpeedAndLimit: Bool
    let showCamera: Bool
    @Binding var positionOffsetX: Double
    @Binding var positionOffsetY: Double
    @GestureState private var dragTranslation: CGSize = .zero

    private var mapLineWidth: CGFloat {
        switch mapQuality {
        case "Tiết kiệm": return 3
        case "Cân bằng": return 4
        default: return 5
        }
    }

    private var mapZoomFactor: CGFloat {
        switch mapZoom {
        case "Rộng": return 0.82
        case "Chuẩn": return 0.92
        default: return 1.0
        }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                RoundedRectangle(cornerRadius: 38)
                    .fill(Color.black)
                    .overlay(RoundedRectangle(cornerRadius: 38).stroke(Color(white: 0.25), lineWidth: 3))

                if tab == .map {
                    GeometryReader { map in
                        Path { path in
                            let centerX = map.size.width * 0.5
                            let bendY = map.size.height * (0.48 + (1 - mapZoomFactor) * 0.18)
                            path.move(to: CGPoint(x: centerX, y: map.size.height * 0.95))
                            path.addLine(to: CGPoint(x: centerX, y: bendY))
                            path.addLine(to: CGPoint(x: map.size.width * (0.28 + (1 - mapZoomFactor) * 0.18), y: bendY))
                        }
                        .stroke(routeColor, style: StrokeStyle(lineWidth: mapLineWidth, lineCap: .round, lineJoin: .round))
                        Circle().fill(.white)
                            .frame(width: 24 * positionScale, height: 24 * positionScale)
                            .overlay(Image(systemName: locationIcon).font(.system(size: 12 * positionScale)).foregroundStyle(.blue))
                            .position(x: map.size.width * 0.5, y: map.size.height * 0.68)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 34))
                }

                VStack(spacing: 5) {
                    if showCurrentTime {
                        Text("10:24")
                            .font(.system(size: max(9, 10 * clockScale), weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.turn.up.left")
                        .font(.system(size: max(24, 34 * turnScale), weight: .bold))
                        .foregroundStyle(turnColor)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("150 m")
                        .font(.system(size: max(15, 21 * distanceScale), weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("Nguyễn Huệ")
                        .font(.system(size: max(10, 13 * streetScale), weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if showSpeedAndLimit {
                        HStack(spacing: 4) {
                            Text("32").font(.system(size: max(8, 10 * speedScale), weight: .bold))
                            Text("50")
                                .font(.system(size: max(8, 10 * speedLimitScale), weight: .bold))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 4))
                        }
                        .foregroundStyle(.white)
                    }
                    if showCamera {
                        Image(systemName: "video.fill")
                            .font(.system(size: max(8, 10 * cameraScale), weight: .semibold))
                            .foregroundStyle(.orange)
                    }
                    if showETA {
                        Text("2.4 km · Đến 10:31")
                            .font(.system(size: max(7, 8 * etaScale), weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(.vertical, 18)
                .padding(.horizontal, 8)
                .background {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white.opacity(min(0.18, max(0.02, backgroundScale * 0.12))))
                }
                .offset(x: positionOffsetX + dragTranslation.width, y: positionOffsetY + dragTranslation.height)
                .gesture(
                    DragGesture()
                        .updating($dragTranslation) { value, state, _ in state = value.translation }
                        .onEnded { value in
                            positionOffsetX = min(45, max(-45, positionOffsetX + value.translation.width))
                            positionOffsetY = min(70, max(-70, positionOffsetY + value.translation.height))
                        }
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 38))
        }
        .accessibilityLabel("Bản xem trước giao diện trên vòng. Kéo nội dung để điều chỉnh vị trí.")
    }
}