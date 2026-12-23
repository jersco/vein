# Using the phone

Each module is a Blood package with a little Swift beside it. `vein add health` puts one in your app. Its frameworks, permission texts and entitlements come along. In a browser its JavaScript does the work.
Not everything exists on a Mac or in a browser: [platforms.md](platforms.md#what-works-where) has the list.

| Module | What it does |
|---|---|
| `health` | Reads and saves 52 kinds of data, such as steps, heart rate, weight and what food holds. Sleep, workouts, daily totals, live updates |
| `home` | Widgets and Live Activities, see [widgets.md](widgets.md) |
| `notify` | Notifications after a time, at a time or daily, with buttons. Badges |
| `location` | Where the phone is, once or as it moves. Compass |
| `photos`, `camera` | Pick or take pictures. A live camera you can animate and put under glass, with QR and barcodes |
| `maps`, `video`, `web` | Apple Maps, a video player and web pages inside a screen. Sign-in through the browser |
| `http` | Requests and web sockets |
| `sqlite`, `files`, `secure` | A database, files, the Keychain |
| `store` | In-app purchases and subscriptions |
| `biometrics` | Face ID and Touch ID |
| `people` | Contacts and calendar |
| `sound` | Play, record, read aloud |
| `speech` | Turns what someone says into words while they say it, with how loud it is |
| `motion` | Tilt and steps |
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
