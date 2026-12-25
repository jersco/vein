package blood

import android.content.Context
import android.util.Log
import java.io.File
import java.io.IOException

/** The app's code running with nothing on screen, for what wakes it: a message from a server, a time, a place. */
internal object Headless {
    /** The app as it runs unseen, until a screen takes it over. */
    private var handle = 0L
    private var native: Native? = null

    /** The running app's, whether it is on screen or not. On the main thread. */
    fun native(c: Context): Native = Host.view?.native ?: native ?: Native(c.applicationContext).also { native = it }
    fun current(): Native? = Host.view?.native ?: native

    /** Opens the app from what it saved, without a screen. False when that fails. */
    fun open(c: Context): Boolean {
        if (handle != 0L) return true
        val app = c.applicationContext
        val code = Host.fetch(File(app.applicationInfo.nativeLibraryDir, "libblood.so").path)
        if (code == 0L) { Log.e("Blood", "The app did not load: ${Host.trouble()}"); return false }
        Host.use(code)
        // Sizes of text can be asked for though nothing is drawn.
        Host.letters = Letters(app, native(app).config)
        val saved = Saved.read(app)
        handle = Host.open(saved)
        if (handle == 0L) { stops(app, 0); handle = Host.open(null) }
        if (handle == 0L) stops(app, 0)
        return handle != 0L
    }
    /** An answer for the app that runs unseen. 0: not taken. 1: done with it. 2: it asked the phone for more. */
    fun wake(c: Context, id: Long, packet: ByteArray): Int = if (handle == 0L) 0 else wake(c, handle, id, packet)
    fun wake(c: Context, handle: Long, id: Long, packet: ByteArray): Int {
        val asked = Host.event(handle, Woken, Later, id.toInt(), (id shr 32).toInt(), System.nanoTime(), false, packet).toInt()
        if (stops(c, handle)) return 0
        if (asked and Snapshot != 0) Host.snapshot(handle)?.let { Saved.write(c, it) } ?: stops(c, handle)
        return if (asked and 1 != 0) 2 else 1
    }

    /** Whether Blood has just stopped, which is said and told to whoever listens. */
    private fun stops(c: Context, run: Long): Boolean {
        val words = Host.trap() ?: return false
        Log.e("Blood", "Blood stopped: $words")
        Stops.tell(run, words, native(c.applicationContext).config.optBoolean("dev"))
        return true
    }

    /** A screen takes over: what ran unseen goes on there. */
    fun screen(c: Context): Native = native?.also { native = null } ?: Native(c.applicationContext)
    fun app(): Long = handle.also { handle = 0 }

    private const val Woken = 270 // native.EV_WAKE
    private const val Snapshot = 4
}

/** What `App.save` gave, on disk. */
internal object Saved {
    private fun file(c: Context) = File(c.filesDir, "state")
    fun read(c: Context): ByteArray? = try { file(c).readBytes() } catch (_: IOException) { null }
    fun write(c: Context, data: ByteArray) {
        // In one step, so a crash leaves the old one.
        try { val new = File(c.filesDir, "state.new"); new.writeBytes(data); new.renameTo(file(c)) } catch (e: IOException) { Log.w("Blood", "Cannot save.", e) }
    }
}
