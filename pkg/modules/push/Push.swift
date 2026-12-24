import UIKit
import UserNotifications

/// The device token for Apple's push service, and the messages that carry something for the app.
final class PushModule: Module {
    static weak var shared: PushModule?
    private var asking: [Call] = []
    private var token = ""

    override func setup() {
        PushModule.shared = self
        // One the person sees that arrives in front and wakes nobody. `notify` tells of it.
        NotificationCenter.default.addObserver(self, selector: #selector(shown), name: Notification.Name("BloodRemoteShown"), object: nil)
        on("here") { $0.reply("here") { $0.flag(true) } }
        on("register") { [unowned self] call in
            asking.append(call)
            UIApplication.shared.registerForRemoteNotifications()
        }
        on("unregister") { [unowned self] _ in
            token = ""
            UIApplication.shared.unregisterForRemoteNotifications()
        }
    }

    func registered(_ data: Data) {
        let new = data.map { String(format: "%02x", $0) }.joined()
        let asked = asking
        asking = []
        for call in asked { call.reply("token") { $0.text("apns"); $0.text(new) } }
        if asked.isEmpty && new != token { emit("token") { $0.text("apns"); $0.text(new) } }
        token = new
    }
    func refused(_ error: Error) {
        let asked = asking
        asking = []
        // Without the Push Notifications capability in the profile, Apple refuses.
        for call in asked { call.fail(.unavailable, error.localizedDescription) }
    }

    func received(_ info: [AnyHashable: Any], done: @escaping (UIBackgroundFetchResult) -> Void) {
        let front = UIApplication.shared.applicationState == .active
        let data = Self.data(info)
        // iOS gives 30 seconds, and counts them against the app.
        wake("message", { w, job in w.text(data); w.flag(front); w.int(job) }) { done($0 ? .newData : .failed) }
    }

    @objc private func shown(_ note: Notification) {
        guard let info = note.object as? [AnyHashable: Any], (info["aps"] as? [String: Any])?["content-available"] == nil, info["data"] != nil else { return }
        let data = Self.data(info)
        emit("message") { $0.text(data); $0.flag(true); $0.int(0) }
    }

    /// What the server put under "data", as text, or else everything it sent beside "aps", as JSON.
    static func data(_ info: [AnyHashable: Any]) -> String {
        if let text = info["data"] as? String { return text }
        var rest: Any = info.filter { $0.key as? String != "aps" }
        if let data = info["data"] { rest = data }
        guard JSONSerialization.isValidJSONObject(rest), let json = try? JSONSerialization.data(withJSONObject: rest, options: .sortedKeys) else { return "" }
        return String(decoding: json, as: UTF8.self)
    }
}

extension AppDelegate {
    @objc func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushModule.shared?.registered(deviceToken)
    }
    @objc func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        PushModule.shared?.refused(error)
    }
    @objc func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        guard let push = PushModule.shared else { return completionHandler(.noData) }
        push.received(userInfo, done: completionHandler)
    }
}
