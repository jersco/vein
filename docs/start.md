# Your first app

For iPhone and Mac apps you need a Mac with an Apple chip and Xcode 26 or later. Android and web apps can also be made on
Linux (on one with an ARM chip only web apps). Web apps need no Xcode at all: where there is no compiler that can build
for the web, as Apple's in Xcode 26 cannot, `vein` gets Zig (about 55 MB) the first time it needs one. `vein doctor` says
what is missing and how to get it. `vein doctor --fix` also mends what needs no password, no licence and no large download,
and says each thing it did.

Blood keeps what it has built for a platform in the project's `.vein/db`, a folder for each: about 140 MB each for a new
app. What `vein check` and `vein test` have worked out is there too, so that the next run takes seconds: 90 to 200 MB
each for a new app, and up to 800 MB for the tests of a large one. `vein dev` keeps its own for each app in
`.vein/live`. What `check`, `test` and `vein dev` keep is held under 2 GB in each project, what was used longest ago going
first. A folder nothing was asked of for two weeks goes by itself, and `vein doctor` says how large they are. The rest it keeps in your cache folder (`~/.cache/blood`, on a Mac too), shared by all
your projects and held to 10 GB (`BLOOD_CACHE_MAX_GB`). Deleting either only makes the next builds slower. A project
made with an older Blood also has a `.blood` folder, which nothing reads now: `vein doctor --fix` removes it.

```sh
curl -fsSL https://github.com/jersco/vein/releases/latest/download/install.sh | sh
```

This puts `vein` into `~/.vein` and that on your `PATH`, so open a new terminal once; to stay in the terminal you have,
run the `export PATH=...` line it prints. It needs no password. Installing downloads the Blood compiler (about 120 MB)
and checks it; after that a new app takes about two seconds. `vein upgrade` gets the newest version, and
`vein upgrade 0.1.0` a certain one. To remove it, delete `~/.vein` and the line that ends in `# vein` from your shell's
settings.

```sh
mkdir -p ~/Code
cd ~/Code
vein new notes "My Notes"
cd notes
vein dev
```

`vein new` starts from the `tasks` starter unless you name another with `--template`: `blank` is the small app in
[How an app works](#how-an-app-works) and the test under [Tests](#tests), and `tabs` is the one in [Next](#next).
`vein dev` opens it on your iPhone if one is connected and unlocked, else in a simulator, else in your browser, and says
which before it builds. `vein dev web` runs it for your browser, at the address it prints.

Open `app.blood`, change a text and save. The running app changes at once and keeps its state; other changes take the
compiler about a second.
While it runs, `i`, `a`, `w`, `m` and `p` open it in more places too, and every save goes to all of them. `t` runs the
tests, `l` shows what the app has said, and `?` lists the keys.

`vein run phone` and `vein dev phone` say before they build when your iPhone is locked or away. They build anyway, then
wait for it and put the app on by themselves; Ctrl+C ends the wait. `vein run phone --again` puts the last build on
without building. A script or an agent adds `--no-wait`, and `vein` ends with code 4 where it would wait.
`--no-open` puts the app on and leaves it closed, for an update nobody should be interrupted by.

When more than one page or device has the app open, the line of a save names the one that answered, such as
`Safari iPhone 390×844`, and says when one of them has not taken the newest code, and when it has.

`vein logs` shows the same from another terminal: the app's own lines, `--all` for the system's too, a word to look for,
`--follow` to go on. `vein ps` says what runs and where (`--all`: in every project), and `vein stop` ends this project's
`vein dev` from any terminal.

`vein session` says to a running `vein dev` what its keys say, for a script, an agent or a second terminal: `vein session
places` lists where it serves, `vein session open sim` adds a place, `again` builds again (`again restart` starts the
apps afresh), `settled` waits until all that is saved is on screen, and fails when it did not build, and `code` prints what Vein Go scans. Where more than one app runs, `--app NAME` says which; `--json` is for
a program.

`dbg(x)` writes `x` with its file and line, and gives `x` back. On Android, in the iPhone simulator and on a Mac the line is
in `vein logs`; on an iPhone it is in the phone's own log, which Console.app shows. **On the web it writes nothing yet:**
Blood has no way out for it there, so `vein dev` says as much when you save a call of it, and `vein dev mac` shows it.

A build of `vein dev` computes about 1.5 times as long as the released app, so judge speed with `vein measure`, which
builds the app as it is released.

## What is in the folder

| | |
|---|---|
| `app.blood` | Your app. Split it into as many files as you like, with the same `namespace` |
| `app_tests.blood` | Tests that use it the way a person does |
| `app.json` | Name, bundle identifier, permission texts, widgets |
| `icon.png` | Add it yourself: the icon, 1024 by 1024 pixels, without see-through parts. `icon-dark.png` and `icon-tinted.png` beside it are what an iPhone shows on a dark or tinted Home Screen |
| `launch.png` | Add it yourself: the picture shown while the app opens. See [the launch screen](platforms.md#the-launch-screen) |
| `assets/` | Add it yourself: pictures, fonts and sounds that go into the app. A package may bring [files of its own](plugins.md#files-of-its-own) |
| `package.blood` | The packages it uses. `vein add` and `vein remove` edit it |
| `workspace.blood` | What `vein` reads here: this app and the framework's parts |
| `README.md`, `AGENTS.md` | How to run and change it, and the same for an agent |
| `MyNotes.xcodeproj` | The Xcode project `vein xcode` opens; `vein` writes it, so do not edit it |
| `.vein/` | The framework, the Xcode project's parts and other things `vein` makes. Not yours to edit, not for git |

There is no native project to look after. `vein` writes it from `app.json` and `package.blood` each time.

A project may also hold a package with an entry of its own that is no app, say a server or a generator. `vein blood`
is the Blood compiler that Vein builds with, given your words as they are: `vein blood run tools.main`.

A `.blood` file in a folder called `shader` is a shader of your own, painted by `View.door`: see
[Shaders written once](design/door.md#shaders-written-once).

## How an app works

This is the `blank` starter (`vein new notes "My Notes" --template blank`), a little shorter than the file it writes.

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
            vein.row(mut v, e, "taps", vein.Row { title: "Taps", value: "${s.taps}" })
            vein.button(mut v, e, "tap", "Tap me", .Tapped, vein.ButtonSpec { style: .Prominent })
        }
    }
}

/// What each message does.
pub fn App.update(mut s: App, msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Tapped => s.taps += 1 }
}
```

`App` is all the state there is. `screen` draws it, and every control sends a message. `update` changes the state, and
the screen follows. Each thing on a screen has a key, such as `"taps"`, that is unique among its neighbours. That counts
for every kind of thing and for Vein's parts: a row `"week"` beside a `vein.list` `"week"` are one to the app, which then
loses drags and sends taps to the wrong one. A test fails on it, and `vein dev` says so on the screen.

## Keeping data

Give `App` two more fields, `kept: Kept = Kept {}` and `dirty: bool = false`, and write two functions. `vein` sees them
and calls them.

```blood
@derive(std.Json)
pub struct Kept { taps: u64 = 0 }

pub fn App.save(s: App) -> str { std.json.encode(s.kept) }
pub fn App.load(data: str) -> App { App { kept: std.json.decode<Kept>(data) ?? Kept {} } }
```

Set `s.dirty = true` in `update` after a change worth keeping. For more than a few hundred entries use a database:
`vein add sqlite`.

### When it is written

iPhone, iPad, Mac, Android and the web keep the same rule:

- A change is written at once when the last write is more than a second old, and else a second after it. However busy
  the app is, there is at most one write a second, and what is on disk is about a second old at most.
- It is written at once when the person leaves: the app goes to the background or another one comes in front, the page
  is hidden or closed, another window comes in front of it, and before `vein dev` puts new code in. What the app changes
  as it hears that it was left is written too.
- On the web a page can also go with no word at all, as in a crash. What a key, typed words or the end of a tap or drag
  changed is therefore copied to the page's small store until it is written: at once, or, above 600 KB of state, right
  after the next frame. That store takes about 3 MB; a larger app has only the rule above.
- It is written in one step: an app killed in the middle still has the one before.
- On the web the app waits up to four seconds for the browser to hand over what was saved. When it comes later than that,
  the app has started without it. If nothing was kept, saving goes on, with what was changed meanwhile. If something was,
  it is left as it is, and nothing is saved until the page is loaded again.
- `App.save` runs on the app's own thread, so keep it quick. The writing happens beside it.
- An app woken with nothing on screen writes before it goes back to sleep.

So a crash, a kill or an empty battery can take about the last second of an app in front. All of what `App.save` gives is
written each time: 1 MB that changes all the time is 3.6 GB an hour, which wears the phone and its battery.

Phones keep it in a file of the app's. A browser keeps it in IndexedDB, and only when that is refused in `localStorage`,
which holds about 3 MB. A state larger than that may lose its last second when a page is closed or reloaded. Where all
storage is refused the app still runs, and starts afresh the next time. Versions of
Vein before 0.2.6 kept it in `localStorage`: it is moved on the first start. An app that is put back to such a version
starts empty there.

## Using the phone

```sh
vein plugins          # all there is
vein add location     # one of them, with its native code and permissions
```

A call goes out from `update`, and its answer comes back as a message through `App.heard`. See [device.md](device.md).

## Tests

A test for the `blank` starter, in `app_tests.blood`:

```blood
namespace notes.app_tests

test "the button counts" {
    let p = testing.phone<notes.Msg>()
    let app = notes.App { system: p.system }
    assert p.tap(mut app, "Tap me") && p.sees("1") && app.taps == 1
}
```

`vein test` runs them without a simulator: the first run of an app compiles it and takes about half a minute, and a run
after that a few seconds. Things are found by the words VoiceOver says, and a test can swipe, drag, hold, wait and fake
the answers of the phone. See [testing.md](testing.md).

`vein check` and `vein test` both take an app or a package by its name or folder, as `vein check notes/share`, and a
folder of packages for all of them.

`vein lint` says what works but could be better in your own code: copies nobody needs, names nothing reads, failures that
are dropped. `--fix` mends what it can by itself, `--all` shows its advice too. What it is not to say goes into
`blood-lint.json` beside `package.blood`: `{ "allow": ["large_copy_struct"] }`.

## Giving it to people

```sh
vein build            # build/mac/My Notes.app and build/web/notes/
vein build ios        # an archive for TestFlight and the App Store
vein build sim        # the iPhone app for a simulator: no Apple team, and it opens none
```

First choose a bundle identifier of your own in `app.json`. More in [platforms.md](platforms.md).

## Next

- [Components](components.md), themes and gestures. `gallery/` in a clone of the framework's source folder shows all of them:
  run `vein dev gallery` from there (the install puts no Gallery in `~/.vein`)
- `vein new shop --template tabs` starts with tabs, search, a sheet and settings
- [Styling and animation](styling.md): the look and how to change it
- [Other languages](translations.md): `e.say("Save")` and one file for each
- `vein help dev`, and the same for every other command
