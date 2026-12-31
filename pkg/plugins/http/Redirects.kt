// A redirect to another server never takes along what is a person's own. `scripts/test/redirect-test.sh` tries this.
package blood

import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** The headers nobody's secret, the only ones a redirect to another server keeps. `If-*` are among them by their prefix. */
private fun keptOnAnotherServer(header: String) = header.startsWith("if-", ignoreCase = true) ||
    listOf("accept", "accept-language", "accept-encoding", "content-type", "content-length", "range", "user-agent").any { header.equals(it, ignoreCase = true) }

private fun sameServer(a: URL, b: URL): Boolean {
    fun port(u: URL) = if (u.port < 0) u.defaultPort else u.port
    return a.protocol.equals(b.protocol, ignoreCase = true) && a.host.equals(b.host, ignoreCase = true) && port(a) == port(b)
}

/**
 * Asks `address` and gives the connection once the answer's status is in. Android's own following takes a Cookie to any
 * server, so a request that carries any header another server must not be given is followed here: at the first redirect
 * to another server or port only the headers above are kept, and as Android does, none leads from https to http.
 * `opened` hears of every connection, to set its time limits and to cut it off.
 */
fun askServer(address: URL, method: String, headers: List<Pair<String, String>>, body: ByteArray, opened: (HttpURLConnection) -> Unit): HttpURLConnection {
    var at = address
    var how = method
    var send = headers
    var bytes = body
    val own = headers.any { !keptOnAnotherServer(it.first) }
    repeat(21) {
        val c = at.openConnection() as HttpURLConnection
        opened(c)
        c.requestMethod = how
        if (own) c.instanceFollowRedirects = false
        for ((name, value) in send) c.setRequestProperty(name, value)
        if (bytes.isNotEmpty()) { c.doOutput = true; c.setFixedLengthStreamingMode(bytes.size); c.outputStream.use { it.write(bytes) } }
        val status = c.responseCode
        if (!own || status !in intArrayOf(301, 302, 303, 307, 308)) return c
        val next = c.getHeaderField("Location")?.let { URL(at, it) } ?: return c
        if (!next.protocol.equals(at.protocol, ignoreCase = true)) return c
        // What a browser does: after these the request is for a page, without what was sent.
        if (status <= 303 && how != "HEAD") { how = "GET"; bytes = ByteArray(0); send = send.filterNot { it.first.startsWith("content-", ignoreCase = true) } }
        if (!sameServer(at, next)) send = send.filter { keptOnAnotherServer(it.first) }
        c.disconnect()
        at = next
    }
    throw IOException("The server redirects in a circle.")
}
