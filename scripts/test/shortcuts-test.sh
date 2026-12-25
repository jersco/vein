#!/bin/sh
# Android's side of `shortcuts` and `search` on one icon, run on its own: the two plugins as they are, against a
# stand-in for what they use of Android. A machine without a Kotlin compiler says so.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
[ -n "$kotlinc" ] || { echo "not run, no Kotlin compiler (set KOTLINC)"; exit 0; }

cat > "$tmp/content.kt" <<'KT'
package android.content
class Info { val icon = 1 }
class Context {
    val manager = android.content.pm.ShortcutManager()
    val applicationInfo = Info()
    @Suppress("UNCHECKED_CAST") fun <T> getSystemService(of: Class<T>): T = manager as T
}
class Intent(context: Context, of: Class<*>) {
    var flags = 0
    fun setAction(action: String) = this
    fun setData(data: android.net.Uri) = this
    fun putExtra(name: String, value: String) = this
    fun getStringExtra(name: String): String? = null
    fun removeExtra(name: String) {}
    companion object { const val ACTION_VIEW = "view"; const val FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY = 1 }
}
KT
cat > "$tmp/pm.kt" <<'KT'
package android.content.pm
class ShortcutInfo(val id: String) {
    var extras: android.os.PersistableBundle? = null
    class Builder(context: android.content.Context, id: String) {
        private val made = ShortcutInfo(id)
        fun setRank(rank: Int) = this
        fun setShortLabel(words: String) = this
        fun setLongLabel(words: String) = this
        fun setLongLived(yes: Boolean) = this
        fun setIcon(icon: android.graphics.drawable.Icon) = this
        fun setIntent(intent: android.content.Intent) = this
        fun setExtras(extras: android.os.PersistableBundle) = apply { made.extras = extras }
        fun build() = made
    }
}
class ShortcutManager {
    private val dynamic = linkedMapOf<String, ShortcutInfo>()
    val dynamicShortcuts get() = dynamic.values.toList()
    val manifestShortcuts = listOf<ShortcutInfo>()
    val pinnedShortcuts = listOf<ShortcutInfo>()
    val maxShortcutCountPerActivity = 15
    fun addDynamicShortcuts(all: List<ShortcutInfo>): Boolean {
        for (s in all) dynamic[s.id] = s
        // As Android does.
        require(dynamic.size + manifestShortcuts.size <= maxShortcutCountPerActivity) { "Max number of dynamic shortcuts exceeded" }
        return true
    }
    fun removeDynamicShortcuts(ids: List<String>) { for (id in ids) dynamic.remove(id) }
    fun removeLongLivedShortcuts(ids: List<String>) = removeDynamicShortcuts(ids)
    fun removeAllDynamicShortcuts() = dynamic.clear()
    fun enableShortcuts(ids: List<String>) {}
    fun disableShortcuts(ids: List<String>) {}
}
KT
cat > "$tmp/graphics.kt" <<'KT'
package android.graphics.drawable
class Icon { companion object { fun createWithResource(context: android.content.Context, id: Int) = Icon() } }
KT
cat > "$tmp/net.kt" <<'KT'
package android.net
class Uri { companion object { fun parse(words: String) = Uri() } }
KT
cat > "$tmp/os.kt" <<'KT'
package android.os
object Build { object VERSION { const val SDK_INT = 34 } }
class PersistableBundle {
    private val longs = mutableMapOf<String, Long>()
    fun putLong(name: String, value: Long) { longs[name] = value }
    fun getLong(name: String) = longs[name] ?: 0L
}
KT
"$kotlinc" -nowarn -include-runtime -d "$tmp/icon.jar" "$tmp"/*.kt pkg/native/android/IconShortcuts.kt \
  pkg/plugins/shortcuts/Shortcuts.kt pkg/plugins/search/Search.kt scripts/test/shortcuts-test.kt
"${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/icon.jar"
