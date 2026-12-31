import UIKit
import UniformTypeIdentifiers

final class FilesPlugin: Plugin, FilesCalls, UIDocumentPickerDelegate {
    private var picking: CheckedContinuation<FilesEvent, Error>?

    // Off the main thread: a file can be large.
    private func aside(_ body: @escaping @Sendable () throws -> FilesEvent) async throws -> FilesEvent {
        try await Task.detached(operation: body).value
    }

    func read(path: String) async throws -> FilesEvent {
        try await aside {
            let url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            return .data(path: path, bytes: try Data(contentsOf: url))
        }
    }
    func readText(path: String) async throws -> FilesEvent {
        try await aside {
            let url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            guard var text = String(data: try Data(contentsOf: url), encoding: .utf8) else { throw Failure(.failed, "\(path) is not UTF-8 text.") }
            if text.unicodeScalars.first == "\u{FEFF}" { text.unicodeScalars.removeFirst() }
            return .text(path: path, text: text)
        }
    }
    func write(path: String, bytes: Data) async throws -> FilesEvent {
        try await aside {
            let url = BloodFiles.url(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try bytes.write(to: url, options: .atomic)
            return .done(path)
        }
    }
    func remove(path: String) async throws -> FilesEvent {
        try await aside {
            let url = BloodFiles.url(path)
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            return .done(path)
        }
    }
    func list(folder: String) async throws -> FilesEvent {
        try await aside {
            let found = try FileManager.default.contentsOfDirectory(at: BloodFiles.url(folder), includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey])
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            return .names(path: folder, entries: found.map {
                let about = try? $0.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                return FilesEntry(name: $0.lastPathComponent, size: about?.fileSize ?? 0, folder: about?.isDirectory ?? false)
            })
        }
    }
    private nonisolated static func mime(_ url: URL) -> String { UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "" }
    func info(path: String) async throws -> FilesEvent {
        try await aside {
            let url = BloodFiles.url(path)
            var folder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &folder) else { return .info(FilesInfo(path: path, exists: false, folder: false, size: 0, mime: "", modified: 0)) }
            let about = try url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
            return .info(FilesInfo(path: path, exists: true, folder: folder.boolValue, size: folder.boolValue ? 0 : about.fileSize ?? 0,
                                  mime: folder.boolValue ? "" : Self.mime(url), modified: about.contentModificationDate?.timeIntervalSince1970 ?? 0))
        }
    }
    func copy(from: String, to: String) async throws -> FilesEvent { try await aside { try Self.relocate(from, to, moving: false); return .done(to) } }
    func rename(from: String, to: String) async throws -> FilesEvent { try await aside { try Self.relocate(from, to, moving: true); return .done(to) } }
    private nonisolated static func relocate(_ from: String, _ to: String, moving: Bool) throws {
        if to.hasPrefix("asset:") || (moving && from.hasPrefix("asset:")) { throw Failure(.denied, "Files in assets cannot be changed.") }
        let old = BloodFiles.url(from), new = BloodFiles.url(to), files = FileManager.default
        guard files.fileExists(atPath: old.path) else { throw Failure(.missing, "There is no file \(from).") }
        guard !files.fileExists(atPath: new.path) else { throw Failure(.failed, "There is already a file at \(to).") }
        try files.createDirectory(at: new.deletingLastPathComponent(), withIntermediateDirectories: true)
        if moving { try files.moveItem(at: old, to: new); return }
        // Beside it first: a copy that was cut off is never taken for the whole.
        let part = new.appendingPathExtension("part")
        try? files.removeItem(at: part)
        do { try files.copyItem(at: old, to: part); try files.moveItem(at: part, to: new) } catch { try? files.removeItem(at: part); throw error }
    }
    func pick(kinds: [String], many: Bool) async throws -> FilesEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: FilesRules.types(kinds), asCopy: true)
        picker.allowsMultipleSelection = many
        picker.delegate = self
        picking?.resume(throwing: Failure(.cancelled, "Nothing was picked."))
        return try await withCheckedThrowingContinuation {
            picking = $0
            screen.present(picker, animated: true)
        }
    }

    func documentPicker(_ picker: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        var picked: [FilesPicked] = []
        for url in urls {
            // A folder of its own, so that the path ends in the file's name.
            let name = url.lastPathComponent, path = "tmp:picked/\(UUID().uuidString.prefix(8))/\(name)", to = BloodFiles.url(path)
            try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            if (try? FileManager.default.copyItem(at: url, to: to)) != nil { picked.append(FilesPicked(path: path, name: name, size: (try? to.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0, mime: Self.mime(to))) }
        }
        picking?.resume(returning: .picked(picked))
        picking = nil
    }
    func documentPickerWasCancelled(_ picker: UIDocumentPickerViewController) {
        picking?.resume(throwing: Failure(.cancelled, "Nothing was picked."))
        picking = nil
    }
}
