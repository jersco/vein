package blood

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.Executors
import kotlin.math.max

/**
 * What `App.save` gave, on disk. Every host keeps one rule (docs/start.md, "When it is written"): a change is written at once
 * when the last write is older than [EVERY], else when it is that old, and at once when the person leaves. The copy is
 * taken on the main thread and written on a thread of its own. All calls come on the main thread.
 */
internal object Saved {
    /** The least time between two writes, in milliseconds. */
    private const val EVERY = 1000L
    /**
     * What the app changes as it hears that it was left is written at once too: for this long, and this many times, so
     * that an app that changes all the time does not write at every change.
     */
    private const val LEAVING = 1000L
    private const val HURRIED = 3
    private val main = Handler(Looper.getMainLooper())
    private val writer = Executors.newSingleThreadExecutor { Thread(it, "blood-save") }
    /** Copies what is new, while it waits to be written. */
    private var waiting: (() -> ByteArray?)? = null
    private lateinit var app: Context
    private var began = -EVERY
    private var left = -LEAVING
    private var hurried = 0
    private val due = Runnable { flush() }

    /** The share screen keeps its own, in its own process. */
    var name = "state"
    private fun file(c: Context) = File(c.filesDir, name)

    /** What was last saved. What is being written is waited for. */
    fun read(c: Context): ByteArray? {
        finish()
        return try { file(c).readBytes() } catch (_: IOException) { null }
    }

    /** The app has something new: [copy] gives all of it, or null when the app cannot be asked. */
    fun changed(c: Context, copy: () -> ByteArray?) {
        val first = waiting == null
        app = c.applicationContext
        waiting = copy
        // One that waits stays where it is: putting it off again would let a busy app write nothing.
        if (!first) return
        val now = SystemClock.uptimeMillis()
        val hurry = hurried > 0 && now - left < LEAVING
        if (hurry) hurried--
        main.postDelayed(due, if (hurry) 0 else max(0, began + EVERY - now))
    }

    /** The app is left: what waits is written at once, and so is what follows from leaving. */
    fun leave() { left = SystemClock.uptimeMillis(); hurried = HURRIED; flush() }

    /** Writes what waits, now. */
    fun flush() {
        main.removeCallbacks(due)
        val copy = waiting ?: return
        waiting = null
        val data = copy() ?: return
        began = SystemClock.uptimeMillis()
        write(app, data)
    }

    /** Writes [data] and returns when it is on disk: for an app with nothing on screen, which may be gone right after. */
    fun writeNow(c: Context, data: ByteArray) {
        write(c.applicationContext, data)
        finish()
    }

    private fun finish() { writer.submit {}.get() }

    private fun write(c: Context, data: ByteArray) {
        writer.execute {
            try {
                val new = File(c.filesDir, "$name.new")
                // In one step, so a kill leaves the old one. On the disk first, so that a dead battery does too.
                FileOutputStream(new).use { it.write(data); it.fd.sync() }
                if (!new.renameTo(file(c))) Log.w("Blood", "Cannot save: cannot put ${new.name} in place.")
            } catch (e: IOException) { Log.w("Blood", "Cannot save.", e) }
        }
    }
}
