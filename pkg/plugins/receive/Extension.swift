import UIKit

/// The app's page in the share sheet when the app has no `share/` screen of its own, a program of its own: it puts what
/// was shared where the app finds it the next time it is opened, says so, and closes. iOS does not let it open the app.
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
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let item = await Inbox.collect(extensionContext?.inputItems ?? [], into: folder).item
        guard !item.text.isEmpty || !item.link.isEmpty || !item.names.isEmpty else { return false }
        return (try? Inbox.keep(item, files: item.names.map { (folder.appending(path: $0), $0) }, as: UUID().uuidString)) != nil
    }
}
