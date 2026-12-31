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
