package blood

import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Outline
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.util.Log
import android.util.Rational
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.widget.FrameLayout
import kotlin.math.max
import kotlin.math.min

/** An Android view inside a Blood screen. Extend it, and return it from the function of your plugin that `vein` names
 * in `TorchViews`. */
abstract class NativeView(val plugin: Plugin) : FrameLayout(plugin.activity) {
    internal var key = 0L
    /** Whether a drag on it scrolls the Blood page around it. Views that scroll or pan by themselves say false. */
    open val passesScroll get() = false
    /** Whether what Blood draws shows where this is clear. Otherwise it shows through a hole. `update` comes again when it changes. */
    var over = false; internal set
    /** Pixels to the point. */
    val scale get() = plugin.scale
    /** Reads what `native.view` packed: once at the start, and again whenever it changes. */
    open fun update(r: Reads) {}
    /** A view that text is typed into does `what` the player of `vein do` asks: `focus`, `type`, `write` or `enter`. */
    open fun drive(what: String, words: String) {}
    /** It left the screen for good. */
    open fun gone() {}
    /** Width over height while this view wants to go on in a small window over other apps when the app is left, else 0. */
    protected var floats = 0f
        set(value) { if (field != value) { field = value; plugin.native.views.tell() } }
    internal val shape get() = floats
    /** The person closed that small window. */
    open fun closed() {}
    /** Tells the app something. It arrives in the view's `send`. */
    fun say(event: String, fill: Writes.() -> Unit = {}) = plugin.native.deliver(key, "view", event, null, fill)
    fun say(event: PluginEvent) = plugin.native.deliver(key, "view", event.eventName, event.eventFailure) { event.write(this) }
}

/**
 * Keeps Android's views where Blood's layout wants them, behind its own drawing. Of one that goes over it Blood shows a
 * picture, made again whenever the view changes; the view itself still takes the touches and the keyboard.
 */
internal class Views(private val native: Native) {
    private class Entry(val key: Long, val view: NativeView, val clip: FrameLayout, val kind: String) { var stale = true; var update: (Reads) -> Unit = {}; var picture: Bitmap? = null; val slot get() = (key xor (key ushr 32)).toInt() or Int.MIN_VALUE; var args: ByteArray? = null; var covers = emptyList<RectF>(); var seen = false; var shown = false; var at = RectF(); var bounds = RectF(); var radius = 0f; var round = 0f; var turn = 0f }
    private val entries = LinkedHashMap<Long, Entry>()

    fun place(r: Reads) {
        val host = native.view
        fun rect(): RectF { val x = r.num().toFloat(); val y = r.num().toFloat(); return RectF(x, y, x + r.num().toFloat(), y + r.num().toFloat()) }
        for (e in entries.values) e.seen = false
        for (i in 0 until r.int()) {
            val key = r.long(); val kind = r.text(); val args = r.data(); val at = rect(); val clip = rect(); val radius = r.num().toFloat(); val turn = r.num().toFloat(); val visible = r.flag(); val over = r.flag(); val covers = r.list(::rect)
            val e = entry(key, kind) ?: continue
            e.seen = true
            e.covers = covers
            e.at = at
            // An all-zero clip is none.
            val screen = RectF(0f, 0f, host.across, host.down)
            e.bounds = if (clip.left == 0f && clip.top == 0f && clip.isEmpty) screen else RectF(clip).also { if (!it.intersect(screen)) it.setEmpty() }
            e.shown = visible && !e.bounds.isEmpty
            e.round = radius
            e.turn = turn
            if (small == null) lay(e)
            if (e.view.over != over) { e.view.over = over; e.args = null; e.stale = true; if (!over) forget(e) }
            if (e.args?.contentEquals(args) != true) { e.args = args; e.update(Reads(args)) }
        }
        for ((key, e) in entries.toMap()) if (!e.seen) remove(key, e)
        tell()
    }
    /** `vein do`, and a test played here, do to a text view what a person would: see pkg/drive. */
    fun drive(r: Reads) {
        val key = r.long(); val what = r.text(); val words = r.text()
        // `turn` is of the screen itself, not of a view: the app asks to lie the other way.
        if (what == "turn") {
            native.view.activity.requestedOrientation = if (words == "landscape") android.content.pm.ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE else android.content.pm.ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT
            return
        }
        entries[key]?.view?.drive(what, words)
    }
    private fun lay(e: Entry) {
        val s = native.view.scale
        val at = e.at
        // Android takes the keyboard from a view it hides, and does not give it back. A view that is out of sight for a moment,
        // as when the keyboard has just made the window shorter, keeps it: it is only clear.
        e.clip.alpha = if (e.shown) 1f else 0f
        e.clip.visibility = if (e.shown || e.view.hasFocus()) View.VISIBLE else View.INVISIBLE
        if (!e.shown) return
        size(e.clip, Math.round(e.bounds.width() * s), Math.round(e.bounds.height() * s))
        e.clip.translationX = e.bounds.left * s; e.clip.translationY = e.bounds.top * s
        size(e.view, Math.round(at.width() * s), Math.round(at.height() * s))
        e.view.translationX = (at.left - e.bounds.left) * s; e.view.translationY = (at.top - e.bounds.top) * s
        e.view.rotation = e.turn
        val round = min(e.round, min(at.width(), at.height()) / 2) * s
        if (round != e.radius) { e.radius = round; e.view.clipToOutline = round > 0; e.view.invalidateOutline() }
    }
    private fun size(v: View, w: Int, h: Int) { if (v.layoutParams.width != w || v.layoutParams.height != h) v.layoutParams = v.layoutParams.apply { width = w; height = h } }

    // MARK: The small window over other apps

    private var small: Entry? = null
    private var told: Pair<Float, RectF>? = null
    private fun floating() = entries.values.firstOrNull { it.shown && it.view.shape > 0f }
    private val can by lazy { native.context.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE) }
    private fun window(e: Entry?): PictureInPictureParams {
        val b = PictureInPictureParams.Builder()
        if (e != null) {
            // Android refuses a shape wider or taller than 2.39 to 1.
            b.setAspectRatio(Rational((e.view.shape.coerceIn(0.42f, 2.39f) * 1000).toInt(), 1000))
            // Where it is now, so that Android moves that part of the screen into the window.
            val s = native.view.scale
            val part = RectF(e.at).apply { intersect(e.bounds) }
            b.setSourceRectHint(Rect((part.left * s).toInt(), (part.top * s).toInt(), (part.right * s).toInt(), (part.bottom * s).toInt()))
        }
        if (Build.VERSION.SDK_INT >= 31) b.setAutoEnterEnabled(e != null)
        return b.build()
    }
    /** From Android 12 the system is told ahead, and takes the view along as the person swipes home. */
    fun tell() {
        if (Build.VERSION.SDK_INT < 31 || small != null || !can) return
        val screen = native.screen ?: return
        val e = floating()
        val now = e?.let { it.view.shape to RectF(it.at) }
        if (now == told) return
        told = now
        try { screen.activity.setPictureInPictureParams(window(e)) } catch (_: IllegalStateException) { Log.w("Blood", "picture in picture is not allowed here") }
    }
    /** Before Android 12, as the app is left. */
    fun leave() {
        if (Build.VERSION.SDK_INT >= 31 || !can) return
        val e = floating() ?: return
        try { native.view.activity.enterPictureInPictureMode(window(e)) } catch (_: IllegalStateException) { Log.w("Blood", "picture in picture is not allowed here") }
    }
    /** The window became small: the floating view fills it, and nothing else shows. Or it became whole again. */
    fun shrink(on: Boolean) {
        if (on) {
            val e = floating() ?: return
            small = e
            for (other in entries.values) if (other !== e) other.clip.visibility = View.INVISIBLE
            for (v in listOf(e.clip, e.view)) { size(v, ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT); v.translationX = 0f; v.translationY = 0f }
            e.view.rotation = 0f
            e.view.clipToOutline = false
        } else {
            small = null
            for (e in entries.values) { e.radius = -1f; lay(e) }
        }
    }
    /** The person closed the small window. */
    fun closed() { for (e in entries.values) if (e.view.shape > 0f) e.view.closed() }
    private fun remove(key: Long, e: Entry) {
        entries -= key
        if (small === e) small = null
        if (e.view.hasFocus()) { native.view.requestFocus(); hide() }
        forget(e)
        e.view.gone()
        native.view.views.removeView(e.clip)
    }
    private fun forget(e: Entry) { if (e.picture != null) { e.picture = null; Host.picture(e.slot, null) } }
    /** The GPU forgot everything. */
    fun reload() { for (e in entries.values) e.stale = true; copy() }
    /** Makes the pictures of views that changed. Android calls this before it draws them, when their layout is done. */
    private fun copy() {
        for (e in entries.values) {
            if (!e.view.over || !e.stale || !e.shown || e.view.width <= 0 || e.view.height <= 0) continue
            val old = e.picture
            val to = if (old != null && old.width == e.view.width && old.height == e.view.height) old.also { it.eraseColor(0) } else Bitmap.createBitmap(e.view.width, e.view.height, Bitmap.Config.ARGB_8888)
            e.view.draw(Canvas(to))
            if (!Host.copy(e.slot, to)) continue
            e.picture = to
            e.stale = false
            native.view.copied()
        }
    }
    init { native.view.views.viewTreeObserver.addOnPreDrawListener { copy(); true } }
    private fun hide() { native.view.activity.getSystemService(android.view.inputmethod.InputMethodManager::class.java).hideSoftInputFromWindow(native.view.windowToken, 0) }
    private fun entry(key: Long, kind: String): Entry? {
        entries[key]?.let { if (it.kind == kind) return it; remove(key, it) }
        val (view, update) = native.plugin(kind.substringBefore('.'))?.make(kind.substringAfter('.'))
            ?: run { Log.e("Blood", "No view \"$kind\" for Android. Does its plugin have Kotlin?"); return null }
        view.key = key
        lateinit var e: Entry
        val clip = object : FrameLayout(native.view.activity) {
            override fun onDescendantInvalidated(child: View, target: View) { super.onDescendantInvalidated(child, target); e.stale = true }
            // Blood shows the picture; the view itself would peek out where Blood's drawing is late, as when the keyboard comes.
            override fun dispatchDraw(canvas: Canvas) { if (!e.view.over) super.dispatchDraw(canvas) }
        }
        clip.clipChildren = true
        e = Entry(key, view, clip, kind)
        e.update = update
        view.outlineProvider = object : ViewOutlineProvider() { override fun getOutline(v: View, o: Outline) = o.setRoundRect(0, 0, v.width, v.height, e.radius) }
        clip.addView(view, FrameLayout.LayoutParams(1, 1))
        native.view.views.addView(clip, FrameLayout.LayoutParams(1, 1))
        entries[key] = e
        return e
    }

    private fun under(p: At) = entries.values.lastOrNull { e -> e.shown && e.bounds.contains(p.x, p.y) && e.at.contains(p.x, p.y) && e.covers.none { it.contains(p.x, p.y) } }
    /** Whether a touch at `p` belongs to one of these views rather than to Blood. */
    fun covers(p: At) = under(p) != null
    /** Whether a drag that starts at `p` scrolls the page: the view there has nothing left to scroll that way. */
    fun passes(p: At, down: Boolean): Boolean {
        val e = under(p) ?: return false
        fun scrolls(v: View): Boolean = v.canScrollVertically(if (down) -1 else 1) || (v is android.view.ViewGroup && (0 until v.childCount).any { scrolls(v.getChildAt(it)) })
        return e.view.passesScroll && !scrolls(e.view)
    }
    /** Whether the person types in one of these views. */
    fun typing() = entries.values.any { it.view.hasFocus() && it.view.findFocus()?.onCheckIsTextEditor() == true }
}
