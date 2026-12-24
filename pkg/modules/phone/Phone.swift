#if !targetEnvironment(macCatalyst)
import CoreTelephony
import MarketplaceKit
#endif
import Network
import StoreKit
import UIKit
#if targetEnvironment(macCatalyst)
import IOKit.ps
#endif

final class PhonePlugin: Plugin, PhoneCalls {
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
            emit(PhoneEvent.opened(url.absoluteString ?? ""))
        }

    }

    func about() async throws -> PhoneEvent {
        let info = Bundle.main.infoDictionary ?? [:]
        #if targetEnvironment(macCatalyst)
        // UIKit calls every Mac an iPad.
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let machine = Self.model, os = "macOS \(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
        #else
        var system = utsname()
        uname(&system)
        let machine = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let os = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #endif
        return .about(PhoneInfo(
            model: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? machine, system: os,
            version: info["CFBundleShortVersionString"] as? String ?? "", build: info["CFBundleVersion"] as? String ?? "",
            language: Locale.current.language.languageCode?.identifier ?? "en", country: Locale.current.region?.identifier ?? "",
            timeZone: TimeZone.current.identifier))
    }

    func locale() async throws -> PhoneEvent {
        let here = Locale.current, languages = Locale.preferredLanguages, calendar = "\(Calendar.current.identifier)"
        return .locale(PhoneLocale(
            languages: languages, country: here.region?.identifier ?? "", currency: here.currency?.identifier ?? "",
            decimal: here.decimalSeparator ?? ".", grouping: here.groupingSeparator ?? ",",
            hours24: !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: here) ?? "").contains("a"),
            rightToLeft: Locale.Language(identifier: languages.first ?? "en").characterDirection == .rightToLeft,
            calendar: calendar == "gregorian" ? "gregory" : calendar.hasPrefix("islamic") ? "islamic" : calendar))
    }

    func device() async throws -> PhoneEvent {
        let info = Bundle.main.infoDictionary ?? [:], process = ProcessInfo.processInfo
        #if targetEnvironment(macCatalyst)
        let machine = Self.model, tablet = false
        #else
        var system = utsname()
        uname(&system)
        let machine = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        #endif
        // The app's own folder is made when it is installed.
        let home = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let installed = (try? home?.resourceValues(forKeys: [.creationDateKey]))?.creationDate
        return .device(PhoneDevice(
            maker: "Apple", model: process.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? machine, tablet: tablet,
            simulator: process.environment["SIMULATOR_MODEL_IDENTIFIER"] != nil, memory: Int(process.physicalMemory),
            cores: process.processorCount, app: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? "",
            id: Bundle.main.bundleIdentifier ?? "", installed: Int(installed?.timeIntervalSince1970 ?? 0), source: await Self.source()))
    }

    func cellular() async throws -> PhoneEvent {
        #if targetEnvironment(macCatalyst)
        let generation = ""
        #else
        let generation: String = switch CTTelephonyNetworkInfo().serviceCurrentRadioAccessTechnology?.values.first {
        case nil: ""
        case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA: "5G"
        case CTRadioAccessTechnologyLTE: "4G"
        case CTRadioAccessTechnologyGPRS, CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyCDMA1x: "2G"
        default: "3G"
        }
        #endif
        return .cellular(PhoneCellular(generation: generation, carrier: ""))
    }

    func address() async throws -> PhoneEvent { .address(Self.myAddress) }
    func now() async throws -> PhoneEvent { .now(Int(Date().timeIntervalSince1970.rounded(.down))) }

    func clock(answers: Answers<PhoneEvent>) async throws {
        let center = NotificationCenter.default
        let send = {
            let now = Date(), zone = TimeZone.current
            var at = now.addingTimeInterval(-5 * 366 * 86400), shifts = [(at, zone.secondsFromGMT(for: at))]
            while let next = zone.nextDaylightSavingTimeTransition(after: at), next < now.addingTimeInterval(2 * 366 * 86400), next > at {
                shifts.append((next, zone.secondsFromGMT(for: next)))
                at = next
            }
            let order = DateFormatter.dateFormat(fromTemplate: "dMMMM", options: 0, locale: .current) ?? "MMMM d"
            answers.send(.time(PhoneClock(
                now: Int(now.timeIntervalSince1970.rounded(.down)),
                zone: shifts.map { PhoneShift(from: Int($0.0.timeIntervalSince1970.rounded(.up)), ahead: $0.1) },
                place: zone.identifier, weekStart: Calendar.current.firstWeekday - 1,
                metric: Locale.current.measurementSystem == .metric,
                dayFirst: order.firstIndex(of: "d") ?? order.endIndex < order.firstIndex(of: "M") ?? order.endIndex)))
        }
        let minute = Timer(fire: Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 60).rounded(.down) * 60 + 60.02), interval: 60, repeats: true) { _ in MainActor.assumeIsolated(send) }
        minute.tolerance = 0.2
        RunLoop.main.add(minute, forMode: .common)
        let watching = [UIApplication.didBecomeActiveNotification, .NSSystemTimeZoneDidChange, UIApplication.significantTimeChangeNotification]
            .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
        answers.onStop { minute.invalidate(); watching.forEach(center.removeObserver) }
        send()
    }

    func battery(answers: Answers<PhoneEvent>) async throws {
        let center = NotificationCenter.default
        UIDevice.current.isBatteryMonitoringEnabled = true
        let send = {
            answers.send(.battery(level: Self.level, charging: [.charging, .full].contains(UIDevice.current.batteryState), lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled))
        }
        let watching = [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification, .NSProcessInfoPowerStateDidChange]
            .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
        answers.onStop { watching.forEach(center.removeObserver) }
        send()
    }

    func network(answers: Answers<PhoneEvent>) async throws {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { path in
            let kind = [(NWInterface.InterfaceType.wifi, "wifi"), (.cellular, "cellular"), (.wiredEthernet, "wired")].first { path.usesInterfaceType($0.0) }?.1
            MainActor.assumeIsolated {
                answers.send(.network(online: path.status == .satisfied, kind: path.status == .satisfied ? kind ?? "other" : "none", expensive: path.isExpensive))
            }
        }
        answers.onStop { monitor.cancel() }
        monitor.start(queue: .main)
    }

    func open(link: String) async throws {
        guard let url = URL(string: link), await UIApplication.shared.open(url) else { throw Failure(.unavailable, "Nothing on this phone opens \(link).") }
    }
    func canOpen(link: String) async throws -> PhoneEvent {
        .canOpen(link: link, can: URL(string: link).map(UIApplication.shared.canOpenURL) ?? false)
    }
    func settings() async throws { _ = await UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
    func hideKeyboard() async throws { screen?.view.window?.endEditing(true) }
    func dragHidesKeyboard(on: Bool) async throws {
        drag.view?.removeGestureRecognizer(drag)
        if on { screen?.view.window?.addGestureRecognizer(drag) }
    }
    func awake(on: Bool) async throws { UIApplication.shared.isIdleTimerDisabled = on }
    func review() async throws {
        if let scene = screen?.view.window?.windowScene { AppStore.requestReview(in: scene) }
    }

    /// The IPv4 address on Wi-Fi or a cable, else on the mobile network.
    private static var myAddress: String {
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0 else { return "" }
        defer { freeifaddrs(first) }
        var found: [String: String] = [:]
        for entry in sequence(first: first, next: { $0?.pointee.ifa_next }) {
            guard let entry, let at = entry.pointee.ifa_addr, at.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(at, socklen_t(at.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            found[String(cString: entry.pointee.ifa_name)] = String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        }
        return ["en0", "en1", "pdp_ip0"].compactMap { found[$0] }.first ?? ""
    }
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

    @objc private func active() { emit(PhoneEvent.active) }
    @objc private func inactive() { emit(PhoneEvent.inactive) }
    @objc private func opened(_ note: Notification) { if let url = note.object as? URL { emit(PhoneEvent.opened(url.absoluteString)) } }
}

extension PhonePlugin: UIGestureRecognizerDelegate {
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool { true }
    // A finger dragged over what is being written selects or scrolls it.
    func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !sequence(first: touch.view, next: { $0?.superview }).contains { $0 is UITextInput }
    }
}
