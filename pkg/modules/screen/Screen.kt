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

class ScreenModule : Module() {
    private var statusInk = 0
    private var bottomInk = 0
    private var statusHidden = false
    private var bottomHidden = false
    private var keeping: ViewTreeObserver.OnPreDrawListener? = null

    override fun setup() {
        on("here") { call ->
            call.reply("can") { for (x in booleanArrayOf(true, true, true, Build.VERSION.SDK_INT >= 34, Build.VERSION.SDK_INT >= 35, true, true)) flag(x) }
        }
        on("lock") { call ->
            activity.requestedOrientation = when (call.args.int()) {
                1 -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                2 -> ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                // Apple names a side by where the top of the phone went to; Android the other way round.
                3 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
                4 -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                else -> ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
            }
        }
        on("brightness") { call ->
            val mine = activity.window.attributes.screenBrightness
            val level = if (mine >= 0) mine.toDouble() else Settings.System.getInt(activity.contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128) / 255.0
            call.reply("brightness") { num(level.coerceIn(0.0, 1.0)) }
        }
        on("dim") { call ->
            val level = call.args.num().toFloat()
            // It is this window's own: Android gives the phone's back when the app goes away.
            activity.window.attributes = activity.window.attributes.apply { screenBrightness = if (level < 0) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE else level }
        }
        on("protect") { call ->
            val secure = WindowManager.LayoutParams.FLAG_SECURE
            if (call.args.flag()) activity.window.addFlags(secure) else activity.window.clearFlags(secure)
        }
        on("capture") { call ->
            val stops = mutableListOf<() -> Unit>()
            if (Build.VERSION.SDK_INT >= 34) {
                val shot = Activity.ScreenCaptureCallback { call.reply("screenshot") }
                activity.registerScreenCaptureCallback(activity.mainExecutor, shot)
                stops += { activity.unregisterScreenCaptureCallback(shot) }
            }
            if (Build.VERSION.SDK_INT >= 35) {
                val seen = Consumer<Int> { state -> call.reply("recording") { flag(state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE) } }
                val now = activity.windowManager.addScreenRecordingCallback(activity.mainExecutor, seen)
                stops += { activity.windowManager.removeScreenRecordingCallback(seen) }
                seen.accept(now)
            }
            if (stops.isEmpty()) throw Failure("unavailable", "Before Android 14, an app is not told of screenshots.")
            call.onStop = { for (stop in stops) stop() }
        }
        on("status") { call -> statusInk = call.args.int(); statusHidden = call.args.flag(); bars() }
        on("bottom") { call -> bottomInk = call.args.int(); bottomHidden = call.args.flag(); bars() }
    }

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
        if (statusInk == 0 && bottomInk == 0) {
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
            if (statusInk != 0) { mask = mask or WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS; if (statusInk == 2) value = value or WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS }
            if (bottomInk != 0) { mask = mask or WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS; if (bottomInk == 2) value = value or WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS }
            if (control.systemBarsAppearance and mask != value) control.setSystemBarsAppearance(value, mask)
        } else {
            @Suppress("DEPRECATION")
            var flags = window.decorView.systemUiVisibility
            @Suppress("DEPRECATION")
            if (statusInk != 0) flags = if (statusInk == 2) flags or View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR else flags and View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR.inv()
            @Suppress("DEPRECATION")
            if (bottomInk != 0) flags = if (bottomInk == 2) flags or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR else flags and View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR.inv()
            @Suppress("DEPRECATION")
            if (flags != window.decorView.systemUiVisibility) window.decorView.systemUiVisibility = flags
        }
    }
}
