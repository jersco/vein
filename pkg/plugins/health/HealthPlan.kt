package blood

// What `sync` does with what Health holds: which of it to take out, and which of the app's entries to write. Rules with
// nothing of Health Connect in them, tested by scripts/test/health-test.sh. HealthPlan.swift has the same for iPhone.

/** Something Health holds: one record. `id` is the entry it was written for, and "" where `sync` did not write it.
 *  `mark` is what `sync` knew of it then. `mine` is whether this app wrote it. */
internal class HealthHeld<K>(val id: String, val mark: Int, val kinds: Set<K>, val mine: Boolean = true)

/** An entry the app has. */
internal class HealthWanted<K>(val id: String, val mark: Int, val kinds: Set<K>)

internal class HealthPlan(val remove: List<Int>, val write: List<Int>)

/** `may` are the kinds the app may write now. What is right is in neither list: the same mark, holding just those of its
 *  kinds that may be written. A kind the person refused is neither written nor taken out, and nothing is written again
 *  for it. What another app wrote is never named. */
internal fun <K> healthPlan(held: List<HealthHeld<K>>, wanted: List<HealthWanted<K>>, may: Set<K>): HealthPlan {
    val byId = wanted.associateBy { it.id }
    val right = HashSet<String>()
    val remove = ArrayList<Int>()
    held.forEachIndexed { at, one ->
        val kinds = one.kinds.filterTo(HashSet()) { it in may }
        if (!one.mine || kinds.isEmpty()) return@forEachIndexed
        val want = byId[one.id]
        // The first of two copies stays.
        if (want != null && want.mark == one.mark && kinds == want.kinds.filterTo(HashSet()) { it in may } && right.add(one.id)) return@forEachIndexed
        remove.add(at)
    }
    return HealthPlan(remove, wanted.indices.filter { i -> wanted[i].kinds.any { it in may } && wanted[i].id !in right })
}
