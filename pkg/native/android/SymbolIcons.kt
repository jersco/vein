package blood

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.drawable.Icon
import kotlin.math.max

/** A symbol as an icon that Android tints itself, for what it draws: a notification's small icon, a tile's. */
internal fun Symbols.icon(name: String, side: Int): Icon? {
    val found = find(name, 2) ?: return null
    val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val view = found.view
    val k = side / max(view[2], view[3])
    val at = Matrix()
    at.setScale(k, k)
    at.postTranslate((side - view[2] * k) / 2 - view[0] * k, (side - view[3] * k) / 2 - view[1] * k)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = -1 }
    found.fill?.let { canvas.drawPath(Path().apply { addPath(it, at); fillType = if (found.evenodd) Path.FillType.EVEN_ODD else Path.FillType.WINDING }, paint) }
    found.line?.let {
        paint.style = Paint.Style.STROKE; paint.strokeWidth = found.width * k; paint.strokeCap = Paint.Cap.ROUND; paint.strokeJoin = Paint.Join.ROUND
        canvas.drawPath(Path().apply { addPath(it, at) }, paint)
    }
    return Icon.createWithBitmap(bitmap)
}
