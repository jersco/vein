package blood

import android.content.Intent
import android.net.Uri
import com.revenuecat.purchases.CustomerInfo
import com.revenuecat.purchases.Offering
import com.revenuecat.purchases.Offerings
import com.revenuecat.purchases.Package
import com.revenuecat.purchases.PeriodType
import com.revenuecat.purchases.PurchaseParams
import com.revenuecat.purchases.Purchases
import com.revenuecat.purchases.PurchasesConfiguration
import com.revenuecat.purchases.PurchasesError
import com.revenuecat.purchases.getCustomerInfoWith
import com.revenuecat.purchases.getOfferingsWith
import com.revenuecat.purchases.interfaces.UpdatedCustomerInfoListener
import com.revenuecat.purchases.logInWith
import com.revenuecat.purchases.logOutWith
import com.revenuecat.purchases.models.Period
import com.revenuecat.purchases.purchaseWith
import com.revenuecat.purchases.restorePurchasesWith
import java.util.Date
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** RevenueCat's own kit. What it says went wrong goes on with its error number, which `revenuecat.heard` reads. */
class RevenuecatPlugin : Plugin(), RevenuecatCalls {
    private var found: Offerings? = null

    private fun kit(): Purchases {
        if (!Purchases.isConfigured) throw Failure("failed", "Call revenuecat.configure first.")
        return Purchases.sharedInstance
    }
    private fun <T> Continuation<T>.no(e: PurchasesError) = resumeWithException(revenuecatFailure(e))

    override fun end() { if (Purchases.isConfigured) Purchases.sharedInstance.updatedCustomerInfoListener = null }

    override suspend fun configure(configuration: RevenuecatConfiguration) {
        if (configuration.google.isEmpty()) throw Failure("unavailable", "revenuecat.configure has no google key.")
        val making = PurchasesConfiguration.Builder(context.applicationContext, configuration.google)
        if (configuration.appUserId.isNotEmpty()) making.appUserID(configuration.appUserId)
        Purchases.configure(making.build())
        // Says what there is at once, when something is kept, and then each change.
        Purchases.sharedInstance.updatedCustomerInfoListener = UpdatedCustomerInfoListener { emit(RevenuecatEvent.CustomerInfo(revenuecatRead(it))) }
    }
    override suspend fun refused(words: String): RevenuecatEvent = throw Failure("failed", words)

    private suspend fun fetch(): Offerings = suspendCoroutine { c ->
        kit().getOfferingsWith({ c.no(it) }) { found = it; c.resume(it) }
    }
    override suspend fun offerings(): RevenuecatEvent {
        val all = fetch()
        return RevenuecatEvent.Offerings(RevenuecatOfferings(all.current?.let(::read), all.all.values.sortedBy { it.identifier }.map(::read)))
    }
    override suspend fun purchase(offering: String, `package`: String): RevenuecatEvent {
        val one = (found ?: fetch()).all[offering]?.availablePackages?.firstOrNull { it.identifier == `package` }
            ?: throw Failure("missing", "RevenueCat offers no package $`package` in $offering.")
        val kit = kit()
        return suspendCoroutine { c ->
            kit.purchaseWith(PurchaseParams.Builder(activity, one).build(), { error, cancelled ->
                if (cancelled) c.resume(RevenuecatEvent.Cancelled) else c.no(error)
            }) { _, info -> c.resume(RevenuecatEvent.Purchased(one.product.id, revenuecatRead(info))) }
        }
    }
    private fun told(c: Continuation<RevenuecatEvent>, info: CustomerInfo) = c.resume(RevenuecatEvent.CustomerInfo(revenuecatRead(info)))
    override suspend fun restore(): RevenuecatEvent = suspendCoroutine { c -> kit().restorePurchasesWith({ c.no(it) }) { told(c, it) } }
    override suspend fun customerInfo(): RevenuecatEvent = suspendCoroutine { c -> kit().getCustomerInfoWith({ c.no(it) }) { told(c, it) } }
    override suspend fun logIn(appUserId: String): RevenuecatEvent = suspendCoroutine { c -> kit().logInWith(appUserId, { c.no(it) }) { info, _ -> told(c, info) } }
    override suspend fun logOut(): RevenuecatEvent = suspendCoroutine { c -> kit().logOutWith({ c.no(it) }) { told(c, it) } }
    override suspend fun setAttributes(attributes: List<RevenuecatAttribute>) { kit().setAttributes(attributes.associate { it.key to it.value }) }
    override suspend fun manageSubscriptions() {
        val info = suspendCoroutine { c -> kit().getCustomerInfoWith({ c.no(it) }) { c.resume(it) } }
        val page = info.managementURL ?: Uri.parse("https://play.google.com/store/account/subscriptions?package=${context.packageName}")
        activity.startActivity(Intent(Intent.ACTION_VIEW, page))
    }

    private fun read(offering: Offering) = RevenuecatOffering(offering.identifier, offering.serverDescription, offering.availablePackages.map { read(it, offering) })
    private fun read(one: Package, offering: Offering): RevenuecatPackage {
        val store = one.product
        val every = store.period
        val long = every != null && (every.unit == Period.Unit.YEAR || (every.unit == Period.Unit.MONTH && every.value > 1))
        // Play names only the offers this person can still have.
        val free = store.defaultOption?.freePhase
        val product = RevenuecatProduct(store.id, store.name, store.description, store.price.formatted, every?.let { read(it, 1) },
            if (long) store.formattedPricePerMonth().orEmpty() else "", free?.let { read(it.billingPeriod, it.billingCycleCount ?: 1) })
        return RevenuecatPackage(one.identifier, offering.identifier, product)
    }
    private fun read(period: Period, times: Int): RevenuecatPeriod {
        val count = (period.value * maxOf(times, 1)).toLong()
        return RevenuecatPeriod(count, when (period.unit) { Period.Unit.DAY -> "day"; Period.Unit.WEEK -> "week"; Period.Unit.MONTH -> "month"; Period.Unit.YEAR -> "year"; else -> "period" })
    }
}

// `revenuecat_ui` tells of the same things, so these two are the module's.

/** What their kit says went wrong, with its error number. */
internal fun revenuecatFailure(e: PurchasesError) = Failure("failed", listOfNotNull(e.message, e.underlyingErrorMessage).joinToString(" "), e.code.code.toString())
internal fun revenuecatRead(info: CustomerInfo): RevenuecatCustomerInfo {
    fun seconds(date: Date?) = date?.let { it.time / 1000 } ?: 0L
    val active = info.entitlements.active.values.sortedBy { it.identifier }.map {
        RevenuecatEntitlement(it.identifier, it.productIdentifier, seconds(it.expirationDate), it.willRenew, it.periodType == PeriodType.TRIAL, it.billingIssueDetectedAt != null, it.isSandbox)
    }
    return RevenuecatCustomerInfo(info.originalAppUserId, active, info.activeSubscriptions.sorted(), info.allPurchasedProductIds.sorted(),
        seconds(info.latestExpirationDate), info.managementURL?.toString().orEmpty())
}
