# iPhone, Android, Mac, Windows, Linux and the web

The same app, without changes, runs on iPhone and iPad, on Android, as a Mac app, and in a browser. On Windows and Linux
people install the web app from the browser: it gets an icon and its own window, and opens without a connection.

| | While you work | To give to people |
|---|---|---|
| iPhone, iPad | `vein dev` | `vein build ios` |
| Android | `vein dev android` | `vein build android` |
| Mac | `vein dev mac` | `vein build mac` |
| Web, and so Windows, Linux | `vein dev web` | `vein build web` |

`dev` swaps your code in as you save, with the app's state kept, on all of them. A changed word or size in a view
shows at once, [before the compile](design/literal-reload.md); `--exact` compiles just what is written. `vein dev web --lan` also
lets phones and other computers on your network open it, and shows a code to scan.

One `vein dev` serves several places at once: `vein dev web sim mac`. A save is compiled once for each kind of machine
and goes to all of them. While it runs, `i` opens the simulator, `a` Android, `w` the web, `m` the Mac and `p` your
phone; `I`, `A` and `P` ask which one first. `r` builds again, `R` starts the app afresh, `?` lists the keys and `q`
quits.

The phones an app is for, and the oldest ones it is tried on:

| | An app runs on | The oldest we start apps on |
|---|---|---|
| iPhone, iPad | iOS 17 or later | iOS 18.5 |
| Android | Android 10 or later | Android 11 |

The oldest ones are emulators and simulators, on each change to Vein. Nothing tries iOS 17 or Android 10, so start your
app on one before you say it runs there.

On Android each change to Vein also uses the Gallery on 14 and on 17, the newest there is. In December 2026 it was used on
emulators of 12, 15, 16 and 17 too: its pages, what it keeps on the phone and a finger on it, and on 16 also as a tablet
and as a small phone with large text. Android 10 and 13 were not tried. `vein build` makes an app for ARM chips alone, and
Google's emulators of those two for Intel and AMD machines cannot run one. No real Android phone was tried.

`vein` itself runs on a Mac with an Apple chip, which can build all of these, and on Linux from 2020 or later, which can
build for Android and the web. On Linux with an ARM chip it is the web only, because Google makes no Android tools for it.
Linux needs nothing else installed: without clang 16 or later, `vein` gets a compiler of its own. A Mac needs no Xcode for a
web app: where Apple's compiler cannot build for the web, or there is none, `vein` gets the same one.

## Vein Go

`vein go sim` or `vein go phone` puts Vein Go there: an app that runs your project's Blood code, compiled and sent to it as
you save, without building your app. In a project it then serves it, with a code to scan; in a running `vein dev`, `e` shows
the code. Before it first trusts your computer it shows six digits, which have to be the ones in your terminal. It has
Vein's plugins, and refuses by name a project that brings Swift of its own. It is for an iPhone and a simulator,
and not for Android yet. What it does and does not do: [companions](design/companions.md#2-vein-go-on-a-phone).

## iPhone and iPad

`vein build ios` makes `build/ios/Notes.xcarchive` and opens it in Xcode. Choose Distribute App there to send it to
TestFlight or the App Store, which needs a paid Apple developer account. Sending it without Xcode is not built yet.

## The Mac

The same app is a Mac app: `vein dev mac` runs it in a window, and `vein build mac` makes an `.app`. The window can be
dragged to any size from 340 by 480 points up, and the Mac keeps the size and place a person gave it: an app reopens
where it was left. The size it has the first time it opens on a Mac goes in `app.json`, in points:

```json
"mac": { "window": { "width": 420, "height": 560 } }
```

vein refuses a width under 340, a height under 480 and anything that is not a whole number. `vein config` says what it
read. An app that has opened on that Mac before keeps the window it had.

With `"bar": "clear"` beside the size, the page goes up behind the title bar: there is no title, and the Mac's three
buttons stand over the app's own top row:

```json
"mac": { "window": { "width": 1440, "height": 810, "bar": "clear" } }
```

The app is told by its safe insets how much room the buttons take: `safe.top` is the strip they stand in, and 70
points at the left is theirs. The empty parts of that strip drag the window, a double click in them zooms it as on
any title bar, and the app's own keys in its top row still work. In full screen the room is given back. A wide-window
app does not lay this out itself: `vein.workbench_view` puts its top row there, after the buttons, with a rail at
the left that `cmd+b` folds away, the work in the middle, an inspector at the right and a strip at the foot, and
`vein.workbench_layout` says which of its sides stand at a window's width.

## The launch screen

While an app opens, the system shows a screen of its own, before any code of the app runs. Put `launch.png` beside
`app.json`, drawn at three times its size, and it stands in the middle. `launch-dark.png` is for dark mode. The color
behind it is `"launch"` in `app.json`: one color, or one for light and one for dark.

```json
"launch": ["#F2F2F7", "#000000"]
```

On the web a `launch.webp` beside `app.json` is shown instead when there is one, and the page preloads it with
itself. iPhone, Android and the web show it. When the app's first frame has the same picture in the same place, nobody sees where
one ends and the other begins, and the app can go on to move it.

On the web the page is never empty or plain while it loads: before any of the app's code runs, index.html itself
stands on the launch ground with the launch picture in the middle, and under it a thin bar grows with the real
share of the bytes loaded (the code, the symbols, and the launch picture). The bar's colour is `"launch_bar"` in
app.json, a colour such as `"#C4662A"`; without it vein's own red is used. When the app's first picture stands the
shell fades away softly, so the app can take over from it as it does from the system's screen. An app that draws its
own bar in the same place, for what it still has to load (`v.arrived()`), says with `"launch_share"` how many hundredths
of the way the page's bar goes: with `60` the app's own begins there, and one bar seems to run through.

An app that has to fetch something before it has anything to show can keep the screen up. `"launch_hold"` in `app.json`
is the most seconds it waits, a whole number from 1 to 10, and `screen.ready` takes it away sooner. It takes the
`screen` plugin, and vein refuses to build a held screen without it:

```json
"launch_hold": 5
```

```blood
.Heard(.Loaded(items)) => { s.items = items; screen.ready(mut cmds) }
```

On Android the system's own screen stays, since the app's window draws nothing until then. On iPhone and on the web a
cover that looks the same lies over the app. The app runs underneath and hears its events, but nobody can touch it yet.
When the time is up the screen goes, ready or not, so a call that never comes cannot leave anyone on it.

Seen with `8`, once with `screen.ready` 3 seconds after the start and once without it, on an iOS 27.2 simulator, an
Android 15 emulator and Chromium 161.

## Android

`vein setup android` gets Java, Kotlin and Google's Android SDK into vein's own folder. With `--emulator` it also makes a virtual phone, which
`vein dev android` starts by itself, without a window where there is no screen. That needs virtual machines: on Linux it
is KVM (`/dev/kvm`), which your user may first have to be let into. `vein build android` makes an
`.apk` for Android 10 or later. Kotlin only passes on what the device can do: Blood draws every pixel.

It draws with OpenGL ES. Vulkan is there to try: with `"android": { "painter": "auto" }` in app.json the app draws with
Vulkan where the phone has Vulkan 1.1 and its driver is not one known to crash or draw wrongly (among them Mali-G72,
older PowerVR, several Exynos and older MediaTek chips, and Huawei's), and with OpenGL ES otherwise. The picture is the
same. Should Vulkan crash, the next start draws with OpenGL ES and keeps to it until the app or the phone's system is
updated; should it only give up, the app goes on with OpenGL ES until its process ends. Vulkan has not yet run on a real
phone, and it does not blur under bars: they have [the fade alone](styling.md#the-edge). So does a chip older than
OpenGL ES 3.1; `adb shell setprop debug.vein.soften 1` blurs all the same and `0` never, from the app's next start, to
see or to time the difference. `VEIN_PAINTER=vulkan vein dev android` forces Vulkan on one phone until it restarts
(`opengl`, `auto` and `app` are the other words: `app` gives the choice back to app.json). The log, `adb logcat -s Blood`, says which one runs and why.

Apps look the same as on an iPhone, with Android's manners: its Back button and gesture, its font, and Material Symbols
for icons. So far it was only run in emulators. [Widgets](widgets.md#on-android) work on the Home
Screen, and a [Live Activity](widgets.md#as-an-android-notification) is a notification. `health` needs Android 14, and the permissions named in
`app.json`: [Health](device.md#health). `maps` is the web's map, from OpenStreetMap: [Maps](#maps).

Every app must be signed, and Android installs an update only over one signed with the same key. Make a key once, keep it
safe, and name it in `app.json`. Its password goes in the environment as `VEIN_KEYSTORE_PASSWORD`, not in a file.

```sh
keytool -genkeypair -keystore my.keystore -alias app -keyalg RSA -validity 10000
```

```json
"android": { "keystore": "my.keystore", "alias": "app" }
```

### For Google Play

`vein build android --bundle` makes `build/android/Notes.aab`, the file Google Play takes, signed with that key. Upload it
in Google Play Console, which needs a developer account. Every upload needs a higher `"build"` in `app.json`. Without
`"alias"` the key file's first key is used. The first bundle downloads Google's `bundletool` (33 MB) into `.toolchain/`.

## Maps

The iPhone and the Mac show Apple's maps. Android and the web draw their own from OpenStreetMap's pictures, with the
same pins, the person's place and the same messages back; there is no key or account to set up, and the SF Symbol of a
pin is left out. OpenStreetMap's servers are for light use. For a real product use a tile service of yours in `app.json`:

```json
"tiles": { "standard": "https://tiles.example.com/{z}/{x}/{y}.png", "satellite": "https://…", "credit": "© …" }
```

Without `"satellite"`, a satellite or hybrid map shows the standard one. Android names the app to the server by its
`"name"` and `"version"`, and keeps each picture for a week.

## Mac

`build/mac/Notes.app` and a `.zip` of it, for Macs with an Apple chip and macOS 14 or later. It is the iPhone app built with Mac Catalyst:
the same renderer on Metal, and Apple's own maps, video and web views.

Windows resize freely. The mouse shows what it is over, two fingers scroll, swipe rows and go back, and Escape closes
sheets, menus and alerts.

- With a Developer ID certificate on your Mac, the app is signed with it. Add `--notarize PROFILE` so that other Macs
  open it without a warning. Without a certificate it is signed for your Mac only.
- Widgets and what the app has in the share sheet are left out: sharing data with them needs a profile from Apple. Add
  them in Xcode if you sell on the App Store.
- Files, the database and saved state are in `~/Library/Application Support/<bundle identifier>`, not in your Documents.
- Secrets go to the login keychain. A build from `vein dev` keeps them in a plain file and says so in its log,
  because the keychain would ask for your password after every build.

## Web

`build/web/notes` is a folder of plain files. Put it on any host that serves https, also in a subfolder. The smallest
starter, `blank`, loads about 720 KB the first time, compressed, and the Gallery 2.6 MB, fonts included (a starter's is
140 KB of it); pictures come on top. It needs a current Chrome, Edge, Safari or Firefox with
WebGL 2.

`build/web` always holds the build to give to people. `vein run web` and `vein test --on web` compile theirs the quick
way, in a folder of their own: it works the same and is a quarter larger.

When your Blood code stops, a phone's [report](device.md#events-errors-and-crashes) names the file and line, and a
browser's only the kind of stop.

The first visit keeps a copy of the app. After that the page still comes from your server, asked for at every visit
whatever your host's headers say, so a new build is seen at once. If it has not arrived after three seconds, or the
server answers with an error, the copy opens instead: a train in a tunnel or a server that says nothing does not leave a
blank screen. The new build is fetched behind it and opens the next time. A page and everything it loads are of one
build, also in a tab that stays open while you deploy: the browser holds the build before the newest one too. A redirect
is followed, so an app that has moved, or that asks for a sign-in first, is not hidden by its old copy.

At your site's front page, with no `?` after it, that request is the copy's own: your server is not told which other
site such a visitor came from (in the browser, `document.referrer` still says), and your cookies go with it,
`SameSite=Strict` ones too, from whichever site the visitor came. At an [address](components.md#addresses), or with a
`?`, the browser's own request goes to your server, once, so a sign-in link that works only once works. Beside it the
copy asks for your front page, without cookies, and shows that where your server answers with your app's page or with an
error. So do not put words of your own into `index.html` for one address: the front page takes its place. And if your
front page itself asks for a sign-in, send the app's page with `Cache-Control: no-cache`, or an address may show the
build from before your deploy.

Only the app's own page has the three seconds: its folder and `index.html`, and with addresses any path without a dot in
its last part. Every other request takes as long as it takes. So a page that your own server makes, at such a path
beside an app with addresses, must arrive within three seconds, or the app opens in its place.

Cloudflare Workers with a script of your own and `not_found_handling` gives the app's page at an address only to a
browser's navigation. From behind the copy, Firefox's request is not one and reaches your script: where the script
answers with an error the front page is shown, and where it answers with 200 that answer is. Name your script's paths in
`run_worker_first` and Cloudflare gives the page at every other path however it is asked.

With that copy there your host may send any cache headers. A visit that has none goes by them, and nothing in the app
can change that: in a browser built into another app that keeps no copy, or after a first visit that was closed before the
copy was made. A host that sends no `Cache-Control`, or a long one, may then give the build from before your deploy. Where
that matters, have it send `Cache-Control: no-cache` for `index.html`, and for every path if the app has
[addresses](components.md#addresses). Netlify and Cloudflare Pages ask each time by themselves; GitHub Pages lets a page be
for ten minutes and cannot be told otherwise.

Blood is compiled to WebAssembly and draws with WebGL 2. Everything on the screen is also there for screen
readers, and typing goes through a real text field, so other languages' keyboards work.

- **Icons.** Apple's symbols may not be used outside its systems, and the web ships no icon set. Bring your own drawings,
  or get a set's for the names you use with `vein icons add`. See [fonts and icons](fonts-and-icons.md).
- **Fonts.** The web uses the system font of whoever visits. Fonts listed in `"fonts"` in `app.json` come along and load
  before the first frame.
- **The keyboard in Safari** goes from field to field with Tab, and reaches buttons with Option and Tab, as on any site.
- **What the app keeps** stays in IndexedDB, for the address it is served at. See
  [when it is written](start.md#when-it-is-written).
- **Other sites** answer `http` only if they allow it (CORS). Your own server can.
- **Maps** come from OpenStreetMap: see [Maps](#maps).
- **Back and addresses** are the browser's once the app says where it is, with [`vein.addresses`](components.md#addresses).
  Without that, the Back button leaves the app.
- **Search engines** see only the app's name. Use an ordinary site for pages that people should find.

`"manifest"` in `app.json` is added to the web app's manifest, for example `{ "theme_color": "#dc2626" }`.

The first web build looks for a WebAssembly linker (`wasm-ld`, Zig or Rust's). Without one it downloads Zig (54 MB) into
`.toolchain/` and checks it. A build is optimized at link time, which takes a linker no older than your clang: with an
older one, the app comes out a quarter larger, and vein says so.

## What works where

| Plugin | Mac | Web |
|---|---|---|
| `http`, `files`, `sqlite`, `clipboard`, `share`, `photos`, `sound`, `recorder`, `dictation`, `video`, `web`, `maps`, `location` | Yes | Yes. A page embeds only if its site allows it |
| `compress` | Yes | MP4 and MOV with AAC sound, where there is WebCodecs. Else `unavailable` |
| `camera` | Yes. The camera app's `take` and `take_video` were not tried | Yes. `take` and `take_video` ask for a file, which a phone's browser fills from its camera |
| `secure` | Keychain | Encrypted with a key that the browser does not give out |
| `screen` | Only hearing when the screen is recorded | Only holding it one way, in full screen or an installed app |
| `library` | Yes, without `choose`. Changing it was not tried | Downloads on `save`. The rest answers `unavailable` |
| `compose` | Yes, when Mail or Messages is set up | Opens the person's mail or messaging app. No attached files |
| `printing` | Yes | Prints. A PDF only of pictures |
| `notify` | Yes | Only while the app is open |
| `push` | Yes, on a paid Apple team | Web Push, with a key of yours |
| `background` | Yes | No. A browser runs nothing for a closed page |
| `transfers` | Yes | While the page is open |
| `geofence` | Yes | No fences |
| `trip` | Yes | While the page is open |
| `biometrics` | Touch ID | No |
| `passkeys` | Yes, with a site of yours | Yes |
| `appleid` | Yes, on a paid Apple team | No. Use `web.sign_in` with your server |
| `betterauth` | Yes | Yes. A server on another host has to allow your app's address: [the server](betterauth.md#the-server) |
| `contacts` | Yes | Picking one, in Chrome on Android. No reading |
| `calendar` | Yes. Android has no reminders | A calendar file to save. No reading |
| `sensors` | No | Tilt on phones, the other sensors in few browsers. No steps |
| `scanner` | No | No |
| `ocr` | Not tried | No |
| `nfc` | No | Chrome on Android |
| `ble` | Not tried | Chrome and Edge, where the person picks from the browser's list. No signal strength |
| `livephoto` | Yes | Shows and plays one. No picking |
| `seats` | Only under `vein dev` | No |
| `player` | Yes | Yes, with the browser's media buttons |
| `application` | Yes | No currency, install date or store |
| `device` | Yes | No network address or maker, a model only in some browsers, and the battery only in Chrome and Edge |
| `cellular` | No mobile network | Only in some browsers |
| `haptics` | No | A buzz on Android |
| `stripe` | Not tried | Yes, with Stripe's Payment Element |
| `store` | In an app from the App Store. [Practice products](device.md#selling-and-practicing-it) in a simulator | Practice products while you develop |
| [`revenuecat`](revenuecat.md), `revenuecat_ui` | Built only; needs your RevenueCat project | RevenueCat's web billing. No Customer Center |
| `health` | No | No |
| `shortcuts` | Siri and Shortcuts actions. Quick actions were not tried | No |
| `receive` | Not tried | No |
| `attest` | Not tried | No |
| `posthog` | Not tried | Yes, with no events for leaving and coming back. `.US`, `.EU` and your own server must allow your site (PostHog's do) |
| `tracking` | Not tried | No |
| `widgets`: widgets, Live Activities | Widgets | No |

What is missing answers with an `unavailable` error, never a crash, so one `Failed` case covers it. So does
`library.favorite` on Android 10, which has no favorites.

## Wide windows

`form` and `navigation` keep their cards in a [column in the middle](components.md#how-wide-a-page-is), a sheet
becomes a card in the middle, and in a window 900 points wide the tabs of a `tab_view` stand down the left. For more on
a wide screen there are `vein.split_view`, columns side by side that become screens that push where there is no room,
and `vein.sidebar_view` for a [window with a
sidebar](components.md#settings-windows). Or look at the size yourself: `if v.window().w > 900.0 { ... }`.

## Not done

- No native Windows or Linux app, only the installed web app. Blood can draw on both by itself, but not yet with the parts
  added here: gestures and the plugins.
- No app with several windows. The Mac's menu bar lists your [commands](components.md#command-palette-and-shortcuts),
  but takes nothing else of yours.
