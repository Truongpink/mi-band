import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct DeviceScreen: View {
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var showKeyFolderPicker = false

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
                        Text("Chưa tìm thấy thiết bị FE95. Hãy bật Bluetooth và để vòng gần iPhone. iOS có thể mở kết nối cục bộ tới vòng đang được Mi Fitness kết nối; hoạt động đồng thời vẫn phụ thuộc firmware của vòng.")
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
                Section("Thiết lập tự động dẫn đường") {
                    Text("Thiết lập lần đầu: kết nối vòng tại đây. Nếu Auth Key đã lưu trong Keychain, MiBand sẽ tự nạp; nếu chưa, hãy nhập hoặc lấy khóa từ Mi Fitness và xác thực. Sau khi đã chọn vòng một lần, các hành trình sau sẽ tự kết nối cục bộ để gửi chỉ dẫn rồi đóng phiên khi kết thúc.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Lấy auth key từ Mi Fitness") {
                    Button {
                        bluetooth.reportKeyImportEvent("Đang chờ iOS xác nhận thư mục. Sau khi vào Mi Fitness, hãy nhấn Mở ở góc trên bên phải.")
                        showKeyFolderPicker = true
                    } label: {
                        Label("Chọn thư mục Mi Fitness", systemImage: "folder")
                    }
                    Text("Chọn nguyên thư mục Mi Fitness như hướng dẫn của G Navigation. MiBand tự tìm dữ liệu cần thiết bên trong và ghi nhớ quyền truy cập để dùng lại ở lần mở sau; không cần chọn file riêng lẻ.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(bluetooth.keyImportStatus)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ForEach(Array(bluetooth.importedKeys.enumerated()), id: \.offset) { _, key in
                        Button {
                            bluetooth.useImportedKey(key)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(key.name).foregroundStyle(.primary)
                                Text("\(key.mac ?? "Không có MAC") · \(key.masked)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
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
                    Text("Khóa 16 byte được lưu trong iPhone Keychain theo UUID thiết bị. Không gửi khóa lên GitHub hoặc chia sẻ qua tin nhắn.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Thông tin thiết bị") {
                    LabeledContent("Model", value: bluetooth.deviceModel ?? "Chưa đọc")
                    LabeledContent("Firmware", value: bluetooth.firmwareVersion ?? "Chưa đọc")
                    Text(bluetooth.deviceInfoNote)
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
            .background {
                MiFitnessFolderPickerLauncher(
                    isPresented: $showKeyFolderPicker,
                    onPick: { url in
                        bluetooth.importMiFitnessFolder(from: url)
                    },
                    onSelectionReceived: { count, url in
                        if let url {
                            bluetooth.reportKeyImportEvent("Delegate iOS đã chạy: nhận \(count) URL, thư mục ‘\(url.lastPathComponent)’. Đang đóng bộ chọn…")
                        } else {
                            bluetooth.reportKeyImportEvent("Delegate iOS đã chạy nhưng số URL nhận được là \(count), không phải 1.")
                        }
                    },
                    onCancel: {
                        bluetooth.reportKeyImportError("Anh chưa chọn thư mục Mi Fitness.")
                    }
                )
                .frame(width: 0, height: 0)
            }
        }
    }
}

/// Presents Apple's directory picker modally from a real UIKit presenter.
/// The selected URL grants recursive, security-scoped access to the chosen folder.
private struct MiFitnessFolderPickerLauncher: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (URL) -> Void
    let onSelectionReceived: (Int, URL?) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> FolderPickerPresenterController {
        FolderPickerPresenterController()
    }

    func updateUIViewController(_ presenter: FolderPickerPresenterController, context: Context) {
        context.coordinator.parent = self
        context.coordinator.presenter = presenter
        if isPresented {
            presenter.requestFolderPicker { [weak coordinator = context.coordinator] in
                coordinator?.presentPicker()
            }
        }
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: MiFitnessFolderPickerLauncher
        weak var presenter: FolderPickerPresenterController?

        init(_ parent: MiFitnessFolderPickerLauncher) {
            self.parent = parent
        }

        func presentPicker() {
            guard let presenter, presenter.presentedViewController == nil else { return }
            let picker = UIDocumentPickerViewController(
                forOpeningContentTypes: [.folder],
                asCopy: false
            )
            picker.delegate = self
            picker.allowsMultipleSelection = false
            presenter.present(picker, animated: true)
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            let selectedURL = urls.count == 1 ? urls.first : nil
            parent.onSelectionReceived(urls.count, selectedURL)
            parent.isPresented = false
            controller.dismiss(animated: true) { [weak self] in
                self?.presenter?.folderPickerDidFinish()
                if let selectedURL {
                    self?.parent.onPick(selectedURL)
                } else {
                    self?.parent.onCancel()
                }
            }
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.isPresented = false
            controller.dismiss(animated: true) { [weak self] in
                self?.presenter?.folderPickerDidFinish()
                self?.parent.onCancel()
            }
        }
    }
}

private final class FolderPickerPresenterController: UIViewController {
    private var hasPendingPresentation = false
    private var presentationAction: (() -> Void)?

    override func loadView() {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        self.view = view
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentWhenReady()
    }

    func requestFolderPicker(_ action: @escaping () -> Void) {
        guard !hasPendingPresentation, presentedViewController == nil else { return }
        hasPendingPresentation = true
        presentationAction = action
        presentWhenReady()
    }

    func folderPickerDidFinish() {
        hasPendingPresentation = false
        presentationAction = nil
    }

    private func presentWhenReady() {
        guard hasPendingPresentation,
              viewIfLoaded?.window != nil,
              presentedViewController == nil else { return }
        let action = presentationAction
        hasPendingPresentation = false
        presentationAction = nil
        action?()
    }
}


// MARK: - Watch overview (Phase 2)

struct WatchOverviewScreen: View {
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var showConnectionSheet = false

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
                        HStack(spacing: 8) {
                            Image(systemName: "applewatch")
                                .font(.headline)
                            Text("Bands")
                                .font(.headline)
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(.white, in: Capsule())
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text(bluetooth.deviceModel ?? bluetooth.connectedName ?? "Xiaomi Smart Band 9")
                            .font(.system(size: 20, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 8)
                        Label(
                            bluetooth.connectedName == nil ? "Chưa kết nối" : "Đã kết nối",
                            systemImage: bluetooth.connectedName == nil ? "ellipsis.circle" : "checkmark.circle.fill"
                        )
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(bluetooth.connectedName == nil ? .secondary : .green)
                        .fixedSize()
                    }

                    HStack(alignment: .top, spacing: 12) {
                        BandOverviewPreview()
                            .frame(width: 112, height: 248)

                        LazyVGrid(columns: columns, spacing: 12) {
                            OverviewMetricCard(
                                title: "Pin",
                                value: bluetooth.batteryLevel.map { "\\($0)%" } ?? "Chưa đọc",
                                symbol: "battery.100",
                                tint: .green
                            )
                            OverviewMetricCard(
                                title: "Tùy chỉnh",
                                value: "Chưa triển khai",
                                symbol: "paintbrush.pointed.fill",
                                tint: .orange
                            )
                            OverviewMetricCard(
                                title: "Ứng dụng",
                                value: "Chưa đọc danh sách",
                                symbol: "square.grid.2x2.fill",
                                tint: .blue
                            )
                            OverviewMetricCard(
                                title: "Bộ nhớ",
                                value: "Chưa đọc",
                                symbol: "externaldrive.fill",
                                tint: .purple
                            )
                        }
                    }

                    HStack(spacing: 14) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(.gray, in: Circle())
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Phần mềm")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(bluetooth.firmwareVersion ?? "Chưa đọc phiên bản từ đồng hồ")
                                .font(.headline)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24))

                    Button {
                        showConnectionSheet = true
                    } label: {
                        Label("Hướng dẫn kết nối", systemImage: "questionmark.circle")
                            .font(.headline)
                            .foregroundStyle(.blue)
                            .frame(maxWidth: .infinity, minHeight: 68)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Text(bluetooth.connectionNote)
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
        .sheet(isPresented: $showConnectionSheet) {
            DeviceScreen(bluetooth: bluetooth)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(tint, in: Circle())

            Spacer(minLength: 4)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 24))
    }
}
