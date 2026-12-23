import Network
import StoreKit
import UIKit
#if targetEnvironment(macCatalyst)
import IOKit.ps
#endif

final class PhoneModule: Module {
    override func setup() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(active), name: UIApplication.didBecomeActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(inactive), name: UIApplication.willResignActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(keyboardMoves), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        center.addObserver(self, selector: #selector(opened), name: Notification.Name("BloodOpenURL"), object: nil)

        // After "started".
        DispatchQueue.main.async { [self] in
            guard let url = BloodLaunchURL else { return }
            BloodLaunchURL = nil
            emit("opened") { $0.text(url.absoluteString ?? "") }
        }

        on("about") { call in
            let device = UIDevice.current, info = Bundle.main.infoDictionary ?? [:]
            #if targetEnvironment(macCatalyst)
            // UIKit calls every Mac an iPad.
            let v = ProcessInfo.processInfo.operatingSystemVersion
            let machine = Self.model, os = "macOS \(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
            #else
            var system = utsname()
            uname(&system)
            let machine = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            let os = "\(device.systemName) \(device.systemVersion)"
            #endif
            call.reply("about") {
                $0.text(ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? machine)
                $0.text(os)
                $0.text(info["CFBundleShortVersionString"] as? String ?? "")
                $0.text(info["CFBundleVersion"] as? String ?? "")
                $0.text(Locale.current.language.languageCode?.identifier ?? "en")
                $0.text(Locale.current.region?.identifier ?? "")
                $0.text(TimeZone.current.identifier)
            }
        }
        on("now") { call in call.reply("now") { $0.int(Int(Date().timeIntervalSince1970.rounded(.down))) } }
        on("clock") { call in
            let send = {
                let now = Date(), zone = TimeZone.current
                var at = now.addingTimeInterval(-5 * 366 * 86400), shifts = [(at, zone.secondsFromGMT(for: at))]
                while let next = zone.nextDaylightSavingTimeTransition(after: at), next < now.addingTimeInterval(2 * 366 * 86400), next > at {
                    shifts.append((next, zone.secondsFromGMT(for: next)))
                    at = next
                }
                call.reply("time") {
                    $0.int(Int(now.timeIntervalSince1970.rounded(.down)))
                    $0.list(shifts) { $0.int(Int($1.0.timeIntervalSince1970.rounded(.up))); $0.int($1.1) }
                    $0.text(zone.identifier)
                    $0.int(Calendar.current.firstWeekday - 1)
                    $0.flag(Locale.current.measurementSystem == .metric)
                    let order = DateFormatter.dateFormat(fromTemplate: "dMMMM", options: 0, locale: .current) ?? "MMMM d"
                    $0.flag(order.firstIndex(of: "d") ?? order.endIndex < order.firstIndex(of: "M") ?? order.endIndex)
                }
            }
            let minute = Timer(fire: Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 60).rounded(.down) * 60 + 60.02), interval: 60, repeats: true) { _ in MainActor.assumeIsolated(send) }
            minute.tolerance = 0.2
            RunLoop.main.add(minute, forMode: .common)
            let watching = [UIApplication.didBecomeActiveNotification, .NSSystemTimeZoneDidChange, UIApplication.significantTimeChangeNotification]
                .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
            call.onStop = { minute.invalidate(); watching.forEach(center.removeObserver) }
            send()
        }
        on("battery") { call in
            UIDevice.current.isBatteryMonitoringEnabled = true
            let send = {
                call.reply("battery") {
                    $0.num(Self.level)
                    $0.flag([.charging, .full].contains(UIDevice.current.batteryState))
                    $0.flag(ProcessInfo.processInfo.isLowPowerModeEnabled)
                }
            }
            let watching = [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification, .NSProcessInfoPowerStateDidChange]
                .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
            call.onStop = { watching.forEach(center.removeObserver) }
            send()
        }
        on("network") { call in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { path in
                let kind = [(NWInterface.InterfaceType.wifi, "wifi"), (.cellular, "cellular"), (.wiredEthernet, "wired")].first { path.usesInterfaceType($0.0) }?.1
                MainActor.assumeIsolated {
                    call.reply("network") { $0.flag(path.status == .satisfied); $0.text(path.status == .satisfied ? kind ?? "other" : "none"); $0.flag(path.isExpensive) }
                }
            }
            call.onStop = { monitor.cancel() }
            monitor.start(queue: .main)
        }
        on("open", waiting: { call in
            let link = call.args.text()
            guard let url = URL(string: link), await UIApplication.shared.open(url) else { throw Failure(.unavailable, "Nothing on this phone opens \(link).") }
        })
        on("settings") { _ in UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
        on("hideKeyboard") { [unowned self] _ in screen?.view.window?.endEditing(true) }
        on("dragHidesKeyboard") { [unowned self] call in
            drag.view?.removeGestureRecognizer(drag)
            if call.args.flag() { screen?.view.window?.addGestureRecognizer(drag) }
        }
        on("awake") { UIApplication.shared.isIdleTimerDisabled = $0.args.flag() }
        on("review") { [unowned self] _ in
            if let scene = screen?.view.window?.windowScene { AppStore.requestReview(in: scene) }
        }
    }
    #if targetEnvironment(macCatalyst)
    private static var model: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var name = [UInt8](repeating: 0, count: size)
        sysctlbyname("hw.model", &name, &size, nil, 0)
        return String(decoding: name.prefix { $0 != 0 }, as: UTF8.self)
    }
    /// UIKit has been seen to give a wrong level on a Mac. Below 0 without a battery.
    private static var level: Double {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        for source in IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef] {
            guard let about = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any], about[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let now = about[kIOPSCurrentCapacityKey] as? Double, let most = about[kIOPSMaxCapacityKey] as? Double, most > 0 else { continue }
            return now / most
        }
        return -1
    }
    #else
    private static var level: Double { Double(UIDevice.current.batteryLevel) }
    #endif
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
        window.endEditing(true)
    }

    @objc private func active() { emit("active") }
    @objc private func inactive() { emit("inactive") }
    @objc private func opened(_ note: Notification) { if let url = note.object as? URL { emit("opened") { $0.text(url.absoluteString) } } }
}

extension PhoneModule: UIGestureRecognizerDelegate {
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool { true }
    // A finger dragged over what is being written selects or scrolls it.
    func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !sequence(first: touch.view, next: { $0?.superview }).contains { $0 is UITextInput }
    }
}
