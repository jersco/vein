package blood

import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon

/** Quick actions on the app's icon. Android has nothing like Siri's list of an app's actions. */
class ShortcutsPlugin : Plugin(), ShortcutsCalls {
    private val manager by lazy { context.getSystemService(ShortcutManager::class.java) }

    override suspend fun here() = ShortcutsEvent.Here(true)
    override suspend fun set(actions: List<ShortcutsAction>) {
        // Only its own: `search`'s items are shortcuts too.
        manager.removeDynamicShortcuts(manager.dynamicShortcuts.map { it.id }.filterNot { it.startsWith("vein-search:") })
        manager.addDynamicShortcuts(actions.take(4).mapIndexed { i, it ->
            ShortcutInfo.Builder(context, it.id).setRank(i).setShortLabel(it.title).setLongLabel(it.subtitle.ifEmpty { it.title })
                // Android shows the app's icon, not the symbol.
                .setIcon(Icon.createWithResource(context, context.applicationInfo.icon))
                .setIntent(Intent(context, BloodActivity::class.java).setAction(Intent.ACTION_VIEW).putExtra("blood.shortcut", it.id))
                .build()
        })
    }
    override fun intent(intent: Intent) {
        val id = intent.getStringExtra("blood.shortcut") ?: return
        // Once: Android keeps the intent when it starts the app again, from the list of recent apps too.
        intent.removeExtra("blood.shortcut")
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        emit(ShortcutsEvent.Chosen(id))
    }
}
