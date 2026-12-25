import UIKit

/// A picked action comes through here: from the icon, or from Siri and Shortcuts, whose intents vein writes from app.json.
@MainActor enum Shortcuts {
    static let picked = Notification.Name("BloodShortcut")
    /// What was picked before the app could hear it.
    static var waiting: [String] = []
    static func pick(_ id: String) {
        waiting.append(id)
        NotificationCenter.default.post(name: picked, object: nil)
    }
}

final class ShortcutsPlugin: Plugin, ShortcutsCalls {
    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(tell), name: Shortcuts.picked, object: nil)
        // After "started", when the app can hear.
        DispatchQueue.main.async { [self] in
            if let item = BloodLaunchShortcut { BloodLaunchShortcut = nil; Shortcuts.waiting.append(item.type) }
            tell()
        }
    }
    func here() async throws -> ShortcutsEvent {
        #if targetEnvironment(macCatalyst)
        .here(.noneHere)
        #else
        .here(.yes)
        #endif
    }
    func set(actions: [ShortcutsAction]) async throws {
        UIApplication.shared.shortcutItems = actions.map {
            UIApplicationShortcutItem(type: $0.id, localizedTitle: $0.title, localizedSubtitle: $0.subtitle.isEmpty ? nil : $0.subtitle,
                                      icon: $0.symbol.isEmpty ? nil : UIApplicationShortcutIcon(systemImageName: $0.symbol))
        }
    }
    // A closed project's actions would stay on the icon and reach the next one.
    override func end() {
        NotificationCenter.default.removeObserver(self)
        UIApplication.shared.shortcutItems = nil
        Shortcuts.waiting = []
    }
    @objc private func tell() {
        let ids = Shortcuts.waiting
        Shortcuts.waiting = []
        for id in ids { emit(ShortcutsEvent.chosen(id)) }
    }
}

extension SceneDelegate {
    @objc(windowScene:performActionForShortcutItem:completionHandler:)
    func windowScene(_ windowScene: UIWindowScene, performActionFor item: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        Shortcuts.pick(item.type)
        completionHandler(true)
    }
}
