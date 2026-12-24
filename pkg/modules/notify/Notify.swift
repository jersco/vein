import UserNotifications

final class NotifyModule: Module, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()

    override func setup() {
        center.delegate = self
        on("ask", waiting: { [unowned self] call in
            let yes = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            call.reply("allowed") { $0.flag(yes) }
        })
        on("after", waiting: { [unowned self] call in
            let note = content(call)
            try await add(note, UNTimeIntervalNotificationTrigger(timeInterval: max(0.1, call.args.num()), repeats: false), call)
        })
        on("at", waiting: { [unowned self] call in
            let note = content(call)
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: call.args.date())
            try await add(note, UNCalendarNotificationTrigger(dateMatching: when, repeats: false), call)
        })
        on("daily", waiting: { [unowned self] call in
            let note = content(call)
            try await add(note, UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: call.args.int(), minute: call.args.int()), repeats: true), call)
        })
        on("cancel") { [unowned self] call in
            let id = [call.args.text()]
            center.removePendingNotificationRequests(withIdentifiers: id)
            center.removeDeliveredNotifications(withIdentifiers: id)
        }
        on("cancel_all") { [unowned self] _ in
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
        on("waiting", waiting: { [unowned self] call in
            let ids = await center.pendingNotificationRequests().map(\.identifier)
            call.reply("waiting") { $0.list(ids) { $0.text($1) } }
        })
        on("badge", waiting: { [unowned self] call in try await center.setBadgeCount(call.args.int()) })
        on("category", waiting: { [unowned self] call in
            let id = call.args.text()
            let buttons = call.args.list { Self.button(call.args) }
            let others = await center.notificationCategories().filter { $0.identifier != id }
            center.setNotificationCategories(others.union([UNNotificationCategory(identifier: id, actions: buttons, intentIdentifiers: [])]))
        })
        // Android sorts notifications into channels the person can turn off. Apple devices have no such thing.
        on("channel") { _ in }
    }

    private static func button(_ a: PacketReader) -> UNNotificationAction {
        UNNotificationAction(identifier: a.text(), title: a.text(), options: a.flag() ? [.destructive, .foreground] : .foreground)
    }

    private func content(_ call: Call) -> (id: String, content: UNMutableNotificationContent, category: UNNotificationCategory?) {
        let a = call.args, id = a.text(), note = UNMutableNotificationContent()
        note.title = a.text()
        note.body = a.text()
        note.userInfo = ["data": a.text()]
        note.sound = a.flag() ? .default : nil
        let badge = a.int()
        if badge >= 0 { note.badge = badge as NSNumber }
        let buttons = a.list { Self.button(a) }
        _ = a.text() // the Android channel
        if buttons.isEmpty { return (id, note, nil) }
        note.categoryIdentifier = buttons.map { "\($0.identifier):\($0.title)" }.joined(separator: "|")
        return (id, note, UNNotificationCategory(identifier: note.categoryIdentifier, actions: buttons, intentIdentifiers: []))
    }

    private func add(_ note: (id: String, content: UNMutableNotificationContent, category: UNNotificationCategory?), _ trigger: UNNotificationTrigger, _ call: Call) async throws {
        guard [.authorized, .provisional, .ephemeral].contains(await center.notificationSettings().authorizationStatus) else {
            throw Failure(.denied, "Notifications are not allowed. Call notify.ask first.")
        }
        if let category = note.category {
            // iOS keeps one set of categories for the whole app.
            center.setNotificationCategories(await center.notificationCategories().union([category]))
        }
        try await center.add(UNNotificationRequest(identifier: note.id, content: note.content, trigger: trigger))
        call.reply("scheduled") { $0.text(note.id) }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent note: UNNotification) async -> UNNotificationPresentationOptions {
        let id = note.request.identifier
        await MainActor.run {
            emit("arrived") { $0.text(id) }
            // A message from a server may carry something for the app. The `push` module passes it on.
            if note.request.trigger is UNPushNotificationTrigger { NotificationCenter.default.post(name: Notification.Name("BloodRemoteShown"), object: note.request.content.userInfo) }
        }
        return [.banner, .list, .sound, .badge]
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive answer: UNNotificationResponse) async {
        let request = answer.notification.request, button = answer.actionIdentifier == UNNotificationDefaultActionIdentifier ? "" : answer.actionIdentifier
        let data = Self.data(request.content.userInfo)
        await MainActor.run { emit("tapped") { $0.text(request.identifier); $0.text(button); $0.text(data) } }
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
