/// When to ask the other end of a socket whether it is still there, and when to give it up. A line that nothing says
/// goodbye on, as when a server loses its power or a router forgets it, is otherwise never heard to end. The host looks
/// only while the app is in front, so that no phone is woken for it. The same rules as SocketBeat.kt.
///
/// A ping every 25 seconds and 20 for the answer are Socket.IO's numbers: the ping comes within the minute of quiet after
/// which many proxies cut a line, and a dead one is known within a minute. OkHttp and URLSession send none by themselves.
struct SocketBeat {
    enum Do { case wait, ping, giveUp }
    /// How often the host looks, in seconds.
    static let look = 5.0
    /// A ping every so many looks, and so many for its answer.
    static let every = 5, wait = 4
    /// The looks since the last ping, and whether it is still unanswered.
    private var since = 0, asked = false

    /// Anything at all came from the other end.
    mutating func heard() { asked = false }
    /// The app is back: what was asked before it left is not waited for, and it asks again at the next look.
    mutating func back() { asked = false; since = SocketBeat.every - 1 }
    mutating func look() -> Do {
        since += 1
        if asked { return since >= SocketBeat.wait ? .giveUp : .wait }
        if since < SocketBeat.every { return .wait }
        since = 0
        asked = true
        return .ping
    }
}
