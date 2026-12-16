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
