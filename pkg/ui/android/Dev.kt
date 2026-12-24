package blood

import android.graphics.Typeface
import android.net.LocalServerSocket
import android.net.LocalSocket
import android.os.Process
import android.os.SystemClock
import android.util.Log
import android.view.Gravity
import android.view.InputDevice
import android.view.MotionEvent
import android.widget.FrameLayout
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import java.io.DataInputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Takes what `vein` sends while an app is made: newer code, a compile error to show, or a question about what is on screen.
 * It also plays fingers, for `scripts/android-touch.mjs`.
 * Only in debug builds, and only from adb. A message is "number kind size\n" and that many bytes. Each gets one line back.
 */
internal class Dev(private val view: BloodView) {
    private val door = try { LocalServerSocket("vein.${view.activity.packageName}") } catch (e: IOException) { Log.w("Blood", "No door for vein: ${e.message}"); null }
    private val folder = File(view.activity.codeCacheDir, "hot").apply { deleteRecursively(); mkdirs() }
    private var number = 0L
    private var note: TextView? = null
    @Volatile private var open = true

    fun start() = Thread({
        while (open) {
            val who = try { door?.accept() ?: return@Thread } catch (_: IOException) { return@Thread }
            // adb runs as the shell, or as root on some emulators. Other apps on the phone get nothing.
            // `vein dev` stays connected, and a test may want to talk at the same time.
            Thread({ try { if (who.peerCredentials.uid == Process.SHELL_UID || who.peerCredentials.uid == 0) talk(who) } catch (e: IOException) { Log.i("Blood", "vein left: ${e.message}") } finally { who.close() } }, "vein").start()
        }
    }, "vein").start()
    fun stop() { open = false; door?.close() }

    @Suppress("DEPRECATION")
    private fun talk(who: LocalSocket) {
        val from = DataInputStream(who.inputStream.buffered())
        fun answer(words: String) { who.outputStream.write((words.replace('\n', ' ') + "\n").toByteArray()); who.outputStream.flush() }
        from.readLine() ?: return
        answer("$number")
        while (true) {
            val (n, kind, size) = (from.readLine() ?: return).split(' ').takeIf { it.size == 3 } ?: return
            val bytes = ByteArray(size.toInt()).also(from::readFully)
            answer(when (kind) {
                "so" -> load(n.toLong(), bytes)
                "txt" -> { main { say(String(bytes)) }; "shown" }
                "nodes" -> main { nodes() }
                "press" -> main { val id = String(bytes).toLong(); view.nodes.find { it.id == id }?.let { view.press(it); "pressed" } ?: "nothing there" }
                "times" -> main { times() }
                "finger" -> { fingers(String(bytes)); "done" }
                else -> "what is $kind?"
            })
        }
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
        val code = Host.fetch(file.path)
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
