# Vein

[![check](https://github.com/jersco/vein/actions/workflows/check.yml/badge.svg?branch=ci%2Ffirst)](https://github.com/jersco/vein/actions/workflows/check.yml)

A framework for apps written in [Blood](https://blood-lang.org): screens, gestures, widgets, the phone's own features
and one tool to make, run, test and build them. No Swift, no JavaScript, no other UI library. One app runs on iPhone and
iPad (iOS 17 or later; the oldest one we start apps on is 18.5), on Android 10 or later (the oldest one we start apps on is
11), as a Mac app, and in the browser, from where Windows and Linux can install it.

```sh
curl -fsSL https://github.com/jersco/vein/releases/latest/download/install.sh | sh
vein new ~/Code/notes        # a new app in a folder of its own
cd ~/Code/notes
vein dev                     # runs it, and changes it as you save
vein add camera              # one of 50 plugins for what the device can do
vein test                    # uses it the way a person does
vein build                   # the Mac app and the web app to give to people
```

Vein is new, and so is Blood: expect changes. [What is missing](docs/compared.md) is written down.

**[Make your first app](docs/start.md)**

| Guide | |
|---|---|
| [For agents](docs/agents.md) | See and use a running app from the command line: `vein do` |
| [Components](docs/components.md) | Every component, themes, gestures of your own, speed |
| [Styling and animation](docs/styling.md) | Restyle anything, draw parts your own way, hook into the animations |
| [Behaviour without a look](docs/behaviour.md) | Draw a control yourself and keep what it does |
| [Lists](docs/lists.md) | Swipe actions, reordering, sections, 100,000 rows, your own animations |
| [Other languages](docs/translations.md) | One file for each language, and a test that finds words that are cut |
| [Fonts and icons](docs/fonts-and-icons.md) | System and own fonts, SF Symbols, Material Symbols and free sets |
| [A link that opens your app](docs/links.md) | From `app.json` to a check that it works |
| [Using the phone](docs/device.md) | Health, camera, maps, purchases and 46 more plugins, and how to write one |
| [Widgets and Live Activities](docs/widgets.md) | |
| [Accounts with Better Auth](docs/betterauth.md) | The client for the server you have |
| [Every component](docs/api/components.md) and [every plugin](docs/api/plugins.md) | Each function and type, written from the code |
| [iPhone, Android, Mac, Windows, Linux and the web](docs/platforms.md) | Building for each, and what works where |
| [How Vein is built](docs/design/architecture.md) and [its words](GLOSSARY.md) | The parts, what each may know about, and the rules |
| [Next to Flutter and Expo](docs/compared.md) | What is better, what is missing |
| [Coming from Expo](docs/coming-from-expo.md) | Your calls beside ours |
| [Package by package of Expo](docs/native-features.md) | Each one, what to use in Vein, and on which platforms |

![The Gallery app, light and dark: controls, a list, a sheet, charts, an alert and a menu](docs/gallery.png)

## The tool

`vein` alone lists the commands, and `vein help COMMAND` explains one.

| | |
|---|---|
| `vein new NAME` | A new app, from `--template tasks`, `tabs` or `blank`. `--widget` gives it a widget |
| `vein dev [phone, sim, android, mac, web]` | Runs it with hot reload, in one place or several at once. `web --lan` shows a code that a phone can scan |
| `vein go [phone, sim]` | Puts Vein Go there and runs your project in it, without building your app |
| `vein run WHERE` | The finished app, there |
| `vein open FILE\|ADDRESS` | Hands an address, `.app`, `.apk` or `.ipa` to a simulator, a phone, Android or the Mac |
| `vein desktop` | A small Mac app for your projects and devices: start and stop `vein dev`, see several apps live side by side, drop a build on it |
| `vein devices`, `vein config` | What can run an app here (`vein devices start NAME` turns a simulator or emulator on), and what vein reads of the project. `--json` for scripts |
| `vein test`, `vein check`, `vein lint` | Tests, mistakes in the code, and what could be better in it |
| `vein build [mac, web, ios, android]` | What to give to people |
| `vein plugins`, `add`, `remove` | What there is to add, and what the app uses |
| `vein measure` | [Times every frame](docs/components.md#speed) |
| `vein doctor [--fix]` | What is missing on this Mac, and mends what it can by itself |

A command ends with 0, with 1 when it failed, with 2 when `vein` did not understand it, and with 3 when something it needs
is missing. A word it does not know gets the nearest one it does.

An app has no native project of its own. `vein` writes it from `app.json` and `package.blood`, so there is nothing to
merge when the framework changes: the next command brings the app's copy, in `.vein/`, up to date.

For your own iPhone, `vein dev phone` signs with the certificate and profile you already have. What no profile allows,
such as HealthKit or an App Group, is left out of the build and the rest stays: `vein` says what will not work and how to
get it. `--register` lets Xcode register the app with your Apple team, which does not register
[an App Group](docs/widgets.md#on-a-real-iphone).

## What is in this folder

| Path | What it is |
|---|---|
| `cli/` | The tool, in Blood. `vein` is the few lines of shell that download the compiler and compile it |
| `pkg/vein/` | The components and themes |
| `pkg/app_loop/` | What one event does, from start to end: every host and the test phone run it |
| `pkg/plugins/`, `pkg/native/` | The device's features, and how Blood talks to it |
| `pkg/widget/`, `pkg/testing/` | Widgets and Live Activities, and tests without a simulator |
| `pkg/ui`, `pkg/abi` | Blood's `ui` and `abi` packages (MIT), changed; `pkg/ui/BASE` names the release. See the end of this page |
| `templates/` | What `vein new` starts from |
| `gallery/` | Everything in use. Run it with `vein dev gallery`, and copy from it |

**What is not Blood.** Apps, components, themes, tests and the tool are. Apple's and the browsers' own features can only be
reached from their languages, so the framework has Swift, Objective-C, Metal and JavaScript for that, in `pkg/native`,
`pkg/plugins/*` and `pkg/ui/{ios,mac,web}`. You only see it when you write a plugin of your own.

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
| A component in `pkg/vein`, or the fields of `App` | 0.5 to 2.8 s |
| Swift or Objective-C: builds and opens again | 6 to 8 s |

A Mac app takes 0.5 to 1 s, a browser 0.6 to 1 s, or about 2.5 s when the fields of `App` change.

Nearly all of it is the compiler. For Android it stays in memory between saves (over 1 GB) where 4 GB is free. The first
version you see is not optimized. The optimized one replaces it when you have not saved for a second. `App.screen` and
`App.update` are separate functions so that an edit to one screen compiles little else: split your own big screens the
same way.

| You change | What happens |
|---|---|
| Layout, colors, themes, `on` | Everything stays: state, scroll position, open sheets |
| The cases of `Msg` | Your state stays, scroll positions and focus start over |
| The fields of `App` | The app starts over from what `save` wrote |
| Something that does not compile | The compiler's message shows on the phone, and the app keeps running |

Make the theme inside `draw`. A theme stored in `App` is state, so an edit to it would not show. A change to
Swift, Objective-C, widgets, `app.json` or `deps` builds and opens the app again. A shader of your own, in a folder called
`shader`, is code like any other and stays in the running app; one of the framework's builds. Release builds contain none of this. If
you have several signing teams, set `BLOOD_TEAM`.

## Working on the framework

In this folder every command works on `gallery` and the templates: `vein dev gallery`, `vein test`, `vein check`.
`vein test` also runs the framework's own tests and the tool's.
[CONTRIBUTING.md](CONTRIBUTING.md) says what a change needs, and GitHub checks each one on Linux, in a browser, for Android,
iPhone and Mac.

## What comes from Blood

`pkg/ui`, the engine, grew out of Blood's own `ui` package, and `pkg/abi` is Blood's. Much of the engine is new or
changed: lists, gestures, pictures, the iPhone's and the browser's side of it, and most of the painter.
[Its own page](pkg/ui/README.md) says what is where. Typing and the keyboard on the iPhone started from patches by mahope
in Blood issues [#513](https://github.com/anomalyco/blood/issues/513), [#514](https://github.com/anomalyco/blood/issues/514)
and [#516](https://github.com/anomalyco/blood/issues/516). The other folders in `pkg/` are not from Blood.

A newer Blood is a new compiler and standard library here. What its `ui` fixes is brought over by hand.

## License

Vein is free to use under the [MIT License](LICENSE). It builds on Blood, which has its own MIT License, and on the works
listed in [THIRD-PARTY-NOTICES.md](pkg/THIRD-PARTY-NOTICES.md).
