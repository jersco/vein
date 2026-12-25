import UIKit
import notify
import UniformTypeIdentifiers

/// The app's page in the share sheet, a program of its own: it puts what was shared where the app finds it the next time
/// it is opened, says so, and closes. iOS does not let it open the app.
@objc(BloodShare) final class BloodShare: UIViewController {
    private let words = UILabel()
    private var taken = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        words.textAlignment = .center
        words.numberOfLines = 0
        words.font = .preferredFont(forTextStyle: .headline)
        words.frame = view.bounds.insetBy(dx: 24, dy: 24)
        words.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(words)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if taken { return }
        taken = true
        Task { @MainActor in
            let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "the app"
            words.text = await take() ? "Saved. Open \(name) to see it." : "\(name) could not take this."
            try? await Task.sleep(for: .seconds(1.4))
            extensionContext?.completeRequest(returningItems: nil)
        }
    }

    private func take() async -> Bool {
        let files = FileManager.default
        guard let group = Bundle.main.object(forInfoDictionaryKey: "BloodAppGroup") as? String,
              let box = files.containerURL(forSecurityApplicationGroupIdentifier: group)?.appending(path: "inbox") else { return false }
        let id = UUID().uuidString, part = box.appending(path: "\(id).part")
        do { try files.createDirectory(at: part, withIntermediateDirectories: true) } catch { return false }
        var text = "", link = "", names: [String] = []
        for item in extensionContext?.inputItems as? [NSExtensionItem] ?? [] {
            for provider in item.attachments ?? [] {
                if let kind = [UTType.movie, .image].first(where: { provider.hasItemConformingToTypeIdentifier($0.identifier) }) {
                    if let name = await copy(provider, kind, into: part, names.count) { names.append(name) }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                    if let name = await copy(provider, .data, into: part, names.count) { names.append(name) }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    if let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL { link = url.absoluteString }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    if let words = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String { text = words }
                } else if let name = await copy(provider, .data, into: part, names.count) {
                    names.append(name)
                }
            }
        }
        guard !text.isEmpty || !link.isEmpty || !names.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: ["text": text, "link": link, "files": names]),
              (try? data.write(to: part.appending(path: "item.json"))) != nil,
              (try? files.moveItem(at: part, to: box.appending(path: id))) != nil
        else { try? files.removeItem(at: part); return false }
        notify_post("\(group).shared")
        return true
    }

    /// The system's copy of a file is gone as soon as it has been handed over, so it is copied while it is.
    private func copy(_ provider: NSItemProvider, _ kind: UTType, into folder: URL, _ n: Int) async -> String? {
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
