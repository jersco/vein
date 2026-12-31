package blood

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Typeface
import android.net.LocalServerSocket
import android.net.LocalSocket
import android.os.Process
import android.os.SystemClock
import android.util.Base64
import android.util.Log
import android.view.Gravity
import android.view.InputDevice
import android.view.MotionEvent
import android.view.PixelCopy
import android.widget.FrameLayout
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.roundToInt

/** A request of `vein do`, as the app hears it: `drive.wire.EV_DRIVE`. */
private const val Drive = 280

/**
 * Takes what `vein` sends while an app is made: newer code, a compile error to show, a question about what is on screen,
 * or a request of `vein do`. It also plays fingers, for `scripts/test/android-touch.mjs`.
 * Only in debug builds, and only from adb. A message is "number kind size\n" and that many bytes. Each gets one line back.
 * `vein do` also has to say the run's token, which `vein dev` writes into the app's folder with `run-as`: what
 * `adb forward` opens on the computer, any program there can reach. It is read from that file alone, never from the
 * intent that starts the app, which any app on the phone may send.
 */
internal class Dev(private val view: BloodView) {
    private val door = try { LocalServerSocket("vein.${view.activity.packageName}") } catch (e: IOException) { Log.w("Blood", "No door for vein: ${e.message}"); null }
    private val folder = File(view.activity.codeCacheDir, "hot").apply { deleteRecursively(); mkdirs() }
    private var number = 0L
    private var note: TextView? = null
    @Volatile private var open = true
    /** Requests of `vein do` that wait for the app's answer, by their number. Only the main thread touches them. */
    private val asked = HashMap<Long, (String) -> Unit>()
    private var requests = 0
    /** The connection on which `vein dev` takes words the app says unasked, and those not yet sent. Every write on a
     * connection, and both of these, are under `unsaid`. */
    private var ear: OutputStream? = null
    private val unsaid = ArrayList<String>()
    private fun put(to: OutputStream, words: String) { to.write((words.replace('\n', ' ') + "\n").toByteArray()); to.flush() }
    /** What the app has to say by itself, each once. Under `unsaid`. */
    private fun tell() {
        val to = ear ?: return
        try { while (unsaid.isNotEmpty()) { put(to, "note " + unsaid[0]); unsaid.removeAt(0) } } catch (e: IOException) { ear = null }
    }

    fun start() {
        Host.hear()
        // What the app says back to `vein do` comes as a call of its own.
        view.native.drive = ::driven
        listen()
    }
    private fun listen() = Thread({
        while (open) {
            val who = try { door?.accept() ?: return@Thread } catch (_: IOException) { return@Thread }
            // adb runs as the shell, or as root on some emulators. Other apps on the phone get nothing.
            // `vein dev` stays connected, and a test may want to talk at the same time.
            Thread({ try { if (who.peerCredentials.uid == Process.SHELL_UID || who.peerCredentials.uid == 0) talk(who) } catch (e: IOException) { Log.i("Blood", "vein left: ${e.message}") } finally { synchronized(unsaid) { if (ear === who.outputStream) ear = null }; who.close() } }, "vein").start()
        }
    }, "vein").start()
    fun stop() { open = false; view.native.drive = null; door?.close() }

    @Suppress("DEPRECATION")
    private fun talk(who: LocalSocket) {
        val from = DataInputStream(who.inputStream.buffered())
        val out = who.outputStream
        fun answer(words: String) = synchronized(unsaid) { put(out, words) }
        val first = from.readLine() ?: return
        val token = try { File(view.activity.filesDir, "vein.token").readText() } catch (e: IOException) { "" }
        val known = token.length >= 16 && first == token
        answer("$number")
        while (true) {
            val (n, kind, size) = (from.readLine() ?: return).split(' ').takeIf { it.size == 3 } ?: return
            val bytes = ByteArray(size.toInt()).also(from::readFully)
            answer(when (kind) {
                "so" -> load(n.toLong(), bytes)
                // `vein dev` says that it takes words the app says unasked on this connection.
                "notes" -> synchronized(unsaid) { ear = out; tell(); "ok" }
                // 272 is `ui.EV_TELL`: literals changed since this code was built.
                "tell" -> main { if (view.send(272, 0, 0, 0, bytes)) "told" else "the app cannot take it now" }
                "txt" -> { main { say(String(bytes)) }; "shown" }
                "nodes" -> main { nodes() }
                "press" -> main { val id = String(bytes).toLong(); view.nodes.find { it.id == id }?.let { view.press(it); "pressed" } ?: "nothing there" }
                "times" -> main { times() }
                "finger" -> { fingers(String(bytes)); "done" }
                "do" -> if (known) ask(bytes) else "no|The app does not know who is asking. Start it again with `vein dev android`."
                else -> "what is $kind?"
            })
        }
    }
    /** One request: into the app on the main thread, and back with its answer. */
    private fun ask(line: ByteArray): String {
        var said = "no|The app did not answer. It may be in the background."; val done = CountDownLatch(1)
        var number = 0
        val last = System.nanoTime() + 30_000_000_000
        fun hand() {
            // This door is open before the first screen is drawn, which on a slow phone takes a while.
            if (view.starting && System.nanoTime() < last) { view.later.postDelayed(::hand, 50); return }
            number = ++requests
            asked[number.toLong()] = { said = it; done.countDown() }
            if (!view.send(Drive, 0, number, 0, line)) {
                asked.remove(number.toLong())
                said = "no|The app cannot take a request now. Is it in front?"; done.countDown()
            }
        }
        view.later.post(::hand)
        if (!done.await(62, TimeUnit.SECONDS)) view.later.post { asked.remove(number.toLong()) }
        return said
    }
    /** The answer to a request, the box of a picture the app wants taken, or words about a mistake of the app's to put on
     * the screen. On the main thread. */
    private fun driven(id: Long, name: String, args: ByteArray) {
        if (name == "@drive.note") { val words = String(args); Log.w("Blood", words); say(words); synchronized(unsaid) { unsaid.add(words); tell() }; return }
        val answer = asked.remove(id) ?: return
        if (name == "@drive.open") return answer(view.reopen(args)?.let { "no|$it" } ?: "ok|opened")
        if (name != "@drive.picture") return answer(String(args))
        val box = ByteBuffer.wrap(args).order(ByteOrder.LITTLE_ENDIAN)
        if (args.size < 32) return answer("no|There is no screen to take a picture of.")
        picture(box.double, box.double, box.double, box.double, answer)
    }
    /** The box, in points, as a PNG with one pixel to a point. Android's own views are under what Blood draws. */
    private fun picture(x: Double, y: Double, w: Double, h: Double, answer: (String) -> Unit) {
        val wide = view.surface.width; val high = view.surface.height
        val failed = "no|The screen could not be drawn. Is the app in front?"
        if (wide <= 0 || high <= 0) return answer(failed)
        val drawn = Bitmap.createBitmap(wide, high, Bitmap.Config.ARGB_8888)
        try {
            PixelCopy.request(view.surface, drawn, { result ->
                if (result != PixelCopy.SUCCESS) answer(failed) else {
                    val all = Bitmap.createBitmap(wide, high, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(all)
                    view.views.draw(canvas)
                    canvas.drawBitmap(drawn, 0f, 0f, null)
                    val left = (x * view.scale).roundToInt().coerceIn(0, wide - 1); val top = (y * view.scale).roundToInt().coerceIn(0, high - 1)
                    val cut = Bitmap.createBitmap(all, left, top, (w * view.scale).roundToInt().coerceIn(1, wide - left), (h * view.scale).roundToInt().coerceIn(1, high - top))
                    val small = Bitmap.createScaledBitmap(cut, (cut.width / view.scale).roundToInt().coerceAtLeast(1), (cut.height / view.scale).roundToInt().coerceAtLeast(1), true)
                    val png = ByteArrayOutputStream().also { small.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    answer("png|" + Base64.encodeToString(png.toByteArray(), Base64.NO_WRAP))
                }
            }, view.later)
        } catch (e: IllegalArgumentException) { answer(failed) }
    }

    private var downTime = 0L; private var touchTime = 0L
    /**
     * Puts a finger on the view as Android would, so that the host's own code takes it. A line is one event: how many
     * milliseconds after the one before, `down`, `move`, `up` or `cancel`, then places in points. Of two places, the
     * first is an earlier sample that came with the event, as Android sends them. The times are the plan's own, as a
     * screen's are the finger's: an app that is busy takes the events late, and they still say when the finger was there.
     */
    private fun fingers(plan: String) {
        touchTime = maxOf(touchTime, SystemClock.uptimeMillis())
        for (line in plan.lineSequence()) {
            val words = line.split(' ')
            if (words.size < 4) continue
            val wait = words[0].toLong()
            touchTime += wait
            Thread.sleep(maxOf(0L, touchTime - SystemClock.uptimeMillis()))
            val now = touchTime
            val action = mapOf("down" to MotionEvent.ACTION_DOWN, "move" to MotionEvent.ACTION_MOVE, "up" to MotionEvent.ACTION_UP, "cancel" to MotionEvent.ACTION_CANCEL)[words[1]] ?: continue
            val places = words.drop(2).chunked(2).map { (x, y) -> x.toFloat() * view.scale to y.toFloat() * view.scale }
            main {
                if (action == MotionEvent.ACTION_DOWN) downTime = now
                val first = places.first()
                val event = MotionEvent.obtain(downTime, if (places.size > 1) now - wait / 2 else now, action, first.first, first.second, 0)
                places.drop(1).forEach { (x, y) -> event.addBatch(now, x, y, 1f, 1f, 0) }
                event.source = InputDevice.SOURCE_TOUCHSCREEN
                view.dispatchTouchEvent(event)
                event.recycle()
                ""
            }
        }
    }
    /** Runs on the main thread and waits for it. */
    private fun main(body: () -> String): String {
        var said = "no answer"; val done = CountDownLatch(1)
        view.later.post { said = try { body() } catch (e: Exception) { Log.e("Blood", "vein", e); "failed: $e" }; done.countDown() }
        if (!done.await(8, TimeUnit.SECONDS)) view.later.dump({ Log.w("Blood", it) }, "stuck ")
        return said
    }
    private fun load(n: Long, bytes: ByteArray): String {
        val file = File(folder, "$n.so")
        file.writeBytes(bytes)
        file.setReadOnly()
        // Not on the main thread: loading takes a while, and the app goes on moving meanwhile.
        val code = Host.fetch(file.path, false)
        file.delete()
        if (code == 0L) return main { say(Host.trouble()); Host.trouble() }
        return main { say(null); number = n; view.swap(code) }
    }
    fun say(words: String?): String {
        note?.let(view::hideOver)
        note = null
        if (words == null) return ""
        note = TextView(view.activity).apply {
            text = words
            typeface = Typeface.MONOSPACE
            textSize = 12f
            setTextColor(-1)
            setBackgroundColor(0xF5B3141A.toInt())
            val p = (16 * view.scale).toInt()
            setPadding(p, p, p, p + (24 * view.scale).toInt())
        }
        view.showOver(note!!, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM))
        return ""
    }
    private fun nodes() = JSONObject().put("scale", view.scale.toDouble()).put("nodes", JSONArray().apply {
        for (n in view.nodes) put(JSONObject().put("id", n.id.toString()).put("x", n.x.toDouble()).put("y", n.y.toDouble()).put("w", n.w.toDouble()).put("h", n.h.toDouble()).put("label", n.label).put("value", n.value).put("role", n.role).put("flags", n.flags))
    }).toString()

    private val took = ArrayList<DoubleArray>()
    /** The first question starts the clock. Every later one gets what was measured since. */
    private fun times(): String {
        if (view.timed == null) view.timed = { all, drawing, kind -> took += doubleArrayOf(kind.toDouble(), all, drawing) }
        val said = JSONArray().apply { for (t in took) put(JSONArray(t.map { Math.round(it * 1000) / 1000.0 })) }.toString()
        took.clear()
        return said
    }
}
