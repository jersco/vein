package blood

/**
 * When to ask the other end of a socket whether it is still there, and when to give it up. A line that nothing says
 * goodbye on, as when a server loses its power or a router forgets it, is otherwise never heard to end. The host looks
 * only while the app is in front, so that no phone is woken for it. The same rules as SocketBeat.swift.
 *
 * A ping every 25 seconds and 20 for the answer are Socket.IO's numbers: the ping comes within the minute of quiet after
 * which many proxies cut a line, and a dead one is known within a minute. OkHttp and URLSession send none by themselves.
 */
internal class SocketBeat {
    enum class Do { wait, ping, giveUp }
    /** The looks since the last ping, and whether it is still unanswered. */
    private var since = 0
    private var asked = false
    /** Anything at all came from the other end. */
    @Synchronized fun heard() { asked = false }
    /** The app is back: what was asked before it left is not waited for, and it asks again at the next look. */
    @Synchronized fun back() { asked = false; since = EVERY - 1 }
    @Synchronized fun look(): Do {
        since++
        if (asked) return if (since >= WAIT) Do.giveUp else Do.wait
        if (since < EVERY) return Do.wait
        since = 0
        asked = true
        return Do.ping
    }
    companion object {
        /** How often the host looks, in milliseconds. */
        const val LOOK = 5_000L
        /** A ping every so many looks, and so many for its answer. */
        const val EVERY = 5
        const val WAIT = 4
    }
}
