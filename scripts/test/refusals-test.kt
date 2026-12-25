import blood.NO_MORE
import blood.Questions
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
