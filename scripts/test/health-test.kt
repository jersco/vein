// What `health.sync` takes out of Health Connect and writes to it: pkg/plugins/health/HealthPlan.kt. The same cases as
// health-test.swift.
import blood.*

fun main() {
    val may = setOf("protein", "calories", "weight")
    fun check(name: String, held: List<HealthHeld<String>>, wanted: List<HealthWanted<String>>, may: Set<String>, remove: List<Int>, write: List<Int>) {
        val plan = healthPlan(held, wanted, may)
        check(plan.remove == remove && plan.write == write) { "$name: removes ${plan.remove} and writes ${plan.write}, not $remove and $write" }
    }
    val food = setOf("protein", "calories")
    val lunch = HealthHeld("lunch", 1, food)
    val wanted = HealthWanted("lunch", 1, food)
    check("new", listOf(), listOf(wanted), may, remove = listOf(), write = listOf(0))
    check("right is left alone", listOf(lunch), listOf(wanted), may, remove = listOf(), write = listOf())
    check("an edited meal", listOf(lunch), listOf(HealthWanted("lunch", 2, food)), may, remove = listOf(0), write = listOf(0))
    check("gone from the app", listOf(lunch), listOf(), may, remove = listOf(0), write = listOf())
    check("a duplicate", listOf(lunch, lunch), listOf(wanted), may, remove = listOf(1), write = listOf())
    check("one that lost a part", listOf(HealthHeld("lunch", 1, setOf("protein"))), listOf(wanted), may, remove = listOf(0), write = listOf(0))
    check("what `save` wrote", listOf(HealthHeld("", 0, setOf("weight"))), listOf(), may, remove = listOf(0), write = listOf())
    check("another app's, at the same time with the same mark", listOf(HealthHeld("lunch", 1, food, mine = false)), listOf(wanted), may, remove = listOf(), write = listOf(0))
    check("another app's alone", listOf(HealthHeld("", 0, setOf("protein"), mine = false)), listOf(), may, remove = listOf(), write = listOf())

    // Protein refused after it was written: it stays where it is, and nothing is written again for it.
    val less = setOf("calories", "weight")
    val without = HealthHeld("lunch", 1, setOf("calories"))
    check("a refused kind", listOf(without), listOf(wanted), less, remove = listOf(), write = listOf())
    check("a refused kind, edited", listOf(without), listOf(HealthWanted("lunch", 2, food)), less, remove = listOf(0), write = listOf(0))
    // Allowed again: the entry lacks it, so it is written again.
    check("allowed again", listOf(without), listOf(wanted), may, remove = listOf(0), write = listOf(0))
    check("all refused", listOf(HealthHeld("lunch", 1, setOf())), listOf(wanted), setOf(), remove = listOf(), write = listOf())

    // Five thousand, of which every hundredth was edited and every thousandth removed.
    val many = (0 until 5000).map { HealthHeld("$it", 1, setOf("weight")) }
    val now = (0 until 5000).filter { it % 1000 != 999 }.map { HealthWanted("$it", if (it % 100 == 0) 2 else 1, setOf("weight")) }
    val started = System.nanoTime()
    val plan = healthPlan(many, now, may)
    check(plan.remove.size == 55 && plan.write.size == 50) { "5,000: ${plan.remove.size} removed, ${plan.write.size} written" }
    println("✓ health rules, Android (5,000 entries in ${(System.nanoTime() - started) / 1_000_000} ms)")
}
