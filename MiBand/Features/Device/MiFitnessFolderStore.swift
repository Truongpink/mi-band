import Foundation
import Combine

@MainActor
final class MiFitnessFolderStore: ObservableObject {
    @Published private(set) var folderName: String?
    @Published private(set) var folderStatus = "Chưa chọn thư mục Mi Fitness."
    @Published private(set) var isRecognizedMiFitnessFolder = false

    private let bookmarkKey = "miFitness.folderBookmark"
    private var folderURL: URL?
    private var hasActiveAccess = false

    init() {
        restoreBookmark()
    }

    var hasSelectedFolder: Bool { folderURL != nil }

    func selectFolder(_ url: URL) {
        releaseAccess()
        guard url.startAccessingSecurityScopedResource() else {
            folderStatus = "iOS không cấp quyền truy cập thư mục đã chọn."
            return
        }
        hasActiveAccess = true
        folderURL = url
        folderName = url.lastPathComponent
        inspectFolder(url)
        saveBookmark(for: url)
    }

    func forgetFolder() {
        releaseAccess()
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        folderName = nil
        isRecognizedMiFitnessFolder = false
        folderStatus = "Đã quên thư mục Mi Fitness."
    }

    private func inspectFolder(_ url: URL) {
        if url.lastPathComponent == "manifest.sqlite",
           url.deletingLastPathComponent().lastPathComponent == "VirtualDevice_registerList" {
            isRecognizedMiFitnessFolder = true
            folderStatus = "Đã chọn manifest.sqlite. MiBand sẽ đọc Auth Key và kiểm tra dữ liệu phụ trợ nếu cần."
            return
        }

        do {
            let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
            let markers: Set<String> = [
                "AppConfig", "com.xiaomi.miwear.deviceconfig",
                "DataBase", "deviceAni", "MHWCahe", "MHWCache", "MIWDataLog"
            ]
            let found = !markers.isDisjoint(with: Set(names))
            isRecognizedMiFitnessFolder = found
            folderStatus = found
                ? "Đã chọn thư mục Mi Fitness. Chưa xác minh được trạng thái kết nối đồng hồ."
                : "Đã chọn thư mục, nhưng chưa nhận diện được cấu trúc Mi Fitness."
        } catch {
            isRecognizedMiFitnessFolder = false
            folderStatus = "Không đọc được nội dung thư mục: \(error.localizedDescription)"
        }
    }

    private func saveBookmark(for url: URL) {
        do {
            let data = try url.bookmarkData(
                options: [],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(data, forKey: bookmarkKey)
        } catch {
            folderStatus += " Không lưu được quyền truy cập lâu dài; có thể cần chọn lại thư mục."
        }
    }

    private func restoreBookmark() {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: data,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            guard url.startAccessingSecurityScopedResource() else {
                folderStatus = "Quyền truy cập thư mục đã hết hiệu lực. Hãy chọn lại."
                return
            }
            hasActiveAccess = true
            folderURL = url
            folderName = url.lastPathComponent
            inspectFolder(url)
            if isStale { saveBookmark(for: url) }
        } catch {
            folderStatus = "Không khôi phục được quyền truy cập. Hãy chọn lại thư mục Mi Fitness."
        }
    }

    private func releaseAccess() {
        if hasActiveAccess {
            folderURL?.stopAccessingSecurityScopedResource()
        }
        hasActiveAccess = false
        folderURL = nil
    }

}
