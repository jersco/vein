package blood

/** Android does not say that it will not ask for a permission again, and after `NO_MORE` it refuses without showing its
 * question. That answer pauses the app and takes about as long as one from a person, so it is counted instead: each
 * refusal is one step, whether the question was seen or not. */
internal const val NO_MORE = 2

/** What to write down of a permission once Android has answered a request for it, from what was written `before` (0 for
 * nothing). `explain` is Android's `shouldShowRequestPermissionRationale`, true after a first no. A person who twice
 * closed the question without answering counts as `NO_MORE` too: they are sent to the settings, where it works. */
internal fun refusals(before: Int, granted: Boolean, explain: Boolean): Int = when {
    granted -> 0
    explain -> 1
    else -> minOf(before + 1, NO_MORE)
}

/** Android shows one question at a time and answers any other at once, with nothing, as if the person had said no. So
 * they wait here: `show` is called for one, and for the next when `answered` says the first is done with. */
internal class Questions<T>(private val show: (T) -> Unit) {
    private val waiting = ArrayDeque<T>()
    /** The one on screen. */
    var open: T? = null
        private set
    fun ask(one: T) { waiting.add(one); next() }
    /** The one on screen is answered. `then` runs before the next is shown, and may ask more. */
    fun answered(then: (T) -> Unit) {
        val one = open ?: return
        open = null
        then(one)
        next()
    }
    /** The screen they were asked from is gone, and no answer will come. */
    fun drop() { open = null; waiting.clear() }
    private fun next() {
        if (open != null) return
        val one = waiting.removeFirstOrNull() ?: return
        open = one
        show(one)
    }
}
