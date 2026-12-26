package blood.widget

import android.app.PendingIntent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import blood.Symbols
import blood.WidgetStore
import blood.icon

/**
 * One kind's control in Quick Settings. vein writes a subclass of this for each, which the manifest names. Android asks
 * it what it shows each time the settings are pulled down, with or without the app running.
 */
open class BloodTile(private val kind: String, private val name: String) : TileService() {
    override fun onStartListening() = show()
    override fun onClick() {
        val before = WidgetStore.data(this, kind)
        val tree = Code.tree(kind, CONTROL, before)
        val shown = tree.control ?: return
        val address = tree.opens
        if (address != null) {
            // Opening the app waits for the phone to be unlocked.
            if (isLocked) unlockAndRun { open(address) } else open(address)
            return
        }
        WidgetStore.set(this, kind, Code.after(kind, shown.action, before), byWidget = true)
        WidgetStore.redraw(this)
        show()
    }

    /** Closes Quick Settings and opens the app at `address`. */
    private fun open(address: String) {
        val intent = opening(this, address)
        if (Build.VERSION.SDK_INT >= 34) startActivityAndCollapse(PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        // The only way there was before Android 14.
        else @Suppress("DEPRECATION", "StartActivityAndCollapseDeprecated") startActivityAndCollapse(intent)
    }

    private fun show() {
        val tile = qsTile ?: return
        val shows = Code.control(kind, WidgetStore.data(this, kind))
        tile.label = name
        // A button is never lit.
        tile.state = if (shows == null) Tile.STATE_UNAVAILABLE else if (shows.on == true) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.contentDescription = listOf(name, shows?.words ?: "").filter { it.isNotEmpty() }.joinToString(", ")
        if (Build.VERSION.SDK_INT >= 29) tile.subtitle = shows?.words
        shows?.let { Symbols(this).icon(it.symbol, 96) }?.let { tile.icon = it }
        tile.updateTile()
    }
}
