import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct DeviceScreen: View {
    @ObservedObject var bluetooth: BluetoothCentral
    @State private var showKeyFolderPicker = false
    @State private var showManifestFilePicker = false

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
                    Text("MiBand sẽ tìm manifest.sqlite bên trong thư mục và ghi nhớ quyền truy cập để tự đọc lại ở lần mở sau. Lần đầu anh vẫn cần chọn đúng khóa của vòng; các lần sau khóa được nạp từ Keychain theo thiết bị.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button {
                        showManifestFilePicker = true
                    } label: {
                        Label("Chọn file manifest.sqlite", systemImage: "doc")
                    }
                    Text("Nếu chọn file riêng lẻ, hãy bảo đảm thư mục data (nếu có) nằm cạnh manifest.sqlite. Chọn cả thư mục VirtualDevice_registerList sẽ giữ được dữ liệu phụ trợ.")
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
        }
        .sheet(isPresented: $showKeyFolderPicker) {
            MiFitnessFolderDocumentPicker(
                isPresented: $showKeyFolderPicker,
                onPick: { url in
                    bluetooth.importMiFitnessFolder(from: url)
                },
                onCancel: {
                    bluetooth.reportKeyImportError("Anh chưa chọn thư mục Mi Fitness.")
                }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showManifestFilePicker) {
            ManifestFileDocumentPicker(
                isPresented: $showManifestFilePicker,
                onPick: { url in
                    guard url.lastPathComponent.lowercased() == "manifest.sqlite" else {
                        bluetooth.reportKeyImportError("Anh hãy chọn đúng file manifest.sqlite.")
                        return
                    }
                    bluetooth.reportKeyImportError("Đã chọn manifest.sqlite. Đang đọc file…")
                    Task { @MainActor in
                        await Task.yield()
                        bluetooth.importMiFitnessFolder(from: url)
                    }
                },
                onCancel: {
                    bluetooth.reportKeyImportError("Chưa chọn file hoặc đã chọn nhiều file. Hãy chọn đúng một file manifest.sqlite.")
                }
            )
            .ignoresSafeArea()
        }
    }
}

/// Opens a folder directly in Files and returns its security-scoped URL.
private struct MiFitnessFolderDocumentPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (URL) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [.folder],
            asCopy: false
        )
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let parent: MiFitnessFolderDocumentPicker

        init(_ parent: MiFitnessFolderDocumentPicker) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.isPresented = false
            guard urls.count == 1, let url = urls.first else {
                parent.onCancel()
                return
            }
            parent.onPick(url)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.isPresented = false
            parent.onCancel()
        }
    }
}

/// Uses the native Files picker in multi-select mode to expose selection checkmarks.
/// The app accepts exactly one manifest and reads it in place to preserve adjacent data files.
private struct ManifestFileDocumentPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (URL) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [.item],
            asCopy: false
        )
        picker.delegate = context.coordinator
        picker.shouldShowFileExtensions = true
        picker.allowsMultipleSelection = true
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let parent: ManifestFileDocumentPicker

        init(_ parent: ManifestFileDocumentPicker) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.isPresented = false
            guard urls.count == 1, let url = urls.first else {
                parent.onCancel()
                return
            }
            parent.onPick(url)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.isPresented = false
            parent.onCancel()
        }
    }
}
