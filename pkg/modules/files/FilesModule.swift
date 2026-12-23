import UIKit
import UniformTypeIdentifiers

final class FilesModule: Module, UIDocumentPickerDelegate {
    private var picking: Call?

    override func setup() {
        // Off the main thread: a file can be large.
        func on(_ name: String, _ body: @escaping @Sendable (String, URL, PacketReader) throws -> (String, (inout PacketWriter) -> Void)) {
            self.on(name, waiting: { call in
                let path = call.args.text(), args = call.args
                let (event, fill) = try await Task.detached { try body(path, BloodFiles.url(path), args) }.value
                call.reply(event) { $0.text(path); fill(&$0) }
            })
        }
        on("read") { path, url, _ in
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            let bytes = try Data(contentsOf: url)
            return ("data", { $0.data(bytes) })
        }
        on("write") { _, url, args in
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try args.data().write(to: url, options: .atomic)
            return ("done", { _ in })
        }
        on("remove") { _, url, _ in
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            return ("done", { _ in })
        }
        on("list") { _, url, _ in
            let found = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey])
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            return ("names", {
                $0.list(found) {
                    let about = try? $1.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                    $0.text($1.lastPathComponent)
                    $0.int(about?.fileSize ?? 0)
                    $0.flag(about?.isDirectory ?? false)
                }
            })
        }
        self.on("pick") { [unowned self] call in
            guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
            let many = call.args.flag()
            let kinds = call.args.list { call.args.text() }.compactMap { UTType($0) }
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: kinds.isEmpty ? [.item] : kinds, asCopy: true)
            picker.allowsMultipleSelection = many
            picker.delegate = self
            picking = call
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
        picking?.reply("picked") { $0.list(paths) { $0.text($1) } }
        picking = nil
    }
    func documentPickerWasCancelled(_ picker: UIDocumentPickerViewController) {
        picking?.fail(.cancelled, "Nothing was picked.")
        picking = nil
    }
}
