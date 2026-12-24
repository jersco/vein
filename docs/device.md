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
| `maps`, `video`, `web` | A [map](platforms.md#maps), a video player and web pages inside a screen. Sign-in through the browser |
| `http` | Requests and web sockets |
| `sqlite`, `files`, `secure` | A database, files, the Keychain |
| `store` | In-app purchases and subscriptions |
| `biometrics` | Face ID and Touch ID |
| `appleid`, `passkeys` | Sign in with Apple, and passkeys |
| `people` | [Contacts, calendar and reminders](#people-dates-and-things-to-do) |
| `sound` | Play, record, read aloud in a chosen voice, speed and pitch |
| `livephoto` | Pick a Live Photo and show it move |
| `scanner` | Paper scanned into flat, straight pictures |
| `player` | Music and podcasts that play on when the app is left, with lock screen controls |
| `speech` | Turns what someone says into words while they say it, with how loud it is |
| `motion` | Tilt, the accelerometer, gyroscope, compass field, barometer and light sensor, steps |
| `shortcuts` | Quick actions on the app's icon, and actions for Siri and the Shortcuts app |
| `receive` | Words, links and files that other apps [share into the app](#what-others-share-into-the-app) |
| `attest` | [Proof for your server](#proving-the-app-to-your-server) that it is your app on a real phone |
| `tracking` | Apple's [question before following someone](#asking-to-track) between apps |
| `haptics`, `clipboard`, `share` | Taps you can feel, copy and paste of words and pictures, the share sheet |
| `phone` | Model and device, language and place, battery, network and mobile network, links that open the app, reviews. The time, its zone, and how people there write dates. Putting the keyboard away (`phone.hide_keyboard`): a tap on a button leaves it up. A finger dragged down into it (`phone.drag_hides_keyboard`) |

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

Android and browsers do not say what became of a message: `.Done(.Unknown)` is all you get. In a test, answer with the
plugin's own events, such as `p.fake("compose.mail", compose.Event.Done(.Sent))`, `printing.Event.Printed(true)` and
`printing.Event.Made { path: "tmp:receipt.pdf", pages: 1 }`.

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

## Language, place and the phone itself

`phone.locale` answers with the languages the person asked for, their country and currency, how they write numbers and
whether they read right to left. `phone.device` says which phone this is, the app's own name and identifier, and in
`source` where this copy came from: `"store"`, `"testflight"`, `"web"`, another store's identifier or `""`.
`phone.cellular` says whether the mobile network is 4G or 5G: an iPhone gives no carrier name, and Android tells the
kind of network from version 13. `phone.address` is the address on the local network. Each answers once.

```blood
pub enum Msg { Start, Phone(phone.Event) }
pub struct App { currency: str = "", tablet: bool = false }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = phone.locale(mut cmds); let _ = phone.device(mut cmds) }
        .Phone(e) => match e {
            .Locale(l) => s.currency = l.currency.clone()
            .Device(d) => s.tablet = d.tablet
            _ => ()
        }
    }
}
```

## Hashes, random ids and encryption

No module is needed to hash or to encrypt: Blood's `std.crypto` has SHA-1 to SHA-3, HMAC, AES-GCM, ChaCha20-Poly1305,
Argon2, Ed25519 and X25519, and it runs the same on every platform. What only the phone can give is true randomness:
ask `secure.seed` once, keep the `Dice` it answers with, and take keys, nonces and ids from it. Keep a key in `secure`.

```blood
/// Twelve bytes of fresh nonce, then what was sealed. `key` is 32 bytes, kept in `secure`.
pub fn lock(mut dice: secure.Dice, key: [u8], text: str) -> str {
    let nonce = dice.roll()
    let out = std.bytes.Bytes.new()
    out.push_bytes(nonce[0..12])
    try { std.crypto.aes_gcm_seal(key, nonce[0..12], [], std.bytes.of_str(text).view_of(), mut out)? } catch { _ => return "" }
    std.enc.base64_str(out.view_of(), .UrlNoPad)
}

/// `.None` when the key is wrong or the text was changed on the way.
pub fn unlock(key: [u8], sealed: str) -> Option<str> {
    let text = std.bytes.of_str(sealed)
    let all = try { std.enc.base64_decode_vec(text.view_of(), .UrlNoPad)? } catch { _ => return .None }
    let out = std.bytes.Bytes.new()
    let bytes = all.view_of()
    if bytes.len() < 12 { return .None }
    try { std.crypto.aes_gcm_open(key, bytes[0..12], [], bytes[12..bytes.len()], mut out)? } catch { _ => return .None }
    .Some(std.text.from_utf8_slice(out.view_of()) ?? "")
}

pub fn fingerprint(text: str) -> str { std.enc.hex_str(std.crypto.sha256(std.bytes.of_str(text).view_of())) }
```

## Scanning paper

`scanner.scan` opens the phone's own document scanner: it finds the edges of the page, takes the picture, straightens it
and cleans it up, page after page. `Pages` brings a picture for each.
`printing.pdf_of_pictures` makes one PDF of them. Ask `scanner.here` before showing a button: a browser and a Mac
cannot scan, and Android needs Google Play services. On Android it is Google's ML Kit scanner, under
[its terms](https://developers.google.com/ml-kit/terms): it sends Google figures on how it is used, so say so in your
privacy notice.

```blood
pub enum Msg { Start, Scan, Scanner(scanner.Event), Printing(printing.Event) }
pub struct App { scans: bool = false, pages: Vec<str> = [], pdf: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = scanner.here(mut cmds) }
        .Scan => { let _ = scanner.scan(mut cmds, 0) }
        .Scanner(e) => match e {
            .Here(yes) => s.scans = yes
            .Pages(all) => {
                s.pages = all.clone()
                let _ = printing.pdf_of_pictures(mut cmds, s.pages.clone(), "scan.pdf")
            }
            .Failed(_) => ()
        }
        .Printing(e) => match e { .Made { path, .. } => s.pdf = path.clone(), _ => () }
    }
}
```

## Live Photos

`livephoto.pick` lets the person choose one Live Photo and answers with its two files, the picture and the moment of
video. `livephoto.photo` shows them: it moves while a finger rests on it, and in a browser too. Ask `livephoto.here`
before showing the button: Android and browsers cannot pick one.

```blood
pub enum Msg { Start, Pick, Live(livephoto.Event) }
pub struct App { lives: bool = false, still: str = "", video: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = livephoto.here(mut cmds) }
        .Pick => { let _ = livephoto.pick(mut cmds) }
        .Live(e) => match e {
            .Here(yes) => s.lives = yes
            .Picked { still, video } => { s.still = still.clone(); s.video = video.clone() }
            .Failed(_) => ()
        }
    }
}

// In `view`, once there is one:
// livephoto.photo(mut v, "moment", s.still, s.video, .Fill, .Fixed(240.0), 12.0)
```

## Video that goes on

`video.player` stops when the app is left. With `background: true` in its `video.Spec` it goes on, and on an iPhone or
iPad the person can also keep watching in a small window over other apps. Say so to iOS in app.json:
`"plist": {"UIBackgroundModes": ["audio"]}`. Apple turns down an app that says it and does not use it.

## Long listening

`sound.play` is for sounds that belong to a screen. For music, a podcast or a talk, use `player`: it plays on when the
person leaves the app or locks the phone, shows the title and picture there, and answers to the lock screen's buttons
and to headphones. It takes a file or an "https://" address. One track plays at a time.

`At` says where it is and whether it is playing, however that changed. With `skips`, `Next` and `Previous` arrive while
the app is away too: `play` the next track when you hear one, or `Finished`. `native.stop` ends it.

Only add `player` to an app that plays this way. It declares background audio to the App Store, and on Android a
service that plays in front of the person, and Apple turns down an app that declares it and does not use it.

```blood
pub enum Msg { Listen, Toggle, Player(player.Event) }
pub struct App { track: u64 = 0, playing: bool = false, episode: u64 = 0, episodes: Vec<str> = [] }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Listen => s.begin(mut cmds)
        .Toggle => if s.playing { player.pause(mut cmds, s.track) } else { player.go_on(mut cmds, s.track) }
        .Player(e) => match e {
            .At { playing, .. } => s.playing = playing
            .Finished => { s.episode += 1; s.begin(mut cmds) }
            .Next => { s.episode += 1; s.begin(mut cmds) }
            _ => ()
        }
    }
}

fn App.begin(mut s: App, mut cmds: ui.Cmds<Msg>) {
    if s.episode >= s.episodes.len() { return }
    s.track = player.play(mut cmds, player.Track { source: s.episodes[s.episode].clone(), title: "Episode ${s.episode + 1}", skips: true })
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

`store` sells what you set up in App Store Connect, and on Android what you set up in Google Play Console under the same
ids. Neither answers while you develop, so list practice products in `app.json` to build and try the page that sells them:

```json
"store": [
  { "id": "app.yearly", "name": "Yearly", "price": 79.99, "period": "year", "trial": "1 week" },
  { "id": "app.monthly", "name": "Monthly", "price": 9.99, "currency": "EUR", "period": "month" }
]
```

`store.products`, `buy`, `owned` and `restore` then work as they will for real. Buying asks whether to go through, fail or
cancel, and no money moves. Products with these ids come from the list and not from the App Store, in builds made for development
only: a release build does not carry the list. Delete the app to own nothing again. In a test, answer `store.products`
with `p.fake`.

On Android:

- Play only answers an app that is in Play Console, installed on a phone with Google Play, by somebody signed in to it.
  Elsewhere the calls fail with `unavailable`, so read `.Failed` and say so on your page.
- A one-time product stays owned: things that are used up and bought again are not supported there.
- The shop confirms every purchase for you. Checking it on a server of yours is up to that server.
- The first base plan of a subscription is sold, with its free trial if this person can still have one.
- The module brings Google's Play Billing library and what that needs (`com.google.android.gms`, Google's data transport,
  Firebase's encoders and AndroidX). It adds about 0.8 MB to the app, under the licences named in its `licenses.txt`, and
  the library reports on its own working to Google: say so in your Data safety form. An app without `store` gets none of it.

Real purchases on Android were not tried: that takes a Play Console account.

## Health

`vein add health`: Apple Health on an iPhone, Health Connect on Android 14 or later. `health.here` says whether there is
one to ask, so that you can leave the page about it out where there is none. `health.ask` asks, and does not say what was
allowed.

On Android, name each permission you use in `app.json`. Google Play asks why for every one, so the module names none, and
an app that names none has no Health there:

```json
"android": { "permissions": ["android.permission.health.READ_STEPS", "android.permission.health.READ_WEIGHT", "android.permission.health.WRITE_WEIGHT"] }
```

It is `READ_` or `WRITE_` and then `STEPS`, `DISTANCE`, `FLOORS_CLIMBED`, `ACTIVE_CALORIES_BURNED`,
`BASAL_METABOLIC_RATE`, `EXERCISE`, `HEART_RATE`, `RESTING_HEART_RATE`, `HEART_RATE_VARIABILITY`, `OXYGEN_SATURATION`,
`RESPIRATORY_RATE`, `WEIGHT`, `HEIGHT`, `BODY_FAT`, `BODY_TEMPERATURE`, `BLOOD_GLUCOSE`, `HYDRATION` (water), `NUTRITION`
(food, calories and caffeine) or `SLEEP`. `ask` asks to write only where `WRITE_` is named. Workouts also show energy,
distance and heart rate if you name those.

What differs from an iPhone:

- `CyclingDistance` and `SwimmingDistance` do not exist: Health Connect keeps one distance. Calls about them fail with
  `unavailable`.
- `RestingEnergy` and `ExerciseMinutes` can be read, not saved. Exercise minutes are the length of the workouts.
- `HeartRateVariability` is Android's measure (RMSSD), not Apple's (SDNN): do not compare the two.
- `watch` looks for something newer every half minute while the app is on screen.
- Android shows an app only what was written from 30 days before it was first allowed, unless you name
  `android.permission.health.READ_HEALTH_DATA_HISTORY` and the person agrees.

An app may not get all of a person's history: an iPhone with iOS 27 lets them share only a stretch of it, and Android has
the 30 days above. `health.shared(mut cmds, [.Steps, .Weight])` answers with how far back each may be read, and `None`
means all of it. Say so where you show history, so that nobody takes a short chart for everything they have.

In a test, answer with the plugin's own events, such as `p.fake("health.here", health.Event.Here(true))` and
`p.fake("health.today", health.Event.Today { kind: .Steps, value: 8000.0 })`.

## Quick actions and Siri

`shortcuts` puts actions on the app's icon, shown when it is held down, and hears which one was picked:

```blood
pub enum Msg { Notes, Shortcut(shortcuts.Event) }

// in `update`
.Notes => { let _ = shortcuts.set(mut cmds, [shortcuts.Action { id: "add", title: "Add a note", symbol: "plus" }]) }
.Shortcut(e) => match e { .Chosen(id) => s.open = id.clone(), _ => () }

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if shortcuts.heard(mut r) is .Some(e) { return .Some(.Shortcut(e)) }
    .None
}
```

On an iPhone or a Mac, Siri and the Shortcuts app can run actions too. These are built into the app, so they are listed
in `app.json`, at most ten, and come to the app as the same `Chosen`:

```json
"actions": [{ "id": "add", "title": "Add a note", "phrases": ["Add a note in {app}"], "symbol": "plus" }]
```

Siri only takes phrases that say the app's name, `{app}`; without `"phrases"` it is the title and the name. Either way
the action opens the app. On Android there are only the quick actions on the icon, which show the app's icon rather than
the symbol. A web page has neither, and `shortcuts.here` says so. In a test, pick one with `p.says(mut app, shortcuts.Event.Chosen("add"))`.
The Mac's and Siri's voice were not tried.

## What others share into the app

`receive` puts the app in the share sheet of other apps. Name the kinds it takes in `app.json`:

```json
"receives": ["text", "link", "image"]
```

The kinds are `text`, `link`, `image`, `video` and `file`, which is any file, a PDF too. There is nothing to call:

```blood
pub enum Msg { Shared(receive.Event) }

// in `update`
.Shared(e) => match e {
    .Got(x) => {
        s.note = if x.link != "" { x.link.clone() } else { x.text.clone() }
        s.files = x.files.clone()
    }
    .Failed(e) => s.note = e.words.clone()
}

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if receive.heard(mut r) is .Some(e) { return .Some(.Shared(e)) }
    .None
}
```

`files` are copies, as paths for `files.read` and `sui.picture`. They are temporary: keep what matters by writing it
into your own folder. What is shared comes from another app, so treat it as something a stranger typed.

- **Android** opens the app and hands it over at once.
- **iPhone, iPad and Mac.** The app gets a small page in the share sheet, which saves what was shared, says so and
  closes. iOS does not let that page open the app, so `Got` comes when the person next opens it, or at once if it is
  already in front. The page is a second program, with an identifier of its own (your bundle and `.share`) and an app
  group. Xcode makes both when it signs, and a free team may only make ten identifiers a week.
- **A web page** cannot be shared into.

The Gallery has the row but no `"receives"` in its app.json, so that trying it takes no identifier from your team: add
`"receives": ["text", "link", "image"]` to `gallery/app.json` to turn it on.

In a test, share with `p.says(mut app, receive.Event.Got(receive.Shared { link: "https://blood-lang.org" }))`. A real
iPhone and the Mac were not tried.

## Proving the app to your server

`attest` gets a statement from Apple or Google that your server can check, so that it can turn away a changed copy or a
script that pretends to be your app. The phone judges nothing: everything goes to your server, which also makes up the
challenge. It is slow and limited, so use it for what matters, such as signing up, and not for every request.

```blood
pub enum Msg { Join, Attest(attest.Event) }

// in `update`
.Join => { let _ = attest.new_key(mut cmds) }
.Attest(e) => match e {
    .Key(id) => { s.key = id.clone(); let _ = attest.prove(mut cmds, id, s.challenge) }
    .Proof(p) => s.to_server = p.clone()
    _ => ()
}

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if attest.heard(mut r) is .Some(e) { return .Some(.Attest(e)) }
    .None
}
```

**iPhone and Mac: App Attest.** `new_key` once and keep the id with `secure`, `prove` it once, then `sign` what you
send. The words are hashed with SHA-256 before Apple sees them, and your server does the same before it compares.
[Apple's page](https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server) says
how to check a proof and a signature. A simulator cannot, and `here` says so. A build you run yourself is answered by
Apple's sandbox, and one from TestFlight or the store by the real service.

**Android: Play Integrity.** Call `check` with what you are about to send. The answer is sealed: your server hands it to
Google, which says what it thinks of the app and the phone, and repeats the SHA-256 (base64, URL safe) of your words.
To set it up, make a Google Cloud project, turn on the Play Integrity API for it, link it to the app in Play Console,
and name its number in `app.json`:

```json
"integrity": { "cloud_project": "123456789012" }
```

The module brings Google's Play Integrity library and what it needs, about 20 libraries, into an Android app that has
it and into no other; their terms are in the app's `licenses.txt`.

None of this was tried against Apple's or Google's service: it takes a real iPhone, and a project and an app in Play
Console. Test what your app does with the answers by saying what comes back:
`p.fake("attest.new_key", attest.Event.Key("k1"))`.

## Asking to track

Apple asks the person before an app follows them into other companies' apps and sites, for ads or anything else.
`tracking.ask` shows that question and `tracking.state` reads the answer. With a yes comes the advertising id. Say in
`app.json` why you ask, in your own words:

```json
"plist": { "NSUserTrackingUsageDescription": "Shows you ads for things you have looked at." }
```

`here` says no on Android and the web. Android has no such question, and no module of Vein's brings Google's ads library:
an app that wants Android's advertising id adds it in a plugin of its own, with `play-services-ads-identifier` and the
`com.google.android.gms.permission.AD_ID` permission. Test with
`p.fake("tracking.ask", tracking.Event.State { allowed: true, asked: true, id: "test" })`.

## Links to your site

A link with a scheme of your own, such as `myapp://notes/1`, takes `"links": ["myapp"]` in `app.json`. For the
ordinary links of your site, `https://example.com/notes/1`, name the site:

```json
"domains": ["example.com"]
```

Either way the link comes as `phone.Opened(link)`, whether it started the app or found it running. A site has to agree,
or its links keep opening in the browser:

- **iPhone and Mac.** `/.well-known/apple-app-site-association` on the site holds
  `{"applinks": {"details": [{"appIDs": ["TEAMID.com.example.app"], "components": [{"/": "/notes/*"}]}]}}`, and for
  passkeys `"webcredentials": {"apps": [...]}` beside it. It takes the paid Apple Developer Program.
- **Android.** `/.well-known/assetlinks.json` names your app's bundle and the SHA-256 of the key you sign with, with the
  relation `delegate_permission/common.handle_all_urls`.

No link from a real site was tried: on Android the app was let open them by hand, on an iPhone only what it claims was
checked.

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

- **iPhone and Mac.** In `app.json`: `"domains": ["example.com"]` ([links](#links-to-your-site)), which needs the paid Apple Developer Program. On the site, `/.well-known/apple-app-site-association` holds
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

## People, dates and things to do

```blood
let _ = people.pick(mut c)         // one contact, chosen by the person, with no permission
let _ = people.all(mut c)          // every contact: .All(Vec<people.Contact>)
let _ = people.add(mut c, people.Appointment { title: "Dentist", from: at, to: at + 3600.0 })
let _ = people.agenda(mut c, at, at + 86400.0)
let _ = people.remind(mut c, people.Reminder { title: "Water the basil", due: at })   // .Added(id)
let _ = people.reminders(mut c)    // those not done
let _ = people.finish(mut c, id)
```

Times are seconds since 1970. Android keeps no list of reminders an app can reach, and a browser can only pick contacts
(Chrome on Android) and hand out a calendar file. Ask `people.here` once, and leave out the button for what answers
`Here { contacts: false, .. }` or `reminders: false`. In a test, say what the device answers:
`p.fake("people.all", people.Event.All([people.Contact { name: "Ada" }]))`.

A pasted picture is a copy in a temporary file, so `files` and `photos` work on it:

```blood
let _ = clipboard.paste_picture(mut c)        // .Picture(path)
clipboard.copy_picture(mut c, "photos/1.jpg")
```

## Writing your own

A module of your own is a plugin: [plugins.md](plugins.md) takes you from `vein new plugin` to one that others add.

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
