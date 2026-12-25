package blood

import java.io.EOFException
import java.net.ConnectException
import java.net.NoRouteToHostException
import java.net.SocketException
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import javax.net.ssl.SSLException
import javax.net.ssl.SSLHandshakeException
import javax.net.ssl.SSLPeerUnverifiedException

/** What a person is told when something could not be written for lack of room. */
internal const val NO_ROOM = "The phone has no room left. Free some space and try again."

/** Whether a write failed for lack of room, which Java and SQLite each say their own way. */
internal fun full(e: Throwable): Boolean = generateSequence(e) { it.cause }.take(8).any { c ->
    val m = c.message.orEmpty()
    // The last one is a database that cannot make the small file it shares, which it needs even to read.
    "ENOSPC" in m || "EDQUOT" in m || "SQLITE_FULL" in m || "SQLITE_IOERR_SHMSIZE" in m
}

/** What a person is told when something did not get through, or null when the connection is not to blame. Java's own
 * words are for whoever wrote the program. */
internal fun lost(e: Throwable): String? = when {
    e is SocketTimeoutException -> "The server did not answer in time."
    e is UnknownHostException -> "The server cannot be found. Check the connection and try again."
    e is ConnectException || e is NoRouteToHostException -> "The server cannot be reached. Check the connection and try again."
    // Cut off on the way, which Android says in several ways. A certificate that is wrong is something else.
    e is SocketException || e is EOFException || e.message == "unexpected end of stream" ||
        e is SSLException && e !is SSLHandshakeException && e !is SSLPeerUnverifiedException -> "The connection was lost. Try again."
    else -> null
}
