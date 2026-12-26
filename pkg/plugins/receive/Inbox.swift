import Foundation
import notify
import UniformTypeIdentifiers

/// What is shared into the app waits in the app group until the app takes it: a folder for each share, with
/// `item.json` and the copies of the files. One whose name ends in ".part" is still being written. The share page and the
/// share screen put things there, and the app takes them out.
enum Inbox {
    struct Item { var text = "", link = "", data = "", names: [String] = [] }

    static var group: String? { Bundle.main.object(forInfoDictionaryKey: "BloodAppGroup") as? String }
    static var box: URL? {
        group.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }?.appending(path: "inbox")
    }

    /// Keeps `item`, with a copy of each of `files` (the address and the name it goes under), as the share `id`, in place
    /// of what was kept under `id` before. Keeping an empty one takes it back.
    static func keep(_ item: Item, files: [(URL, String)], as id: String) throws {
        let fm = FileManager.default
        guard let box else { throw CocoaError(.fileNoSuchFile) }
        let done = box.appending(path: id)
        if item.text.isEmpty && item.link.isEmpty && item.data.isEmpty && files.isEmpty {
            try? fm.removeItem(at: done)
            return
        }
        let part = box.appending(path: "\(id).\(UUID().uuidString.prefix(4)).part")
        try fm.createDirectory(at: part, withIntermediateDirectories: true)
        do {
            var names: [String] = []
            for (from, name) in files {
                try fm.copyItem(at: from, to: part.appending(path: name))
                names.append(name)
            }
            let said: [String: Any] = ["text": item.text, "link": item.link, "data": item.data, "files": names]
            try JSONSerialization.data(withJSONObject: said).write(to: part.appending(path: "item.json"))
            try? fm.removeItem(at: done)
            try fm.moveItem(at: part, to: done)
        } catch {
            try? fm.removeItem(at: part)
            throw error
        }
        if let group { notify_post("\(group).shared") }
    }

    /// What is waiting, the oldest first: each share's folder and what it says. What cannot be read is nil.
    static func waiting() -> [(URL, Item?)] {
        let fm = FileManager.default
        guard let box, let all = try? fm.contentsOfDirectory(at: box, includingPropertiesForKeys: [.creationDateKey]) else { return [] }
        let made = { (url: URL) in (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
        return all.filter { $0.pathExtension != "part" }.sorted { made($0) < made($1) }.map { folder in
            guard let data = try? Data(contentsOf: folder.appending(path: "item.json")),
                  let said = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return (folder, nil) }
            return (folder, Item(text: said["text"] as? String ?? "", link: said["link"] as? String ?? "",
                                 data: said["data"] as? String ?? "", names: said["files"] as? [String] ?? []))
        }
    }

    /// What the share sheet hands over, with a copy of each file in `folder`. `lost` when some of it could not be read.
    static func collect(_ inputs: [Any], into folder: URL) async -> (item: Item, lost: Bool) {
        var item = Item(), lost = false
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for input in inputs as? [NSExtensionItem] ?? [] {
            for provider in input.attachments ?? [] {
                var name: String?
                if let kind = [UTType.movie, .image].first(where: { provider.hasItemConformingToTypeIdentifier($0.identifier) }) {
                    name = await copy(provider, kind, into: folder, item.names.count)
                } else if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                    name = await copy(provider, .data, into: folder, item.names.count)
                } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    if let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL { item.link = url.absoluteString }
                    else { lost = true }
                    continue
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    if let words = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String { item.text = words }
                    else { lost = true }
                    continue
                } else {
                    name = await copy(provider, .data, into: folder, item.names.count)
                }
                if let name { item.names.append(name) } else { lost = true }
            }
        }
        return (item, lost)
    }

    /// The system's copy of a file is gone as soon as it has been handed over, so it is copied while it is.
    private static func copy(_ provider: NSItemProvider, _ kind: UTType, into folder: URL, _ n: Int) async -> String? {
        // Not the address type: for a file in Files that would copy the address and not the file.
        guard let type = provider.registeredTypeIdentifiers.first(where: { UTType($0).map { $0.conforms(to: kind) && !$0.conforms(to: .url) } == true }) else {
            guard let url = try? await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? URL else { return nil }
            let name = "\(n)-\(url.lastPathComponent)"
            return (try? FileManager.default.copyItem(at: url, to: folder.appending(path: name))) != nil ? name : nil
        }
        return await withCheckedContinuation { done in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type) { url, _ in
                guard let url else { return done.resume(returning: nil) }
                let name = "\(n)-\(url.lastPathComponent)"
                let copied = (try? FileManager.default.copyItem(at: url, to: folder.appending(path: name))) != nil
                done.resume(returning: copied ? name : nil)
            }
        }
    }
}
