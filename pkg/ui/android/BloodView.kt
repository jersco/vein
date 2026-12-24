package blood

import android.annotation.SuppressLint
import android.app.Activity
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Insets
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.Log
import android.view.Choreographer
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsAnimation
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

private const val Tick = 1; private const val Resize = 2; private const val Move = 3; private const val Down = 4; private const val Up = 5
private const val Scroll = 6; private const val Key = 7; private const val Blur = 12; private const val Commit = 16; private const val Action = 17
private const val Select = 256; private const val Traits = 257; internal const val Answer = 258; internal const val PictureCame = 259; internal const val Later = 0x10000 /* ui.ios.LATER */; private const val Pan = 260; private const val GlassSeen = 261
private const val Family = 262 // ui.ios.EV_FAMILY
private const val PanBegin = 0; private const val PanMove = 1; private const val PanEnd = 2; private const val PanCancel = 3; private const val PanHold = 4
private const val WantsFrame = 1; private const val WantsKeyboard = 2; private const val Snapshot = 4; private const val Dragging = 8
private const val PastEnd = 16; private const val Panning = 32; private const val FeelsTick = 64; private const val FeelsKnock = 128
private const val Enter = 13

internal class At(val x: Float, val y: Float)
/** What a screen reader hears about one place on screen. */
internal class Node(val id: Long, val x: Float, val y: Float, val w: Float, val h: Float, val label: String, val value: String, val role: Int, val flags: Int) {
    fun has(p: At) = p.x >= x && p.x < x + w && p.y >= y && p.y < y + h
}

private fun fixed(x: Float) = (x * 16).roundToInt()

/** Runs a Blood app: what pkg/ui/ios/BloodViewController.m does on Apple devices, with the same events. */
@SuppressLint("ViewConstructor")
internal class BloodView(val activity: Activity, val config: JSONObject) : FrameLayout(activity) {
    // From back to front: Android's own views, what Blood draws, and what screen readers see.
    val views = FrameLayout(activity)
    private val surface = SurfaceView(activity)
    private val reader = Reader(this)
    private val input = Input()
    val later = Handler(Looper.getMainLooper())
    val native = Headless.screen(activity).also { it.screen = this }
    var nodes: List<Node> = emptyList()
    /** The text field being typed in, and its text. 0 for none. */
    private var field = 0L
    private var fieldText: String? = null
    /** Which keyboard it asks for, in the order of `ui.Keyboard`. */
    private var fieldKeyboard = 0
    var selection: Pair<Int, Int>? = null

    private var handle = 0L
    private var busy = false
    var broken = false; private set
    var suspended = false
    private var shown = false
    /** Pixels to the point. A whole number of points fills the width. */
    var scale = 1f; private set
    /** The size in points, without what the keyboard covers. */
    var across = 0f; private set
    var down = 0f; private set
    var full = 0f; private set
    private var covered = 0f
    private var bars = Insets.NONE
    private var ground = -1

    init {
        addView(views, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        addView(input, LayoutParams(1, 1))
        addView(surface)
        addView(reader, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        // Above the window, so Blood can draw over Android's views. They show where it leaves holes.
        surface.setZOrderOnTop(true)
        surface.holder.setFormat(PixelFormat.TRANSLUCENT)
        surface.importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        surface.holder.addCallback(object : SurfaceHolder.Callback {
            override fun surfaceCreated(holder: SurfaceHolder) {}
            override fun surfaceChanged(holder: SurfaceHolder, format: Int, w: Int, h: Int) = appeared(holder, w, h)
            override fun surfaceDestroyed(holder: SurfaceHolder) { shown = false; Host.surface(null) }
        })
        isFocusable = true
        isFocusableInTouchMode = true
        defaultFocusHighlightEnabled = false
        setOnApplyWindowInsetsListener { _, insets -> took(insets, null); insets }
        if (Build.VERSION.SDK_INT >= 30) setWindowInsetsAnimationCallback(object : WindowInsetsAnimation.Callback(DISPATCH_MODE_STOP) {
            override fun onPrepare(animation: WindowInsetsAnimation) { if (animation.typeMask and WindowInsets.Type.ime() != 0) sliding = true }
            override fun onProgress(insets: WindowInsets, running: MutableList<WindowInsetsAnimation>): WindowInsets {
                if (running.any { it.typeMask and WindowInsets.Type.ime() != 0 }) took(insets, insets.getInsets(WindowInsets.Type.ime()).bottom)
                return insets
            }
            override fun onEnd(animation: WindowInsetsAnimation) { if (animation.typeMask and WindowInsets.Type.ime() != 0) { sliding = false; rootWindowInsets?.let { took(it, null) } } }
        })
    }

    // MARK: Starting

    /** Starts the app from its library. */
    fun start(path: String, saved: ByteArray?) {
        Host.view = this
        // It may be running already, woken with no screen: that one goes on here.
        handle = Headless.app()
        val unseen = handle != 0L
        if (!unseen) {
            val code = Host.fetch(path)
            if (code == 0L) { fail("The app did not load: ${Host.trouble()}"); return }
            Host.use(code)
            handle = Host.open(saved)
            if (handle == 0L) handle = Host.open(null)
        }
        native.start(fresh = !unseen)
        requestFocus()
    }
    fun stop() {
        failure?.let(::hideOver)
        native.close()
        if (handle != 0L && !broken) Host.close(handle)
        handle = 0
        if (Host.view === this) Host.view = null
    }
    /** Runs newer code in place of the old. Says what became of the app's state. */
    fun swap(code: Long): String {
        val kept = if (broken || handle == 0L) 0 else Host.swap(handle, code)
        if (kept == 0) {
            val saved = if (broken || handle == 0L) saved() else Host.snapshot(handle)
            if (!broken && handle != 0L) Host.close(handle)
            failure?.let(::hideOver)
            failure = null
            broken = false
            Host.use(code)
            handle = Host.open(saved)
            if (handle == 0L) handle = Host.open(null)
        }
        if (kept != 2) native.start()
        finger = false
        coast = 0f
        told.fill(0)
        sendTraits(0)
        redraw()
        return if (kept == 2) "state kept" else if (kept == 1) "data kept, view state reset" else "restarted from saved data"
    }
    fun saved(): ByteArray? = Saved.read(activity)
    private val keep = Runnable {
        if (broken || handle == 0L) return@Runnable
        Saved.write(activity, Host.snapshot(handle) ?: return@Runnable)
    }
    /** Something came while the app cannot draw. See `Headless.wake`. */
    fun wake(id: Long, packet: ByteArray): Int = if (broken || handle == 0L || busy) 0 else Headless.wake(activity, handle, id, packet)

    /** Blood's code stopped in the middle of something, so nothing it holds can be trusted any more. */
    private var failure: View? = null
    fun fail(words: String) {
        if (broken) return
        broken = true
        Log.e("Blood", words)
        val dark = night
        failure = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(if (dark) Color.BLACK else Color.WHITE)
            addView(TextView(activity).apply { text = if (config.optBoolean("dev")) words else "Something went wrong."; textSize = 17f; gravity = Gravity.CENTER; setPadding(48, 48, 48, 48); setTextColor(if (dark) Color.WHITE else Color.BLACK) }, LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
            addView(Button(activity).apply { text = "Start again"; setOnClickListener { activity.recreate() } }, LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
        }
        showOver(failure!!, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }

    /** Shows one of Android's views over Blood's drawing. That is above the window, so this needs one above it. */
    fun showOver(v: View, at: LayoutParams) {
        val box = android.view.WindowManager.LayoutParams(at.width, at.height, android.view.WindowManager.LayoutParams.TYPE_APPLICATION_PANEL, if (v is TextView) android.view.WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or android.view.WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE else 0, PixelFormat.TRANSLUCENT)
        box.gravity = at.gravity.coerceAtLeast(0)
        box.token = windowToken
        activity.windowManager.addView(v, box)
    }
    fun hideOver(v: View) = activity.windowManager.removeViewImmediate(v)

    // MARK: Size and system settings

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val w = r - l; val h = b - t
        if (w > 0 && h > 0) {
            across = max(1f, (w / resources.displayMetrics.density).roundToInt().toFloat())
            scale = w / across
            // The last point can hang over the edge by a part of itself.
            full = ceil(h / scale - 0.01f)
            val tall = (full * scale).roundToInt()
            if (surface.layoutParams.height != tall || surface.layoutParams.width != w) surface.layoutParams = LayoutParams(w, tall)
        }
        super.onLayout(changed, l, t, r, b)
    }
    override fun onMeasure(w: Int, h: Int) {
        // The surface has to be measured with the size it will get.
        val pw = MeasureSpec.getSize(w); val ph = MeasureSpec.getSize(h)
        if (pw > 0 && ph > 0) {
            val s = pw / max(1f, (pw / resources.displayMetrics.density).roundToInt().toFloat())
            surface.layoutParams.width = pw
            surface.layoutParams.height = (ceil(ph / s - 0.01f) * s).roundToInt()
        }
        super.onMeasure(w, h)
    }

    private fun appeared(holder: SurfaceHolder, w: Int, h: Int) {
        val again = Host.surface(holder.surface)
        shown = true
        Host.resize(w, h, scale)
        if (Build.VERSION.SDK_INT >= 30) {
            // As many frames as the screen can show, not the 60 Android gives a game.
            val most = activity.display?.supportedModes?.maxOfOrNull { it.refreshRate } ?: 60f
            holder.surface.setFrameRate(most, android.view.Surface.FRAME_RATE_COMPATIBILITY_DEFAULT)
        }
        finger = false
        if (again) { native.pictures.reload(); native.views.reload() }
        down = full - covered
        sendTraits(4)
        redraw()
        native.flush()
    }

    private val night get() = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
    private val calm get() = Settings.Global.getFloat(activity.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    private var sliding = false
    /** The bars, a camera in the screen, and the keyboard: `keyboard` pixels of it while it slides. */
    @Suppress("DEPRECATION")
    private fun took(insets: WindowInsets, keyboard: Int?) {
        val ime: Int
        if (Build.VERSION.SDK_INT >= 30) {
            bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            ime = keyboard ?: insets.getInsets(WindowInsets.Type.ime()).bottom
            if (sliding && keyboard == null) return
        } else {
            val cut = insets.displayCutout
            bars = Insets.of(max(insets.stableInsetLeft, cut?.safeInsetLeft ?: 0), max(insets.stableInsetTop, cut?.safeInsetTop ?: 0), max(insets.stableInsetRight, cut?.safeInsetRight ?: 0), insets.stableInsetBottom)
            ime = if (insets.systemWindowInsetBottom > insets.stableInsetBottom) insets.systemWindowInsetBottom else 0
        }
        // A tab bar stays in place until the keyboard is over it.
        var hides = floor(ime / scale)
        if (hides <= bars.bottom / scale + 62) hides = 0f
        val crossed = hides > 0 != covered > 0
        covered = hides
        down = full - covered
        if (!shown) return
        if (crossed || keyboard == null) sendTraits(0)
        redraw()
    }
    fun sendTraits(more: Int) {
        val dark = night
        Host.night(dark)
        tellFamilies()
        fun points(px: Int) = (px / scale).roundToInt()
        val bottom = if (covered > 0) 0 else points(bars.bottom) and 0x7FFF
        send(Traits, (if (dark) 1 else 0) or (if (covered > 0) 2 else 0) or (if (calm) 8 else 0) or more or (points(bars.left) and 0xFF shl 8) or (points(bars.right) and 0xFF shl 16), (resources.configuration.fontScale * 1000).roundToInt(), bottom shl 16 or (points(bars.top) and 0xFFFF))
    }
    /** Which font family of app.json has which number, so that `sui.family("Name")` finds its faces. */
    private fun tellFamilies() {
        val names = config.optJSONArray("families") ?: return
        for (i in 0 until names.length()) {
            // `ui.ios.family_key`: FNV-1a of the name.
            var key = 0x811C9DC5.toInt()
            for (byte in names.getString(i).toByteArray(Charsets.UTF_8)) key = (key xor (byte.toInt() and 255)) * 0x01000193
            send(Family, i or Later, key and 0x7FFFFFFF, 0)
        }
    }
    override fun onConfigurationChanged(new: Configuration) {
        super.onConfigurationChanged(new)
        Host.forgetText()
        if (shown) { sendTraits(0); redraw() }
    }
    override fun onWindowFocusChanged(has: Boolean) { super.onWindowFocusChanged(has); if (has) native.flush() }

    // MARK: Events

    private var stamp = 0L
    private var began = 0L
    private var frameTime = 0L
    /** When the last frame began. A fling goes on from there, so that its first step is as long as the rest. */
    private var last = 0L
    /** Sends an event and draws what changed. False when Blood cannot take one now. */
    fun send(kind: Int, mods: Int, a: Int, b: Int, data: ByteArray? = null): Boolean {
        if (broken || handle == 0L || busy || !shown || (suspended && kind != Answer)) return false
        busy = true
        began = System.nanoTime()
        stamp = max(stamp, if (frameTime > 0) frameTime else System.nanoTime())
        field = 0
        fieldText = null
        val wants = Host.event(handle, kind, mods, a, b, stamp, calm, data)
        busy = false
        Host.trap()?.let { fail("Blood stopped: $it"); return false }
        timed?.invoke((System.nanoTime() - began) / 1e6, Host.drawing(), kind)
        if (wants and WantsFrame != 0) wake()
        grabbed = wants and Dragging != 0
        pastEnd = wants and PastEnd != 0
        panning = wants and Panning != 0
        if (finger) {
            if (wants and FeelsKnock != 0) performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            else if (wants and FeelsTick != 0) performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        if (wants and Snapshot != 0) { later.removeCallbacks(keep); later.postDelayed(keep, 100) }
        room = wants ushr 8
        if (wants and WantsKeyboard != 0) type(kind) else if (mirrored != 0L) quiet()
        if (Host.presented()) {
            val color = Host.ground()
            if (color != ground) { ground = color; barsOver(color) }
            sawGlass()
        }
        native.flush()
        return true
    }
    /** For `vein measure`: how long an event took, how much of it was drawing, and which it was. */
    var timed: ((Double, Double, Int) -> Unit)? = null

    /** The system's bars stay readable on the app's ground. */
    @Suppress("DEPRECATION")
    private fun barsOver(color: Int) {
        val light = (color shr 16 and 255) * 0.3 + (color shr 8 and 255) * 0.59 + (color and 255) * 0.11 > 140; val window = activity.window
        window.decorView.setBackgroundColor(color or (0xFF shl 24))
        if (Build.VERSION.SDK_INT >= 30) {
            val both = android.view.WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or android.view.WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
            window.insetsController?.setSystemBarsAppearance(if (light) both else 0, both)
        } else {
            val both = SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR; val now = window.decorView.systemUiVisibility
            window.decorView.systemUiVisibility = if (light) now or both else now and both.inv()
        }
    }
    private val told = ByteArray(64)
    private var asking = false
    /** What is behind glass comes from the GPU a little after the frame. */
    private fun sawGlass() { if (!asking) { asking = true; later.postDelayed(answer, 24) } }
    private val answer = Runnable {
        asking = false
        val seen = Host.glass() ?: return@Runnable
        for (slot in 1 until 64) {
            val s = seen[slot].toInt() and 255
            if (s != 0 && seen[slot] != told[slot] && send(GlassSeen, slot, ((s shr 2) + 1 shl 1) or (if (s and 3 == 2) 1 else 0), 0)) told[slot] = seen[slot]
        }
    }

    private var waiting = false
    private val frame = Choreographer.FrameCallback { time ->
        waiting = false
        frameTime = time
        last = time
        val start = System.nanoTime()
        showFresh()
        tock(time)
        frameTime = 0
        slow = System.nanoTime() - start > 30_000_000
    }
    private var slow = false
    fun wake() {
        if (waiting) return
        waiting = true
        // Android takes a frame that is due before anything else. When frames take longer than there is time for,
        // touches and answers would wait forever, so then what is in line comes first.
        if (slow) later.post { Choreographer.getInstance().postFrameCallback(frame) } else Choreographer.getInstance().postFrameCallback(frame)
    }
    fun redraw() { send(Resize, 0, fixed(across), fixed(down)) }

    private var hover: At? = null
    private fun tock(time: Long) {
        if (moving) { follow(); return }
        hover?.let { hover = null; point(Move, it); return }
        if (coast != 0f) {
            val dt = min(max((time - coasted) / 1e6f, 0f), 50f)
            coasted = time
            coast *= 0.998f.pow(dt)
            if (pastEnd) coast *= 0.6f
            scroll(coast * dt / 1000)
            if (abs(coast) < 10) { coast = 0f; leave() } else wake()
            return
        }
        send(Tick, 0, fixed(across), fixed(down))
    }

    // Moving pictures: the size Blood knows of each, the ones that differ now, and one with a frame not on screen yet.
    private val sizes = HashMap<Int, Pair<Int, Int>>()
    private val grew = LinkedHashMap<Int, Pair<Int, Int>>()
    private var newest = 0
    private var changed = false
    /** A frame of a moving picture arrived. It goes on screen together with everything else that moves. */
    fun fresh(slot: Int, w: Int, h: Int) { if (sizes[slot] != w to h) grew[slot] = w to h; newest = slot; wake() }
    /** The picture of an Android view changed. */
    fun copied() { changed = true; wake() }
    fun forget(slot: Int) { sizes -= slot; grew -= slot; if (newest == slot) newest = 0 }
    private fun showFresh() {
        for ((slot, size) in grew.toList()) { if (!send(PictureCame, slot or Later, size.first, size.second)) return; sizes[slot] = size; grew -= slot }
        val slot = newest; val size = sizes[slot]
        newest = 0
        if (size != null) send(PictureCame, slot or Later, size.first, size.second)
        if (changed) { changed = false; send(PictureCame, Later, 1, 1) }
    }

    // MARK: Fingers and mice

    private var finger = false; private var mouse = false; private var pointer = 0
    private var origin = At(0f, 0f); private var previous = At(0f, 0f); private var latest = At(0f, 0f)
    private var dragging = false; private var steering = false; private var pans = false; private var moving = false; private var caught = false; private var held = false
    private var grabbed = false; private var pastEnd = false; private var panning = false
    private var coast = 0f; private var coasted = 0L; private var remainder = 0f; private var moved = 0L; private var sampled = 0f
    private var speeds = floatArrayOf(0f, 0f, 0f)
    private val rest = Runnable {
        if (finger && !dragging && !steering && !pans && !caught && pan(PanHold, previous) && !mouse) performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }
    private fun place(e: MotionEvent, i: Int) = At(e.getX(i) / scale, e.getY(i) / scale)

    private fun point(kind: Int, p: At) {
        // While typing, a press waits: outside the field it would take the focus and close the keyboard.
        if (kind == Down) { held = mirrored != 0L; if (held) return }
        else if (held) { held = false; if (finger) send(if (kind == Blur) Move else Down, 0, fixed(origin.x), fixed(origin.y)) }
        send(kind, 0, fixed(p.x), fixed(p.y))
    }
    private fun pan(phase: Int, p: At): Boolean {
        fun clamp(v: Float) = v.toInt().coerceIn(0, 0x3FFF)
        send(Pan, phase shl 28 or (clamp(origin.x) shl 14) or clamp(origin.y), fixed(p.x), fixed(p.y))
        if (phase == PanBegin || phase == PanHold) pans = panning
        if (pans) held = false
        return pans
    }
    private fun scroll(by: Float) {
        val dy = by + remainder; val b = fixed(dy)
        remainder = dy - b / 16f
        send(Scroll, max(0, origin.x.toInt()) shl 16 or (max(0, origin.y.toInt()) and 0xFFFF), 0, b)
    }
    fun scrollAt(p: At, by: Float) { origin = p; scroll(by) }
    private fun glide(v: Float) { coast = v.coerceIn(-12000f, 12000f); coasted = if (frameTime > 0) frameTime else System.nanoTime().let { now -> if (now - last < 40_000_000) last else now }; wake() }
    /** A finger leaves nothing highlighted. A mouse stays where it is. */
    private fun leave() = point(Move, if (mouse) previous else At(-1f, -1f))

    /** `phone.drag_hides_keyboard`: a finger dragged down into the keyboard puts it away. */
    var dragHidesKeyboard = false
    private var draggedAt = 0f

    /** Touches on Android's own views, where Blood leaves holes for them. */
    private var theirs = false; private var passing = false
    override fun dispatchTouchEvent(e: MotionEvent): Boolean {
        if (broken) return super.dispatchTouchEvent(e)
        if (e.actionMasked == MotionEvent.ACTION_DOWN) {
            val p = place(e, 0)
            theirs = native.views.covers(p)
            passing = false
            origin = p; previous = p; latest = p
            if (theirs) return super.dispatchTouchEvent(e)
        }
        if (dragHidesKeyboard && covered > 0 && e.actionMasked == MotionEvent.ACTION_MOVE) {
            val y = e.y / scale
            // Only a finger that comes down from the page: one that began on the keyboard never reaches this view.
            if (y >= down && y > draggedAt && origin.y < down) { requestFocus(); keyboard.hideSoftInputFromWindow(windowToken, 0) }
            draggedAt = y
        }
        if (theirs) {
            val p = place(e, 0)
            if (passing) {
                if (e.actionMasked == MotionEvent.ACTION_MOVE) scroll(p.y - previous.y)
                previous = p
                return true
            }
            if (e.actionMasked == MotionEvent.ACTION_MOVE && abs(p.y - origin.y) > 7 && abs(p.y - origin.y) > abs(p.x - origin.x) && native.views.passes(origin, p.y > origin.y)) {
                passing = true
                previous = p
                super.dispatchTouchEvent(MotionEvent.obtain(e).apply { action = MotionEvent.ACTION_CANCEL })
                return true
            }
            return super.dispatchTouchEvent(e)
        }
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN -> began(e)
            MotionEvent.ACTION_MOVE -> { val i = e.findPointerIndex(pointer); if (finger && i >= 0) {
                // Every place since the last frame tells how fast the finger is. Only the newest is drawn.
                for (h in 0 until e.historySize) sample(e.getHistoricalY(i, h) / scale, e.getHistoricalEventTime(h) * 1_000_000)
                latest = place(e, i)
                sample(latest.y, e.eventTimeNanos)
                moving = true
                wake()
            } }
            MotionEvent.ACTION_UP -> ended(e, e.actionIndex)
            MotionEvent.ACTION_POINTER_UP -> if (e.getPointerId(e.actionIndex) == pointer) ended(e, e.actionIndex)
            MotionEvent.ACTION_CANCEL -> cancelled()
        }
        return true
    }
    private val MotionEvent.eventTimeNanos get() = if (Build.VERSION.SDK_INT >= 34) getEventTimeNanos() else eventTime * 1_000_000
    /** Whether something to press is there, by what a screen reader is told: a button, a field or a switch. */
    private fun pressable(p: At) = nodes.any { it.role in 7..9 && p.x >= it.x && p.x < it.x + it.w && p.y >= it.y && p.y < it.y + it.h }
    private fun began(e: MotionEvent) {
        // Taking the focus from a native text view would close its keyboard.
        if (mirrored == 0L && !isFocused && !native.views.typing()) requestFocus()
        pointer = e.getPointerId(0)
        finger = true
        hover = null
        mouse = e.getToolType(0) == MotionEvent.TOOL_TYPE_MOUSE
        dragging = false; steering = false; pans = false; moving = false
        remainder = 0f
        sampled = origin.y
        speeds = floatArrayOf(0f, 0f, 0f)
        later.removeCallbacks(rest)
        later.postDelayed(rest, 420)
        moved = e.eventTimeNanos
        // A finger on a moving list stops it. A click means what it points at.
        caught = !mouse && coast != 0f
        coast = 0f
        if (!caught) point(Down, origin)
    }
    private fun follow() {
        moving = false
        if (!finger) return
        val p = latest
        if (held && abs(p.x - origin.x) > max(7f, abs(p.y - origin.y))) point(Move, origin)
        track(p)
        wake()
    }
    /** Remembers how fast the finger went, newest first. */
    private fun sample(y: Float, time: Long) {
        val dt = (time - moved) / 1e9f
        if (dt <= 0) return
        speeds = floatArrayOf((y - sampled) / dt, speeds[0], speeds[1])
        sampled = y
        moved = time
    }
    /** How fast UIScrollView lets go of a page: see BloodViewController.m. */
    private fun letGo(): Float { val (a, b, c) = speeds; return 0.25f * (0.2f * a + 0.8f * b) + 0.75f * (0.2f * b + 0.8f * c) }
    private fun track(p: At) {
        val dx = p.x - origin.x; val dy = p.y - origin.y
        if (pans) { previous = p; pan(PanMove, p); return }
        if (steering) { point(Move, p); return }
        if (!dragging && hypot(dx, dy) > 7) {
            // A sideways drag belongs to the control under the finger, an up or down drag to the list.
            if (grabbed && abs(dx) > abs(dy)) { steering = true; point(Move, p); return }
            later.removeCallbacks(rest)
            if (pan(PanBegin, p)) return
            // A mouse has a wheel to scroll with. Held down, it only presses.
            if (mouse) { steering = true; point(Move, p); return }
            dragging = true
            previous = p
            if (!caught) point(Blur, origin)
        }
        if (dragging) { val by = p.y - previous.y; previous = p; if (by != 0f) scroll(by) }
    }
    private fun ended(e: MotionEvent, i: Int) {
        if (!finger) return
        // A quick flick can be over before its first frame.
        if (moving) { moving = false; track(latest) }
        val still = (e.eventTimeNanos - moved) / 1e6; val end = place(e, i)
        later.removeCallbacks(rest)
        fun dropped(): Boolean { if (!pans) return false; pan(PanEnd, end); pans = false; finger = false; previous = end; leave(); return true }
        if (dropped()) return
        if (steering || !dragging || end.y != previous.y) track(end)
        if (dropped()) return
        // A tap beside a native text view closes its keyboard, unless it is on something to press: a button keeps it. So does a drag.
        if (!dragging && !steering && !pans && mirrored == 0L && native.views.typing() && !pressable(end)) { requestFocus(); keyboard.hideSoftInputFromWindow(windowToken, 0) }
        if (!dragging && !caught) point(Up, end)
        finger = false
        if (mouse) previous = end
        if (dragging && still < 60 && abs(letGo()) > 30) glide(letGo()) else leave()
    }
    private fun cancelled() {
        if (!finger) return
        later.removeCallbacks(rest)
        moving = false
        if (pans) pan(PanCancel, previous)
        pans = false
        finger = false
        if (!caught) point(Blur, origin)
        leave()
    }
    override fun onGenericMotionEvent(e: MotionEvent): Boolean {
        if (!e.isFromSource(InputDevice.SOURCE_CLASS_POINTER)) return super.onGenericMotionEvent(e)
        when (e.actionMasked) {
            MotionEvent.ACTION_HOVER_MOVE -> if (!finger) { mouse = true; previous = place(e, 0); hover = previous; wake() }
            MotionEvent.ACTION_SCROLL -> { origin = place(e, 0); val by = e.getAxisValue(MotionEvent.AXIS_VSCROLL) * 64; glide((if (coast * by > 0) coast else 0f) + by * 2) }
            else -> return super.onGenericMotionEvent(e)
        }
        return true
    }

    // MARK: The way back

    /** What Android's back gesture means here: `Dismiss` for something on top, `Back` for a page. Null leaves the app. */
    fun way(): Node? = nodes.lastOrNull { it.role == 7 && it.label == "Dismiss" } ?: nodes.lastOrNull { it.role == 7 && it.label == "Back" && it.flags and 8 == 0 }
    var wayChanged: () -> Unit = {}
    private var backing = false
    /** The page follows the finger from the edge, as with Blood's own gesture. False when there is no page to move. */
    fun backBegan(y: Float): Boolean {
        if (finger || way()?.label != "Back") return false
        origin = At(1f, (y / scale).coerceIn(1f, full - 1))
        backing = pan(PanBegin, At(12f, origin.y))
        return backing
    }
    fun backMoved(part: Float) { if (backing) { previous = At(12 + part * across * 0.6f, origin.y); pan(PanMove, previous) } }
    fun backEnded(gone: Boolean) {
        if (backing) {
            backing = false
            if (gone) { pan(PanMove, At(across * 0.7f, origin.y)); pan(PanEnd, At(across * 0.7f, origin.y)) } else pan(PanCancel, previous)
            pans = false
            leave()
        } else if (gone) way()?.let(::press)
    }
    fun press(n: Node) = act(n, 1)
    /** 1 presses, 2 puts the keyboard there, 4 and 5 take its value down and up. */
    fun act(n: Node, what: Int) { send(Action, what, n.id.toInt(), (n.id shr 32).toInt()) }

    // MARK: Keys and typing

    override fun dispatchKeyEvent(e: KeyEvent): Boolean {
        if (native.views.typing() || broken) return super.dispatchKeyEvent(e)
        val typing = mirrored != 0L
        val code = when (e.keyCode) {
            KeyEvent.KEYCODE_ESCAPE -> 27; KeyEvent.KEYCODE_TAB -> 9; KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER, KeyEvent.KEYCODE_DPAD_CENTER -> Enter
            KeyEvent.KEYCODE_DEL -> 127; KeyEvent.KEYCODE_FORWARD_DEL -> 0xF728; KeyEvent.KEYCODE_DPAD_UP -> 0xF700; KeyEvent.KEYCODE_DPAD_DOWN -> 0xF701
            KeyEvent.KEYCODE_DPAD_LEFT -> 0xF702; KeyEvent.KEYCODE_DPAD_RIGHT -> 0xF703; KeyEvent.KEYCODE_MOVE_HOME -> 0xF729; KeyEvent.KEYCODE_MOVE_END -> 0xF72B
            KeyEvent.KEYCODE_PAGE_UP -> 0xF72C; KeyEvent.KEYCODE_PAGE_DOWN -> 0xF72D
            else -> if (e.isPrintingKey || e.keyCode == KeyEvent.KEYCODE_SPACE) e.keyCharacterMap.get(e.keyCode, 0) else 0
        }
        // While typing, letters, arrows and shortcuts belong to the text.
        if (code == 0 || code > 0xFFFF || (typing && code !in intArrayOf(9, Enter, 27, 0xF72C, 0xF72D))) return super.dispatchKeyEvent(e)
        if (e.action == KeyEvent.ACTION_DOWN) send(Key, (if (e.isCtrlPressed || e.isMetaPressed) 1 else 0) or (if (e.isShiftPressed) 2 else 0) or (if (e.isAltPressed) 4 else 0) or (if (e.repeatCount > 0) 16 else 0), code, 0)
        return true
    }

    private var room = 0
    /** The field whose text the input holds. */
    private var mirrored = 0L
    private var mirroring = false
    private val keyboard = activity.getSystemService(InputMethodManager::class.java)

    private fun keys(kind: Int) = when (kind) {
        1 -> InputType.TYPE_CLASS_NUMBER
        2 -> InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
        3 -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
        4 -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI
        5 -> InputType.TYPE_CLASS_PHONE
        else -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_AUTO_CORRECT
    }

    /** Android's input session. Blood paints the entire field, this one is never seen. */
    private inner class Input : EditText(activity), TextWatcher {
        init {
            alpha = 0f
            background = null
            setPadding(0, 0, 0, 0)
            inputType = keys(0)
            imeOptions = EditorInfo.IME_ACTION_DONE or EditorInfo.IME_FLAG_NO_FULLSCREEN or EditorInfo.IME_FLAG_NO_EXTRACT_UI
            isFocusable = false
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            importantForAutofill = IMPORTANT_FOR_AUTOFILL_NO
            addTextChangedListener(this)
            setOnEditorActionListener { _, _, _ -> send(Key, 0, Enter, 0); true }
        }
        override fun onSelectionChanged(start: Int, end: Int) {
            super.onSelectionChanged(start, end)
            // Runs in the constructor too. After an edit, the text arrives first.
            later?.post { selected() }
        }
        override fun beforeTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
        override fun onTextChanged(s: CharSequence, a: Int, b: Int, c: Int) {}
        override fun afterTextChanged(s: Editable) { if (!mirroring) edited() }
    }
    /** Blood's field is the truth, except for the selection right after Android made an edit. */
    private fun type(kind: Int) {
        val text = fieldText ?: return
        mirroring = true
        val switched = mirrored != field; val now = input.text.toString()
        var (start, end) = selection ?: (text.length to text.length)
        if (kind == Commit && !switched) {
            val tail = now.length - input.selectionEnd
            if (now == text) { start = input.selectionStart; end = input.selectionEnd } else { start = max(0, text.length - tail); end = start }
        }
        if (switched || now != text) { input.setText(text); if (!switched) keyboard.restartInput(input) }
        // Raw: the ordinary way would also drop what doesn't fit the keyboard from Blood's text.
        if (input.inputType != keys(fieldKeyboard)) { input.setRawInputType(keys(fieldKeyboard)); if (input.isFocused) keyboard.restartInput(input) }
        mirrored = field
        nodes.find { it.id == field }?.let { n -> input.x = n.x * scale; input.y = min(n.y, down - 24) * scale; input.hint = n.label }
        if (!input.isFocused) { input.isFocusable = true; input.isFocusableInTouchMode = true; input.requestFocus(); keyboard.restartInput(input) }
        start = start.coerceIn(0, text.length); end = end.coerceIn(0, text.length)
        if (input.selectionStart != min(start, end) || input.selectionEnd != max(start, end)) input.setSelection(min(start, end), max(start, end))
        mirroring = false
        // Someone who put the keyboard away gets it back with a tap in the field.
        if (switched || (kind == Up && covered == 0f)) later.post { if (mirrored != 0L) keyboard.showSoftInput(input, 0) }
    }
    private fun quiet() {
        mirrored = 0
        mirroring = true
        input.text.clear()
        mirroring = false
        keyboard.hideSoftInputFromWindow(windowToken, 0)
        requestFocus()
        input.isFocusable = false
    }
    private fun edited() {
        val text = input.text.toString().replace(Regex("[\r\n]+"), " "); val data = text.toByteArray()
        if (room != 0 && data.size > room) { mirroring = true; input.setText(fieldText ?: ""); input.setSelection(input.length()); mirroring = false; return }
        send(Commit, 0, 0, 0, data)
        selected()
    }
    private fun selected() {
        if (mirroring || busy || mirrored == 0L || mirrored != field || input.text.toString() != fieldText) return
        val a = input.selectionStart; val b = input.selectionEnd
        if (a to b != selection) { selection = a to b; send(Select, 0, a, b) }
    }

    // MARK: Screen readers

    fun describe(nodes: ByteBuffer, text: ByteBuffer) {
        nodes.order(ByteOrder.LITTLE_ENDIAN)
        fun words(at: Int, size: Int): String { if (size <= 0) return ""; val b = ByteArray(size); text.position(at); text.get(b); return String(b) }
        fun read(i: Int): Node {
            val p = i * 64
            return Node(nodes.getLong(p), nodes.getFloat(p + 16), nodes.getFloat(p + 20), nodes.getFloat(p + 24), nodes.getFloat(p + 28), words(nodes.getInt(p + 32), nodes.getInt(p + 36)), words(nodes.getInt(p + 40), nodes.getInt(p + 44)), nodes.get(p + 56).toInt(), nodes.get(p + 57).toInt() and 255)
        }
        val count = nodes.capacity() / 64
        // The focused field comes last and alone, without a size.
        if (count == 1) { val n = read(0); if (n.role == 8 && n.w == 0f && n.h == 0f) { field = n.id; fieldText = n.value; fieldKeyboard = nodes.getShort(58).toInt(); return } }
        // Something that keeps moving, such as a spinner, sends the same list with every frame.
        nodes.rewind(); text.rewind()
        if (nodes == lastNodes && text == lastText) return
        lastNodes = copy(nodes); lastText = copy(text)
        this.nodes = List(count) { read(it) }
        reader.changed()
        later.removeCallbacks(tellWay)
        later.post(tellWay)
    }
    private var lastNodes: ByteBuffer? = null
    private var lastText: ByteBuffer? = null
    private fun copy(b: ByteBuffer): ByteBuffer { val c = ByteBuffer.allocate(b.remaining()); c.put(b.duplicate()); c.flip(); return c }
    private val tellWay = Runnable { wayChanged() }
    fun announce(words: String) { @Suppress("DEPRECATION") reader.announceForAccessibility(words) }
}
