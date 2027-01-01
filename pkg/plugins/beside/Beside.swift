import UIKit

final class BesidePlugin: Plugin, BesideCalls {
    func watch(answers: Answers<BesideEvent>) async throws {
        let news = NotificationCenter.default.addObserver(forName: Notification.Name("BloodBeside"), object: nil, queue: .main) { note in
            let of = note.userInfo as? [String: String] ?? [:]
            let state = Self.state(of), pressed = of["pressed"] != nil
            MainActor.assumeIsolated { answers.send(pressed ? .pressed(state) : .says(state)) }
        }
        answers.onStop { NotificationCenter.default.removeObserver(news) }
        for one in blood_besides() { answers.send(.says(Self.state(one))) }
    }
    func go(file: String, seat: String, address: String) async throws -> BesideEvent {
        guard blood_beside_go(file, seat, address) else { throw Failure(.failed, "That app is not shown here.") }
        return .went
    }
    func look(files: [String]) async throws { blood_beside_look(files) }
    private nonisolated static func state(_ of: [String: String]) -> BesideState {
        let seats = (of["atWork"] ?? "").split(separator: "\n").map { line in
            let halves = line.split(separator: "\u{1f}", maxSplits: 1), parts = halves[0].split(separator: " ", maxSplits: 1)
            return BesideSeat(name: String(parts.first ?? ""), at: parts.count > 1 ? String(parts[1]) : "", worked: halves.count > 1 ? Int(halves[1]) ?? 0 : 0)
        }
        return BesideState(file: of["file"] ?? "", seat: of["seat"] ?? "", why: of["why"] ?? "", seats: seats)
    }
    override func live() -> LivePicture? { BesidePicture() }
    override func view(_ kind: String) -> NativeView? { kind == "hand" ? BesideHand() : nil }
}

/// What a seat of the other app draws: BloodBeside.inc brings it.
private final class BesidePicture: LivePicture {
    private var watching: Any?
    override func update(_ options: [String]) {
        stop()
        guard options.count >= 3, let file = options[0].removingPercentEncoding else { return }
        let size = options[2].split(separator: "x").compactMap { Double($0) }
        guard size.count == 2 else { return }
        watching = blood_beside_watch(file, options[1], CGSize(width: size[0], height: size[1]), false, options.contains("runs")) { [weak self] frame in self?.show(frame) }
    }
    override func stop() {
        if let watching { blood_beside_unwatch(watching) }
        watching = nil
    }
}

/// The mouse and the keys over that picture.
private final class BesideHand: NativeView {
    private var file = "", seat = "", hand: UIView?
    override func update(_ args: PacketReader) {
        let next = (args.text(), args.text())
        if next != (file, seat) { give(); (file, seat) = next }
        take()
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        // It leaves the window for a moment when it changes places with Blood's own view.
        if window != nil { take() } else { DispatchQueue.main.async { if self.window == nil { self.give() } } }
    }
    private func take() {
        guard hand == nil, window != nil, !file.isEmpty else { return }
        guard let taken = blood_beside_take(file, seat) else {
            // The picture under it starts in the same turn.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.take() }
            return
        }
        hand = taken
        addSubview(taken)
        setNeedsLayout()
    }
    private func give() {
        guard let taken = hand else { return }
        hand = nil
        blood_beside_give(taken)
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        guard let hand, hand.bounds.width > 0, hand.bounds.height > 0 else { return }
        let by = min(bounds.width / hand.bounds.width, bounds.height / hand.bounds.height)
        hand.transform = CGAffineTransform(scaleX: by, y: by)
        hand.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
}
