import StripePaymentSheet
import UIKit

/// Stripe's own payment sheet. The app's theme colors it, and the way back from a bank's page is the app's own link.
final class StripePlugin: Plugin, StripeCalls {
    private var sheet: PaymentSheet?
    private var link: NSObjectProtocol?

    override func setup() {
        // A bank's own app or page comes back through the app's link, which is Stripe's to read first.
        link = NotificationCenter.default.addObserver(forName: Notification.Name("BloodOpenURL"), object: nil, queue: .main) { note in
            guard let url = note.object as? URL else { return }
            MainActor.assumeIsolated { _ = StripeAPI.handleURLCallback(with: url) }
        }
    }

    override func end() {
        if let link { NotificationCenter.default.removeObserver(link) }
    }

    func paymentSheet(publishableKey: String, merchantDisplayName: String, intent: StripeIntent, customerId: String,
                      customerSessionClientSecret: String, applePay: Bool, googlePay: Bool, merchantCountryCode: String,
                      currencyCode: String, delayed: Bool, look: StripeLook, refused: String) async throws -> StripeEvent {
        if !refused.isEmpty { throw Failure(.failed, refused) }
        if sheet != nil { throw Failure(.failed, "A payment sheet is already open.") }
        var setup = PaymentSheet.Configuration()
        setup.apiClient = STPAPIClient(publishableKey: publishableKey)
        setup.merchantDisplayName = merchantDisplayName
        setup.allowsDelayedPaymentMethods = delayed
        if !customerId.isEmpty { setup.customer = .init(id: customerId, customerSessionClientSecret: customerSessionClientSecret) }
        if applePay {
            let merchant = (config["stripe"] as? [String: Any])?["merchant_id"] as? String ?? ""
            if merchant.isEmpty {
                throw Failure(.missing, "Apple Pay needs your merchant id: \"stripe\": {\"merchant_id\": \"merchant.com.you.app\"} in app.json.")
            }
            setup.applePay = .init(merchantId: merchant, merchantCountryCode: merchantCountryCode)
        }
        if let scheme = ownScheme() { setup.returnURL = "\(scheme)://stripe-redirect" }
        setup.appearance = appearance(look)
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let shown: PaymentSheet
        switch intent {
        case .payment(let secret): shown = PaymentSheet(paymentIntentClientSecret: secret, configuration: setup)
        case .setup(let secret): shown = PaymentSheet(setupIntentClientSecret: secret, configuration: setup)
        }
        sheet = shown
        let result = await withCheckedContinuation { done in
            shown.present(from: screen) { done.resume(returning: $0) }
        }
        sheet = nil
        switch result {
        case .completed: return .completed
        case .canceled: return .cancelled
        case .failed(let error): throw no(error)
        }
    }

    /// The first of app.json's "links".
    private func ownScheme() -> String? {
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]]
        return (types?.first?["CFBundleURLSchemes"] as? [String])?.first
    }

    /// A no, or what kept Stripe from answering, with Stripe's own words. `theirCode` is the bank's reason where it gave
    /// one, else Stripe's code, else its type.
    private func no(_ error: Error) -> Failure {
        NSLog("Blood: stripe: %@", "\(error)")
        let error = error as NSError
        if error.domain == NSURLErrorDomain || (error.domain == STPError.stripeDomain && error.code == STPErrorCode.connectionError.rawValue) {
            return Failure(.unavailable, error.localizedDescription)
        }
        // Where Stripe names no code, as for a bad key, the kit may hand back an empty one: the type says more.
        let theirs = [STPError.stripeDeclineCodeKey, STPError.stripeErrorCodeKey, STPError.stripeErrorTypeKey]
            .compactMap { error.userInfo[$0] as? String }.first { !$0.isEmpty }
        return Failure(.failed, error.userInfo[STPError.errorMessageKey] as? String ?? error.localizedDescription, theirCode: theirs ?? "")
    }

    private func appearance(_ look: StripeLook) -> PaymentSheet.Appearance {
        var a = PaymentSheet.Appearance()
        func color(_ of: @escaping (StripePaint) -> Int) -> UIColor {
            UIColor { traits in argb(of(traits.userInterfaceStyle == .dark ? look.dark : look.light)) }
        }
        a.colors.primary = color { $0.tint }
        a.colors.background = color { $0.background }
        a.colors.componentBackground = color { $0.surface }
        a.colors.componentBorder = color { $0.border }
        a.colors.componentDivider = color { $0.divider }
        a.colors.text = color { $0.text }
        a.colors.textSecondary = color { $0.secondary }
        a.colors.componentText = color { $0.text }
        a.colors.componentPlaceholderText = color { $0.placeholder }
        a.colors.icon = color { $0.secondary }
        a.colors.danger = color { $0.danger }
        a.primaryButton.backgroundColor = color { $0.tint }
        a.primaryButton.textColor = color { $0.onTint }
        a.primaryButton.cornerRadius = CGFloat(look.buttonRadius)
        a.cornerRadius = CGFloat(look.fieldRadius)
        a.borderWidth = CGFloat(look.border)
        if let family = family(look.font) { a.font.base = UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: family]), size: 17) }
        return a
    }

    /// The family of app.json's "fonts" that the theme names, by `ui.ios.family_key`, or nil for the system's font.
    private func family(_ key: Int) -> String? {
        let names = Bundle.main.object(forInfoDictionaryKey: "BloodFamilies") as? [String] ?? []
        if key == 1 { return names.first }
        return names.first { name in
            name.utf8.reduce(UInt32(0x811C9DC5)) { ($0 ^ UInt32($1)) &* 0x01000193 } & 0x7FFF_FFFF == UInt32(truncatingIfNeeded: key)
        }
    }
}

private func argb(_ v: Int) -> UIColor {
    UIColor(red: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: CGFloat(v >> 24) / 255)
}
