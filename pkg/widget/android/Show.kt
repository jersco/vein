package blood.widget

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.os.SystemClock
import android.text.SpannableString
import android.text.style.StyleSpan
import android.text.style.TypefaceSpan
import android.util.TypedValue
import android.view.Gravity
import android.widget.RemoteViews
import blood.Symbols
import blood.WidgetStore
import kotlin.math.max
import kotlin.math.min

/** Which way a stack is, and so which way its children take the room that is left. */
private const val COL = 0
private const val ROW = 1
private const val HELD = 2

/**
 * Whether a clock has been drawn counting down to `moment`: still ahead, or passed since. Passed and never counted down
 * to, a clock counts up from it. Moments are kept a week.
 */
internal fun countedDown(c: Context, moment: Double): Boolean {
    val kept = c.getSharedPreferences("blood.clocks", Context.MODE_PRIVATE)
    val now = System.currentTimeMillis() / 1000.0
    if (moment <= now) return kept.contains("$moment")
    if (!kept.contains("$moment")) {
        val edit = kept.edit().putBoolean("$moment", true)
        kept.all.keys.filter { (it.toDoubleOrNull() ?: 0.0) < now - 7 * 86400 }.forEach { edit.remove(it) }
        edit.apply()
    }
    return true
}

/** A room in dp, as near as can be told without measuring: bitmaps are drawn for it. */
private class Room(val w: Float, val h: Float)

/**
 * Shows the tree as `RemoteViews`, the only kind of view a launcher lets an app put on the Home Screen. The layouts it
 * is made of are written by `cli/widgets_android.blood`: one for each way a piece can take room, because a launcher
 * before Android 12 cannot be told that afterwards.
 */
internal class Show(private val context: Context, private val tap: (String) -> android.app.PendingIntent, private val open: (String) -> android.app.PendingIntent) {
    private val density = context.resources.displayMetrics.density
    private val dark = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
    private val symbols by lazy { Symbols(context) }

    private fun view(name: String) = RemoteViews(context.packageName, id("layout", name))
    private fun id(kind: String, name: String) = context.resources.getIdentifier(name, kind, context.packageName)
    private val node by lazy { id("id", "blood_node") }
    private val box by lazy { id("id", "blood_box") }
    private val back by lazy { id("id", "blood_bg") }
    private fun px(dp: Float) = (dp * density + 0.5f).toInt()

    fun widget(tree: Tree, width: Float, height: Float, padding: Float, fallback: String): RemoteViews {
        val root = view("blood_root")
        val content = id("id", "blood_content")
        root.removeAllViews(content)
        root.setViewPadding(content, px(padding), px(padding), px(padding), px(padding))
        tree.background?.let { (top, bottom) ->
            root.setImageViewBitmap(id("id", "blood_bg_light"), gradient(top.light, bottom.light, width, height))
            root.setImageViewBitmap(id("id", "blood_bg_dark"), gradient(top.dark, bottom.dark, width, height))
        }
        val room = Room(max(1f, width - 2 * padding), max(1f, height - 2 * padding))
        if (tree.nodes.isEmpty()) root.addView(content, text(fallback, Font(14f, 0, 0, Ink(0xFF1C1C1E.toInt(), -1), 2)))
        else children(root, content, tree.nodes, COL, 0f, 1, room)
        root.setOnClickPendingIntent(android.R.id.background, open(tree.opens ?: ""))
        return root
    }

    private fun growsWide(n: Node, parent: Int): Boolean = when (n) {
        is Node.Spacer -> parent == ROW
        is Node.Ring, is Node.Chart, is Node.Bar -> true
        is Node.Group -> n.stack.fill || n.inside.any { growsWide(it, if (n.kind == Node.ROW) ROW else if (n.kind == Node.COLUMN) COL else HELD) }
        is Node.Button -> n.inside.any { growsWide(it, COL) }
        is Node.Link -> n.inside.any { growsWide(it, COL) }
        else -> false
    }
    private fun growsTall(n: Node, parent: Int): Boolean = when (n) {
        is Node.Spacer -> parent == COL
        is Node.Ring, is Node.Chart -> true
        is Node.Group -> n.inside.any { growsTall(it, if (n.kind == Node.ROW) ROW else if (n.kind == Node.COLUMN) COL else HELD) }
        is Node.Button -> n.inside.any { growsTall(it, COL) }
        is Node.Link -> n.inside.any { growsTall(it, COL) }
        else -> false
    }
    /** `wm`, `gw` and so on: how wide and how tall, each as large as what is in it, as its parent, or what is left. */
    private fun sizes(n: Node, parent: Int): String {
        val w = if (!growsWide(n, parent)) "w" else if (parent == ROW) "g" else "m"
        val h = if (!growsTall(n, parent)) "w" else if (parent == COL) "g" else "m"
        return w + h
    }
    /** How tall a piece is when it does not grow, to share what is left between those that do. */
    private fun tall(n: Node): Float = when (n) {
        is Node.Text -> n.font.size * 1.35f
        is Node.Clock -> n.font.size * 1.35f
        is Node.Symbol -> n.size * 1.25f
        is Node.Bar -> n.height
        is Node.Line -> 1f
        is Node.Ring, is Node.Chart, is Node.Spacer, is Node.Control -> 0f
        is Node.Picture -> 40f
        is Node.Button -> n.inside.sumOf { tall(it).toDouble() }.toFloat()
        is Node.Link -> n.inside.sumOf { tall(it).toDouble() }.toFloat()
        is Node.Group -> 2 * n.stack.pad + if (n.kind == Node.COLUMN) n.inside.sumOf { tall(it).toDouble() }.toFloat() + n.stack.gap * max(0, n.inside.size - 1) else n.inside.maxOfOrNull { tall(it) } ?: 0f
    }

    private fun children(into: RemoteViews, at: Int, all: List<Node>, axis: Int, gap: Float, align: Int, room: Room) {
        val left = if (axis == COL) max(16f, room.h - all.sumOf { tall(it).toDouble() }.toFloat() - gap * max(0, all.size - 1)) else room.h
        val share = max(1, all.count { growsWide(it, ROW) })
        all.forEachIndexed { i, child ->
            if (i > 0 && gap > 0 && axis != HELD) into.addView(at, view("blood_gap").also { g -> g.setViewPadding(node, if (axis == ROW) px(gap) else 0, if (axis == COL) px(gap) else 0, 0, 0) })
            val own = if (axis == ROW) Room(room.w / share, left) else Room(room.w, if (growsTall(child, axis)) left else room.h)
            val made = piece(child, axis, own, align) ?: return@forEachIndexed
            if (axis == HELD) {
                val holder = view("blood_holder")
                holder.setInt(node, "setGravity", gravity(align, both = true))
                holder.addView(node, made)
                into.addView(at, holder)
            } else into.addView(at, made)
        }
    }

    private fun gravity(align: Int, both: Boolean, axis: Int = COL): Int = when {
        both -> when (align) { 0 -> Gravity.TOP or Gravity.START; 2 -> Gravity.BOTTOM or Gravity.END; else -> Gravity.CENTER }
        axis == COL -> Gravity.CENTER_VERTICAL or when (align) { 0 -> Gravity.START; 2 -> Gravity.END; else -> Gravity.CENTER_HORIZONTAL }
        else -> Gravity.START or when (align) { 0 -> Gravity.TOP; 2 -> Gravity.BOTTOM; else -> Gravity.CENTER_VERTICAL }
    }

    private fun piece(n: Node, parent: Int, room: Room, align: Int): RemoteViews? {
        when (n) {
            is Node.Group -> {
                val s = n.stack
                val kind = when (n.kind) { Node.COLUMN -> "col"; Node.ROW -> "row"; else -> "layers" }
                val rv = view("blood_box_${kind}_${sizes(n, parent)}")
                rv.removeAllViews(node)
                s.bg?.let { bg ->
                    rv.setImageViewResource(back, id("drawable", "blood_round_${listOf(24, 20, 16, 12, 8, 4, 0).first { it <= s.radius + 2 }}"))
                    color(rv, back, "setColorFilter", bg)
                    rv.setViewVisibility(back, android.view.View.VISIBLE)
                }
                val inset = px(s.pad)
                rv.setViewPadding(node, inset, inset, inset, inset)
                val axis = when (n.kind) { Node.COLUMN -> COL; Node.ROW -> ROW; else -> HELD }
                if (axis != HELD) rv.setInt(node, "setGravity", gravity(s.align, both = false, axis = axis))
                children(rv, node, n.inside, axis, s.gap, s.align, Room(max(1f, room.w - 2 * s.pad), max(1f, room.h - 2 * s.pad)))
                return rv
            }
            is Node.Text -> return text(n.words, n.font)
            is Node.Clock -> {
                val rv = view("blood_clock")
                val left = n.moment - System.currentTimeMillis() / 1000.0
                // One that counted down to its moment stays there. A Chronometer left alone counts past it, below zero.
                if (countedDown(context, n.moment) && left <= 0) rv.setTextViewText(node, "00:00")
                else {
                    rv.setChronometer(node, SystemClock.elapsedRealtime() + (left * 1000).toLong(), null, true)
                    if (left > 0) rv.setChronometerCountDown(node, true)
                }
                rv.setTextViewTextSize(node, TypedValue.COMPLEX_UNIT_SP, n.font.size)
                color(rv, node, "setTextColor", n.font.ink)
                return rv
            }
            is Node.Symbol -> return picture("blood_pic", symbol(n.name, n.size), n.ink)
            is Node.Picture -> return photo(n)?.let { picture("blood_pic", it, null) }
            is Node.Bar -> return picture(if (parent == ROW) "blood_bar_row" else "blood_bar", bar(n.value, room.w, n.height), n.ink)
            is Node.Chart -> return picture(if (parent == ROW) "blood_chart_row" else "blood_chart", chart(n.values, room.w, max(24f, room.h)), n.ink)
            is Node.Ring -> {
                val side = max(24f, min(room.w, room.h))
                val rv = view(if (parent == ROW) "blood_ring_row" else if (parent == COL) "blood_ring_col" else "blood_ring")
                rv.removeAllViews(node)
                rv.setImageViewBitmap(back, ring(n.value, n.width, side))
                color(rv, back, "setColorFilter", n.ink)
                children(rv, node, n.inside, COL, 0f, 1, Room(side - 2 * n.width, side - 2 * n.width))
                return rv
            }
            is Node.Button -> return touched(n.inside, parent, room, align, tap(n.action))
            is Node.Link -> return touched(n.inside, parent, room, align, open(n.url))
            // Only in the size a launcher never asks for.
            is Node.Control -> return null
            is Node.Spacer -> return view(if (parent == ROW) "blood_space_row" else "blood_space_col")
            is Node.Line -> return view(if (parent == ROW) "blood_line_v" else "blood_line_h").also { color(it, node, "setBackgroundColor", Ink(0x333C3C43, 0x44EBEBF5)) }
        }
    }

    private fun touched(inside: List<Node>, parent: Int, room: Room, align: Int, does: android.app.PendingIntent): RemoteViews {
        val wide = inside.any { growsWide(it, COL) }
        val tallish = inside.any { growsTall(it, COL) }
        val size = (if (!wide) "w" else if (parent == ROW) "g" else "m") + (if (!tallish) "w" else if (parent == COL) "g" else "m")
        val rv = view("blood_box_col_$size")
        rv.removeAllViews(node)
        rv.setInt(node, "setGravity", gravity(align, both = false))
        children(rv, node, inside, COL, 0f, align, room)
        rv.setOnClickPendingIntent(box, does)
        return rv
    }

    private fun color(rv: RemoteViews, view: Int, method: String, ink: Ink) {
        if (Build.VERSION.SDK_INT >= 31) rv.setColorInt(view, method, ink.light, ink.dark) else rv.setInt(view, method, if (dark) ink.dark else ink.light)
    }

    private fun text(words: String, f: Font): RemoteViews {
        val rv = view("blood_text")
        val s = SpannableString(words)
        // Only the families every phone has. It has no rounded one, so `.Rounded` is the plain one.
        val family = when (f.design) { 2 -> "serif"; 3 -> "monospace"; else -> if (f.weight == 1 || f.weight == 2) "sans-serif-medium" else if (f.weight == 4) "sans-serif-black" else "sans-serif" }
        s.setSpan(TypefaceSpan(family), 0, s.length, 0)
        if (f.weight == 3 || (f.weight == 2 && f.design != 2 && f.design != 3)) s.setSpan(StyleSpan(android.graphics.Typeface.BOLD), 0, s.length, 0)
        rv.setTextViewText(node, s)
        rv.setTextViewTextSize(node, TypedValue.COMPLEX_UNIT_SP, f.size)
        rv.setInt(node, "setMaxLines", if (f.lines > 0) f.lines else 100)
        color(rv, node, "setTextColor", f.ink)
        return rv
    }

    private fun picture(layout: String, bitmap: Bitmap, ink: Ink?): RemoteViews {
        val rv = view(layout)
        rv.setImageViewBitmap(node, bitmap)
        ink?.let { color(rv, node, "setColorFilter", it) }
        return rv
    }

    // The drawings are white, and take their color from the ImageView's filter, which follows light and dark.
    private fun canvas(w: Float, h: Float, draw: (Canvas, Float, Float) -> Unit): Bitmap {
        val wide = px(w).coerceIn(1, 1200); val high = px(h).coerceIn(1, 1200)
        val b = Bitmap.createBitmap(wide, high, Bitmap.Config.ARGB_8888)
        b.density = context.resources.displayMetrics.densityDpi
        draw(Canvas(b), wide.toFloat(), high.toFloat())
        return b
    }
    private fun white(alpha: Int = 255) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = (alpha shl 24) or 0xFFFFFF }

    private fun symbol(name: String, size: Float): Bitmap = canvas(size * 1.2f, size * 1.2f) { c, w, _ ->
        val found = symbols.find(name, 2) ?: return@canvas
        val v = found.view; val k = w * 0.96f / max(v[2], v[3]); val at = android.graphics.Matrix()
        at.setScale(k, k)
        at.postTranslate((w - v[2] * k) / 2 - v[0] * k, (w - v[3] * k) / 2 - v[1] * k)
        val p = white()
        found.fill?.let { c.drawPath(Path().apply { addPath(it, at); fillType = if (found.evenodd) Path.FillType.EVEN_ODD else Path.FillType.WINDING }, p) }
        found.line?.let {
            p.style = Paint.Style.STROKE; p.strokeWidth = found.width * k; p.strokeCap = Paint.Cap.ROUND; p.strokeJoin = Paint.Join.ROUND
            c.drawPath(Path().apply { addPath(it, at) }, p)
        }
    }
    private fun ring(value: Float, width: Float, side: Float): Bitmap = canvas(side, side) { c, w, _ ->
        val line = width * density
        val at = RectF(line / 2, line / 2, w - line / 2, w - line / 2)
        val p = white(51).apply { style = Paint.Style.STROKE; strokeWidth = line }
        c.drawOval(at, p)
        p.color = -1; p.strokeCap = Paint.Cap.ROUND
        if (value > 0) c.drawArc(at, -90f, 360f * min(value, 1f), false, p)
    }
    private fun bar(value: Float, width: Float, height: Float): Bitmap = canvas(width, height) { c, w, h ->
        c.drawRoundRect(0f, 0f, w, h, h / 2, h / 2, white(51))
        c.drawRoundRect(0f, 0f, max(h, w * value.coerceIn(0f, 1f)), h, h / 2, h / 2, white())
    }
    private fun chart(values: DoubleArray, width: Float, height: Float): Bitmap = canvas(width, height) { c, w, h ->
        if (values.isEmpty()) return@canvas
        val top = max(values.max(), 0.001)
        val gap = 5 * density; val each = max(1f, (w - gap * (values.size - 1)) / values.size); val round = 3 * density
        values.forEachIndexed { i, x ->
            val tall = max(3 * density, (h * x / top).toFloat())
            val left = i * (each + gap)
            c.drawRoundRect(left, h - tall, left + each, h, round, round, white(if (i == values.size - 1) 255 else 89))
        }
    }
    private fun gradient(top: Int, bottom: Int, width: Float, height: Float): Bitmap = canvas(width / 2, height / 2) { c, w, h ->
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { shader = LinearGradient(0f, 0f, 0f, h, top, bottom, Shader.TileMode.CLAMP) }
        c.drawRoundRect(0f, 0f, w, h, 12 * density, 12 * density, p)
    }
    /** The picture the app shared under this name, small enough to travel to the launcher, its corners rounded. */
    private fun photo(n: Node.Picture): Bitmap? {
        val file = WidgetStore.picture(context, n.name)
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, size)
        if (size.outWidth <= 0) return null
        var sample = 1
        while (max(size.outWidth, size.outHeight) / sample > 600) sample *= 2
        val from = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample }) ?: return null
        val to = Bitmap.createBitmap(from.width, from.height, Bitmap.Config.ARGB_8888)
        val c = Canvas(to); val p = Paint(Paint.ANTI_ALIAS_FLAG)
        val r = n.radius * density
        c.drawRoundRect(0f, 0f, from.width.toFloat(), from.height.toFloat(), r, r, p)
        p.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        c.drawBitmap(from, 0f, 0f, p)
        return to
    }
}
