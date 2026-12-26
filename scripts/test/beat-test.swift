@main struct BeatTest {
    static func looks(_ beat: inout SocketBeat, _ n: Int) -> [SocketBeat.Do] { (0..<n).map { _ in beat.look() } }
    static func main() {
        var beat = SocketBeat()
        precondition(looks(&beat, 5) == [.wait, .wait, .wait, .wait, .ping], "the first ping after 25 seconds")
        precondition(looks(&beat, 2) == [.wait, .wait])
        beat.heard()
        precondition(looks(&beat, 3) == [.wait, .wait, .ping], "answered: the next one 25 seconds after the last")
        precondition(looks(&beat, 4) == [.wait, .wait, .wait, .giveUp], "no answer in 20 seconds")
        var away = SocketBeat()
        _ = looks(&away, 5)
        away.back()
        precondition(away.look() == .ping, "back: it asks again, and does not give up for what it missed")
        precondition(looks(&away, 4) == [.wait, .wait, .wait, .giveUp])
        print("✓ a socket's beat")
    }
}
