/*
 * Mi Fitness auth-key loader adapted from Freeband's KeyStore.swift.
 * Copyright (c) 2026 Mert Cobanov.
 * Used under the MIT License; see LICENSES/Freeband-MIT.txt.
 * Keys are parsed locally and must remain on the user's iPhone.
 */
import Foundation
import SQLite3

/// One device entry from Mi Fitness's VirtualDevice_registerList.
struct BandKey: Equatable {
    let name: String
    let mac: String?
    let hex: String

    /// Never shows the key itself, only its last four characters.
    var masked: String { String(repeating: "•", count: 8) + hex.suffix(4) }

    var data: Data {
        var out = Data()
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            out.append(UInt8(hex[index..<next], radix: 16) ?? 0)
            index = next
        }
        return out
    }
}

enum KeyLoader {
    enum Failure: LocalizedError {
        case accessDenied, noManifest, unreadable(String), noKeys(String)

        var errorDescription: String? {
            switch self {
            case .accessDenied: return String(localized: "iOS did not grant access to the selected Mi Fitness folder. Please select it again.")
            case .noManifest: return String(localized: "No VirtualDevice_registerList/manifest.sqlite in the chosen folder.")
            case .unreadable(let why): return String(localized: "Couldn't read manifest.sqlite: \(why)")
            case .noKeys(let diagnostics): return String(localized: "No encryptKey found. Details: \(diagnostics)")
            }
        }
    }

    /// Accepts the Mi Fitness folder (or any folder above the manifest, or the manifest itself)
    /// and returns every device key found in the registerList_* entries.
    static func load(from url: URL) throws -> [BandKey] {
        guard url.startAccessingSecurityScopedResource() else {
            throw Failure.accessDenied
        }
        defer { url.stopAccessingSecurityScopedResource() }
        return try loadAccessible(from: url)
    }

    private static func loadAccessible(from url: URL) throws -> [BandKey] {
        var manifests: [URL] = []
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        if isDirectory.boolValue {
            let coordinator = NSFileCoordinator(filePresenter: nil)
            var coordinationError: NSError?
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
                let walker = FileManager.default.enumerator(at: coordinatedURL, includingPropertiesForKeys: nil)
                while let file = walker?.nextObject() as? URL {
                    if file.lastPathComponent == "manifest.sqlite",
                       file.deletingLastPathComponent().lastPathComponent == "VirtualDevice_registerList" {
                        manifests.append(file)
                    }
                }
            }
            if let coordinationError {
                throw Failure.unreadable("Folder access failed: \(coordinationError.localizedDescription)")
            }
        } else if url.lastPathComponent == "manifest.sqlite" {
            manifests = [url]
        }
        guard !manifests.isEmpty else { throw Failure.noManifest }

        var keys: [BandKey] = []
        var diagnostics: [String] = []
        for manifest in manifests {
            let (found, notes) = try readManifest(manifest)
            diagnostics.append(notes)
            for key in found where !keys.contains(key) {
                keys.append(key)
            }
        }
        guard !keys.isEmpty else {
            throw Failure.noKeys("\(manifests.count) manifest; " + diagnostics.joined(separator: " | "))
        }
        return keys
    }

    /// The manifest is a YYKVStorage cache: a value sits in `inline_data`, or, when it is large,
    /// in `data/<filename>` next to manifest.sqlite. The entry name carries the Xiaomi server
    /// region (registerList_de, registerList_sg, ...). The database is copied with its WAL files
    /// to a temporary folder before it is opened. Diagnostics never contain key material.
    private static func readManifest(_ manifest: URL) throws -> ([BandKey], String) {
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }
        for suffix in ["", "-wal", "-shm"] {
            let source = URL(fileURLWithPath: manifest.path + suffix)
            let destination = work.appendingPathComponent("manifest.sqlite" + suffix)
            if fm.fileExists(atPath: source.path) {
                let coordinator = NSFileCoordinator(filePresenter: nil)
                var coordinationError: NSError?
                var copyError: Error?
                coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { coordinatedURL in
                    do {
                        try fm.copyItem(at: coordinatedURL, to: destination)
                    } catch {
                        copyError = error
                    }
                }
                if let coordinationError {
                    throw Failure.unreadable("Cannot coordinate \(source.lastPathComponent): \(coordinationError.localizedDescription)")
                }
                if let copyError {
                    throw Failure.unreadable("Cannot copy \(source.lastPathComponent): \(copyError.localizedDescription)")
                }
            }
        }

        var db: OpaquePointer?
        let databasePath = work.appendingPathComponent("manifest.sqlite").path
        guard sqlite3_open_v2(
            databasePath,
            &db,
            SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX,
            nil
        ) == SQLITE_OK else {
            let reason = db.map { String(cString: sqlite3_errmsg($0)) } ?? "SQLite không tạo được handle."
            if let db { sqlite3_close(db) }
            throw Failure.unreadable(reason)
        }
        defer { sqlite3_close(db) }

        func rows(_ sql: String) throws -> [[Any?]] {
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
                throw Failure.unreadable(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(statement) }
            var out: [[Any?]] = []
            while sqlite3_step(statement) == SQLITE_ROW {
                out.append((0..<sqlite3_column_count(statement)).map { i -> Any? in
                    switch sqlite3_column_type(statement, i) {
                    case SQLITE_TEXT: return String(cString: sqlite3_column_text(statement, i))
                    case SQLITE_BLOB:
                        guard let bytes = sqlite3_column_blob(statement, i) else { return Data() }
                        return Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, i)))
                    case SQLITE_INTEGER: return Int(sqlite3_column_int64(statement, i))
                    default: return nil
                    }
                })
            }
            return out
        }

        let entries = try rows("select key, inline_data, filename from manifest where key like 'registerList%'")
        guard !entries.isEmpty else {
            let names = try rows("select key from manifest limit 15").compactMap { $0[0] as? String }
            return ([], "no registerList entry; entries: \(names)")
        }

        var keys: [BandKey] = []
        var notes: [String] = []
        for entry in entries {
            let name = entry[0] as? String ?? "?"
            var blob = entry[1] as? Data ?? Data()
            var source = "inline \(blob.count)B"
            if blob.isEmpty, let file = entry[2] as? String, !file.isEmpty {
                let path = manifest.deletingLastPathComponent().appendingPathComponent("data").appendingPathComponent(file)
                let coordinator = NSFileCoordinator(filePresenter: nil)
                var coordinationError: NSError?
                var readError: Error?
                coordinator.coordinate(readingItemAt: path, options: [], error: &coordinationError) { coordinatedURL in
                    do {
                        blob = try Data(contentsOf: coordinatedURL)
                    } catch {
                        readError = error
                    }
                }
                if let coordinationError {
                    throw Failure.unreadable("Cannot coordinate data file: \(coordinationError.localizedDescription)")
                }
                if let readError {
                    throw Failure.unreadable("Cannot read data file: \(readError.localizedDescription)")
                }
                source = "data/ file \(blob.count)B"
            }
            let found = parseRegisterList(blob)
            keys += found
            notes.append("\(name): \(source), bplist=\(blob.starts(with: Data("bplist".utf8))), key=\(found.count)")
        }
        return (keys, notes.joined(separator: "; "))
    }

    /// Finds device dictionaries with an encryptKey in a keyed archive (custom class objects or
    /// NSDictionary), a plain plist, or JSON.
    static func parseRegisterList(_ blob: Data) -> [BandKey] {
        let root = (try? PropertyListSerialization.propertyList(from: blob, format: nil))
            ?? (try? JSONSerialization.jsonObject(with: blob))
        guard let root else { return [] }

        let objects = (root as? [String: Any])?["$objects"] as? [Any]
        func deref(_ value: Any?) -> Any? {
            guard let value else { return nil }
            if let objects, let index = uidIndex(value) {
                guard index < objects.count, (objects[index] as? String) != "$null" else { return nil }
                return objects[index]
            }
            return value
        }
        func text(_ value: Any?) -> String? {
            switch deref(value) {
            case let s as String: return s
            case let d as Data: return d.map { String(format: "%02x", $0) }.joined()
            case let wrapped as [String: Any]:
                return text(wrapped["NS.string"]) ?? text(wrapped["NS.bytes"]) ?? text(wrapped["NS.data"])
            default: return nil
            }
        }

        var dictionaries: [[String: Any]] = []
        if let objects {
            for case let object as [String: Any] in objects {
                if let names = object["NS.keys"] as? [Any], let values = object["NS.objects"] as? [Any] {
                    var dict: [String: Any] = [:]
                    for (name, value) in zip(names, values) {
                        if let name = text(name) { dict[name] = value }
                    }
                    dictionaries.append(dict)
                } else {
                    dictionaries.append(object)
                }
            }
        } else {
            func walk(_ node: Any) {
                if let dict = node as? [String: Any] {
                    dictionaries.append(dict)
                    dict.values.forEach(walk)
                } else if let list = node as? [Any] {
                    list.forEach(walk)
                }
            }
            walk(root)
        }

        var keys: [BandKey] = []
        for dict in dictionaries {
            guard let field = dict.keys.first(where: { $0.lowercased().replacingOccurrences(of: "_", with: "") == "encryptkey" }),
                  var hex = text(dict[field])?.lowercased() else { continue }
            if hex.hasPrefix("0x") { hex.removeFirst(2) }
            guard hex.count == 32, hex.allSatisfy(\.isHexDigit) else { continue }
            let key = BandKey(name: text(dict["name"]) ?? text(dict["deviceName"]) ?? "(isimsiz)",
                              mac: text(dict["mac"]) ?? text(dict["randomMac"]) ?? text(dict["bleMac"]),
                              hex: hex)
            if !keys.contains(key) { keys.append(key) }
        }
        return keys
    }

    /// NSKeyedArchiver references are CFKeyedArchiverUID values, which Swift only exposes
    /// through their description: "<CFKeyedArchiverUID 0x…>{value = 12}".
    private static func uidIndex(_ value: Any) -> Int? {
        let text = String(describing: value)
        guard text.contains("CFKeyedArchiverUID"),
              let range = text.range(of: #"value = (\d+)"#, options: .regularExpression) else { return nil }
        return Int(text[range].dropFirst("value = ".count))
    }
}


/// Inventory of the selected Mi Fitness directory. Secrets are never included in this report.
struct MiFitnessScanReport {
    let keys: [BandKey]
    let fileCount: Int
    let sqliteCount: Int
    let jsonCount: Int
    let plistCount: Int
    let xmlCount: Int
    let otherCount: Int
    let unreadableCount: Int
    let skippedLargeCount: Int
    let manifestDiagnostic: String?

    var summary: String {
        let detail = manifestDiagnostic.map { " Chi tiết manifest: \($0)" } ?? ""
        return "Đã quét \(fileCount) file: SQLite \(sqliteCount), JSON \(jsonCount), plist/bplist \(plistCount), XML \(xmlCount), định dạng khác \(otherCount), không đọc được \(unreadableCount), file cấu trúc quá lớn bỏ qua \(skippedLargeCount). Tìm thấy \(keys.count) Auth Key đúng định dạng (chưa xác thực với đồng hồ)." + detail
    }
}

/// Broad, read-only scan of the user-selected folder. Known Mi Fitness registerList manifests
/// keep using the dedicated YYKVStorage parser; other structured files and SQLite databases
/// are inspected for explicit encryptKey records. Unknown binary/encrypted formats are inventoried,
/// not guessed or treated as keys.
extension KeyLoader {
    static func scan(from url: URL) throws -> MiFitnessScanReport {
        guard url.startAccessingSecurityScopedResource() else {
            throw Failure.accessDenied
        }
        defer { url.stopAccessingSecurityScopedResource() }
        return try scanAccessible(from: url)
    }

    private static func scanAccessible(from url: URL) throws -> MiFitnessScanReport {
        var files: [URL] = []
        var unreadableCount = 0
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)

        if isDirectory.boolValue {
            let coordinator = NSFileCoordinator(filePresenter: nil)
            var coordinationError: NSError?
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
                let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
                let enumerator = FileManager.default.enumerator(
                    at: coordinatedURL,
                    includingPropertiesForKeys: keys,
                    options: [],
                    errorHandler: { _, _ in
                        unreadableCount += 1
                        return true
                    }
                )
                while let item = enumerator?.nextObject() as? URL {
                    do {
                        let values = try item.resourceValues(forKeys: Set(keys))
                        if values.isRegularFile == true { files.append(item) }
                    } catch {
                        unreadableCount += 1
                    }
                }
            }
            if let coordinationError {
                throw Failure.unreadable("Không thể duyệt thư mục: \(coordinationError.localizedDescription)")
            }
        } else {
            files = [url]
        }

        var sqliteCount = 0
        var jsonCount = 0
        var plistCount = 0
        var xmlCount = 0
        var otherCount = 0
        var skippedLargeCount = 0
        var discoveredKeys: [BandKey] = []
        var manifestDiagnostic: String?
        do {
            discoveredKeys = try loadAccessible(from: url)
        } catch Failure.noManifest {
            // A valid export may store credentials in another supported structured file or database.
        } catch Failure.noKeys(let diagnostics) {
            // Preserve safe structural details so missing data/ files can be diagnosed on-device.
            manifestDiagnostic = diagnostics
        } catch Failure.unreadable(let reason) {
            // One damaged or unsupported manifest must not prevent inspection of other files.
            unreadableCount += 1
            manifestDiagnostic = reason
        }
        let maximumStructuredFileSize: Int64 = 12 * 1024 * 1024

        for file in files {
            let ext = file.pathExtension.lowercased()
            let values = try? file.resourceValues(forKeys: [.fileSizeKey])
            let size = Int64(values?.fileSize ?? 0)
            let isKnownRegisterManifest =
                file.lastPathComponent == "manifest.sqlite" &&
                file.deletingLastPathComponent().lastPathComponent == "VirtualDevice_registerList"
            let header = (try? readPrefix(of: file, count: 16)) ?? Data()
            let hasSQLiteHeader = header.starts(with: Data("SQLite format 3\0".utf8))
            let hasBinaryPlistHeader = header.starts(with: Data("bplist00".utf8))

            if ext == "sqlite" || ext == "sqlite3" || ext == "db" || isKnownRegisterManifest || hasSQLiteHeader {
                sqliteCount += 1
                if !isKnownRegisterManifest || discoveredKeys.isEmpty {
                    discoveredKeys += scanSQLiteForKeys(at: file)
                }
                continue
            }

            if ext == "json" { jsonCount += 1 }
            else if ext == "plist" || hasBinaryPlistHeader { plistCount += 1 }
            else if ext == "xml" { xmlCount += 1 }
            else {
                otherCount += 1
                continue
            }

            guard size <= maximumStructuredFileSize else {
                skippedLargeCount += 1
                continue
            }
            guard let data = try? coordinatedData(at: file) else {
                unreadableCount += 1
                continue
            }
            discoveredKeys += parseRegisterList(data)
        }

        var uniqueKeys: [BandKey] = []
        for key in discoveredKeys where !uniqueKeys.contains(key) {
            uniqueKeys.append(key)
        }

        return MiFitnessScanReport(
            keys: uniqueKeys,
            fileCount: files.count,
            sqliteCount: sqliteCount,
            jsonCount: jsonCount,
            plistCount: plistCount,
            xmlCount: xmlCount,
            otherCount: otherCount,
            unreadableCount: unreadableCount,
            skippedLargeCount: skippedLargeCount,
            manifestDiagnostic: manifestDiagnostic
        )
    }

    /// Stages files returned by UIDocumentPickerViewController(asCopy: true)
    /// into one directory so SQLite can see manifest.sqlite and its WAL sidecar together.
    static func scanSelectedManifestFiles(_ selectedURLs: [URL]) throws -> MiFitnessScanReport {
        guard !selectedURLs.isEmpty else { throw Failure.noManifest }

        let allowedNames: Set<String> = [
            "manifest.sqlite", "manifest.sqlite-wal", "manifest.sqlite-shm"
        ]
        var selectedNames = Set<String>()
        for url in selectedURLs {
            let name = url.lastPathComponent
            guard allowedNames.contains(name) else {
                throw Failure.unreadable("File không được hỗ trợ: \(name). Hãy chọn manifest.sqlite và WAL nếu có.")
            }
            guard selectedNames.insert(name).inserted else {
                throw Failure.unreadable("Đã chọn trùng file \(name).")
            }
        }
        guard selectedNames.contains("manifest.sqlite") else {
            throw Failure.noManifest
        }

        let fileManager = FileManager.default
        let stagingRoot = fileManager.temporaryDirectory
            .appendingPathComponent("MiBandManifest-\(UUID().uuidString)", isDirectory: true)
        let manifestDirectory = stagingRoot.appendingPathComponent(
            "VirtualDevice_registerList",
            isDirectory: true
        )
        try fileManager.createDirectory(at: manifestDirectory, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: stagingRoot) }

        for source in selectedURLs {
            let destination = manifestDirectory.appendingPathComponent(source.lastPathComponent)
            let hasSecurityScope = source.startAccessingSecurityScopedResource()
            defer {
                if hasSecurityScope { source.stopAccessingSecurityScopedResource() }
            }
            let coordinator = NSFileCoordinator(filePresenter: nil)
            var coordinationError: NSError?
            var copyError: Error?
            coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { coordinatedURL in
                do {
                    try fileManager.copyItem(at: coordinatedURL, to: destination)
                } catch {
                    copyError = error
                }
            }
            if let coordinationError {
                throw Failure.unreadable("Không thể truy cập bản sao \(source.lastPathComponent): \(coordinationError.localizedDescription)")
            }
            if let copyError {
                throw Failure.unreadable("Không thể đưa \(source.lastPathComponent) vào vùng xử lý tạm: \(copyError.localizedDescription)")
            }
        }

        return try scanAccessible(from: manifestDirectory)
    }

    private static func readPrefix(of url: URL, count: Int) throws -> Data {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var readError: Error?
        var result = Data()
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do {
                let handle = try FileHandle(forReadingFrom: coordinatedURL)
                defer { try? handle.close() }
                result = try handle.read(upToCount: count) ?? Data()
            } catch {
                readError = error
            }
        }
        if let coordinationError { throw coordinationError }
        if let readError { throw readError }
        return result
    }

    private static func coordinatedData(at url: URL) throws -> Data {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var readError: Error?
        var result = Data()
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do {
                result = try Data(contentsOf: coordinatedURL, options: [.mappedIfSafe])
            } catch {
                readError = error
            }
        }
        if let coordinationError { throw coordinationError }
        if let readError { throw readError }
        return result
    }

    private static func scanSQLiteForKeys(at url: URL) -> [BandKey] {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var result: [BandKey] = []
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            result = readSQLiteForKeys(at: coordinatedURL)
        }
        return coordinationError == nil ? result : []
    }

    private static func readSQLiteForKeys(at url: URL) -> [BandKey] {
        var database: OpaquePointer?
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let database else {
            if let database { sqlite3_close(database) }
            return []
        }
        defer { sqlite3_close(database) }

        var tableStatement: OpaquePointer?
        guard sqlite3_prepare_v2(
            database,
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
            -1,
            &tableStatement,
            nil
        ) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(tableStatement) }

        var tables: [String] = []
        while sqlite3_step(tableStatement) == SQLITE_ROW {
            if let raw = sqlite3_column_text(tableStatement, 0) {
                tables.append(String(cString: raw))
            }
        }

        var found: [BandKey] = []
        for table in tables {
            let escapedTable = table.replacingOccurrences(of: "\"", with: "\"\"")
            let sql = "SELECT * FROM \"\(escapedTable)\" LIMIT 1000"
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK,
                  let statement else { continue }
            defer { sqlite3_finalize(statement) }

            let columnCount = Int(sqlite3_column_count(statement))
            let columnNames = (0..<columnCount).map { index in
                String(cString: sqlite3_column_name(statement, Int32(index)))
            }

            while sqlite3_step(statement) == SQLITE_ROW {
                var fields: [String: String] = [:]
                for index in 0..<columnCount {
                    let type = sqlite3_column_type(statement, Int32(index))
                    let value: String?
                    if type == SQLITE_TEXT, let raw = sqlite3_column_text(statement, Int32(index)) {
                        value = String(cString: raw)
                    } else if type == SQLITE_BLOB,
                              let bytes = sqlite3_column_blob(statement, Int32(index)) {
                        let data = Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, Int32(index))))
                        found += parseRegisterList(data)
                        value = data.map { String(format: "%02x", $0) }.joined()
                    } else {
                        value = nil
                    }
                    if let value { fields[columnNames[index]] = value }
                }

                guard let keyField = fields.first(where: {
                    $0.key.lowercased().filter { $0.isLetter || $0.isNumber } == "encryptkey"
                })?.value else { continue }
                let hex = keyField.lowercased().hasPrefix("0x") ? String(keyField.dropFirst(2)) : keyField.lowercased()
                guard hex.count == 32, hex.allSatisfy(\.isHexDigit) else { continue }
                let name = fields.first(where: { $0.key.lowercased().contains("name") })?.value ?? "(không rõ tên)"
                let mac = fields.first(where: { $0.key.lowercased().contains("mac") })?.value
                let key = BandKey(name: name, mac: mac, hex: hex)
                if !found.contains(key) { found.append(key) }
            }
        }
        return found
    }
}
