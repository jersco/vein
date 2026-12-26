package blood

import android.content.Intent
import android.os.Bundle
import android.util.Log
import androidx.activity.ComponentActivity
import com.stripe.android.PaymentConfiguration
import com.stripe.android.core.exception.APIConnectionException
import com.stripe.android.core.exception.StripeException
import com.stripe.android.paymentsheet.PaymentSheet
import com.stripe.android.paymentsheet.PaymentSheetResult

/** Stripe's own payment sheet, in a clear activity of its own: the sheet asks for one of AndroidX's. */
class StripePlugin : Plugin(), StripeCalls {
    // Kept here and not by `StripeAsked.now`: a screen that Android made anew never hears the old sheet's answer, and
    // would be told "already open" for good.
    private var open = false

    override suspend fun paymentSheet(
        publishableKey: String, merchantDisplayName: String, intent: StripeIntent, customerId: String,
        customerSessionClientSecret: String, applePay: Boolean, googlePay: Boolean, merchantCountryCode: String,
        currencyCode: String, delayed: Boolean, look: StripeLook, refused: String,
    ): StripeEvent {
        if (refused.isNotEmpty()) throw Failure("failed", refused)
        if (open) throw Failure("failed", "A payment sheet is already open.")
        val setup = PaymentSheet.Configuration.Builder(merchantDisplayName)
            .allowsDelayedPaymentMethods(delayed)
            .appearance(appearance(look))
        if (customerId.isNotEmpty()) setup.customer(PaymentSheet.CustomerConfiguration.createWithCustomerSession(customerId, customerSessionClientSecret))
        if (googlePay) {
            val environment = if (publishableKey.startsWith("pk_live_")) PaymentSheet.GooglePayConfiguration.Environment.Production
                else PaymentSheet.GooglePayConfiguration.Environment.Test
            setup.googlePay(PaymentSheet.GooglePayConfiguration(environment, merchantCountryCode, currencyCode.ifEmpty { null }))
        }
        val asked = StripeAsked(publishableKey, intent, setup.build())
        StripeAsked.now = asked
        open = true
        try {
            visit(Intent(context, StripeSheet::class.java))
        } finally {
            open = false
            StripeAsked.now = null
        }
        return when (val result = asked.result) {
            is PaymentSheetResult.Completed -> StripeEvent.Completed
            is PaymentSheetResult.Failed -> throw no(result.error)
            else -> StripeEvent.Cancelled
        }
    }

    /** A no, or what kept Stripe from answering, with Stripe's own words. `theirCode` is the bank's reason where it gave
     * one, else Stripe's code, else its type. */
    private fun no(error: Throwable): Failure {
        Log.w("Blood", "stripe: the sheet failed", error)
        val said = (error as? StripeException)?.stripeError
        val words = said?.message ?: error.localizedMessage ?: "The payment could not be made."
        val theirs = listOf(said?.declineCode, said?.code, said?.type).firstOrNull { !it.isNullOrEmpty() } ?: ""
        return Failure(if (error is APIConnectionException) "unavailable" else "failed", words, theirs)
    }

    private fun appearance(look: StripeLook): PaymentSheet.Appearance {
        fun colors(p: StripePaint) = PaymentSheet.Colors(
            primary = p.tint.toInt(), surface = p.background.toInt(), component = p.surface.toInt(), componentBorder = p.border.toInt(),
            componentDivider = p.divider.toInt(), onComponent = p.text.toInt(), onSurface = p.text.toInt(), subtitle = p.secondary.toInt(),
            placeholderText = p.placeholder.toInt(), appBarIcon = p.secondary.toInt(), error = p.danger.toInt(),
        )
        fun button(p: StripePaint) = PaymentSheet.PrimaryButtonColors(background = p.tint.toInt(), onBackground = p.onTint.toInt(), border = p.tint.toInt())
        return PaymentSheet.Appearance.Builder()
            .colorsLight(colors(look.light))
            .colorsDark(colors(look.dark))
            .shapes(PaymentSheet.Shapes.Builder().cornerRadiusDp(look.fieldRadius.toFloat()).borderStrokeWidthDp(look.border.toFloat()).build())
            .primaryButton(PaymentSheet.PrimaryButton(button(look.light), button(look.dark), PaymentSheet.PrimaryButtonShape(cornerRadiusDp = look.buttonRadius.toFloat())))
            .build()
    }
}

/** What the sheet's activity is to show, and how it ended. */
class StripeAsked(val key: String, val intent: StripeIntent, val setup: PaymentSheet.Configuration) {
    var result: PaymentSheetResult? = null

    companion object { var now: StripeAsked? = null }
}

class StripeSheet : ComponentActivity() {
    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        // None where Android started the app anew for this screen alone: there is nobody left to answer.
        val asked = StripeAsked.now ?: return finish()
        PaymentConfiguration.init(applicationContext, asked.key)
        val sheet = PaymentSheet.Builder { result ->
            asked.result = result
            setResult(RESULT_OK, Intent())
            finish()
        }.build(this)
        if (saved != null) return
        when (val what = asked.intent) {
            is StripeIntent.Payment -> sheet.presentWithPaymentIntent(what.value, asked.setup)
            is StripeIntent.Setup -> sheet.presentWithSetupIntent(what.value, asked.setup)
        }
    }
}
