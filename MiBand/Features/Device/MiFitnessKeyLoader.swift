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
        guard sqlite3_open(work.appendingPathComponent("manifest.sqlite").path, &db) == SQLITE_OK else {
            throw Failure.unreadable(String(cString: sqlite3_errmsg(db)))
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
