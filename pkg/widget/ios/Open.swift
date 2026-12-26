import AppIntents

/// A control with `v.opens` opens the app at that address. It is in the app's code and in the widgets': the control
/// hands it to the system, which brings the app forward and runs `perform` there, where the scene hears of the address
/// (pkg/native/ios/main.m). Apple's own `OpenURLIntent` takes only links to a site, not an app's own scheme.
@available(iOS 18.0, *)
struct BloodOpen: AppIntent {
    static let title: LocalizedStringResource = "Open", isDiscoverable = false
    static let openAppWhenRun = true
    @Parameter(title: "Address") var address: URL
    init() {}
    init(_ address: URL) { self.address = address }
    @MainActor func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: Notification.Name("BloodOpenAddress"), object: address)
        return .result()
    }
}
