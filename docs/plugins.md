# Plugins

A plugin is one folder that brings something to any Vein app: a feature of the device, somebody's service, or
components. This page takes you from nothing to a plugin that others add with one line. You make `confetti`: a call, an
event, a view, and a library on the iPhone and on Android.

```sh
vein add camera                             # one of ours
vein add github.com/you/vein-confetti       # anybody's
vein new plugin vein-confetti               # your own, with an app to try it in
```

## 1. Make it

```sh
vein new plugin vein-confetti
cd vein-confetti
vein dev           # runs example/ and builds it again as you save
```

It already works. `vein dev sim`, `vein dev phone`, `vein dev android` and `vein dev web` pick where. `vein test` runs
the tests with the phone's answers faked, and `vein check` finds mistakes without building.

| File | What it is |
|---|---|
| `confetti.blood` | What apps see, in Blood: what they can ask, what they are told, what goes in their screens |
| `Confetti.swift`, `Confetti.kt`, `confetti.js` | The iPhone and Mac side, Android, the web |
| `confetti_tests.blood`, `example/` | Tests, and an app that shows the plugin |

Inside an app, the same command makes a folder of that app. `--only-blood` is for components without native code, and
`--platforms ios,android` for a plugin that is not on the web: there its calls fail with `unavailable`.

## 2. Make it yours

Replace each file with what follows. It is the whole plugin.

`confetti.blood` says it once, in three enums: what an app can ask for, what it is told, and what it can put in a
screen. `vein` writes the Swift, Kotlin and JavaScript side of them, so a name or a value that does not match is an
error before the app runs.

<!-- file: confetti.blood -->
```blood
/// Confetti: a burst across the screen, and a box that throws its own when tapped.
namespace confetti

/// What an app can ask for. Each is answered once, with an `Event`.
@derive(native.Calls)
pub enum Call {
    /// Throws `pieces` pieces across the screen.
    Burst { pieces: i64 }
}

/// What the plugin tells the app.
@derive(native.Events)
pub enum Event {
    /// This many pieces were thrown.
    Burst(i64)
    /// They have all fallen.
    Settled
    /// The box was tapped.
    Tapped
    /// Why it could not. `code` is "denied", "missing", "cancelled", "unavailable" or "failed".
    Failed(native.Error)
}

/// What an app can put in a screen.
@derive(native.Views)
pub enum View {
    /// A box that throws confetti when it is tapped.
    Cannon { label: str }
}

/// What the phone said, or nothing when it is not this plugin's.
pub fn heard(mut r: native.Reply) -> Option<Event> { native.heard(mut r) }
```

An app asks with `native.send(mut cmds, confetti.Call.Burst { pieces: 60 })`. If you would rather offer
`confetti.burst(mut cmds)`, write that function, and put any default in it and not in the enum: then a forgotten field
does not compile.

`module.json` is only for what the files cannot say: libraries and permissions. `vein` takes `Confetti.swift`,
`Confetti.kt` and `confetti.js` by their names. A library is a name and a version: `vein` works out what it needs itself
and writes it all, with checksums, into `vein.lock`. A Swift package's `products` are the names in its `Package.swift`.

<!-- file: module.json -->
```json
{
  "packages": [
    { "url": "https://github.com/simibac/ConfettiSwiftUI", "from": "2.0.0", "products": ["ConfettiSwiftUI"] }
  ],
  "android": {
    "permissions": ["VIBRATE"],
    "libraries": ["nl.dionsegijn:konfetti-xml:2.0.4"]
  }
}
```

A permission that asks the person for something also says why, in the words they read:
`"plist": { "NSCameraUsageDescription": "…" }`. Entitlements go under `"entitlements"`, Apple's frameworks under
`"frameworks"`.

`Confetti.swift`: the class is the plugin's name and `Plugin`, with one function for each call and each view. What it
returns answers the call, `emit` tells the app something it did not ask for, `say` speaks for a view, and `screen` is
the screen on top. The names `Confetti…` are made from your enums; to read them, open
`.vein/made/confetti_example/Plugins.swift` after a build.

<!-- file: Confetti.swift -->
```swift
import ConfettiSwiftUI
import SwiftUI
import UIKit

final class ConfettiPlugin: Plugin, ConfettiCalls, ConfettiViews {
    func burst(pieces: Int) async throws -> ConfettiEvent {
        guard let window = screen?.view else { throw Failure(.unavailable, "The app is not on screen.") }
        let cannon = CannonView(frame: window.bounds)
        cannon.isUserInteractionEnabled = false
        window.addSubview(cannon)
        cannon.fire(pieces)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            cannon.removeFromSuperview()
            self.emit(ConfettiEvent.settled)
        }
        return .burst(pieces)
    }

    func cannon() -> any ConfettiCannonView { CannonView(frame: .zero) }
}

private final class Shots: ObservableObject {
    @Published var count = 0
    var pieces = 40
}

private struct Cannon: View {
    @ObservedObject var shots: Shots
    var body: some View { Color.clear.confettiCannon(trigger: $shots.count, num: shots.pieces) }
}

private final class CannonView: NativeView, ConfettiCannonView {
    private let shots = Shots()
    private let label = UILabel()
    private var confetti: UIViewController!

    override init(frame: CGRect) {
        super.init(frame: frame)
        confetti = UIHostingController(rootView: Cannon(shots: shots))
        confetti.view.backgroundColor = .clear
        confetti.view.isUserInteractionEnabled = false
        label.textAlignment = .center
        addSubview(label)
        addSubview(confetti.view)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
        confetti.view.frame = bounds
    }

    /// Once after it is made, and again whenever the app's values change.
    func update(label: String) { self.label.text = label }

    func fire(_ pieces: Int) {
        // SwiftUI sees a change only once its view is on screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.shots.pieces = pieces
            self.shots.count += 1
        }
    }

    @objc private func tapped() {
        fire(40)
        say(ConfettiEvent.tapped)
    }
}
```

`Confetti.kt`: the same, in Kotlin. `activity` is the screen.

<!-- file: Confetti.kt -->
```kotlin
package blood

import android.os.VibrationEffect
import android.os.Vibrator
import android.view.Gravity
import android.view.ViewGroup
import android.widget.TextView
import java.util.concurrent.TimeUnit
import nl.dionsegijn.konfetti.core.Party
import nl.dionsegijn.konfetti.core.Position
import nl.dionsegijn.konfetti.core.emitter.Emitter
import nl.dionsegijn.konfetti.xml.KonfettiView

private fun party(pieces: Int) = Party(position = Position.Relative(0.5, 0.4), emitter = Emitter(100L, TimeUnit.MILLISECONDS).max(pieces))

class ConfettiPlugin : Plugin(), ConfettiCalls, ConfettiViews {
    override suspend fun burst(pieces: Long): ConfettiEvent {
        val confetti = KonfettiView(activity)
        activity.addContentView(confetti, ViewGroup.LayoutParams(-1, -1))
        confetti.start(party(pieces.toInt()))
        context.getSystemService(Vibrator::class.java).vibrate(VibrationEffect.createOneShot(40, VibrationEffect.DEFAULT_AMPLITUDE))
        confetti.postDelayed({
            (confetti.parent as? ViewGroup)?.removeView(confetti)
            emit(ConfettiEvent.Settled)
        }, 3000)
        return ConfettiEvent.Burst(pieces)
    }

    override fun cannon(): ConfettiCannonView = CannonView(this)
}

private class CannonView(plugin: Plugin) : ConfettiCannonView(plugin) {
    private val words = TextView(context).apply { gravity = Gravity.CENTER }
    private val confetti = KonfettiView(context)

    init {
        addView(words, LayoutParams(-1, -1))
        addView(confetti, LayoutParams(-1, -1))
        setOnClickListener {
            confetti.start(party(40))
            say(ConfettiEvent.Tapped)
        }
    }

    override fun update(label: String) { words.text = label }
}
```

`confetti.js`: the web, without a library. An event with one value is `{ burst: 60 }`, one with none is `'settled'`.

<!-- file: confetti.js -->
```js
const throwPieces = (pieces) => {
    for (let i = 0; i < Math.min(pieces, 300); i++) {
        const bit = document.createElement('i')
        bit.style.cssText = `position:fixed;left:50%;top:40%;width:8px;height:12px;pointer-events:none;z-index:999;background:hsl(${Math.random() * 360} 90% 60%)`
        document.body.append(bit)
        const to = `translate(${(Math.random() - 0.5) * 90}vw, ${Math.random() * 60}vh) rotate(${Math.random() * 720}deg)`
        bit.animate([{ transform: 'none' }, { transform: to, opacity: 0 }], 1500 + Math.random() * 1000).onfinish = () => bit.remove()
    }
}

export default {
    async burst({ pieces }) {
        throwPieces(pieces)
        navigator.vibrate?.(40)
        setTimeout(() => this.emit('settled'), 3000)
        return { burst: pieces }
    },

    views: {
        cannon({ say }) {
            const box = document.createElement('button')
            box.style.cssText = 'width:100%;height:100%;border:0;background:transparent;font:16px system-ui;color:inherit'
            box.onclick = () => { throwPieces(40); say('tapped') }
            return { element: box, update({ label }) { box.textContent = label } }
        },
    },
}
```

`example/app.blood`: how an app uses it. A call goes out from `update`, what the plugin tells comes back through
`heard`, and the view sends its own.

<!-- file: example/app.blood -->
```blood
/// Shows what confetti does. `vein dev` in the folder above runs it.
namespace confetti_example

pub enum Msg { Throw, Heard(confetti.Event) }

pub struct App {
    said: str = "Nothing thrown yet"
    /// Dark mode, text size, the time and more, kept up to date for you.
    system: sui.System = sui.System {}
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

/// What the phone said, as a message of the app's.
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if confetti.heard(mut r) is .Some(e) { return .Some(.Heard(e)) }
    .None
}

pub fn App.screen(s: App, mut v: ui.View<Msg>) {
    let e = s.system.env(sui.Theme {})
    sui.navigation(mut v, e, "home", sui.Bar { title: "Confetti" }, { _t => .Throw }) { mut v =>
        sui.section(mut v, e, "start", "", "Tap the box, or the button.") { mut v =>
            sui.labeled_content(mut v, e, "said", "Last", s.said)
            sui.button(mut v, e, "throw", "Throw confetti", sui.ButtonSpec { style: .Prominent, size: .Large }, .Throw)
            native.show(mut v, "cannon", confetti.View.Cannon { label: "Tap me" }, .Fill, .Fixed(160.0), 12.0) { x => .Some(.Heard(x)) }
        }
    }
}

pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Throw => { let _ = native.send(mut cmds, confetti.Call.Burst { pieces: 60 }) }
        .Heard(.Burst(pieces)) => s.said = "$pieces pieces"
        .Heard(.Settled) => s.said = "All fallen"
        .Heard(.Tapped) => s.said = "Tapped"
        .Heard(.Failed(e)) => s.said = e.words.clone()
    }
}
```

## 3. Test it without a phone

`p.fake` says what the phone answers, with the plugin's own events, and `p.says` says something by itself. A fake of a
call that the plugin does not have fails the test.

<!-- file: confetti_tests.blood -->
```blood
namespace confetti.confetti_tests

test "what the phone says is read" {
    let .Some(.Burst(pieces)) = confetti.heard(mut native.reply(confetti.Event.Burst(60))) else { assert false; return }
    assert pieces == 60
    assert confetti.heard(mut native.reply(confetti.Event.Settled)) is .Some(.Settled)
}
```

<!-- file: example/app_tests.blood -->
```blood
namespace confetti_example.app_tests

test "what the phone answers is shown" {
    let p = testing.phone<confetti_example.Msg>()
    let app = confetti_example.App { system: p.system }
    p.fake("confetti.burst", confetti.Event.Burst(60))
    assert p.tap(mut app, "Throw confetti") && p.wait_for(mut app, "60 pieces")
    p.says(mut app, confetti.Event.Settled)
    assert p.sees("All fallen")
}

test "and what goes wrong" {
    let p = testing.phone<confetti_example.Msg>()
    let app = confetti_example.App { system: p.system }
    p.fake("confetti.burst", confetti.Event.Failed(native.Error { code: "unavailable", words: "Not on this phone." }))
    assert p.tap(mut app, "Throw confetti") && p.wait_for(mut app, "Not on this phone.")
}
```

```sh
vein test && vein check && vein dev
```

## 4. Share it

Fill in `LICENSE`, then make a GitHub repository with the topic `vein-plugin`, so that people find it:

```sh
git init && git add -A && git commit -m "Confetti"
git tag v0.1.0
git remote add origin https://github.com/you/vein-confetti && git push -u origin HEAD --tags
```

The workflow in `.github/` checks and tests every push.

## 5. Use it

In any app:

```sh
vein add github.com/you/vein-confetti          # the newest version
vein add github.com/you/vein-confetti@v0.1.0   # or one of your choosing; a folder works too: vein add ../vein-confetti
vein update                                    # newer versions, and what they newly ask for
vein remove confetti
```

`vein add` shows what the plugin brings before it says "Added": native files, permissions, entitlements, background
modes, libraries and the platforms it has not got. `package.lock` holds the exact commit and checksum, `vein.lock` those
of the libraries. Keep both with your app: a build takes exactly what they say, or stops and says why, and works
without a network once it has fetched.

Then use it as `example/app.blood` does: `native.send` in `update`, `confetti.heard(mut r)` in `App.heard`, and
`native.show` in a screen.

## What runs on your computer

- `vein add` and `vein update` run nothing that the plugin brings: no scripts, hooks or Makefiles. When it names a Swift
  package, Xcode reads that package's `Package.swift`, which is a program that Xcode runs in a sandbox.
- To write the Swift, Kotlin and JavaScript side, `vein check`, `test`, `dev` and a build run a few lines of Blood that
  ask each plugin what its enums say. A plugin's Blood code therefore runs on your computer at the first of these.
- A build compiles the plugin's code into your app. From then on it runs where your app runs, `vein dev` on your Mac
  and your tests included. Add what you would put into your app yourself.
- A Swift package can carry macros and build plugins. Xcode builds them only after you allow them (`vein xcode`); vein
  never passes the switches that skip that question.
- An Android library's rules for R8 that would read or write files are refused.

## Further

- **More than one answer**: mark the call `@native.Calls(stays: true)`. Its function gets `answers`, with `send`,
  `onStop` and `end`. The app ends it with `native.stop`. `pkg/modules/location` does.
- **No answer**: `@native.Calls(silent: true)`. `pkg/modules/haptics` does.
- **Values of your own** that travel: `@derive(native.Data)` on a struct or an enum.
- **Work while the app is away**: `wake` instead of `emit`. `pkg/modules/geofence` does.
- **A picture that moves**, which Blood draws like any box: `live()` and `LivePicture`. `pkg/modules/camera` does.
- **A permission** that asks the person for something also says why, in the words they read:
  `"plist": { "NSCameraUsageDescription": "…" }`. Entitlements go under `"entitlements"`, Apple's frameworks under
  `"frameworks"`.
- **A view**, at length: `pkg/modules/video`.

Vein's own modules in `pkg/modules` are plugins like yours and use nothing that you cannot.
