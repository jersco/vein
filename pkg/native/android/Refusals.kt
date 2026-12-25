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
