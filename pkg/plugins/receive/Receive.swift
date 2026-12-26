import UIKit
import notify

#if BLOOD_SHARE
/// In the app's share screen: hands it what was shared, keeps what it wants the app to have, and closes it.
final class ReceivePlugin: Plugin, ReceiveCalls {
    /// What this share's copies and what it keeps go under. New for each screen.
    private var share = UUID().uuidString

    override func setup() {
        // Each time a screen starts: the system may use the process again for the next share.
        NotificationCenter.default.addObserver(self, selector: #selector(look), name: Notification.Name("BloodStarted"), object: nil)
    }

    @objc private func look() {
        let inputs = BloodShareScreen.current?.extensionContext?.inputItems ?? []
        let id = UUID().uuidString
        share = id
        Task { @MainActor [self] in
            let folder = BloodFiles.url("tmp:received/\(id.prefix(8))")
            let (item, lost) = await Inbox.collect(inputs, into: folder)
            if lost { emit(ReceiveEvent.failed(Failure(.failed, "Some of what was shared could not be read."))) }
            let files = item.names.map { "tmp:received/\(id.prefix(8))/\($0)" }
            emit(ReceiveEvent.got(ReceiveShared(text: item.text, link: item.link, files: files, data: item.data)))
        }
    }

    func keep(shared: ReceiveShared) async throws {
        var files: [(URL, String)] = []
        for (n, path) in shared.files.enumerated() {
            files.append((BloodFiles.url(path), "\(n)-\((path as NSString).lastPathComponent)"))
        }
        try Inbox.keep(Inbox.Item(text: shared.text, link: shared.link, data: shared.data), files: files, as: share)
    }

    func finish() async throws {
        BloodShareScreen.current?.extensionContext?.completeRequest(returningItems: nil)
    }
}
#else
/// Takes what the share page or the share screen left for the app.
final class ReceivePlugin: Plugin, ReceiveCalls {
    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(look), name: Notification.Name("BloodBack"), object: nil)
        // An app that stays in front meanwhile, as beside the other one on an iPad, is told by the share page.
        if let group = Inbox.group {
            var token: Int32 = 0
            notify_register_dispatch("\(group).shared", &token, .main) { [weak self] _ in MainActor.assumeIsolated { self?.look() } }
        }
        // After "started", when the app can hear.
        DispatchQueue.main.async { [self] in
            #if DEBUG
            // `vein dev --share`: made-up content, as if it had just been shared.
            if let made = Self.madeUp {
                let link = made.hasPrefix("http://") || made.hasPrefix("https://")
                emit(ReceiveEvent.got(ReceiveShared(text: link ? "" : made, link: link ? made : "", files: [], data: "")))
            }
            #endif
            look()
        }
    }

    #if DEBUG
    /// What `vein dev --share` passed: `-VEIN_SHARE words`.
    private static var madeUp: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let at = args.firstIndex(of: "-VEIN_SHARE"), at + 1 < args.count else { return nil }
        return args[at + 1]
    }
    #endif

    @objc private func look() {
        let files = FileManager.default
        for (folder, item) in Inbox.waiting() {
            defer { try? files.removeItem(at: folder) }
            guard let item else { continue }
            var copies: [String] = []
            for name in item.names {
                let path = "tmp:received/\(folder.lastPathComponent.prefix(8))-\((name as NSString).lastPathComponent)"
                let to = BloodFiles.url(path)
                try? files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                if (try? files.moveItem(at: folder.appending(path: (name as NSString).lastPathComponent), to: to)) != nil { copies.append(path) }
            }
            emit(ReceiveEvent.got(ReceiveShared(text: item.text, link: item.link, files: copies, data: item.data)))
        }
    }

    private func notTheScreen() throws {
        #if DEBUG
        // `vein dev --share` runs the share screen in the app's place: what it would have done is said.
        if Self.madeUp != nil { return }
        #endif
        throw Failure(.unavailable, "Only the share screen keeps and finishes: see docs/device.md.")
    }
    func keep(shared: ReceiveShared) async throws {
        try notTheScreen()
        NSLog("vein dev: receive.keep: text %@, link %@, %d files, data %@", shared.text, shared.link, shared.files.count, shared.data)
    }
    func finish() async throws {
        try notTheScreen()
        NSLog("vein dev: receive.finish")
    }
}
#endif
