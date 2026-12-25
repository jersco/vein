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
    func pick(kinds: [String], many: Bool) async throws -> FilesEvent {
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let types = kinds.compactMap { UTType($0) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types.isEmpty ? [.item] : types, asCopy: true)
        picker.allowsMultipleSelection = many
        picker.delegate = self
        picking?.resume(throwing: Failure(.cancelled, "Nothing was picked."))
        return try await withCheckedThrowingContinuation {
            picking = $0
            screen.present(picker, animated: true)
        }
    }

    func documentPicker(_ picker: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        var paths: [String] = []
        for url in urls {
            let path = "tmp:picked/\(UUID().uuidString.prefix(8))-\(url.lastPathComponent)", to = BloodFiles.url(path)
            try? FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            if (try? FileManager.default.copyItem(at: url, to: to)) != nil { paths.append(path) }
        }
        picking?.resume(returning: .picked(paths))
        picking = nil
    }
    func documentPickerWasCancelled(_ picker: UIDocumentPickerViewController) {
        picking?.resume(throwing: Failure(.cancelled, "Nothing was picked."))
        picking = nil
    }
}
