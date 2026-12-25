package blood

import android.app.Activity
import android.content.pm.ActivityInfo
import android.os.Build
import android.provider.Settings
import android.view.View
import android.view.ViewTreeObserver
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import java.util.function.Consumer

class ScreenPlugin : Plugin(), ScreenCalls {
    private var statusInk = ScreenInk.Auto
    private var bottomInk = ScreenInk.Auto
    private var statusHidden = false
    private var bottomHidden = false
    private var keeping: ViewTreeObserver.OnPreDrawListener? = null

    override fun end() {
        activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        activity.window.attributes = activity.window.attributes.apply { screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE }
        statusInk = ScreenInk.Auto
        bottomInk = ScreenInk.Auto
        statusHidden = false
        bottomHidden = false
        bars()
    }
    override suspend fun here(): ScreenEvent {
        val yes = NativeHere.Yes
        fun since(version: Int) = if (Build.VERSION.SDK_INT >= version) yes else NativeHere.NoneHere
        // From Android 16 a large screen, a tablet or an unfolded phone, is turned as it is held whatever an app asks.
        val large = Build.VERSION.SDK_INT >= 36 && activity.resources.configuration.smallestScreenWidthDp >= 600
        return ScreenEvent.Here(ScreenHere(if (large) NativeHere.NoneHere else yes, yes, yes, since(34), since(35), yes, yes))
    }
    override suspend fun lock(turn: ScreenTurn) {
        activity.requestedOrientation = when (turn) {
            ScreenTurn.Portrait -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            ScreenTurn.Landscape -> ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
            // Apple names a side by where the top of the phone went to; Android the other way round.
            ScreenTurn.LandscapeLeft -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
            ScreenTurn.LandscapeRight -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
            ScreenTurn.Any -> ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        }
    }
    override suspend fun brightness(): ScreenEvent {
        val mine = activity.window.attributes.screenBrightness
        val level = if (mine >= 0) mine.toDouble() else Settings.System.getInt(activity.contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128) / 255.0
        return ScreenEvent.Brightness(level.coerceIn(0.0, 1.0))
    }
    // It is this window's own: Android gives the phone's back when the app goes away.
    override suspend fun dim(level: Double) {
        activity.window.attributes = activity.window.attributes.apply { screenBrightness = if (level < 0) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE else level.toFloat() }
    }
    override suspend fun protect(on: Boolean) {
        val secure = WindowManager.LayoutParams.FLAG_SECURE
        if (on) activity.window.addFlags(secure) else activity.window.clearFlags(secure)
    }
    override suspend fun capture(answers: Answers<ScreenEvent>) {
        val stops = mutableListOf<() -> Unit>()
        if (Build.VERSION.SDK_INT >= 34) {
            val shot = Activity.ScreenCaptureCallback { answers.send(ScreenEvent.Screenshot) }
            activity.registerScreenCaptureCallback(activity.mainExecutor, shot)
            stops += { activity.unregisterScreenCaptureCallback(shot) }
        }
        if (Build.VERSION.SDK_INT >= 35) {
            val seen = Consumer<Int> { state -> answers.send(ScreenEvent.Recording(state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE)) }
            val now = activity.windowManager.addScreenRecordingCallback(activity.mainExecutor, seen)
            stops += { activity.windowManager.removeScreenRecordingCallback(seen) }
            seen.accept(now)
        }
        if (stops.isEmpty()) throw Failure("unavailable", "Before Android 14, an app is not told of screenshots.")
        answers.onStop { for (stop in stops) stop() }
    }
    override suspend fun ready() = Splash.ready()
    override suspend fun status(ink: ScreenInk, hidden: Boolean) { statusInk = ink; statusHidden = hidden; bars() }
    override suspend fun bottom(ink: ScreenInk, hidden: Boolean) { bottomInk = ink; bottomHidden = hidden; bars() }

    private fun bars() {
        val window = activity.window
        if (Build.VERSION.SDK_INT >= 30) {
            val control = window.insetsController ?: return
            var hide = 0
            var show = 0
            if (statusHidden) hide = hide or WindowInsets.Type.statusBars() else show = show or WindowInsets.Type.statusBars()
            if (bottomHidden) hide = hide or WindowInsets.Type.navigationBars() else show = show or WindowInsets.Type.navigationBars()
            control.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            if (show != 0) control.show(show)
            if (hide != 0) control.hide(hide)
        } else {
            @Suppress("DEPRECATION")
            var flags = window.decorView.systemUiVisibility and (View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY).inv()
            @Suppress("DEPRECATION")
            if (statusHidden) flags = flags or View.SYSTEM_UI_FLAG_FULLSCREEN
            @Suppress("DEPRECATION")
            if (bottomHidden) flags = flags or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            @Suppress("DEPRECATION")
            if (statusHidden || bottomHidden) flags = flags or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = flags
        }
        keep()
    }

    /**
     * The view sets the icons' color to suit the page, whenever the page changes. While the app chose its own, it is put
     * back before the frame is drawn. Nothing watches once both are left to the page.
     */
    private fun keep() {
        val root = activity.window.decorView
        if (statusInk == ScreenInk.Auto && bottomInk == ScreenInk.Auto) {
            keeping?.let { root.viewTreeObserver.removeOnPreDrawListener(it) }
            keeping = null
            return
        }
        apply()
        if (keeping == null) keeping = ViewTreeObserver.OnPreDrawListener { apply(); true }.also { root.viewTreeObserver.addOnPreDrawListener(it) }
        root.invalidate()
    }
    private fun apply() {
        val window = activity.window
        if (Build.VERSION.SDK_INT >= 30) {
            val control = window.insetsController ?: return
            var mask = 0
            var value = 0
            // "Light" bars are Android's word for dark icons.
            if (statusInk != ScreenInk.Auto) { mask = mask or WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS; if (statusInk == ScreenInk.Dark) value = value or WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS }
            if (bottomInk != ScreenInk.Auto) { mask = mask or WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS; if (bottomInk == ScreenInk.Dark) value = value or WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS }
            if (control.systemBarsAppearance and mask != value) control.setSystemBarsAppearance(value, mask)
        } else {
            @Suppress("DEPRECATION")
            var flags = window.decorView.systemUiVisibility
            @Suppress("DEPRECATION")
            if (statusInk != ScreenInk.Auto) flags = if (statusInk == ScreenInk.Dark) flags or View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR else flags and View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR.inv()
            @Suppress("DEPRECATION")
            if (bottomInk != ScreenInk.Auto) flags = if (bottomInk == ScreenInk.Dark) flags or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR else flags and View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR.inv()
            @Suppress("DEPRECATION")
            if (flags != window.decorView.systemUiVisibility) window.decorView.systemUiVisibility = flags
        }
    }
}
