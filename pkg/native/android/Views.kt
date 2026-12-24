package blood

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Outline
import android.graphics.RectF
import android.util.Log
import android.view.View
import android.view.ViewOutlineProvider
import android.widget.FrameLayout
import kotlin.math.max
import kotlin.math.min

/** An Android view inside a Blood screen. Extend it, and return it from the function of your plugin that `vein` names
 * in `TorchViews`. */
abstract class NativeView(val module: Module) : FrameLayout(module.activity) {
    internal var key = 0L
    /** Whether a drag on it scrolls the Blood page around it. Views that scroll or pan by themselves say false. */
    open val passesScroll get() = false
    /** Whether what Blood draws shows where this is clear. Otherwise it shows through a hole. `update` comes again when it changes. */
    var over = false; internal set
    /** Pixels to the point. */
    val scale get() = module.scale
    /** Reads what `native.view` packed: once at the start, and again whenever it changes. */
    open fun update(r: Reads) {}
    /** It left the screen for good. */
    open fun gone() {}
    /** Tells the app something. It arrives in the view's `send`. */
    fun say(event: String, fill: Writes.() -> Unit = {}) = module.native.deliver(key, "view", event, null, fill)
    fun say(event: PluginEvent) = module.native.deliver(key, "view", event.eventName, event.eventFailure) { event.write(this) }
}

/**
 * Keeps Android's views where Blood's layout wants them, behind its own drawing. Of one that goes over it Blood shows a
 * picture, made again whenever the view changes; the view itself still takes the touches and the keyboard.
 */
internal class Views(private val native: Native) {
    private class Entry(val key: Long, val view: NativeView, val clip: FrameLayout, val kind: String) { var stale = true; var update: (Reads) -> Unit = {}; var picture: Bitmap? = null; val slot get() = (key xor (key ushr 32)).toInt() or Int.MIN_VALUE; var args: ByteArray? = null; var covers = emptyList<RectF>(); var seen = false; var shown = false; var at = RectF(); var bounds = RectF(); var radius = 0f }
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
            val shown = visible && !e.bounds.isEmpty
            e.shown = shown
            // Android takes the keyboard from a view it hides, and does not give it back. A view that is out of sight for a moment,
            // as when the keyboard has just made the window shorter, keeps it: it is only clear.
            e.clip.alpha = if (shown) 1f else 0f
            e.clip.visibility = if (shown || e.view.hasFocus()) View.VISIBLE else View.INVISIBLE
            if (shown) {
                val s = host.scale
                fun size(v: View, w: Float, h: Float) { val pw = Math.round(w * s); val ph = Math.round(h * s); if (v.layoutParams.width != pw || v.layoutParams.height != ph) v.layoutParams = v.layoutParams.apply { width = pw; height = ph } }
                size(e.clip, e.bounds.width(), e.bounds.height())
                e.clip.translationX = e.bounds.left * s; e.clip.translationY = e.bounds.top * s
                size(e.view, at.width(), at.height())
                e.view.translationX = (at.left - e.bounds.left) * s; e.view.translationY = (at.top - e.bounds.top) * s
                e.view.rotation = turn
                val round = min(radius, min(at.width(), at.height()) / 2) * s
                if (round != e.radius) { e.radius = round; e.view.clipToOutline = round > 0; e.view.invalidateOutline() }
            }
            if (e.view.over != over) { e.view.over = over; e.args = null; e.stale = true; if (!over) forget(e) }
            if (e.args?.contentEquals(args) != true) { e.args = args; e.update(Reads(args)) }
        }
        for ((key, e) in entries.toMap()) if (!e.seen) remove(key, e)
    }
    private fun remove(key: Long, e: Entry) {
        entries -= key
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
        val (view, update) = native.module(kind.substringBefore('.'))?.make(kind.substringAfter('.'))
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
    /** Scrolls the view being typed in above the keyboard. */
    fun reveal() {
        val e = entries.values.find { it.view.hasFocus() } ?: return
        val over = e.at.bottom + 12 - native.view.down
        if (over > 0) native.view.scrollAt(At(e.at.centerX(), max(1f, native.view.down * 0.4f)), -min(over, max(0f, e.at.top - 120)))
    }
}
