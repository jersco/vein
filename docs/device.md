# Using the phone

Each module is a Blood package with a little Swift beside it. `vein add health` puts one in your app. Its frameworks, permission texts and entitlements come along. In a browser its JavaScript does the work.
Not everything exists on a Mac or in a browser: [platforms.md](platforms.md#what-works-where) has the list.

| Module | What it does |
|---|---|
| `health` | Reads and saves 52 kinds of data, such as steps, heart rate, weight and what food holds. Sleep, workouts, daily totals, live updates |
| `home` | Widgets and Live Activities, see [widgets.md](widgets.md) |
| `notify` | Notifications after a time, at a time or daily, with buttons. Badges |
| `push` | Messages from your server, through Apple, Google and the browser |
| `background` | A run now and then, time to finish something, and downloads and uploads that go on without the app |
| `location` | Where the phone is, once or as it moves. Compass |
| `geofence` | Says when the phone enters or leaves a place, and where it goes while the app is away |
| `photos`, `camera` | Pick or take pictures and videos, crop, turn and resize them, take a still from a video. A live camera you can animate and put under glass, with QR and barcodes |
| `library` | Saves pictures and videos to the phone's photo library and albums |
| `screen` | How bright it is, which way it turns, keeping it out of screenshots, the system's bars |
| `compose` | The phone's sheets for writing an email or a text message |
| `printing` | Prints a page or a file, and makes PDFs |
| `maps`, `video`, `web` | Apple Maps, a video player and web pages inside a screen. Sign-in through the browser |
| `http` | Requests and web sockets |
| `sqlite`, `files`, `secure` | A database, files, the Keychain |
| `store` | In-app purchases and subscriptions |
| `biometrics` | Face ID and Touch ID |
| `appleid`, `passkeys` | Sign in with Apple, and passkeys |
| `people` | Contacts and calendar |
| `sound` | Play, record, read aloud in a chosen voice, speed and pitch |
| `speech` | Turns what someone says into words while they say it, with how loud it is |
| `motion` | Tilt, the accelerometer, gyroscope, compass field, barometer and light sensor, steps |
| `haptics`, `clipboard`, `share` | Taps you can feel, copy and paste, the share sheet |
| `phone` | Model, battery, network, links that open the app, reviews. The time, its zone, and how people there write dates. Putting the keyboard away (`phone.hide_keyboard`): a tap on a button leaves it up. A finger dragged down into it (`phone.drag_hides_keyboard`) |

## Calling one

A call goes out from `App.update`. The answer comes back as a message, like everything else.

```blood
pub enum Msg { Refresh, Health(health.Event) }

// in `update`
.Refresh => { let _ = health.today(mut cmds, .Steps) }
.Health(e) => match e { .Today { value, .. } => s.steps = value, .Failed(why) => s.note = why.words.clone(), _ => {} }

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if health.heard(mut r) is .Some(e) { return .Some(.Health(e)) }
    .None
}
```

- Say in your own words why you need a permission: `"plist"` in `app.json`. The module's text is only a fallback.
- `call` returns an id. `native.stop(mut cmds, id)` ends a running call, such as `location.watch`.
- Every failure is a `native.Error` with a fixed `code` (`denied`, `missing`, `cancelled`, `unavailable`, `failed`)
  and `words` you can show.
- `gallery/device.blood` uses nearly all of them.

## Sending a picture

`photos.pick` and `photos.take` answer `Picked` with the pictures as they are, which can be large and, from an iPhone's
library, HEIC. `photos.jpeg` makes an upright JPEG copy no longer than you say on its longer side, and answers `Picked`
with it. In a test, `p.fake("photos.jpeg", testing.picked(["tmp:photos/small.jpg"]))`.

```blood
pub enum Msg { Add, Photos(photos.Event) }

// in `update`
.Add => { let _ = photos.pick(mut cmds, 1) }
.Photos(e) => if e is .Picked(all) && all.len() > 0 { if s.copying { s.picture = all[0].path.clone(); s.copying = false } else { let _ = photos.jpeg(mut cmds, all[0].path.clone(), 1600); s.copying = true } }
```

`photos.edit` does more than shrink: it mirrors, turns, crops and resizes, in that order, and writes a new copy.
`photos.pick_videos` picks videos, and `photos.frame` takes a still from one, for a thumbnail, say. They all answer
`Picked`. `library.save` puts the result in the person's photos, in an album if you name one. A plain save asks only to
add. An album asks to see the library too.

```blood
pub enum Msg { Turn(str), Still(str), Keep(str), Photos(photos.Event), Library(library.Event) }

// in `update`
.Turn(path) => { let _ = photos.edit(mut cmds, path, photos.Edit { turn: 90.0, longest: 1600 }) }
.Still(video) => { let _ = photos.frame(mut cmds, video, 1.0, 600) }
.Keep(path) => { let _ = library.save(mut cmds, path, "Holidays") }
.Photos(e) => if e is .Picked(all) && all.len() > 0 { s.picture = all[0].path.clone() }
.Library(e) => match e { .Saved(_) => s.note = "Saved", .Failed(why) => s.note = why.words.clone() }
```

In a test, `p.fake("photos.edit", testing.picked(["tmp:photos/turned.jpg"]))` and
`p.fake("library.save", testing.saved("tmp:photos/turned.jpg"))`.

## The screen

What you change with `screen` stays until you change it back. To keep the screen from turning off, use
`phone.stay_awake`. `screen.here` answers what this device can do, so that you can leave out what it cannot: a Mac and a
browser can do very little of this.

```blood
pub enum Msg { Start, Film, ShowCode, Screen(screen.Event) }

// in `update`
.Start => { let _ = screen.here(mut cmds) }
.Film => { let _ = screen.lock(mut cmds, .Landscape); let _ = screen.status_bar(mut cmds, .Auto, true) }
// A ticket to scan: bright, and kept out of screenshots.
.ShowCode => { let _ = screen.set_brightness(mut cmds, 1.0); let _ = screen.protect(mut cmds, true) }
.Screen(e) => match e { .Can(can) => s.can_turn = can.turn, .Screenshot => s.note = "You took a screenshot", _ => {} }
```

`screen.watch_capture` tells you of screenshots and of recording until you `native.stop` it. An iPad, or a window that
can be resized, may not obey `lock`. The brightness goes back when the app goes away, and returns when it comes back.

In a test, `p.fake("screen.here", testing.screen_can())`, and answer `screen.capture` with `testing.screenshot()`.

## Email, messages and printing

`compose.mail` and `compose.message` open the phone's own sheet. The person reads it, changes it and sends it, or not: an
app cannot send one by itself. Ask `compose.here` first, and leave the button out where nothing can write one.

`printing.page` opens the print dialog for a page of HTML, and `printing.file` for a PDF or a picture. `printing.pdf` and
`printing.pdf_of_pictures` make a PDF file without asking anything, to share or to keep. A browser cannot make a PDF of
a page of HTML, only of pictures.

```blood
pub enum Msg { Report, Print, Export, Compose(compose.Event), Printing(printing.Event) }

// in `update`
.Report => { let _ = compose.mail(mut cmds, compose.Mail { to: ["help@example.com"], subject: "A problem", body: s.note.clone() }) }
.Print => { let _ = printing.page(mut cmds, "<h1>Receipt</h1><p>${s.total}</p>") }
.Export => { let _ = printing.pdf(mut cmds, "<h1>Receipt</h1>", "tmp:receipt.pdf") }
.Compose(e) => match e { .Done(.Sent) => s.note = "Thank you", _ => {} }
.Printing(e) => match e { .Made { path, .. } => { let _ = share.file(mut cmds, path) }, .Failed(why) => s.note = why.words.clone(), _ => {} }
```

Android and browsers do not say what became of a message: `.Done(.Unknown)` is all you get. In a test, answer with
`testing.composed(0)`, `testing.printed()` and `testing.made_pdf("tmp:receipt.pdf")`.

## Sensors

`motion.here` answers which sensors there are. `motion.sense` reads one so many times a second until `native.stop`. A
simulator has none. An iPhone does not tell apps how bright it is, and Android keeps no history of steps.

```blood
pub enum Msg { Start, Level(bool), Motion(motion.Event) }
pub struct App { has_level: bool = false, reading: u64 = 0, x: f64 = 0.0, y: f64 = 0.0 }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = motion.here(mut cmds) }
        .Level(on) => if on { s.reading = motion.sense(mut cmds, .Accelerometer, 30.0) } else { native.stop(mut cmds, s.reading) }
        .Motion(e) => match e {
            .Here(h) => s.has_level = h.accelerometer
            .Reading { x, y, .. } => { s.x = x; s.y = y }
            _ => ()
        }
    }
}
```

`Pressure` comes with the meters climbed since you began. `motion.steps_between` asks an iPhone for the steps of up to a
week. In a test, `testing.motion_here()` and `testing.reading(0, 0.0, 0.0, -1.0)`.

## Reading aloud

`sound.say` reads a string in the usual voice. `sound.speak` takes a `sound.Voice`: say only what you want changed.
`sound.voices` answers with the voices to choose from, each with an `id` to put in `Voice`. `Finished` comes when it has
read to the end, and `native.stop` cuts it short.

```blood
pub enum Msg { Read, Choose, Sound(sound.Event) }
pub struct App { voice: str = "", names: Vec<str> = [] }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Read => { let _ = sound.speak(mut cmds, "Turn left in 200 meters", sound.Voice { id: s.voice.clone(), language: "en-US", rate: 1.2 }) }
        .Choose => { let _ = sound.voices(mut cmds) }
        .Sound(e) => match e {
            .Voices(all) => { s.names = [v.name.clone() for v in all]; if all.len() > 0 { s.voice = all[0].id.clone() } }
            _ => ()
        }
    }
}
```

## Time and place

`phone.watch_clock(mut cmds)` sends `phone.Event.Time(clock)` now, at every minute, and when the zone changes. Keep the
clock: `clock.day(clock.now)` is today, `clock.minute(moment)` the time of day and `clock.at(day, minute)` the way back,
summer time included. `clock.place` is the zone's name for a server, `week_start` the day a week begins on, `metric`
whether people there use kilograms, and `day_first` whether they write "23 December". `phone.now` asks for the second once.

For someone who wants less motion, `s.system.look.calm` is true. Components mind it by themselves. Use it for what your app
moves on its own, such as a tour whose pages turn.

## Listening

`speech.listen(mut cmds, "")` turns what someone says into words. `Level` comes about thirty times a second, for a wave or
dots. `Words` holds everything heard so far: `settled` stays, `unsure` may still change. `speech.finish` lets the last words
settle and `Ended` follows; `native.stop` drops it at once.

A simulator has no one to listen to. Say in `app.json` what it should hear:

```json
"speech": "Two eggs, toast and an orange"
```

Builds made for development hear that, one word after the other, and ask for no permission. A build for the App Store or
Google Play listens to the microphone. In a test, answer `speech.listen` with `testing.spoken("…")`, `testing.loud` and
`testing.silent`.

## Selling, and practicing it

`store` sells what you set up in App Store Connect. The App Store answers no simulator, so list practice products in
`app.json` to build and try the page that sells them:

```json
"store": [
  { "id": "app.yearly", "name": "Yearly", "price": 79.99, "period": "year", "trial": "1 week" },
  { "id": "app.monthly", "name": "Monthly", "price": 9.99, "currency": "EUR", "period": "month" }
]
```

`store.products`, `buy`, `owned` and `restore` then work as they will for real. Buying asks whether to go through, fail or
cancel, and no money moves. Products with these ids come from the list and not from the App Store, in builds made for development
only: a release build does not carry the list. Delete the app to own nothing again. On Android only these practice products
work so far: Google Play is not wired up, and a release build says `unavailable`. In a test, answer `store.products` with
`p.fake`.

`health.here` says whether there is a Health at all, so that you can leave the page about it out in a browser.

## Messages from a server

`vein add push`. `push.register` answers with the address your server sends to. How a message looks, and what a tap on
it does, is `notify`; `push` hears what it carries for the app.

```blood
pub enum Msg { Register, Push(push.Event), Notify(notify.Event) }

// in `update`
.Register => { let _ = notify.ask(mut cmds); let _ = push.register(mut cmds) }
.Push(e) => match e {
    .Token { service, token } => { let _ = http.post_json(mut cmds, "https://example.com/devices/$service", std.json.Value.Str { value: token.clone() }.encode()) }
    .Message { data, job, .. } => { s.latest = data.clone(); if job > 0 { native.done(mut cmds, job) } }
    _ => ()
}
.Notify(e) => if e is .Tapped { data, .. } { s.open = data.clone() }
```

A message can come while the app is not on screen, or not running at all. Then `update` runs and nothing is drawn, and
`job` is not 0. Say `native.done(cmds, job)` when you have finished, after your requests have answered. If `update` asks
the phone for nothing, that is taken care of. You have about twenty seconds: keep the data in the app and in
`App.save`, and leave the rest for when the person opens it. `cmds.after` does not run there.

A test sends one with `p.says(mut app, testing.push_message("sale", false, 7))`.

`notify.category(cmds, "reply", buttons)` gives buttons to a server's notification that names the category.
`notify.channel` makes an Android channel, which the person can set up by itself.

### What someone has to set up

**iPhone and Mac.** A paid Apple developer account: a free one cannot sign an app that has push. `vein dev phone
--register` registers the app with the capability. For your server, make a key for Apple Push Notifications (a `.p8`
file) in the developer account. It posts to APNs with the device token:

```json
{ "aps": { "alert": { "title": "Sale", "body": "Today only" }, "content-available": 1, "category": "reply" }, "data": "sale" }
```

`data` reaches `Tapped` and, with `content-available`, `Message`. A message that only the app sees has no `alert`, and is
sent with `apns-push-type: background` and `apns-priority: 5`. Apple delays and drops these when it sees fit, and sends
none to an app the person swiped away.

**Android.** A project in Firebase with an Android app of your bundle name. From its `google-services.json`:

```json
"push": { "android": { "app_id": "1:123:android:abc", "api_key": "…", "project_id": "…", "sender_id": "123" } }
```

Those are `mobilesdk_app_id`, `current_key`, `project_id` and `project_number`. Your server posts to FCM's HTTP v1 API,
with every value a string:

```json
{ "message": { "token": "…", "android": { "priority": "high" },
  "data": { "title": "Sale", "body": "Today only", "data": "sale", "id": "sale", "category": "reply", "channel": "offers" } } }
```

With `title` or `body` the app shows the notification itself, in front too. With `data` the app hears `Message`. Google
drops everything to an app the person force-stopped. `here` is false on a phone without Google Play services. The
notices for Google's libraries are put in the app's `licenses.txt` for you.

**The web.** A VAPID key pair, the public half in `app.json` as `"push": { "web_key": "…" }`. Your server sends Web Push to
the subscription (the token, as JSON) with `{ "title": …, "body": …, "data": …, "id": … }`. A browser wants the person to
see something for every message, and hands `data` to the app only while a page is open. On iPhone the web app has to be
on the home screen first.

`gallery/device.blood` registers. The Gallery's `app.json` leaves the entitlement out (`"aps-environment": false`), so
that it signs with a free team: take that line out to try push on a paid one.

## Work in the background

`vein add background`. Three things, for three needs.

```blood
pub enum Msg { Start, Left, Back(background.Event) }

// in `update`
.Start => { let _ = background.schedule(mut cmds, background.Schedule { every: 60.0 }) }
.Left => { s.saving = background.hold(mut cmds); let _ = http.post_json(mut cmds, "https://example.com/save", s.draft.clone()) }
.Back(e) => match e {
    .Due { job } => { s.checking = job; let _ = http.get(mut cmds, "https://example.com/news") }
    .Finished { name, job, .. } => { s.done.push(name.clone()); native.done(mut cmds, job) }
    .TransferFailed { error, job, .. } => { s.problem = error.words.clone(); native.done(mut cmds, job) }
    .Expiring => { background.release(mut cmds, s.saving) }
    _ => ()
}
```

**Now and then.** `schedule` asks the phone to run the app from time to time, also after it was closed and after a
restart. The phone decides when: not under 15 minutes apart, often hours, and on an iPhone seldom for an app the person
rarely opens. Android also runs it once straight away. `.Due` comes with a `job`: say `native.done(cmds, job)` when the
work is finished, for the request above after its answer. You have about 25 seconds, or minutes with `long: true`. One
schedule is enough: do everything that is due in it.

**To finish something.** `hold` keeps the app running when it leaves the screen, so that answers still come in: ask for
it before you start what must not be cut off, and `release` it when done. An iPhone gives about half a minute, Android a
few minutes. `.Expiring` says the time is up.

**Downloads and uploads.** `background.download` and `background.upload` hand the transfer to the phone. It goes on when
the app is closed, and the answer comes under your `name`, to an app started again for it if need be.

```blood
let _ = background.download(mut cmds, background.Transfer { name: "map", url: "https://example.com/map.zip", file: "maps/city.zip" })
```

`.Progress` comes while the app is on screen. `.Finished` has the server's status; for a download the file is there.
An upload sends the file as it is, as the body: your server reads it so. Android shows a download in its notifications,
and tries an upload again a few times, about ten minutes each. An iPhone drops the transfers of an app the person swipes
away, and says "cancelled" when it is opened again.

`here` is false in a browser, on the iPhone simulator, and when background refresh is turned off in Settings. A browser
runs nothing for a closed page: `schedule` fails there, `hold` has nothing to do, and transfers last as long as the page.

A test says `p.says(mut app, testing.due())`, `testing.transferred("map")` or `testing.transfer_failed("map")`.
Nothing has to be set up in an Apple or Google account.

## Places, while the app is away

`vein add geofence`. A fence is a circle on the ground: the app hears when the phone goes into it or out of it, also when
it is closed. `follow` gives the path as the phone moves. Both want "Always" for the location, which people give less
readily than "While using": say why on a screen of your own first. Stores ask why too, so add this only when you need it.
`location` alone asks for neither.

```blood
pub enum Msg { Start, Place(geofence.Event) }

// in `update`
.Start => { let _ = geofence.ask(mut cmds) }
.Place(e) => match e {
    .Allowed { always, .. } => if always {
        let _ = geofence.add(mut cmds, geofence.Fence { id: "home", latitude: 37.3349, longitude: -122.009, radius: 200.0 })
    }
    .Crossed { id, inside, job } => { s.home = inside && id == "home"; native.done(mut cmds, job) }
    .Moved { place, job } => { s.path.push(place); native.done(mut cmds, job) }
    _ => ()
}
```

`Crossed` tells of crossing. Whether you hear anything about a fence you are already inside differs between phones. Phones
judge from cell towers and Wi-Fi: count on about 100 meters and a few minutes, not less. An iPhone watches 20 fences at
most, an Android phone 100. After a restart of the phone the fences are still there.

On Android the fences are Google's, from its `play-services-location` library. It adds about 0.45 MB to an app, or 0.1 MB
to one that already has `push`, and its licence notices are put in the app's `licenses.txt` for you. `add` fails with
`unavailable` when location, or Google's location accuracy, is switched off on the phone. A phone without Google Play
services gets Android's own fences instead: Android looks at those only every half hour, so a crossing can be reported
that much later.

`geofence.follow(cmds, geofence.Follow { meters: 50.0, title: "Recording your walk" })` sends `Moved` until `unfollow`.
Android shows a notification with those words for as long as it follows, and starts it only while the app is on screen.
An iPhone shows its location mark. It takes a lot of battery: stop when you have what you came for.

`app.json` can say why in your words: `"plist": { "NSLocationAlwaysAndWhenInUseUsageDescription": "…" }`. `here` is
false in a browser: `add` fails there, and `follow` lasts as long as the page. A test says
`p.says(mut app, testing.crossed("home"))` or `testing.moved(37.33, -122.0)`.

## Signing in

`vein add passkeys` and `vein add appleid`. Ask `here` before you show a button. Your server does the deciding: it makes
the challenge, and checks what comes back.

```blood
pub enum Msg { Start, Keys(passkeys.Event), Apple(appleid.Event), Options(str), Press, Tapped }

// in `update`
.Start => { let _ = passkeys.here(mut cmds); let _ = appleid.here(mut cmds) }
.Keys(e) => match e {
    .Here(yes) => s.keys = yes
    // Send these to your server as they are. It answers with a session for this person.
    .Made(json) => s.send = json.clone()
    .SignedIn(json) => s.send = json.clone()
    .Failed(e) => if e.code != "cancelled" { s.problem = e.words.clone() }
}
.Apple(e) => match e {
    .Here(yes) => s.apple = yes
    .SignedIn(person) => s.send = person.token.clone()
    .Failed(e) => if e.code != "cancelled" { s.problem = e.words.clone() }
    _ => ()
}
// Your server's answer to "sign me in": `PublicKeyCredentialRequestOptionsJSON`.
.Options(json) => { let _ = passkeys.sign_in(mut cmds, json) }
.Press => { let _ = appleid.sign_in(mut cmds, appleid.Ask {}) }
```

**Passkeys** speak the JSON of the Web Authentication standard both ways, which is what server libraries for passkeys take
and give. `create` makes one and `sign_in` uses one. They work on iPhone, Mac, in browsers and on Android 14 or later;
`here` is false on older Android. A passkey belongs to a web site of yours (`rp.id` in the options), and the site has to
say that your app is its own:

- **iPhone and Mac.** In `app.json`: `"entitlements": { "com.apple.developer.associated-domains": ["webcredentials:example.com"] }`,
  which needs the paid Apple Developer Program. On the site, `/.well-known/apple-app-site-association` holds
  `{"webcredentials": {"apps": ["TEAMID.com.example.app"]}}`.
- **Android.** On the site, `/.well-known/assetlinks.json` names your app's bundle and the SHA-256 of the key you sign
  with, with the relation `delegate_permission/common.get_login_creds`. Your server has to accept the origin
  `android:apk-key-hash:…` of that key, not only `https://example.com`.
- **Web.** Nothing: the page is the site. `rp.id` has to be its domain.

**Sign in with Apple** is on iPhone, iPad and Mac. It needs the paid Apple Developer Program; to sign an app that has the
module on a free team, put `"entitlements": { "com.apple.developer.applesignin": false }` in `app.json`. `token` is a
JSON Web Token that your server checks against Apple's keys. Apple gives the name and the email only the first time, so
keep them then. `appleid.check(cmds, user)` says whether someone still lets you.

**Google**, and Apple on Android and the web, sign in on their own web pages: `web.sign_in` opens the page, and your
server receives the answer. For Google's sheet inside an Android app instead, write a module (below) that lists Google's
`androidx.credentials` and `googleid` libraries under `android.libraries` in its `module.json`, each as
`group:name:version:aar:sha256` with all that they depend on.

In a test, answer with `testing.passkey_made()`, `testing.passkey_used()` and `testing.apple_person()`.

## Writing your own

Four small files in a folder of your app, such as `torch/`. Then `vein add torch`. This exact example has been built and run.

`package.blood`

```blood
Package { name: "torch", deps: [Dep { name: "ui", allow_ffi: true }, Dep { name: "native", allow_ffi: true }] }
```

`module.json`. It can also have `frameworks`, `plist` and `entitlements`.

```json
{ "swift": ["Torch.swift"] }
```

`torch.blood`

```blood
namespace torch

pub enum Event { On(bool), Failed(native.Error) }

pub fn set<Msg>(mut c: ui.Cmds<Msg>, on: bool) -> u64 { native.call(mut c, "torch.set", native.Args.new().flag(on)) }

pub fn heard(mut r: native.Reply) -> Option<Event> {
    if r.module != "torch" { return .None }
    if r.error is .Some(e) { return .Some(.Failed(e.clone())) }
    .Some(.On(r.flag()))
}
```

`Torch.swift`. The class is the module's name and `Module`.

```swift
import AVFoundation

final class TorchModule: Module {
    override func setup() {
        on("set") { call in
            guard let light = AVCaptureDevice.default(for: .video), light.hasTorch else {
                throw Failure(.unavailable, "This device has no light.")
            }
            let on = call.args.flag()
            try light.lockForConfiguration()
            light.torchMode = on ? .on : .off
            light.unlockForConfiguration()
            call.reply("changed") { $0.flag(on) }
        }
    }
}
```

Both sides read values in the order they were written: `int`, `num`, `flag`, `text`, `data`. **Nothing checks that the
two sides agree**, so keep them next to each other and change them together.

- `on("name", waiting:) { call in ... }` is for Swift code with `await`.
- For more than one answer, set `call.onStop` and keep calling `call.reply`. `emit` sends something nobody asked for.

## The same for the web

Without this file every call to the module fails in a browser. Add `"js": "torch.js"` to `module.json`:

```js
import { Failure } from 'blood'

export default (m) => {
    m.on('set', async (call) => {
        const on = call.args.flag()
        const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } })
        const light = stream.getVideoTracks()[0]
        if (!light.getCapabilities?.().torch) throw new Failure('unavailable', 'This device has no light.')
        await light.applyConstraints({ advanced: [{ torch: on }] })
        call.reply('changed', (w) => w.flag(on))
    })
}
```

It has the same names and order as the Swift. `m.view(name, ...)` gives a view: `pkg/modules/video/video.js` is a short one.

## The camera, and other pictures that move

`camera.live` is a picture that Blood draws itself. Whatever works on a box works on it: any shape, a spring, a drag,
zoom, opacity, glass on top. Frames go from the camera to the graphics card without a copy.

```blood
let round = v.style(ui.Style { corners: .Circle, radius: 80.0, clip_children: true })
v.stack("me", ui.Box { w: .Fixed(160.0), h: .Fixed(160.0), style: round }) { mut v =>
    v.shift(v.spring("x", if s.right { 200.0 } else { 0.0 }, ui.motion.SETTLE), 0.0)
    camera.live(mut v, "camera", ui.Size { w: 160.0, h: 160.0 }, camera.Live { front: true })
}
```

`camera.shoot(mut cmds)` takes a photo. It arrives in `App.heard` through `camera.heard`, as do codes and problems. The
camera runs while something on screen shows it, and stops by itself. The simulator has none, so there it is a moving test
picture. `gallery/lens.blood` throws one around.

Your own module can make such a picture, from a video decoder or a filter, say:

- In Swift, subclass `LivePicture`, call `show(_:)` with each `CVPixelBuffer` (32BGRA, in an IOSurface), and return it from
  your module's `live()`.
- In JavaScript, `m.live(({ show }) => ({ update(options) {}, stop() {} }))`, and `show(video, width, height)`.
- In Blood, `v.picture(key, size, "live:mymodule?words,for,update", .Fill)`.

`camera.preview` is Apple's own view behind the page. It cannot fade, and glass does not see it.

## UIKit views inside a screen

A module can also give you a view, as `maps` does. It scrolls with the page, and bars and sheets cover it.

- In Swift, subclass `NativeView`, read its settings in `update`, tell the app things with `say`, and return it from
  your module's `view(_:)`.
- In Blood, call `native.view(mut v, key, "maps.map", args, width, height, radius) { mut r => ... }`.

`pkg/modules/video` is a short one to copy.
