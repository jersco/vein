# Plugins

A plugin is one folder that brings something to any Vein app: a feature of the device, somebody's service, or
components. This page takes you from nothing to a plugin that others add with one line. You make `confetti`: a call, an
event, a view, and a library on the iPhone and on Android.

```sh
vein add camera                             # one of ours
vein add github.com/you/vein-confetti       # anybody's
vein new plugin vein-confetti               # your own, with an app to try it in
```

## In five minutes

What `vein new plugin` makes is a whole plugin: a call, events, a view, a test and an app that shows it. From nothing
to using it in an app of your own:

```sh
vein new plugin vein-confetti
cd vein-confetti && vein test                  # no phone needed
cd .. && vein new notes "My Notes" && cd notes
vein add ../vein-confetti                      # prints the lines to paste into app.blood
vein check && vein test                        # after pasting them
vein build web                                 # also: vein build android, vein build sim
```

`vein build sim` needs Xcode and no Apple team: it shows that the Swift compiles. The rest of this page turns the
plugin into one that throws confetti.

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

A call that cannot be meant is better refused in Blood than on three phones:
`if pieces < 0 { return native.refuse(mut cmds, "confetti", "Throw zero pieces or more.") }`. No phone is asked, and the
app is told `Failed` with those words, in a test too. `native.refuse_far` does that for a time given in milliseconds:
times in Vein are seconds.

`plugin.json` is only for what the files cannot say: libraries and permissions. `vein` takes `Confetti.swift`,
`Confetti.kt` and `confetti.js` by their names. A library is a name and a version: `vein` works out what it needs itself
and writes it all, with checksums, into `vein.lock`. It reads a library's description as Gradle does: where one takes
its versions from a list (a Maven BOM), what is needed is at least that new. A Swift package's `products` are the names
in its `Package.swift`.

<!-- file: plugin.json -->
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
`"frameworks"`. An Android permission that only older phones need says so after its name, `"BLUETOOTH maxSdkVersion=30"`;
when anything else asks for the same one without a limit, it has none.

Other files that `confetti.js` needs are listed under `"web"`. Those that only some people need are listed under
`"web_later"`: the app keeps them for when there is no network once it has asked for them, not before, and until the
next build.

`Confetti.swift`: the class is the plugin's name and `Plugin`, with one function for each call and each view. What it
returns answers the call, `emit` tells the app something it did not ask for, `say` speaks for a view, and `screen` is
the screen on top. A call that shows something over the app begins with `try needsWindow()`, which refuses it in a
[seat](agents.md#a-seat-of-your-own). The names `Confetti…` are made from your enums; to read them, open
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
On a Mac `vein check`, `vein build web` and `vein dev web` say the line where it does not parse. A slip they cannot see,
such as a name it imports that is not there, stops the page before it starts, and `vein dev` says where.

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

/// What the phone said, as a message of the app's.
pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if confetti.heard(mut r) is .Some(e) { return .Some(.Heard(e)) }
    .None
}

pub fn App.screen(s: App, mut v: ui.View<Msg>) {
    let e = s.system.env(vein.Theme {})
    vein.navigation(mut v, e, "home", vein.Bar { title: "Confetti" }, { _t => .Throw }) { mut v =>
        vein.section(mut v, e, "start", "", "Tap the button, or the box below.") { mut v =>
            vein.row(mut v, e, "said", vein.Row { title: "Last", value: s.said.clone() })
            vein.button(mut v, e, "throw", "Throw confetti", .Throw, vein.ButtonSpec { style: .Prominent, size: .Large })
        }
        native.show(mut v, "cannon", confetti.View.Cannon { label: "Tap me" }, .Fill, .Fixed(160.0), 12.0) { x => .Some(.Heard(x)) }
    }
}

pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Throw => { let _ = native.send(mut cmds, confetti.Call.Burst { pieces: 60 }) }
        .Heard(.Burst(pieces)) => s.said = "$pieces pieces"
        .Heard(.Settled) => s.said = "All fallen"
        .Heard(.Tapped) => s.said = "Tapped"
        .Heard(.Failed(e)) => if !e.cancelled() { s.said = e.words.clone() }
    }
}
```

## 3. Test it without a phone

`p.fake` says what the phone answers, with the plugin's own events, `p.says` says something by itself, and
`p.view_says` speaks for a view in the screen. A fake of a call that the plugin does not have fails the test.

An answer that takes work to write, such as a server's, goes in a fake: the package `confetti.fake`, in your plugin's
`fake` folder. Only tests depend on it, so nothing of it is in an app. `vein new plugin` writes one, with a
test that uses it. An app that tests with yours names it beside `testing` in its `package.blood`:
`Dep { name: "confetti.fake", allow_ffi: true }`.

The fake comes with a plugin that is in the app's project or added from a folder. It does not come with one added from
git, as Blood fetches a package without the packages inside it: there a test writes the answers as events, as below.

The one it wrote answers `greet`. Write what confetti says in its place:

<!-- file: fake/fake.blood -->
```blood
/// What the phone answers in a test: `p.fake("confetti.burst", confetti.fake.burst(60))`. An app that tests with it
/// adds `Dep { name: "confetti.fake", allow_ffi: true }` to its package.blood, beside `testing`.
namespace confetti.fake

/// The answer to `Burst`.
pub fn burst(pieces: i64 = 60) -> confetti.Event { .Burst(pieces) }
```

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
    p.fake("confetti.burst", confetti.fake.burst(60))
    assert p.tap(mut app, "Throw confetti") && p.wait_for(mut app, "60 pieces")
    p.says(mut app, confetti.Event.Settled)
    assert p.sees("All fallen")
    assert p.view_says(mut app, "confetti.cannon", confetti.Event.Tapped) && p.sees("Tapped")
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

A plugin others add from git cannot list `ui`, `vein`, `native` or another of Vein's packages in its `deps`, and
`vein add` refuses one that does. Without that, Blood finds their functions by full name but not their methods after a
dot: write `ui.View.row(mut v, …)` for `v.row(…)` and `native.Reply.text(mut r)` for `r.text()`. Tests may use the
dot, with those packages under `test_deps`.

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

A folder is read at every build, and `vein dev` watches it: a saved word, code, shader, shader part or file of
`assets/` there reaches the running app as one saved in the app does. What is compiled is a copy in `.vein/plugins`, so
edit the folder, not the copy.

A folder brings its parts: the packages inside it named after it, such as `life.ways` inside `life`. Add the folder, then
the part by its name: `vein add ../life`, `vein add life.ways`. Its apps and other packages inside it stay behind, and
one from git brings none of them.

Then use it as `example/app.blood` does: `native.send` in `update`, `confetti.heard(mut r)` in `App.heard`, and
`native.show` in a screen.

A plugin or a package of components that says words of its own says them with `e.say`, and may bring them in other
languages in `words/<lang>.json` of its folder. See [other languages](translations.md).

## More: several answers, a moving picture, the background, a permission

A second plugin, `pulse`, with one short example of each. `vein new plugin vein-pulse`, then these files.

| | Where to look |
|---|---|
| Several answers to one call | `count`. The call is marked `stays: true` and sends until the app says `native.stop` |
| Work in the background | `wake` in place of `emit`: `update` runs while the app is away, until it says `native.done` |
| A permission | `access` and `ask`, answered in [the words every plugin uses](#the-same-words-everywhere), and what `plugin.json` says |
| A moving picture | `live`, which Blood draws like any box |

<!-- pulse: pulse.blood -->
```blood
/// A clock that ticks, a permission, a moving picture and a word from the background.
namespace pulse

@derive(native.Calls)
pub enum Call {
    /// Ticks every `seconds`, until the app says `native.stop` with the number `native.send` gave it.
    @native.Calls(stays: true)
    Count { seconds: f64 }
    /// Whether the app may use the camera, without asking the person. Answered with `Access`.
    Access
    /// Asks the person. Answered with `Access`.
    Ask
}

@derive(native.Events)
pub enum Event {
    Tick(i64)
    Access(native.Access)
    /// The app left the screen. Say `native.done(mut cmds, job)` when you have saved what you must.
    Left(i64)
    Failed(native.Error)
}

pub fn heard(mut r: native.Reply) -> Option<Event> { native.heard(mut r) }

/// The moving picture, `size` points large.
pub fn picture<Msg>(mut v: ui.View<Msg>, key: str, size: f32) { ui.View.picture(mut v, key, ui.Size { w: size, h: size }, "live:pulse", .Fill) }
```

A permission that asks the person says why, in the words they read. Android's is asked for with `ask`.

<!-- pulse: plugin.json -->
```json
{
  "plist": { "NSCameraUsageDescription": "To show that a plugin can ask." },
  "android": { "permissions": ["CAMERA"] }
}
```

A call that stays gets `answers`, with `send`, `fail`, `onStop` and `end`. A moving picture is a `LivePicture`: `update`
starts it, `show` puts a frame on screen and `stop` ends it.

<!-- pulse: Pulse.swift -->
```swift
import AVFoundation
import UIKit

final class PulsePlugin: Plugin, PulseCalls {
    /// Runs once, when the app first asks the plugin for something.
    override func setup() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.wake { job in PulseEvent.left(job) } }
        }
    }

    func count(seconds: Double, answers: Answers<PulseEvent>) async throws {
        let ticking = Task { @MainActor in
            var ticks = 0
            while true {
                try await Task.sleep(for: .seconds(seconds))
                ticks += 1
                answers.send(.tick(ticks))
            }
        }
        answers.onStop { ticking.cancel() }
    }

    func access() async throws -> PulseEvent {
        let may: NativeAccess = switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }

    func ask() async throws -> PulseEvent {
        _ = await AVCaptureDevice.requestAccess(for: .video)
        return try await access()
    }

    override func live() -> LivePicture? { Colors() }
}

private final class Colors: LivePicture {
    private var painting: Task<Void, Error>?

    override func update(_ options: [String]) {
        painting?.cancel()
        painting = Task { @MainActor [weak self] in
            var step = 0
            while true {
                self?.paint(step)
                step += 1
                try await Task.sleep(for: .milliseconds(33))
            }
        }
    }

    override func stop() { painting?.cancel() }

    private func paint(_ step: Int) {
        var made: CVPixelBuffer?
        let surface = [kCVPixelBufferIOSurfacePropertiesKey: [String: Any]()] as CFDictionary
        CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, surface, &made)
        guard let frame = made else { return }
        CVPixelBufferLockBaseAddress(frame, [])
        memset(CVPixelBufferGetBaseAddress(frame), Int32(step * 4 % 256), CVPixelBufferGetDataSize(frame))
        CVPixelBufferUnlockBaseAddress(frame, [])
        show(frame)
    }
}
```

To hear that the app is left or is back, observe the notifications `BloodLeft` and `BloodBack`. The host posts them on an
iPhone, an iPad and a Mac, where UIKit's own say nothing of another app's window coming in front. In Kotlin that is
`active`, as below.

On Android a moving picture is a texture that you draw into, here with a canvas.

<!-- pulse: Pulse.kt -->
```kotlin
package blood

import android.Manifest
import android.graphics.Color
import android.graphics.SurfaceTexture
import android.os.Handler
import android.os.Looper
import android.view.Surface

class PulsePlugin : Plugin(), PulseCalls {
    private val later = Handler(Looper.getMainLooper())
    private var front = true

    /** The app came to the front, or left it. */
    override fun active(on: Boolean) {
        front = on
        if (!on) wake { job -> PulseEvent.Left(job.toLong()) }
    }

    override suspend fun count(seconds: Double, answers: Answers<PulseEvent>) {
        var ticks = 0L
        val tick = object : Runnable {
            override fun run() {
                answers.send(PulseEvent.Tick(++ticks))
                later.postDelayed(this, (seconds * 1000).toLong())
            }
        }
        later.postDelayed(tick, (seconds * 1000).toLong())
        answers.onStop { later.removeCallbacks(tick) }
    }

    override suspend fun access(): PulseEvent = PulseEvent.Access(when {
        has(Manifest.permission.CAMERA) -> NativeAccess.Allowed
        canAsk(Manifest.permission.CAMERA) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })

    override suspend fun ask(): PulseEvent {
        allow(Manifest.permission.CAMERA)
        return access()
    }

    override fun live(): LivePicture = Colors(later) { front }
}

private class Colors(private val later: Handler, private val front: () -> Boolean) : LivePicture() {
    private var texture = 0
    private var frames: SurfaceTexture? = null
    private var surface: Surface? = null
    private var step = 0
    private val paint = object : Runnable {
        override fun run() {
            val to = surface ?: return
            if (front()) {
                val canvas = to.lockCanvas(null)
                canvas.drawColor(Color.HSVToColor(floatArrayOf(step++ * 6f % 360, 0.8f, 1f)))
                to.unlockCanvasAndPost(canvas)
            }
            later.postDelayed(this, 33)
        }
    }

    override fun update(options: List<String>) {
        if (frames != null) return
        texture = texture()
        if (texture == 0) return
        val made = SurfaceTexture(texture)
        made.setDefaultBufferSize(64, 64)
        val matrix = FloatArray(16)
        made.setOnFrameAvailableListener({
            if (open && front()) {
                made.updateTexImage()
                made.getTransformMatrix(matrix)
                show(texture, matrix, 64, 64)
            }
        }, later)
        frames = made
        surface = Surface(made)
        later.post(paint)
    }

    override fun stop() {
        later.removeCallbacks(paint)
        surface?.release()
        frames?.release()
        surface = null
        frames = null
        if (texture != 0) drop(texture)
    }
}
```

On the web a call that stays gets the same `answers`, and `start` runs once when the app first asks for something.

<!-- pulse: pulse.js -->
```js
async function camera() {
    const { state } = await navigator.permissions.query({ name: 'camera' })
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

export default {
    start() {
        document.addEventListener('visibilitychange', () => document.hidden && this.emit({ left: 0 }))
    },

    async count({ seconds }, answers) {
        let ticks = 0
        const timer = setInterval(() => answers.send({ tick: ++ticks }), seconds * 1000)
        answers.onStop(() => clearInterval(timer))
    },

    access: camera,

    async ask() {
        try {
            const stream = await navigator.mediaDevices.getUserMedia({ video: true })
            for (const track of stream.getTracks()) track.stop()
        } catch {
            // Refused, or there is no camera: what `camera` says next is the answer.
        }
        return camera()
    },

    live({ show }) {
        const canvas = Object.assign(document.createElement('canvas'), { width: 64, height: 64 })
        const paint = canvas.getContext('2d')
        let timer, step = 0
        return {
            update() {
                clearInterval(timer)
                timer = setInterval(() => {
                    paint.fillStyle = `hsl(${step++ * 6} 80% 60%)`
                    paint.fillRect(0, 0, 64, 64)
                    show(canvas, 64, 64)
                }, 33)
            },
            stop() { clearInterval(timer) },
        }
    },
}
```

<!-- pulse: example/app.blood -->
```blood
/// Shows what pulse does.
namespace pulse_example

pub enum Msg { Count, Ask, Heard(pulse.Event) }

pub struct App {
    ticks: i64 = 0
    camera: str = "Not asked yet"
    system: vein.System = vein.System {}
}

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) { s.screen(mut v) }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) { s.update(msg, mut cmds) }
    fn system_event(mut s: Self, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent) { s.system.follow(mut w, ev) }
    fn reply(s: Self, id: u64, bytes: [u8]) -> Option<Msg> {
        let r = native.Reply.read(id, bytes)
        s.heard(mut r)
    }
}

pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if pulse.heard(mut r) is .Some(e) { return .Some(.Heard(e)) }
    .None
}

pub fn App.screen(s: App, mut v: ui.View<Msg>) {
    let e = s.system.env(vein.Theme {})
    vein.navigation(mut v, e, "home", vein.Bar { title: "Pulse" }, { _t => .Count }) { mut v =>
        vein.section(mut v, e, "start", "", "") { mut v =>
            vein.row(mut v, e, "ticks", vein.Row { title: "Ticks", value: "${s.ticks} so far" })
            vein.row(mut v, e, "camera", vein.Row { title: "Camera", value: s.camera.clone() })
            vein.button(mut v, e, "count", "Start counting", .Count, vein.ButtonSpec { style: .Prominent, size: .Large })
            vein.button(mut v, e, "ask", "Ask for the camera", .Ask, vein.ButtonSpec { size: .Large })
        }
        pulse.picture(mut v, "picture", 160.0)
    }
}

pub fn App.update(mut s: App, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Count => { let _ = native.send(mut cmds, pulse.Call.Count { seconds: 1.0 }) }
        .Ask => { let _ = native.send(mut cmds, pulse.Call.Ask) }
        .Heard(.Tick(ticks)) => s.ticks = ticks
        .Heard(.Access(may)) => s.camera = if may == .Allowed { "Allowed" } else if may == .SettingsOnly { "Refused: see Settings" } else { "Not allowed" }
        .Heard(.Left(job)) => native.done(mut cmds, job.to_u64())
        .Heard(.Failed(error)) => if !error.cancelled() { s.camera = error.words.clone() }
    }
}
```

<!-- pulse: pulse_tests.blood -->
```blood
namespace pulse.pulse_tests

test "what the phone says is read" {
    assert pulse.heard(mut native.reply(pulse.Event.Tick(3))) is .Some(.Tick(3))
}
```

The fake the template wrote answers `greet`, which pulse has not got. Its tests depend on the package all the same,
so write one for what pulse says:

<!-- pulse: fake/fake.blood -->
```blood
/// What the phone says in a test: `p.says(mut app, pulse.fake.tick(1))`.
namespace pulse.fake

/// One tick of `Count`.
pub fn tick(count: i64) -> pulse.Event { .Tick(count) }
```

`p.says` also stands for the answers of a call that stays.

<!-- pulse: example/app_tests.blood -->
```blood
namespace pulse_example.app_tests

test "several answers, a permission and a word from the background" {
    let p = testing.phone<pulse_example.Msg>()
    let app = pulse_example.App { system: p.system }
    p.fake("pulse.ask", pulse.Event.Access(.Allowed))
    assert p.tap(mut app, "Ask for the camera") && p.wait_for(mut app, "Allowed")
    assert p.tap(mut app, "Start counting")
    p.says(mut app, pulse.fake.tick(1))
    p.says(mut app, pulse.fake.tick(2))
    assert p.sees("2 so far")
    p.says(mut app, pulse.Event.Left(7))
    assert p.asked("native.done") == 1
}
```

## Ending with the app

An app normally ends with its process, and there is nothing to do. In Vein Go it does not: a project is closed and the
process goes on. A plugin that holds something without a running call lets go of it in `end()`, as Vein's do with the
screen kept awake, brightness and orientation, the audio session, Bluetooth connections and fences:

```swift
override func end() { if kept { UIApplication.shared.isIdleTimerDisabled = false } }
```

It is called once, after the plugin's running calls were stopped, and nothing sent from then on arrives. Kotlin has the
same `override fun end()`. On a web page the browser says when a page is left for good, and the function is `gone()`,
since `end` may be the name of a call.

## Starting with the app

A plugin's native code is made when the app first asks it for something. One that has to hear what arrives before that,
such as a tap on a notification that opened the app, says so in its `plugin.json`:

```json
{ "early": true }
```

It is then made as the app starts, on an iPhone, a Mac, Android and the web, so keep what `setup` or `start` does small:
listen, and do the work when it is needed. On an iPhone `"launch": true` also makes it before the app has finished
launching, which Apple asks of some delegates.

The app's own start and the links that open it need no plugin: the hosts say them to every app, and `native.life(r)`
reads them.

A plugin can also hear that the app's Blood code stopped, as `report` does, to keep a record of it. The process still
runs then, but Blood's code does not, so write it down and leave it for later. Listen before the first line of Blood
runs, because it can stop while the app opens:

- Android: `Stops.listen { words -> keep(words) }` (in package `blood`), from a `ContentProvider` that `plugin.json`
  declares, as in `pkg/plugins/report`. Any number of plugins may listen.
- iPhone and Mac: observe `Notification.Name("BloodStopped")`, whose `object` is the words, from a plugin with
  `"launch": true`.
- Web: `addEventListener('blood-stopped', ({ detail }) => ...)` at the top of the plugin's `.js` file. `detail` has
  `bundle`, `version` and `words`, which name the kind of stop alone: `trap: 4`, or `door.js: TypeError` when a file of
  the page did not load.

The person can start the app again, in the same process except in a browser, where the page loads anew. On an iPhone
and a Mac your plugin lives on through it: observe `Notification.Name("BloodStarted")`, said each time a run of the app
takes over. Android makes its plugins anew.

Nothing is said under `vein dev`.

## The same words everywhere

Every plugin asks and answers these questions alike, so that an app that knows one knows them all. Use the same words
in yours.

| Question or act | The call, and its answer |
|---|---|
| Can this device do it at all? | `here()`, answered by `Here(native.Here)` |
| May the app do it? Without asking the person | `access()`, answered by `Access(native.Access)` |
| Ask the person | `ask()`, answered by the same `Access` |
| It went wrong | `Failed(native.Error)`, with one of its codes |
| End something the app started, and keep what it made | `finish` |
| End it and throw it away | `cancel` |
| End something that only listens | `unwatch` |
| A place on Earth | `lat` and `lon` |

`native.Here` is `.Yes`, or why not: `.NoneHere` (this device or browser has none), `.TurnedOff` (by the person, who
can turn it on in the settings), `.NotSetUp` (something is missing in app.json or the signature) or `.NotYet` (the
device is still getting it).

`native.Access` says what there is left to do: `.CanAsk` (the system will still show its question), `.Allowed`,
`.Partly` (only some photos, only while the app is open), `.SettingsOnly` (the person said no, and only the settings
can change it) or `.Forbidden` (by whoever manages the device, such as a parent).

Where a company's kit or a server said no and named its reason, `their_code` of the `native.Error` is that name as they
write it, such as "card_declined", and "" everywhere else. Swift says `Failure(.failed, words, theirCode: "…")`, Kotlin
`Failure("failed", words, "…")` and JavaScript `new Failure('failed', words, '…')`. `Failed` is always
`Failed(native.Error)`: the build refuses another shape of it, which what a phone throws could not become.

They travel like any other value: Swift says `.access(.partly)`, Kotlin `Access(NativeAccess.Partly)` and JavaScript
`{ access: 'partly' }`. A plugin with several things to answer for carries a struct with a field for each, all of
the same type, as `compose.Here { mail: native.Here, message: native.Here }` does. A plugin with no file for a platform
writes none to say so: the host answers its `here()` there with `.NoneHere`, and its other calls fail with `missing`.
On Android, `canAsk(permission)` says whether the question would
still be shown, which is what parts `.CanAsk` from `.SettingsOnly`. Android does not say when it has stopped asking, so
refusals are counted: after two, the answer is `.SettingsOnly`, also for a person who twice closed the question without
answering. The `pulse` plugin above does this for the camera.

## Work beside the drawing

What takes longer than a frame, such as rendering a sound or reading a large file, holds up the screen when `update` does
it. On iPhone, iPad and Mac an app can have a plugin do it on a thread of the plugin's own. The app says how, in its
package's own namespace:

```blood
/// Does the job under `ticket`, on whatever thread it is called.
pub fn aside(ticket: u64) {
    let job = match std.hot.try_box_take<Desk>(ticket) { .Some(j) => j, .None => return }
    let _ = std.hot.try_box_put<Desk>(ticket, done(move job))
}
```

**`aside` never touches the app's state or a `View`.** It gets a ticket, reads its own input from under it, and leaves
its result there; the app picks that up on a frame. The ticket is Blood's `std.hot.try_box_new_shared`: one thread at a
time holds what lies under it, and only a value that may cross threads goes in (`blood guide concurrency`). So `update`
makes the ticket and sends it in a call, the plugin runs it and answers with the same ticket, and `update` takes the
result out with `std.hot.try_box_into_inner`.

In the plugin's Swift:

```swift
@_silgen_name("blood_ios_aside") private func bloodAside(_ ticket: UInt64) -> Bool
@_silgen_name("blood_thread_enter") private func bloodThreadEnter() -> Int32
@_silgen_name("blood_thread_leave") private func bloodThreadLeave()

let thread = Thread {
    var did = false
    if bloodThreadEnter() == 0 { did = bloodAside(UInt64(bitPattern: Int64(ticket))); bloodThreadLeave() }
    done.resume(returning: did)
}
thread.stackSize = 16 << 20 // a queue's threads have half a megabyte
thread.start()
```

A ticket is any 64 bits, so the top one may be set: carry it as `i64` and turn it back with `bitPattern`.

`false` means that nothing was done, and the app does the job itself between two frames. That is always so under
`vein dev`, where new code takes over the memory of the old and a thread still in it would be left without. Ask with
ticket 0, which is nobody's, before the first job. Android and the web have no `blood_ios_aside`: an app that runs there
too does the work between frames, in pieces small enough for one.

## Sound and the microphone

An iPhone has one audio session for an app and Android one audio focus, and Vein alone sets them, so that one plugin
does not silence another. Never set the category, activate the session or ask for focus yourself: hold what you need
while you need it. `effect` is a short sound over whatever plays, `speech` is words read aloud over others turned down,
`media` is what the person listens to, and `microphone` is listening or recording.

```swift
try answers.hold(.media) { word in ... }   // given up when the call ends or is stopped
```

```kotlin
answers.hold(AudioNeed.media) { word -> ... }
```

The word says what to do: `pause` and `goOn` around a call or a recording, `quieter` and `louder` around words read
over it, `end` when a call takes the microphone. After `stop`, when another app has taken the sound for good or the
headphones are pulled, stay silent until the person says play, and call `again()` on the hold then. A second holder of
the microphone is refused. A view, which answers no call, makes an `AudioHold` of its own (on Android
`BloodAudio.hold(context, need)`), keeps it and says `release`.

## Files of its own

A package may bring pictures, sounds, models and fonts in an `assets/` folder beside its `package.blood`. In an app that
uses it they go by the package's name, so that no two collide: `assets/grain.png` of the package `confetti` is
`asset:confetti/grain.png`, and `ui.Kept.asset("confetti/grain.png")` for a door. Nothing has to be listed, and the
package's own tests and example name them the same way.

All of it goes into every app that uses the package, used or not, so keep it small and say in your README how much it
is. A licence that has to travel with a file goes into `assets/licenses/*.txt`: it is added to the app's licences. A font
is named by the app, in its `app.json`, as `"assets/confetti/Brand.ttf"`. Icons stay the app's own: what a package has in
`assets/symbols` or `assets/icons` is not drawn as an icon.

## One package using another

A plugin need not carry everything it can use. Vein's `camera` reads QR and bar codes on Android only in an app that also has a
package which reads them, such as `barcodes`, and names no package to find it. The one that has the thing says so in its
`plugin.json`, with a Kotlin class of its own that has no parameters:

```json
{ "android": { "provides": { "codes": "CodeReader" } } }
```

and the one that uses it asks for it by that name, in Kotlin, and takes what comes as the type both agreed on. A type of
Kotlin's or Android's own, such as a function, needs no file that both share:

```kotlin
val reader = provided("codes") as? ((android.media.Image, Int, (String?) -> Unit) -> Unit)
```

It is null in an app where nothing provides it. Two packages that provide the same name stop the build. The one that
asks can have the build warn when the app's code uses it and nothing provides it:

```json
{ "android": { "wants": { "codes": { "when": "codes: true", "say": "Add a package that reads codes, such as `barcodes`." } } } }
```

`when` is looked for in the app's own Blood code, however it is spaced.

Two that must not be in one app say so in one of them, with why: `"not_with": { "store": "both would finish the same
purchase" }`. `vein add` then refuses the second, and a build of an app that has both stops and names the two.

## Parts an app asks for

A library is weight in every app that has it. What only some apps need, a plugin keeps back until `app.json` asks:

```json
{
  "config": ["confetti"],
  "android": {
    "brought_by": {
      "confetti": {
        "gold": { "libraries": ["com.example:gold:1.0.0"], "kotlin": ["Gold.kt"], "provides": { "confetti_gold": "ConfettiGold" } }
      }
    }
  }
}
```

In an app whose `app.json` says `"confetti": ["gold"]`, Android has the library, compiles `Gold.kt` and finds
`provided("confetti_gold")`. In one that does not, it has none of the three, and `Gold.kt` is not compiled however it
lies in the folder. The key of `brought_by` is one of `"config"`, its value in `app.json` is a list of the words the
plugin offers, and another word stops the build. Under a word there is only `libraries`, `kotlin` and `provides`, each
written as elsewhere in a manifest.

## A part in the build

Some things a phone or a browser lets an app do are set up when the app is built, not while it runs. A plugin asks for
its part in `plugin.json`, as Vein's own do:

| Key | What it does | Who of Vein's uses it |
|---|---|---|
| `"config": ["confetti"]` | the app's `app.json` may say `"confetti": …`, and the plugin reads it | maps, push, attest, health |
| `"practice": ["confetti_test"]` | the same for what only builds made for development carry | store, dictation |
| `"ends_launch_hold": true` | app.json may say `"launch_hold"`: the plugin says when the launch screen goes | screen |
| `"app_group": true` | its Swift reads `BloodShared`, what the app and its widgets both see in their App Group | widgets |
| `"lingers": true` | the system goes on with what it began after the app is gone: Vein Go calls its `end()` also as it starts | background, geofence, search, shortcuts, transfers, trip |
| `"actions": "Confetti.pick"` | app.json's `"actions"` become Siri's and Shortcuts', each calling this Swift function with its id | shortcuts |
| `"share_page": ["Page.swift"]` | with `"receives"` in app.json and no [share screen](device.md#the-share-screen), these files are the app's page in the iPhone's share sheet | receive |
| `"share_screen": true` | the plugin works in an app's share screen. `{"entitlements": {...}}` in place of `true` is what it needs there | receive, secure |
| `"web_worker": "worker.js"` | this is part of the web app's service worker, and runs while no page is open | notify, push, receive |
| `"background_recording": "ConfettiService"` | app.json may say `"background_recording"`: this Android service of the plugin's Kotlin keeps a recording going while the app is away, as [Device](device.md#while-the-app-is-away) describes | recorder |
| `"android": { "application_attributes": { "largeHeap": "true" } }` | `<application>` in the app's manifest carries `android:largeHeap="true"`. Two packages that give one attribute different values stop the build, and the ones vein writes itself cannot be named | library |
| `"android": { "provides": … }` | other packages can use this Kotlin class, [by a name](#one-package-using-another) | barcodes |
| `"android": { "wants": … }` | the build warns when the app's code needs [such a class](#one-package-using-another) and no package provides it | camera |
| `"android": { "brought_by": … }` | parts of the plugin that only come into an app whose `app.json` asks for them, [by a word](#parts-an-app-asks-for) | ocr |

What `"config"` names is `this.config.confetti` in JavaScript, `config["confetti"]` in Swift and
`config.opt…("confetti")` in Kotlin. A plugin reads it through these, never from the bundle: in Vein Go the bundle
is Go's, and they give the config of the project on screen. What `"practice"` names is in `this.config` under `vein dev`, in Kotlin's `config`
in a development build, and on an iPhone in Info.plist as base64 text under `VeinPractice` and the key's name
(`VeinPracticeConfettiTest`): text as it stands, anything else as JSON.

The share page runs as a program of its own, so it can use nothing else of the app's, and its class is `BloodShare`. A
`"web_worker"` file is a script, not a module: it has no `import` or `export`, adds its own listeners, and stands in a
block of its own after Vein's.

What goes into the build as text, in `"plist"`, `"entitlements"` and Android's `"application"`, `"queries"` and
`"shared"`, may hold `{bundle}`, the app's own name, and words of `app.json` under a key that `"config"` lists:

```json
{
  "config": ["till"],
  "entitlements": { "com.apple.developer.in-app-payments": ["{till.merchant_id}"] }
}
```

With `"till": {"merchant_id": "merchant.com.example.shop"}` in `app.json`, the app is signed with that merchant. Where
`app.json` does not say it, the whole entry is left out: the key of `"plist"` or `"entitlements"`, or the one element of
the manifest. A name in braces that starts with no key of `"config"` stops the build.

A key in `app.json` that neither `vein` nor a plugin of the app reads stops the build, and so does a key in
`plugin.json` that `vein` does not know: a misspelled one would otherwise do nothing, and say nothing.

## Privacy

Apple wants every app to say why it uses a few APIs that could be used to tell one phone from another, what it collects,
and whether it tracks, in a file called `PrivacyInfo.xcprivacy`. App Store Connect refuses an upload that leaves out a
reason. `vein` writes that file at every build for an iPhone or a Mac, from what Vein's own host says, what each plugin
the app uses says in its `plugin.json`, and what the app says in `app.json`. A plugin says it under `"privacy"`:

```json
{ "privacy": { "UserDefaults": ["CA92.1"] } }
```

| Kind | What in your Swift asks for it | The reasons an app usually has |
|---|---|---|
| `UserDefaults` | `UserDefaults`, `@AppStorage` | `CA92.1`: only your app reads what it writes. `1C8F.1`: your app and its widgets or share page do |
| `FileTimestamp` | `creationDateKey`, `attributes[.modificationDate]`, `stat` | `C617.1`: files of your app's own. `3B52.1`: files the person picked. `DDA9.1`: to show the person the date |
| `SystemBootTime` | `systemUptime`, `mach_absolute_time` | `35F9.1`: to measure time within the app |
| `DiskSpace` | `volumeAvailableCapacity…`, `systemFreeSize`, `statfs` | `E174.1`: to see that there is room to write. `85F4.1`: to show it to the person |
| `ActiveKeyboards` | `activeInputModes` | `54BD.1`: to fit your screen to the keyboard |

`vein` reads the plugin's Swift. Where it finds one of these and no reason, the build stops and names the plugin, the
file and the word. Give only a reason that is true: Apple holds you to it, and
[lists what each one allows](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api).

What a plugin sends off the phone goes beside it, in Apple's own words: `"NSPrivacyCollectedDataTypes"`,
`"NSPrivacyTracking"` and `"NSPrivacyTrackingDomains"`. An app says the same in `app.json`, also under `"privacy"`: what
your own app collects, and a reason for a plugin that gives none and that you cannot change.

`vein` does not look inside Swift packages, which bring manifests of their own, or at what your own Blood code calls.
Whether Apple takes the file is seen only at an upload, which `vein` does not do.

## What runs on your computer

- `vein add` and `vein update` run nothing that the plugin brings: no scripts, hooks or Makefiles. When it names a Swift
  package, Xcode reads that package's `Package.swift`, which is a program that Xcode runs in a sandbox.
- To write the Swift, Kotlin and JavaScript side, `vein check`, `test`, `dev` and a build run a few lines of Blood that
  ask each plugin what its enums say. A plugin's Blood code therefore runs on your computer at the first of these.
- A build compiles the plugin's code into your app. From then on it runs where your app runs, `vein dev` on your Mac
  and your tests included. Add what you would put into your app yourself.
- A Swift package can carry macros and build plugins. Xcode builds them only after you allow them (`vein xcode`); vein
  never passes the switches that skip that question.
- An Android library brings rules for R8, which shrinks the app you give to people. A rule that would read or write
  files on your computer is refused: by vein in a library's `proguard.txt`, and by R8 itself in the rules inside a
  jar. The others, such as what to keep, apply to your app.

## Further

- **No answer**: `@native.Calls(silent: true)`. `pkg/plugins/haptics` does.
- **Only the newest counts**: an event that tells where something stands, several times a second, says
  `@native.Events(newest: true)` over its variant. While the app is not on screen, the one still waiting is replaced by the
  next of the same call, so it comes back to one and not to thousands. `pkg/plugins/recorder` does.
- **Values of your own** that travel: `@derive(native.Data)` on a struct or an enum.
- **Entitlements** go under `"entitlements"` in `plugin.json`, Apple's frameworks under `"frameworks"`.
- **Privacy.** If your Swift uses `UserDefaults` or a file's date, say why under `"privacy"`: [Privacy](#privacy).
- **A view**, at length: `pkg/plugins/video`.

Vein's own plugins in `pkg/plugins` are plugins like yours and use nothing that you cannot.
