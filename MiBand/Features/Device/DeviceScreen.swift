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
                MiFitnessFolderPickerPresenter(
                    isPresented: $showKeyFolderPicker,
                    onPick: { url in
                        bluetooth.importMiFitnessFolder(from: url)
                    },
                    onCancel: {
                        bluetooth.reportKeyImportError("Anh chưa chọn thư mục Mi Fitness.")
                    }
                )
                .frame(width: 1, height: 1)
            }
        }
    }
}

/// Presents the native Files folder picker from the visible UIKit view hierarchy.
/// This avoids embedding the document picker itself inside a SwiftUI sheet.
private struct MiFitnessFolderPickerPresenter: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (URL) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> FolderPickerHostController {
        let controller = FolderPickerHostController()
        controller.onPick = { url in
            self.isPresented = false
            self.onPick(url)
        }
        controller.onCancel = {
            self.isPresented = false
            self.onCancel()
        }
        controller.isPickerRequested = isPresented
        return controller
    }

    func updateUIViewController(_ controller: FolderPickerHostController, context: Context) {
        controller.onPick = { url in
            self.isPresented = false
            self.onPick(url)
        }
        controller.onCancel = {
            self.isPresented = false
            self.onCancel()
        }
        controller.isPickerRequested = isPresented
    }
}

private final class FolderPickerHostController: UIViewController, UIDocumentPickerDelegate {
    var onPick: ((URL) -> Void)?
    var onCancel: (() -> Void)?
    var isPickerRequested = false {
        didSet {
            if isPickerRequested {
                presentFolderPickerIfNeeded()
            }
        }
    }

    private var isPresentingPicker = false

    override func loadView() {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        self.view = view
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentFolderPickerIfNeeded()
    }

    private func presentFolderPickerIfNeeded() {
        guard isPickerRequested,
              viewIfLoaded?.window != nil,
              !isPresentingPicker else { return }

        var presenter = view.window?.rootViewController ?? self
        while let presented = presenter.presentedViewController {
            presenter = presented
        }
        guard presenter.viewIfLoaded?.window != nil else { return }

        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [.folder],
            asCopy: false
        )
        picker.delegate = self
        picker.allowsMultipleSelection = false
        isPresentingPicker = true
        presenter.present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard urls.count == 1, let url = urls.first else {
            finishPicking(nil, picker: controller)
            return
        }
        finishPicking(url, picker: controller)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        finishPicking(nil, picker: controller)
    }

    private func finishPicking(_ url: URL?, picker: UIViewController) {
        isPickerRequested = false
        picker.dismiss(animated: true) { [weak self] in
            guard let self else { return }
            self.isPresentingPicker = false
            if let url {
                self.onPick?(url)
            } else {
                self.onCancel?()
            }
        }
    }
}
