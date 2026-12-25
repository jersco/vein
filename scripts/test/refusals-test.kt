import blood.NO_MORE
import blood.SocketBeat
import blood.Questions
import blood.full
import blood.lost
import blood.refusals

/** Each answer is (granted, explain). Says what is written down after them all. */
fun after(vararg answers: Pair<Boolean, Boolean>, from: Int = 0) = answers.fold(from) { n, (granted, explain) -> refusals(n, granted, explain) }

fun main() {
    val no = false to false
    val once = false to true
    val yes = true to false
    // A first no, then the last: Android stops explaining.
    check(after(once) < NO_MORE)
    check(after(once, no) == NO_MORE)
    check(after(once, no, no) == NO_MORE)
    // Refused for good with nothing written down, as after an older version of the app: no question is shown.
    check(after(no) < NO_MORE) { "the first may be a question the person closed" }
    check(after(no, no) == NO_MORE) { "it must not stay CanAsk for ever" }
    // A yes forgets everything, and a question that explains itself again can be asked again.
    check(after(yes, from = NO_MORE) == 0)
    check(after(once, from = NO_MORE) == 1)
    println("✓ refusals")
    questions()
    connection()
    room()
    beat()
}

/** Two asked at once are shown one after the other, and each hears its own answer. */
fun questions() {
    val shown = ArrayList<String>()
    val heard = ArrayList<String>()
    val line = Questions<String> { shown.add(it) }
    line.ask("place"); line.ask("notifications")
    check(shown == listOf("place")) { "Android takes one at a time" }
    check(line.open == "place")
    line.answered { heard.add(it) }
    check(shown == listOf("place", "notifications") && heard == listOf("place"))
    // What runs on an answer may ask again: that one waits its turn too.
    line.ask("camera")
    line.answered { heard.add(it); line.ask("microphone") }
    check(shown == listOf("place", "notifications", "camera")) { shown }
    line.answered { heard.add(it) }
    line.answered { heard.add(it) }
    check(heard == listOf("place", "notifications", "camera", "microphone")) { heard }
    check(line.open == null)
    line.answered { error("nothing was asked") }
    // A screen that goes takes its questions with it, and the next screen's are shown.
    line.ask("a"); line.ask("b"); line.drop(); line.ask("c")
    check(line.open == "c" && shown.last() == "c" && "b" !in shown)
    println("✓ questions")
}

fun connection() {
    check(lost(java.net.SocketException("Software caused connection abort")) == "The connection was lost. Try again.")
    check(lost(java.net.ProtocolException("unexpected end of stream")) == "The connection was lost. Try again.")
    check(lost(java.io.EOFException("The connection closed.")) == "The connection was lost. Try again.")
    check(lost(javax.net.ssl.SSLException("Read error: I/O error during system call")) == "The connection was lost. Try again.")
    check(lost(java.net.SocketTimeoutException("timeout")) == "The server did not answer in time.")
    check(lost(java.net.UnknownHostException("x"))!!.contains("cannot be found"))
    check(lost(java.net.ConnectException("Failed to connect to /10.0.2.2:80"))!!.contains("cannot be reached"))
    // Not the connection's fault: the words stay.
    check(lost(javax.net.ssl.SSLHandshakeException("Trust anchor not found")) == null)
    check(lost(java.net.ProtocolException("Too many follow-up requests")) == null)
    check(lost(java.io.IOException("No space left on device")) == null)
    println("✓ lost connections")
}

/** A write that found no room is told apart from other failures. */
fun room() {
    check(full(java.io.IOException("write failed: ENOSPC (No space left on device)")))
    check(full(java.io.FileNotFoundException("/data/x.part: open failed: ENOSPC (No space left on device)")))
    check(full(RuntimeException("database or disk is full (code 13 SQLITE_FULL)")))
    check(full(RuntimeException("disk I/O error (code 4874 SQLITE_IOERR_SHMSIZE): , while compiling: PRAGMA journal_mode")))
    check(full(RuntimeException("x", java.io.IOException("write failed: EDQUOT (Quota exceeded)"))))
    check(!full(java.io.IOException("write failed: EIO (I/O error)")))
    check(!full(java.io.FileNotFoundException("/data/x: open failed: ENOENT (No such file or directory)")))
    println("✓ no room left")
}

/** A socket is pinged while the app is in front, and given up when nothing comes back. */
fun beat() {
    fun SocketBeat.looks(n: Int) = List(n) { look() }
    val wait = SocketBeat.Do.wait; val ping = SocketBeat.Do.ping; val giveUp = SocketBeat.Do.giveUp
    val beat = SocketBeat()
    check(beat.looks(5) == listOf(wait, wait, wait, wait, ping)) { "the first ping after 25 seconds" }
    check(beat.looks(2) == listOf(wait, wait))
    beat.heard()
    check(beat.looks(3) == listOf(wait, wait, ping)) { "answered: the next one 25 seconds after the last" }
    check(beat.looks(4) == listOf(wait, wait, wait, giveUp)) { "no answer in 20 seconds" }
    val away = SocketBeat()
    away.looks(5)
    away.back()
    check(away.look() == ping) { "back: it asks again, and does not give up for what it missed" }
    check(away.looks(4) == listOf(wait, wait, wait, giveUp))
    println("✓ a socket's beat")
}
