import UIKit
import WidgetKit
#if !targetEnvironment(macCatalyst)
import ActivityKit
#endif

final class HomeModule: Module {
    private static let places = ["lock", "compact_leading", "compact_trailing", "minimal", "leading", "trailing", "center", "bottom"]

    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(active), name: UIApplication.didBecomeActiveNotification, object: nil)
        DispatchQueue.main.async { [self] in active() }

        on("publish") { call in
            let kind = call.args.text(), data = call.args.text()
            guard BloodShared.data(kind) != data else { return }
            BloodShared.set(kind, data, byWidget: false)
            WidgetCenter.shared.reloadTimelines(ofKind: kind)
        }
        on("load") { [unowned self] call in tell(call.args.text()) { call.reply("data", $0) } }
        on("picture") { call in
            let name = call.args.text(), from = BloodFiles.url(call.args.text())
            guard let to = BloodShared.picture(name) else { throw Failure(.unavailable, "Widgets cannot see the app's files without its App Group.") }
            try Data(contentsOf: from).write(to: to, options: .atomic)
            WidgetCenter.shared.reloadAllTimelines()
        }
        #if targetEnvironment(macCatalyst)
        on("activity") { _ in throw Failure(.unavailable, "A Mac has no Live Activities.") }
        on("start_tokens") { _ in throw Failure(.unavailable, "A Mac has no Live Activities.") }
        on("end") { _ in }
        #else
        on("activity", waiting: { [unowned self] call in
            let name = call.args.text()
            var parts: [String: Data] = [:]
            for place in HomeModule.places {
                let tree = call.args.data()
                if !tree.isEmpty { parts[place] = tree }
            }
            let pushed = call.args.flag()
            let content = ActivityContent(state: BloodActivity.ContentState(parts: parts), staleDate: nil)
            if let running = HomeModule.running(name) {
                await running.update(content)
                return call.reply("started") { $0.text(name) }
            }
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { throw Failure(.denied, "Live Activities are turned off for this app.") }
            let made = try Activity.request(attributes: BloodActivity(name: name), content: content, pushType: pushed ? .token : nil)
            call.reply("started") { $0.text(name) }
            if pushed { tokens(made) }
        })
        on("start_tokens") { [unowned self] _ in
            guard #available(iOS 17.2, *) else { throw Failure(.unavailable, "Starting an activity by push needs iOS 17.2.") }
            Task { @MainActor in
                for await data in Activity<BloodActivity>.pushToStartTokenUpdates { emit("token") { $0.text(""); $0.text(Self.hex(data)) } }
            }
            Task { @MainActor in
                for await made in Activity<BloodActivity>.activityUpdates { tokens(made) }
            }
        }
        on("end", waiting: { call in
            let running = HomeModule.running(call.args.text()), seconds = call.args.num()
            await running?.end(nil, dismissalPolicy: seconds < 0 ? .default : seconds == 0 ? .immediate : .after(.now + seconds))
        })
        #endif
    }
    #if !targetEnvironment(macCatalyst)
    private var told: Set<String> = []
    private static func hex(_ data: Data) -> String { data.map { String(format: "%02x", $0) }.joined() }
    private func tokens(_ activity: Activity<BloodActivity>) {
        guard told.insert(activity.id).inserted else { return }
        Task { @MainActor in
            for await data in activity.pushTokenUpdates { emit("token") { $0.text(activity.attributes.name); $0.text(Self.hex(data)) } }
        }
    }
    private static func running(_ name: String) -> Activity<BloodActivity>? {
        Activity<BloodActivity>.activities.first { $0.attributes.name == name && ($0.activityState == .active || $0.activityState == .stale) }
    }
    #endif
    private func tell(_ kind: String, _ send: ((inout PacketWriter) -> Void) -> Void) { send { $0.text(kind); $0.text(BloodShared.data(kind)) } }
    @objc private func active() { for kind in BloodShared.takeNews() { tell(kind) { emit("data", $0) } } }
}
