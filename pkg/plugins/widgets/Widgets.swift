import UIKit
import WidgetKit
#if !targetEnvironment(macCatalyst)
import ActivityKit
#endif

final class WidgetsPlugin: Plugin, WidgetsCalls {
    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(active), name: UIApplication.didBecomeActiveNotification, object: nil)
        DispatchQueue.main.async { [self] in active() }
    }
    @objc private func active() { for kind in BloodShared.takeNews() { emit(WidgetsEvent.data(kind: kind, data: BloodShared.data(kind))) } }

    func publish(kind: String, data: String) async throws {
        guard BloodShared.data(kind) != data else { return }
        BloodShared.set(kind, data, byWidget: false)
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
        #if !targetEnvironment(macCatalyst)
        if #available(iOS 18.0, *) { ControlCenter.shared.reloadControls(ofKind: "\(kind).control") }
        #endif
    }
    func load(kind: String) async throws -> WidgetsEvent { .data(kind: kind, data: BloodShared.data(kind)) }
    func sharePicture(name: String, path: String) async throws {
        let from = BloodFiles.url(path)
        guard let to = BloodShared.picture(name) else { throw Failure(.unavailable, "Widgets cannot see the app's files without its App Group.") }
        try Data(contentsOf: from).write(to: to, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    #if targetEnvironment(macCatalyst)
    func show(name: String, lock: Data, compactLeading: Data, compactTrailing: Data, minimal: Data, leading: Data, trailing: Data, center: Data, bottom: Data, pushed: Bool) async throws -> WidgetsEvent {
        throw Failure(.unavailable, "A Mac has no Live Activities.")
    }
    func startTokens() async throws { throw Failure(.unavailable, "A Mac has no Live Activities.") }
    func finishActivity(name: String, seconds: Double) async throws {}
    #else
    func show(name: String, lock: Data, compactLeading: Data, compactTrailing: Data, minimal: Data, leading: Data, trailing: Data, center: Data, bottom: Data, pushed: Bool) async throws -> WidgetsEvent {
        let places = ["lock": lock, "compact_leading": compactLeading, "compact_trailing": compactTrailing, "minimal": minimal,
                      "leading": leading, "trailing": trailing, "center": center, "bottom": bottom]
        let content = ActivityContent(state: BloodActivity.ContentState(parts: places.filter { !$0.value.isEmpty }), staleDate: nil)
        if let running = WidgetsPlugin.running(name) {
            await running.update(content)
            return .started(name)
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { throw Failure(.denied, "Live Activities are turned off for this app.") }
        let made = try Activity.request(attributes: BloodActivity(name: name), content: content, pushType: pushed ? .token : nil)
        if pushed { tokens(made) }
        return .started(name)
    }
    func startTokens() async throws {
        guard #available(iOS 17.2, *) else { throw Failure(.unavailable, "Starting an activity by push needs iOS 17.2.") }
        Task { @MainActor in
            for await data in Activity<BloodActivity>.pushToStartTokenUpdates { emit(WidgetsEvent.activityToken(name: "", token: Self.hex(data))) }
        }
        Task { @MainActor in
            for await made in Activity<BloodActivity>.activityUpdates { tokens(made) }
        }
    }
    func finishActivity(name: String, seconds: Double) async throws {
        await WidgetsPlugin.running(name)?.end(nil, dismissalPolicy: seconds < 0 ? .default : seconds == 0 ? .immediate : .after(.now + seconds))
    }

    private var told: Set<String> = []
    private static func hex(_ data: Data) -> String { data.map { String(format: "%02x", $0) }.joined() }
    private func tokens(_ activity: Activity<BloodActivity>) {
        guard told.insert(activity.id).inserted else { return }
        Task { @MainActor in
            for await data in activity.pushTokenUpdates { emit(WidgetsEvent.activityToken(name: activity.attributes.name, token: Self.hex(data))) }
        }
    }
    private static func running(_ name: String) -> Activity<BloodActivity>? {
        Activity<BloodActivity>.activities.first { $0.attributes.name == name && ($0.activityState == .active || $0.activityState == .stale) }
    }
    #endif
}
