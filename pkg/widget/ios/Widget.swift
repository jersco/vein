import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// The way into the Blood code, one call at a time.
enum BloodCode {
    private static let lock = NSLock()

    private static func call(_ body: (UnsafeMutablePointer<UInt8>, Int) -> UInt64) -> Data {
        lock.withLock {
            guard blood_thread_enter() == 0 else { return Data() }
            defer { blood_thread_leave() }
            var out = [UInt8](repeating: 0, count: 16384)
            for _ in 0..<2 {
                let n = Int(out.withUnsafeMutableBufferPointer { body($0.baseAddress!, $0.count) })
                if n <= out.count { return Data(out.prefix(n)) }
                out = [UInt8](repeating: 0, count: n)
            }
            return Data()
        }
    }
    static func draw(_ kind: String, size: UInt32, now: Date, preview: Bool, data: String) -> BloodTree {
        let k = Array(kind.utf8), d = Array(data.utf8)
        return BloodTree(call { blood_widget_draw(k, k.count, size, now.timeIntervalSince1970, preview, d, d.count, $0, $1) })
    }
    static func tap(_ kind: String, _ action: String, data: String) -> String {
        let k = Array(kind.utf8), a = Array(action.utf8), d = Array(data.utf8)
        return String(decoding: call { blood_widget_tap(k, k.count, a, a.count, Date.now.timeIntervalSince1970, d, d.count, $0, $1) }, as: UTF8.self)
    }
}

struct BloodEntry: TimelineEntry { let date: Date, kind: String, tree: BloodTree }

struct BloodProvider: TimelineProvider {
    let kind: String

    private func entry(_ context: Context, at date: Date = .now) -> BloodEntry {
        let size: UInt32 = switch context.family {
            case .systemSmall: 0
            case .systemMedium: 1
            case .accessoryCircular: 3
            case .accessoryRectangular: 4
            case .accessoryInline: 5
            default: 2
        }
        return BloodEntry(date: date, kind: kind, tree: BloodCode.draw(kind, size: size, now: date, preview: context.isPreview, data: BloodShared.data(kind)))
    }
    func placeholder(in context: Context) -> BloodEntry { entry(context) }
    func getSnapshot(in context: Context, completion: @escaping (BloodEntry) -> Void) { completion(entry(context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BloodEntry>) -> Void) {
        let first = entry(context)
        guard let minutes = first.tree.refresh, minutes > 0 else { return completion(Timeline(entries: [first], policy: .never)) }
        // Several at once, because iOS wakes a widget only so often.
        let later = (1..<8).map { entry(context, at: first.date.addingTimeInterval(Double($0) * minutes * 60)) }
        completion(Timeline(entries: [first] + later, policy: .atEnd))
    }
}

struct BloodWidgetView: View {
    let entry: BloodEntry
    var body: some View {
        Group {
            if entry.tree.nodes.count == 1 { BloodNodes(nodes: entry.tree.nodes, kind: entry.kind) } else { VStack { BloodNodes(nodes: entry.tree.nodes, kind: entry.kind) } }
        }
        .environment(\.bloodDrawn, entry.date)
        .containerBackground(for: .widget) { BloodBackground(inks: entry.tree.background) }
        .widgetURL(entry.tree.opens)
    }
}

#if !targetEnvironment(macCatalyst)
/// What a kind's control shows now: its `widget.View.control`, asked for in size 6, `.Control`.
struct BloodControl {
    var action = "", symbol = "questionmark", words = "", on = false, opens: URL?
    init(_ kind: String, preview: Bool) {
        let tree = BloodCode.draw(kind, size: 6, now: .now, preview: preview, data: BloodShared.data(kind))
        opens = tree.opens
        for case .control(let action, let symbol, let words, let on) in tree.nodes {
            self.action = action
            // `apple|android|web`: Apple's comes first.
            self.symbol = symbol.split(separator: "|").first.map(String.init) ?? self.symbol
            self.words = words
            self.on = on ?? false
        }
    }
}

@available(iOS 18.0, *)
struct BloodControlProvider: ControlValueProvider {
    let kind: String
    var previewValue: BloodControl { BloodControl(kind, preview: true) }
    func currentValue() async throws -> BloodControl { BloodControl(kind, preview: false) }
}

/// A turn of a control that is a switch.
@available(iOS 18.0, *)
struct BloodSwitch: SetValueIntent {
    static let title: LocalizedStringResource = "Switch", isDiscoverable = false
    @Parameter(title: "Widget") var kind: String
    @Parameter(title: "Action") var action: String
    @Parameter(title: "On") var value: Bool
    init() {}
    init(kind: String, action: String) { self.kind = kind; self.action = action }
    func perform() async throws -> some IntentResult {
        // The system says what the switch was put to. `tap` is asked only where that is not how it is already.
        if BloodControl(kind, preview: false).on != value { BloodShared.set(kind, BloodCode.tap(kind, action, data: BloodShared.data(kind)), byWidget: true) }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
#endif

/// A touch on `widget.View.button` or on a control that is a button. It runs here, in the widget's process.
struct BloodTap: AppIntent {
    static let title: LocalizedStringResource = "Tap", isDiscoverable = false
    @Parameter(title: "Widget") var kind: String
    @Parameter(title: "Action") var action: String
    init() {}
    init(kind: String, action: String) { self.kind = kind; self.action = action }
    func perform() async throws -> some IntentResult {
        BloodShared.set(kind, BloodCode.tap(kind, action, data: BloodShared.data(kind)), byWidget: true)
        #if !targetEnvironment(macCatalyst)
        // The same data may show in a control too.
        if #available(iOS 18.0, *) { ControlCenter.shared.reloadAllControls() }
        #endif
        return .result()
    }
}

#if !targetEnvironment(macCatalyst)
/// A touch on a control that is a button: `tap`, or with `v.opens` the app at that address.
@available(iOS 18.0, *)
struct BloodPress: AppIntent {
    static let title: LocalizedStringResource = "Press", isDiscoverable = false
    @Parameter(title: "Widget") var kind: String
    @Parameter(title: "Action") var action: String
    init() {}
    init(kind: String, action: String) { self.kind = kind; self.action = action }
    // The result's type must not say what may follow: iOS then opens the app at every press, also one that opens
    // nothing. Only iOS 18.2 has such a result for opening, so before it a control with `v.opens` does nothing.
    func perform() async throws -> some IntentResult {
        if let address = BloodControl(kind, preview: false).opens {
            if #available(iOS 18.2, *) { return .result(opensIntent: BloodOpen(address)) }
        } else {
            _ = try await BloodTap(kind: kind, action: action).perform()
        }
        return .result()
    }
}

struct BloodLiveActivity: Widget {
    private func tree(_ context: ActivityViewContext<BloodActivity>, _ name: String) -> BloodTree {
        BloodTree(context.state.parts(later: context.isStale)[name] ?? Data())
    }
    private func part(_ context: ActivityViewContext<BloodActivity>, _ name: String) -> some View {
        let tree = tree(context, name)
        // Clocks end at the island's far side there.
        return HStack { BloodNodes(nodes: tree.nodes, kind: context.attributes.name) }.environment(\.bloodEdge, name.hasSuffix("trailing") ? .trailing : .leading)
    }
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BloodActivity.self) { context in
            let tree = tree(context, "lock")
            part(context, "lock").padding(16).background { if tree.background != nil { BloodBackground(inks: tree.background) } }.widgetURL(tree.opens)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { part(context, "leading") }
                DynamicIslandExpandedRegion(.trailing) { part(context, "trailing") }
                DynamicIslandExpandedRegion(.center) { part(context, "center") }
                DynamicIslandExpandedRegion(.bottom) { part(context, "bottom") }
            } compactLeading: { part(context, "compact_leading") } compactTrailing: { part(context, "compact_trailing") } minimal: { part(context, "minimal") }
        }
    }
}
#endif
