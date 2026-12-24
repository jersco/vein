# Vein

[![check](https://github.com/jersco/vein/actions/workflows/check.yml/badge.svg)](https://github.com/jersco/vein/actions/workflows/check.yml)

A framework for apps written in [Blood](https://blood-lang.org): screens, gestures, widgets, the phone's own features
and one tool to make, run, test and build them. No Swift, no JavaScript, no other UI library. One app runs on iPhone and
iPad (iOS 17 or later), on Android 10 or later, as a Mac app, and in the browser, from where Windows and Linux can install it.

```sh
git clone https://github.com/jersco/vein && cd vein
sudo ln -sf "$PWD/vein" /usr/local/bin/vein   # once, in this folder
vein new ~/Code/notes        # a new app in a folder of its own
cd ~/Code/notes
vein dev                     # runs it, and changes it as you save
vein add camera              # one of 35 modules for what the device can do
vein test                    # uses it the way a person does
vein build                   # the Mac app and the web app to give to people
```

Vein is new, and so is Blood: expect changes. [What is missing](docs/compared.md) is written down.

**[Make your first app](docs/start.md)**

| Guide | |
|---|---|
| [Components](docs/components.md) | Every component, themes, gestures of your own, speed |
| [Styling and animation](docs/styling.md) | Restyle anything, draw parts your own way, hook into the animations |
| [Lists](docs/lists.md) | Swipe actions, reordering, sections, 100,000 rows, your own animations |
| [Fonts and icons](docs/fonts-and-icons.md) | System and own fonts, SF Symbols, Material Symbols and free sets |
| [Using the phone](docs/device.md) | Health, camera, maps, purchases and 31 more modules, and how to write one |
| [Widgets and Live Activities](docs/widgets.md) | |
| [iPhone, Android, Mac, Windows, Linux and the web](docs/platforms.md) | Building for each, and what works where |
| [How Vein is built](docs/architecture.md) and [its words](GLOSSARY.md) | The parts, what each may know about, and the rules |
| [Next to Flutter and Expo](docs/compared.md) | What is better, what is missing |
| [Package by package of Expo](docs/native-features.md) | Each one, what to use in Vein, and on which platforms |

![Gallery](docs/gallery.png)

## The tool

`vein` alone lists the commands, and `vein help COMMAND` explains one.

| | |
|---|---|
| `vein new NAME` | A new app, from `--template tasks`, `tabs` or `blank`. `--widget` gives it a widget |
| `vein dev [phone, sim, android, mac, web]` | Runs it with hot reload. `web --lan` shows a code that a phone can scan |
| `vein test`, `vein check` | Tests, and mistakes in the code |
| `vein build [mac, web, ios, android]` | What to give to people |
| `vein modules`, `add`, `remove` | What the app uses |
| `vein measure` | [Times every frame](docs/components.md#speed) |
| `vein doctor` | What is missing on this Mac |

An app has no native project of its own. `vein` writes it from `app.json` and `package.blood`, so there is nothing to
merge when the framework changes: the next command brings the app's copy, in `.vein/`, up to date.

For your own iPhone, `vein dev phone` signs with the certificate and profile you already have. If that is not enough for
Health or widgets, it says so, and `--register` lets Xcode register the app with your Apple team.

## What is in this folder

| Path | What it is |
|---|---|
| `cli/` | The tool, in Blood. `vein` is the few lines of shell that download the compiler and compile it |
| `pkg/sui/` | The components and themes |
| `pkg/modules/`, `pkg/native/` | The device's features, and how Blood talks to it |
| `pkg/widget/`, `pkg/testing/` | Widgets and Live Activities, and tests without a simulator |
| `pkg/ui`, `pkg/abi` | Blood's `ui` and `abi` packages, v0.0.19 (MIT), changed. See the end of this page |
| `templates/` | What `vein new` starts from |
| `gallery/` | Everything in use. Run it with `vein dev gallery`, and copy from it |

**What is not Blood.** Apps, components, themes, tests and the tool are. Apple's and the browsers' own features can only be
reached from their languages, so the framework has Swift, Objective-C, Metal and JavaScript for that, in `pkg/native`,
`pkg/modules/*` and `pkg/ui/{ios,mac,web}`. You only see it when you write a module of your own.

## Hot reload

```sh
vein dev            # or: vein dev phone, sim, mac, web
```

This builds and opens the app, then watches your files. Save a `.blood` file and the running app changes.
The phone can be on Wi-Fi. Unlock it, and keep the app open.

From saving to seeing it, in the simulator on this Mac:

| You save | Time |
|---|---|
| A screen of the app | 0.2 to 0.5 s |
| A component in `pkg/sui`, or the fields of `App` | 0.5 to 2.8 s |
| Swift, Objective-C or shaders: builds and opens again | 6 to 8 s |

A Mac app takes 0.5 to 1 s, a browser 0.6 to 1 s, or about 2.5 s when the fields of `App` change.

Nearly all of it is the compiler, which stays in memory between saves (about 1 GB). The first version you see is not
optimized. The optimized one replaces it when you have not saved for a second. `App.screen` and `App.update` are
separate functions so that an edit to one screen compiles little else: split your own big screens the same way.

| You change | What happens |
|---|---|
| Layout, colors, themes, `on` | Everything stays: state, scroll position, open sheets |
| The cases of `Msg` | Your state stays, scroll positions and focus start over |
| The fields of `App` | The app starts over from what `save` wrote |
| Something that does not compile | The compiler's message shows on the phone, and the app keeps running |

Make the theme inside `draw`. A theme stored in `App` is state, so an edit to it would not show. A change to
Swift, shaders, widgets, `app.json` or `deps` builds and opens the app again. Release builds contain none of this. If
you have several signing teams, set `BLOOD_TEAM`.

## Working on the framework

In this folder every command works on `gallery` and the templates: `vein dev gallery`, `vein test`, `vein check`.
`vein test` also runs the framework's own tests and the tool's.
[CONTRIBUTING.md](CONTRIBUTING.md) says what a change needs, and GitHub checks each one on Linux, in a browser, for Android,
iPhone and Mac.

## Changes to Blood's `ui` package

The `package.blood` files just drop references to the removed tests. Outside `pkg/ui/ios/`, Liquid Glass changed
`gpu/abi.blood`, `gpu/encode.blood`, `mac/shaders.metal.inc`, `mac/metal_mac.m` and `mac/ui_abi.h`. In `pkg/ui/ios/`:

- Typing, deleting, selecting and keyboard handling: patches by mahope from Blood issues
  [#513](https://github.com/anomalyco/blood/issues/513), [#514](https://github.com/anomalyco/blood/issues/514)
  and [#516](https://github.com/anomalyco/blood/issues/516).
- Added here: text goes straight to `v.field`, momentum and rubber-band scrolling, tap to stop a moving list,
  dark mode and text size (`look`), and no highlight left behind after a touch.
- Drawing runs edge to edge. `look.safe` says what the status bar and home indicator cover, and `look.keyboard`
  whether the keyboard is up. `testing.blood` lets tests find controls by their words.
- The view keeps its height when the keyboard moves, and the page follows the keyboard's edge in every frame. Return
  closes the keyboard unless the field is in a container with `keeps_focus`. A finger's moves are drawn once a refresh.
- Also added: pans, holds and values that follow a finger (`gesture.blood`), lists that draw only what is on screen
  (`lazy.blood`), pictures (`pictures.blood`), UIKit views (`native_view.blood`), and glass that knows how bright it is
  behind it and melts together (`glass.blood`). The blur behind glass runs in one compute pass.

Before moving to a newer Blood, check whether these are fixed upstream. Then merge the new version
into `pkg/ui` and `pkg/abi`. The other folders in `pkg/`, and `pkg/ui/web`, are not from Blood.

## License

Vein is free to use under the [MIT License](LICENSE). It builds on Blood, which has its own MIT License, and on the works
listed in [THIRD-PARTY-NOTICES.md](pkg/THIRD-PARTY-NOTICES.md).
