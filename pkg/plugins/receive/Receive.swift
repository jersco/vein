import UIKit
import notify

/// Takes what the share sheet's page, `Extension.swift`, left for the app.
final class ReceivePlugin: Plugin {
    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(look), name: UIApplication.didBecomeActiveNotification, object: nil)
        // An app that stays in front meanwhile, as beside the other one on an iPad, is told by the share page.
        if let group = Bundle.main.object(forInfoDictionaryKey: "BloodAppGroup") as? String {
            var token: Int32 = 0
            notify_register_dispatch("\(group).shared", &token, .main) { [weak self] _ in MainActor.assumeIsolated { self?.look() } }
        }
        // After "started", when the app can hear.
        DispatchQueue.main.async { [self] in look() }
    }

    @objc private func look() {
        let files = FileManager.default
        guard let group = Bundle.main.object(forInfoDictionaryKey: "BloodAppGroup") as? String,
              let box = files.containerURL(forSecurityApplicationGroupIdentifier: group)?.appending(path: "inbox"),
              let all = try? files.contentsOfDirectory(at: box, includingPropertiesForKeys: [.creationDateKey]) else { return }
        let made = { (url: URL) in (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
        // One ending in ".part" is still being written.
        for folder in all.filter({ $0.pathExtension != "part" }).sorted(by: { made($0) < made($1) }) {
            defer { try? files.removeItem(at: folder) }
            guard let data = try? Data(contentsOf: folder.appending(path: "item.json")),
                  let item = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            var copies: [String] = []
            for name in item["files"] as? [String] ?? [] {
                let path = "tmp:received/\(folder.lastPathComponent.prefix(8))-\((name as NSString).lastPathComponent)"
                let to = BloodFiles.url(path)
                try? files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                if (try? files.moveItem(at: folder.appending(path: (name as NSString).lastPathComponent), to: to)) != nil { copies.append(path) }
            }
            emit(ReceiveEvent.got(ReceiveShared(text: item["text"] as? String ?? "", link: item["link"] as? String ?? "", files: copies)))
        }
    }
}
