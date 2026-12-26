package blood.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import blood.WidgetStore

/** The way into the widgets' Blood code, which is a library of its own: drawing one does not load the app. */
internal object Code {
    init { System.loadLibrary("veinwidget") }
    @JvmStatic private external fun draw(kind: ByteArray, size: Int, now: Double, data: ByteArray): ByteArray?
    @JvmStatic private external fun tap(kind: ByteArray, action: ByteArray, now: Double, data: ByteArray): ByteArray?
    private fun now() = System.currentTimeMillis() / 1000.0
    @Synchronized fun tree(kind: String, size: Int, data: String) = Tree(draw(kind.toByteArray(), size, now(), data.toByteArray()) ?: ByteArray(0))
    /** What a kind's control shows now. */
    fun control(kind: String, data: String): Node.Control? = tree(kind, CONTROL, data).control
    @Synchronized fun after(kind: String, action: String, data: String): String = tap(kind.toByteArray(), action.toByteArray(), now(), data.toByteArray())?.let { String(it) } ?: data
}

/** What a `.Control` tree shows: its one `v.control`. */
internal val Tree.control: Node.Control? get() = nodes.filterIsInstance<Node.Control>().firstOrNull()

/** `widget.Size.Control`, as `tree` takes it. */
internal const val CONTROL = 6

/** Opens the app, with `url` as the link it was opened by when there is one. */
internal fun opening(context: Context, url: String): Intent {
    val intent = if (url == "") Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER) else Intent(Intent.ACTION_VIEW, Uri.parse(url))
    return intent.setClassName(context, "blood.BloodActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
}

private const val TAP = "blood.widget.TAP"
private const val AGAIN = "blood.widget.AGAIN"

/**
 * One kind of widget from app.json. vein writes a subclass of this for each, which the manifest names. Android wakes it
 * to draw, so it does no more than that.
 */
open class BloodWidget(private val kind: String, private val sizes: List<String>, private val name: String, private val fullBleed: Boolean) : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            TAP -> {
                val action = intent.getStringExtra("action") ?: return
                WidgetStore.set(context, kind, Code.after(kind, action, WidgetStore.data(context, kind)), byWidget = true)
                WidgetStore.redraw(context)
            }
            AGAIN -> show(context, mine(context))
            else -> super.onReceive(context, intent)
        }
    }
    override fun onUpdate(context: Context, widgets: AppWidgetManager, ids: IntArray) = show(context, ids)
    override fun onAppWidgetOptionsChanged(context: Context, widgets: AppWidgetManager, id: Int, options: Bundle) = show(context, intArrayOf(id))

    private fun mine(context: Context): IntArray = AppWidgetManager.getInstance(context).getAppWidgetIds(android.content.ComponentName(context, javaClass))

    /** The size from `sizes` that is nearest to what the person made it. */
    private fun size(width: Int, height: Int): String {
        val fits = if (width < 220) "small" else if (height < 220) "medium" else "large"
        val order = listOf("small", "medium", "large")
        return sizes.minByOrNull { kotlin.math.abs(order.indexOf(it) - order.indexOf(fits)) } ?: "small"
    }

    private fun show(context: Context, ids: IntArray) {
        if (ids.isEmpty()) return
        val widgets = AppWidgetManager.getInstance(context)
        val data = WidgetStore.data(context, kind)
        var soonest: Double? = null
        var stop: Double? = null
        for (id in ids) {
            val options = widgets.getAppWidgetOptions(id)
            // Held upright, the narrowest width and the largest height are what is on the screen.
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH).takeIf { it > 0 } ?: 160
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).takeIf { it > 0 } ?: 160
            val tree = Code.tree(kind, listOf("small", "medium", "large").indexOf(size(width, height)), data)
            tree.refresh?.takeIf { it > 0 }?.let { soonest = minOf(it, soonest ?: it) }
            reached(tree.nodes)?.let { stop = minOf(it, stop ?: it) }
            val show = Show(context, tap = { action -> broadcast(context, TAP, action) }, open = { url -> starting(context, url) })
            widgets.updateAppWidget(id, show.widget(tree, width.toFloat(), height.toFloat(), if (fullBleed) 0f else 14f, name))
        }
        val later = broadcast(context, AGAIN, "")
        val alarms = context.getSystemService(AlarmManager::class.java)
        // Not exact and not waking the phone: a widget is looked at when the phone is awake anyway. Drawn again when a
        // clock reaches its moment too, to leave it standing there.
        val again = listOfNotNull(soonest?.let { System.currentTimeMillis() + (maxOf(it, 5.0) * 60_000).toLong() }, stop?.let { (it * 1000).toLong() }).minOrNull()
        again?.let { alarms.set(AlarmManager.RTC, it, later) } ?: alarms.cancel(later)
    }

    /** The first moment a clock in these is still counting down to. */
    private fun reached(all: List<Node>): Double? = all.mapNotNull { n ->
        when (n) {
            is Node.Clock -> n.moment.takeIf { it * 1000 > System.currentTimeMillis() }
            is Node.Group -> reached(n.inside)
            is Node.Ring -> reached(n.inside)
            is Node.Button -> reached(n.inside)
            is Node.Link -> reached(n.inside)
            else -> null
        }
    }.minOrNull()

    private fun broadcast(context: Context, what: String, action: String): PendingIntent {
        val intent = Intent(context, javaClass).setAction(what).setData(Uri.parse("blood-widget://$kind/${Uri.encode(action)}")).putExtra("action", action)
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
    private fun starting(context: Context, url: String): PendingIntent =
        PendingIntent.getActivity(context, 0, opening(context, url), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
}
