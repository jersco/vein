package blood

import android.os.Handler
import android.os.Looper
import android.util.Base64
import java.io.BufferedInputStream
import java.io.EOFException
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.Socket
import java.net.URI
import java.net.URL
import java.security.MessageDigest
import java.security.SecureRandom
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

class HttpPlugin : Plugin(), HttpCalls {
    private val sockets = HashMap<Long, WebSocket>()
    private var front = false
    private val clock = Handler(Looper.getMainLooper())
    private val look = object : Runnable {
        override fun run() {
            for (socket in sockets.values) when (socket.beat?.look()) {
                SocketBeat.Do.ping -> beside(socket::ping)
                SocketBeat.Do.giveUp -> beside(socket::cut)
                else -> {}
            }
            schedule()
        }
    }
    /** Looks again shortly, while there is a socket and the app is in front: nothing is woken for one that is away. */
    private fun schedule() {
        clock.removeCallbacks(look)
        if (front && sockets.isNotEmpty()) clock.postDelayed(look, SocketBeat.LOOK)
    }
    override fun active(on: Boolean) {
        front = on
        if (on) for (socket in sockets.values) socket.beat?.back()
        schedule()
    }

    override suspend fun send(request: HttpRequest, answers: Answers<HttpEvent>) {
        val address = request.url
        val url = try { URL(address) } catch (_: java.net.MalformedURLException) { throw Failure("failed", "\"$address\" is not a web address.") }
        if (url.protocol != "http" && url.protocol != "https") throw Failure("failed", "\"$address\" is not a web address.")
        var open: HttpURLConnection? = null
        var stopped = false
        answers.onStop { stopped = true; open?.let { beside(it::disconnect) } }
        work(answers) {
            try {
                // A timeout of 0 or below is no limit: for HttpURLConnection 0 is exactly that.
                val wait = if (request.timeout > 0) (request.timeout * 1000).toInt().coerceAtLeast(1) else 0
                val c = askServer(url, request.method, request.headers.map { it.name to it.value }, request.body) { it.connectTimeout = wait; it.readTimeout = wait; open = it }
                val status = c.responseCode; val from: InputStream? = if (status >= 400) c.errorStream else c.inputStream
                val got: ByteArray
                if (request.saveTo.isEmpty() || status >= 400) got = from?.use { it.readBytes() } ?: ByteArray(0)
                else {
                    got = ByteArray(0)
                    val all = c.contentLengthLong
                    files.write(request.saveTo) { to ->
                        val part = ByteArray(64 shl 10); var done = 0L; var told = 0L
                        from?.use { while (true) {
                            val n = it.read(part)
                            if (n < 0) break
                            to.write(part, 0, n)
                            done += n
                            val now = System.nanoTime()
                            if (all > 0 && !stopped && now - told > 60_000_000) { told = now; answers.send(HttpEvent.Progress(done.toDouble() / all)) }
                        } }
                    }
                }
                val about = c.headerFields.entries.filter { it.key != null }.map { HttpHeader(it.key.lowercase(), it.value.joinToString(", ")) }
                if (!stopped) { answers.send(HttpEvent.Got(HttpResponse(status.toLong(), about, got))); answers.end() }
            } catch (e: Throwable) {
                if (!stopped) { answers.fail(e); answers.end() }
            } finally { open?.disconnect() }
        }
    }
    override suspend fun socket(url: String, headers: List<HttpHeader>, answers: Answers<HttpEvent>) {
        val at = try { URI(url) } catch (_: java.net.URISyntaxException) { null }
        if (at?.scheme != "ws" && at?.scheme != "wss") throw Failure("failed", "A socket address starts with wss://.")
        val socket = WebSocket(at, headers)
        val id = answers.id
        sockets[id] = socket
        answers.onStop { sockets -= id; beside(socket::close) }
        fun ended(then: () -> Unit) = activity.runOnUiThread { if (sockets.remove(id) != null) { then(); answers.end() } }
        work(answers) {
            try {
                socket.open()
                answers.send(HttpEvent.Opened)
                socket.beat = SocketBeat()
                activity.runOnUiThread(::schedule)
                while (true) { val (words, bytes) = socket.next() ?: break; answers.send(if (words != null) HttpEvent.Message(words) else HttpEvent.Bytes(bytes!!)) }
                ended { answers.send(HttpEvent.Closed) }
            } catch (e: Throwable) {
                // Cut here for want of an answer, the same end as a connection that drops.
                ended { answers.fail(if (socket.silent) java.net.SocketException("The other end does not answer.") else e) }
            } finally { socket.close() }
        }
    }
    override suspend fun write(socket: Long, words: String) {
        val open = sockets[socket] ?: return
        aside { open.say(words) }
    }
}

/** A WebSocket, as RFC 6455 describes it. Android has none of its own. */
private class WebSocket(private val at: URI, private val headers: List<HttpHeader>) {
    private lateinit var socket: Socket
    private lateinit var from: InputStream
    private lateinit var to: OutputStream
    private val dice = SecureRandom()
    private val plain = Socket()
    /** Set once the line is open. */
    @Volatile var beat: SocketBeat? = null
    @Volatile var silent = false

    fun ping() { try { send(9, ByteArray(0)) } catch (_: IOException) {} }
    /** Ends a line that no longer answers. Nothing is said on it first: that could wait for ever. */
    fun cut() { silent = true; try { plain.close() } catch (_: IOException) {} }

    fun open() {
        val safe = at.scheme == "wss"; val port = if (at.port > 0) at.port else if (safe) 443 else 80
        plain.connect(java.net.InetSocketAddress(at.host, port), 20_000)
        socket = if (safe) (SSLSocketFactory.getDefault() as SSLSocketFactory).createSocket(plain, at.host, port, true).also {
            it as SSLSocket
            it.startHandshake()
            // A plain TLS socket does not look at the name on the certificate.
            if (!HttpsURLConnection.getDefaultHostnameVerifier().verify(at.host, it.session)) { it.close(); throw IOException("The certificate is not for ${at.host}.") }
        } else plain
        socket.tcpNoDelay = true
        from = BufferedInputStream(socket.getInputStream())
        to = socket.getOutputStream()
        val key = Base64.encodeToString(ByteArray(16).also(dice::nextBytes), Base64.NO_WRAP)
        val path = (at.rawPath.ifEmpty { "/" }) + (at.rawQuery?.let { "?$it" } ?: "")
        to.write("GET $path HTTP/1.1\r\nHost: ${at.host}${if (at.port > 0) ":${at.port}" else ""}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: $key\r\nSec-WebSocket-Version: 13\r\n${headers.joinToString("") { h -> "${h.name.filter { it >= ' ' && it != ':' }}: ${h.value.filter { it >= ' ' }}\r\n" }}\r\n".toByteArray())
        val status = line(); val answer = HashMap<String, String>()
        while (true) { val l = line(); if (l.isEmpty()) break; answer[l.substringBefore(':').trim().lowercase()] = l.substringAfter(':').trim() }
        val wants = Base64.encodeToString(MessageDigest.getInstance("SHA-1").digest((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").toByteArray()), Base64.NO_WRAP)
        if (status.contains(" 401") || status.contains(" 403")) throw Failure("denied", "The server refused: $status")
        if (!status.contains(" 101") || answer["sec-websocket-accept"] != wants) throw IOException("${at.host} did not open a socket: $status")
    }
    private fun line(): String { val s = StringBuilder(); while (true) { val c = byte(); if (c == 10) return s.toString().trimEnd('\r'); if (s.length > 16384) throw IOException("The answer is too long."); s.append(c.toChar()) } }
    private fun byte() = from.read().also { if (it < 0) throw EOFException("The connection closed.") }
    private fun bytes(n: Int): ByteArray { val b = ByteArray(n); var i = 0; while (i < n) { val k = from.read(b, i, n - i); if (k < 0) throw EOFException("The connection closed."); i += k; beat?.heard() }; return b }

    /** The next message: words or bytes. Null when the other side closes. */
    fun next(): Pair<String?, ByteArray?>? {
        var kind = 0; val all = java.io.ByteArrayOutputStream()
        while (true) {
            val head = byte(); val code = head and 15; val second = byte()
            beat?.heard()
            var size = (second and 127).toLong()
            if (size == 126L) size = (byte() shl 8 or byte()).toLong() else if (size == 127L) { size = 0; repeat(8) { size = size shl 8 or byte().toLong() } }
            if (size < 0 || size + all.size() > 64L shl 20) throw IOException("The message is too large.")
            val mask = if (second and 128 != 0) bytes(4) else null; val part = bytes(size.toInt())
            if (mask != null) for (i in part.indices) part[i] = (part[i].toInt() xor mask[i and 3].toInt()).toByte()
            when (code) {
                8 -> { try { send(8, part) } catch (_: IOException) {}; return null }
                9 -> { send(10, part); continue }
                10 -> continue
                0 -> {}
                else -> kind = code
            }
            all.write(part)
            if (head and 128 != 0) return if (kind == 1) String(all.toByteArray()) to null else null to all.toByteArray()
        }
    }
    fun say(words: String) = send(1, words.toByteArray())
    @Synchronized private fun send(code: Int, data: ByteArray) {
        val out = java.io.ByteArrayOutputStream(); val mask = ByteArray(4).also(dice::nextBytes)
        out.write(128 or code)
        when { data.size < 126 -> out.write(128 or data.size); data.size < 65536 -> { out.write(254); out.write(data.size shr 8); out.write(data.size) }; else -> { out.write(255); for (i in 7 downTo 0) out.write((data.size.toLong() shr i * 8).toInt()) } }
        out.write(mask)
        for (i in data.indices) out.write(data[i].toInt() xor mask[i and 3].toInt())
        to.write(out.toByteArray())
        to.flush()
    }
    fun close() { try { if (::to.isInitialized) send(8, byteArrayOf(3, 0xE8.toByte())) } catch (_: IOException) {}; try { if (::socket.isInitialized) socket.close() } catch (_: IOException) {} }
}
