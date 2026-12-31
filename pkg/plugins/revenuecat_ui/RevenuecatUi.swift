import RevenueCat
import RevenueCatUI
import UIKit

/// RevenueCat's paywall and Customer Center, presented over the app.
final class RevenuecatUiPlugin: Plugin, RevenuecatUiCalls, PaywallViewControllerDelegate, CustomerCenterViewControllerDelegate {
    private var waiting: CheckedContinuation<RevenuecatUiEvent, Error>?
    private var result = RevenuecatUiEvent.cancelled
    private var failed: Failure?

    private func kit() throws -> Purchases {
        guard Purchases.isConfigured else { throw Failure(.failed, "Call revenuecat.configure first.") }
        return Purchases.shared
    }
    private func show(_ controller: UIViewController) async throws -> RevenuecatUiEvent {
        try needsWindow()
        guard waiting == nil, let screen else { throw Failure(.unavailable, "The app is not on screen, or shows this already.") }
        result = .cancelled
        failed = nil
        return try await withCheckedThrowingContinuation { c in
            waiting = c
            screen.present(controller, animated: true)
        }
    }

    func paywall(offering: String) async throws -> RevenuecatUiEvent {
        let kit = try kit()
        var chosen: Offering?
        if !offering.isEmpty {
            do { chosen = try await kit.offerings().all[offering] } catch { throw revenuecatFailure(error) }
            if chosen == nil { throw Failure(.missing, "RevenueCat has no offering \(offering).") }
        }
        let paywall = PaywallViewController(offering: chosen, displayCloseButton: true)
        paywall.delegate = self
        let answer = try await show(paywall)
        // Their kit tells nobody that a paywall could not load: it says so itself and closes. Asked again, it fails again.
        if case .cancelled = answer, chosen == nil {
            do { _ = try await kit.offerings() } catch { throw revenuecatFailure(error) }
        }
        return answer
    }
    func paywallIfNeeded(entitlement: String, offering: String) async throws -> RevenuecatUiEvent {
        let info: CustomerInfo
        do { info = try await kit().customerInfo() } catch { throw revenuecatFailure(error) }
        if info.entitlements.active[entitlement] != nil { return .notPresented }
        return try await paywall(offering: offering)
    }
    func customerCenter() async throws -> RevenuecatUiEvent {
        _ = try kit()
        let center = CustomerCenterViewController(delegate: self)
        _ = try await show(center)
        return .closed
    }

    func paywallViewController(_ controller: PaywallViewController, didFinishPurchasingWith customerInfo: CustomerInfo) {
        result = .purchased(revenuecatRead(customerInfo))
        failed = nil
    }
    func paywallViewController(_ controller: PaywallViewController, didFinishRestoringWith customerInfo: CustomerInfo) {
        result = .restored(revenuecatRead(customerInfo))
        failed = nil
    }
    func paywallViewController(_ controller: PaywallViewController, didFailPurchasingWith error: NSError) { failed = revenuecatFailure(error) }
    func paywallViewController(_ controller: PaywallViewController, didFailRestoringWith error: NSError) { failed = revenuecatFailure(error) }
    func paywallViewControllerWasDismissed(_ controller: PaywallViewController) {
        if let failed { waiting?.resume(throwing: failed) } else { waiting?.resume(returning: result) }
        waiting = nil
    }
    // Theirs asks to be taken away when its close button is pressed, and tells again once it is going.
    func customerCenterViewControllerWasDismissed(_ controller: CustomerCenterViewController) {
        guard controller.isBeingDismissed else { return controller.dismiss(animated: true) }
        waiting?.resume(returning: .closed)
        waiting = nil
    }
}
