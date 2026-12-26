package blood

/** One purchase as a shop reports it, with nothing of the phone in it. */
data class StorePurchased(val product: String, val payment: String, val count: Long = 1, val pending: Boolean = false, val confirmed: Boolean = false)

/** What a set of purchases comes to: what the shop is told is received, what the person keeps, and what to tell as paid. */
data class StoreSeen(val confirm: List<String>, val owned: List<String>, val paid: List<StorePurchased>)

/** What a `buy` is answered with. */
sealed class StoreSale {
    object Kept : StoreSale()
    object Waiting : StoreSale()
    data class Paid(val purchase: StorePurchased) : StoreSale()
    /** The shop named no purchase of it. */
    object Unknown : StoreSale()
}

/** Decides what each purchase is told as. `listed` is what the app has said is used up. */
class StoreRules(var listed: Set<String> = emptySet()) {
    /** The payments the app has heard of in this run and not finished. */
    private val told = HashSet<String>()

    /**
     * `again` is the app asking: every payment that is not finished is told. Else only one that has not been told in this
     * run. A purchase that waits for somebody's yes is nothing yet. What is used up is never received as kept, so that
     * Google gives the money back where the app never finishes it.
     */
    fun see(all: List<StorePurchased>, again: Boolean = false): StoreSeen {
        val done = all.filter { !it.pending }
        val (used, kept) = done.partition { it.product in listed }
        val paid = used.filter { told.add(it.payment) || again }
        return StoreSeen(kept.filter { !it.confirmed }.map { it.payment }, kept.map { it.product }.distinct(), paid)
    }

    /** `all` is what the shop says of `product` once its sheet has closed, or once it says that the person has it. */
    fun sale(product: String, all: List<StorePurchased>): StoreSale {
        val of = all.filter { it.product == product }
        val done = of.firstOrNull { !it.pending }
        return when {
            done == null -> if (of.isNotEmpty()) StoreSale.Waiting else StoreSale.Unknown
            product in listed -> { told.add(done.payment); StoreSale.Paid(done) }
            else -> StoreSale.Kept
        }
    }

    /** Why `buy` must not open the sheet, where it is known what is used up: a practice product says so. */
    fun refusal(product: String, consumable: Boolean): String? = when {
        consumable && product !in listed -> "\"$product\" is used up: name it with `store.consumables` before buying it."
        !consumable && product in listed -> "\"$product\" is kept, not used up: take it out of `store.consumables`."
        else -> null
    }

    /** `gone` is the shop knowing no such purchase, so it was used up before. False: nothing changed, and the app hears why. */
    fun finished(payment: String, ok: Boolean, gone: Boolean = false): Boolean {
        if (ok || gone) told.remove(payment)
        return ok || gone
    }
}
