package blood

import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.PersistableBundle

/**
 * The app's things in the launcher's search. The one way in that a stock launcher shows is a shortcut, so each item is
 * one, and Android allows an app only a few: see docs/device.md.
 */
class SearchPlugin : Plugin(), SearchCalls {
    private val manager by lazy { context.getSystemService(ShortcutManager::class.java) }
    // What an app may have, less what its manifest takes and the four quick actions of `shortcuts`.
    private val room get() = manager.maxShortcutCountPerActivity - manager.manifestShortcuts.size - 4

    private fun mine() = manager.dynamicShortcuts.filter { it.id.startsWith(PREFIX) }

    override suspend fun here() = SearchEvent.Here(true)

    override suspend fun add(items: List<SearchItem>) {
        // Of two with one place the later one, and of more than there is room for the newest.
        val new = items.associateBy { PREFIX + it.at }.entries.toList().takeLast(room)
        val ids = new.map { it.key }
        val older = mine().filter { it.id !in ids }.sortedByDescending { it.extras?.getLong(ADDED) ?: 0L }
        forget(older.drop(room - new.size).map { it.id })
        // One the person put on a home screen and the app then removed comes back to life.
        manager.enableShortcuts(ids)
        val now = System.currentTimeMillis()
        val icon = Icon.createWithResource(context, context.applicationInfo.icon)
        val added = manager.addDynamicShortcuts(new.mapIndexed { i, (id, item) ->
            // The same scheme an iPhone's hit comes with, which goes to `sui.addresses` and nowhere else.
            val open = Intent(context, BloodActivity::class.java).setAction(Intent.ACTION_VIEW).setData(Uri.parse("vein-search:" + item.at))
            ShortcutInfo.Builder(context, id).setShortLabel(item.title.ifEmpty { item.at })
                .setLongLabel(listOf(item.title.ifEmpty { item.at }, item.text).filter { it.isNotEmpty() }.joinToString(", "))
                .setLongLived(true).setIcon(icon).setIntent(open).setExtras(PersistableBundle().apply { putLong(ADDED, now + i) })
                // Behind the quick actions in the icon's menu.
                .setRank(100 + new.size - i).build()
        })
        if (!added) throw Failure("busy", "Android takes no more changes to the phone's search until the app is opened.")
    }

    override suspend fun remove(at: List<String>) = take(at.map { PREFIX + it })

    override suspend fun clear() = take(mine().map { it.id } + manager.pinnedShortcuts.map { it.id }.filter { it.startsWith(PREFIX) })

    // The launcher's search keeps a long-lived one unless it is told this way, which Android 10 does not have.
    private fun forget(ids: List<String>) =
        if (Build.VERSION.SDK_INT >= 30) manager.removeLongLivedShortcuts(ids) else manager.removeDynamicShortcuts(ids)

    private fun take(ids: List<String>) {
        forget(ids)
        // One the person put on a home screen stays there, and only says it is gone.
        val pinned = manager.pinnedShortcuts.map { it.id }.filter { it in ids }
        if (pinned.isNotEmpty()) manager.disableShortcuts(pinned)
    }

    private companion object {
        const val PREFIX = "vein-search:"
        const val ADDED = "blood.added"
    }
}
