# Your first app

For iPhone and Mac apps you need a Mac with an Apple chip and Xcode 26 or later. Android and web apps can also be made on
Linux (on one with an ARM chip only web apps). `vein doctor` says what is missing and how to get it.

```sh
curl -fsSL https://github.com/jersco/vein/releases/latest/download/install.sh | sh
cd ~/Code
vein new notes "My Notes"
cd notes
vein dev
```

This puts `vein` into `~/.vein` and that on your `PATH`, so open a new terminal once. It needs no password. `vein upgrade`
gets the newest version, and `vein upgrade 0.1.0` a certain one. To remove it, delete `~/.vein` and the line that ends in
`# vein` from your shell's settings.

The first time, `vein` downloads the Blood compiler (about 120 MB) and checks it. After that a new app takes a tenth of a
second. `vein dev` opens it on your iPhone if one is connected, and else in a simulator.

Open `app.blood`, change a text and save. The running app changes in well under a second and keeps its state.
While it runs, `i`, `a`, `w` and `m` open it in more places too, and every save goes to all of them; `?` lists the keys.

## What is in the folder

| | |
|---|---|
| `app.blood` | Your app. Split it into as many files as you like, with the same `namespace` |
| `app_tests.blood` | Tests that use it the way a person does |
| `app.json` | Name, bundle identifier, permission texts, widgets |
| `icon.png` | Add it yourself: the icon, 1024 by 1024 pixels, without see-through parts |
| `launch.png` | Add it yourself: the picture shown while the app opens. See [the launch screen](platforms.md#the-launch-screen) |
| `assets/` | Add it yourself: pictures, fonts and sounds that go into the app |
| `package.blood` | The packages it uses. `vein add` and `vein remove` edit it |
| `.vein/` | The framework, the Xcode project's parts and other things `vein` makes. Not yours to edit, not for git |

There is no native project to look after. `vein` writes it from `app.json` and `package.blood` each time.

## How an app works

```blood
namespace notes

pub enum Msg { Tapped }

pub struct App {
    taps: u64 = 0
    /// Dark mode, text size, the time and more, kept up to date for you.
    system: vein.System = vein.System {}
}

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) { s.screen(mut v) }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) { s.update(msg, mut cmds) }
}

/// How the app looks.
pub fn App.screen(s: App, mut v: ui.View<Msg>) {
    let e = s.system.env(vein.Theme {})
    vein.navigation(mut v, e, "home", vein.Bar { title: "Hello" }, { _t => .Tapped }) { mut v =>
        vein.section(mut v, e, "start", "", "") { mut v =>
            vein.labeled_content(mut v, e, "taps", "Taps", "${s.taps}")
            vein.button(mut v, e, "tap", "Tap me", vein.ButtonSpec { style: .Prominent }, .Tapped)
        }
    }
}

/// What each message does.
pub fn App.update(mut s: App, msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Tapped => s.taps += 1 }
}
```

`App` is all the state there is. `screen` draws it, and every control sends a message. `update` changes the state, and
the screen follows. Each thing on a screen has a key, such as `"taps"`, that is unique among its neighbours.

## Keeping data

Give `App` a field `dirty: bool = false`, and write two functions. `vein` sees them and calls them.

```blood
@derive(std.Json)
pub struct Kept { taps: u64 = 0 }

pub fn App.save(s: App) -> str { std.json.encode(s.kept) }
pub fn App.load(data: str) -> App { App { kept: std.json.decode<Kept>(data) ?? Kept {} } }
```

Set `s.dirty = true` in `update` after a change worth keeping. For more than a few hundred entries use a database:
`vein add sqlite`.

## Using the phone

```sh
vein plugins          # all there is
vein add location     # one of them, with its native code and permissions
```

A call goes out from `update`, and its answer comes back as a message through `App.heard`. See [device.md](device.md).

## Tests

```blood
namespace notes.app_tests

test "the button counts" {
    let p = testing.phone<notes.Msg>()
    let app = notes.App { system: p.system }
    assert p.tap(mut app, "Tap me") && p.sees("1") && app.taps == 1
}
```

`vein test` runs them in milliseconds, without a simulator. Things are found by the words VoiceOver says, and a test
can swipe, drag, hold, wait and fake the answers of the phone. See [testing.md](testing.md).

## Giving it to people

```sh
vein build            # build/mac/My Notes.app and build/web/notes/
vein build ios        # an archive for TestFlight and the App Store
vein build sim        # the iPhone app for a simulator: no Apple team, and it opens none
```

First choose a bundle identifier of your own in `app.json`. More in [platforms.md](platforms.md).

## Next

- [Components](components.md), themes and gestures. `gallery/` in the framework's folder shows all of them: `vein dev gallery`
- `vein new shop --template tabs` starts with tabs, search, a sheet and settings
- [Styling and animation](styling.md): the look and how to change it
- [Other languages](translations.md): `e.say("Save")` and one file for each
- `vein help dev`, and the same for every other command
