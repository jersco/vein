import UIKit
import ObjectiveC

final class ScreenPlugin: Plugin, ScreenCalls {
    private var turns: UIInterfaceOrientationMask?
    private var statusInk = ScreenInk.auto, statusHidden = false, homeHidden = false
    private var wanted: CGFloat?, before: CGFloat?
    private var cover: UIView?, protecting = false
    // What is put on the window or taught to its view controller stays there, and in Vein Go a project's plugin comes
    // and goes: the field is one for all, and what was taught asks the plugin that spoke last, if it is still there.
    private static var field: UITextField?
    private static var taught = false
    private static weak var current: ScreenPlugin?

    private var window: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
    }
    private var mac: Bool {
        #if targetEnvironment(macCatalyst)
        true
        #else
        false
        #endif
    }

    override func setup() {
        NotificationCenter.default.addObserver(self, selector: #selector(leaving), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(back), name: UIApplication.didBecomeActiveNotification, object: nil)

    }

    func here() async throws -> ScreenEvent {
        let phone: NativeHere = mac ? .noneHere : .yes
        return .here(ScreenHere(turn: phone, brightness: phone, protect: phone, screenshots: phone, recording: .yes, statusBar: phone, bottomBar: phone))
    }
    func lock(turn: ScreenTurn) async throws {
        try needPhone("Which way a Mac's window is, is up to the person.")
        turns = switch turn {
        case .any: nil
        case .portrait: .portrait
        case .landscape: .landscape
        case .landscapeLeft: .landscapeLeft
        case .landscapeRight: .landscapeRight
        }
        guard let window, let scene = window.windowScene, let root = window.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
        adopt(root)
        root.setNeedsUpdateOfSupportedInterfaceOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: turns ?? held)) { [weak self] error in
            Task { @MainActor in self?.emit(ScreenEvent.failed(Failure(.unavailable, error.localizedDescription))) }
        }
    }
    func brightness() async throws -> ScreenEvent {
        try needPhone("A Mac does not tell how bright it is.")
        guard let screen = window?.windowScene?.screen else { throw Failure(.unavailable, "The app is not on screen.") }
        return .brightness(Double(screen.brightness))
    }
    func dim(level: Double) async throws {
        try needPhone("A Mac's brightness is up to the person.")
        guard let screen = window?.windowScene?.screen else { throw Failure(.unavailable, "The app is not on screen.") }
        if level < 0 {
            if let before { screen.brightness = before }
            wanted = nil
            before = nil
        } else {
            if before == nil { before = screen.brightness }
            wanted = level
            screen.brightness = level
        }
    }
    func protect(on: Bool) async throws {
        try needPhone("A Mac cannot keep a window out of screenshots.")
        guard let window else { throw Failure(.unavailable, "The app is not on screen.") }
        shield(window, on)
    }
    func capture(answers: Answers<ScreenEvent>) async throws {
        guard let window else { throw Failure(.unavailable, "The app is not on screen.") }
        var said: Bool?
        let tell = { [weak window] in
            let now = window?.traitCollection.sceneCaptureState == .active
            if now != said { said = now; answers.send(.recording(now)) }
        }
        let shot = NotificationCenter.default.addObserver(forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { answers.send(.screenshot) }
        }
        let traits = window.registerForTraitChanges([UITraitSceneCaptureState.self]) { (_: UIWindow, _: UITraitCollection) in tell() }
        answers.onStop { [weak window] in
            NotificationCenter.default.removeObserver(shot)
            window?.unregisterForTraitChanges(traits)
        }
        tell()
    }
    // The view over the app listens for this.
    func ready() async throws { NotificationCenter.default.post(name: Notification.Name("BloodReady"), object: nil) }
    func status(ink: ScreenInk, hidden: Bool) async throws {
        try needPhone("A Mac has no status bar.")
        guard let root = window?.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
        statusInk = ink
        statusHidden = hidden
        adopt(root)
        UIView.animate(withDuration: 0.25) { root.setNeedsStatusBarAppearanceUpdate() }
    }
    func bottom(ink: ScreenInk, hidden: Bool) async throws {
        try needPhone("A Mac has no home indicator.")
        guard let root = window?.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
        homeHidden = hidden
        adopt(root)
        root.setNeedsUpdateOfHomeIndicatorAutoHidden()
    }

    override func end() {
        if let before, let screen = window?.windowScene?.screen { screen.brightness = before }
        (wanted, before) = (nil, nil)
        if protecting, let window { shield(window, false) }
        cover?.removeFromSuperview()
        cover = nil
        turns = nil
        (statusInk, statusHidden, homeHidden) = (.auto, false, false)
        guard let root = window?.rootViewController else { return }
        root.setNeedsStatusBarAppearanceUpdate()
        root.setNeedsUpdateOfHomeIndicatorAutoHidden()
        root.setNeedsUpdateOfSupportedInterfaceOrientations()
    }

    private func needPhone(_ why: String) throws { if mac { throw Failure(.unavailable, why) } }

    /// How the phone is held. A screen given back is turned to this: iOS would leave it as it was until the phone moves.
    private var held: UIInterfaceOrientationMask {
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        defer { UIDevice.current.endGeneratingDeviceOrientationNotifications() }
        // The screen turns against the phone: a phone turned left has its screen to the right.
        return switch UIDevice.current.orientation {
        case .landscapeLeft: .landscapeRight
        case .landscapeRight: .landscapeLeft
        default: .portrait
        }
    }

    private static var every: UIInterfaceOrientationMask { UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown }

    /// The app's own view controller says nothing about these, or only how its page looks. It is taught the rest here.
    private func adopt(_ root: UIViewController) {
        Self.current = self
        if Self.taught { return }
        Self.taught = true
        let kind: AnyClass = type(of: root)
        func answer(_ selector: Selector, _ types: String, _ block: Any) {
            class_addMethod(kind, selector, imp_implementationWithBlock(block), types)
        }
        let orientations: @convention(block) (AnyObject) -> UInt = { _ in (ScreenPlugin.current?.turns ?? ScreenPlugin.every).rawValue }
        answer(#selector(getter: UIViewController.supportedInterfaceOrientations), "Q@:", orientations)
        let hidden: @convention(block) (AnyObject) -> Bool = { _ in ScreenPlugin.current?.statusHidden ?? false }
        answer(#selector(getter: UIViewController.prefersStatusBarHidden), "B@:", hidden)
        let home: @convention(block) (AnyObject) -> Bool = { _ in ScreenPlugin.current?.homeHidden ?? false }
        answer(#selector(getter: UIViewController.prefersHomeIndicatorAutoHidden), "B@:", home)
        let selector = #selector(getter: UIViewController.preferredStatusBarStyle)
        if let method = class_getInstanceMethod(kind, selector) {
            typealias Style = @convention(c) (AnyObject, Selector) -> Int
            let page = unsafeBitCast(method_getImplementation(method), to: Style.self)
            let style: @convention(block) (AnyObject) -> Int = { me in
                switch ScreenPlugin.current?.statusInk ?? .auto {
                case .light: UIStatusBarStyle.lightContent.rawValue
                case .dark: UIStatusBarStyle.darkContent.rawValue
                case .auto: page(me, selector)
                }
            }
            class_replaceMethod(kind, selector, imp_implementationWithBlock(style), method_getTypeEncoding(method))
        }
    }

    /// iOS leaves what a password field draws out of captures. The window is put on such a field's layer, once, and the
    /// field then turns that on and off.
    private func shield(_ window: UIWindow, _ on: Bool) {
        protecting = on
        if Self.field == nil && on {
            let secure = UITextField()
            secure.isUserInteractionEnabled = false
            secure.isSecureTextEntry = true
            window.addSubview(secure)
            secure.layoutIfNeeded()
            window.layer.superlayer?.addSublayer(secure.layer)
            secure.layer.sublayers?.last?.addSublayer(window.layer)
            Self.field = secure
        }
        Self.field?.isSecureTextEntry = on
    }

    @objc private func leaving() {
        if let before, let screen = window?.windowScene?.screen { screen.brightness = before }
        guard protecting, cover == nil, let window else { return }
        // The picture the app switcher takes is of this.
        let blank = UIView(frame: window.bounds)
        blank.backgroundColor = .systemBackground
        blank.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(blank)
        cover = blank
    }
    @objc private func back() {
        if let wanted, let screen = window?.windowScene?.screen { before = screen.brightness; screen.brightness = wanted }
        cover?.removeFromSuperview()
        cover = nil
    }
}
