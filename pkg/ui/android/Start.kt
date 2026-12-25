package blood

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.view.ViewTreeObserver

/** The launch screen kept up until the app says `screen.ready`, or `seconds` have passed. The window draws nothing
    until then, so what the system showed while the app opened stays. */
internal object Splash {
    private var held = false
    fun hold(view: View, seconds: Double) {
        held = true
        val end = SystemClock.uptimeMillis() + (seconds * 1000).toLong()
        view.viewTreeObserver.addOnPreDrawListener(object : ViewTreeObserver.OnPreDrawListener {
            override fun onPreDraw(): Boolean {
                if (held && SystemClock.uptimeMillis() < end) return false
                held = false
                view.viewTreeObserver.removeOnPreDrawListener(this)
                return true
            }
        })
    }
    /** Two frames on, so that what the app drew last is what comes into view. */
    fun ready() { if (held) Handler(Looper.getMainLooper()).postDelayed({ held = false }, 32) }
}

/** How long a start took, step by step, in milliseconds since the process began. `vein measure` reads it. */
internal object Start {
    private val marks = StringBuilder()
    private var done = false
    fun mark(name: String) {
        if (!done) marks.append(name).append(' ').append(SystemClock.uptimeMillis() - Process.getStartUptimeMillis()).append(' ')
    }
    /** The first frame with the app in it is on its way to the screen. Android is told, and so is the log. */
    fun drawn(activity: Activity) {
        if (done) return
        mark("frame")
        done = true
        Log.i("BloodStart", marks.trim().toString())
        activity.reportFullyDrawn()
    }
}
