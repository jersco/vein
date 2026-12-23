import UIKit

final class HapticsModule: Module {
    // Kept, so the engine is warm for the next tap.
    private let ticks = UISelectionFeedbackGenerator(), outcomes = UINotificationFeedbackGenerator()
    private var taps: [Int: UIImpactFeedbackGenerator] = [:]

    override func setup() {
        on("tap") { [unowned self] call in
            let style = call.args.int()
            let tap = taps[style] ?? UIImpactFeedbackGenerator(style: UIImpactFeedbackGenerator.FeedbackStyle(rawValue: style) ?? .medium)
            taps[style] = tap
            tap.impactOccurred()
        }
        on("tick") { [unowned self] _ in ticks.selectionChanged() }
        on("outcome") { [unowned self] call in outcomes.notificationOccurred(UINotificationFeedbackGenerator.FeedbackType(rawValue: call.args.int()) ?? .success) }
    }
}
