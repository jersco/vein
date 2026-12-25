import UIKit
import UserNotifications

/// The device token for Apple's push service, and the messages that carry something for the app.
final class PushPlugin: Plugin, PushCalls {
    static weak var shared: PushPlugin?
    private var asking: [CheckedContinuation<PushEvent, Error>] = []
    private var token = ""

    override func setup() {
        PushPlugin.shared = self
        // One the person sees that arrives in front and wakes nobody. `notify` tells of it.
        NotificationCenter.default.addObserver(self, selector: #selector(shown), name: Notification.Name("BloodRemoteShown"), object: nil)
    }

    func here() async throws -> PushEvent { .here(.yes) }
    func register() async throws -> PushEvent {
        try await withCheckedThrowingContinuation { done in
            asking.append(done)
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
    func unregister() async throws {
        token = ""
        UIApplication.shared.unregisterForRemoteNotifications()
    }

    func registered(_ data: Data) {
        let new = data.map { String(format: "%02x", $0) }.joined()
        let asked = asking
        asking = []
        for done in asked { done.resume(returning: .token(service: "apns", token: new)) }
        if asked.isEmpty && new != token { emit(PushEvent.token(service: "apns", token: new)) }
        token = new
    }
    func refused(_ error: Error) {
        let asked = asking
        asking = []
        // Without the Push Notifications capability in the profile, Apple refuses.
        for done in asked { done.resume(throwing: Failure(.unavailable, error.localizedDescription)) }
    }

    func received(_ info: [AnyHashable: Any], done: @escaping (UIBackgroundFetchResult) -> Void) {
        // A Mac app stays active with its window minimised, where nobody sees it: its scene says so.
        let front = UIApplication.shared.applicationState == .active
            && UIApplication.shared.connectedScenes.contains { $0.activationState == .foregroundActive }
        let data = Self.data(info)
        // iOS gives 30 seconds, and counts them against the app.
        wake(done: { done($0 ? .newData : .failed) }) { job in PushEvent.message(data: data, front: front, job: job) }
    }

    @objc private func shown(_ note: Notification) {
        guard let info = note.object as? [AnyHashable: Any], (info["aps"] as? [String: Any])?["content-available"] == nil, info["data"] != nil else { return }
        emit(PushEvent.message(data: Self.data(info), front: true, job: 0))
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
        PushPlugin.shared?.registered(deviceToken)
    }
    @objc func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        PushPlugin.shared?.refused(error)
    }
    @objc func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        guard let push = PushPlugin.shared else { return completionHandler(.noData) }
        push.received(userInfo, done: completionHandler)
    }
}
