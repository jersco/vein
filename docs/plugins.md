# Plugins: the plan

> What this page describes is being built. Until then, [device.md](device.md#writing-your-own) shows how it works today.

A plugin is one folder. It brings a feature of the device, somebody's service, or just components, to any Vein app.

```sh
vein add camera                          # one of ours
vein add github.com/you/vein-torch       # anybody's
vein new plugin torch                    # your own, with an app to try it in
```

## You say it once

`torch.blood` is the whole description. Comments become the comments people see in every language.

```blood
/// The light on the back of the phone.
namespace torch

@derive(native.Calls)
pub enum Call {
    /// Turns the light on or off. `level` goes from 0 to 1.
    Set { on: bool, level: f64 = 1.0 }
}

@derive(native.Events)
pub enum Event { Changed { on: bool }, Failed(native.Error) }
```

`vein` makes the typed side of it for each platform as you save. You fill in the bodies, and the compiler of that
platform tells you what is missing or has changed. Nobody counts bytes.

```swift
final class TorchPlugin: Plugin, TorchCalls {
    func set(on: Bool, level: Double) async throws -> TorchEvent {
        guard let light = AVCaptureDevice.default(for: .video), light.hasTorch else { throw Failure(.unavailable, "This device has no light.") }
        try light.lockForConfiguration()
        defer { light.unlockForConfiguration() }
        try on ? light.setTorchModeOn(level: Float(level)) : (light.torchMode = .off)
        return .changed(on: on)
    }
}
```

```kotlin
class TorchPlugin : Plugin(), TorchCalls {
    override suspend fun set(on: Boolean, level: Double): TorchEvent { /* ... */ }
}
```

```js
export default { async set({ on, level }) { /* ... */ return { changed: { on } } } }
```

## What it has to be

1. **Said once.** Names, order and types come from the Blood file. A side that disagrees does not build, or `vein check`
   names the file and the line.
2. **The same for us.** Ours use nothing that is not on this page. Move one out of `pkg/modules`, `vein add` it from there,
   and it works the same. A test does this.
3. **Small.** A plugin with one call is one Blood file, one body for each platform, and a `plugin.json` only when it needs a
   permission, a system framework or a library.
4. **Any platform may be missing.** There, calls fail with `unavailable`, and `vein add` says so.
5. **Testable without a phone.** `p.fake(...)` takes the plugin's own `Event`. The plugin brings its fake along.
6. **Changes while you look.** Blood and JavaScript reload as you save. A change in Swift or Kotlin builds only the plugin
   again and starts the app where it was.
7. **Other people's libraries.** Swift packages and Android libraries by name and version, with everything they need, written
   down in a lock file with their checksums.
8. **No surprises.** `vein add` shows the permissions, entitlements and native code that a plugin brings, and pins the exact
   version. Vein runs no script that a plugin brings.
9. **More than calls.** A native view in the page, a picture that moves, events nobody asked for, work in the background and
   things to do when the app opens, each with one short example.
