#if !targetEnvironment(macCatalyst)
import MarketplaceKit
#endif
import UIKit

final class ApplicationPlugin: Plugin, ApplicationCalls {
    override func setup() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(active), name: Notification.Name("BloodBack"), object: nil)
        center.addObserver(self, selector: #selector(inactive), name: Notification.Name("BloodLeft"), object: nil)
        center.addObserver(self, selector: #selector(keyboardMoves), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        center.addObserver(self, selector: #selector(appStopped), name: Notification.Name("BloodStopped"), object: nil)
    }
    /// The app that asked for these is gone, and the one "Start again" opens has not.
    @objc private func appStopped() {
        UIApplication.shared.isIdleTimerDisabled = false
        drag.view?.removeGestureRecognizer(drag)
    }

    func about() async throws -> ApplicationEvent {
        let info = Bundle.main.infoDictionary ?? [:]
        // The app's own folder is made when it is installed.
        let home = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let installed = (try? home?.resourceValues(forKeys: [.creationDateKey]))?.creationDate
        return .about(ApplicationAbout(
            name: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? "", id: Bundle.main.bundleIdentifier ?? "",
            version: info["CFBundleShortVersionString"] as? String ?? "", build: info["CFBundleVersion"] as? String ?? "",
            installed: Int(installed?.timeIntervalSince1970 ?? 0), source: await Self.source(), dev: Self.dev,
            project: Self.project))
    }

    /// What `vein dev` says on the command line of a Mac app.
    private static var project: String {
        let words = ProcessInfo.processInfo.arguments
        guard dev, let at = words.firstIndex(of: "-VEIN_PROJECT"), at + 1 < words.count else { return "" }
        return words[at + 1]
    }

    /// A build made for development, or a project that Vein Go shows.
    private static var dev: Bool {
        #if DEBUG
        true
        #elseif BLOOD_GUEST
        BloodFiles.guest != nil
        #else
        false
        #endif
    }

    func locale() async throws -> ApplicationEvent {
        let here = Locale.current, languages = Locale.preferredLanguages, calendar = "\(Calendar.current.identifier)"
        return .locale(ApplicationLocale(
            languages: languages, country: here.region?.identifier ?? "", currency: here.currency?.identifier ?? "",
            decimal: here.decimalSeparator ?? ".", grouping: here.groupingSeparator ?? ",",
            hours24: !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: here) ?? "").contains("a"),
            rightToLeft: Locale.Language(identifier: languages.first ?? "en").characterDirection == .rightToLeft,
            calendar: calendar == "gregorian" ? "gregory" : calendar.hasPrefix("islamic") ? "islamic" : calendar))
    }

    func now() async throws -> ApplicationEvent { .now(Int(Date().timeIntervalSince1970.rounded(.down))) }

    func clock(answers: Answers<ApplicationEvent>) async throws {
        let center = NotificationCenter.default
        let send = {
            let now = Date(), zone = TimeZone.current
            var at = now.addingTimeInterval(-5 * 366 * 86400), shifts = [(at, zone.secondsFromGMT(for: at))]
            while let next = zone.nextDaylightSavingTimeTransition(after: at), next < now.addingTimeInterval(2 * 366 * 86400), next > at {
                shifts.append((next, zone.secondsFromGMT(for: next)))
                at = next
            }
            let order = DateFormatter.dateFormat(fromTemplate: "dMMMM", options: 0, locale: .current) ?? "MMMM d"
            answers.send(.time(ApplicationClock(
                now: Int(now.timeIntervalSince1970.rounded(.down)),
                zone: shifts.map { ApplicationShift(from: Int($0.0.timeIntervalSince1970.rounded(.up)), ahead: $0.1) },
                place: zone.identifier, weekStart: Calendar.current.firstWeekday - 1,
                metric: Locale.current.measurementSystem == .metric,
                dayFirst: order.firstIndex(of: "d") ?? order.endIndex < order.firstIndex(of: "M") ?? order.endIndex)))
        }
        let minute = Timer(fire: Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 60).rounded(.down) * 60 + 60.02), interval: 60, repeats: true) { _ in MainActor.assumeIsolated(send) }
        minute.tolerance = 0.2
        RunLoop.main.add(minute, forMode: .common)
        let watching = [Notification.Name("BloodBack"), .NSSystemTimeZoneDidChange, UIApplication.significantTimeChangeNotification]
            .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
        answers.onStop { minute.invalidate(); watching.forEach(center.removeObserver) }
        send()
    }

    func open(link: String) async throws {
        try needsWindow()
        guard let url = URL(string: link), await UIApplication.shared.open(url) else { throw Failure(.unavailable, "Nothing on this device opens \(link).") }
    }
    func bare(link: String) async throws {
        #if DEBUG
        NSLog("Blood: application.open(\"%@\") opens nothing: an address starts with its scheme. For a web page, write \"https://%@\".", link, link)
        #endif
    }
    func canOpen(link: String) async throws -> ApplicationEvent {
        .canOpen(link: link, can: URL(string: link).map(UIApplication.shared.canOpenURL) ?? false)
    }
    func settings() async throws { try needsWindow(); _ = await UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
    func hideKeyboard() async throws { screen?.view.window?.endEditing(true) }
    func dragHidesKeyboard(on: Bool) async throws {
        drag.view?.removeGestureRecognizer(drag)
        if on { screen?.view.window?.addGestureRecognizer(drag) }
    }
    private var kept = false
    func awake(on: Bool) async throws { if !isSeat { kept = on; UIApplication.shared.isIdleTimerDisabled = on } }
    func frameMeter(on: Bool) async throws { if !isSeat { NotificationCenter.default.post(name: Notification.Name("BloodMeter"), object: on) } }
    override func end() { if kept { UIApplication.shared.isIdleTimerDisabled = false } }
    /// Where this copy came from. A simulator was given it by nobody.
    private static func source() async -> String {
        // A Mac has no marketplaces to ask about.
        #if !targetEnvironment(simulator) && !targetEnvironment(macCatalyst)
        if #available(iOS 17.4, *), let distributor = try? await AppDistributor.current {
            switch distributor {
            case .appStore: return "store"
            case .testFlight: return "testflight"
            case .web: return "web"
            case .marketplace(let store): return store
            default: return ""
            }
        }
        #endif
        return ""
    }
    /// Where the keyboard begins, on the screen: below it all while there is none.
    private var keyboardTop = CGFloat.greatestFiniteMagnitude
    @objc private func keyboardMoves(_ note: Notification) {
        if let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect { keyboardTop = frame.minY }
    }

    /// Watches beside the app's own touches, and takes none from them.
    private lazy var drag: UIPanGestureRecognizer = {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(dragged))
        pan.cancelsTouchesInView = false
        pan.delegate = self
        return pan
    }()
    @objc private func dragged(_ pan: UIPanGestureRecognizer) {
        guard let window = pan.view as? UIWindow, pan.velocity(in: window).y > 0,
              window.convert(pan.location(in: window), to: window.screen.coordinateSpace).y >= keyboardTop else { return }
        // Blood's host would open the keyboard again for a field of its own, so it is told first.
        NotificationCenter.default.post(name: Notification.Name("BloodKeyboardPutAway"), object: window)
        window.endEditing(true)
    }

    @objc private func active() { emit(ApplicationEvent.active) }
    @objc private func inactive() { emit(ApplicationEvent.inactive) }
}

extension ApplicationPlugin: UIGestureRecognizerDelegate {
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool { true }
    // A finger dragged over what is being written selects or scrolls it.
    func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !sequence(first: touch.view, next: { $0?.superview }).contains { $0 is UITextInput }
    }
}
