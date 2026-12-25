package blood

import android.app.Activity
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import android.window.BackEvent
import android.window.OnBackAnimationCallback
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import org.json.JSONObject
import java.io.File

/** The one screen of an app. The app moves between its own pages. */
class BloodActivity : Activity() {
    internal lateinit var view: BloodView
    private var dev: Dev? = null

    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        Start.mark("activity")
        val config = JSONObject(assets.open("app.json").use { String(it.readBytes()) })
        edges()
        Host.letters = Letters(this, config)
        Start.mark("fonts")
        view = BloodView(this, config)
        setContentView(view)
        view.wayChanged = ::back
        view.native.opened = intent?.data?.takeIf { it.scheme != "vein-search" }?.toString()
        view.start(File(applicationInfo.nativeLibraryDir, "libblood.so").path, view.saved())
        // Not when Android brings back an app it had closed: that intent's link was shown long ago.
        if (saved == null && intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) intent?.data?.let { view.link(it.toString()) }
        if (config.optBoolean("dev")) {
            // `vein dev` starts the app with it. Remembered, for when you open the app again by hand.
            val kept = getSharedPreferences("blood.dev", MODE_PRIVATE)
            intent?.getStringExtra("BLOOD_HOT")?.let { kept.edit().putString("BLOOD_HOT", it).apply() }
            dev = Dev(view, kept.getString("BLOOD_HOT", null)?.substringAfter(':')?.takeIf { it.length >= 16 }).apply { start() }
        }
        val unread = Host.letters.unread
        if (unread.isNotEmpty()) view.post { dev?.say("Cannot read the font file ${unread.joinToString()}. Its text is drawn in the system's font.") }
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

    override fun onResume() { super.onResume(); closing = false; view.suspended = false; view.native.active(true); view.redraw() }
    override fun onPause() { view.native.active(false); super.onPause() }
    override fun onStart() { super.onStart(); stopped = false }
    override fun onStop() {
        stopped = true
        if (closing) { closing = false; view.native.views.closed() }
        view.suspended = true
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
        // A hit in the phone's search is a page of the app and no link: `phone` is not told of it.
        intent.data?.takeIf { it.scheme != "vein-search" }?.let { view.native.open(it.toString()) }
        view.native.intent(intent)
        // What a module waited for, such as a sign-in coming back, is no page of the app's.
        if (!intent.hasExtra("blood.answered")) intent.data?.let { view.link(it.toString()) }
    }
    override fun onRequestPermissionsResult(code: Int, names: Array<out String>, results: IntArray) = view.native.permitted(code)
    @Deprecated("The newer way is in a library.") override fun onActivityResult(code: Int, result: Int, data: Intent?) { view.native.returned(code, result, data) }
}
