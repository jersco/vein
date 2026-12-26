package blood

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import com.revenuecat.purchases.CustomerInfo
import com.revenuecat.purchases.Offering
import com.revenuecat.purchases.Offerings
import com.revenuecat.purchases.Purchases
import com.revenuecat.purchases.getCustomerInfoWith
import com.revenuecat.purchases.getOfferingsWith
import com.revenuecat.purchases.ui.revenuecatui.activity.PaywallActivityLauncher
import com.revenuecat.purchases.ui.revenuecatui.activity.PaywallResult
import com.revenuecat.purchases.ui.revenuecatui.activity.PaywallResultHandler
import com.revenuecat.purchases.ui.revenuecatui.customercenter.ShowCustomerCenter
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** RevenueCat's paywall and Customer Center, each an activity of theirs over the app. */
class RevenuecatUiPlugin : Plugin(), RevenuecatUiCalls {
    private fun kit(): Purchases {
        if (!Purchases.isConfigured) throw Failure("failed", "Call revenuecat.configure first.")
        return Purchases.sharedInstance
    }

    override suspend fun paywall(offering: String): RevenuecatUiEvent {
        val kit = kit()
        RevenuecatPaywallActivity.offering = if (offering.isEmpty()) null else suspendCoroutine<Offerings> { c ->
            kit.getOfferingsWith({ c.resumeWithException(revenuecatFailure(it)) }) { c.resume(it) }
        }.all[offering] ?: throw Failure("missing", "RevenueCat has no offering $offering.")
        @Suppress("DEPRECATION")
        return when (val done = visit(Intent(context, RevenuecatPaywallActivity::class.java))?.getParcelableExtra<PaywallResult>("result")) {
            is PaywallResult.Purchased -> RevenuecatUiEvent.Purchased(revenuecatRead(done.customerInfo))
            is PaywallResult.Restored -> RevenuecatUiEvent.Restored(revenuecatRead(done.customerInfo))
            is PaywallResult.Error -> throw revenuecatFailure(done.error)
            PaywallResult.Cancelled, null -> RevenuecatUiEvent.Cancelled
        }
    }
    override suspend fun paywallIfNeeded(entitlement: String, offering: String): RevenuecatUiEvent {
        val kit = kit()
        val info = suspendCoroutine<CustomerInfo> { c -> kit.getCustomerInfoWith({ c.resumeWithException(revenuecatFailure(it)) }) { c.resume(it) } }
        return if (info.entitlements.active.containsKey(entitlement)) RevenuecatUiEvent.NotPresented else paywall(offering)
    }
    override suspend fun customerCenter(): RevenuecatUiEvent {
        kit()
        visit(ShowCustomerCenter().createIntent(context, Unit))
        return RevenuecatUiEvent.Closed
    }
}

/** Their paywall is started from an androidx activity, which the app's is not, so this one stands between. It draws nothing. */
class RevenuecatPaywallActivity : ComponentActivity() {
    private val theirs = PaywallActivityLauncher(this, object : PaywallResultHandler {
        override fun onActivityResult(result: PaywallResult) {
            setResult(RESULT_OK, Intent().putExtra("result", result))
            finish()
        }
    })

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // One made again, as after a turn of the phone, waits for the paywall that is there.
        if (savedInstanceState == null) theirs.launch(offering)
    }

    companion object { var offering: Offering? = null }
}
