cat > /tmp/auto.blood <<'APPEND'
/// Tries revenuecat with keys that are made up: every call fails, and says how.
namespace bothtry

/// 0 shows every answer, 1 ends on the paywall, 2 on the Customer Center.
const MODE: u32 = 0u32

const PRO: str = "pro"

pub enum Msg { Offerings, Buy, Who, Paywall, Center, Secret, Sheet, Store(revenuecat.Event), Shown(revenuecat_ui.Event), Paid(stripe.Event), Auto }

pub struct App {
    said: str = "Nothing yet"
    package: Option<revenuecat.Package> = .None
    started: bool = false
    step: u32 = 0
    /// Dark mode, text size, the time and more, kept up to date for you.
    system: vein.System = vein.System {}
}

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) { s.screen(mut v) }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) { s.update(msg, mut cmds) }
    fn system_event(mut s: Self, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent) { s.system.follow(mut w, ev) }
    /// The phone's answers, on a device and in tests.
    fn reply(s: Self, id: u64, bytes: [u8]) -> Option<Msg> {
        let r = native.Reply.read(id, bytes)
        s.heard(mut r)
    }
}

fn look() -> vein.Theme { vein.Theme {} }

pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if revenuecat.heard(mut r) is .Some(e) { return .Some(.Store(e)) }
    if revenuecat_ui.heard(mut r) is .Some(e) { return .Some(.Shown(e)) }
    if stripe.heard(mut r) is .Some(e) { return .Some(.Paid(e)) }
    .None
}

pub fn App.screen(s: App, mut v: ui.View<Msg>) {
    let e = s.system.env(look())
    if s.step == 0u32 { v.answer(.Auto) }
    vein.navigation(mut v, e, "home", vein.Bar { title: "RevenueCat" }, { _t => .Who }) { mut v =>
        vein.section(mut v, e, "answer", "", s.said.clone()) { mut v => vein.row(mut v, e, "has", vein.Row { title: "Answer" }) }
    }
}

fn App.configure(mut s: App, mut cmds: ui.Cmds<Msg>) {
    if s.started { return }
    s.started = true
    let _ = revenuecat.configure(mut cmds, revenuecat.Configuration { apple: "appl_madeupmadeupmadeupmadeupmade", google: "goog_madeupmadeupmadeupmadeupmade", web: "rcb_madeupmadeupmadeupmadeupmade" })
}

pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Offerings => { s.configure(mut cmds); let _ = revenuecat.offerings(mut cmds) }
        .Buy => {
            s.configure(mut cmds)
            let package = s.package ?? revenuecat.Package { id: "$$rc_monthly", offering: "default", product: revenuecat.Product { id: "pro", name: "Pro", about: "", price: "" } }
            let _ = revenuecat.purchase(mut cmds, package)
        }
        .Who => { s.configure(mut cmds); let _ = revenuecat.customer_info(mut cmds) }
        .Paywall => { s.configure(mut cmds); let _ = revenuecat_ui.paywall(mut cmds) }
        .Center => { s.configure(mut cmds); let _ = revenuecat_ui.customer_center(mut cmds) }
        .Sheet => {
            let _ = stripe.payment_sheet(mut cmds, stripe.PaymentSheet { publishable_key: "pk_test_madeupmadeupmadeupmadeupmade", merchant_display_name: "Try", intent: .Payment("pi_3madeup_secret_madeup") })
        }
        .Secret => { let _ = revenuecat.configure(mut cmds, revenuecat.Configuration { apple: "sk_madeup", google: "sk_madeup", web: "sk_madeup" }) }
        .Auto => {
            if s.step == 0u32 {
                s.step = 1u32
                let _ = revenuecat.configure(mut cmds, revenuecat.Configuration { apple: "sk_madeup", google: "sk_madeup", web: "sk_madeup" })
            }
        }
        .Store(.Offerings(all)) => s.next("${all.all.len()} offerings", mut cmds)
        .Store(.CustomerInfo(info)) => s.note("customer ${info.original_app_user_id}")
        .Store(.Purchased(product, _)) => s.next("bought $product", mut cmds)
        .Store(.Cancelled) => s.next("cancelled", mut cmds)
        .Store(.Waiting) => s.next("waiting", mut cmds)
        .Store(.Failed(why)) => s.next("${why.code} ${why.their_code}: ${why.words}", mut cmds)
        .Paid(.Completed) => s.next("sheet paid", mut cmds)
        .Paid(.Cancelled) => s.next("sheet cancelled", mut cmds)
        .Paid(.Failed(why)) => s.next("sheet ${why.code} ${why.their_code}: ${why.words}", mut cmds)
        .Shown(.Purchased(_)) => s.note("paywall: bought")
        .Shown(.Restored(_)) => s.note("paywall: restored")
        .Shown(.Cancelled) => s.note("paywall: cancelled")
        .Shown(.NotPresented) => s.note("paywall: not shown")
        .Shown(.Closed) => s.note("center closed")
        .Shown(.Failed(why)) => s.note("paywall ${why.code} ${why.their_code}: ${why.words}")
    }
}

fn App.next(mut s: App, line: str, mut cmds: ui.Cmds<Msg>) {
    s.note("${s.step}: $line")
    s.step = s.step + 1u32
    if s.step == 2u32 {
        s.configure(mut cmds)
        let _ = revenuecat.offerings(mut cmds)
    }
    if s.step == 3u32 { let _ = revenuecat.customer_info(mut cmds) }
    if s.step == 4u32 {
        let package = revenuecat.Package { id: "$$rc_monthly", offering: "default", product: revenuecat.Product { id: "pro", name: "Pro", about: "", price: "" } }
        let _ = revenuecat.purchase(mut cmds, package)
    }
    if s.step == 5u32 {
        let _ = stripe.payment_sheet(mut cmds, stripe.PaymentSheet { publishable_key: "pk_test_madeupmadeupmadeupmadeupmade", merchant_display_name: "Try", intent: .Payment("pi_3madeup_secret_madeup") })
    }
    if s.step == 6u32 && MODE == 1u32 {
        let _ = revenuecat_ui.paywall(mut cmds)
    }
    if s.step == 6u32 && MODE == 2u32 {
        let _ = revenuecat_ui.customer_center(mut cmds)
    }
}

fn App.note(mut s: App, line: str) {
    s.said = "${s.said}\n\n$line"
}
APPEND
here=$PWD; vein=$here/vein; out=$here/.run/out
sh scripts/test/failure-test.sh >/tmp/failure.log 2>&1 || { tail -30 /tmp/failure.log; exit 1; }; tail -2 /tmp/failure.log
sh scripts/test/report-test.sh >/tmp/report.log 2>&1 || { tail -30 /tmp/report.log; exit 1; }; tail -2 /tmp/report.log
mkdir -p /tmp/t; cd /tmp/t; "$vein" new bothtry >/tmp/new.log 2>&1 || { tail -30 /tmp/new.log; exit 1; }; cd bothtry; rm -f app_tests.blood
for p in stripe revenuecat revenuecat_ui; do "$vein" add $p >/tmp/add.log 2>&1 || { cat /tmp/add.log; exit 1; }; done
pick='[.devices | to_entries[] | (.key | capture("SimRuntime.iOS-(?<a>[0-9]+)-(?<b>[0-9]+)$")) as $v
  | {os: [($v.a|tonumber), ($v.b|tonumber)], runtime: .key, phone: (.value | map(select(.name | startswith("iPhone")))[0])}
  | select(.phone)] | sort_by(.os) | last | "\(.runtime) \(.phone.deviceTypeIdentifier) iOS \(.os[0]).\(.os[1])"'
set -- $(xcrun simctl list devices available -j | jq -r "$pick"); echo "simulator: $3 $4"
id=$(xcrun simctl create "Vein rc try" "$2" "$1")
xcrun simctl boot "$id"; xcrun simctl bootstatus "$id" >/dev/null
for mode in 0 1 2; do
  sed "s/^const MODE: u32 = .*/const MODE: u32 = ${mode}u32/" /tmp/auto.blood > app.blood
  "$vein" build sim >/tmp/sim$mode.log 2>&1 || { tail -60 /tmp/sim$mode.log; exit 1; }
  app=$(ls -d build/sim/*.app | head -1)
  bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
  xcrun simctl uninstall "$id" "$bundle" 2>/dev/null || true
  xcrun simctl install "$id" "$app"
  xcrun simctl launch --console --terminate-running-process "$id" "$bundle" >"$out/console$mode.log" 2>&1 &
  launch=$!
  sleep 45; xcrun simctl io "$id" screenshot "$out/sim$mode-45s.png" >/dev/null
  sleep 30; xcrun simctl io "$id" screenshot "$out/sim$mode-75s.png" >/dev/null
  kill -0 $launch 2>/dev/null && echo "mode $mode: still running" || echo "mode $mode: THE APP IS GONE"
  xcrun simctl terminate "$id" "$bundle" 2>/dev/null || true; wait $launch 2>/dev/null || true
  grep -iE 'fatal|crash|exception|duplicate class|is implemented in both' "$out/console$mode.log" | head -5 || true
done
grep -hiE 'duplicate|is implemented in both' /tmp/sim0.log | head -5 || true
xcrun simctl shutdown "$id"; xcrun simctl delete "$id"
"$vein" build mac >/tmp/mac.log 2>&1 || { tail -60 /tmp/mac.log; exit 1; }; echo "mac build of both: ok"
cd "$here"; sh scripts/test/plugins-test.sh --mac >/tmp/plugins.log 2>&1 || { tail -40 /tmp/plugins.log; exit 1; }; tail -3 /tmp/plugins.log
