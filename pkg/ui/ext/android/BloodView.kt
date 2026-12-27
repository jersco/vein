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
import android.view.accessibility.AccessibilityManager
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

private const val Tick = 1; private const val Resize = 2
private const val Scroll = 6; private const val Key = 7; private const val Commit = 16; private const val Action = 17; private const val KeyUp = 18
private const val Select = 256; private const val Traits = 257; internal const val Answer = 258; internal const val PictureCame = 259; internal const val Later = 0x10000 /* ui.ios.LATER */; private const val Pan = 260
private const val Family = 262 // ui.ios.EV_FAMILY
internal const val Away = 272 // ui.EV_AWAY
private const val Address = 267; private const val AtLink = 4 // ui.EV_ADDRESS, ui.AT_LINK
// Android's back gesture is the system's own, so the host pans with it itself.
private const val PanBegin = 0; private const val PanMove = 1; private const val PanEnd = 2; private const val PanCancel = 3
// Raw touches, which `ui.touch` in Blood makes presses, scrolls and pans of: see there for what the numbers mean. `Held` is Ctrl or Command with a wheel.
private const val RawTouch = 264; private const val Wheel = 265; private const val Notched = 1; private const val Held = 1 shl 27
private const val DownPhase = 0; private const val MovePhase = 1; private const val UpPhase = 2; private const val CancelPhase = 3; private const val HoverPhase = 4
private const val MouseBit = 8; private const val Taken = 16; private const val OtherButton = 32; private const val MiddleButton = 64
// `Moved`: the finger did more than tap.
private const val WantsFrame = 1; private const val WantsKeyboard = 2; private const val Snapshot = 4; private const val Moved = 8
private const val Panning = 32; private const val FeelsTick = 64; private const val FeelsKnock = 128
private const val HasBack = 1 shl 24; private const val BackKey = 63488; private const val TakesDrop = 1 shl 26; private const val HasList = 1 shl 27; private const val FormGone = 1 shl 29
private const val Enter = 13

internal class At(val x: Float, val y: Float)
/** What a screen reader hears about one place on screen. */
internal class Node(val id: Long, val within: Long, val x: Float, val y: Float, val w: Float, val h: Float, val label: String, val value: String, val role: Int, val flags: Int, val opens: Int, val way: Int, val password: Boolean, val turn: Int) {
    /** What can be done with it by name (`View.spoken_action`): nodes of their own, which TalkBack offers in its menu. */
    val offers = ArrayList<Node>()
    fun has(p: At) = p.x >= x && p.x < x + w && p.y >= y && p.y < y + h
    /** How far a control reaches past what is seen, each way across and down: Android asks 48 points of one, and most
     *  are drawn 44. Not what is a point large, which only a swipe finds, nor what an edge has cut short. */
    fun reach(of: Float) = if (role in 7..9 || role >= 12) { if (of >= 24f && of < 48f) (48f - of) / 2 else 0f } else 0f
    fun near(p: At) = p.x >= x - reach(w) && p.x < x + w + reach(w) && p.y >= y - reach(h) && p.y < y + h + reach(h)
}

private fun fixed(x: Float) = (x * 16).roundToInt()

/** Runs a Blood app: what pkg/ui/ext/ios/BloodViewController.m does on Apple devices, with the same events. */
@SuppressLint("ViewConstructor")
internal class BloodView(val activity: Activity, val config: JSONObject) : FrameLayout(activity) {
    // From back to front: Android's own views, what Blood draws, and what screen readers see.
    val views = FrameLayout(activity)
    val surface = SurfaceView(activity)
    private val reader = Reader(this)
    private val input = Input()
    val later = Handler(Looper.getMainLooper())
    val native = Headless.screen(activity).also { it.screen = this }
    var nodes: List<Node> = emptyList()
    /** The text field being typed in, and its text. 0 for none. */
    private var field = 0L
    private var fieldText: String? = null
    /** The focused field as the input nodes tell of it: its keyboard and its Return key. */
    private var fieldAsks: Asked? = null
    private val fill = Fill(this, { scale }) { id, text -> send(Commit, 1 /* ui.ios.FILL */, id.toInt(), (id shr 32).toInt(), text.toByteArray()) }
    var selection: Pair<Int, Int>? = null

    private var handle = 0L
    private var busy = false
    var broken = false; private set
    var suspended = false
    private var shown = false
    /** Whether it is on its way to the first screen, or back to one. Until then it takes no events. */
    val starting get() = !shown && !suspended && !broken
    /** The window is the small one over other apps, with one view filling it. */
    var small = false; private set
    /** Blood's drawing goes while the window is small: it would cover the view, and there is no room to read it. */
    fun shrink(on: Boolean) {
        small = on
        surface.visibility = if (on) View.INVISIBLE else View.VISIBLE
        reader.visibility = surface.visibility
        native.views.shrink(on)
    }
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
        // What a note about the phone's Vulkan is true of: this version of the app on this version of its system.
        val app = activity.packageManager.getPackageInfo(activity.packageName, 0)
        Host.prepare(config.optString("painter"), activity.codeCacheDir.path, "${app.versionName} ${app.longVersionCode} ${Build.FINGERPRINT}", activity.assets)
        setOnDragListener { _, e -> dragged(e) }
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
            // The surface can go before `onStop`: what is in view is gone while the app can still be told.
            override fun surfaceDestroyed(holder: SurfaceHolder) { send(Away, 1, 0, 0); shown = false; Host.surface(null) }
        })
        isFocusable = true
        isFocusableInTouchMode = true
        defaultFocusHighlightEnabled = false
        importantForAutofill = IMPORTANT_FOR_AUTOFILL_YES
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

    override fun onProvideAutofillVirtualStructure(structure: android.view.ViewStructure, flags: Int) = fill.provide(structure)
    override fun autofill(values: android.util.SparseArray<android.view.autofill.AutofillValue>) = fill.filled(values)

    // MARK: Starting

    /** Starts the app from its library. */
    fun start(path: String, saved: ByteArray?) {
        Host.view = this
        // It may be running already, woken with no screen: that one goes on here.
        handle = Headless.app()
        val unseen = handle != 0L
        if (!unseen) {
            val code = Host.fetch(path, activity is BloodShareActivity)
            if (code == 0L) { fail("The app did not load: ${Host.trouble()}"); return }
            Start.mark("code")
            Host.use(code)
            handle = open(saved)
        }
        Start.mark("open")
        native.start(fresh = !unseen)
        Start.mark("plugins")
        requestFocus()
    }
    /** Opens the app from what it saved, or afresh when that stops it. */
    private fun open(saved: ByteArray?): Long {
        val kept = Host.open(saved)
        if (kept != 0L) return kept
        stops(0)
        return Host.open(null).also { if (it == 0L) stops(0) }
    }
    /** Tells whoever listens, when Blood has just stopped. */
    private fun stops(app: Long): String? = Host.trap()?.also { Stops.tell(app, it, config.optBoolean("dev")) }
    fun stop() {
        later.removeCallbacks(due)
        Saved.flush()
        failure?.let(::hideOver)
        native.close()
        if (handle != 0L && !broken) Host.close(handle)
        handle = 0
        if (Host.view === this) Host.view = null
    }
    /** Runs newer code in place of the old. Says what became of the app's state. */
    fun swap(code: Long): String {
        // What waits is written by the code that made it.
        Saved.flush()
        val kept = if (broken || handle == 0L) 0 else Host.swap(handle, code)
        if (kept == 0) {
            val saved = if (broken || handle == 0L) saved() else Host.snapshot(handle)
            if (!broken && handle != 0L) Host.close(handle)
            failure?.let(::hideOver)
            failure = null
            broken = false
            Host.use(code)
            handle = open(saved)
        }
        if (kept != 2) native.start()
        // One picture, the last: what is said before it only says that there is more.
        letGo(Later)
        sendTraits(4)
        redraw()
        return if (kept == 2) "state kept" else if (kept == 1) "data kept, view state reset" else "restarted from saved data"
    }
    fun saved(): ByteArray? = Saved.read(activity)
    private val copy = {
        if (broken || handle == 0L) null else Host.snapshot(handle) ?: run { stops(handle)?.let { fail("Blood stopped: $it") }; null }
    }
    /** Something came while the app cannot draw. See `Headless.wake`. */
    fun wake(id: Long, packet: ByteArray): Int = if (broken || handle == 0L || busy) 0 else Headless.wake(activity, handle, id, packet)

    /** Blood's code stopped in the middle of something, so nothing it holds can be trusted any more. */
    private var failure: View? = null
    fun fail(words: String) {
        if (broken) return
        broken = true
        Log.e("Blood", words)
        // What the app asked to stay awake for is over.
        activity.window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val dark = night
        failure = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(if (dark) Color.BLACK else Color.WHITE)
            val said = if (config.optBoolean("dev")) words else config.optString("stopped")
            // A screen reader says it as the screen comes up.
            accessibilityPaneTitle = said
            addView(TextView(activity).apply { text = said; textSize = 17f; gravity = Gravity.CENTER; setPadding(48, 48, 48, 48); setTextColor(if (dark) Color.WHITE else Color.BLACK) }, LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
            addView(Button(activity).apply { text = config.optString("startAgain"); setOnClickListener { activity.recreate() } }, LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
        }
        showOver(failure!!, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }

    /** Shows one of Android's views over Blood's drawing. That is above the window, so this needs one above it. */
    fun showOver(v: View, at: LayoutParams) {
        val box = android.view.WindowManager.LayoutParams(at.width, at.height, android.view.WindowManager.LayoutParams.TYPE_APPLICATION_PANEL, if (v is TextView || v.importantForAccessibility == IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS) android.view.WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or android.view.WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE else 0, PixelFormat.TRANSLUCENT)
        box.gravity = at.gravity.coerceAtLeast(0)
        box.token = windowToken
        activity.windowManager.addView(v, box)
    }
    fun hideOver(v: View) = activity.windowManager.removeViewImmediate(v)

    // Android's three buttons get the app's ground behind them, nearly solid, so that nothing under them is read through
    // them. What Android would paint there itself is not seen: the surface lies over the window it paints on.
    private var buttonGround: View? = null
    private var buttonsAt = 0 to 0
    private fun nearly(color: Int) = color and 0xFFFFFF or (0xE6 shl 24)
    /** `taps` is what the system takes touches in: the buttons, wherever they are, and nothing under the gesture line. */
    private fun backButtons(taps: Insets) {
        val side = if (taps.left > 0) Gravity.LEFT else if (taps.right > 0) Gravity.RIGHT else Gravity.BOTTOM
        val size = if (side == Gravity.LEFT) taps.left else if (side == Gravity.RIGHT) taps.right else taps.bottom
        if (buttonsAt == side to size) return
        dropButtonGround()
        if (size == 0) return
        val flat = side == Gravity.BOTTOM
        val box = android.view.WindowManager.LayoutParams(if (flat) LayoutParams.MATCH_PARENT else size, if (flat) size else LayoutParams.MATCH_PARENT, android.view.WindowManager.LayoutParams.TYPE_APPLICATION_PANEL,
            android.view.WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or android.view.WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or android.view.WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, PixelFormat.TRANSLUCENT)
        box.gravity = side
        box.token = windowToken
        if (Build.VERSION.SDK_INT >= 30) box.fitInsetsTypes = 0
        val v = View(activity)
        v.setBackgroundColor(nearly(ground))
        v.importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        activity.windowManager.addView(v, box)
        buttonGround = v; buttonsAt = side to size
    }
    private fun dropButtonGround() { buttonGround?.let { hideOver(it) }; buttonGround = null; buttonsAt = 0 to 0 }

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
        Start.mark("window")
        val again = Host.surface(holder.surface)
        Start.mark("gpu")
        shown = true
        Host.resize(w, h, scale)
        if (Build.VERSION.SDK_INT >= 30) {
            // As many frames as the screen can show, not the 60 Android gives a game.
            val most = activity.display?.supportedModes?.maxOfOrNull { it.refreshRate } ?: 60f
            holder.surface.setFrameRate(most, android.view.Surface.FRAME_RATE_COMPATIBILITY_DEFAULT)
        }
        if (again) { native.pictures.reload(); native.views.reload() }
        down = full - covered
        sendTraits(4)
        // Coming back, `onResume` runs before there is a surface to hear it on: what is in view is seen again from here.
        // `Later`: the frame after it says so is the one that draws.
        if (!suspended) send(Away, Later, 0, 0)
        redraw()
        Start.drawn(activity)
        letGo()
        native.flush()
    }

    private val night get() = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
    private val calm get() = Settings.Global.getFloat(activity.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    private val readers = activity.getSystemService(AccessibilityManager::class.java)
    private val exploring = AccessibilityManager.TouchExplorationStateChangeListener { if (shown) sendTraits(0); reader.mark() }
    override fun onAttachedToWindow() { super.onAttachedToWindow(); readers.addTouchExplorationStateChangeListener(exploring) }
    override fun onDetachedFromWindow() { dropButtonGround(); readers.removeTouchExplorationStateChangeListener(exploring); super.onDetachedFromWindow() }
    private var sliding = false
    /** The bars, a camera in the screen, and the keyboard: `keyboard` pixels of it while it slides. */
    @Suppress("DEPRECATION")
    private fun took(insets: WindowInsets, keyboard: Int?) {
        val ime: Int
        if (Build.VERSION.SDK_INT >= 30) {
            bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            ime = keyboard ?: insets.getInsets(WindowInsets.Type.ime()).bottom
            backButtons(insets.getInsets(WindowInsets.Type.tappableElement()))
            if (sliding && keyboard == null) return
        } else {
            val cut = insets.displayCutout
            bars = Insets.of(max(insets.stableInsetLeft, cut?.safeInsetLeft ?: 0), max(insets.stableInsetTop, cut?.safeInsetTop ?: 0), max(insets.stableInsetRight, cut?.safeInsetRight ?: 0), insets.stableInsetBottom)
            ime = if (insets.systemWindowInsetBottom > insets.stableInsetBottom) insets.systemWindowInsetBottom else 0
            backButtons(insets.tappableElementInsets)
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
        tellFamilies()
        tellLocale()
        fun points(px: Int) = (px / scale).roundToInt()
        val bottom = if (covered > 0) 0 else points(bars.bottom) and 0x7FFF
        send(Traits, 64 or (if (dark) 1 else 0) or (if (covered > 0) 2 else 0) or (if (calm) 8 else 0) or (if (readers.isTouchExplorationEnabled) 32 else 0) or more or (points(bars.left) and 0xFF shl 8) or (points(bars.right) and 0xFF shl 16), (resources.configuration.fontScale * 1000).roundToInt(), bottom shl 16 or (points(bars.top) and 0xFFFF))
    }
    // How the owner writes numbers and dates: said once to each handle of Blood's, and again when it changes.
    private var said = ""
    private var saidTo = 0L
    private fun tellLocale() {
        if (saidTo == handle) return
        said = localeLines(context)
        if (send(LocaleLines, Later, 0, 0, said.toByteArray(Charsets.UTF_8))) saidTo = handle
    }
    /** Which font family of app.json has which number, so that `vein.family("Name")` finds its faces. */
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
        saidTo = 0
        if (shown) { sendTraits(0); redraw() }
    }
    override fun onWindowFocusChanged(has: Boolean) {
        super.onWindowFocusChanged(has)
        if (!has) return
        // 24-hour time is set with no word to the app, which hears of it on the way back.
        if (shown && said.isNotEmpty() && said != localeLines(context)) { saidTo = 0; sendTraits(0) }
        native.flush()
    }

    // MARK: Events

    private var stamp = 0L
    private var began = 0L
    private var frameTime = 0L
    /** Sends an event and draws what changed. False when Blood cannot take one now. `at` is a finger's own time, for a
     *  raw touch: other events happen when the frame they lead to is shown. */
    fun send(kind: Int, mods: Int, a: Int, b: Int, data: ByteArray? = null, at: Long = 0): Boolean {
        if (broken || handle == 0L || busy || !shown || (suspended && kind != Answer)) return false
        busy = true
        began = System.nanoTime()
        if (at == 0L) stamp = max(stamp, if (frameTime > 0) frameTime else System.nanoTime())
        field = 0
        fieldText = null
        val answer = Host.event(handle, kind, mods, a, b, if (at == 0L) stamp else at, calm, data)
        busy = false
        stops(handle)?.let { fail("Blood stopped: $it"); return false }
        timed?.invoke((System.nanoTime() - began) / 1e6, Host.drawing(), kind)
        // Above what is asked: how long until the next timer. While nothing moves it is waited for without frames.
        val wants = answer.toInt(); val wait = answer ushr 32
        later.removeCallbacks(due)
        if (wants and WantsFrame != 0) wake() else if (wait > 0) later.postDelayed(due, wait)
        if ((wants xor asked) and (HasBack or HasList) != 0) { later.removeCallbacks(tellWay); later.post(tellWay) }
        asked = wants
        if (finger) {
            if (wants and FeelsKnock != 0) performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            else if (wants and FeelsTick != 0) performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        if (wants and Snapshot != 0) Saved.changed(activity, copy)
        room = wants ushr 8 and 0xFFFF
        fill.settle(gone = wants and FormGone != 0)
        if (wants and WantsKeyboard != 0) type(kind, tapped = kind == RawTouch && mods and 7 == UpPhase && wants and Moved == 0) else if (mirrored != 0L) quiet()
        if (Host.presented()) {
            val color = Host.ground()
            if (color != ground) { ground = color; barsOver(color) }
            if (Host.lost()) later.post { native.pictures.reload(); native.views.reload(); redraw() }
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
        buttonGround?.setBackgroundColor(nearly(color))
        if (Build.VERSION.SDK_INT >= 30) {
            val both = android.view.WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or android.view.WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
            window.insetsController?.setSystemBarsAppearance(if (light) both else 0, both)
        } else {
            val both = SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR; val now = window.decorView.systemUiVisibility
            window.decorView.systemUiVisibility = if (light) now or both else now and both.inv()
        }
    }
    private var waiting = false
    private val frame = Choreographer.FrameCallback { time ->
        waiting = false
        frameTime = time
        val start = System.nanoTime()
        showFresh()
        tock()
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
    fun redraw() { send(Resize, 0, fixed(across), fixed(down)); tellLink() }
    // A link from outside, for `vein.addresses`. It waits for a screen: a cold start has none yet.
    private var linked: ByteArray? = null
    fun link(url: String) { linked = url.toByteArray(); tellLink() }
    private fun tellLink() { if (linked?.let { send(Address, 0, 0, AtLink, it) } == true) linked = null }
    private val due = Runnable { wake() }

    private fun tock() { send(Tick, 0, fixed(across), fixed(down)) }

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
    // Where they are and when, and no more: what that means is decided in Blood (`ui.touch`).

    private var finger = false; private var mouse = false; private var asked = 0
    /** Whether what was last said to be held over the app would be taken (`BloodDrop.kt`). */
    internal val takesDrop get() = asked and TakesDrop != 0
    private var origin = At(0f, 0f); private var previous = At(0f, 0f)
    private fun place(e: MotionEvent, i: Int) = At(e.getX(i) / scale, e.getY(i) / scale)
    private var keys = 0 // held, where `ui.touch.KEYS` puts them
    private fun touched(phase: Int, number: Int, p: At, at: Long) { send(RawTouch, phase or (if (mouse) MouseBit else 0) or (number shl 8) or keys, fixed(p.x), fixed(p.y), null, at) }
    /** Takes the finger away, and stops a page that is still gliding. */
    private fun letGo(more: Int = 0) { touched(CancelPhase or more, 0, previous, System.nanoTime()); finger = false }

    /** A native view scrolls the page: a reader, or a field that must be seen. */
    fun scrollAt(p: At, by: Float) { send(Scroll, max(0, p.x.toInt()) shl 16 or (max(0, p.y.toInt()) and 0xFFFF), 0, fixed(by)) }

    /** `application.drag_hides_keyboard`: a finger dragged down into the keyboard puts it away. */
    var dragHidesKeyboard = false
    private var draggedAt = 0f

    /** Touches on Android's own views, where Blood leaves holes for them. */
    private var theirs = false; private var passing = false
    override fun dispatchTouchEvent(e: MotionEvent): Boolean {
        if (broken) return super.dispatchTouchEvent(e)
        val held = { bit: Int, at: Int -> if (e.metaState and bit != 0) 1 shl at else 0 }
        keys = held(KeyEvent.META_CTRL_ON or KeyEvent.META_META_ON, 20) or held(KeyEvent.META_SHIFT_ON, 21) or held(KeyEvent.META_ALT_ON, 22)
        if (e.actionMasked == MotionEvent.ACTION_DOWN) {
            val p = place(e, 0)
            theirs = native.views.covers(p)
            passing = false
            origin = p; previous = p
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
                when (e.actionMasked) {
                    MotionEvent.ACTION_MOVE -> touched(MovePhase, 0, p, e.nanos)
                    MotionEvent.ACTION_UP -> touched(UpPhase, 0, p, e.nanos)
                    MotionEvent.ACTION_CANCEL -> touched(CancelPhase, 0, p, e.nanos)
                }
                return true
            }
            if (e.actionMasked == MotionEvent.ACTION_MOVE && abs(p.y - origin.y) > 7 && abs(p.y - origin.y) > abs(p.x - origin.x) && native.views.passes(origin, p.y > origin.y)) {
                passing = true
                super.dispatchTouchEvent(MotionEvent.obtain(e).apply { action = MotionEvent.ACTION_CANCEL })
                // The page takes the finger over: it scrolls from where it is, and presses nothing.
                mouse = false
                send(RawTouch, DownPhase or Taken, fixed(origin.x), fixed(origin.y), null, e.downTime * 1_000_000)
                touched(MovePhase, 0, p, e.nanos)
                return true
            }
            return super.dispatchTouchEvent(e)
        }
        // The first finger is number 0, and every finger down is passed on with its own.
        val number = e.getPointerId(e.actionIndex)
        val at = e.nanos
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                // Taking the focus from a native text view would close its keyboard.
                if (mirrored == 0L && !isFocused && !native.views.typing()) requestFocus()
                finger = true
                mouse = e.getToolType(0) == MotionEvent.TOOL_TYPE_MOUSE
                // The right button asks for what holding shows, and the middle one only drags.
                val other = if (!mouse) 0 else if (e.buttonState and MotionEvent.BUTTON_SECONDARY != 0) OtherButton else if (e.buttonState and MotionEvent.BUTTON_TERTIARY != 0) MiddleButton else 0
                touched(DownPhase or other, number, place(e, 0), at)
            }
            MotionEvent.ACTION_POINTER_DOWN -> touched(DownPhase, number, place(e, e.actionIndex), at)
            // Every place since the last one, each with its time.
            MotionEvent.ACTION_MOVE -> for (i in 0 until e.pointerCount) {
                for (h in 0 until e.historySize) touched(MovePhase, e.getPointerId(i), At(e.getHistoricalX(i, h) / scale, e.getHistoricalY(i, h) / scale), e.historicalNanos(h))
                touched(MovePhase, e.getPointerId(i), place(e, i), at)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> {
                val end = place(e, e.actionIndex)
                // A tap beside a native text view closes its keyboard, unless it is on something to press: a button keeps it. So does a drag.
                val beside = mirrored == 0L && native.views.typing() && !pressable(end)
                touched(UpPhase, number, end, at)
                if (e.actionMasked == MotionEvent.ACTION_UP) finger = false
                if (beside && asked and Moved == 0) { requestFocus(); keyboard.hideSoftInputFromWindow(windowToken, 0) }
            }
            MotionEvent.ACTION_CANCEL -> { for (i in 0 until e.pointerCount) touched(CancelPhase, e.getPointerId(i), place(e, i), at); finger = false }
        }
        return true
    }
    // Not called eventTimeNanos: Android 14's own of that name would win, unchecked, and an older phone doesn't have it.
    private val MotionEvent.nanos get() = if (Build.VERSION.SDK_INT >= 34) getEventTimeNanos() else eventTime * 1_000_000
    // Whole milliseconds, before Android 14, are a poor clock for places a few milliseconds apart.
    private fun MotionEvent.historicalNanos(h: Int) = if (Build.VERSION.SDK_INT >= 34) getHistoricalEventTimeNanos(h) else getHistoricalEventTime(h) * 1_000_000
    /** Whether something to press is there, by what a screen reader is told: a button, a field or a switch. */
    private fun pressable(p: At) = nodes.any { it.role in 7..9 && p.x >= it.x && p.x < it.x + it.w && p.y >= it.y && p.y < it.y + it.h }
    override fun onGenericMotionEvent(e: MotionEvent): Boolean {
        if (!e.isFromSource(InputDevice.SOURCE_CLASS_POINTER)) return super.onGenericMotionEvent(e)
        when (e.actionMasked) {
            MotionEvent.ACTION_HOVER_MOVE -> if (!finger) { mouse = true; val p = place(e, 0); previous = p; touched(HoverPhase, 0, p, e.nanos) }
            // The mouse left the window. One that is about to press says so too, and the press that follows takes it back.
            MotionEvent.ACTION_HOVER_EXIT -> if (!finger) touched(HoverPhase, 0, At(-1f, -1f), e.nanos)
            MotionEvent.ACTION_SCROLL -> {
                val p = place(e, 0); val turn = e.getAxisValue(MotionEvent.AXIS_VSCROLL); val side = e.getAxisValue(MotionEvent.AXIS_HSCROLL); val notches = Math.round(Math.max(Math.abs(turn), Math.abs(side))).coerceAtLeast(1)
                val held = if (e.metaState and (KeyEvent.META_CTRL_ON or KeyEvent.META_META_ON) != 0) Held else 0; val mods = (Notched shl 28) or held or (p.x.toInt().coerceIn(0, 0x1FFF) shl 14) or p.y.toInt().coerceIn(0, 0x3FFF)
                repeat(notches) { send(Wheel, mods, fixed(-side * 64 / notches), fixed(turn * 64 / notches), null, e.nanos) } // Several in one event are each said, as on a desktop.
            }
            else -> return super.onGenericMotionEvent(e)
        }
        return true
    }

    // MARK: The way back

    /** What Android's back gesture means here (`View.way_out`): what closes something on top, or a page's way back. Null leaves the app. */
    fun way(): Node? {
        val all = nodes.flatMap { listOf(it) + it.offers }.filter { it.role == 7 || it.role == 14 }
        return all.lastOrNull { it.way == 1 } ?: all.lastOrNull { it.way == 2 && it.flags and 8 == 0 }
    }
    var wayChanged: () -> Unit = {}
    /** Whether the way back is a step of the app's own now (`View.on_back`), before anything is closed or left. */
    fun takesBack() = asked and (HasBack or HasList) != 0
    /** A list is open at the caret: a way back is its own, ahead of the keyboard's. */
    fun listOpen() = asked and HasList != 0
    private var backing = false
    /** Tells Blood that the finger may be panning, and whether something wants that. */
    private fun pan(phase: Int, p: At): Boolean {
        fun clamp(v: Float) = v.toInt().coerceIn(0, 0x3FFF)
        send(Pan, phase shl 28 or (clamp(origin.x) shl 14) or clamp(origin.y), fixed(p.x), fixed(p.y))
        return asked and Panning != 0
    }
    /** The page follows the finger from the edge, as with Blood's own gesture. False when there is no page to move. */
    fun backBegan(y: Float): Boolean {
        if (finger || takesBack() || way()?.way != 2) return false
        origin = At(1f, (y / scale).coerceIn(1f, full - 1))
        backing = pan(PanBegin, At(12f, origin.y))
        return backing
    }
    fun backMoved(part: Float) { if (backing) { previous = At(12 + part * across * 0.6f, origin.y); pan(PanMove, previous) } }
    fun backEnded(gone: Boolean) {
        if (backing) {
            backing = false
            if (gone) { pan(PanMove, At(across * 0.7f, origin.y)); pan(PanEnd, At(across * 0.7f, origin.y)) } else pan(PanCancel, previous)
            // Nothing is left highlighted.
            mouse = false
            touched(HoverPhase, 0, At(-1f, -1f), System.nanoTime())
        } else if (gone) { if (takesBack()) send(Key, 0, BackKey, 0) else way()?.let(::press) }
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
            // Numbered as on a Mac. The Menu key is sent as Shift+F10, which asks for the same.
            in KeyEvent.KEYCODE_F1..KeyEvent.KEYCODE_F12 -> 0xF704 + (e.keyCode - KeyEvent.KEYCODE_F1); KeyEvent.KEYCODE_MENU -> 0xF70D
            else -> if (e.isPrintingKey || e.keyCode == KeyEvent.KEYCODE_SPACE) e.keyCharacterMap.get(e.keyCode, 0) else 0
        }
        // While typing, letters, arrows and shortcuts belong to the text.
        if (code == 0 || code > 0xFFFF || (typing && code !in intArrayOf(9, Enter, 27, 0xF72C, 0xF72D))) return super.dispatchKeyEvent(e)
        if (e.action == KeyEvent.ACTION_DOWN) send(Key, (if (e.isCtrlPressed || e.isMetaPressed) 1 else 0) or (if (e.isShiftPressed || e.keyCode == KeyEvent.KEYCODE_MENU) 2 else 0) or (if (e.isAltPressed) 4 else 0) or (if (e.repeatCount > 0) 16 else 0), code, 0)
        else if (e.action == KeyEvent.ACTION_UP) send(KeyUp, 0, code, 0)
        return true
    }

    private var room = 0
    /** The field whose text the input holds. */
    private var mirrored = 0L
    private var mirroring = false
    private val keyboard = activity.getSystemService(InputMethodManager::class.java)

    /** Android's input session. Blood paints the entire field, this one is never seen. */
    private inner class Input : EditText(activity), TextWatcher {
        init {
            alpha = 0f
            background = null
            setPadding(0, 0, 0, 0)
            inputType = InputType.TYPE_CLASS_TEXT
            imeOptions = EditorInfo.IME_ACTION_DONE or EditorInfo.IME_FLAG_NO_FULLSCREEN or EditorInfo.IME_FLAG_NO_EXTRACT_UI
            isFocusable = false
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            importantForAutofill = IMPORTANT_FOR_AUTOFILL_NO
            addTextChangedListener(this)
            // A key of the screen's keyboard is never held, so it comes up at once.
            setOnEditorActionListener { _, _, e -> if (e == null || e.repeatCount == 0) { send(Key, 0, Enter, 0); send(KeyUp, 0, Enter, 0) }; true }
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
    private fun type(kind: Int, tapped: Boolean) {
        val text = fieldText ?: return
        mirroring = true
        val switched = mirrored != field; val now = input.text.toString()
        var (start, end) = selection ?: (text.length to text.length)
        if (kind == Commit && !switched) {
            val tail = now.length - input.selectionEnd
            if (now == text) { start = input.selectionStart; end = input.selectionEnd } else { start = max(0, text.length - tail); end = start }
        }
        if (switched || now != text) { input.setText(text); if (!switched) keyboard.restartInput(input) }
        fieldAsks?.let { asks ->
            // Raw: the ordinary way would also drop what doesn't fit the keyboard from Blood's text.
            val options = asks.action or EditorInfo.IME_FLAG_NO_FULLSCREEN or EditorInfo.IME_FLAG_NO_EXTRACT_UI or (if (asks.secret || asks.content == 17) EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING else 0)
            if (input.inputType != asks.input || input.imeOptions != options) { input.setRawInputType(asks.input); input.imeOptions = options; if (input.isFocused) keyboard.restartInput(input) }
        }
        mirrored = field
        nodes.find { it.id == field }?.let { n -> input.x = n.x * scale; input.y = min(n.y, down - 24) * scale; input.hint = n.label }
        if (!input.isFocused) { input.isFocusable = true; input.isFocusableInTouchMode = true; input.requestFocus(); keyboard.restartInput(input) }
        start = start.coerceIn(0, text.length); end = end.coerceIn(0, text.length)
        if (input.selectionStart != min(start, end) || input.selectionEnd != max(start, end)) input.setSelection(min(start, end), max(start, end))
        mirroring = false
        // Someone who put the keyboard away gets it back with a tap in the field.
        if (switched || (tapped && covered == 0f)) later.post { if (mirrored != 0L) keyboard.showSoftInput(input, 0) }
    }
    private fun quiet() {
        fill.left()
        mirrored = 0
        mirroring = true
        input.text.clear()
        mirroring = false
        // A tap that went from Blood's field to a native text view: the keyboard and the focus are that view's now.
        val on = activity.currentFocus
        if (on == null || on === input || !on.onCheckIsTextEditor()) {
            keyboard.hideSoftInputFromWindow(windowToken, 0)
            requestFocus()
        }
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
            return Node(nodes.getLong(p), nodes.getLong(p + 8), nodes.getFloat(p + 16), nodes.getFloat(p + 20), nodes.getFloat(p + 24), nodes.getFloat(p + 28), words(nodes.getInt(p + 32), nodes.getInt(p + 36)), words(nodes.getInt(p + 40), nodes.getInt(p + 44)), nodes.get(p + 56).toInt(), nodes.get(p + 57).toInt() and 255, nodes.getShort(p + 58).toInt() and 3, nodes.getInt(p + 60), nodes.getShort(p + 58).toInt() and 4 != 0, nodes.getShort(p + 58).toInt() shr 8 and 255)
        }
        val count = nodes.capacity() / 64
        // After the tree come the inputs: the focused field's and its form's.
        if (count > 0 && nodes.getInt(60) == -1 /* ui.ios.EDITOR */) {
            val asked = List(count) { val n = read(it); Asked(n.id, n.x, n.y, n.w, n.h, n.label, n.value, nodes.getShort(it * 64 + 58).toInt() and 0xFFFF) }
            asked.firstOrNull { it.focused }?.let { field = it.id; fieldText = it.value; fieldAsks = it }
            fill.tell(asked)
            return
        }
        // Something that keeps moving, such as a spinner, sends the same list with every frame.
        nodes.rewind(); text.rewind()
        if (nodes == lastNodes && text == lastText) return
        lastNodes = copy(nodes); lastText = copy(text)
        val told = ArrayList<Node>(count)
        for (i in 0 until count) {
            val n = read(i)
            // An action follows what offers it.
            if (n.role == 14 /* UI_A11Y_ROLE_ACTION */) told.lastOrNull()?.takeIf { it.id == n.within }?.offers?.add(n) else told.add(n)
        }
        this.nodes = told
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
