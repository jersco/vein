# RevenueCat

Subscriptions and purchases through [RevenueCat](https://www.revenuecat.com), with its own kits on iPhone, Mac, Android
and the web. It works with the project, products, entitlements, webhooks and server calls you already have there.

**`store` or `revenuecat`?** Take [`store`](device.md#selling-and-practicing-it) for one-off things, or a plan with
nothing to check on a server, with no third party. Take `revenuecat` when a server, a web shop or several platforms must
agree on who has what. Never both: each finishes purchases, so `vein` refuses an app that has both.

```sh
vein add revenuecat        # the calls below
vein add revenuecat_ui     # their paywall and Customer Center, only if you use them
```

## The calls

Set it up once, at start, with the **public** key of each platform, from the dashboard's API keys:

```blood
/// The entitlement's identifier from the dashboard, written once so that it is not misspelled in two places.
const PRO: str = "pro"

fn start(mut cmds: ui.Cmds<Msg>) {
    let _ = revenuecat.configure(mut cmds, revenuecat.Configuration { apple: "appl_…", google: "goog_…", web: "rcb_…" })
    let _ = revenuecat.offerings(mut cmds)
}
```

| Call | Answered with |
|---|---|
| `offerings` | `Offerings`: the current offering, and all of them by id |
| `purchase(package)` | `Purchased(product id, info)`, `Cancelled`, `Waiting` or `Failed` |
| `restore`, `customer_info`, `log_in(id)`, `log_out` | `CustomerInfo` |
| `set_attributes([…])`, `manage_subscriptions` | nothing, or `Failed` |

`CustomerInfo` also comes **by itself**: at start, and whenever it changes, such as at a renewal or when a parent says
yes. So one arm of `update` is enough to unlock what was bought:

```blood
.CustomerInfo(info) => s.pro = info.has(PRO)
.Offerings(all) => s.offering = all.current
.Purchased(_, info) => s.pro = info.has(PRO)
.Waiting => s.words = "Someone has to allow it first. It unlocks by itself."
.Cancelled => {}
.Failed(why) => s.words = why.words.clone()
```

An offering's packages are `offering.monthly()`, `offering.annual()` or `offering.package("name")`. A package's
`product` has the `price` written as the store writes it, its `period`, what a longer one comes to each month
(`monthly`), and a `trial` **only if this person can still have one**.

In `Failed`, `why.code` is Vein's ([the same words everywhere](plugins.md#the-same-words-everywhere)) and
`why.their_code` is RevenueCat's error number, the same in all of their kits, such as `"10"` for no network.

## Keys

The keys in an app are RevenueCat's public ones. A **secret key** (`sk_…`) is refused at `configure` with words that say
so: anyone can read it out of an app. A **Test Store key** (`test_…`) buys pretend money, for development. A release
build with one does not run: their kits show a notice and stop the app on iPhone and Android, and `configure` answers
`Failed` on the web.

## The paywall and the Customer Center

`revenuecat_ui` shows what you draw in RevenueCat's dashboard, over the app:

```blood
let _ = revenuecat_ui.paywall(mut cmds)                    // the current offering's, or ("sale")
let _ = revenuecat_ui.paywall_if_needed(mut cmds, PRO)     // only if the person has no PRO
let _ = revenuecat_ui.customer_center(mut cmds)            // cancel, refunds, restore
```

Answers: `Purchased(info)`, `Restored(info)`, `Cancelled`, `NotPresented`, `Closed` (the Customer Center) and `Failed`.
A paywall that cannot load, with a wrong key or no network, says so itself, and you hear `Failed` once it is closed.
The Customer Center is not on the web: `revenuecat.manage_subscriptions` opens RevenueCat's page there.

## The web

On the web RevenueCat sells through **its own web billing**, which runs on Stripe: connect Stripe in their dashboard and
make web products and a web offering there. App Store and Play products do not work in a browser. Without a `web` key,
`configure` answers `Failed` there and the rest of the app carries on.

Their library (purchases-js, MIT, in `pkg/plugins/revenuecat/web`) is served by your app and loaded when `configure`
runs, not with the page. It talks to `api.revenuecat.com` and `e.revenue.cat`, and while something is being bought it
loads scripts and frames from the payment companies: `js.stripe.com`, `cdn.paddle.com`, `assets.payrails.io`,
`sdk.revenuecat-static.com` and `da08ctfrofx1b.cloudfront.net`. A strict `Content-Security-Policy` must allow them.

## In a test

No network and no account: `revenuecat.fake` has the answers.

```blood
p.fake("revenuecat.offerings", revenuecat.fake.offerings())
p.fake("revenuecat.purchase", revenuecat.fake.purchased(["pro"]))
p.says(mut app, revenuecat.fake.customer_info(["pro"]))
p.fake("revenuecat.purchase", revenuecat.fake.failed("unavailable", "No network.", "10"))
p.fake("revenuecat_ui.paywall", revenuecat_ui.fake.cancelled())      // or .purchased(["pro"]), .restored()
p.fake("revenuecat_ui.paywall", revenuecat_ui.fake.restored(["pro"]))
```

## Trying it

`offerings` needs your project: the products come from RevenueCat's server. With a Test Store key it works in any
development build and on any simulator without the stores. With `appl_` or `goog_` keys, buy with a sandbox account
(Apple) or a licence tester (Google).

## Coming from Expo

| `react-native-purchases` | Here | Why |
|---|---|---|
| `configure` with a key picked by `Platform.OS` | `configure` with `apple`, `google`, `web` | One call for all |
| `await getOfferings()` and the like | a call, and its answer in `update` | How Vein asks a phone |
| `addCustomerInfoUpdateListener` | `.CustomerInfo(info)` comes by itself | Nothing to add or remove |
| `purchasePackage(p)` | `purchase(p)` | |
| `error.userCancelled`, `PAYMENT_PENDING_ERROR` | `Cancelled`, `Waiting` | Not failures |
| `entitlements.active["pro"]` | `info.has(PRO)`, `info.entitlement(PRO)` | |
| `.identifier`, `serverDescription` | `.id`, `.about` | Vein's words everywhere |
| `product.priceString`, `title`, `description` | `product.price`, `name`, `about` | |
| `checkTrialOrIntroductoryPriceEligibility` | `product.trial` is there only if it applies | One question less |
| `showManageSubscriptions` | `manage_subscriptions` | |
| `RevenueCatUI.presentPaywall`, `presentPaywallIfNeeded` | `revenuecat_ui.paywall`, `paywall_if_needed` | |
| `presentCustomerCenter` | `revenuecat_ui.customer_center` | |

Not there yet: changing from one Google Play subscription to another (Play then adds a second one beside the first),
promotional and win-back offers, a discounted first period (only a free one is told), buying a product that is in no
offering, and a paywall inside your own screen.
