// What a purchase is told as, one thing after another, as Google Play reports them:
// pkg/plugins/store/StoreRules.kt. The App Store's are in Rules.swift.
import blood.*

private fun check(yes: Boolean, what: () -> String = { "" }) { if (!yes) throw AssertionError(what()) }
private fun one(payment: String, product: String = "coins", count: Long = 1, pending: Boolean = false, confirmed: Boolean = false) = StorePurchased(product, payment, count, pending, confirmed)
private fun StoreSeen.payments() = paid.map { it.payment }
private fun coins() = StoreRules(setOf("coins"))

fun main() {
    // Bought: the answer to `buy` is the payment, never "kept", and nothing is received as kept.
    var rules = coins()
    check(rules.sale("coins", listOf(one("a"))) == StoreSale.Paid(one("a")))
    var seen = rules.see(listOf(one("a")))
    check(seen.confirm.isEmpty() && seen.owned.isEmpty() && seen.paid.isEmpty()) { "told twice: $seen" }

    // Told again on each `consumables`, not each time the app comes back to the screen.
    check(rules.see(listOf(one("a")), again = true).payments() == listOf("a"))
    check(rules.see(listOf(one("a")), again = true).payments() == listOf("a"))
    check(rules.see(listOf(one("a"))).payments().isEmpty())

    // The app is killed between Paid and finish, or between giving and finish: the next run is told the same payment.
    rules = coins()
    check(rules.see(listOf(one("a")), again = true).payments() == listOf("a"))
    rules = coins()
    check(rules.see(listOf(one("a")), again = true).payments() == listOf("a"))
    rules = coins()
    check(rules.see(listOf(one("a"))).payments() == listOf("a")) { "what arrives by itself in a new run is told" }

    // Consuming fails: nothing changes. It is told at the next `consumables` and not before.
    rules = coins()
    rules.see(listOf(one("a")))
    check(!rules.finished("a", ok = false))
    check(rules.see(listOf(one("a"))).payments().isEmpty())
    check(rules.see(listOf(one("a")), again = true).payments() == listOf("a"))
    check(rules.finished("a", ok = true))
    // What Play does not know was used up before: finished, not failed.
    check(rules.finished("a", ok = false, gone = true))

    // Bought twice quickly: Play says the person has it, and the same payment is the answer. After finish, a new one.
    rules = coins()
    val first = rules.sale("coins", listOf(one("a")))
    check(rules.sale("coins", listOf(one("a"))) == first)
    rules.finished("a", ok = true)
    check(rules.sale("coins", listOf(one("b"))) == StoreSale.Paid(one("b")))

    // Two at once are one payment of two.
    check(coins().see(listOf(one("a", count = 2))).paid.single().count == 2L)

    // Waiting for somebody's yes is never paid. Approved, it is told once.
    rules = coins()
    check(rules.sale("coins", listOf(one("a", pending = true))) == StoreSale.Waiting)
    seen = rules.see(listOf(one("a", pending = true)), again = true)
    check(seen.paid.isEmpty() && seen.owned.isEmpty() && seen.confirm.isEmpty())
    check(rules.see(listOf(one("a"))).payments() == listOf("a"))
    check(rules.see(listOf(one("a"))).payments().isEmpty())

    // Bought before the app named it: Android cannot know, so it is received as kept. Named later, the payment is there.
    rules = StoreRules()
    check(rules.sale("coins", listOf(one("a"))) == StoreSale.Kept)
    seen = rules.see(listOf(one("a")))
    check(seen.confirm == listOf("a") && seen.owned == listOf("coins") && seen.paid.isEmpty())
    rules.listed = setOf("coins")
    seen = rules.see(listOf(one("a", confirmed = true)), again = true)
    check(seen.payments() == listOf("a") && seen.owned.isEmpty() && seen.confirm.isEmpty())

    // What is kept is received once and never paid, beside what is used up.
    seen = coins().see(listOf(one("a"), one("p", product = "pro"), one("q", product = "old", confirmed = true)))
    check(seen.confirm == listOf("p") && seen.owned == listOf("pro", "old") && seen.payments() == listOf("a"))

    // The shop names no purchase of it.
    check(coins().sale("coins", emptyList()) == StoreSale.Unknown)

    // A practice product says what it is, so a forgotten list stops before the sheet.
    check(StoreRules().refusal("coins", consumable = true)!!.contains("store.consumables"))
    check(coins().refusal("coins", consumable = true) == null)
    check(coins().refusal("coins", consumable = false) != null)
    check(StoreRules().refusal("pro", consumable = false) == null)
    println("✓ store rules, Android")
}
