package blood

import android.app.Activity
import android.os.Process
import android.os.SystemClock
import android.util.Log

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
