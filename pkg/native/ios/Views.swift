import UIKit

/// A UIKit view inside a Blood screen. Subclass it, and return it from your module's `view(_:)`.
@MainActor class NativeView: UIView {
    fileprivate(set) var key: UInt64 = 0
    /// Whether a drag on it scrolls the Blood page around it. Views that scroll or pan by themselves say false.
    var passesScroll: Bool { false }

    /// Reads what `native.view` packed: once after `init`, and again whenever it changes.
    func update(_ args: PacketReader) {}

    /// Tells the app something. It arrives in the view's `send`.
    final func say(_ event: String, _ fill: (inout PacketWriter) -> Void = { _ in }) {
        BloodNative.shared.deliver(id: key, module: "view", event: event, fill)
    }
}

/// Keeps UIKit views where Blood's layout wants them, behind its own drawing.
@MainActor final class NativeViews: NSObject {
    static let shared = NativeViews()
    @MainActor private final class Entry {
        let view: NativeView, clip = UIView(), kind: String
        var args = Data(), covers: [CGRect] = [], seen = false
        init(view: NativeView, kind: String) { self.view = view; self.kind = kind }
    }
    private var entries: [UInt64: Entry] = [:]
    private var order: [UInt64] = []
    private let layer = UIView()

    override private init() {
        super.init()
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { NativeViews.shared.reveal() }
        }
    }

    func place(_ r: PacketReader) {
        guard let surface = blood_native_surface() else { return }
        func rect() -> CGRect { CGRect(x: r.num(), y: r.num(), width: r.num(), height: r.num()) }
        for e in entries.values { e.seen = false }
        order = []
        let n = r.int()
        if n > 0, layer.superview !== surface.superview { surface.superview?.insertSubview(layer, belowSubview: surface) }
        layer.frame = surface.frame
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for _ in 0..<n {
            let key = UInt64(bitPattern: Int64(r.int())), kind = r.text(), args = r.data()
            let at = rect(), bounds = rect(), radius = r.num(), visible = r.flag(), covers = r.list(rect)
            guard let e = entry(key, kind) else { continue }
            e.seen = true
            e.covers = covers
            order.append(key)
            // An all-zero clip is none.
            let clip = bounds == .zero ? layer.bounds : bounds.intersection(layer.bounds)
            e.clip.isHidden = !visible || clip.isNull || clip.isEmpty
            if !e.clip.isHidden {
                e.clip.frame = clip
                e.view.frame = at.offsetBy(dx: -clip.minX, dy: -clip.minY)
                e.view.layer.cornerRadius = min(radius, min(at.width, at.height) / 2)
            }
            if e.args != args { e.args = args; e.view.update(PacketReader(args)) }
        }
        CATransaction.commit()
        for (key, e) in entries where !e.seen { e.view.endEditing(true); e.clip.removeFromSuperview(); entries[key] = nil }
    }

    private func entry(_ key: UInt64, _ kind: String) -> Entry? {
        if let e = entries[key], e.kind == kind { return e }
        entries.removeValue(forKey: key)?.clip.removeFromSuperview()
        let parts = kind.split(separator: ".", maxSplits: 1).map(String.init)
        guard parts.count == 2, let view = BloodNative.shared.module(parts[0])?.view(parts[1]) else {
            NSLog("Blood: no native view \"%@\". Is its module in deps in package.blood?", kind)
            return nil
        }
        view.key = key
        view.clipsToBounds = true
        view.layer.cornerCurve = .continuous
        let e = Entry(view: view, kind: kind)
        e.clip.clipsToBounds = true
        e.clip.addSubview(view)
        layer.addSubview(e.clip)
        if view.passesScroll { view.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan))) }
        entries[key] = e
        return e
    }

    @objc private func pan(_ g: UIPanGestureRecognizer) {
        let dy = g.translation(in: layer).y
        g.setTranslation(.zero, in: layer)
        if dy != 0 { blood_native_scroll(g.location(in: layer), dy) }
    }

    /// Whether a touch at `p` belongs to a native view rather than to Blood.
    fileprivate func covers(_ p: CGPoint) -> Bool {
        order.contains { key in
            guard let e = entries[key], !e.clip.isHidden, e.clip.frame.contains(p) else { return false }
            return e.view.frame.offsetBy(dx: e.clip.frame.minX, dy: e.clip.frame.minY).contains(p) && !e.covers.contains { $0.contains(p) }
        }
    }

    /// Scrolls the view being typed in above the keyboard.
    private func reveal() {
        guard let e = entries.values.first(where: { $0.view.holdsFirstResponder }) else { return }
        let at = e.view.convert(e.view.bounds, to: layer), over = at.maxY + 12 - layer.bounds.height
        if over > 0 { blood_native_scroll(CGPoint(x: at.midX, y: max(1, layer.bounds.height * 0.4)), -min(over, max(0, at.minY - 120))) }
    }
}

private extension UIView {
    var holdsFirstResponder: Bool { isFirstResponder || subviews.contains { $0.holdsFirstResponder } }
}

@_cdecl("blood_native_covers")
public func blood_native_covers(_ x: Double, _ y: Double) -> Bool { MainActor.assumeIsolated { NativeViews.shared.covers(CGPoint(x: x, y: y)) } }

extension PacketReader {
    /// A color packed as `0xRRGGBB` and an opacity.
    func color() -> UIColor {
        let c = int(), a = num()
        return UIColor(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255, alpha: a)
    }
}
