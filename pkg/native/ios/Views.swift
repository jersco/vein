import UIKit

/// A UIKit view inside a Blood screen. Subclass it, and return it from the function of your plugin that `vein` names in
/// `TorchViews`.
@MainActor class NativeView: UIView {
    fileprivate(set) var key: UInt64 = 0
    /// Whether a drag on it is a finger on the Blood page around it, while no scroll view inside can go that way. Views
    /// that scroll or pan by themselves say false.
    var passesScroll: Bool { false }
    /// Whether it lies on top of Blood's drawing now, so that what is under its clear parts shows. `native.view` asks for
    /// it with `over`. While something covers it, it is behind, where only the screen's own background shows.
    fileprivate(set) var isOver = false { didSet { if isOver != oldValue { overChanged() } } }
    /// `isOver` is another now: a view that is clear on top puts a color of its own under itself when it goes behind.
    func overChanged() {}

    /// Reads what `native.view` packed: once after `init`, and again whenever it changes.
    func update(_ args: PacketReader) {}
    /// A view that text is typed into does `what` the player of `vein do` asks: `focus`, `type`, `write` or `enter`.
    func drive(_ what: String, _ words: String) {}

    /// Tells the app something. It arrives in the view's `send`.
    final func say(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: key, plugin: "view", event: event, fill)
    }
    final func say(_ event: some PluginEvent) {
        BloodNative.shared.deliver(id: key, plugin: "view", event: event.name, failure: event.failure) { event.write(into: &$0) }
    }
}

/// What a view on top is cut to. Only the view takes touches, not the place around it.
private final class Clip: UIView {
    override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { subviews.contains { $0.frame.contains(p) } }
}

/// Keeps UIKit views where Blood's layout wants them, behind its own drawing or on top of it.
@MainActor final class NativeViews: NSObject {
    static let shared = NativeViews()
    @MainActor private final class Entry {
        let view: NativeView, clip = Clip(), kind: String, update: (PacketReader) -> Void
        var args = Data(), covers: [CGRect] = [], seen = false
        init(view: NativeView, kind: String, update: @escaping (PacketReader) -> Void) { self.view = view; self.kind = kind; self.update = update }
    }
    private var entries: [UInt64: Entry] = [:]
    private var order: [UInt64] = []
    /// Where Blood's own view is: rectangles are in its points.
    private let layer = UIView()

    override private init() { super.init() }

    func place(_ r: PacketReader) {
        guard let surface = blood_native_surface() else { return }
        func rect() -> CGRect { CGRect(x: r.num(), y: r.num(), width: r.num(), height: r.num()) }
        for e in entries.values { e.seen = false }
        order = []
        let n = r.int()
        guard let root = surface.superview else { return }
        if n > 0, layer.superview !== root { root.insertSubview(layer, belowSubview: surface) }
        layer.frame = surface.frame
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for _ in 0..<n {
            let key = UInt64(bitPattern: Int64(r.int())), kind = r.text(), args = r.data()
            let at = rect(), bounds = rect(), radius = r.num(), turn = r.num(), visible = r.flag(), over = r.flag(), covers = r.list(rect)
            guard let e = entry(key, kind) else { continue }
            e.seen = true
            e.covers = covers
            // Neighbours of Blood's own view: only so can one change places with it and keep the keyboard.
            if e.view.isOver != over || e.clip.superview !== root {
                if over { root.insertSubview(e.clip, aboveSubview: surface) } else { root.insertSubview(e.clip, belowSubview: surface) }
                e.view.isOver = over
            }
            order.append(key)
            // An all-zero clip is none.
            let clip = bounds == .zero ? layer.bounds : bounds.intersection(layer.bounds)
            e.clip.isHidden = !visible || clip.isNull || clip.isEmpty
            if !e.clip.isHidden {
                e.clip.frame = clip.offsetBy(dx: layer.frame.minX, dy: layer.frame.minY)
                // A frame means nothing on a turned view: stand it up, place it, turn it about its middle.
                e.view.transform = .identity
                e.view.frame = at.offsetBy(dx: -clip.minX, dy: -clip.minY)
                if turn != 0 { e.view.transform = CGAffineTransform(rotationAngle: turn * .pi / 180) }
                e.view.layer.cornerRadius = min(radius, min(at.width, at.height) / 2)
            }
            if e.args != args { e.args = args; e.update(PacketReader(args)) }
        }
        CATransaction.commit()
        for (key, e) in entries where !e.seen { e.view.endEditing(true); e.clip.removeFromSuperview(); entries[key] = nil }
    }

    /// `vein do`, and a test played here, do to a text view what a person would: see pkg/drive.
    func drive(_ r: PacketReader) {
        let key = UInt64(bitPattern: Int64(r.int())), what = r.text(), words = r.text()
        // `turn` is of the screen itself, not of a view. A Mac's window does not turn, and the player says so.
        if what == "turn" {
            #if !targetEnvironment(macCatalyst)
            guard let window = blood_native_surface()?.window, let scene = window.windowScene else { return }
            window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: words == "landscape" ? .landscapeRight : .portrait)) { why in
                NSLog("Blood: the screen did not turn: %@", why.localizedDescription)
            }
            #endif
            return
        }
        entries[key]?.view.drive(what, words)
    }

    private func entry(_ key: UInt64, _ kind: String) -> Entry? {
        if let e = entries[key], e.kind == kind { return e }
        entries.removeValue(forKey: key)?.clip.removeFromSuperview()
        let parts = kind.split(separator: ".", maxSplits: 1).map(String.init)
        guard parts.count == 2, let (view, update) = BloodNative.shared.plugin(parts[0])?.make(parts[1]) else {
            NSLog("Blood: no native view \"%@\". Is its plugin in deps in package.blood?", kind)
            return nil
        }
        view.key = key
        view.clipsToBounds = true
        view.layer.cornerCurve = .continuous
        let e = Entry(view: view, kind: kind, update: update)
        e.clip.clipsToBounds = true
        e.clip.addSubview(view)
        if view.passesScroll {
            let drag = UIPanGestureRecognizer(target: self, action: #selector(pan))
            drag.delegate = self
            // A finger's: a mouse that drags over words chooses them.
            drag.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
            view.addGestureRecognizer(drag)
        }
        entries[key] = e
        return e
    }

    /// The page has the finger from where it came down: it follows, and glides on when let go.
    @objc private func pan(_ g: UIPanGestureRecognizer) {
        let at = g.location(in: layer)
        switch g.state {
        case .began:
            let by = g.translation(in: layer)
            blood_native_drag(0, CGPoint(x: at.x - by.x, y: at.y - by.y))
            blood_native_drag(1, at)
        case .changed: blood_native_drag(1, at)
        case .ended: blood_native_drag(2, at)
        case .cancelled: blood_native_drag(3, at)
        default: break
        }
    }

    private func further(_ view: UIView, back: Bool) -> Bool {
        if let s = view as? UIScrollView, s.isScrollEnabled, ScrollRules.further(offset: s.contentOffset.y, content: s.contentSize.height, box: s.bounds.height, before: s.adjustedContentInset.top, after: s.adjustedContentInset.bottom, back: back) { return true }
        return view.subviews.contains { further($0, back: back) }
    }

    fileprivate var shows: Bool { entries.values.contains { !$0.clip.isHidden } }

    /// Whether a touch at `p` belongs to a native view rather than to Blood.
    fileprivate func covers(_ p: CGPoint) -> Bool {
        order.contains { key in
            guard let e = entries[key], !e.clip.isHidden else { return false }
            let clip = e.clip.convert(e.clip.bounds, to: layer)
            return clip.contains(p) && e.view.frame.offsetBy(dx: clip.minX, dy: clip.minY).contains(p) && !e.covers.contains { $0.contains(p) }
        }
    }
}

extension NativeViews: UIGestureRecognizerDelegate {
    /// The page has a drag up or down that nothing in the view can follow.
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let drag = g as? UIPanGestureRecognizer, let view = g.view else { return true }
        let speed = drag.velocity(in: layer)
        return abs(speed.y) > abs(speed.x) && !further(view, back: speed.y > 0)
    }
    /// So a scroll view inside waits for that answer.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        guard let scroll = other.view as? UIScrollView, let view = g.view else { return false }
        return other === scroll.panGestureRecognizer && scroll.isDescendant(of: view)
    }
}

/// Whether any native view is on screen.
@_cdecl("blood_native_shows")
public func blood_native_shows() -> Bool { MainActor.assumeIsolated { NativeViews.shared.shows } }

@_cdecl("blood_native_covers")
public func blood_native_covers(_ x: Double, _ y: Double) -> Bool { MainActor.assumeIsolated { NativeViews.shared.covers(CGPoint(x: x, y: y)) } }

extension PacketReader {
    /// A color packed as `0xRRGGBB` and an opacity.
    func color() -> UIColor {
        let c = int(), a = num()
        return UIColor(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255, alpha: a)
    }
}
