import UIKit
import ObjectiveC

final class ScreenModule: Module {
    private var turns: UIInterfaceOrientationMask?
    private var statusInk = 0, statusHidden = false, homeHidden = false, adopted = false
    private var wanted: CGFloat?, before: CGFloat?
    private var field: UITextField?, cover: UIView?, protecting = false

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

        on("here") { [unowned self] call in
            let phone = !mac
            call.reply("can") { w in for x in [phone, phone, phone, phone, true, phone, phone] { w.flag(x) } }
        }
        on("lock") { [unowned self] call in
            let turn = call.args.int()
            try needPhone("Which way a Mac's window is, is up to the person.")
            turns = [nil, .portrait, .landscape, .landscapeLeft, .landscapeRight][max(0, min(turn, 4))]
            guard let window, let scene = window.windowScene, let root = window.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
            adopt(root)
            root.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: turns ?? held)) { error in
                Task { @MainActor in call.fail(.unavailable, error.localizedDescription) }
            }
        }
        on("brightness") { [unowned self] call in
            try needPhone("A Mac does not tell how bright it is.")
            guard let screen = window?.windowScene?.screen else { throw Failure(.unavailable, "The app is not on screen.") }
            call.reply("brightness") { $0.num(Double(screen.brightness)) }
        }
        on("dim") { [unowned self] call in
            let level = call.args.num()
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
        on("protect") { [unowned self] call in
            let on = call.args.flag()
            try needPhone("A Mac cannot keep a window out of screenshots.")
            guard let window else { throw Failure(.unavailable, "The app is not on screen.") }
            shield(window, on)
        }
        on("capture") { [unowned self] call in
            guard let window else { throw Failure(.unavailable, "The app is not on screen.") }
            var said: Bool?
            let tell = { [weak window] in
                let now = window?.traitCollection.sceneCaptureState == .active
                if now != said { said = now; call.reply("recording") { $0.flag(now) } }
            }
            let shot = NotificationCenter.default.addObserver(forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { call.reply("screenshot") }
            }
            let traits = window.registerForTraitChanges([UITraitSceneCaptureState.self]) { (_: UIWindow, _: UITraitCollection) in tell() }
            call.onStop = { [weak window] in
                NotificationCenter.default.removeObserver(shot)
                window?.unregisterForTraitChanges(traits)
            }
            tell()
        }
        on("status") { [unowned self] call in
            let ink = call.args.int(), hidden = call.args.flag()
            try needPhone("A Mac has no status bar.")
            guard let root = window?.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
            statusInk = ink
            statusHidden = hidden
            adopt(root)
            UIView.animate(withDuration: 0.25) { root.setNeedsStatusBarAppearanceUpdate() }
        }
        on("bottom") { [unowned self] call in
            _ = call.args.int()
            let hidden = call.args.flag()
            try needPhone("A Mac has no home indicator.")
            guard let root = window?.rootViewController else { throw Failure(.unavailable, "The app is not on screen.") }
            homeHidden = hidden
            adopt(root)
            root.setNeedsUpdateOfHomeIndicatorAutoHidden()
        }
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

    private var every: UIInterfaceOrientationMask { UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown }

    /// The app's own view controller says nothing about these, or only how its page looks. It is taught the rest here.
    private func adopt(_ root: UIViewController) {
        if adopted { return }
        adopted = true
        let kind: AnyClass = type(of: root)
        func answer(_ selector: Selector, _ types: String, _ block: Any) {
            class_addMethod(kind, selector, imp_implementationWithBlock(block), types)
        }
        let orientations: @convention(block) (AnyObject) -> UInt = { [unowned self] _ in (turns ?? every).rawValue }
        answer(#selector(getter: UIViewController.supportedInterfaceOrientations), "Q@:", orientations)
        let hidden: @convention(block) (AnyObject) -> Bool = { [unowned self] _ in statusHidden }
        answer(#selector(getter: UIViewController.prefersStatusBarHidden), "B@:", hidden)
        let home: @convention(block) (AnyObject) -> Bool = { [unowned self] _ in homeHidden }
        answer(#selector(getter: UIViewController.prefersHomeIndicatorAutoHidden), "B@:", home)
        let selector = #selector(getter: UIViewController.preferredStatusBarStyle)
        if let method = class_getInstanceMethod(kind, selector) {
            typealias Style = @convention(c) (AnyObject, Selector) -> Int
            let page = unsafeBitCast(method_getImplementation(method), to: Style.self)
            let style: @convention(block) (AnyObject) -> Int = { [unowned self] me in
                switch statusInk {
                case 1: UIStatusBarStyle.lightContent.rawValue
                case 2: UIStatusBarStyle.darkContent.rawValue
                default: page(me, selector)
                }
            }
            class_replaceMethod(kind, selector, imp_implementationWithBlock(style), method_getTypeEncoding(method))
        }
    }

    /// iOS leaves what a password field draws out of captures. The window is put on such a field's layer, once, and the
    /// field then turns that on and off.
    private func shield(_ window: UIWindow, _ on: Bool) {
        protecting = on
        if field == nil && on {
            let secure = UITextField()
            secure.isUserInteractionEnabled = false
            secure.isSecureTextEntry = true
            window.addSubview(secure)
            secure.layoutIfNeeded()
            window.layer.superlayer?.addSublayer(secure.layer)
            secure.layer.sublayers?.last?.addSublayer(window.layer)
            field = secure
        }
        field?.isSecureTextEntry = on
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
