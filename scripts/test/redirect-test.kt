// What a redirect takes along on Android (pkg/plugins/http/Redirects.kt), against the servers of redirect-test.mjs.
import blood.askServer
import java.net.URL
import java.net.URLEncoder

fun main(servers: Array<String>) {
    val (near, far, otherPort) = servers
    var failed = false
    fun ask(address: String, method: String = "GET", body: String = ""): String {
        val c = askServer(URL(address), method, listOf("Authorization" to "Bearer abc", "Cookie" to "session=abc", "Content-Type" to "text/plain"), body.toByteArray()) {}
        return c.inputStream.use { it.readBytes() }.decodeToString().also { c.disconnect() }
    }
    fun to(server: String, at: String, code: Int = 302) = "$server/to?code=$code&at=${URLEncoder.encode(at, "UTF-8")}"
    fun check(ok: Boolean, what: String) { if (!ok) { println("✗ $what"); failed = true } }
    fun whole(got: String) = "\"authorization\":\"Bearer abc\"" in got && "\"cookie\":\"session=abc\"" in got
    fun bare(got: String) = "\"authorization\":\"\"" in got && "\"cookie\":\"\"" in got

    check(whole(ask("$near/echo")), "a request carries its headers")
    check(whole(ask(to(near, "$near/echo"))), "a redirect on the same server keeps them")
    check(bare(ask(to(near, "$far/echo"))), "a redirect to another host drops them")
    check(bare(ask(to(near, "$otherPort/echo"))), "a redirect to another port drops them")
    check(bare(ask(to(near, to(far, "$near/echo")))), "and they do not come back")
    val again = ask(to(near, "$near/echo", 303), "POST", "hello")
    check(whole(again) && "\"method\":\"GET\"" in again && "\"body\":\"\"" in again, "a 303 asks for the page without what was sent: $again")
    val kept = ask(to(near, "$far/echo", 307), "POST", "hello")
    check(bare(kept) && "\"method\":\"POST\"" in kept && "\"body\":\"hello\"" in kept, "a 307 keeps what was sent, not the headers: $kept")
    if (failed) kotlin.system.exitProcess(1)
    println("✓ Android: redirects")
}
