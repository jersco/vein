import UserNotifications

final class NotifyPlugin: Plugin, NotifyCalls, UNUserNotificationCenterDelegate {
    /// Everything asked of the notification service goes through this: see `NoteLine`.
    private let line = NoteLine()

    override func setup() { UNUserNotificationCenter.current().delegate = self }

    func here() async throws -> NotifyEvent { .here(.yes) }
    func access() async throws -> NotifyEvent {
        .access(try await line.take {
            switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
            case .notDetermined: NativeAccess.canAsk
            case .authorized: .allowed
            case .denied: .settingsOnly
            // What is left: they come in quietly, or only for a while.
            default: .partly
            }
        })
    }
    func ask() async throws -> NotifyEvent {
        // Not in the line, which would stand still until the person answers. It throws where notes were refused before,
        // which `access` says better.
        await Task.detached { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) }.value
        return try await access()
    }

    // A calendar trigger rings at its moment, and there is nothing to allow.
    func exact() async throws -> NotifyEvent { .exact(.allowed) }
    func askExact() async throws -> NotifyEvent { .exact(.allowed) }

    func after(note: NotifyNote, seconds: Double) async throws -> NotifyEvent {
        try await add(note) { UNTimeIntervalNotificationTrigger(timeInterval: max(0.1, seconds), repeats: false) }
    }
    func at(note: NotifyNote, time: Double) async throws -> NotifyEvent {
        try await add(note) {
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: Date(timeIntervalSince1970: time))
            return UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        }
    }
    func daily(note: NotifyNote, hour: Int, minute: Int) async throws -> NotifyEvent {
        try await add(note) { Self.repeating(hour: hour, minute: minute) }
    }
    func every(note: NotifyNote, seconds: Double) async throws -> NotifyEvent {
        // iOS ends an app that asks it to repeat faster.
        try await add(note) { UNTimeIntervalNotificationTrigger(timeInterval: max(60, seconds), repeats: true) }
    }
    func weekly(note: NotifyNote, weekday: Int, hour: Int, minute: Int) async throws -> NotifyEvent {
        try await add(note) { Self.repeating(hour: hour, minute: minute, weekday: weekday) }
    }
    func monthly(note: NotifyNote, day: Int, hour: Int, minute: Int) async throws -> NotifyEvent {
        try await add(note) { Self.repeating(hour: hour, minute: minute, day: day) }
    }
    // Waiting requests are kept through a restart of the phone and an update of the app.
    nonisolated private static func repeating(hour: Int, minute: Int, weekday: Int? = nil, day: Int? = nil) -> UNCalendarNotificationTrigger {
        UNCalendarNotificationTrigger(dateMatching: NoteTimes.matching(hour: hour, minute: minute, weekday: weekday, day: day), repeats: true)
    }
    func cancel(id: String) async throws {
        try await line.take {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [id])
            center.removeDeliveredNotifications(withIdentifiers: [id])
        }
    }
    func cancelAll() async throws {
        try await line.take {
            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
    }
    func waiting() async throws -> NotifyEvent {
        .waiting(try await line.take { await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier) })
    }
    func badge(count: Int) async throws { try await line.take { try await UNUserNotificationCenter.current().setBadgeCount(count) } }
    func category(id: String, buttons: [NotifyButton]) async throws {
        try await line.take {
            let center = UNUserNotificationCenter.current()
            let others = await center.notificationCategories().filter { $0.identifier != id }
            center.setNotificationCategories(others.union([UNNotificationCategory(identifier: id, actions: buttons.map(Self.action), intentIdentifiers: [])]))
        }
    }
    // Android sorts notifications into channels the person can turn off. Apple devices have no such thing.
    func channel(channel: NotifyChannel) async throws {}

    nonisolated private static func action(_ b: NotifyButton) -> UNNotificationAction {
        UNNotificationAction(identifier: b.id, title: b.words, options: b.destructive ? [.destructive, .foreground] : .foreground)
    }

    private func add(_ note: NotifyNote, _ trigger: @escaping @Sendable () -> UNNotificationTrigger) async throws -> NotifyEvent {
        try await line.take {
            let center = UNUserNotificationCenter.current()
            guard [.authorized, .provisional, .ephemeral].contains(await center.notificationSettings().authorizationStatus) else {
                throw Failure(.denied, "Notifications are not allowed for this app.")
            }
            let content = UNMutableNotificationContent()
            content.title = note.title
            content.body = note.body
            content.userInfo = ["data": note.data]
            content.sound = note.sound ? .default : nil
            if note.badge >= 0 { content.badge = note.badge as NSNumber }
            let actions = note.buttons.map(Self.action)
            if !actions.isEmpty {
                content.categoryIdentifier = actions.map { "\($0.identifier):\($0.title)" }.joined(separator: "|")
                // iOS keeps one set of categories for the whole app.
                let category = UNNotificationCategory(identifier: content.categoryIdentifier, actions: actions, intentIdentifiers: [])
                center.setNotificationCategories(await center.notificationCategories().union([category]))
            }
            try await center.add(UNNotificationRequest(identifier: note.id, content: content, trigger: trigger()))
            return NotifyEvent.scheduled(note.id)
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent note: UNNotification) async -> UNNotificationPresentationOptions {
        let id = note.request.identifier, shown = note.request.content
        let title = shown.title, body = shown.body, data = Self.data(shown.userInfo)
        await MainActor.run {
            emit(NotifyEvent.arrived(id: id, title: title, body: body, data: data))
            // A message from a server may carry something for the app. The `push` plugin passes it on.
            if note.request.trigger is UNPushNotificationTrigger { NotificationCenter.default.post(name: Notification.Name("BloodRemoteShown"), object: note.request.content.userInfo) }
        }
        return [.banner, .list, .sound, .badge]
    }
    // Not `async`: what iOS does once it is told we are done has to happen on the main thread, or it ends the app.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive answer: UNNotificationResponse, withCompletionHandler done: @escaping () -> Void) {
        let request = answer.notification.request, button = answer.actionIdentifier == UNNotificationDefaultActionIdentifier ? "" : answer.actionIdentifier
        let id = request.identifier, data = Self.data(request.content.userInfo)
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.emit(NotifyEvent.tapped(id: id, button: button, data: data)) }
            done()
        }
    }
    /// What `Note.data` was, or what a server put under "data".
    nonisolated private static func data(_ info: [AnyHashable: Any]) -> String {
        if let text = info["data"] as? String { return text }
        var rest: Any = info.filter { $0.key as? String != "aps" }
        if let data = info["data"] { rest = data }
        guard JSONSerialization.isValidJSONObject(rest), let json = try? JSONSerialization.data(withJSONObject: rest, options: .sortedKeys) else { return "" }
        return (rest as? [AnyHashable: Any])?.isEmpty == true ? "" : String(decoding: json, as: UTF8.self)
    }
}
