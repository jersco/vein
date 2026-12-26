package blood

import android.content.pm.ShortcutManager

/**
 * Android gives an app's icon only so many shortcuts, and plugins that know nothing of each other share them. This says
 * who gets what: the icon's menu keeps [MENU] places, and a plugin that puts other things among them starts their ids
 * with [ASIDE] and has what is left.
 */
object IconShortcuts {
    const val MENU = 4
    const val ASIDE = "blood-aside:"

    /** The ids of the menu's own shortcuts, which whoever sets the menu replaces. */
    fun menu(manager: ShortcutManager) = manager.dynamicShortcuts.map { it.id }.filterNot { it.startsWith(ASIDE) }
    /** How many there is room for beside the menu and what the manifest lists. */
    fun room(manager: ShortcutManager) = manager.maxShortcutCountPerActivity - manager.manifestShortcuts.size - MENU
}
