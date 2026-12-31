import UIKit

final class SeatsPlugin: Plugin, SeatsCalls {
    func watch(answers: Answers<SeatsEvent>) async throws {
        let send = { answers.send(.all(SeatsThose(seats: blood_seats().map {
            SeatsSeat(name: $0["name"] as? String ?? "", at: $0["at"] as? String ?? "", width: $0["width"] as? Int ?? 0, height: $0["height"] as? Int ?? 0, busy: $0["busy"] as? Bool ?? false)
        }))) }
        let news = NotificationCenter.default.addObserver(forName: Notification.Name("BloodSeats"), object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) }
        answers.onStop { NotificationCenter.default.removeObserver(news) }
        send()
    }
    override func live() -> LivePicture? { SeatPicture() }
    override func view(_ kind: String) -> NativeView? { kind == "hand" ? SeatHand() : nil }
}

/// What one seat sees: BloodSeats.inc draws it.
private final class SeatPicture: LivePicture {
    private var watching: Any?
    override func update(_ options: [String]) {
        stop()
        guard let name = options.first else { return }
        watching = blood_seat_watch(name, options.contains("small"), options.contains("runs")) { [weak self] frame in self?.show(frame) }
    }
    override func stop() {
        if let watching { blood_seat_unwatch(watching) }
        watching = nil
    }
}

/// A seat in the person's hand: its own view over the picture of it, in the middle and as large as fits, as `live` draws it.
private final class SeatHand: NativeView {
    private var name = "", seat: UIView?
    override func update(_ args: PacketReader) {
        let next = args.text()
        if next != name { give(); name = next }
        take()
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        // It leaves the window for a moment when it changes places with Blood's own view. When it is gone for good nothing else
        // keeps it, so this does until the seat is given back.
        if window != nil { take() } else { DispatchQueue.main.async { if self.window == nil { self.give() } } }
    }
    private func take() {
        guard seat == nil, window != nil, !name.isEmpty, let taken = blood_seat_take(name) else { return }
        seat = taken
        addSubview(taken)
        setNeedsLayout()
    }
    private func give() {
        guard seat != nil else { return }
        seat = nil
        blood_seat_give(name)
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        guard let seat, seat.bounds.width > 0, seat.bounds.height > 0 else { return }
        let by = min(bounds.width / seat.bounds.width, bounds.height / seat.bounds.height)
        seat.transform = CGAffineTransform(scaleX: by, y: by)
        seat.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
}
