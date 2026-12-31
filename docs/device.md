# Using the phone

Each plugin is a Blood package with a little Swift beside it. `vein add health` puts one in your app. Its frameworks, permission texts and entitlements come along. In a browser its JavaScript does the work.
Not everything exists on a Mac or in a browser: [platforms.md](platforms.md#what-works-where) has the list.

| Plugin | What it does |
|---|---|
| `health` | Reads and saves 52 kinds of data, such as steps, heart rate, weight and what food holds. Keeps what your app has in step, such as meals. Sleep, workouts, daily totals, live updates, news while the app is closed |
| `widgets` | Widgets and Live Activities, see [widgets.md](widgets.md) |
| `notify` | [Notifications](#notifications) after a time, at a time, or again and again, with buttons. Badges |
| `push` | Messages from your server, through Apple, Google and the browser |
| `background` | A run now and then, and [time to finish something](#work-in-the-background) |
| `transfers` | [Downloads and uploads](#downloads-and-uploads-while-the-app-is-away) that go on without the app |
| `location` | Where the phone is, once or as it moves. Compass. [Addresses](#addresses) |
| `geofence` | Says when the phone enters or leaves a place, also while the app is closed |
| `trip` | Where the phone goes while the app is away |
| `photos` | [Choose pictures and videos](#sending-a-picture), crop, turn and resize them, take a still from a video, add one to the person's photos |
| `compress` | [A smaller video](#a-smaller-video) to send: an MP4 of at most so many bytes |
| `camera` | [The phone's camera app](#sending-a-picture), or a [live camera](#the-camera-and-other-pictures-that-move) you can animate, with QR and bar codes (on Android with `barcodes`) |
| `library` | [The phone's photos](#the-photo-library): albums, the newest first, saving into them |
| `screen` | How bright it is, which way it turns, keeping it out of screenshots, the system's bars |
| `compose` | The phone's sheets for writing an email or a text message |
| `printing` | Prints a page or a file, and makes PDFs |
| `maps`, `video` | A [map](platforms.md#maps) and a video player inside a screen |
| `web` | Sign-in through the browser, and pages in [the system's browser](#a-page-in-the-systems-browser) |
| `webview` | [Web pages inside the app](#a-browser-and-pages-in-a-screen): in a screen, a browser of the app's own, and Blood that reads and drives them |
| `http` | Requests and web sockets |
| `report` | [Events, errors and crashes](#events-errors-and-crashes), kept until your app has sent them |
| `posthog` | [PostHog](posthog.md): events, people, feature flags, errors and crashes |
| `sqlite`, `files`, `secure` | A database, files, the Keychain |
| `store` | In-app purchases and subscriptions |
| `biometrics` | Face ID and Touch ID |
| `appleid`, `passkeys` | Sign in with Apple, and passkeys |
| `contacts` | [Pick a contact, or read them all](#people-dates-and-things-to-do) |
| `calendar` | [Appointments and reminders](#people-dates-and-things-to-do) |
| `sound` | Play short sounds, and [read aloud](#reading-aloud) in a chosen voice, speed and pitch |
| `recorder` | [The microphone into a file](#recording), also while the app is away |
| `livephoto` | Pick a Live Photo and show it move |
| `scanner` | Paper scanned into flat, straight pictures |
| `ocr` | [The words in a picture](#reading-the-words-in-a-picture), with where each stands |
| `barcodes` | [QR and bar codes in a picture](#reading-the-codes-in-a-picture), and in the live camera on [Android](#the-camera-and-other-pictures-that-move): add it beside `camera` |
| `player` | Music and podcasts that play on when the app is left, with lock screen controls |
| `dictation` | Turns what someone says into words while they say it, with how loud it is |
| `sensors` | Tilt, the accelerometer, gyroscope, compass field, barometer and light sensor, steps |
| `ble` | [Bluetooth devices](#bluetooth-devices): finding them, reading, writing and hearing what they send |
| `nfc` | [NFC tags](#nfc-tags): reading what is on one, and writing to it |
| `shortcuts` | Quick actions on the app's icon, and actions for Siri and the Shortcuts app |
| `search` | The app's things in [the phone's own search](#the-phones-search) |
| `ai` | [The phone's own language model](#the-phones-language-model): answers, streamed or as a struct of yours |
| `receive` | Words, links and files that other apps [share into the app](#what-others-share-into-the-app) |
| `attest` | [Proof for your server](#proving-the-app-to-your-server) that it is your app on a real phone |
| `tracking` | Apple's [question before following someone](#asking-to-track) between apps |
| `haptics`, `clipboard`, `share` | Taps you can feel, copy and paste of words and pictures, the share sheet |
| `review` | Asking for a review without leaving the app: the App Store's box, or Google Play's |
| `application` | What the app is and where its copy came from, away and back, the time and its zone, the person's languages and how they write numbers, links to other apps, the screen staying on. Putting the keyboard away (`application.hide_keyboard`): a tap on a button leaves it up. A finger dragged down into it (`application.drag_hides_keyboard`) |
| `device` | The model and system, the battery, the network |
| `cellular` | Whether the mobile network is 4G or 5G. On Android it adds the permission for the phone's basic state |

## Calling one

A call goes out from `App.update`. The answer comes back as a message, like everything else.

```blood
pub enum Msg { Refresh, Health(health.Event) }

// in `update`
.Refresh => { let _ = health.today(mut cmds, .Steps) }
.Health(e) => match e { .Today { value, .. } => s.steps = value, .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }, _ => {} }

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if health.heard(mut r) is .Some(e) { return .Some(.Health(e)) }
    .None
}
```

- Say in your own words why you need a permission: `"plist"` in `app.json`. The plugin's text is only a fallback.
- `call` returns an id, which ends a running call: `unwatch` for what listens (`location.unwatch(mut cmds, id)`), `cancel`
  for what is at work, `finish` for what you opened, such as a socket. `native.stop` does the same for any call.
- Every failure is a `native.Error` with a fixed `code` (`denied`, `missing`, `cancelled`, `unavailable`, `failed`)
  and `words` you can show. `their_code` is what a company's kit or a server called it, or "". `cancelled` is the person
  closing a sheet or saying no to what it offered: `why.cancelled()` says so, and an app shows nothing for it.
- `gallery/device.blood` uses nearly all of them.

## Can this device, and may the app

`here` asks whether this device can do a thing at all, and is answered with `.Here(native.Here)`: `.Yes`, or why not
(`.NoneHere`, `.TurnedOff`, `.NotSetUp`, `.NotYet`). Ask it before you offer what not every device has, such as a tap
to feel (`haptics`), a lock to open (`biometrics`) or the words someone says (`dictation`). Where a plugin can do several things, as `screen`, `sensors` and
`compose` can, `.Here` carries a struct with one `native.Here` for each. `access` asks whether the app may, without bothering the person,
and `ask` asks them. Both are answered with `.Access(native.Access)`:

```blood
.Open => { let _ = notify.access(mut cmds) }
.Allow => { let _ = notify.ask(mut cmds) }
.Settings => application.open_settings(mut cmds)
.Notify(.Access(may)) => s.may = may

// in `draw`
match s.may {
    .CanAsk => vein.button(mut v, e, "ask", "Turn on reminders", .Allow)
    .SettingsOnly => vein.button(mut v, e, "settings", "Open Settings", .Settings)
    .Allowed | .Partly | .Forbidden => ()
}
```

A person who said no is not asked again: `.SettingsOnly` says that all you can do is send them to the settings.
`.Partly` is some of it, such as only a rough place, or a place only while the app is open. `.Forbidden` is out of their
hands, as on a child's phone.

`notify`, `location`, `geofence`, `trip`, `ble`, `sensors`, `dictation` and `tracking` have both. A call that needs
permission still asks by itself the first time: `ask` is for choosing the moment. Two asked at once are shown one after
the other. `push` goes by `notify`'s answer. Health has neither: an iPhone never says what was allowed, so `health.ask`
answers `.Asked`, and you read what you can.

## Asking a server

`http.get` asks and `http.post_json` sends. For any other method, headers or a time limit, `http.send` takes an
`http.Request`. The answer says so whatever the status is: look at `res.ok()`.

```blood
.Load => { let _ = http.send(mut cmds, http.Request { url: "https://example.com/items", headers: [http.Header { name: "Authorization", value: "Bearer ${s.token}" }] }) }
.Http(e) => match e {
    .Got(res) => if res.ok() { s.items = try { std.json.decode<Vec<Item>>(res.text())? } catch { _ => [] } } else { s.note = "The server said ${res.status}." }
    .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }
    _ => {}
}
```

- For something large, name a file in `save_to`: it is written there, and `.Progress` says how far it is.
- Each call returns an id, and `http.cancel(mut cmds, id)` gives up on it.
- A phone keeps no cookies between requests; a browser handles its own, and asks only servers that allow your page.
  With `cookies: true` a web app also sends and keeps cookies for a server on another address, which must then name your
  page's address in `Access-Control-Allow-Origin` (not `*`) and answer `Access-Control-Allow-Credentials: true`.
- A redirect to another server, port or scheme takes only the headers that are nobody's secret (`Accept`,
  `Accept-Language`, `Accept-Encoding`, `Content-Type`, `Content-Length`, `Range`, `User-Agent` and `If-*`) along:
  `Authorization`, `Cookie` and any header of the app's own, such as `x-api-key`, stay behind.
- To go on after the app is closed, use [`transfers`](#downloads-and-uploads-while-the-app-is-away).

**A web socket** stays open and sends as things happen:

```blood
.Join => { s.line = http.socket(mut cmds, "wss://example.com/room") }
.Say => http.write(mut cmds, s.line, s.draft)
.Http(.Message(words)) => s.said.push(words.clone())
.Http(.Closed) => s.line = 0
```

`http.socket_with` sends headers along, for a server that wants a token; browsers do not allow that.
`http.finish(mut cmds, s.line)` closes it.

A line can die without a word, as when the server loses its power. A phone pings it every 25 seconds while the app is in
front, and one that has not answered 20 seconds later is `.Failed` as a dropped connection is. A browser gives a page no
way to ping: there, have the app write a small message of its own now and then, such as from `cmds.after`, have the server
answer it, and `finish` and open the line again when nothing has come for a while.

A phone closes an app's connections soon after the app is left, so a line is often `.Failed` by the time the person is
back. Open it again then.

## Sending a picture

Two packages hand you a picture. `photos.pick` lets the person choose from what they have, and asks for no permission:
it answers `Picked`. `photos.pick(mut cmds)` is one picture, `photos.pick(mut cmds, 5)` up to five and
`photos.pick(mut cmds, 0)` as many as the system lets them; a third word, `.Videos` or `.Both`, lets them choose videos
instead or as well. Each one comes with its `path`, `width` and `height`, its file's `size` in bytes, its `mime` type and,
for a video, its `length` in seconds. On Android that is the system's photo picker from Android 13, and on 11 and 12 where an update
brought it; older phones show their file browser. `camera.take` opens the phone's own camera app, and answers `camera.Event.Photo` with the
picture's `path`, `width` and `height`. Either way the picture is as it is, which can be large and, from an iPhone,
HEIC. `photos.jpeg` makes an upright JPEG copy no longer than you say on its longer side, and answers `Picked` with it.
In a test, `p.fake("photos.jpeg", photos.fake.picked(["tmp:photos/small.jpg"]))` and
`p.fake("camera.take", camera.fake.photo("tmp:a.jpg"))`.

```blood
pub enum Msg { Add, Photos(photos.Event) }

// in `update`
.Add => { let _ = photos.pick(mut cmds) }
.Photos(e) => if e is .Picked(all) && all.len() > 0 { if s.copying { s.picture = all[0].path.clone(); s.copying = false } else { let _ = photos.jpeg(mut cmds, all[0].path.clone(), 1600); s.copying = true } }
```

`camera.take_video(mut cmds, 30)` opens the camera app for one video of at most 30 seconds and answers `Video(path)`.
To record with the live camera inside your own screen, call `camera.record` and then `camera.finish`: `camera.Event`
says `Recording` and then `Video(path)`. An iPhone and a browser ask for the microphone when that starts. On Android it
has sound only in an app that may use the microphone: one with `recorder`, or with
`"android": { "permissions": ["RECORD_AUDIO"] }` in `app.json`. An iPhone's simulator has no camera to record with.
A video arrives in `tmp:`, which a phone short of room empties: keep it at once, with `photos.save` or in a file of
your own.

A photo from the live camera on an iPhone is HEIC where the phone makes that and JPEG where it does not, and its name
ends `.heic` or `.jpg` to match. It and a video are level as the phone is held, also in an app that does not turn.

`photos.edit` does more than shrink: it mirrors, turns, crops and resizes, in that order, and writes a new copy.
`photos.frame` takes a still from a video, for a thumbnail, say. They all answer
`Picked`. `photos.save` adds the result to the person's photos: the person is asked to let the app add, never to look.
To put it in an album of your own, use [`library.save`](#the-photo-library), which has to see the library.

```blood
pub enum Msg { Turn(str), Still(str), Keep(str), Photos(photos.Event) }

// in `update`
.Turn(path) => { let _ = photos.edit(mut cmds, path, photos.Edit { turn: 90.0, longest: 1600 }) }
.Still(video) => { let _ = photos.frame(mut cmds, video, 1.0, 600) }
.Keep(path) => { let _ = photos.save(mut cmds, path) }
.Photos(e) => match e { .Picked(all) => if all.len() > 0 { s.picture = all[0].path.clone() }, .Saved(_) => s.note = "Saved", .Failed(why) => if !why.cancelled() { s.note = why.words.clone() } }
```

In a test, `p.fake("photos.edit", photos.fake.picked(["tmp:photos/turned.jpg"]))` and
`p.fake("photos.save", photos.Event.Saved("tmp:photos/turned.jpg"))`.

## Cropping a picture

`photos` brings a crop screen, drawn in Blood, so it is the same on every platform: the person pinches and drags the
picture, pulls a corner, picks Free, Square, 4:3 or 16:9, and turns it a quarter turn at a time. Keep a
`photos.Cropper` in your app, open it with a picture as `photos.pick` told of it, and draw it once in your screen,
outside its scrolling lists. Done cuts the picture with `photos.edit`, and `Picked` brings the new copy: `s.crop.cut`
tells it from a fresh pick.

```blood
pub struct App { crop: photos.Cropper = photos.Cropper {}, face: str = "" }
pub enum Msg { Add, Photos(photos.Event), Crop(photos.CropTap) }

// in the screen
photos.cropper(mut v, e, s.crop) { move t => .Crop(t) }

// in `update`
.Add => { let _ = photos.pick(mut cmds) }
.Photos(e) => {
    if e is .Failed(_) { s.crop.failed() }
    if e is .Picked(all) && all.len() > 0 { if s.crop.cut(all) is .Some(photo) { s.face = photo.path.clone() } else { s.crop.open(all[0]) } }
}
.Crop(t) => s.crop.follow(t, mut cmds)
```

`s.crop.open(all[0], .Some(1.0))` keeps one shape, width over height, and offers no other: a square for a face.
`s.crop.longest = 512` also shrinks what was cut. To cut it yourself, take `s.crop.area()`, the part to keep in pixels,
or `s.crop.change()`, what Done would ask of `photos.edit`. In a test the screen works under the test phone's fingers:
`p.pinch(mut app, "Picture", 2.0)`, `p.drag_by(mut app, "Bottom right corner", -60.0, -60.0)`, `p.tap(mut app, "Done")`.

## The photo library

`library` shows and changes what is in the person's photos, for a screen of your own: a feed, a picker that looks like
your app, a backup. To only let someone pick a few pictures, use `photos.pick`, and to only add one, `photos.save`:
neither has to see the library.

```blood
pub enum Msg { Open, Older, Send(str), Library(library.Event) }

// in `update`
.Open => { s.items = []; let _ = library.page(mut cmds, "", 0, 60) }
.Older => { let _ = library.page(mut cmds, "", s.items.len().to_i64(), 60) }
.Send(id) => { let _ = library.copy(mut cmds, id) }
.Library(e) => match e {
    .Page { items, more, .. } => { for x in items { s.items.push(x.clone()) }; s.more = more }
    .Copied { path, .. } => s.file = path.clone()
    .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }
    _ => ()
}

// in the screen, one cell of a lazy grid
vein.picture(mut v, e, "p", library.picture(s.items[i].id), "A photo", 110.0, 110.0, vein.PictureSpec {})
```

- `library.page` gives items newest first, a page at a time. `library.albums` lists the albums, and an album's id takes
  the place of `""`. `library.picture(id)` is a small picture the phone makes at the size shown, so the grid scrolls
  freely. `library.copy` gives the whole file.
- A person may let the app see only some photos. `library.access` and `library.ask` answer how much it sees, in the
  words of [every permission](#can-this-device-and-may-the-app): `.Allowed` is all of it, `.Partly` only what they
  chose. Where it is `.Partly`, offer a button that calls `library.choose`, then ask for the first page again.
- `library.save(path, "Trips")` puts a picture or video of yours into an album, which it makes when there is none.
- Each item of a page says whether it is a `favorite`, so that you can draw a heart on it.
- `library.favorite(id, true)` marks an item, `library.add_to(album, ids)` puts items into an album, and
  `library.delete(ids)` removes them. They answer `Changed`, `Changed` and `Deleted(ids)`, which names what is really
  gone. The system asks the person where it has to: a "no" is `Failed` with the code `cancelled`.
- Android 10 is different: its own question about one picture forgets the picture and leaves the file on the phone. So
  there an app with `library` keeps the older kind of access to the storage (the manifest says
  `requestLegacyExternalStorage`, and `WRITE_EXTERNAL_STORAGE` up to Android 10). The person is asked once for the
  storage, not about each picture, and a "no" is `Failed` with the code `denied`. Saving asks nothing.
- An album is not the same thing on both. An iPhone lists an item in the album and keeps it where it was. On Android an
  album is a folder, so `add_to` moves the file, and only into folders Android lets that kind of file into. Android 10
  has no favorites.
- On Android the app has to declare the permissions itself, so that one which only saves pictures never asks to see
  them: `"android": { "permissions": ["READ_MEDIA_IMAGES", "READ_MEDIA_VIDEO", "READ_MEDIA_VISUAL_USER_SELECTED",
  "READ_EXTERNAL_STORAGE"] }` in `app.json`. Without them `page` answers `unavailable`. Google Play asks why an app
  needs these, and turns down one that only wants the person to pick a picture.
- A browser cannot read or change the library, and only downloads on `save`. On a Mac there is no `choose`.

In a test, `p.fake("library.page", library.Event.Page { album: "", from: 0, items: [], more: false })`.

## The screen

What you change with `screen` stays until you change it back. To keep the screen from turning off, use
`application.stay_awake`. While you make the app, `application.frame_meter` shows over it how quickly its pictures come.
`screen.here` answers what this device can do, so that you can leave out what it cannot: a Mac and a
browser can do very little of this.

```blood
pub enum Msg { Start, Film, ShowCode, Screen(screen.Event) }

// in `update`
.Start => { let _ = screen.here(mut cmds) }
.Film => { let _ = screen.lock(mut cmds, .Landscape); let _ = screen.status_bar(mut cmds, .Auto, true) }
// A ticket to scan: bright, and kept out of screenshots.
.ShowCode => { let _ = screen.set_brightness(mut cmds, 1.0); let _ = screen.protect(mut cmds, true) }
.Screen(e) => match e { .Here(h) => s.can_turn = h.turn == .Yes, .Screenshot => s.note = "You took a screenshot", _ => {} }
```

`screen.watch_capture` tells you of screenshots and of recording until you `screen.unwatch` it. An iPad, or a window that
can be resized, may not obey `lock`, and from Android 16 no tablet or unfolded phone does: `screen.here` says so. The
brightness goes back when the app goes away, and returns when it comes back. `screen.restore_brightness` gives it back
before that.

`screen.ready` takes away a launch screen that `app.json` holds, once what your app shows first is there:
[The launch screen](platforms.md#the-launch-screen).

In a test, `p.fake("screen.here", screen.fake.here())`, and answer `screen.capture` with `screen.fake.screenshot()`.

## Email, messages and printing

`compose.mail` and `compose.message` open the phone's own sheet. The person reads it, changes it and sends it, or not: an
app cannot send one by itself. Ask `compose.here` first, and leave the button out where nothing can write one.

`printing.page` opens the print dialog for a page of HTML, and `printing.file` for a PDF or a picture. `printing.pdf` and
`printing.pdf_of_pictures` make a PDF file without asking anything, to share or to keep. A browser cannot make a PDF of
a page of HTML, only of pictures.

A PDF that they make is on A4 paper, wherever the device is. For North America's say so:
`printing.pdf(mut cmds, html, "tmp:receipt.pdf", printing.Paper.letter())`, and the same for `pdf_of_pictures`. In a
print dialog the paper is the printer's and the person's.

```blood
pub enum Msg { Report, Print, Export, Compose(compose.Event), Printing(printing.Event) }

// in `update`
.Report => { let _ = compose.mail(mut cmds, compose.Mail { to: ["help@example.com"], subject: "A problem", body: s.note.clone() }) }
.Print => { let _ = printing.page(mut cmds, "<h1>Receipt</h1><p>${s.total}</p>") }
.Export => { let _ = printing.pdf(mut cmds, "<h1>Receipt</h1>", "tmp:receipt.pdf") }
.Compose(e) => match e { .Done(.Sent) => s.note = "Thank you", _ => {} }
.Printing(e) => match e { .Made { path, .. } => { let _ = share.file(mut cmds, path) }, .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }, _ => {} }
```

Android and browsers do not say what became of a message: `.Done(.Unknown)` is all you get. In a test, answer with the
plugin's own events, such as `p.fake("compose.mail", compose.Event.Done(.Sent))`, `printing.Event.Printed(true)` and
`printing.Event.Made { path: "tmp:receipt.pdf", pages: 1 }`.

## Addresses

```blood
let _ = location.address_of(mut c, 51.5081, -0.0759)   // .Named(location.Address)
let _ = location.find(mut c, "10 Downing Street, London")   // .Found(Vec<location.Spot>), empty when nothing is known
```

iPhone, Mac and Android ask Apple's or Google's maps, so it needs a connection and no permission, and they refuse an app
that asks again and again. A browser has nothing to ask and fails with `unavailable`. `find` takes an address or a
landmark's name. Android can leave `city` empty, as an Android 15 emulator did for places in London. In a test:
`p.fake("location.find", location.Event.Found([location.Spot { lat: 51.5, lon: -0.1, address: location.Address { city: "London" } }]))`.

## Where the phone is

```blood
let _ = location.last(mut c)                    // .At(place) the phone already knows, at once
let _ = location.once(mut c)                    // .At(place), about a hundred meters
let id = location.watch(mut c, 5.0, .High)      // .At(place) each time it moved about 5 meters
```

Both `once` and `watch` take how exact to be, under Expo's names: `.Lowest` (3 km), `.Low` (1 km), `.Balanced` (100 m,
what you get if you say nothing), `.High` (10 m), `.Highest` and `.BestForNavigation`. The more exact, the more
battery: up to `.Balanced` a phone works from Wi-Fi and cell towers and is quick to answer; from `.High` it turns the
satellite receiver on, which is the costly part of a watch. A browser only knows two grades, and takes `.High` and above
for the exact one. The person may let an app know only a rough place, whatever it asks: `.Partly` in `Access`.

`last` is for a first screen: it turns nothing on, and the `time` and `accuracy` of the place say how much to trust it.
It fails with `missing` where the phone remembers none, which a browser often does; then ask with `once`.

## Which way it points

```blood
let id = location.compass(mut c)          // .Heading(degrees), clockwise from north, until
location.unwatch(mut c, id)
```

A phone whose app may already know where it is (`location.ask`) says true north; without that, and in a browser, it is
magnetic north, which is some degrees off and far more near the poles. The heading is that of the top of the screen, so
it follows the app as it turns.

## Sensors

`sensors.here` answers which sensors there are. `sensors.sense` reads one so many times a second until `sensors.unwatch`:
the number is how often, not the milliseconds in between. A push is in g, where 1.0 is as strong as gravity, not in
meters a second each second. A simulator has none. An iPhone does not tell apps how bright it is, and Android keeps no
history of steps.

An app that counts steps with `sensors.watch_steps` names the permission in app.json for Android, since Google Play asks
why: `"android": { "permissions": ["ACTIVITY_RECOGNITION"] }`. Without it `here` answers `.NotSetUp` for steps and
`watch_steps` fails with those words. Tilt and the other sensors need none, and `access` answers `.Allowed` for them.

`sensors.watch` sends where gravity pulls and how the phone is being pushed. `sensors.watch_attitude` sends the same
phone as three angles in radians, the same on iPhone, Android and the web: `pitch`, how far the top is tipped up,
`roll`, how far the right side is tipped down, and `yaw`, how far it has turned since you began. Held near upright,
`yaw` and `roll` turn about nearly the same line and can jump by half a turn; gravity says more there.

```blood
pub enum Msg { Start, Level(bool), Sensors(sensors.Event) }
pub struct App { has_level: bool = false, reading: u64 = 0, x: f64 = 0.0, y: f64 = 0.0 }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = sensors.here(mut cmds) }
        .Level(on) => if on { s.reading = sensors.sense(mut cmds, .Accelerometer, 30.0) } else { sensors.unwatch(mut cmds, s.reading) }
        .Sensors(e) => match e {
            .Here(h) => s.has_level = h.accelerometer == .Yes
            .Reading { x, y, .. } => { s.x = x; s.y = y }
            _ => ()
        }
    }
}
```

`Pressure` comes with the meters climbed since you began. `sensors.steps_between` asks an iPhone for the steps of up to a
week. In a test, `sensors.fake.here()`, `sensors.fake.reading(.Accelerometer, 0.0, 0.0, -1.0)` and
`sensors.fake.attitude(0.1, 0.0, 0.0)`.

## Bluetooth devices

`ble` talks to Bluetooth Low Energy devices: heart rate straps, sensors, lamps, a board of your own. A device offers
services, a service holds characteristics, and each of those holds bytes. All three are named by UUIDs; the short ones
of the Bluetooth standard go in as they are.

```blood
pub enum Msg { Look, Pick(str), Ble(ble.Event) }
pub struct App { found: Vec<ble.Device> = [], looking: u64 = 0, beats: i64 = 0, note: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Look => { s.found = []; s.looking = ble.scan(mut cmds, ["180d"]) }
        .Pick(id) => { ble.unwatch(mut cmds, s.looking); let _ = ble.connect(mut cmds, id) }
        .Ble(e) => match e {
            .Found(device) => s.found.push(device.clone())
            .Connected { id, .. } => { let _ = ble.watch(mut cmds, id, "180d", "2a37") }
            .Value { bytes, .. } => if bytes.len() > 1u64 { s.beats = bytes[1].to_i64() }
            .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }
            _ => ()
        }
    }
}
```

- `ble.here` answers whether this device has Bluetooth at all, without asking the person. Ask before you show a button.
- `ble.scan` answers `Found` once for each device until `ble.unwatch` of the number it returns. Give the services you
  are after, so that the list is short.
- `ble.connect` answers `Connected` with every characteristic and what it allows. `read`, `write` and `watch` take its
  service and id. `ble.disconnect` lets the device go; a connection that is lost answers `Disconnected` by itself.
- `Device`, `Characteristic` and `Value` give UUIDs in full. Compare them with `ble.uuid("180d")`, which writes a short
  one out.
- `write` waits for the device to say it got the bytes. `confirm: false` sends without waiting, where the
  characteristic allows it. Cut long messages into pieces of about 180 bytes.
- The first call asks the person whether the app may use Bluetooth. An iPhone shows the words of
  `NSBluetoothAlwaysUsageDescription`: put your own under `"plist"` in `app.json`. Before Android 12 the phone asks for
  the location instead.
- A browser cannot listen for devices: `scan` opens its own list, and the person picks one. The page reaches only the
  services you named in `scan`, and `signal` is 0. Chrome and Edge have this, Safari and Firefox do not.
- An iPhone simulator has no Bluetooth and an Android emulator finds no devices, so try it on a phone. The Gallery has a
  page for it.

In a test, answer for the device with `native.reply(ble.Event.Found(…))`, as in `pkg/plugins/ble/ble_tests.blood`.

## NFC tags

`nfc` reads and writes the tags that are stuck on posters, boxes and cards. A tag holds records in the NDEF form every
phone reads: words, a link, or bytes of a kind you name.

```blood
pub enum Msg { Tap, Label, Nfc(nfc.Event) }
pub struct App { words: str = "", note: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Tap => { let _ = nfc.read(mut cmds) }
        .Label => { let _ = nfc.write(mut cmds, [nfc.link("https://example.com/box/7"), nfc.text("Box 7")]) }
        .Nfc(e) => match e {
            .Read(tag) => for r in tag.records { if r.kind is .Text { s.words = r.text.clone() } }
            .Written => s.note = "Written"
            .Failed(why) => if !why.cancelled() { s.note = why.words.clone() }
            .Here(_) => ()
        }
    }
}
```

- `nfc.read` and `nfc.write` wait for a tag, answer once, and stop waiting. `nfc.cancel` with the number they return
  gives up sooner. An iPhone shows its own sheet with your `message` on it; on Android and in a browser say on your
  screen that the app is waiting.
- `nfc.link`, `nfc.text` and `nfc.data(mime, bytes)` make records. `write` replaces what the tag held. A small tag holds
  about 130 bytes: `room` in `Tag` says how many.
- `nfc.here` answers whether this device can reach tags, and `.TurnedOff` where the person has NFC off. Ask before you
  show a button.
- An iPhone needs a paid Apple developer team for this: `vein` adds the entitlement. An app signed with a free team
  turns it off in `app.json`, `"entitlements": { "com.apple.developer.nfc.readersession.formats": false }`, and then
  cannot read tags. Put your own words for the person under `"plist"`, `NFCReaderUsageDescription`.
- In a browser only Chrome on Android reaches tags. A Mac does not.
- No simulator or emulator reaches a tag, so try it on a phone. The Gallery has a page for it.

In a test, answer for the tag with `native.reply(nfc.Event.Read(…))`, as in `pkg/plugins/nfc/nfc_tests.blood`.

## Reading aloud

`sound.speak(mut cmds, "Hello")` reads a string in the usual voice. A `sound.Voice` after it changes how: say only what
you want changed.
`sound.voices` answers with the voices to choose from, each with an `id` to put in `Voice`. `Finished` comes when it has
read to the end, and `sound.cancel` cuts it short, as it does a sound that plays.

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

## Recording

`recorder.start` records the microphone into an .m4a file, asking for it the first time. `At` then says how far it is
and how loud, ten times a second. `recorder.pause` stops hearing for a while and `recorder.resume` goes on in the same
file; no `At` comes meanwhile. `recorder.finish` keeps the file and `Recorded` brings its path; `recorder.cancel`
throws it away. `recorder.here`, `access` and `ask` answer as [everywhere](#can-this-device-and-may-the-app). Play what
was recorded with `sound.play`.

```blood
pub enum Msg { Start, Done, Recorder(recorder.Event) }
pub struct App { seconds: f64 = 0.0, level: f64 = 0.0, note: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = recorder.start(mut cmds, "note.m4a") }
        .Done => recorder.finish(mut cmds)
        .Recorder(e) => match e {
            .At { seconds, level } => { s.seconds = seconds; s.level = level }
            .Recorded(path) => s.note = path.clone()
            _ => ()
        }
    }
}
```

### While the app is away

When the app is left, iPhone ends a recording, and `Recorded` follows. Android lets it run on but it hears only silence.
An app whose recordings should go on says so in `app.json`:

```json
"background_recording": true
```

or, with the words Android's notification should say, `"background_recording": "Recording your walk"`. iPhone then
shows its orange dot, and Android its own and a notification that leads back to the app. `native.stop` ends it as
always. Start it while the app is on screen: Android does not let an app that is away take the microphone.

A phone call or an alarm ends a recording, and `Recorded` follows with what came before it. While it records, what
plays in the app pauses and other apps' sound stops; both go on afterwards. There is one microphone: `recorder.start`
while `dictation` listens fails, and so does `dictation.listen` while a recording runs.

Swiping the app out of the recent apps ends it, and the file is whole. `Recorded` may then never arrive, so do not keep
the only note of a recording in memory: the path is the one you gave, and at the next start `files.list(mut cmds, "")`
says whether it is there. A recording that the app dies in the middle of, by a crash or for lack of memory, is there
too, all but its last second or two. (While it records, an iPhone keeps the sound beside your path, as
`….recording.aac`, and makes the `.m4a` of it when the recording ends or at the next start.)

The stores look at apps that do this, so ask for it only where people mean to keep recording:

- **Apple** allows the background audio mode only for what it is for
  ([guideline 2.5.4](https://developer.apple.com/app-store/review/guidelines/#performance)), and asks for the person's
  clear consent and a sign they can see or hear while you record (2.5.14). Show in your app that it is recording, and
  say why in the microphone question: `"plist": { "NSMicrophoneUsageDescription": "…" }` in `app.json`.
- **Google Play** asks each app for Android 14 and later to declare the service in Play Console, under App content,
  Foreground service permissions ([how](https://support.google.com/googleplay/android-developer/answer/13392821)): the
  type is microphone, with what it is for, what happens if it is stopped, and a video of a person starting it.

## Language, place and the device itself

The plugin is `application` and not `app` because a test's `let app = App {}` would hide it.

`application.locale` answers with the languages the person asked for, their country and currency, how they write numbers and
whether they read right to left. `application.about` says what the app is: its name, identifier and version, and in `source`
where this copy came from: `"store"`, `"testflight"`, `"web"`, another store's identifier or `""`. Its `dev` is `true`
in a build made for development, which is `vein dev`, on an iPhone also `vein build sim` and a Debug run from Xcode, and a
project in Vein Go. It is `false` in what you give people, and in `vein test` whatever the test says
(`application.fake.about("store", true)`). `device.about` says
what it runs on: maker, `model_id` (the maker's short name, such as "iPhone18,2", not the one on the box), system,
whether it is a tablet, its memory and cores. `cellular.about` says whether the
mobile network is 4G or 5G: an iPhone gives no carrier name, and Android tells the kind of network from version 13.
`device.network_address` is the address on the local network. Each answers once.
`device.watch_battery` and `device.watch_network` go on sending what changes, until `device.unwatch` with the number
they returned.

That the app started, and the links that open it, every app hears without any package, with `native.life`.

To be felt, `haptics.tap(mut cmds)` is one tap, for something that snaps into place (`haptics.tap(mut cmds, .Heavy)` for
a harder one), `haptics.tick` the small one of a value passing by, and `haptics.outcome` says how something ended:
`.Success`, `.Warning` or `.Error`. A person who has turned touch feedback off in the phone's settings feels none of
them.

```blood
pub enum Msg { Start, App(application.Event), Device(device.Event) }
pub struct App { currency: str = "", tablet: bool = false }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = application.locale(mut cmds); let _ = device.about(mut cmds) }
        .App(e) => if e is .Locale(l) { s.currency = l.currency.clone() }
        .Device(e) => if e is .About(d) { s.tablet = d.tablet }
    }
}
```

## Files and the database

`vein add files` and `vein add sqlite`. A path is relative to the app's own documents; `tmp:` paths may be cleared by
the system, and `asset:` paths read what is in the app's `assets` folder, and under a package's name
what that package brings. A path stays in the folder it names: `../` out of it reaches nothing outside the app's own
folder (on Android it is refused outright).

```blood
let _ = files.write_text(mut c, "notes/today.md", s.draft)   // .Done(path); makes the folders it needs
let _ = files.read_text(mut c, "notes/today.md")             // .Text { path, text }
let _ = files.info(mut c, "notes/today.md")                  // .Info: exists, size, mime, modified
let _ = files.copy(mut c, "asset:start.md", "notes/start.md")
let _ = files.rename(mut c, "notes/today.md", "notes/done.md")
let _ = files.pick(mut c, ["application/pdf", "image/*"], true) // .Picked: path, name, size, mime
```

`write` and `read` are the same for bytes, `list` names what is in a folder and `remove` deletes. `copy` and `rename`
do not overwrite: `remove` what is there first, and wait for its `.Done`.

`sqlite.run` runs one statement, in the order you ask. `sqlite.batch` runs a list of them, all or nothing: use it for a
new version of your tables, with the version written in the same batch.

```blood
s.asked = sqlite.run(mut c, "PRAGMA user_version", [])
// When the answer's first value is 0:
let _ = sqlite.batch(mut c, [
    sqlite.Statement { sql: "CREATE TABLE notes (id INTEGER PRIMARY KEY, words TEXT)" },
    sqlite.Statement { sql: "PRAGMA user_version = 1" },
])
```

A row is read by the position of a value or by its column's name:

```blood
let words = got.column("words")
for i in 0..got.rows.len() { s.notes.push(got.get(i, words).text()) }
```

### Secrets

`vein add secure`. A token or a password goes in the Keychain (Android: a file locked with a key in the phone's safe
hardware), not in a file.

```blood
let _ = secure.put(mut c, "token", token)                    // .Kept(key)
let _ = secure.get(mut c, "token")                           // .Value { key, value }, `.None` when there is nothing
secure.remove(mut c, "token")
```

An app can read them while the phone is locked, once it has been unlocked after starting. They stay on an iPhone when the
app is deleted, and go with it on Android.

For a value that only the owner may see, add `biometrics` too and keep it behind their face or finger:

```blood
let _ = secure.put_locked(mut c, "vault", key)               // asks nothing
let _ = secure.get_locked(mut c, "vault", "open your vault") // asks, then .Value
```

It is gone for good when the passcode or screen lock is removed or a face or finger is added, on both; when one is
removed, on an iPhone at once and on Android with the last. `secure.put_locked` says the rest. Keep there only what you
can get again, such as by signing in.

To lock a screen rather than a value, `biometrics.confirm` asks for the person's face, finger or code and answers
`.Passed`. `confirm_with` can leave the code out:

```blood
let _ = biometrics.confirm(mut c, "see your codes")
let _ = biometrics.confirm_with(mut c, biometrics.Prompt { reason: "see your codes", passcode: false, cancel: "Not now" })
```

## Hashes, random ids and encryption

No plugin is needed to hash or to encrypt: Blood's `std.crypto` has SHA-1 to SHA-3, HMAC, AES-GCM, ChaCha20-Poly1305,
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
            .Here(here) => s.scans = here == .Yes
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

## Reading the words in a picture

`ocr.read` reads what is written in a picture: a photo, a scanned page, a screenshot, or any other file, `asset:` ones
too. Apple's Vision reads it on an iPhone or a Mac and Google's ML Kit on Android, with models that are on the device:
the picture is sent nowhere and no network is needed. A browser has none, so ask `ocr.here` before showing a button.
It reads pictures that are files, not live words in the camera.

`Read` brings a `Page`: the picture's `width` and `height`, the `languages` it was read as, and its `lines`, each with
its `words`. Every line and word has four `corners`, in pixels of the picture the way up it is shown, named as the text
reads: `top_left` is where the text begins, also when it runs up the side of the picture. A picture with nothing to read
has no lines. A file that is not there fails with `missing`, one that is no picture with `failed`.

```blood
pub enum Msg { Start, Read(str), Ocr(ocr.Event) }
pub struct App { reads: bool = false, text: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => { let _ = ocr.here(mut cmds) }
        .Read(path) => { let _ = ocr.read(mut cmds, path) }
        .Ocr(e) => match e {
            .Here(here) => s.reads = here == .Yes
            .Read(page) => s.text = std.text.join(page.lines.map { l => l.text.clone() }, "\n")
            .Failed(e) => if !e.cancelled() { s.text = e.words.clone() }
        }
    }
}
```

`ocr.read(mut cmds, path, ["ja", "en"])` says what to expect, the most likely first. With none it takes the languages
the device itself is set to: a phone set to English reads no Japanese in a picture unless it is asked for. A second
read may be asked for while one runs. The lines come in the order the device finds them, which on a turned picture is
not always the order one reads in. A line's words are what spaces divide: a line of Japanese or Chinese, which has none,
may be one word.

| | iPhone and Mac | Android |
|---|---|---|
| Latin letters | Yes | Yes |
| Chinese, Japanese, Korean | Yes | With `"ocr"` in app.json |
| Devanagari (Hindi, Marathi) | With a system that has it | With `"ocr"` in app.json |
| Russian, Ukrainian, Thai, Arabic | With a system that has them | No model: `unavailable` |
| Greek, Hebrew | No: `unavailable` | No: `unavailable` |

An Android app carries the model for Latin letters. Each other alphabet's is added when `app.json` asks for it, and
only then: `"ocr": ["japanese", "chinese", "korean", "devanagari"]`. Asked to read a language whose model the app does
not carry, `read` fails with `missing` and words that name the line to add, which is not the `unavailable` of a language
no model reads. One read takes one alphabet besides Latin, whose words it reads along with it.

With no languages given, an Android phone set to Russian, Greek, Arabic or another language without a model reads the
Latin letters in the picture and leaves or garbles the rest, and does not fail: `languages` says what it was read as.
To tell the person instead, ask for their language: `ocr.read(mut cmds, path, ["ru"])` fails with `unavailable`.

An iPhone's app grows by almost nothing, since the models are the system's: by 100 KB in a build for the simulator. An
Android app's APK grows from 1.7 MB to 9.3 MB with `ocr`, and by this much more for each alphabet asked for: Japanese
1.3 MB, Chinese 0.7 MB, Devanagari 0.6 MB, Korean 0.5 MB. On the phone it takes more than that, since the reading code
is unpacked when the app is installed. An app without `ocr` carries none of it.

> **On Android this is Google's ML Kit, and its terms bind you, the app's owner** ([ML Kit
> terms](https://developers.google.com/ml-kit/terms)). Pictures are read on the phone: neither they nor what is read in
> them goes to Google. **ML Kit does send Google figures** about how it performs and is used in your app, as with
> [`barcodes`](#the-camera-and-other-pictures-that-move): say so to your users and in Google Play's Data safety form.
> For this an app with `ocr` asks for the `INTERNET` and `ACCESS_NETWORK_STATE` permissions.

In a test, `ocr.fake.read(["Milk 2 l", "Eggs"])` is a page with those lines.

## Reading the codes in a picture

`barcodes.read` reads the QR and bar codes in a picture that is a file: a photo, a screenshot of a QR code, a scanned
ticket, or an `asset:` one. An iPhone or a Mac reads it with Vision, Android with the ML Kit reader that the `barcodes`
package brings, and a browser with its own reader or with ZXing, fetched as for the camera. The picture is sent nowhere.

```blood
pub enum Msg { Read(str), Codes(barcodes.Event) }

// in `heard`: barcodes.heard(mut r).map { e => .Codes(e) }
// in `on`:
.Read(path) => { let _ = barcodes.read(mut cmds, path) }
.Codes(.Codes(found)) => for c in found { s.seen.push(c.text.clone()) }
.Codes(.Failed(e)) => s.problem = e.words.clone()
```

`.Codes` brings every code in the picture as a `native.Barcode`, the same type the live camera gives, in no set order;
the list is empty where there is none. A file that is not there fails with `missing`, one that is no picture with
`failed`.

The kinds, for the camera and for a picture, are `.Qr`, `.Ean13`, `.Ean8`, `.UpcE`, `.Code39`, `.Code128`, `.Pdf417`,
`.Aztec` and `.DataMatrix`; other kinds are not read. A UPC-A, the 12 digits under most American bar codes, comes as
`.Ean13` with a 0 in front, on iPhone, Android and the web. A browser with a reader of its own (Chrome on a Mac or on
Android) reads the kinds that reader has; Safari, Firefox and the others read all of them with ZXing.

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
            .Here(here) => s.lives = here == .Yes
            .Picked { still, video } => { s.still = still.clone(); s.video = video.clone() }
            .Failed(_) => ()
        }
    }
}

// In `view`, once there is one:
// livephoto.photo(mut v, "moment", s.still, s.video, .Fill, .Fixed(240.0), 12.0)
```

## A smaller video

A phone's videos are too large to send: a minute is often over 100 MB. `compress.video` makes an MP4 of at most as many
bytes as you say, with `vein add compress`:

```blood
pub enum Msg { Choose, Picked(photos.Event), Small(compress.Event), Stop }
pub struct App { making: u64 = 0, done: f64 = 0.0, small: str = "", told: str = "" }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Choose => { let _ = photos.pick(mut cmds, 1, .Videos) }
        .Picked(e) => if e is .Picked(all) && all.len() > 0 {
            s.making = compress.video(mut cmds, all[0].path.clone(), 16_000_000, 180.0)
        }
        .Small(e) => match e {
            .Progress(value) => s.done = value
            .Made(video) => { s.making = 0; s.small = video.path.clone() }
            .TooLong => { s.making = 0; s.told = "Too long: trim it first." }
            .Failed(why) => { s.making = 0; s.told = why.words.clone() }
            .Here(_) => ()
        }
        .Stop => { compress.cancel(mut cmds, s.making); s.making = 0 }
    }
}
```

The last number is how many seconds of its start to keep; leave it out to keep all. The video is tried at 960 points on
its longest side, then 640, then 480, each with as many bits as the bytes allow, so `Progress` may start over. `TooLong`
says that even the smallest is larger than asked; `Failed` with `failed` that the file is no video that can be read. So
an app says "trim it" to the one and "choose another" to the other.

The new video stays upright, keeps its sound, and an HDR one is made an ordinary one, so that it is not grey where HDR
cannot be shown. Nothing of where, when or on what it was filmed goes into it.

On Android this is Google's Media3, which the app carries only with `compress`; its libraries ask for
`ACCESS_NETWORK_STATE` and `WAKE_LOCK`, which the person is not asked about. A browser needs WebCodecs, reads only MP4
and MOV, and keeps only AAC sound; `compress.here` says whether it can, and another file answers `Failed` with
`unavailable`.

In a test, `p.says(mut app, compress.fake.made(900_000))` says the video was made, this many bytes long;
`compress.fake.progress(0.5)` how far it is; `compress.fake.too_long()` that it does not fit; and
`compress.fake.failed()` that it is no video.

## Video

`video.view(mut v, "film", "asset:intro.mp4", video.Spec { playing: s.playing }, .Fill, .Fixed(220.0), 12.0) { e => ... }`
shows one. Its `Spec` says whether it plays, `loops` or is `muted`, how loud (`volume`, 0 to 1) and how fast (`speed`,
0.5 to 2). It tells its length with `Ready`, where it is with `Time`, twice a second while it plays and once when it is
paused or moved, and `Ended`.

To go on where the person stopped, keep what `Time` says and hand it back as `from`, which is read once, as the video is
loaded. To move one that is on screen, `video.seek(mut cmds, "film", 30.0)`, by the key of its `view`:

```blood
pub enum Msg { Back, Film(video.Event) }
pub struct App { place: f64 = 0.0 }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Back => video.seek(mut cmds, "film", s.place - 10.0)
        .Film(e) => if e is .Time(at) { s.place = at }
    }
}
```

## Video that goes on

While a video plays the screen stays on. `video.view` stops when the app is left. With `background: true` in its
`video.Spec` it goes on, and the person keeps watching in a small window over other apps. Say so to
iOS in app.json: `"plist": {"UIBackgroundModes": ["audio"]}`.
Apple turns down an app that says it and does not use it.

On Android the window comes when a video that plays is left, as with a swipe to the home screen. Closing the window
pauses the video. While it is small the app draws nothing, and hears no `Time`. An iOS 27.2 simulator has no small
window: there the video played on with the app away, unseen. A real iPhone has not been tried.

A video that does not play says `.Failed(error)`: `error.code` is `missing` for a file that is not there, `denied` when a
browser starts no sound before a tap, and `failed` otherwise. `error.words` is for people.

On Android's emulator a stream from the web can show only its top-left corner, blown up: its decoder misses a change of
size, under a bare `MediaPlayer` too. No real phone has been tried.

## Long listening

`sound.play(mut cmds, "asset:ding.mp3")` plays a sound that belongs to a screen, once and at the device's volume. A
quieter one says so, and `true` after that makes it go round until `cancel`: `sound.play(mut cmds, "asset:rain.mp3", 0.4,
true)`. `sound.volume(mut cmds, id, 0.0, 3.0)` brings a sound that is playing to another volume, at once or over the
seconds given, so one can fade out as another fades in. For music, a podcast or a talk, use `player`: it plays on when the person leaves the app or locks the phone,
shows the title and picture there, and answers to the lock screen's buttons and to headphones. It takes a file or an
"https://" address. One track plays at a time.
`player.pause` stops it where it is and `player.resume` goes on. `player.seek` jumps to a second of it,
`player.set_speed` plays it faster or slower, 1.0 being as it was recorded, `player.set_volume` louder or quieter, from
0 to 1, and `player.set_loops` makes it start over at its end, where no `Ended` comes. A `Track` can say `speed`,
`volume`, `loops` and where to begin (`from`) as it starts. A browser on an iPhone keeps to the device's volume.

`At` says where it is and whether it is playing, however that changed. With `skips`, `Next` and `Previous` arrive while
the app is away too: `play` the next track when you hear one, or `Ended`. `player.cancel` ends it. In a test,
`p.says` with `player.fake.at(12.0)`, `player.fake.ended()`, `player.fake.next()` or `player.fake.previous()`.

Only add `player` to an app that plays this way. It declares background audio to the App Store, and on Android a
service that plays in front of the person, and Apple turns down an app that declares it and does not use it.

```blood
pub enum Msg { Listen, Toggle, Player(player.Event) }
pub struct App { track: u64 = 0, playing: bool = false, episode: u64 = 0, episodes: Vec<str> = [] }

pub fn App.update(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Listen => s.begin(mut cmds)
        .Toggle => if s.playing { player.pause(mut cmds, s.track) } else { player.resume(mut cmds, s.track) }
        .Player(e) => match e {
            .At { playing, .. } => s.playing = playing
            .Ended => { s.episode += 1; s.begin(mut cmds) }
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

`application.watch_clock(mut cmds)` sends `application.Event.Time(clock)` now, at every minute, and when the zone changes, until
`application.unwatch`. Keep the clock: `clock.day(clock.now)` is today, `clock.minute(moment)` the time of day and `clock.at(day, minute)` the way back,
summer time included. `clock.place` is the zone's name for a server, `week_start` the day a week begins on, `metric`
whether people there use kilograms, and `day_first` whether they write "23 December". `application.now` asks for the second once.

For someone who wants less motion, `s.system.look.calm` is true. Components mind it by themselves. Use it for what your app
moves on its own, such as a tour whose pages turn.

## Listening

`dictation.listen(mut cmds, "")` turns what someone says into words. `Level` comes about thirty times a second, for a wave or
dots. `Words` holds everything heard so far: `settled` stays, `unsure` may still change. `dictation.finish` lets the last words
settle and `Ended` follows; `dictation.cancel` drops it at once.

A simulator has no one to listen to. Say in `app.json` what it should hear:

```json
"dictation": "Two eggs, toast and an orange"
```

Builds made for development hear that, one word after the other, and ask for no permission. A build for the App Store or
Google Play listens to the microphone. In a test, answer `dictation.listen` with `dictation.fake.words("…")`, `dictation.fake.level` and
`dictation.fake.ended`.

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

Things that are used outside the app are paid for with a card, through [Stripe](stripe.md).

When a server, a web shop or several platforms must agree on who has what, and you use RevenueCat for that, take
[`revenuecat`](revenuecat.md) in place of `store`: an app takes one of the two, never both.

### What is used up and bought again

Coins, a tip, a pack of hints: name each one at start with `store.consumables`, before any `buy` of it. A practice
product says `"consumable": true` in `app.json`. Buying one answers `Paid` in place of `Bought`:

```blood
// at start
let _ = store.consumables(mut cmds, ["app.coins"])

// in `update`
.Paid(p) => {
    // Give and save the payment together. A payment that is saved already is finished without giving again.
    if !s.given.contains(p.payment) { s.coins += 100 * p.count; s.given.push(p.payment.clone()) }
    let _ = store.finish(mut cmds, p.payment.clone())
}
```

- `payment` is the same each time one payment is told. `finish` takes it, and answers `Finished`, also for a payment that
  was finished before. Where it answers `Failed`, nothing changed.
- A payment that is not finished is told again at each `consumables`: after the app was closed, or with the network gone.
  Google gives the money back after three days for one that is never finished.
- `proof` is what a server of yours checks the payment with: the App Store's signed words, or Play's purchase token.
- `Owned` never lists what is used up. A purchase that waits for somebody's yes is `Pending`, and `Paid` once it has it.
- On Android the shop cannot say which products are used up: a product that is bought before it is named is taken for one
  to keep, until the next `consumables`. On an iPhone, and with practice products, `buy` of an unnamed one fails before
  the payment sheet and says so.

On Android:

- Play only answers an app that is in Play Console, installed on a phone with Google Play, by somebody signed in to it.
  Elsewhere the calls fail with `unavailable`, so read `.Failed` and say so on your page.
- The plugin confirms every purchase of what is kept for you. Checking it on a server of yours is up to that server.
- The first base plan of a subscription is sold, with its free trial if this person can still have one.
- The plugin brings Google's Play Billing library and what that needs (`com.google.android.gms`, Google's data transport,
  Firebase's encoders and AndroidX). It adds about 0.8 MB to the app, under the licences named in its `licenses.txt`, and
  the library reports on its own working to Google: say so in your Data safety form. An app without `store` gets none of it.

Real purchases on Android were not tried: that takes a Play Console account.

## Health

`vein add health`: Apple Health on an iPhone, Health Connect on Android 14 or later. `health.here` says whether there is
one to ask, so that you can leave the page about it out where there is none. `health.ask` asks, and does not say what was
allowed.

On Android, name each permission you use in `app.json`. Google Play asks why for every one, so the plugin names none, and
an app that names none has no Health there:

```json
"android": { "permissions": ["android.permission.health.READ_STEPS", "android.permission.health.READ_WEIGHT", "android.permission.health.WRITE_WEIGHT"] }
```

It is `READ_` or `WRITE_` and then `STEPS`, `DISTANCE`, `FLOORS_CLIMBED`, `ACTIVE_CALORIES_BURNED`,
`BASAL_METABOLIC_RATE`, `EXERCISE`, `HEART_RATE`, `RESTING_HEART_RATE`, `HEART_RATE_VARIABILITY`, `OXYGEN_SATURATION`,
`RESPIRATORY_RATE`, `WEIGHT`, `HEIGHT`, `BODY_FAT`, `BODY_TEMPERATURE`, `BLOOD_GLUCOSE`, `HYDRATION` (water), `NUTRITION`
(food, calories and caffeine) or `SLEEP`. `ask` asks to write only where `WRITE_` is named. Workouts also show energy,
distance and heart rate if you name those.

Name your privacy policy's address too:

```json
"privacy_policy": "https://example.com/privacy"
```

Google Play takes an app that reads Health only with one, the same one as on its store page, and Health Connect's own
permission screen has a link that must show it. That link opens this address inside your app. Without it, `vein build APP
android --bundle` stops and says so, and other Android builds only warn.

What differs from an iPhone:

- `CyclingDistance` and `SwimmingDistance` do not exist: Health Connect keeps one distance. Calls about them fail with
  `unavailable`.
- `RestingEnergy` and `ExerciseMinutes` can be read, not saved. Exercise minutes are the length of the workouts.
- `HeartRateVariability` is Android's measure (RMSSD), not Apple's (SDNN): do not compare the two.
- `watch` looks for something newer every half minute while the app is on screen, and at once after your own `save`.
- What Health Connect has no kind for, and what it works out itself, `sync` skips and names in `refused`, as it does
  what the person said no to.
- Android shows an app only what was written from 30 days before it was first allowed, unless you name
  `android.permission.health.READ_HEALTH_DATA_HISTORY` and the person agrees.

An app may not get all of a person's history: an iPhone with iOS 27 lets them share only a stretch of it, and Android has
the 30 days above. `health.shared(mut cmds, [.Steps, .Weight])` answers with how far back each may be read, and `None`
means all of it. Say so where you show history, so that nobody takes a short chart for everything they have.

In a test, answer with the plugin's own events, such as `p.fake("health.here", health.Event.Here(.Yes))` and
`p.fake("health.today", health.Event.Today { kind: .Steps, value: 8000.0 })`. The `health.fake` package writes those that
take more: `health.fake.daily(.Steps, [4000.0, 8000.0])`, `health.fake.synced(3, 0)` and
`health.fake.news([.Weight])`.

### Keeping what your app has in Health

Your app has meals, weigh-ins and glasses of water, and the person edits and deletes them. `health.sync` makes Health
match: say between which two times you know everything, and hand over what you have there.

```blood
let entries: Vec<health.Record> = [health.Record { id: meal.id.clone(), at: meal.at, name: meal.name.clone(), values: [
    health.Amount { kind: .Calories, value: meal.kcal },
    health.Amount { kind: .Protein, value: meal.protein },
] }]
let _ = health.sync(mut cmds, from, until, [.Calories, .Protein, .Weight], entries)
```

What is new is written, what changed is replaced, what is not among them is removed, and what is right is left alone, so
call it after each change and at every start. `id` is your app's own and stays with the entry through every change. Times
are in seconds, and nothing in the future. The answer is `Synced`: how many entries were written and removed, and which
kinds the person does not let you write.

- A record's values of food (energy, protein, caffeine and the others a meal holds) become one food entry with its name.
  Every other value, such as weight or water, is an entry of its own.
- Only the kinds you name and those in your records are looked at. Name the kinds that may have nothing left:
  `health.sync(mut cmds, from, until, [.Weight])` removes your weigh-ins of that stretch. Any kind of food names all of
  your food.
- Only what your app wrote is touched, including what `save` wrote. Other apps' data is never changed or removed.
- A kind the person refused is skipped. What was written of it before stays until it may be written again.
  `health.writable` says which kinds you may write now; an iPhone tells this for writing, though never for reading.

Each entry carries the system's own identifier for keeping one copy (`HKMetadataKeySyncIdentifier`, or Health Connect's
client record id). On Android, writing food takes `android.permission.health.WRITE_NUTRITION`, which covers every kind
of food at once.

### News while the app is closed

`health.wake_on(mut cmds, [.Weight, .Steps])` has `update` hear `.News { kinds, job }` when another app or a device has
written or removed something of those kinds, also while your app is closed. Ask at every start; an empty list ends it.
The app runs with nothing on screen, [as for a message from a server](#messages-from-a-server): read what you need, then
call `native.done(mut cmds, job)`. What you did not finish with in time is told again.

```blood
.Health(.News { job, .. }) => { s.job = job; let _ = health.daily(mut cmds, .Weight, 7) }
.Health(.Daily { days, .. }) => { s.weights = days.clone(); if s.job > 0 { native.done(mut cmds, s.job); s.job = 0 } }
```

An iPhone needs the right to be woken, named in `app.json`:

```json
"entitlements": { "com.apple.developer.healthkit.background-delivery": true }
```

Health decides when: at once for some kinds, at most once an hour for others such as steps, and not while the phone is
locked. On Android, name the permission to read in the background beside the ones for what you read. Health Connect tells
no one of a change, so the app is woken to look every quarter of an hour at the soonest, and looks when it comes to the
screen. Name `android.permission.RECEIVE_BOOT_COMPLETED` too if that should go on after a restart of the phone.

```json
"android": { "permissions": ["android.permission.health.READ_WEIGHT", "android.permission.health.READ_HEALTH_DATA_IN_BACKGROUND", "android.permission.RECEIVE_BOOT_COMPLETED"] }
```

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

## The phone's search

`search` puts the app's things, such as a recipe, a note or a person, in Spotlight on an iPhone or a Mac, and in the
launcher's search on Android. Each carries the address of its place, so give your places
[addresses](components.md#addresses) first: a tap on a hit opens the app there, with nothing more to write.

```blood
pub enum Msg { Saved(u64), Deleted(u64), SignedOut, Search(search.Event) }

// in `update`
.Saved(n) => { let _ = search.add(mut cmds, [search.item(Place.Recipe(n), "Pancakes", "Breakfast")]) }
.Deleted(n) => { let _ = search.remove(mut cmds, Place.Recipe(n)) }
.SignedOut => { let _ = search.clear(mut cmds) }
.Search(e) => if e is .Failed(x) { if !x.cancelled() { s.note = x.words.clone() } }

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if search.heard(mut r) is .Some(e) { return .Some(.Search(e)) }
    .None
}
```

Adding the same place again replaces what was there, and an item's `words` are more words to find it by. What is added
stays until the app takes it away or is deleted. In a test, `p.asked("search.add")` counts the calls, and
`p.open_address` is a tap on a hit.

**Android holds far less.** The one way in that a stock launcher shows is a shortcut, so each item is one:

- An app holds 11 items, the newest ones: add more and the oldest go, with no word of it. A phone that allows an app
  fewer than 15 shortcuts holds fewer. Give it what the person used last, not everything.
- Only the title is searched. `words` do nothing there, and `text` shows only where a launcher has room for it.
- The launcher lists up to five of an app's items for one search, below what the web suggests.
- A long press on the app's icon shows the items too, under its [quick actions](#quick-actions-and-siri), when the app
  has fewer than four of those.
- An item the person drags to a home screen stays there, and is greyed out once the app takes it away (not tried).
- The icon beside each is the app's own.

`search.here` answers `.Yes` on every Android phone, but only the Pixel launcher of an Android 15 emulator has been seen to list
the items. Other makers' launchers and older Androids were not tried. The web has none of this: `search.here` answers
`.NoneHere`, and the other calls `.Failed`. A web page is found by search engines.

In an iPhone simulator a hit opened the app at its place, both closed and running, and the same on the Android emulator.
On a Mac it was only built.

## The phone's language model

> **On Android `ai` is Google's ML Kit, and its terms bind you, the app's owner.** Google's
> [GenAI terms](https://developers.google.com/ml-kit/genai-terms) say you must be 18 or over, and that you will not use it
> in an app that is "directed towards or is likely to be accessed by individuals under the age of 18", in clinical
> practice, or to give medical advice. The [ML Kit terms](https://developers.google.com/ml-kit/terms) apply too.
> What the person writes and what the model answers are processed on the phone, and those terms say ML Kit does not
> send them to Google. **It does send Google metrics** about how it performs and is used in your app, and it contacts
> Google's servers for fixes and newer models. Telling your users is your job, and so is Google Play's Data safety form:
> [what ML Kit collects](https://developers.google.com/ml-kit/android-data-disclosure) includes device information, an
> identifier, performance figures, the sizes of what goes in and comes out, and error codes. An app without `ai`
> carries none of this.

`ai` asks the language model that is part of the phone.

- **iPhone and Mac:** Apple's, from iOS 26 and macOS 26, with Apple Intelligence turned on: an iPhone 15 Pro, any iPhone
  from the 16 on, an iPad or Mac with an M1 or later, an iPad mini with A17 Pro. Vein asks what Apple calls its
  on-device model (`SystemLanguageModel`) and never Private Cloud Compute. It adds nothing to the app's size and needs
  no entry in the privacy manifest. Run against the model on a Mac, from the Gallery in an iPhone simulator and from a
  test program, never on a real iPhone or iPad.
- **Android:** Gemini Nano, on [the phones Google lists](https://developers.google.com/ml-kit/genai/prompt/android), which
  are few, and not on one with an unlocked bootloader. Most phones answer `.NoneHere`. A phone that has not fetched
  the model yet answers `.NotYet`, and asking starts the download. It answers only while the app is on screen. It
  adds about 2 MB to the APK. It has been built, and run on an emulator, which has no model: **it has never answered a
  question.**
- **The web and other iPhones** answer `.NoneHere`.

```blood
@derive(native.Data, ai.Answer)
pub struct Recipe {
    /// Its name, in a few words.
    pub title: str = ""
    /// Minutes from start to table.
    pub minutes: i64 = 0
    pub steps: Vec<str> = []
}

pub struct App { there: native.Here = .NoneHere, said: str = "", recipe: Recipe = Recipe {}, asking: u64 = 0 }
pub enum Msg { Start, Ask(str), Cook(str), Stop, Ai(ai.Event) }

// in `update`
.Start => { let _ = ai.here(mut cmds) }
.Ask(words) => s.asking = ai.write(mut cmds, words, "Answer in two sentences.")
.Cook(words) => s.asking = ai.fill<Recipe, Msg>(mut cmds, words)
.Stop => ai.cancel(mut cmds, s.asking)
.Ai(e) => match e {
    .Here(a) => s.there = a
    .Writing(words) => s.said = words.clone()
    .Done(words) => s.said = words.clone()
    .Filled(packed) => s.recipe = ai.read<Recipe>(packed)
    .Refused(why) => s.said = why.clone()
    .TooLong => s.said = "Ask with less."
    .RateLimited => s.said = "Try again in a moment."
    .Failed(x) => if !x.cancelled() { s.said = x.words.clone() }
}

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if ai.heard(mut r) is .Some(e) { return .Some(.Ai(e)) }
    .None
}
```

`here` answers `.Yes`, `.NotYet` while the phone is still getting the model, `.TurnedOff`, or `.NoneHere`: ask
before you show a button for it. `.Writing` brings the answer so far, longer each time.

`fill` asks for a struct that derives `ai.Answer` beside `native.Data`: numbers, flags, text, lists, options, other
such structs and enums without fields. A field's doc comment tells the model what to put there. What it writes into the
struct can still be wrong. Apple's model can only answer in the struct's shape. Android's only writes text: it is asked
for JSON, which is then checked against the struct, every field there and of the right kind and nothing else. An answer
that does not fit is `.Failed`, never a half filled struct.

The model is small: a question and its answer together hold a few thousand words, and it knows little of the world.
Give it what it should work from. In a test, answer for it with `p.fake("ai.write", ai.Event.Done("Tomato"))`, or
`p.fake("ai.fill", ai.filled(Recipe { title: "Soup" }))`.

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
    .Failed(e) => if !e.cancelled() { s.note = e.words.clone() }
}

// once, at the end of app.blood
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if receive.heard(mut r) is .Some(e) { return .Some(.Shared(e)) }
    .None
}
```

`files` are copies, as paths for `files.read` and `vein.picture`. They are temporary: keep what matters by writing it
into your own folder. What is shared comes from another app, so treat it as something a stranger typed.

- **Android** opens the app and hands it over at once.
- **iPhone, iPad and Mac.** The app gets a small page in the share sheet, which saves what was shared, says so and
  closes. iOS does not let that page open the app, so `Got` comes when the person next opens it, or at once if it is
  already in front. The page is a second program, with an identifier of its own (your bundle and `.share`) and an app
  group. Xcode makes both when it signs, and a free team may only make ten identifiers a week.
- **The web.** Only an app the person has installed can be offered, and only by Chrome and Edge: on Android, ChromeOS
  and Windows. Safari and Firefox have no such thing. Sharing opens the app, and `Got` comes as it opens. It works in a
  built app, not under `vein dev`, which has no service worker.

In a test, share with `p.says(mut app, receive.Event.Got(receive.Shared { link: "https://blood-lang.org" }))`.

Seen with the Gallery, which has a share screen: on an iOS 27.2 simulator a link from Safari's share sheet and a photo
from Photos, and on an Android 15 emulator a link and a picture that `adb` sent through the system's picker, each shown,
saved and then in the app. In headless Chromium the built app's service worker was handed what a share posts, and the
screen saved it. No installed web app has been chosen in a system's share sheet. A real iPhone, a real Android phone and
the Mac were not tried.

### The share screen

With a folder `share/`, what opens in the share sheet is a screen written in Blood, in the app's look: a card that shows
what is being saved, says so and closes. It is a small app of its own, as a widget is, in the package `<app>.share`. The
app.json still says what it `receives`.

```blood
// share/package.blood: what it uses, which is as little as it can
Package {
    name: "notes.share"
    deps: [
        Dep { name: "ui", allow_ffi: true }
        Dep { name: "vein", allow_ffi: true }
        Dep { name: "native", allow_ffi: true }
        Dep { name: "receive", allow_ffi: true }
    ]
}
```

`share/share.blood` is written like app.blood, with `pub struct App`, `pub enum Msg`, `ui.App` and `App.heard`. It
hears `Got` as it opens. Two calls are its own:

- `receive.keep(cmds, shared)` leaves this for the app, which hears it as `Got` when it is next opened or in front.
  Put what the screen worked out, such as the id your server gave, in `data`.
- `receive.finish(cmds)` closes the screen, back to the app that shared.

The app hears only what was kept. [gallery/share/share.blood](../gallery/share/share.blood) is a whole one.

**What it can use.** The app's name, icon and app.json, and none of the app's Blood: what both need, such as the theme,
goes in a package that both depend on. The plugins it names must be ones the app has, and ones that can live in a share
screen: `receive`, `http`, `secure`, `files`, `haptics` and `clipboard`, and any other whose plugin.json says
`share_screen`. `vein check` and `vein build` name the one that cannot.

`secure` reads what the app kept there: the person who is signed in to the app is signed in here. `files` is the
screen's own folder, and the app does not see it, so hand files on with `keep`.

**Trying it.** `vein dev --share https://blood-lang.org` runs the screen in the app's place with that shared to it, and
`vein do` sees it as it sees the app. There `keep` and `finish` only say in the logs what they would do. In a test it is
an app like any other: `testing` starts it, and `p.says` shares to it.

**What it is on each.**

- **iPhone and iPad.** A program of its own inside the app, with the same engine and drawing. iOS gives it about
  120 MB, and the Gallery's card took about 30 MB on a simulator. The first frame came about 50 ms after the card's
  window, 300 ms the first time after an install; what comes before is the system starting the program. It reads the
  app's fonts and pictures, and needs the same identifier and app group as the small page.
- **Mac.** The same program, in what `vein dev mac` builds and signs. The app that `vein build mac` makes has none, as
  it has no widgets: both need a profile from your team, which that build does without.
- **Android.** A card over the app that shared, in a process of its own. It is the same program as the app, so the APK
  hardly grows.
- **The web.** The installed app's share target opens the page as this screen. A browser lets a page close only a window
  that a script opened, so where it will not, `finish` goes on to the app.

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

The plugin brings Google's Play Integrity library and what it needs, about 20 libraries, into an Android app that has
it and into no other; their terms are in the app's `licenses.txt`.

None of this was tried against Apple's or Google's service: it takes a real iPhone, and a project and an app in Play
Console. Test what your app does with the answers by saying what comes back:
`p.fake("attest.new_key", attest.Event.Key("k1"))`.

## Asking to track

Apple asks the person before an app follows them into other companies' apps and sites, for ads or anything else.
`tracking.ask` shows that question and `tracking.access` reads the answer. With a yes, `tracking.advertising_id` answers
`.Id` with the advertising id. Say in `app.json` why you ask, in your own words:

```json
"plist": { "NSUserTrackingUsageDescription": "Shows you ads for things you have looked at." }
```

`here` says no on Android and the web. Android has no such question, and no plugin of Vein's brings Google's ads library:
an app that wants Android's advertising id adds it in a plugin of its own, with `play-services-ads-identifier` and the
`com.google.android.gms.permission.AD_ID` permission. Test with
`p.fake("tracking.ask", tracking.Event.Access(.Allowed))`.

## Is there an app for this link?

`application.can_open(mut cmds, "tel:+15550100")` sends `application.Event.CanOpen { link, can }`, so that a button for calling,
writing or opening another app is shown only where it will work. `application.open` opens the link. The other way round, a link that opens your app, is not a call of `application`: the
app hears it as `native.Life.Opened` (below).

An iPhone and Android 11 or later answer only for the kinds of link an app names beforehand. The `application` package names
tel, sms, mailto and, for maps, `maps` and `geo`. For another app's scheme, add it in `app.json`: on an iPhone as
`"plist": { "LSApplicationQueriesSchemes": ["otherapp"] }`, on Android as
`"android": { "queries": "<intent><action android:name=\"android.intent.action.VIEW\"/><data android:scheme=\"otherapp\"/></intent>" }`.
Without that the answer is no, even with the app there. A browser only says yes to web, mail and telephone links, and
fails with `unavailable` for the rest.

## Links to your site

`"links": ["myapp"]` in `app.json` makes `myapp://notes/1` open the app, and `"domains": ["example.com"]` the links of
your site. An app whose pages have [addresses](components.md#addresses) shows the page. For what is not a page, the app and every
plugin hear `native.Life.Opened(link)`. [A link that opens your app](links.md) goes from `app.json` to a
check that it works, with what the site has to say.

## Events, errors and crashes

`vein add report`. One place for what you want to hear from the phones your app runs on: events you name, errors it
meets, and the times its own code stopped. They wait on the phone until the app says it has sent them, to any server you
like. Vein sends nothing by itself and adds no id of a person or a device.

```blood
.CheckOut => { let _ = report.event(mut cmds, "checkout", [report.field("items", "3")]) }
.Http(.Failed(why)) => if !why.cancelled() { let _ = report.error(mut cmds, "load", why) }
```

They come back to the app in batches, and the app sends them. Keep the batch and the request's id in the app
(`batch: Vec<report.Entry> = []`, `reporting: u64 = 0`):

```blood
// in `update`
.Report(e) => if e is .Batch(batch) {
    s.batch = batch.clone()
    s.reporting = http.post_json(mut cmds, "https://example.com/reports", std.json.encode(batch))
}
.Reported(e) => if e is .Got(res) { if res.ok() { let _ = report.sent(mut cmds, s.batch) } }

// once, at the end of app.blood
pub fn App.heard(s: App, mut r: native.Reply) -> Option<Msg> {
    if report.heard(mut r) is .Some(e) { return .Some(.Report(e)) }
    if http.heard(mut r) is .Some(e) { return .Some(if r.id == s.reporting { .Reported(e) } else { .Http(e) }) }
    .None
}
```

Your server gets a list such as this:

```json
[{ "name": "checkout", "kind": "Event", "fields": [{ "name": "items", "value": "3" }],
   "number": 3051906342711, "at": 1798800000000, "count": 1, "version": "1.0", "system": "iOS 27.0" }]
```

- A batch has up to 20 entries, crashes first and then the oldest. It comes 10 seconds after the first entry, at once
  when 20 wait, when the person leaves the app, and at the next start.
- One batch is out at a time: say `report.sent` when your server has it, and the next one comes. Unsaid, it comes again
  after half a minute, then after one, two, four, up to an hour, and after every restart. So a server can get an entry
  twice: drop it by its `number`, which is random and its own.
- At most 1,000 entries and 1,000,000 characters wait. When there is more, the oldest events go first, then errors,
  crashes last. A name is cut to 100 characters, a value to 500, and an entry keeps 32 fields.
- `report.flush(mut cmds)` hands over at once what waits, also a batch you were handed and did not call sent: for when
  your app knows the network is back. Do not call it while your request for the last batch is still on the way.
- An entry is added to what is kept, which is not written again for each one: a thousand at once are a few writes, and
  a full queue costs no more per entry than an empty one.
- The same name and fields again within a second count up `count` and add nothing, so an error in every frame is one
  entry.
- For a person who said no: `report.allow(mut cmds, false)` forgets what waits and keeps nothing more, crashes neither.
  `report.allow(mut cmds, true)` starts again. The phone remembers the answer, and an app that never says keeps reports.
- For the switch that shows the answer: `report.allowed(mut cmds)`, answered with `.Allowed(yes)`.
- In a browser the tabs of an app share what waits and the person's answer, and one tab at a time is given the batches.
- An iPhone that was not unlocked since it was turned on cannot read the queue, and keeps nothing until it can.

**Crashes.** The stores show you crashes of the app's Swift and Kotlin code; `report` tells you when your Blood code
stops: an index past the end, an overflow, a division by zero, a false `assert`. The app then says "Something went
wrong." with a button "Start again", which starts it from what it saved last. Its process lives on, so no store sees the
stop. Adding the package is enough, no call is needed. The entry is a `.Crash`, named by what stopped, such as
`bounds_check`, with what Blood said in `words` and, on a phone, `file` and `line`. A browser is told the kind alone:
Blood puts no lines into a web build. There a part of the page that is loaded when first needed, and does not come or
does not run, is a stop as well, named by its file. It is handed to your app once it has started again. A stop in `App.load` or
`App.save` is kept like any other, and what an app that stops at every start has kept is sent by the next version that
runs. A build made for development keeps no crash, and says on screen where it stopped: `vein dev`, `vein build sim` and
a Debug run from Xcode, in a browser by its kind alone. Nor does `vein test` keep one.

[`posthog`](posthog.md) sends what is queued to PostHog, and reads the batches in your place.

**What leaves the phone.** Everything in an entry goes wherever your app sends it, so put nothing in a field that a
person typed, and no name, address or password. An error's words may hold a server's answer, and the words of a crash at
an index hold that index, which may be a number a person typed. What you send also goes into your answers to Apple's
privacy questions and Google Play's Data safety form.

In a test, `p.says(mut app, report.fake.batch([report.Entry { name: "checkout" }]))` is a batch coming from the phone,
with `Dep { name: "report.fake", allow_ffi: true }` beside `testing` in `package.blood`, and `p.asked("report.sent")`
counts the calls.

It was run on Android 14 and 15 emulators, in headless Chrome, in an iPhone simulator and as a Mac app, never on a real
phone.

## Notifications

`vein add notify`. Ask with `notify.ask` once, then plan them. A `Note` with the same `id` takes the old one's place.

```blood
// in `update`
.Allow => { let _ = notify.ask(mut cmds) }
.Plan => {
    let note = notify.Note { id: "bins", title: "Bins", body: "Put them out tonight.", data: "bins" }
    let _ = notify.after(mut cmds, note, 600.0)
    // Or: `notify.at(mut cmds, note, 1798830000.0)`, `notify.daily(mut cmds, note, 19, 0)`
    let _ = notify.every(mut cmds, notify.Note { id: "rent", title: "Rent" }, .Month { day: 1, hour: 9, minute: 0 })
}
.Notify(e) => match e {
    .Tapped { data, .. } => s.open = data.clone()
    .Arrived { title, .. } => s.latest = title.clone()
    .Failed(e) => s.problem = e.words.clone()
    _ => ()
}
```

Times are in seconds, moments in seconds since 1970. A moment thousands of years off is refused: it is milliseconds.

`every` takes `.Seconds(n)` (60 at least), `.Week { day, hour, minute }` with `day` such as `.Mon`, or
`.Month { day, hour, minute }`. They go on until `notify.cancel`, also after the phone restarts and the app is updated,
and at the same time of day when the clocks change. A time that summer time skips comes an hour later that once.
**A month without that day brings the note on the 1st of the next**, so one for the 31st comes on 1 March for February:
keep to days 1 to 28 to have it every month on its day. An iPhone holds 64 notes to come, the soonest first. A browser
brings them only while the app is open in a tab, and shows what came due when it opens next.

### On time on Android

**Android may bring a note late**, by minutes and by more while the phone sleeps, unless the app may use exact alarms.
`vein` asks for no such permission by itself. An app that needs its notes on time names one of two in `app.json`:

- `"android": { "permissions": ["USE_EXACT_ALARM"] }` is given when the app is installed. Google Play takes it only
  from apps whose main thing is an alarm, a timer or a calendar, and reviews that.
- `"android": { "permissions": ["SCHEDULE_EXACT_ALARM"] }` is for every other app with a moment to keep. The person
  gives it, on a page of Android's settings, and it is off for a new install since Android 14.

With the second, `notify.exact` says whether notes come on time and `notify.ask_exact` opens that page. Both answer
`Exact`: `.Allowed`, `.SettingsOnly` while the person has not allowed it, or `.Partly` where the app names neither. Notes
that wait become exact as soon as it is allowed. An iPhone and a browser answer `.Allowed`.

```blood
// in `update`
.Planned => { let _ = notify.exact(mut cmds) }
.AllowOnTime => { let _ = notify.ask_exact(mut cmds) }
.Notify(e) => if e is .Exact(may) { s.may_be_late = may is .SettingsOnly }
```

`Tapped` says which note and which button (`""` for the note itself), and its `data`. `Arrived` says that one came while
the app was open, with its title, words and `data`; it is shown anyway.

## Messages from a server

**There is no relay service: your server sends to Apple and Google itself**, with the address `push` gives it (an APNs
token, an FCM token or a Web Push subscription). `vein add push`. `push.register` answers with that address. How a
message looks, and what a tap on it does, is `notify`; `push` hears what it carries for the app.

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

A tap on a notification opens the app, also when it was not running, and `Tapped` reaches `update` once it has started.
On an iPhone this was tried in the simulator, with messages pushed by Apple's `simctl` and with the app's own
notifications. A message that wakes a closed iPhone app without the person tapping it has not been tried: the simulator
does not deliver those, and no real phone has had one. On Android it was tried on an emulator, with messages injected as
Google Play services would send them: a closed app ran `update`, and taps on a message's notification, on one of the
app's own and on one Firebase shows by itself all reached `Tapped`. Where Android has put several of an app's
notifications in one group, a tap on the group opens the app without saying which.

A test sends one with `p.says(mut app, push.fake.message("sale", false, 7))`.

`notify.category(cmds, "reply", buttons)` gives buttons to a server's notification that names the category.
`notify.channel` makes an Android channel, which the person can set up by itself. `notify.cancel(cmds, id)` takes a
note back, waiting or shown, and `notify.cancel_all` takes back every one. When the person signs out,
`push.unregister` stops the phone from being sent to.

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

`vein add background`. Two things, for two needs.

```blood
pub enum Msg { Start, Left, Back(background.Event) }

// in `update`
.Start => { let _ = background.schedule(mut cmds, background.Schedule { every: 60.0 }) }
.Left => { s.saving = background.hold(mut cmds); let _ = http.post_json(mut cmds, "https://example.com/save", s.draft.clone()) }
.Back(e) => match e {
    .Due { job } => { s.checking = job; let _ = http.get(mut cmds, "https://example.com/news") }
    .Expiring => { background.finish(mut cmds, s.saving) }
    _ => ()
}
```

**Now and then.** `schedule` asks the phone to run the app from time to time, also after it was closed and after a
restart. The phone decides when: not under 15 minutes apart, often hours, and on an iPhone seldom for an app the person
rarely opens. Android also runs it once straight away. `.Due` comes with a `job`: say `native.done(cmds, job)` when the
work is finished, for the request above after its answer. You have about 25 seconds, or minutes with `long: true`. One
schedule is enough: do everything that is due in it. `background.unschedule` stops it.

**To finish something.** `hold` keeps the app running when it leaves the screen, so that answers still come in: ask for
it before you start what must not be cut off, and `finish` it when done. An iPhone gives about half a minute, Android a
few minutes. `.Expiring` says the time is up.

`here` is `.NoneHere` in a browser and on the iPhone simulator, and `.TurnedOff` when background refresh is off in
Settings. A browser runs nothing for a closed page: `schedule` fails there, and `hold` has nothing to do.

A test says `p.says(mut app, background.fake.due())`. Nothing has to be set up in an Apple or Google account.

## Downloads and uploads while the app is away

`vein add transfers`. `download` and `upload` hand the transfer to the phone. It goes on when the app is closed, and the
answer comes under your `name`, to an app started again for it if need be.

```blood
pub enum Msg { Get, Back(transfers.Event) }

// in `update`
.Get => { let _ = transfers.download(mut cmds, transfers.Transfer { name: "map", url: "https://example.com/map.zip", file: "maps/city.zip" }) }
.Back(e) => match e {
    .Transferred { name, job, .. } => { s.done.push(name.clone()); native.done(mut cmds, job) }
    .TransferFailed { error, job, .. } => { if !error.cancelled() { s.problem = error.words.clone() }; native.done(mut cmds, job) }
    _ => ()
}
```

`.Progress` comes while the app is on screen. `.Transferred` has the server's status; for a download the file is there.
An upload sends the file as it is, as the body: your server reads it so. A server may get an upload twice, when the
answer was lost on its way: put an id of your own in the transfer's `headers`, such as `Idempotency-Key`, the same on
every try. `cancel` stops one, and `list` answers with the names still under way. An iPhone drops the transfers of an
app the person swipes away, and says "cancelled" when it is opened again. Android does that to an upload the person
stops among the running apps, or with the app by force, and says so at the next `list`. In a browser a transfer lasts as
long as the page is open.

Android shows a download in its notifications. An upload there is a job, which the system stops after about ten
minutes: it is tried five times, from the first byte each time, and then it is `.TransferFailed`. **On Android 14 and
newer an upload of 20 MB or more, asked for while the app is on screen, runs as long as it takes.** The phone shows it
as a transfer the person started, with how far it is: in the notifications where the app may send them (`vein add
notify`), and in any case in the list of running apps, where they can stop it. Asked for while the app is away, it is an
upload like any other. Google Play [allows](https://support.google.com/googleplay/android-developer/answer/16559646)
such a transfer only where the person started it, never one the app begins by itself. So start a large upload from
something they tap, and start an automatic one, such as a backup, while the app is away.

A test says `p.says(mut app, transfers.fake.transferred("map"))` or `transfers.fake.transfer_failed("map")`.

## Places, while the app is away

`vein add geofence`. A fence is a circle on the ground: the app hears when the phone goes into it or out of it, also when
it is closed. It wants "Always" for the location, which people give less readily than "While using": say why on a screen
of your own first. Stores ask why too, so add this only when you need it. `location` alone asks for neither. How exact a
fence is, is the system's to say: `location`'s accuracy has nothing to do with it.

```blood
pub enum Msg { Start, Place(geofence.Event) }

// in `update`
.Start => { let _ = geofence.ask(mut cmds) }
.Place(e) => match e {
    .Access(may) => if may == .Allowed {
        let _ = geofence.add(mut cmds, geofence.Fence { id: "home", lat: 37.3349, lon: -122.009, radius: 200.0 })
    }
    .Crossed { id, inside, job } => { s.home = inside && id == "home"; native.done(mut cmds, job) }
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

Android forgets Google's fences while location is switched off. They are watched again when it is back on, also with the
app closed. Meanwhile, and when the app may no longer use the location at all times, a running app hears `Failed`, as it
does each time it starts.

`app.json` can say why in your words: `"plist": { "NSLocationAlwaysAndWhenInUseUsageDescription": "…" }`. In a browser
`here` answers `.NoneHere` and `add` fails. A test says `p.says(mut app, geofence.fake.crossed("home"))`.

## The path the phone takes

`vein add trip`. For a walk, a run, a drive or a delivery: `watch` sends `Moved` as the phone goes, also with the app
away, until `unwatch`. It needs the location only while the app is in use, so stores ask less about it than about fences.

```blood
pub enum Msg { Start, Stop, Trip(trip.Event) }

// in `update`
.Start => { let _ = trip.ask(mut cmds) }
.Stop => trip.unwatch(mut cmds)
.Trip(e) => match e {
    .Access(may) => if may == .Allowed || may == .Partly {
        let _ = trip.watch(mut cmds, trip.Watch { meters: 50.0, title: "Recording your walk" })
    }
    .Moved { place, job } => { s.path.push(place); native.done(mut cmds, job) }
    _ => ()
}
```

Android shows a notification with those words for as long as it watches, and starts it only while the app is on screen.
An iPhone shows its location mark. It takes a lot of battery: stop when you have what you came for. A trip is always as
exact as the phone can be, whatever `location.watch` is asked for.

A restart of the phone ends a trip, and on Android an update of the app does too, unless the app also has the location at
all times, which comes with `geofence` and its `ask`:

| | With "Always" | With "While using" only |
|---|---|---|
| Android | goes on once the phone has started, or the update is in | ends. Call `watch` again when the app is opened, if the trip is still on |
| iPhone | goes on once the phone has moved a few hundred meters | goes on when the person opens the app |

The same is true when the system ends the app for want of memory. In a browser a trip lasts as long as the page. A test
says `p.says(mut app, trip.fake.moved(37.33, -122.0))`.

## A browser, and pages in a screen

`vein add webview`. `webview.Browser` is a browser of the app's own: a page with its bars, over the app. Keep one in the
app and give it what is tapped.

```blood
pub struct App { browser: webview.Browser = webview.Browser {} }
pub enum Msg { Read, Browser(webview.BrowserTap) }

// in `draw`, once
webview.browser(mut v, e, s.browser) { move t => .Browser(t) }

// in `update`
.Read => s.browser.open("https://blood-lang.org")
.Browser(t) => s.browser.follow(t, mut cmds)
```

It comes up as a cover, or as a sheet or a page with `s.browser.shown = .Sheet` or `.Page`, and is pulled away by the bar
at its head, never by the page. That bar names the host the page came from, not what the page calls itself: a long one is
cut at its start, and a name in other letters shows in its "xn--" form. A lock stands for https with a good certificate.
Back, forward, reload, stop, Share, Copy link, Open in Safari (or what the system's browser is called), Find in page and,
when you ask with `edit_address`, typing an address are all there. The bars get out of the way while the page is scrolled
down. A page that cannot be shown gets a page of the app's own with "Try again".

Android's Back, Escape and VoiceOver's scrub go by steps: out of find or the address, a page back in the history, and only
then out of the browser (`View.on_back`, in [components.md](components.md)).

**To name a site yourself**, as in a list of links, read the address as the browser's bar does, not with your own split:

```blood
let who = webview.host_of("https://bank.com@Evil.com:8080/a")    // "evil.com", never "bank.com"
let how = webview.scheme_of("HTTPS://example.com")              // "https", "" with no scheme
let shown = webview.host_name("Bücher.de.")                     // "xn--bcher-kva.de"
```

**What its pages may do** is plain data:

```blood
s.browser.rules = webview.Rules { hosts: ["example.com"], private: true }
```

- `hosts`: only these, each with its subdomains. Links to any other open in the system's browser. Empty shows every host.
- `private`: nothing is kept, no cookies, storage or cache. On Android no page of the app takes cookies while such a page
  is on screen.
- `camera` (and microphone) and `location` are refused unless you allow them. Allowed, the app also needs the permission:
  `"plist"` with `NSCameraUsageDescription` and its like in `app.json` on Apple devices, `android.permissions` in a
  plugin's `plugin.json` on Android.

Whatever brings a page to an address (a link, a redirect, a script, a form, a new window) is held to the same rules by
the host code. `file:`, `javascript:`, `data:` and `blob:` are never pages (`native.never_opened(url)` says so of an
address, from the one list in `native.never_opened_schemes()`; `native.scheme_of(url)` is its kind). `tel:`, `mailto:`
and another app's links go to the system when they are tapped. Downloads go to the system's browser, a new window opens
in the same page, and a certificate that is wrong is never passed over.

`webview.page(mut v, "help", "https://example.com/help", .Fill, .Fixed(400.0), 12.0) { x => .Some(.Page(x)) }` is a page
inside a screen, without bars. It tells `webview.Event`, and takes `webview.tell(cmds, "help", .Reload)`. Given HTML instead of
an address, it shows that. A page can call `window.webkit.messageHandlers.app.postMessage("…")`, which arrives as
`.Said` from its main frame only. **Do not trust it:** any page shown can send anything.

**To find words in such a page**, `webview.tell(cmds, "help", .Find("banana"))` goes to the next place they stand and
scrolls there, and `.Unfind` takes the mark off. The browser's Find in page is this. An iPhone, a Mac and Android paint
the words orange; iOS 17.0 and 17.1 have no way to mark them without changing the page, so there the page scrolls to
them and only the system's selection, which may not show, is on them. On the web they show in gray, as selected text
does in a page without the keyboard, which stays in the app's field, and only a page given as HTML or one of the app's
own address can be searched.

**Files and crashes.** `<input type="file">` in a page opens the phone's own picker, and a person who leaves it chooses
nothing. A phone can end a page's process to have its memory back; the page is then loaded again, without its history, and
if it ends again at once the screen hears `Broke`.

**Blood against the page.** `webview.perform` reads and drives a page that is on screen, and `webview.read` one that nobody
sees: no JavaScript in your app. Each takes a list of steps and answers once, with a list for each step. A recipe app
that reads what the open page publishes about its recipe, or else its text, and marks an ingredient in it:

```blood
/// What the app asks. A function of its own, so that a test asks the same.
fn recipe() -> Vec<webview.Step> { [.Find { css: "script[type='application/ld+json']" }, .Text] }

// in `update`
.Read => s.reading = webview.perform(mut cmds, s.browser.name(), recipe())
.Shared(link) => s.reading = webview.read(mut cmds, link, recipe())     // loaded, asked and let go
.Show(line) => { let _ = webview.perform(mut cmds, s.browser.name(), [.Unmark, .Mark { words: line.clone() }, .Scroll { words: line.clone() }]) }
.Webview(.Found(page)) => {
    let published = page.words(0)                   // the JSON, "" for a page that publishes none
    let text = page.words(1)                        // what a person reads, without menus and footers
    s.recipe = parsed(published, text)
}
.Webview(.Failed(why)) => s.problem = why.words.clone()

// and in `native`, so that the answers arrive
webview.heard(mut r).map { move e => .Webview(e) }
```

The number `perform` and `read` give back is in `r.id` when the answer arrives, for an app with several under way. A page is
named by the key of its `webview.page`, or `browser.name()`.

| Step | Does | Answers |
| --- | --- | --- |
| `.Find { css, words }` | looks, now | every element meant, seen or not |
| `.Wait { css, words }` | waits until there is one | every element meant |
| `.Text` | reads the main text | one element with it |
| `.Click { css, words }` | taps the first that can be seen | that one |
| `.Type { css, words, text }` | puts `text` in a field | the field |
| `.Choose { css, words, option }` | chooses in a list, by value or words | the list |
| `.Scroll { css, words }` | brings one to the middle | that one |
| `.Mark { css, words }` | paints the words, until `.Unmark` | what was painted |
| `.Run { script }` | runs your JavaScript, which may `await` | one element, its `words` what it returned |

`css` is a CSS selector. `words` picks, of what `css` finds (of everything when it is ""), the innermost elements that
hold the most of these words, at least six in ten, the shortest first: a whole line need not be written as the page has
it, and a button can be named by what it says, a field by its label or placeholder. A step that acts **waits** until what
it is for is there and can be seen; after `seconds` (10, or 20 for `read`) it answers with nothing and the next step
runs. `.Find` and `.Text` do not wait: a page's markup is all they are sure of, so `.Wait` first for what a script adds
later. After a tap that loads another page, `.Wait` for something only the new one has.

An element has its `words` (as a person reads them; of a script, all of it), the `value` of a field, its `attributes`
(`e.attribute("href")`, a whole address), where it stands (`x`, `y`, `width`, `height`) and whether it can be `seen`. An answer
holds 200 elements and about half a million letters for a step, the words of one element at most 200,000, and `cut`
says that something was left out somewhere in the answer, but not where. A password's
value is never read.

`Failed` says why: `"missing"` for no such page, or one that did not load in time, `"denied"` where `Rules` refuse it,
`"unavailable"` for another site's page on the web or no network for `read`, `"failed"` otherwise (a selector that is
not one, say).

**Your own JavaScript.** `.Run { script }` is for what the steps cannot do, or what you already have in JavaScript, such
as a reader your browser extension runs too. Where a step does the job, use the step: it is typed, and it needs no code in
the page's language. `script` is the body of an `async` function, so it may `await`. Its element's `words` are the text it
returns, or anything else as JSON. That comes whole, up to 8 million letters, so a script may fetch a file as the signed-in
page and hand it over in pieces of megabytes; a longer one fails the call, which says how long it was. One that throws,
or has not answered when the call's time is up, fails the call; so give it time of its own after the steps before it. A
page that is left while it waits starts it again on the new one.

It also waits for what no `.Wait` can say, such as this: a page's recipe, or what is there 2 seconds after all of it came,
or after 30 seconds, whichever is first:

```js
let whole                                       // when all of the page was in
for (;;) {
    const data = [...document.querySelectorAll('script[type="application/ld+json"]')].find((s) => s.textContent.includes('Recipe'))
    if (data) return data.textContent
    if (document.readyState === 'complete') whole ??= performance.now()
    if (performance.now() - whole >= 2000 || performance.now() >= 30000) return ''     // counted from when the page began
    await new Promise((done) => setTimeout(done, 200))
}
```

```blood
// The script is a constant of the app's, and the call's time is longer than its own.
.Shared(link) => s.reading = webview.read(mut cmds, link, [.Run { script: WHEN_THERE }], webview.Rules {}, 40.0)
```

It runs where the steps do: on an iPhone, iPad and Mac in a world of your app's own, which shares the page's elements but
none of its variables; on Android and the web beside the page's own scripts. Never make `script` out of what a page or a
person wrote. A script that never gives way, in a loop with no `await`, fails the call on a phone, and the page it ran in
may answer nothing after it; on Android, whose web views share what runs their pages, the app's others may not either.
On the web nothing can stop it. Android has no words for one written wrong, and says only that there was no answer.

**A page not shown.** `webview.read(cmds, url, steps, rules)` loads an address, or HTML that starts with "<", does the
steps and lets it go. `rules` hold as on screen: a link they refuse is not followed, and nothing is run in a page they
refuse. It opens no other app, asks for no camera or place, plays nothing and shows no dialog. Unless `rules.private`,
it has the cookies your pages on screen have. The app must be on screen itself.

**A page is a stranger, and can fake all of it.** It decides what its elements say, which of them look seen, and its
title. It can show one thing and hold another, and change between two questions. On Android and the web it can also
change what the functions that read it answer, since they run beside its scripts. So check an answer as you would what
someone typed; never act on it with money or a secret without the person. It cannot call your app by this road: it only
answers what you asked.

**What differs.** A page's content security policy stops no step, and none of a `.Run` script's own code. On Android
and the web a script that calls `eval` fails where the policy refuses it. A web app whose own policy refuses
`'unsafe-eval'` hears "unavailable". On the web, a `.Run` script on a page of your app's own address is made on the
app's side: `[] instanceof Array` is false there, so ask `Array.isArray`, and a name the page lacks is the app's. iOS
17.0 and 17.1 paint no mark. Android's page dialogs, such as an `alert` a tap brings up, wait for the person on a page
that is on screen.

**In a test**, `webview.fake` is a page you write down, which answers your steps with no browser:

```blood
// in package.blood: Dep { name: "webview.fake", allow_ffi: true }
let soup = webview.fake.page("https://example.com/soup", "Soup", [
    webview.fake.element("script[type='application/ld+json']", "{\"name\": \"Soup\"}"),
    webview.fake.element("li.ingredient", "2 cups flour"),
])
p.fake("webview.perform", soup.found(recipe()))
press(mut p, mut app, "Read")
assert p.asked("webview.perform", "ld+json") == 1
```

`p.fake("webview.perform", webview.Event.Failed(…))` plays a refusal.

**On the web** a browser lets an app neither read nor follow another site's page, and many sites refuse to be framed, so
`webview.Browser` opens those in a new tab. Pages of the app's own address are shown in it, with history, titles and the
rules.

In a test, `p.view_says(mut app, "webview.page", webview.Event.Changed(webview.Page { url: "https://example.com" }))` says the page
loaded, and `webview.Event.Broke(webview.Trouble { cause: .Offline })` that it failed. Every `.Page` and command is in
[browser_tests.blood](../gallery/browser_tests.blood).

## A page in the system's browser

`vein add web`. `web.open(cmds, url)` is the system's own browser over the app (Safari's sheet, a Custom Tab). Use it to
send the person to pay or to manage an account: it has their sign-ins. It tells `.Closed` when they close it, or
when the app does with `web.finish(cmds)`: a payment your server has heard of, say. A Mac is the exception, where the page
is Safari's own and stays. While the page is up the app goes on hearing answers, such as your server's. On Android it is
not on screen then, so what waits on `cmds.after` comes only once the page is gone.

`web.sign_in(cmds, url, "myapp")` opens the sign-in page of a server and tells `.Back(url)` when the page sends the
browser on to `myapp://…`. `web.finish` ends one that is under way; it fails with "cancelled". A third word, `true`,
keeps it apart from the browser's cookies, so the person types their password even if they are signed in there. Ours
returns to a scheme of your app's only, not to an `https` address.
`application.open(cmds, url)` hands a link to the browser itself, or to the app it belongs to. **To sign in use
`web.sign_in`**, not a page of your own: Google and others refuse to sign people in inside an app's page, and the app
could read what is typed there. An app that only does these carries nothing of `webview`'s: no page view, no browser, no
Share or clipboard.

## Signing in

`vein add passkeys` and `vein add appleid`. Ask `here` before you show a button. Your server does the deciding: it makes
the challenge, and checks what comes back.

```blood
pub enum Msg { Start, Keys(passkeys.Event), Apple(appleid.Event), Options(str), Press, Tapped }

// in `update`
.Start => { let _ = passkeys.here(mut cmds); let _ = appleid.here(mut cmds) }
.Keys(e) => match e {
    .Here(here) => s.keys = here == .Yes
    // Send these to your server as they are. It answers with a session for this person.
    .Made(json) => s.send = json.clone()
    .SignedIn(json) => s.send = json.clone()
    .Failed(e) => if !e.cancelled() { s.problem = e.words.clone() }
}
.Apple(e) => match e {
    .Here(here) => s.apple = here == .Yes
    .SignedIn(person) => s.send = person.token.clone()
    .Failed(e) => if !e.cancelled() { s.problem = e.words.clone() }
    _ => ()
}
// Your server's answer to "sign me in": `PublicKeyCredentialRequestOptionsJSON`.
.Options(json) => { let _ = passkeys.sign_in(mut cmds, json) }
.Press => { let _ = appleid.sign_in(mut cmds, appleid.Wanted {}) }
```

**Passkeys** speak the JSON of the Web Authentication standard both ways, which is what server libraries for passkeys take
and give. `create` makes one and `sign_in` uses one. They work on iPhone, Mac, in browsers and on Android. There the
plugin brings Google's `androidx.credentials` libraries, which add 1.6 MB to a release build. Before Android 14 they need
Google Play services and Google's password manager keeps the passkey; `here` answers `.NoneHere` without them. A passkey belongs to a web site of yours (`rp.id` in the options), and the site has to
say that your app is its own. `vein build web` writes [both files](links.md#3-put-the-two-files-on-the-site); by hand:

- **iPhone and Mac.** In `app.json`: `"domains": ["example.com"]` ([links](#links-to-your-site)), which needs the paid Apple Developer Program. On the site, `/.well-known/apple-app-site-association` holds
  `{"webcredentials": {"apps": ["TEAMID.com.example.app"]}}`.
- **Android.** On the site, `/.well-known/assetlinks.json` names your app's bundle and the SHA-256 of the key you sign
  with, with the relation `delegate_permission/common.get_login_creds`. Your server has to accept the origin
  `android:apk-key-hash:…` of that key, not only `https://example.com`.
- **Web.** Nothing: the page is the site. `rp.id` has to be its domain.

**Sign in with Apple** is on iPhone, iPad and Mac. It needs the paid Apple Developer Program; to sign an app that has the
plugin on a free team, put `"entitlements": { "com.apple.developer.applesignin": false }` in `app.json`. `token` is a
JSON Web Token that your server checks against Apple's keys. Apple gives the name and the email only the first time, so
keep them then. `appleid.check(cmds, user)` says whether someone still lets you. `appleid.Wanted {}` asks for the name
and the email; say `name: false, email: false` if you do not need them. There is no ready-made button of Apple's: draw
your own, after [Apple's rules for it](https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple).

**Google**, and Apple on Android and the web, sign in on their own web pages: `web.sign_in` (`vein add web`) opens the
page, and your server receives the answer. `web.return_address(cmds, "myapp")` answers `.ReturnAddress`, the address to
give that server to send the person back to: `myapp://sign-in` in an app, and on the web the `back.html` of your build.
A browser opens a window only right after a tap. Where the page's address has to be fetched first, call
`web.prepare(cmds)` in the tap: the window opens at once and `web.sign_in` sends it to the page. `native.stop` what
`prepare` gave back if no page is to come. In an app it does nothing. `betterauth` does all this itself. For
Google's sheet inside an Android app instead, write a plugin (below) that lists Google's
`androidx.credentials` and `googleid` libraries under `android.libraries` in its `plugin.json`, each as
`group:name:version:aar:sha256` with all that they depend on.

Accounts on a Better Auth server, with all of this behind one client, are [`betterauth`](betterauth.md).

In a test, answer with `passkeys.fake.made()`, `passkeys.fake.signed_in()` and `appleid.fake.signed_in()`.

### Your own sign-in server

An OpenID Connect server (your own, or one you rent) is three calls: `web.sign_in` for its page, `http.send` for the
token and `secure.put` to keep it, with `vein add web`, `http` and `secure`. An app is a public client, with no secret of
its own: PKCE stands in for one, and `secure` has its two halves, `Dice.secret` and `secure.challenge`. On the server,
register the client as public, with `myapp://sign-in` as its redirect address, and the `back.html` of your web build if
there is one.

<!-- in: gallery/recipe_sign_in.blood -->
```blood
const ISSUER: str = "http://127.0.0.1:5556/dex"
const CLIENT: str = "my-app"

pub enum Msg { Start, SignIn, Secure(secure.Event), Web(web.Event), Http(http.Event) }

pub struct App {
    system: vein.System = vein.System {}
    dice: secure.Dice = secure.Dice.unset()
    /// Where the server sends the person back: `myapp://sign-in`, or on the web the `back.html` of the build.
    back: str = ""
    /// Made anew for each sign-in: the answer must carry `state`, and the code is no use without `secret`.
    secret: str = ""
    state: str = ""
    token: str = ""
    problem: str = ""
}

@derive(std.Json)
struct Tokens { id_token: str }

fn escaped(x: str) -> str {
    let out = ""
    std.enc.push_percent(mut out, x, .Component)
    out
}

/// What `name` is in the link the server sent the person back to, or "".
fn given(link: str, name: str) -> str {
    let parts = std.text.split(link, "?")
    if parts.len() < 2 { return "" }
    for pair in std.text.split(parts[1], "&") {
        if !pair.starts_with("$name=") { continue }
        let value = ""
        std.enc.push_percent_decode_form_lossy(mut value, pair[name.len() + 1..])
        return value
    }
    ""
}

pub fn App.on_msg(mut s: App, m: Msg, mut cmds: ui.Cmds<Msg>) {
    match m {
        .Start => {
            let _ = secure.seed(mut cmds)
            let _ = web.return_address(mut cmds, "myapp")
        }
        .Web(.ReturnAddress(address)) => s.back = address.clone()
        .Secure(.Seed(dice)) => s.dice = dice.clone()
        .SignIn => if s.dice.ready() && s.back != "" {
            s.secret = s.dice.secret()
            s.state = s.dice.secret()
            let url = "$ISSUER/auth?response_type=code&client_id=$CLIENT&redirect_uri=${escaped(s.back)}&scope=openid%20email&state=${s.state}&code_challenge=${secure.challenge(s.secret)}&code_challenge_method=S256"
            let _ = web.sign_in(mut cmds, url, "myapp")
        }
        // An answer to a sign-in that was not begun here is not taken.
        .Web(.Back(link)) => if s.state != "" && given(link, "state") == s.state {
            let code = given(link, "code")
            if code == "" { s.problem = given(link, "error") } else {
                let form = "grant_type=authorization_code&client_id=$CLIENT&redirect_uri=${escaped(s.back)}&code=${escaped(code)}&code_verifier=${s.secret}"
                let _ = http.send(mut cmds, http.Request { url: "$ISSUER/token", method: "POST",
                    headers: [http.Header { name: "Content-Type", value: "application/x-www-form-urlencoded" }], body: std.bytes.of_str(form) })
            }
        }
        .Web(.Failed(e)) => if !e.cancelled() { s.problem = e.words.clone() }
        .Http(.Got(res)) => {
            if !res.ok() { s.problem = "The server said no (${res.status})." ; return }
            // Send this to your own server, which checks it, before you believe what it says.
            s.token = try { std.json.decode<Tokens>(res.text())?.id_token } catch { std.json.Bad { .. } => "" }
            s.state = ""
            let _ = secure.put(mut cmds, "id_token", s.token)
        }
        .Http(.Failed(e)) => s.problem = e.words.clone()
        _ => ()
    }
}

/// What the phone says, as messages.
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if native.life(mut r) is .Some(.Started) { return .Some(.Start) }
    if secure.heard(mut r) is .Some(e) { return .Some(.Secure(e.clone())) }
    if web.heard(mut r) is .Some(e) { return .Some(.Web(e.clone())) }
    if http.heard(mut r) is .Some(e) { return .Some(.Http(e.clone())) }
    .None
}
```

The two addresses after `$ISSUER` are what Dex calls them: your server lists its own at
`$ISSUER/.well-known/openid-configuration`. In a browser the address `return_address` gives is `back.html` beside your web
build, such as `https://example.com/back.html`, and the server has to allow your site to ask for the token. The recipe was tried
in a browser against [Dex](https://dexidp.io) on the same computer.

## People, dates and things to do

`vein add contacts` or `vein add calendar`: each asks for its own permissions and no others.

```blood
let _ = contacts.pick(mut c)        // one contact, chosen by the person
let _ = contacts.all(mut c)         // every contact: .All(Vec<contacts.Contact>)
let _ = calendar.add(mut c, calendar.Appointment { title: "Dentist", from: at, to: at + 3600.0 })
let _ = calendar.agenda(mut c, at, at + 86400.0)
let _ = calendar.add(mut c, calendar.Appointment { title: "Holiday", from: at, to: at, all_day: true, alarms: [540] })
let _ = calendar.remove(mut c, id)  // an id from .Added or from an appointment of .Agenda
let _ = calendar.remind(mut c, calendar.Reminder { title: "Water the basil", due: at })   // .Added(id)
let _ = calendar.reminders(mut c)   // those not done
let _ = calendar.complete(mut c, id)
```

Times are seconds since 1970. Both have `access` and `ask`. The calendar's two are about appointments: reminders ask
for themselves when first read or written.

`calendar.change` replaces every field, so start from the appointment `agenda` gave:

```blood
.Agenda(found) => for a in found {
    if a.title == "Dentist" {
        let _ = calendar.change(mut c, calendar.Appointment { from: a.from + 3600.0, to: a.to + 3600.0, ..a.clone() })
    }
}
```

A repeating appointment can be read but not changed or removed. `all_day` is about days, not moments: the appointment
covers the days that `from` to `to` touch where the person is. `alarms` are minutes before `from`, and for a whole day
that is before the midnight it starts, so `[540]` rings at 15:00 the day before.

A contact has `given` and `family`, and each number and address says what it is for in `label`: "mobile", "home",
"work", "other" or the person's own word, and "" where the phone does not say.

`contacts.pick` asks for no permission. Below Android 17 it gives the name and the one number tapped, without
addresses; `contacts.pick` says the rest. An app that never calls `all` or `ask` can leave the permission out of its
Android build, which Google Play asks of an app that does not need everyone:

```json
"android": {"without": ["READ_CONTACTS"]}
```

Android keeps no list of reminders an app can reach, and a browser can only pick contacts (Chrome on Android) and hand
out a calendar file. Ask `here` once, and leave out the button for what answers `.NoneHere`: `contacts.here` says whether
all contacts can be read, and `calendar.here` answers for `agenda`, so for `change` and `remove` too, and for
`reminders`. In a test, say what the device
answers: `p.fake("contacts.all", contacts.Event.All([contacts.Contact { name: "Ada" }]))`.

A pasted picture is a copy in a temporary file, so `files` and `photos` work on it:

```blood
let _ = clipboard.paste_picture(mut c)        // .Picture(path)
clipboard.copy_picture(mut c, "photos/1.jpg")
```

## Writing your own

A plugin of your own is a plugin: [plugins.md](plugins.md) takes you from `vein new plugin` to one that others add.

## The camera, and other pictures that move

`camera.live` is a picture that Blood draws itself. Whatever works on a box works on it: any shape, a spring, a drag,
zoom, opacity, anything on top. Frames go from the camera to the graphics card without a copy.

```blood
let round = v.style(ui.Style { corners: .Circle, radius: 80.0, clip_children: true })
v.stack("me", ui.Box { w: .Fixed(160.0), h: .Fixed(160.0), style: round }) { mut v =>
    v.shift(v.spring("x", if s.right { 200.0 } else { 0.0 }, motion.SETTLE), 0.0)
    camera.live(mut v, "camera", ui.Size { w: 160.0, h: 160.0 }, camera.Live { front: true })
}
```

With `codes: true` in `camera.Live` it reads QR and bar codes. One arrives as `.Code(c)`, once until another is seen:
`c.text` is what it says and `c.kind` which [kind](#reading-the-codes-in-a-picture) it is. iPhone and Mac read them
themselves.

> **On Android `barcodes` is Google's ML Kit, and its terms bind you, the app's owner** ([ML Kit
> terms](https://developers.google.com/ml-kit/terms)). The camera's frames are read on the phone: neither they nor what
> is read in them goes to Google. **ML Kit does send Google figures** about how it performs and is used in your app.
> Telling your users is your job, and so is Google Play's Data safety form. [What ML Kit
> collects](https://developers.google.com/ml-kit/android-data-disclosure): the phone's make, model and Android version,
> your app's package name and version, an identifier for the installation, performance figures, the format and size of
> the frames, and error codes, sent encrypted. For this an app with `barcodes` asks for the `INTERNET` and
> `ACCESS_NETWORK_STATE` permissions. An app without it carries none of this.

On Android, add the `barcodes` package beside `camera`. It reads with [ML Kit](https://developers.google.com/ml-kit/vision/barcode-scanning),
with the model inside the app: nothing is downloaded first, and it reads without Google Play services and without a
network. It reads one frame at a time, at most ten a second, and adds 4.6 MB to the APK (4.9 MB more once installed,
where Android unpacks the reader); an app that only takes pictures carries none of it. Without the package, `codes` there answers with a problem that says to add it.

Every kind was seen read on an Android emulator, from still pictures, by the back camera and the front one: straight, on
its side, upside down and slanted. Two gaps showed. An Aztec code wider than about a third of the picture was not read
within a few degrees of straight, and a Data Matrix half as wide as the picture was not read at one slant (37° for a long
one, 45° for a square one); at a slightly different angle both read. Google also says that a Data Matrix code is read
only when it covers the middle of the picture, so one at a time. No real phone's camera has been tried.

**Test reading codes on an emulator of Android 14 or newer.** On an x86 machine older emulators run an app's ARM code
through a translator that cannot run Google's reader, so the camera answers `Failed` there and says so. An ARM phone runs that code itself; none with Android 11 or 12 has been tried.

`camera.shoot(mut cmds)` takes a photo. It arrives in `App.heard` through `camera.heard`, as do codes and problems. The
camera runs while something on screen shows it, and stops by itself. The simulator has none, so there it is a moving test
picture. `gallery/lens.blood` throws one around.

In a browser that reads no codes by itself (Safari, Firefox, Chrome on Windows and Linux), `codes` makes the app fetch a
reader from its own server the first time, about 400 KB compressed (ZXing, `web/zxing/LICENSE.txt`), and keep it for
when there is no network, until your next build, which fetches it again. It reads all the
[kinds](#reading-the-codes-in-a-picture), each code once; a browser with a reader of its own reads those that reader
has.

Your own plugin can make such a picture, from a video decoder or a filter, say:

- In Swift, subclass `LivePicture`, call `show(_:)` with each `CVPixelBuffer` (32BGRA, in an IOSurface), and return it from
  your plugin's `live()`.
- In JavaScript, `m.live(({ show }) => ({ update(options) {}, stop() {} }))`, and `show(video, width, height)`.
- In Blood, `v.picture(key, size, "live:myplugin?words,for,update", .Fill)`.

`camera.preview` is Apple's own view behind the page. It cannot fade.

### The flash, the light and zoom

`camera.Live` and `camera.Spec` say all three, and a change shows with the next frame:

```blood
camera.live(mut v, "camera", ui.Size { w: 300.0, h: 400.0 }, camera.Live { torch: s.lamp, flash: .Auto, zoom: s.zoom })
```

- `flash` is a burst as `shoot` takes a photo: `.Off`, `.On`, or `.Auto`, where the camera decides by the light. A
  camera without a flash takes the photo without one, and no browser has one.
- `torch` is the light that stays on, to film or to read codes in the dark. A camera without one stays dark: most front
  cameras, computers, and a browser that cannot switch it.
- `zoom` is how many times as large the picture is: 1 is all the lens sees, 2 half as much across. Less than 1, or more
  than the camera can do, is held to what it can. Change it with every frame of a pinch (`v.pan(.Pinch)`): it goes
  straight to the camera. A browser whose camera has no zoom stays at 1.

As the camera opens, and as it turns to its other side, it says what it can do, as `.Opened { most_zoom, flash, torch }`:
show a switch or a slider only for what is there. In a test, `p.says(mut app, camera.fake.opened())`. A phone's main lens
can say a `most_zoom` of a hundred and more, which is far past a good picture, so give a slider an end of your own. On
Android the zoom is a cut from the middle of the sensor.

The flash, the light and zoom were not tried on an iPhone: its simulator has no camera, so its test picture only zooms.

## UIKit views inside a screen

A plugin can also give you a view, as `maps` does. It scrolls with the page, and bars and sheets cover it.

- In Swift, subclass `NativeView`, read its settings in `update`, tell the app things with `say`, and return it from
  your plugin's `view(_:)`.
- In Blood, call `native.view(mut v, key, "maps.map", args, width, height, radius) { mut r => ... }`.
- While a bar, a sheet or a menu lies over part of it, an iPhone and a browser do not show the view: draw what stands in
  for it when `v.native_covered(key)`. One that scrolls says so with `say("@scrolled") { $0.num(points) }`, and
  `v.native_offset(key)` is where to draw from.

`pkg/plugins/video` is a short one to copy.
