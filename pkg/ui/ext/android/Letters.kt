package blood

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.graphics.fonts.FontStyle
import android.icu.text.BreakIterator
import android.util.Log
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tan

private val weights = intArrayOf(400, 500, 600, 700)
private const val TABULAR = 6
/** `ui.FACE_ITALIC`, `ui.FACE_WIDE` and `ui.gpu.FACE_FAMILY`. */
private const val ITALIC = 8
private const val WIDE = 32
private const val FAMILY = 64
/** `ui.FACE_FIGURES` and `ui.gpu.FACE_FAMILY_FIGURES`: digits of one width. */
private const val FIGURES = 40
private const val FAMILY_FIGURES = 160
private val wideWeights = intArrayOf(400, 500, 700, 800)
/** Where the system font has no width of its own, its letters are stretched by this. */
private const val STRETCH = 1.15f
/** How far letters lean in a family without an italic file. */
private const val LEAN = -0.2f
private val pictographs = Regex("\\p{Emoji_Presentation}|\\p{Extended_Pictographic}\\uFE0F|[\\x{1F1E6}-\\x{1F1FF}]")

/** Fonts, measuring, and drawing lines of text and icons for the renderer: what text.js does in a browser. */
internal class Letters(context: Context, config: JSONObject) {
    /** The app's own fonts by face number, and the faces that lean because their family has no italic. */
    private val own = HashMap<Int, Typeface>()
    private val leaning = HashSet<Int>()
    /** Font files that could not be read. A dev build says so on screen. */
    val unread = LinkedHashSet<String>()
    private val paints = HashMap<Long, Paint>()
    private val symbols = Symbols(context)
    private var masks = Bitmap.createBitmap(512, 128, Bitmap.Config.ALPHA_8)
    private var colors = Bitmap.createBitmap(256, 128, Bitmap.Config.ARGB_8888)
    private val pen = Canvas()
    private val box = Rect()
    /** Whether the system font can be made wide by its "wdth" axis. The one most phones ship only gets narrower. */
    private val widens: Boolean by lazy {
        val p = Paint().apply { textSize = 100f }
        val plain = p.measureText("Hamburg")
        p.setFontVariationSettings("'wdth' 125")
        p.measureText("Hamburg") > plain * 1.08f
    }

    init {
        // vein says which file serves each face.
        val faces = config.optJSONArray("faces")
        val made = HashMap<String, Typeface>()
        for (i in 0 until (faces?.length() ?: 0)) {
            val f = faces!!.getJSONObject(i)
            val slot = f.getInt("slot"); val file = f.getString("file"); val weight = f.getInt("weight"); val variable = f.optBoolean("variable")
            val italic = slot >= FAMILY && (slot - FAMILY) and 4 != 0 && !f.optBoolean("slant")
            if (f.optBoolean("slant")) leaning += slot
            val key = "$file ${if (variable) weight else 0} $italic"
            try {
                own[slot] = made.getOrPut(key) {
                    val font = Font.Builder(context.assets, file)
                    if (variable) font.setFontVariationSettings("'wght' $weight").setWeight(weight)
                    if (italic) font.setSlant(FontStyle.FONT_SLANT_ITALIC)
                    val built = font.build()
                    Typeface.CustomFallbackBuilder(FontFamily.Builder(built).build()).setSystemFallback("sans-serif").setStyle(built.style).build()
                }
            } catch (e: Exception) { unread += file; Log.e("Blood", "The font file $file cannot be read: ${e.message}") }
        }
    }

    /** Typeface of a face number, in the order of `ui.FACE_*` and `vein.Design`. The system's is whatever the phone uses. */
    private fun typeface(face: Int): Typeface {
        own[face]?.let { return it }
        if (face >= FAMILY_FIGURES) return typeface(face - (FAMILY_FIGURES - FAMILY))
        return when {
            face < 4 -> Typeface.create(Typeface.DEFAULT, weights[face], false)
            face == 4 -> Typeface.MONOSPACE
            face == 5 -> Typeface.create(Typeface.DEFAULT, 300, false)
            face == 7 -> Typeface.create(Typeface.DEFAULT, 800, false)
            face in ITALIC until ITALIC + 4 -> Typeface.create(Typeface.DEFAULT, weights[face - ITALIC], true)
            face in 16 until 32 -> {
                val weight = weights[face and 3]
                // Android has no rounded font of its own.
                val base = when ((face - 16) shr 2) { 1 -> Typeface.SERIF; 2 -> Typeface.MONOSPACE; else -> Typeface.DEFAULT }
                Typeface.create(base, weight, false)
            }
            face in WIDE until WIDE + 8 -> Typeface.create(Typeface.DEFAULT, wideWeights[face and 3], false)
            face in FIGURES until FIGURES + 4 -> Typeface.create(Typeface.DEFAULT, weights[face - FIGURES], false)
            else -> Typeface.DEFAULT
        }
    }

    /**
     * A face word is the face, and above it the letter spacing in tenths of a point. `size` is what the text is drawn at,
     * and `points` what it is in the layout, since spacing is in points. Without hinting, so a line drawn large is exactly
     * as wide as it was measured.
     */
    private fun paint(word: Int, size: Float, points: Float = size): Paint {
        val tracking = (word shr 8).toByte() / 10f
        val small = if (tracking == 0f) 0 else (points * 16).toInt() and 0xFFFF
        val key = (word.toLong() and 0xFFFF shl 48) or (small.toLong() shl 32) or (size.toRawBits().toLong() and 0xFFFFFFFFL)
        paints[key]?.let { return it }
        if (paints.size > 256) paints.clear()
        val face = word and 255
        return Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
            hinting = Paint.HINTING_OFF
            typeface = typeface(face)
            textSize = size
            if (face == TABULAR || face in WIDE + 4 until FIGURES + 4 || face >= FAMILY_FIGURES) fontFeatureSettings = "'tnum'"
            if (face in WIDE until WIDE + 8) {
                if (widens) setFontVariationSettings("'wght' ${wideWeights[face and 3]}, 'wdth' 125") else textScaleX = STRETCH
            }
            if (face in leaning) textSkewX = LEAN
            // Android counts letter spacing in ems.
            if (tracking != 0f && points > 0) letterSpacing = tracking / points
            paints[key] = this
        }
    }

    /** Ascent, descent, leading and cap height of a font a point high. */
    fun metrics(face: Int): FloatArray {
        val p = paint(face, 400f); val m = p.fontMetrics
        p.getTextBounds("H", 0, 1, box)
        return floatArrayOf(-m.ascent / 400, m.descent / 400, 0f, -box.top / 400f)
    }
    fun width(face: Int, size: Float, words: String) = paint(face, size).measureText(words)

    fun ink(face: Int, size: Float, words: String): FloatArray {
        // Bounds are whole numbers, so they are read from large letters.
        paint(face, size * 16, size).getTextBounds(words, 0, words.length, box)
        return floatArrayOf(box.left / 16f, box.right / 16f)
    }

    private fun clusters(words: String): List<String> {
        val all = ArrayList<String>(); val at = BreakIterator.getCharacterInstance()
        at.setText(words)
        var from = at.first()
        while (true) { val to = at.next(); if (to == BreakIterator.DONE) return all; all += words.substring(from, to); from = to }
    }

    /** The lines Blood's layout broke `words` into: `HostText.wrap` in pkg/ui/host/text.blood. */
    fun wrap(face: Int, size: Float, words: String, limit: Float): List<String> {
        val p = paint(face, size); val space = p.measureText(" "); val fits = limit + 0.01f; val lines = ArrayList<String>()
        for (part in words.split('\n')) {
            var line = ""; var w = 0f; var spaces = 0
            for (word in part.split(' ')) {
                if (word.isNotEmpty()) {
                    val ww = p.measureText(word)
                    if (line.isNotEmpty() && w + spaces * space + ww > fits) { lines += line; line = ""; w = 0f } else { line += " ".repeat(spaces); w += spaces * space }
                    spaces = 0
                    if (line.isBlank() && ww > fits) {
                        for (c in clusters(word)) {
                            if (line.isNotEmpty() && p.measureText(line + c) > fits) { lines += line; line = "" }
                            line += c
                        }
                        w = p.measureText(line)
                    } else { line += word; w += ww }
                }
                spaces++
            }
            lines += line
        }
        return lines
    }

    /** `words` cut to `room` with an ellipsis. */
    fun cut(face: Int, size: Float, words: String, room: Float): String {
        val p = paint(face, size); val all = clusters(words)
        fun first(n: Int) = all.subList(0, n).joinToString("").trimEnd() + "…"
        var lo = 0; var hi = all.size
        while (lo < hi) { val mid = (lo + hi + 1) / 2; if (p.measureText(first(mid)) <= room) lo = mid else hi = mid - 1 }
        return first(lo)
    }

    /** A clean place to draw at least `w` by `h`. */
    private fun room(w: Int, h: Int, color: Boolean): Bitmap {
        var b = if (color) colors else masks
        if (b.width < w || b.height < h) {
            b = Bitmap.createBitmap(max(b.width, (w + 255) / 256 * 256), max(b.height, (h + 63) / 64 * 64), b.config!!)
            if (color) colors = b else masks = b
            pen.setBitmap(b)
        } else {
            pen.setBitmap(b)
            pen.save()
            pen.clipRect(0, 0, w, h)
            pen.drawColor(0, PorterDuff.Mode.CLEAR)
            pen.restore()
        }
        return b
    }
    private fun tell(w: Int, h: Int, left: Int, up: Int, color: Boolean) { val s = Host.size; s[0] = w; s[1] = h; s[2] = left; s[3] = up; s[4] = if (color) 1 else 0 }

    fun line(face: Int, size: Float, words: String, scale: Float, rgb: Int): Bitmap? {
        val color = pictographs.containsMatchIn(words); val p = paint(face, size * scale, size)
        p.getTextBounds(words, 0, words.length, box)
        val left = max(0, -box.left) + 2; val up = max(0, -box.top) + 2; val w = max(max(box.right, ceil(p.measureText(words)).toInt()), 0) + left + 2; val h = max(0, box.bottom) + up + 2
        if (w > 4096 || h > 1024) return null
        val made = room(w, h, color)
        p.color = if (color) rgb or (0xFF shl 24) else -1
        pen.drawText(words, left.toFloat(), up.toFloat(), p)
        tell(w, h, left, up, color)
        return made
    }

    /** A symbol for a box of `w` by `h` pixels, drawn as large as SF Symbols draws one at `size` points. */
    fun symbol(name: String, weight: Int, size: Float, w: Int, h: Int, scale: Float): Bitmap? {
        if (w < 1 || h < 1 || w > 4096 || h > 2048) return null
        val made = room(w, h, false); val found = symbols.find(name, weight and 7); val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = -1 }
        // With 8 in `weight` it is drawn mirrored.
        val kept = pen.save()
        if (weight and 8 != 0) pen.scale(-1f, 1f, w / 2f, 0f)
        // A symbol is a little wider than its font is high.
        val side = if (size > 0) min(min(w * 0.96f, h * 0.96f), size * scale * 1.2f) else min(w, h) * 0.86f
        if (found != null) {
            val v = found.view; val k = side / max(v[2], v[3]); val at = Matrix()
            at.setScale(k, k)
            at.postTranslate((w - v[2] * k) / 2 - v[0] * k, (h - v[3] * k) / 2 - v[1] * k)
            found.fill?.let { pen.drawPath(Path().apply { addPath(it, at); fillType = if (found.evenodd) Path.FillType.EVEN_ODD else Path.FillType.WINDING }, p) }
            found.line?.let {
                p.style = Paint.Style.STROKE
                p.strokeWidth = found.width * k
                p.strokeCap = Paint.Cap.ROUND
                p.strokeJoin = Paint.Join.ROUND
                pen.drawPath(Path().apply { addPath(it, at) }, p)
            }
        } else {
            val line = max(1f, side * 0.08f); val s = side * 0.8f
            p.style = Paint.Style.STROKE
            p.strokeWidth = line
            p.pathEffect = DashPathEffect(floatArrayOf(line * 2, line * 2), 0f)
            pen.drawRoundRect(RectF((w - s) / 2, (h - s) / 2, (w + s) / 2, (h + s) / 2), side * 0.2f, side * 0.2f, p)
        }
        pen.restoreToCount(kept)
        tell(w, h, 0, 0, false)
        return made
    }

    /** An emoji that fills most of a box of `side` pixels. */
    fun emoji(words: String, side: Int): Bitmap? {
        if (side < 1 || side > 2048) return null
        val made = room(side, side, true); val p = paint(0, side * 0.8f)
        p.getTextBounds(words, 0, words.length, box)
        p.color = 0xFF shl 24
        pen.drawText(words, (side - box.width()) / 2f - box.left, (side - box.height()) / 2f - box.top, p)
        tell(side, side, 0, 0, true)
        return made
    }
}

/** The drawings of the icons the app names, from the symbols.json that vein made from Material Symbols and the app's own. */
internal class Symbols(context: Context) {
    class Icon(val view: FloatArray, val fill: Path?, val line: Path?, val width: Float, val evenodd: Boolean)
    private val drawn: JSONObject
    private val made = HashMap<String, Icon>()
    private val missed = HashSet<String>()

    init {
        val all = try { JSONObject(context.assets.open("symbols.json").use { String(it.readBytes()) }) } catch (e: java.io.IOException) { JSONObject() }
        drawn = all.optJSONObject("icons") ?: JSONObject()
    }

    fun find(written: String, weight: Int): Icon? {
        // `apple|android|web`, where an empty part means Apple's name.
        val parts = written.split('|'); val name = parts.getOrNull(1)?.ifEmpty { null } ?: parts[0]
        val shape = drawn.optJSONObject(name) ?: if (name.endsWith(".fill")) drawn.optJSONObject(name.dropLast(5)) else null
        if (shape == null) {
            if (missed.add(name)) Log.w("Blood", "No drawing for the icon \"$name\" on Android. Put one in assets/symbols/$name.svg, or list it in \"symbols\" in app.json if the code makes up its name.")
            return null
        }
        val heavy = weight >= 2
        return made.getOrPut("$name $heavy") {
            val bold = shape.optJSONObject("bold"); val cut = if (heavy && bold != null) bold else shape
            val v = cut.getJSONArray("view")
            fun path(key: String) = cut.optString(key).ifEmpty { null }?.let(::svgPath)
            // Without a heavier drawing, the strokes get heavier.
            Icon(FloatArray(4) { v.getDouble(it).toFloat() }, path("fill"), path("line"), cut.optDouble("width", 1.0).toFloat() * (if (heavy && bold == null) 1.35f else 1f), cut.optBoolean("evenodd"))
        }
    }
}

/** Reads the `d` of an SVG path. */
internal fun svgPath(d: String): Path {
    val path = Path()
    var i = 0
    fun gap() { while (i < d.length && (d[i] == ' ' || d[i] == ',' || d[i] == '\n' || d[i] == '\t' || d[i] == '\r')) i++ }
    fun more(): Boolean { gap(); return i < d.length && (d[i].isDigit() || d[i] == '-' || d[i] == '+' || d[i] == '.') }
    fun num(): Float {
        gap()
        val from = i
        if (i < d.length && (d[i] == '-' || d[i] == '+')) i++
        var dot = false
        while (i < d.length) {
            val c = d[i]
            if (c == '.' && !dot) dot = true
            else if (c == 'e' || c == 'E') { if (i + 1 < d.length && (d[i + 1] == '-' || d[i + 1] == '+')) i++ }
            else if (!c.isDigit()) break
            i++
        }
        return d.substring(from, i).toFloatOrNull() ?: 0f
    }
    /** A flag can stand right before the next number. */
    fun flag(): Boolean { gap(); return i < d.length && d[i++] == '1' }

    var x = 0f; var y = 0f; var startX = 0f; var startY = 0f; var holdX = 0f; var holdY = 0f; var last = ' '
    while (true) {
        gap()
        if (i >= d.length) return path
        var command = d[i++]
        if (command == 'Z' || command == 'z') { path.close(); x = startX; y = startY; last = 'Z'; continue }
        if (!command.isLetter()) return path
        while (more()) {
            val far = command.isLowerCase(); val ox = if (far) x else 0f; val oy = if (far) y else 0f
            when (val c = command.uppercaseChar()) {
                'M' -> { x = ox + num(); y = oy + num(); path.moveTo(x, y); startX = x; startY = y; command = if (far) 'l' else 'L' }
                'L' -> { x = ox + num(); y = oy + num(); path.lineTo(x, y) }
                'H' -> { x = ox + num(); path.lineTo(x, y) }
                'V' -> { y = oy + num(); path.lineTo(x, y) }
                'C', 'S' -> {
                    val ax: Float; val ay: Float
                    if (c == 'C') { ax = ox + num(); ay = oy + num() } else { ax = if (last == 'C') 2 * x - holdX else x; ay = if (last == 'C') 2 * y - holdY else y }
                    holdX = ox + num(); holdY = oy + num(); x = ox + num(); y = oy + num()
                    path.cubicTo(ax, ay, holdX, holdY, x, y)
                }
                'Q', 'T' -> {
                    if (c == 'Q') { holdX = ox + num(); holdY = oy + num() } else { holdX = if (last == 'Q') 2 * x - holdX else x; holdY = if (last == 'Q') 2 * y - holdY else y }
                    x = ox + num(); y = oy + num()
                    path.quadTo(holdX, holdY, x, y)
                }
                'A' -> {
                    val rx = abs(num()); val ry = abs(num()); val turn = num(); val large = flag(); val sweep = flag(); val toX = ox + num(); val toY = oy + num()
                    path.arc(x, y, rx, ry, turn, large, sweep, toX, toY)
                    x = toX; y = toY
                }
                else -> return path
            }
            last = when (command.uppercaseChar()) { 'C', 'S' -> 'C'; 'Q', 'T' -> 'Q'; else -> ' ' }
        }
    }
}

/** An SVG arc as curves, a quarter turn each at most. The steps are those of the SVG standard, appendix B.2.4. */
private fun Path.arc(x0: Float, y0: Float, rx0: Float, ry0: Float, turn: Float, large: Boolean, sweep: Boolean, x1: Float, y1: Float) {
    if (rx0 == 0f || ry0 == 0f) { lineTo(x1, y1); return }
    if (x0 == x1 && y0 == y1) return
    val phi = Math.toRadians(turn.toDouble()); val c = cos(phi); val s = sin(phi)
    val dx = (x0 - x1) / 2.0; val dy = (y0 - y1) / 2.0; val px = c * dx + s * dy; val py = c * dy - s * dx
    var rx = rx0.toDouble(); var ry = ry0.toDouble()
    val over = px * px / (rx * rx) + py * py / (ry * ry)
    if (over > 1) { rx *= sqrt(over); ry *= sqrt(over) }
    val a = rx * rx * py * py + ry * ry * px * px
    val k = (if (large == sweep) -1 else 1) * sqrt(max(0.0, (rx * rx * ry * ry - a) / a))
    val mx = k * rx * py / ry; val my = -k * ry * px / rx
    val cx = c * mx - s * my + (x0 + x1) / 2.0; val cy = s * mx + c * my + (y0 + y1) / 2.0
    val from = atan2((py - my) / ry, (px - mx) / rx)
    var by = atan2((-py - my) / ry, (-px - mx) / rx) - from
    if (sweep && by < 0) by += 2 * Math.PI else if (!sweep && by > 0) by -= 2 * Math.PI
    val n = ceil(abs(by) / (Math.PI / 2) - 1e-6).toInt().coerceAtLeast(1); val step = by / n; val t = 4.0 / 3 * tan(step / 4)
    fun at(ux: Double, uy: Double) = (cx + c * rx * ux - s * ry * uy).toFloat() to (cy + s * rx * ux + c * ry * uy).toFloat()
    for (i in 0 until n) {
        val u = from + i * step; val v = u + step
        val p = at(cos(u) - t * sin(u), sin(u) + t * cos(u)); val q = at(cos(v) + t * sin(v), sin(v) - t * cos(v))
        val e = if (i == n - 1) x1 to y1 else at(cos(v), sin(v))
        cubicTo(p.first, p.second, q.first, q.second, e.first, e.second)
    }
}
