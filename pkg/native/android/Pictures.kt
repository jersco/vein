package blood

import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.net.http.HttpResponseCache
import android.util.Log
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.nio.ByteBuffer
import kotlin.math.max
import kotlin.math.min

/**
 * A picture that moves: the camera, say. Blood draws it like any other picture, so it can be clipped, zoomed, faded and lie
 * under a panel. Extend it, and return it from your plugin's `live()`. It lasts as long as something on screen shows it.
 */
abstract class LivePicture {
    internal var slot = 0
    internal var name = ""
    internal lateinit var native: Native
    var open = true; internal set
    /** The words after `?` in `live:plugin?words`: once at the start, and again whenever they change. */
    open fun update(options: List<String>) {}
    open fun stop() {}
    /** Puts the newest frame of a texture from `texture()` on screen, turned by `matrix` as SurfaceTexture gives it. */
    protected fun show(texture: Int, matrix: FloatArray, w: Int, h: Int) {
        if (!open || native.view.suspended) return
        Host.take(slot, texture, matrix, w, h)
        native.view.fresh(slot, w, h)
    }
    /** A texture for a camera or a video decoder to fill. 0 while the app is not on screen. */
    protected fun texture() = Host.texture()
    protected fun drop(texture: Int) = Host.untexture(texture)
}

/** Loads the pictures Blood names, no larger than the screen needs. */
internal class Pictures(private val native: Native) {
    private class Entry(val slot: Int, val source: String, val w: Double, val h: Double)
    private val still = HashMap<Int, Entry>()
    private val moving = HashMap<Int, LivePicture>()

    init { try { if (HttpResponseCache.getInstalled() == null) HttpResponseCache.install(File(native.view.activity.cacheDir, "http"), 64L shl 20) } catch (e: java.io.IOException) { Log.w("Blood", e) } }

    fun stop() { still.clear(); for (slot in moving.keys.toList()) end(slot) }
    /** The GPU forgot everything. */
    fun reload() {
        for (e in still.values.toList()) load(e)
        for ((slot, p) in moving.toMap()) { end(slot); begin(slot, p.name, p.options) }
    }
    fun load(r: Reads) = load(Entry(r.int(), r.text(), r.num(), r.num()))

    private var LivePicture.options: List<String>
        get() = said[slot] ?: emptyList()
        set(x) { said[slot] = x }
    private val said = HashMap<Int, List<String>>()
    private fun begin(slot: Int, name: String, options: List<String>): Boolean {
        val old = moving[slot]
        if (old?.name == name) { old.options = options; old.update(options); return true }
        end(slot)
        val made = native.plugin(name)?.live() ?: return false
        made.slot = slot; made.name = name; made.native = native
        moving[slot] = made
        made.options = options
        made.update(options)
        return true
    }
    private fun end(slot: Int) {
        val old = moving.remove(slot) ?: return
        old.open = false
        old.stop()
        native.view.forget(slot)
        Host.picture(slot, null)
    }

    private fun load(e: Entry) {
        still -= e.slot
        if (e.source.startsWith("live:")) {
            val words = e.source.drop(5)
            if (begin(e.slot, words.substringBefore('?'), words.substringAfter('?', "").split(',').filter { it.isNotEmpty() })) return
        }
        end(e.slot)
        if (e.source.isEmpty()) { Host.picture(e.slot, null); return }
        still[e.slot] = e
        val scale = native.view.scale
        // Found here, on the main thread, as plugins are made there.
        val maker = if (e.source.startsWith("plugin:")) native.plugin(e.source.drop(7).substringBefore(':')) else null
        native.workers.execute {
            val made = try { decode(e.source, e.w * scale, e.h * scale, maker) } catch (x: Exception) { Log.w("Blood", "The picture ${e.source} did not load: ${x.message}"); null }
            native.view.later.post { arrived(e, made) }
        }
    }
    private fun arrived(e: Entry, made: Bitmap?) {
        if (still[e.slot] !== e) return
        if (native.view.suspended) { native.view.later.postDelayed({ arrived(e, made) }, 200); return }
        if (made != null) Host.picture(e.slot, made)
        if (!native.view.send(PictureCame, e.slot, made?.width ?: 0, made?.height ?: 0)) { native.view.later.postDelayed({ arrived(e, made) }, 50); return }
        made?.recycle()
    }
    private fun decode(source: String, w: Double, h: Double, maker: Plugin?): Bitmap {
        val bytes = if (source.startsWith("plugin:")) {
            maker?.picture(source.drop(7).substringAfter(':'), kotlin.math.ceil(w).toInt(), kotlin.math.ceil(h).toInt()) ?: throw java.io.IOException("there is nothing to show")
        } else if (source.startsWith("http://") || source.startsWith("https://")) {
            val c = URL(source).openConnection() as HttpURLConnection
            c.connectTimeout = 15_000; c.readTimeout = 30_000
            try { if (c.responseCode !in 200..299) throw java.io.IOException("the server said ${c.responseCode}"); c.inputStream.use { it.readBytes() } } finally { c.disconnect() }
        } else native.files.open(source).use { it.readBytes() }
        // Turned the way the camera was held: ImageDecoder sees to that.
        return ImageDecoder.decodeBitmap(ImageDecoder.createSource(ByteBuffer.wrap(bytes))) { d, info, _ ->
            d.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            d.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            val s = info.size; val shrink = min(min(1.0, max(w / s.width, h / s.height)), 4096.0 / max(s.width, s.height))
            // Android cannot make a picture smaller and keep its colors free of their alpha: that is taken out below.
            if (shrink <= 0.75 || max(s.width, s.height) > 4096) d.setTargetSize(max(1, (s.width * shrink).toInt()), max(1, (s.height * shrink).toInt()))
            else d.isUnpremultipliedRequired = true
        }.let { if (it.config == Bitmap.Config.ARGB_8888) it else it.copy(Bitmap.Config.ARGB_8888, false) }.let {
            if (!it.hasAlpha() || !it.isPremultiplied) it
            else {
                val dots = IntArray(it.width * it.height); it.getPixels(dots, 0, it.width, 0, 0, it.width, it.height)
                Bitmap.createBitmap(it.width, it.height, Bitmap.Config.ARGB_8888).apply { isPremultiplied = false; setPixels(dots, 0, width, 0, 0, width, height) }.also { _ -> it.recycle() }
            }
        }
    }
}
