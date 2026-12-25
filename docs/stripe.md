# Payments with Stripe

`vein add stripe` brings Stripe's own payment sheet: cards, saved ways to pay, Apple Pay, Google Pay and the other ways
your Stripe account offers. The kits are Stripe's: stripe-ios, stripe-android, and Stripe.js on the web, which is loaded
from js.stripe.com when the first sheet opens, as Stripe asks.

**Use it for things used outside the app**: goods that are sent, tickets, rides, bookings, work done for someone. What
is used in the app, such as a subscription to it, coins or levels, Apple and Google want sold through their own billing:
[`store`](device.md#selling-and-practicing-it). There are exceptions by country (in the United States, on 25 December
2026, both stores let an app send people elsewhere to pay), so read the store's rules of the day before you rely on one.

## A payment

Your server makes a PaymentIntent with its secret key and gives the app the client secret. The app shows the sheet and
hears how it ended.

```blood
let _ = stripe.payment_sheet(mut cmds, stripe.PaymentSheet {
    publishable_key: "pk_test_…",
    merchant_display_name: "Example Shop",
    intent: .Payment(secret),
    customer: .Some(stripe.Customer { id: customer, session_client_secret: session }),
    apple_pay: true,
    google_pay: true,
    merchant_country_code: "US",
    theme: look(),
})
```

The answer comes once, through your `heard`: `stripe.heard(mut r)` gives a `stripe.Event`.

| Event | What happened |
|---|---|
| `.Completed` | The person went through with it. The money can still be on its way |
| `.Cancelled` | The person closed the sheet |
| `.Failed(e)` | Stripe or the bank said no, or it never got that far: a wrong key, no network, something missing in app.json |

`e.words` are Stripe's own where Stripe answered. `e.code` is `"failed"`, `"unavailable"` (Stripe was not reached) or
`"missing"`. `e.their_code` is the first of these that there is: the bank's reason, such as `"insufficient_funds"`;
Stripe's code, such as `"card_declined"`; Stripe's type, such as `"invalid_request_error"`. It is `""` where Stripe said
nothing.

A declined card mostly stays on the sheet, where the person reads why and tries another. From the press on Pay until
Stripe answers, the sheet cannot be closed.

**Your server's webhook decides whether you were paid**, not the app: some ways to pay finish days later, and a
`.Failed` after the press on Pay, on a lost connection, does not prove that nothing was taken. A phone can also end an
app while the person is at their bank, and then no event comes: ask your server how the payment stands when the app
starts.

To save a way to pay without taking money, give a SetupIntent's secret: `intent: .Setup(secret)`.

The sheet takes its colors, corners and font from `theme`: give it the theme your screens are drawn with, and it follows
in light and dark. On Android it keeps the system's font, since Stripe's kit takes a font only from Android's resources.

## Keys and app.json

The **publishable** key (`pk_test_…`, `pk_live_…`) goes into the app. The **secret** key never does: it stays on your
server. A secret or restricted key given as the publishable one is refused before anything is sent.

```json
{
  "links": ["myshop"],
  "stripe": { "merchant_id": "merchant.com.you.myshop" }
}
```

- `"links"` is how a bank's own app or page finds the way back (3D Secure and ways to pay that leave the app). The first
  of them is the sheet's return address, `myshop://stripe-redirect`, which your app is also told as a link it was
  opened with. Android's kit finds the way back by itself, and so does the web.
- `"merchant_id"` is for Apple Pay only: make it in Apple's developer account and add it to your Stripe account. `vein`
  adds the entitlement, and a free Apple team cannot sign it. Without it, `apple_pay: true` answers `.Failed` and says so.
- Google Pay is Google's test environment with a `pk_test_` key. A live app has to be approved in Google's Pay console.
- On the web, Apple Pay and Google Pay show only on a domain you have registered with Stripe.

## Your server

It is the server Stripe's guides for React Native describe, unchanged:

```js
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY)

app.post('/payment-sheet', async (req, res) => {
  const customer = await stripe.customers.create() // or the one of the person who is signed in
  const session = await stripe.customerSessions.create({
    customer: customer.id,
    components: {
      mobile_payment_element: {
        enabled: true,
        features: { payment_method_save: 'enabled', payment_method_redisplay: 'enabled', payment_method_remove: 'enabled' },
      },
      // Only for the web, where the sheet shows Stripe's Payment Element.
      payment_element: {
        enabled: true,
        features: { payment_method_save: 'enabled', payment_method_redisplay: 'enabled', payment_method_remove: 'enabled' },
      },
    },
  })
  const intent = await stripe.paymentIntents.create({ amount: 1099, currency: 'usd', customer: customer.id, automatic_payment_methods: { enabled: true } })
  res.json({ paymentIntent: intent.client_secret, customerSessionClientSecret: session.client_secret, customer: customer.id })
})
```

## In a test

A test needs no network and no Stripe account: `p.fake("stripe.payment_sheet", stripe.Event.Completed)`, or
`.Cancelled`, or with the package `stripe.fake`, `p.fake("stripe.payment_sheet", stripe.fake.declined())`.

## Coming from Expo

| `@stripe/stripe-react-native` | Here | Why |
|---|---|---|
| `<StripeProvider publishableKey>` | `publishable_key` in the call | Nothing to wrap the app in |
| `initPaymentSheet`, then `presentPaymentSheet` | `stripe.payment_sheet` | One call |
| `paymentIntentClientSecret`, `setupIntentClientSecret` | `intent: .Payment(…)` or `.Setup(…)` | One of the two, never both |
| `customerId`, `customerSessionClientSecret` | `customer: .Some(stripe.Customer {…})` | Both or neither |
| `applePay: {…}`, `googlePay: {…}` | `apple_pay`, `google_pay`, `merchant_country_code` | Google's test environment follows the key |
| `merchantIdentifier` and the config plugin | `"stripe": {"merchant_id"}` in app.json | Written once; the entitlement follows |
| `urlScheme`, `returnURL`, `handleURLCallback` | `"links"` in app.json | Nothing to forget |
| `appearance` | `theme` | The app's look, not a second one |
| `error.code` `Canceled` and `Failed` | `.Cancelled`, `.Failed` | A person who closes the sheet made no error |
| `declineCode`, `stripeErrorCode`, `type` | `their_code` | The most telling of them that there is |

Not here: separate card fields and pay buttons (the sheet has them), Connect, Terminal, Financial Connections,
Identity, the flow without an intent, and billing or shipping details.

## Where it runs

| iPhone | Android | Web | Mac |
|---|---|---|---|
| Stripe's sheet | Stripe's sheet | Stripe's Payment Element in a sheet of the app's | Stripe's sheet; not tried |

On the web, which ways to pay show is the intent's to say: `allows_delayed_payment_methods` has no effect there.
