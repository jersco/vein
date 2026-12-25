import CoreHaptics
import UIKit

final class HapticsPlugin: Plugin, HapticsCalls {
    // Kept, so the engine is warm for the next tap.
    private let ticks = UISelectionFeedbackGenerator(), outcomes = UINotificationFeedbackGenerator()
    private var taps: [HapticsWeight: UIImpactFeedbackGenerator] = [:]

    func tap(weight: HapticsWeight) {
        let tap = taps[weight] ?? UIImpactFeedbackGenerator(style: style(weight))
        taps[weight] = tap
        tap.impactOccurred()
    }
    func tick() { ticks.selectionChanged() }
    func here() async throws -> HapticsEvent { .here(CHHapticEngine.capabilitiesForHardware().supportsHaptics ? .yes : .noneHere) }
    func outcome(how: HapticsOutcome) { outcomes.notificationOccurred(type(how)) }

    private func style(_ weight: HapticsWeight) -> UIImpactFeedbackGenerator.FeedbackStyle {
        switch weight {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .soft: .soft
        case .rigid: .rigid
        }
    }
    private func type(_ how: HapticsOutcome) -> UINotificationFeedbackGenerator.FeedbackType {
        switch how {
        case .success: .success
        case .warning: .warning
        case .error: .error
        }
    }
}
