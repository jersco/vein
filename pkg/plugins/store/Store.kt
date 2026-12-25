package blood

import android.app.AlertDialog
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.ConsumeParams
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import java.math.BigDecimal
import java.math.RoundingMode
import java.text.NumberFormat
import java.util.Currency
import kotlin.math.max
import org.json.JSONObject
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** Google Play's billing. While you develop, the practice products of app.json stand in for it. */
class StorePlugin : Plugin(), StoreCalls {
    private val practice by lazy { native.config.optJSONArray("store")?.let { l -> List(l.length()) { Practice(l.getJSONObject(it)) } } ?: emptyList() }
    private val kept by lazy { context.getSharedPreferences("vein.practice", Context.MODE_PRIVATE) }
    private val practiced get() = (kept.getStringSet("owned", null) ?: emptySet()).filter { id -> practice.any { it.id == id && !it.consumable } }
    /** Practice payments that are not finished, each written "payment|product". */
    private val owed get() = (kept.getStringSet("owed", null) ?: emptySet()).map { StorePurchased(it.substringAfter('|'), it.substringBefore('|'), confirmed = true) }
        .filter { p -> practice.any { it.id == p.product && it.consumable } }
    private val saved by lazy { context.getSharedPreferences("vein.store", Context.MODE_PRIVATE) }
    /** What the app has said is used up is kept, so that what comes before it says so again is treated right. */
    private val rules by lazy { StoreRules(saved.getStringSet("consumables", null)?.toSet() ?: emptySet()) }

    private val found = HashMap<String, ProductDetails>()
    /** The purchase whose sheet is open. */
    private var buying: Pair<String, Continuation<StoreEvent>>? = null
    /** What the app was last told it owns. Null until it asks. */
    private var told: List<String>? = null
    private val waiting = ArrayList<(BillingResult) -> Unit>()
    private var client: BillingClient? = null

    private fun play() = client ?: BillingClient.newBuilder(context.applicationContext)
        .setListener { result, purchases -> changed(result, purchases.orEmpty()) }
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().enablePrepaidPlans().build())
        .enableAutoServiceReconnection()
        .build().also { client = it }

    /** Runs `then` once Google Play answers, or `not` with why it does not. */
    private fun connected(not: (BillingResult) -> Unit, then: (BillingClient) -> Unit) {
        val play = play()
        // Not `isReady`: with reconnection on it says yes before anything has connected, and a question asked then is never answered.
        if (play.connectionState == BillingClient.ConnectionState.CONNECTED) return then(play)
        waiting.add { if (it.responseCode == BillingResponseCode.OK) then(play) else not(it) }
        if (waiting.size > 1) return
        play.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) { val all = waiting.toList(); waiting.clear(); all.forEach { it(result) } }
            override fun onBillingServiceDisconnected() {}
        })
    }

    private fun why(r: BillingResult): Failure {
        val words = r.debugMessage.ifEmpty { "code ${r.responseCode}" }
        return when (r.responseCode) {
            BillingResponseCode.USER_CANCELED -> Failure("cancelled", "Cancelled.")
            BillingResponseCode.BILLING_UNAVAILABLE, BillingResponseCode.SERVICE_UNAVAILABLE, BillingResponseCode.SERVICE_DISCONNECTED,
            BillingResponseCode.NETWORK_ERROR, BillingResponseCode.FEATURE_NOT_SUPPORTED -> Failure("unavailable", "Google Play cannot be used here: $words")
            BillingResponseCode.ITEM_UNAVAILABLE -> Failure("missing", "Google Play does not offer this here: $words")
            else -> Failure("failed", "Google Play: $words")
        }
    }

    /** Asks Play about `ids`, one-time products and subscriptions each on their own, which is all it allows. */
    private fun ask(ids: List<String>, not: (BillingResult) -> Unit, then: () -> Unit) {
        if (ids.isEmpty()) return then()
        connected(not) { play ->
            var left = 2
            var bad: BillingResult? = null
            for (type in KINDS) {
                val asked = QueryProductDetailsParams.newBuilder()
                    .setProductList(ids.map { QueryProductDetailsParams.Product.newBuilder().setProductId(it).setProductType(type).build() }).build()
                play.queryProductDetailsAsync(asked) { r, answer ->
                    context.mainExecutor.execute {
                        if (r.responseCode == BillingResponseCode.OK) answer.productDetailsList.forEach { found[it.productId] = it } else bad = r
                        if (--left == 0) bad.let { if (it != null && ids.none { id -> id in found }) not(it) else then() }
                    }
                }
            }
        }
    }

    /** Every purchase the person has at Play now, those that wait for a yes and those not used up among them. */
    private fun atPlay(not: (BillingResult) -> Unit, then: (List<StorePurchased>) -> Unit) {
        connected(not) { play ->
            val all = ArrayList<StorePurchased>()
            var left = 2
            var bad: BillingResult? = null
            for (type in KINDS) play.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(type).build()) { r, list ->
                context.mainExecutor.execute {
                    if (r.responseCode != BillingResponseCode.OK) bad = r else all.addAll(list.flatMap(::read))
                    if (--left == 0) bad.let { if (it != null) not(it) else then(all) }
                }
            }
        }
    }

    private fun read(p: Purchase) = p.products.map { StorePurchased(it, p.purchaseToken, p.quantity.toLong(), p.purchaseState != Purchase.PurchaseState.PURCHASED, p.isAcknowledged) }

    private fun paid(p: StorePurchased) = StoreEvent.Paid(StorePurchase(p.product, p.payment, p.payment, p.count))

    /** Receives what is kept, tells what is paid, and says what the person keeps at Play. */
    private fun sort(all: List<StorePurchased>, again: Boolean = false): List<String> {
        val seen = rules.see(all, again)
        // Google gives the money back after three days for a purchase that nobody confirmed.
        for (token in seen.confirm) client?.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(token).build()) {}
        for (p in seen.paid) emit(paid(p))
        return seen.owned
    }

    private fun changed(r: BillingResult, purchases: List<Purchase>) {
        val all = purchases.flatMap(::read)
        val open = buying
        if (open == null) { sort(all); return retell() }
        buying = null
        val (id, answer) = open
        when {
            r.responseCode == BillingResponseCode.ITEM_ALREADY_OWNED -> have(id, answer)
            r.responseCode != BillingResponseCode.OK -> answer.resumeWithException(why(r))
            else -> {
                val sale = rules.sale(id, all)
                sort(all)
                if (sale == StoreSale.Unknown) have(id, answer) else sold(id, sale, answer)
            }
        }
    }

    /** Play says that the person has `id`: for what is used up, that is a payment that was never finished. */
    private fun have(id: String, answer: Continuation<StoreEvent>) = atPlay({ answer.resumeWithException(why(it)) }) { sold(id, rules.sale(id, it), answer) }

    private fun sold(id: String, sale: StoreSale, answer: Continuation<StoreEvent>) = when (sale) {
        is StoreSale.Paid -> answer.resume(paid(sale.purchase))
        StoreSale.Waiting -> answer.resume(StoreEvent.Pending(id))
        StoreSale.Kept -> answer.resume(StoreEvent.Bought(id))
        StoreSale.Unknown -> if (id in rules.listed) answer.resumeWithException(Failure("failed", "Google Play names no payment for $id yet. Call `store.consumables` to ask again.")) else answer.resume(StoreEvent.Bought(id))
    }

    /** Tells the app what it owns, if that changed outside of it: approved by a parent, renewed, ended or refunded. */
    private fun retell() {
        atPlay({}) { all ->
            val now = sort(all) + practiced
            if (now != told) { told = now; emit(StoreEvent.Owned(now)) }
        }
    }
    override fun active(on: Boolean) { if (on && client != null) retell() }

    override suspend fun products(ids: List<String>): StoreEvent {
        // Practice products need no shop, so what is known of them is answered even where there is none.
        find(ids.filter { id -> practice.none { it.id == id } })?.let { bad -> if (ids.none { id -> practice.any { it.id == id } }) throw why(bad) }
        return StoreEvent.Products(ids.mapNotNull { id -> practice.find { it.id == id }?.offer(id in practiced) ?: found[id]?.let { offer(it).product } })
    }
    override suspend fun buy(id: String): StoreEvent {
        practice.find { it.id == id }?.let { p ->
            rules.refusal(id, p.consumable)?.let { throw Failure("failed", it) }
            // As at Play: a payment that was never finished is what there is to have.
            val unfinished = rules.sale(id, owed)
            return if (unfinished is StoreSale.Paid) paid(unfinished.purchase) else rehearse(p)
        }
        find(listOf(id))?.let { throw why(it) }
        val product = found[id] ?: throw Failure("missing", "Google Play has no product $id.")
        val play = suspendCoroutine<BillingClient> { c -> connected({ c.resumeWithException(why(it)) }) { c.resume(it) } }
        if (buying != null) throw Failure("failed", "Another purchase is already open.")
        return suspendCoroutine { c ->
            val params = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product)
            offer(product).token?.let { params.setOfferToken(it) }
            buying = id to c
            val r = play.launchBillingFlow(activity, BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(params.build())).build())
            // The sheet did not open, so no listener hears of it.
            if (r.responseCode != BillingResponseCode.OK) {
                buying = null
                if (r.responseCode == BillingResponseCode.ITEM_ALREADY_OWNED) have(id, c) else c.resumeWithException(why(r))
            }
        }
    }
    override suspend fun owned(): StoreEvent = mine()
    override suspend fun restore(): StoreEvent = mine()
    override suspend fun consumables(ids: List<String>): StoreEvent {
        rules.listed = ids.toSet()
        saved.edit().putStringSet("consumables", ids.toSet()).apply()
        for (p in rules.see(owed.filter { it.product in rules.listed }, again = true).paid) emit(paid(p))
        return mine(again = true)
    }
    override suspend fun finish(payment: String): StoreEvent {
        if (payment.startsWith("practice-")) {
            kept.edit().putStringSet("owed", (kept.getStringSet("owed", null) ?: emptySet()).filterNot { it.substringBefore('|') == payment }.toSet()).apply()
            rules.finished(payment, true)
            return StoreEvent.Finished(payment)
        }
        val play = suspendCoroutine<BillingClient> { c -> connected({ c.resumeWithException(why(it)) }) { c.resume(it) } }
        return suspendCoroutine { c ->
            play.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(payment).build()) { r, _ ->
                context.mainExecutor.execute {
                    // What Play does not know was used up before.
                    if (rules.finished(payment, r.responseCode == BillingResponseCode.OK, r.responseCode == BillingResponseCode.ITEM_NOT_OWNED)) c.resume(StoreEvent.Finished(payment))
                    else c.resumeWithException(why(r))
                }
            }
        }
    }

    private suspend fun mine(again: Boolean = false): StoreEvent = suspendCoroutine { c ->
        val answer = { ids: List<String> ->
            val all = ids + practiced
            told = all
            c.resume(StoreEvent.Owned(all))
        }
        atPlay({ if (practice.isEmpty()) c.resumeWithException(why(it)) else answer(emptyList()) }) { answer(sort(it, again)) }
    }
    /** Null when Play answered about `ids`, and what it said when it did not and none of them is known. */
    private suspend fun find(ids: List<String>): BillingResult? = suspendCoroutine { c -> ask(ids, { c.resume(it) }) { c.resume(null) } }

    /** What the app is told about a product of Play's, and what buying it takes. */
    private fun offer(p: ProductDetails): Offer {
        // Play lists only the offers this person can still have: one that starts free is the one to show.
        val plans = p.subscriptionOfferDetails.orEmpty()
        val plan = plans.firstOrNull { it.pricingPhases.pricingPhaseList.first().priceAmountMicros == 0L }
            ?: plans.firstOrNull { it.offerId == null } ?: plans.firstOrNull()
        if (plan == null) {
            val once = p.oneTimePurchaseOfferDetails
            return Offer(StoreProduct(p.productId, p.name, p.description, once?.formattedPrice.orEmpty(), "", "", null), once?.offerToken?.ifEmpty { null })
        }
        val phases = plan.pricingPhases.pricingPhaseList
        val paid = phases.last()
        val period = span(paid.billingPeriod).second
        val free = phases.first().takeIf { it.priceAmountMicros == 0L && phases.size > 1 }
        val trial = free?.let { f -> span(f.billingPeriod).let { StoreTrial((it.first * max(1, f.billingCycleCount)).toLong(), it.second) } }
        val monthly = if (period != "year") "" else money(BigDecimal(paid.priceAmountMicros).movePointLeft(6).divide(BigDecimal(12 * span(paid.billingPeriod).first), 2, RoundingMode.DOWN), paid.priceCurrencyCode)
        return Offer(StoreProduct(p.productId, p.name, p.description, paid.formattedPrice, period, monthly, trial), plan.offerToken)
    }

    private suspend fun rehearse(p: Practice): StoreEvent = suspendCoroutine { c ->
        AlertDialog.Builder(activity).setTitle("Practice purchase")
            .setMessage("${p.name}, ${money(p.price, p.currency)}${if (p.period == "") "" else " a ${p.period}"}.\nThis is a development build, so no money moves.")
            .setPositiveButton("Buy") { _, _ ->
                if (p.consumable) {
                    val made = StorePurchased(p.id, "practice-${java.util.UUID.randomUUID()}", confirmed = true)
                    kept.edit().putStringSet("owed", (kept.getStringSet("owed", null) ?: emptySet()) + "${made.payment}|${p.id}").apply()
                    c.resume(paid((rules.sale(p.id, listOf(made)) as StoreSale.Paid).purchase))
                } else {
                    kept.edit().putStringSet("owned", (practiced + p.id).toSet()).apply()
                    c.resume(StoreEvent.Bought(p.id))
                }
            }
            .setNeutralButton("Fail") { _, _ -> c.resumeWithException(Failure("failed", "The practice purchase failed, as you asked.")) }
            .setNegativeButton("Cancel") { d, _ -> d.cancel() }
            .setOnCancelListener { c.resumeWithException(Failure("cancelled", "Cancelled.")) }.show()
    }

    private class Offer(val product: StoreProduct, val token: String?)

    private class Practice(o: JSONObject) {
        val id: String = o.getString("id"); val name: String = o.optString("name", id); val about: String = o.optString("about"); val period: String = o.optString("period")
        val price = BigDecimal(o.get("price").toString())
        val currency: String = o.optString("currency", "USD")
        val consumable: Boolean = o.optBoolean("consumable")
        /** "3 days". */
        private val trial = o.optString("trial").split(' ').let { if (it.size == 2) (it[0].toIntOrNull() ?: 0) to it[1].removeSuffix("s") else 0 to "" }
        fun offer(had: Boolean): StoreProduct {
            val (count, unit) = if (had) 0 to "" else trial
            val monthly = if (period == "year") money(price.divide(BigDecimal(12), 2, RoundingMode.DOWN), currency) else ""
            return StoreProduct(id, name, about, money(price, currency), period, monthly, if (count > 0) StoreTrial(count.toLong(), unit) else null)
        }
    }
}

private val KINDS = listOf(BillingClient.ProductType.INAPP, BillingClient.ProductType.SUBS)

private fun money(x: BigDecimal, currency: String): String = NumberFormat.getCurrencyInstance().also { it.currency = Currency.getInstance(currency) }.format(x)

/** How many of which unit "P1Y", "P3M" or "P7D" is. A week written as seven days is a week. */
private fun span(iso: String): Pair<Int, String> {
    val (n, letter) = Regex("P(\\d+)([DWMY])").find(iso)?.destructured ?: return 1 to "period"
    val count = n.toInt()
    return when (letter) {
        "Y" -> count to "year"
        "M" -> count to "month"
        "W" -> count to "week"
        else -> if (count % 7 == 0) count / 7 to "week" else count to "day"
    }
}
