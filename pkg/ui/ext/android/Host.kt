package blood

import android.graphics.Bitmap
import android.view.Surface
import java.nio.ByteBuffer

/**
 * Where a plugin hears that the app's Blood code stopped, such as to keep a record of it. Not in a `vein dev` build.
 */
object Stops {
    private val listeners = java.util.concurrent.CopyOnWriteArrayList<(String) -> Unit>()
    private var told = 0L
    /** `heard` gets Blood's words on the main thread, while the process still runs. Ask before the first line of Blood
     * runs: from a ContentProvider's `onCreate`. */
    fun listen(heard: (String) -> Unit) { listeners.add(heard) }
    /** `app` is the run that stopped, 0 for one that did not open. A run that stopped stays stopped: it is said once. */
    internal fun tell(app: Long, words: String, dev: Boolean) {
        if (dev || (app != 0L && app == told)) return
        told = app
        for (heard in listeners) try { heard(words) } catch (e: Exception) { android.util.Log.e("Blood", "A listener for a stop failed", e) }
    }
}

/** The door between Kotlin and host.cpp, which holds Blood's code and draws. Everything runs on the main thread. */
internal object Host {
    lateinit var letters: Letters
    var view: BloodView? = null

    init { System.loadLibrary("veinhost") }

    /** Loads a library with the app's code, on any thread. 0 when that fails, and `trouble` says why. */
    @JvmStatic external fun fetch(path: String, screen: Boolean): Long
    @JvmStatic external fun trouble(): String
    /** Runs the code from `fetch` from now on. */
    @JvmStatic external fun use(code: Long)
    /** The same, while the app is open. 2: it goes on where it was. 1: its data does. 0: open it again from a snapshot. */
    @JvmStatic external fun swap(handle: Long, code: Long): Int
    @JvmStatic external fun open(saved: ByteArray?): Long
    @JvmStatic external fun close(handle: Long)
    @JvmStatic external fun event(handle: Long, kind: Int, mods: Int, a: Int, b: Int, time: Long, reduce: Boolean, data: ByteArray?): Long
    /** From now on, what `dbg()` and a panic write is in the log: only in an app `vein dev` made. */
    @JvmStatic external fun hear()
    @JvmStatic external fun trap(): String?
    @JvmStatic external fun snapshot(handle: Long): ByteArray?
    /** Gets the backend ready before there is a surface. `painter`: app.json's "android": {"painter"}, or "". */
    @JvmStatic external fun prepare(painter: String, folder: String, build: String, assets: android.content.res.AssetManager)
    /** The activity stopped in good order. */
    @JvmStatic external fun left()
    /** The place to draw, or null when it goes. True when the pictures have to be loaded again. */
    @JvmStatic external fun surface(to: Surface?): Boolean
    @JvmStatic external fun resize(w: Int, h: Int, scale: Float)
    @JvmStatic external fun forgetText()
    @JvmStatic external fun presented(): Boolean
    /** True once after everything the GPU held went while drawing: the pictures have to be loaded again. */
    @JvmStatic external fun lost(): Boolean
    /** Milliseconds the last event spent on drawing. */
    @JvmStatic external fun drawing(): Double
    /** The color of what fills the screen, as 0xRRGGBB, or -1. */
    @JvmStatic external fun ground(): Int
    /** What stands behind the system's buttons, into seven numbers: the color of their strip, the color of a sheet that
     *  stands off the edges there or -1, then that sheet's left, top, right, bottom and corner radius in the strip's pixels. */
    @JvmStatic external fun behind(into: IntArray)
    /** Where those buttons lie: 0 at the foot, 1 at the left, 2 at the right, `deep` pixels of it, 0 for none. */
    @JvmStatic external fun buttons(side: Int, deep: Int)
    @JvmStatic external fun picture(slot: Int, bitmap: Bitmap?): Boolean
    /** The same for what a Canvas drew. */
    @JvmStatic external fun copy(slot: Int, bitmap: Bitmap): Boolean
    @JvmStatic external fun texture(): Int
    @JvmStatic external fun untexture(texture: Int)
    @JvmStatic external fun take(slot: Int, texture: Int, matrix: FloatArray, w: Int, h: Int)

    /** Width, height, where the text starts, where its baseline is, and whether it has colors: of the last drawing. */
    @JvmField val size = IntArray(5)

    @JvmStatic fun metrics(face: Int) = letters.metrics(face)
    @JvmStatic fun measure(face: Int, size: Float, words: ByteArray) = letters.width(face, size, String(words))
    @JvmStatic fun wrap(face: Int, size: Float, words: ByteArray, room: Float) = letters.wrap(face, size, String(words), room).joinToString("\n").toByteArray()
    @JvmStatic fun cut(face: Int, size: Float, words: ByteArray, room: Float) = letters.cut(face, size, String(words), room).toByteArray()
    @JvmStatic fun ink(face: Int, size: Float, words: ByteArray) = letters.ink(face, size, String(words))
    @JvmStatic fun line(face: Int, size: Float, words: ByteArray, scale: Float, rgb: Int): Bitmap? = letters.line(face, size, String(words), scale, rgb)
    @JvmStatic fun symbol(name: ByteArray, weight: Int, size: Float, w: Int, h: Int, scale: Float): Bitmap? = letters.symbol(String(name), weight, size, w, h, scale)
    @JvmStatic fun emoji(words: ByteArray, side: Int): Bitmap? = letters.emoji(String(words), side)
    @JvmStatic fun called(id: Long, name: ByteArray, args: ByteArray) { Headless.current()?.asked(id, String(name), args) }
    @JvmStatic fun nodes(nodes: ByteBuffer, text: ByteBuffer) { view?.describe(nodes, text) }
    @JvmStatic fun cursor(start: Int, end: Int) { view?.selection = start to end }
    @JvmStatic fun announce(words: ByteArray) { view?.announce(String(words)) }
    /** Whether the person asked the system to save power: what drifts then stands still, and nothing is blurred. */
    @JvmStatic fun saving() = view?.activity?.getSystemService(android.os.PowerManager::class.java)?.isPowerSaveMode == true
    // Severe or worse: the system is slowing things down to cool.
    @JvmStatic fun hot() = (view?.activity?.getSystemService(android.os.PowerManager::class.java)?.currentThermalStatus ?: 0) >= android.os.PowerManager.THERMAL_STATUS_SEVERE
}
