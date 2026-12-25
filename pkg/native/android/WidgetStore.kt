package blood

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent

/**
 * What the app and its Home Screen widgets both see: each kind's data, and which of it a widget changed. It is here, and
 * not with the widgets, so that the `widgets` plugin is the same whether or not an app has widgets yet.
 */
object WidgetStore {
    private fun store(context: Context) = context.getSharedPreferences("blood.widgets", Context.MODE_PRIVATE)
    fun data(context: Context, kind: String): String = store(context).getString("data.$kind", "") ?: ""
    /** `byWidget` marks a change the app has not heard about yet. */
    @Synchronized fun set(context: Context, kind: String, data: String, byWidget: Boolean) {
        val news = HashSet(store(context).getStringSet("news", emptySet()) ?: emptySet())
        if (byWidget) news.add(kind) else news.remove(kind)
        store(context).edit().putString("data.$kind", data).putStringSet("news", news).apply()
    }
    @Synchronized fun takeNews(context: Context): List<String> {
        val news = store(context).getStringSet("news", emptySet())?.toList().orEmpty()
        if (news.isNotEmpty()) store(context).edit().remove("news").apply()
        return news.sorted()
    }
    /** Has every widget the app has on the Home Screen drawn again. */
    fun redraw(context: Context) {
        val widgets = AppWidgetManager.getInstance(context) ?: return
        for (kind in widgets.getInstalledProvidersForPackage(context.packageName, null)) {
            val shown = widgets.getAppWidgetIds(kind.provider)
            if (shown.isEmpty()) continue
            context.sendBroadcast(Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE).setComponent(kind.provider).putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, shown))
        }
    }
    /** Where `widgets.share_picture` puts what widgets show. */
    fun picture(context: Context, name: String) = java.io.File(context.filesDir, "widgets/picture-${name.replace('/', '-')}")
}
