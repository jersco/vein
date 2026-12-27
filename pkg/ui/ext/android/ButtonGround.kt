// Android's three buttons get the app's ground behind them, nearly solid, so that nothing under them is read through
// them. What Android would paint there itself is not seen: the surface lies over the window it paints on. While the page
// is dimmed the ground is dimmed with it, or has the color of the sheet that stands there, in that sheet's own shape if
// it stands off the edges: `Host.behind`.
package blood

import android.app.Activity
import android.graphics.Canvas
import android.graphics.Insets
import android.graphics.Paint
import android.graphics.PixelFormat
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.WindowManager

/** A window of its own over the strip the buttons lie on, which belongs to `over`'s. */
internal class ButtonGround(private val activity: Activity, private val over: View) {
    private var strip: View? = null
    private var lies = 0 to 0
    private val asked = IntArray(7)
    private val shown = intArrayOf(-1, -1, 0, 0, 0, 0, 0)  // as `Host.behind` fills it: white before the first frame

    /** Takes what the last frame has behind the buttons. */
    fun paint() {
        Host.behind(asked)
        if (asked.contentEquals(shown)) return
        asked.copyInto(shown)
        strip?.invalidate()
    }

    private class Ground(activity: Activity, private val of: IntArray) : View(activity) {
        private val brush = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun onDraw(canvas: Canvas) {
            if (of[1] == -1) { canvas.drawColor(of[0] or (0xFF shl 24)); return }
            // Beside a sheet that stands off the edges what is drawn is left as it is, the sheet's shadow with it: no
            // button is there. Under and over it the ground, so that no words are read around it.
            brush.color = of[0] or (0xFF shl 24)
            canvas.drawRect(of[2].toFloat(), 0f, of[4].toFloat(), height.toFloat(), brush)
            brush.color = of[1] or (0xFF shl 24)
            canvas.drawRoundRect(of[2].toFloat(), of[3].toFloat(), of[4].toFloat(), of[5].toFloat(), of[6].toFloat(), of[6].toFloat(), brush)
        }
    }

    /** `taps` is what the system takes touches in: the buttons, wherever they are, and nothing under the gesture line. */
    fun follow(taps: Insets) {
        val side = if (taps.left > 0) Gravity.LEFT else if (taps.right > 0) Gravity.RIGHT else Gravity.BOTTOM
        val size = if (side == Gravity.LEFT) taps.left else if (side == Gravity.RIGHT) taps.right else taps.bottom
        if (lies == side to size) return
        drop()
        Host.buttons(if (side == Gravity.LEFT) 1 else if (side == Gravity.RIGHT) 2 else 0, size)
        if (size == 0) return
        val flat = side == Gravity.BOTTOM
        val all = WindowManager.LayoutParams.MATCH_PARENT
        val box = WindowManager.LayoutParams(if (flat) all else size, if (flat) size else all, WindowManager.LayoutParams.TYPE_APPLICATION_PANEL,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, PixelFormat.TRANSLUCENT)
        box.gravity = side
        box.token = over.windowToken
        if (Build.VERSION.SDK_INT >= 30) box.fitInsetsTypes = 0
        val v = Ground(activity, shown)
        v.alpha = 0xE6 / 255f  // of the two colors together
        v.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        activity.windowManager.addView(v, box)
        strip = v; lies = side to size
    }

    fun drop() {
        strip?.let { activity.windowManager.removeViewImmediate(it) }
        strip = null; lies = 0 to 0
    }
}
