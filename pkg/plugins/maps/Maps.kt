package blood

import android.Manifest
import android.annotation.SuppressLint
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Looper
import android.util.LruCache
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.log2
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sinh

/*
 * The map of the web, drawn the same way: small square pictures from a tile server. Android's own maps need Google's
 * library and a key from a billed account; this needs neither.
 */

class MapsPlugin : Plugin(), MapsViews { override fun map(): MapsMapView = MapView(this) }

private const val SIDE = 256.0
private const val WORLD = 40075016.686
private fun x(lon: Double) = (lon + 180) / 360
private fun y(lat: Double): Double { val s = sin(max(-85.05, min(85.05, lat)) * PI / 180); return 0.5 - ln((1 + s) / (1 - s)) / (4 * PI) }
private fun lon(x: Double) = x * 360 - 180
private fun lat(y: Double) = atan(sinh(PI * (1 - 2 * y))) * 180 / PI

/** Fetches tiles, and keeps them for a week, as the tile servers ask. */
private object Tiles {
    private const val KEEP = 7 * 86_400_000L
    private const val ROOM = 40L shl 20
    // The servers allow two connections at a time.
    private val workers = Executors.newFixedThreadPool(2)
    private val memory = object : LruCache<String, Bitmap>(24 shl 20) { override fun sizeOf(key: String, value: Bitmap) = value.byteCount }
    private val busy = ConcurrentHashMap.newKeySet<String>()
    private val failed = ConcurrentHashMap<String, Long>()
    @Volatile private var trimmed = false

    fun have(url: String): Bitmap? = memory.get(url)

    /** Loads `url` unless it is on its way, then calls `done` on the main thread. `wanted` drops what scrolled away meanwhile. */
    fun load(view: View, agent: String, url: String, wanted: () -> Boolean, done: () -> Unit) {
        if (System.currentTimeMillis() - (failed[url] ?: 0) < 10_000 || !busy.add(url)) return
        val dir = File(view.context.cacheDir, "tiles")
        workers.execute {
            try {
                if (!wanted()) return@execute
                val file = File(dir, MessageDigest.getInstance("SHA-1").digest(url.toByteArray()).joinToString("") { "%02x".format(it) })
                if (!trimmed) { trimmed = true; trim(dir) }
                // Fetched beside its place and renamed there, so a tile half written is never kept as a whole one.
                fun fetch(): ByteArray? = try {
                    val c = URL(url).openConnection() as HttpURLConnection
                    c.connectTimeout = 15_000; c.readTimeout = 15_000
                    c.setRequestProperty("User-Agent", agent)
                    // OpenStreetMap's refusal is a picture that says so, and comes marked rather than as an error.
                    try { if (c.responseCode == 200 && c.getHeaderField("x-blocked") == null) c.inputStream.use { it.readBytes() }.also { got ->
                        dir.mkdirs()
                        val part = File(dir, file.name + ".part")
                        try { part.writeBytes(got); part.renameTo(file) } catch (_: Exception) { } finally { part.delete() }
                    } else null } finally { c.disconnect() }
                } catch (_: Exception) { null }
                var picture: Bitmap? = null
                val kept = if (file.exists() && System.currentTimeMillis() - file.lastModified() < KEEP) file.readBytes() else null
                // A kept tile that cannot be decoded is deleted and fetched again, in this same call.
                if (kept != null) {
                    picture = BitmapFactory.decodeByteArray(kept, 0, kept.size)
                    if (picture == null) file.delete()
                }
                if (picture == null) {
                    val got = fetch()
                    picture = got?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
                    // An old picture is better than none when there is no network.
                    if (picture == null && got == null && file.exists()) {
                        val old = file.readBytes()
                        picture = BitmapFactory.decodeByteArray(old, 0, old.size)
                        if (picture == null) file.delete()
                    }
                }
                if (picture == null) failed[url] = System.currentTimeMillis()
                else { memory.put(url, picture); view.post(done) }
            } catch (_: Exception) {
                failed[url] = System.currentTimeMillis()
            } finally {
                busy.remove(url)
            }
        }
    }
    private fun trim(dir: File) {
        val files = dir.listFiles()?.sortedByDescending { it.lastModified() } ?: return
        var sum = 0L
        for (f in files) { sum += f.length(); if (sum > ROOM) f.delete() }
    }
}

private class Spot(val lat: Double, val lon: Double, val title: String)

@SuppressLint("ViewConstructor", "ClickableViewAccessibility")
class MapView(plugin: Plugin) : MapsMapView(plugin) {
    private val config = plugin.config.optJSONObject("tiles")
    private val standard = config?.optString("standard").orEmpty().ifEmpty { "https://tile.openstreetmap.org/{z}/{x}/{y}.png" }
    private val satellite = config?.optString("satellite").orEmpty()
    private val credit = config?.optString("credit").orEmpty().ifEmpty { "© OpenStreetMap" }
    // Tile servers want the app's name. OpenStreetMap's refuses names that look made up, such as a "com.example" package.
    private val agent = plugin.native.config.let { c ->
        val name = c.optString("name").filter { it.code in 33..126 && it !in "()/" }.ifEmpty { "App" }
        "$name/${c.optString("version").ifEmpty { "1.0" }} (Blood map)"
    }
    private var source = standard
    private var cx = 0.5; private var cy = 0.5; private var zoom = 2.0
    /** The height in meters the app asked for, until the view has a size to turn it into a zoom. */
    private var asking: Double? = null
    private var asked: List<Double> = emptyList()
    private var moves = true
    private var here = false
    private var shownPins: List<Pair<PinView, Spot>> = emptyList()
    private var pinned = ""
    private var me: Location? = null
    private var places: LocationManager? = null
    private val listener = LocationListener { me = it; invalidate() }
    private var wanted: Set<String> = emptySet()
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
    private val box = RectF()

    override val passesScroll get() = !moves

    init {
        setWillNotDraw(false)
        setBackgroundColor(Color.rgb(0xdf, 0xe5, 0xe0))
    }

    override fun update(area: MapsRegion, style: MapsStyle, me: Boolean, moves: Boolean, pins: List<MapsPin>) {
        val place = listOf(area.lat, area.lon, area.meters)
        here = me
        this.moves = moves
        source = if (style != MapsStyle.Standard && satellite.isNotEmpty()) satellite else standard
        // The symbols are Apple's: these pins have none.
        val next = pins.map { Spot(it.lat, it.lon, it.title) }
        val names = next.joinToString("\n") { "${it.lat},${it.lon},${it.title}" }
        if (names != pinned) {
            pinned = names
            shownPins.forEach { removeView(it.first) }
            shownPins = next.mapIndexed { i, spot ->
                val view = PinView(context, spot.title, scale)
                view.contentDescription = spot.title.ifEmpty { "Pin ${i + 1}" }
                view.setOnClickListener { say(MapsEvent.Tapped(i.toLong())) }
                addView(view, LayoutParams(view.across, view.down))
                view to spot
            }
        }
        // The app may answer a move with the place it was just told.
        if (place != asked) { asked = place; cy = y(place[0]); cx = x(place[1]); asking = max(20.0, place[2]) }
        watch(here && windowVisibility == VISIBLE)
        settle()
    }

    private val points get() = width / scale to height / scale
    private val world get() = SIDE * 2.0.pow(zoom)
    private fun meters(): Double = points.second / world * WORLD * cos(lat(cy) * PI / 180)

    /** Takes in a new place or size and puts everything where it belongs. */
    private fun settle() {
        val h = points.second
        if (width == 0 || height == 0) return
        asking?.let { zoom = log2(h * WORLD * cos(lat(cy) * PI / 180) / (it * SIDE)).coerceIn(1.0, 19.0); asking = null }
        cy = cy.coerceIn(0.0, 1.0); cx = (cx % 1 + 1) % 1
        for ((view, spot) in shownPins) {
            view.translationX = (across(spot.lon) - view.across / 2f).toFloat()
            view.translationY = (down(spot.lat) - view.tip).toFloat()
        }
        invalidate()
    }
    /** Pixels from the left of the view, going the short way round the world. */
    private fun across(at: Double): Double { val d = x(at) - cx; return width / 2 + (d - d.roundToInt()) * world * scale }
    private fun down(at: Double): Double = height / 2 + (y(at) - cy) * world * scale

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) { super.onSizeChanged(w, h, oldw, oldh); settle() }

    override fun onDraw(canvas: Canvas) {
        val (w, h) = points
        val z = zoom.roundToInt().coerceIn(0, 19)
        val n = 1 shl z
        val s = SIDE * 2.0.pow(zoom - z)
        val next = HashSet<String>()
        val missing = ArrayList<String>()
        for (i in floor(cx * n - w / 2 / s).toInt()..floor(cx * n + w / 2 / s).toInt()) {
            for (j in max(0, floor(cy * n - h / 2 / s).toInt())..min(n - 1, floor(cy * n + h / 2 / s).toInt())) {
                val url = source.replace("{z}", "$z").replace("{x}", "${Math.floorMod(i, n)}").replace("{y}", "$j")
                next += url
                val picture = Tiles.have(url)
                if (picture == null) { missing += url; continue }
                val left = (width / 2 + (i - cx * n) * s * scale).toFloat()
                val top = (height / 2 + (j - cy * n) * s * scale).toFloat()
                // A hair wider than it is, so that no seam shows.
                box.set(left, top, left + (s * scale).toFloat() + 0.5f, top + (s * scale).toFloat() + 0.5f)
                canvas.drawBitmap(picture, null, box, paint)
            }
        }
        wanted = next
        for (url in missing) Tiles.load(this, agent, url, { url in wanted }, ::invalidate)
    }

    override fun dispatchDraw(canvas: Canvas) {
        super.dispatchDraw(canvas)
        me?.takeIf { here }?.let {
            val px = across(it.longitude).toFloat(); val py = down(it.latitude).toFloat()
            paint.color = Color.WHITE; paint.setShadowLayer(4 * scale, 0f, scale, 0x66000000)
            canvas.drawCircle(px, py, 9 * scale, paint)
            paint.clearShadowLayer(); paint.color = Color.rgb(0, 0x7a, 0xff)
            canvas.drawCircle(px, py, 6 * scale, paint)
        }
        paint.textSize = 11 * scale; paint.typeface = Typeface.DEFAULT
        // In from the corner, which the app may have rounded.
        val wide = paint.measureText(credit) + 12 * scale
        val right = width - 8 * scale; val bottom = height - 6 * scale
        paint.color = 0xbbffffff.toInt()
        canvas.drawRoundRect(right - wide, bottom - 17 * scale, right, bottom, 4 * scale, 4 * scale, paint)
        paint.color = 0xff333333.toInt()
        canvas.drawText(credit, right - wide + 6 * scale, bottom - 5 * scale, paint)
    }

    private class PinView(context: android.content.Context, private val title: String, private val s: Float) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 12 * s; typeface = Typeface.create(Typeface.DEFAULT, 600, false); textAlign = Paint.Align.CENTER }
        val across = max(44 * s, paint.measureText(title) + 10 * s).roundToInt()
        val down = (58 * s).roundToInt()
        /** How far below the view's top the point of the pin is. */
        val tip = 39 * s
        private val drop = Path().apply {
            moveTo(15f, 37f); cubicTo(13f, 30f, 2f, 25f, 2f, 14f); arcTo(2f, 1f, 28f, 27f, 180f, 180f, false); cubicTo(28f, 25f, 17f, 30f, 15f, 37f); close()
        }
        override fun onDraw(canvas: Canvas) {
            canvas.save()
            canvas.translate(across / 2f - 15 * s, 2 * s)
            canvas.scale(s, s)
            paint.style = Paint.Style.FILL; paint.color = Color.rgb(0xff, 0x3b, 0x30); paint.setShadowLayer(3f, 0f, 2f, 0x55000000)
            canvas.drawPath(drop, paint)
            paint.clearShadowLayer(); paint.color = Color.WHITE
            canvas.drawCircle(15f, 14f, 5f, paint)
            canvas.restore()
            if (title.isEmpty()) return
            paint.style = Paint.Style.STROKE; paint.strokeWidth = 3 * s; paint.color = Color.WHITE
            canvas.drawText(title, across / 2f, 53 * s, paint)
            paint.style = Paint.Style.FILL; paint.color = 0xff222222.toInt()
            canvas.drawText(title, across / 2f, 53 * s, paint)
        }
    }

    private fun told() { removeCallbacks(tell); postDelayed(tell, 250) }
    private val tell = Runnable {
        val at = listOf(lat(cy), lon(cx), meters())
        asked = at
        say(MapsEvent.Moved(MapsRegion(at[0], at[1], at[2])))
    }

    /** Zooms by `by` doublings, keeping the place under `px`, `py` where it is. */
    private fun grow(by: Double, px: Float, py: Float) {
        val dx = (px - width / 2) / scale; val dy = (py - height / 2) / scale
        val old = world
        zoom = (zoom + by).coerceIn(1.0, 19.0)
        cx += dx / old - dx / world; cy += dy / old - dy / world
        settle()
        told()
    }

    private var lastX = 0f; private var lastY = 0f; private var spread = 0f
    private var startX = 0f; private var startY = 0f
    private var dragging = false
    private var lastTap = 0L; private var tapX = 0f; private var tapY = 0f
    private val hold = Runnable {
        dragging = false; spread = -1f
        performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        val at = lat(cy + (startY - height / 2) / scale / world) to lon(cx + (startX - width / 2) / scale / world)
        say(MapsEvent.Held(at.first, at.second))
    }

    override fun onTouchEvent(e: MotionEvent): Boolean {
        if (!moves) return false
        val slop = ViewConfiguration.get(context).scaledTouchSlop
        // Where the fingers are between them, leaving out one that is lifting.
        val up = if (e.actionMasked == MotionEvent.ACTION_POINTER_UP) e.actionIndex else -1
        val fingers = (0 until e.pointerCount).filter { it != up }
        val px = fingers.map { e.getX(it) }.average().toFloat()
        val py = fingers.map { e.getY(it) }.average().toFloat()
        val apart = if (fingers.size > 1) hypot(e.getX(fingers[0]) - e.getX(fingers[1]), e.getY(fingers[0]) - e.getY(fingers[1])) else 0f
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                parent?.requestDisallowInterceptTouchEvent(true)
                lastX = px; lastY = py; startX = px; startY = py; spread = 0f; dragging = false
                postDelayed(hold, ViewConfiguration.getLongPressTimeout().toLong())
            }
            MotionEvent.ACTION_POINTER_DOWN, MotionEvent.ACTION_POINTER_UP -> {
                removeCallbacks(hold)
                lastX = px; lastY = py; spread = apart; dragging = true
            }
            MotionEvent.ACTION_MOVE -> {
                if (spread < 0 || (!dragging && hypot(px - startX, py - startY) < slop)) return true
                if (!dragging) { dragging = true; removeCallbacks(hold) }
                cx -= (px - lastX) / scale / world; cy -= (py - lastY) / scale / world
                lastX = px; lastY = py
                if (apart > 0 && spread > 0) { val by = log2(max(1f, apart) / max(1f, spread)).toDouble(); spread = apart; grow(by, px, py) }
                else { spread = apart; settle(); told() }
            }
            MotionEvent.ACTION_UP -> {
                removeCallbacks(hold)
                if (!dragging && spread == 0f) {
                    if (e.eventTime - lastTap < ViewConfiguration.getDoubleTapTimeout() && hypot(px - tapX, py - tapY) < 3 * slop) { lastTap = 0; grow(1.0, px, py) }
                    else { lastTap = e.eventTime; tapX = px; tapY = py }
                }
            }
            MotionEvent.ACTION_CANCEL -> removeCallbacks(hold)
        }
        return true
    }

    /** Follows the person while the map is on screen, if the app has been let to see the place. */
    @SuppressLint("MissingPermission")
    private fun watch(on: Boolean) {
        if (!on) { places?.removeUpdates(listener); places = null; return }
        if (places != null) return
        val fine = plugin.has(Manifest.permission.ACCESS_FINE_LOCATION)
        if (!fine && !plugin.has(Manifest.permission.ACCESS_COARSE_LOCATION)) return
        val manager = context.getSystemService(LocationManager::class.java)
        val from = (if (Build.VERSION.SDK_INT >= 31) listOf(LocationManager.FUSED_PROVIDER) else emptyList())
            .plus(listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER))
            .firstOrNull { manager.isProviderEnabled(it) && (fine || it != LocationManager.GPS_PROVIDER) } ?: return
        me = manager.getLastKnownLocation(from) ?: me
        manager.requestLocationUpdates(from, 2000L, 1f, listener, Looper.getMainLooper())
        places = manager
        invalidate()
    }
    override fun onWindowVisibilityChanged(visibility: Int) { super.onWindowVisibilityChanged(visibility); watch(here && visibility == VISIBLE) }
    // The question about location takes the focus and gives it back.
    override fun onWindowFocusChanged(focused: Boolean) { super.onWindowFocusChanged(focused); if (focused) watch(here && windowVisibility == VISIBLE) }

    override fun gone() { watch(false); removeCallbacks(hold); removeCallbacks(tell); wanted = emptySet() }
}
