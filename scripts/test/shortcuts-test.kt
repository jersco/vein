// `Shortcuts.kt` and `Search.kt` on one icon. Run by scripts/test/shortcuts-test.sh, which stands in for Android.
package blood

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import kotlin.coroutines.Continuation
import kotlin.coroutines.EmptyCoroutineContext
import kotlin.coroutines.startCoroutine
import kotlin.system.exitProcess

// What the two plugins have from the app's side.
open class Plugin {
    lateinit var context: Context
    open fun intent(intent: Intent) {}
    fun emit(event: Any) {}
}
class BloodActivity
// As the tool writes `native.Here` into a build.
enum class NativeHere { Yes, NoneHere }
class Failure(code: String, words: String) : Exception(words)
class ShortcutsAction(val id: String, val title: String, val subtitle: String = "", val symbol: String = "")
sealed class ShortcutsEvent {
    class Here(val here: NativeHere) : ShortcutsEvent()
    class Chosen(val id: String) : ShortcutsEvent()
}
interface ShortcutsCalls {
    suspend fun here(): ShortcutsEvent
    suspend fun set(actions: List<ShortcutsAction>)
}
class SearchItem(val at: String, val title: String, val text: String = "")
sealed class SearchEvent { class Here(val here: NativeHere) : SearchEvent() }
interface SearchCalls {
    suspend fun here(): SearchEvent
    suspend fun add(items: List<SearchItem>)
    suspend fun remove(at: List<String>)
    suspend fun clear()
}

private var failed = false
private fun says(what: String, ok: Boolean) { println((if (ok) "ok   " else "NOT  ") + what); if (!ok) failed = true }
private fun run(block: suspend () -> Unit) {
    var done: Result<Unit>? = null
    block.startCoroutine(Continuation(EmptyCoroutineContext) { done = it })
    done!!.getOrThrow()
}

fun main() {
    val context = Context()
    val menu = ShortcutsPlugin().also { it.context = context }
    val search = SearchPlugin().also { it.context = context }
    fun ids() = context.manager.dynamicShortcuts.map { it.id }
    fun found() = ids().count { it.startsWith(IconShortcuts.ASIDE + "search:") }
    fun actions(vararg names: String) = names.map { ShortcutsAction(it, it) }
    val items = (1..20).map { SearchItem("/items/$it", "Item $it") }
    // A plugin of somebody's own that keeps one beside the menu.
    val theirs = IconShortcuts.ASIDE + "theirs"

    run { menu.set(actions("add", "read")); search.add(items) }
    says("search has what the menu leaves", ids().containsAll(listOf("add", "read")) && found() == 11)
    run { menu.set(actions("add")) }
    says("setting the menu again keeps what search has", "add" in ids() && "read" !in ids() && found() == 11)
    run { search.clear() }
    says("clearing search keeps the menu", ids() == listOf("add"))
    context.manager.addDynamicShortcuts(listOf(ShortcutInfo(theirs)))
    run { menu.set(actions("add")) }
    says("and the menu keeps what a plugin of somebody's own has there", theirs in ids())
    context.manager.removeDynamicShortcuts(listOf(theirs))
    run { search.add(items); menu.set(actions("a", "b", "c", "d", "e")) }
    says("with both full there is a place for all: four and the rest", ids().size == 15 && found() == 11)
    if (failed) exitProcess(1)
}
