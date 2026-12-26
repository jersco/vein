package blood

import android.app.Activity
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import android.window.BackEvent
import android.window.OnBackAnimationCallback
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import org.json.JSONObject
import java.io.File

/** The one screen of an app. The app moves between its own pages. */
open class BloodActivity : Activity() {
    /** The app's share screen, a card over another app: see [BloodShareActivity]. */
    protected open val card: Boolean get() = false
    internal lateinit var view: BloodView
    private var dev: Dev? = null

    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        Start.mark("activity")
        val config = JSONObject(assets.open("app.json").use { String(it.readBytes()) })
        if (!card) edges()
        Host.letters = Letters(this, config)
        Start.mark("fonts")
        view = BloodView(this, config)
        setContentView(view)
        if (card) lay()
        val hold = if (card) 0.0 else config.optDouble("launch_hold", 0.0)
        // An app that Android rebuilds has no launch screen to keep.
        if (hold > 0 && saved == null) Splash.hold(view, hold)
        view.wayChanged = ::back
        // Not when Android brings back an app it had closed: that intent's link was shown long ago.
        val link = intent?.data?.takeIf { !card && saved == null && intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0 }
        view.native.opened = link?.takeIf { it.scheme != "vein-search" }?.toString()
        view.start(File(applicationInfo.nativeLibraryDir, "libblood.so").path, view.saved())
        link?.let { view.link(it.toString()) }
        if (!card && config.optBoolean("dev")) dev = Dev(view).apply { start() }
        val unread = Host.letters.unread
        if (unread.isNotEmpty()) view.post { dev?.say("Cannot read the font file ${unread.joinToString()}. Its text is drawn in the system's font.") }
    }
    /** A card at the bottom of the screen, over the app that shares. A touch outside it closes it. */
    private fun lay() {
        window.setGravity(Gravity.BOTTOM)
        window.setLayout(WindowManager.LayoutParams.MATCH_PARENT, (resources.displayMetrics.heightPixels * 0.62).toInt())
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)
        setFinishOnTouchOutside(true)
        // The card reaches the bottom edge, under the system's bar. What is in it stays above that, as in the app.
        if (Build.VERSION.SDK_INT >= 30) window.attributes = window.attributes.apply { fitInsetsTypes = fitInsetsTypes and WindowInsets.Type.navigationBars().inv() }
    }
    @Suppress("DEPRECATION")
    private fun edges() {
        window.attributes = window.attributes.apply { layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES }
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE or WindowManager.LayoutParams.SOFT_INPUT_STATE_UNCHANGED)
        if (Build.VERSION.SDK_INT < 35) { window.statusBarColor = 0; window.navigationBarColor = 0 }
        window.isNavigationBarContrastEnforced = false
        if (Build.VERSION.SDK_INT >= 30) window.setDecorFitsSystemWindows(false)
        else window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LAYOUT_STABLE or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
    }

    // The app hears a back gesture only while it has somewhere to go back to. Without that, Android shows the home screen behind it.
    // What the callback is registered at, or null while it is not. Above the default, it comes before the keyboard.
    private var listening: Int? = null
    private val callback: Any? by lazy {
        if (Build.VERSION.SDK_INT >= 34) object : OnBackAnimationCallback {
            override fun onBackStarted(e: BackEvent) { view.backBegan(e.touchY) }
            override fun onBackProgressed(e: BackEvent) = view.backMoved(e.progress)
            override fun onBackCancelled() = view.backEnded(false)
            override fun onBackInvoked() = view.backEnded(true)
        } else if (Build.VERSION.SDK_INT >= 33) OnBackInvokedCallback { view.backEnded(true) } else null
    }
    private fun back() {
        if (Build.VERSION.SDK_INT < 33) return
        // A list open at the caret closes before the keyboard goes.
        val wants = if (view.listOpen()) OnBackInvokedDispatcher.PRIORITY_OVERLAY
            else if (view.takesBack() || view.way() != null) OnBackInvokedDispatcher.PRIORITY_DEFAULT else null
        if (wants == listening) return
        if (listening != null) onBackInvokedDispatcher.unregisterOnBackInvokedCallback(callback as OnBackInvokedCallback)
        listening = wants
        if (wants != null) onBackInvokedDispatcher.registerOnBackInvokedCallback(wants, callback as OnBackInvokedCallback)
    }
    @Suppress("DEPRECATION") @Deprecated("Android 13 has another way.")
    override fun onBackPressed() { if (view.takesBack() || view.way() != null) view.backEnded(true) else super.onBackPressed() }

    override fun onResume() { super.onResume(); closing = false; view.suspended = false; view.send(Away, Later, 0, 0); view.native.active(true); view.redraw() }
    // After the app has heard that it is left, so that what it changes then is written too.
    override fun onPause() { view.native.active(false); Saved.leave(); super.onPause() }
    override fun onStart() { super.onStart(); stopped = false }
    override fun onStop() {
        stopped = true
        if (closing) { closing = false; view.native.views.closed() }
        // What was in view is gone for `View.on_visible`, while the app still hears of it.
        view.send(Away, 1, 0, 0)
        view.suspended = true
        Saved.flush()
        Host.left()
        super.onStop()
    }
    override fun onUserLeaveHint() { super.onUserLeaveHint(); view.native.views.leave() }
    // A small window that is closed stops the screen, and one that is opened again resumes it. Android does not say
    // which of the two it is, and the order differs between versions.
    private var stopped = false
    private var closing = false
    override fun onPictureInPictureModeChanged(small: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(small, config)
        view.shrink(small)
        if (!small) if (stopped) view.native.views.closed() else closing = true
    }
    override fun onDestroy() { dev?.stop(); view.stop(); super.onDestroy() }
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // A hit in the phone's search is a page of the app and no link: no package is told of it.
        intent.data?.takeIf { it.scheme != "vein-search" }?.let { view.native.open(it.toString()) }
        view.native.intent(intent)
        // What a plugin waited for, such as a sign-in coming back, is no page of the app's.
        if (!intent.hasExtra("blood.answered")) intent.data?.let { view.link(it.toString()) }
    }
    override fun onRequestPermissionsResult(code: Int, names: Array<out String>, results: IntArray) = view.native.permitted(code, results.isNotEmpty())
    @Deprecated("The newer way is in a library.") override fun onActivityResult(code: Int, result: Int, data: Intent?) { view.native.returned(code, result, data) }
}
