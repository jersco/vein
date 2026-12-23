package blood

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

class HttpModule : Module() {
    private val sockets = HashMap<Long, WebSocket>()

    override fun setup() {
        on("send") { call ->
            val a = call.args; val address = a.text(); val method = a.text(); val body = a.data(); val seconds = a.num(); val path = a.text(); val headers = a.list { a.text() to a.text() }
            val url = try { URL(address) } catch (_: java.net.MalformedURLException) { throw Failure("failed", "\"$address\" is not a web address.") }
            if (url.protocol != "http" && url.protocol != "https") throw Failure("failed", "\"$address\" is not a web address.")
            val c = url.openConnection() as HttpURLConnection
            var stopped = false
            call.onStop = { stopped = true; native.workers.execute { c.disconnect() } }
            fun ended(e: Throwable? = null) = native.view.later.post { if (stopped) return@post; call.onStop = null; if (e != null) call.fail(e) }
            native.workers.execute {
                try {
                    c.requestMethod = method
                    val wait = (seconds * 1000).toInt().coerceAtLeast(1)
                    c.connectTimeout = wait; c.readTimeout = wait
                    for ((name, value) in headers) c.setRequestProperty(name, value)
                    if (body.isNotEmpty()) { c.doOutput = true; c.setFixedLengthStreamingMode(body.size); c.outputStream.use { it.write(body) } }
                    val status = c.responseCode; val from: InputStream? = if (status >= 400) c.errorStream else c.inputStream
                    val got: ByteArray
                    if (path.isEmpty() || status >= 400) got = from?.use { it.readBytes() } ?: ByteArray(0)
                    else {
                        got = ByteArray(0)
                        val all = c.contentLengthLong
                        files.write(path) { to ->
                            val part = ByteArray(64 shl 10); var done = 0L; var told = 0L
                            from?.use { while (true) {
                                val n = it.read(part)
                                if (n < 0) break
                                to.write(part, 0, n)
                                done += n
                                val now = System.nanoTime()
                                if (all > 0 && !stopped && now - told > 60_000_000) { told = now; val share = done.toDouble() / all; call.reply("progress") { num(share) } }
                            } }
                        }
                    }
                    val about = c.headerFields.entries.filter { it.key != null }.map { it.key.lowercase() to it.value.joinToString(", ") }
                    ended()
                    if (!stopped) call.reply("got") { int(status); list(about) { text(it.first); text(it.second) }; data(got) }
                } catch (e: Throwable) { ended(e) } finally { c.disconnect() }
            }
        }
        on("socket") { call ->
            val at = try { URI(call.args.text()) } catch (_: java.net.URISyntaxException) { null }
            if (at?.scheme != "ws" && at?.scheme != "wss") throw Failure("failed", "A socket address starts with wss://.")
            val socket = WebSocket(at, call.args.list { call.args.text() to call.args.text() })
            sockets[call.id] = socket
            call.onStop = { sockets -= call.id; native.workers.execute { socket.close() } }
            fun ended(then: () -> Unit) = native.view.later.post { if (sockets.remove(call.id) != null) { call.onStop = null; then() } }
            native.workers.execute {
                try {
                    socket.open()
                    call.reply("opened")
                    while (true) { val (words, bytes) = socket.next() ?: break; if (words != null) call.reply("message") { text(words) } else call.reply("bytes") { data(bytes!!) } }
                    ended { call.reply("closed") }
                } catch (e: Throwable) { ended { call.fail(e) } } finally { socket.close() }
            }
        }
        on("say") { call -> val socket = sockets[call.args.long()]; val words = call.args.text(); if (socket != null) work(call) { socket.say(words) } }
    }
}

/** A WebSocket, as RFC 6455 describes it. Android has none of its own. */
private class WebSocket(private val at: URI, private val headers: List<Pair<String, String>>) {
    private lateinit var socket: Socket
    private lateinit var from: InputStream
    private lateinit var to: OutputStream
    private val dice = SecureRandom()

    fun open() {
        val safe = at.scheme == "wss"; val port = if (at.port > 0) at.port else if (safe) 443 else 80
        val plain = Socket()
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
        to.write("GET $path HTTP/1.1\r\nHost: ${at.host}${if (at.port > 0) ":${at.port}" else ""}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: $key\r\nSec-WebSocket-Version: 13\r\n${headers.joinToString("") { (n, v) -> "${n.filter { it >= ' ' && it != ':' }}: ${v.filter { it >= ' ' }}\r\n" }}\r\n".toByteArray())
        val status = line(); val answer = HashMap<String, String>()
        while (true) { val l = line(); if (l.isEmpty()) break; answer[l.substringBefore(':').trim().lowercase()] = l.substringAfter(':').trim() }
        val wants = Base64.encodeToString(MessageDigest.getInstance("SHA-1").digest((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").toByteArray()), Base64.NO_WRAP)
        if (status.contains(" 401") || status.contains(" 403")) throw Failure("denied", "The server refused: $status")
        if (!status.contains(" 101") || answer["sec-websocket-accept"] != wants) throw IOException("${at.host} did not open a socket: $status")
    }
    private fun line(): String { val s = StringBuilder(); while (true) { val c = byte(); if (c == 10) return s.toString().trimEnd('\r'); if (s.length > 16384) throw IOException("The answer is too long."); s.append(c.toChar()) } }
    private fun byte() = from.read().also { if (it < 0) throw EOFException("The connection closed.") }
    private fun bytes(n: Int): ByteArray { val b = ByteArray(n); var i = 0; while (i < n) { val k = from.read(b, i, n - i); if (k < 0) throw EOFException("The connection closed."); i += k }; return b }

    /** The next message: words or bytes. Null when the other side closes. */
    fun next(): Pair<String?, ByteArray?>? {
        var kind = 0; val all = java.io.ByteArrayOutputStream()
        while (true) {
            val head = byte(); val code = head and 15; val second = byte()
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
