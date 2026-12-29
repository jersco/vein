# Next to Flutter and Expo

An honest list, written December 2026. Vein is a young framework on a pre-alpha language (Blood 0.0.26).

## Ahead

| | Vein | Flutter | Expo |
|---|---|---|---|
| Widgets | Written in Blood, buttons included | Written in Swift | Written in JavaScript, built as a separate bundle |
| Native code | One Blood file and one Swift file per module | Channels, or a code generator | A Swift module |
| Native project | None. Written from `app.json` each time | In your repository | None, or written by `prebuild` |
| Tests of whole screens | In milliseconds, without a device | In a widget tester | With another library |
| Setup of permissions and entitlements | Comes with the plugin | By hand in Xcode | Comes with the plugin |
| App size | 1.7 MB for the starter app, not compressed | | |

An empty cell was not checked.

## Measured

One small app (1,000 rows with pictures, a pushed page, a text field, an animation) written in Vein, Flutter, Expo and
Kotlin with Compose, December 2026. Medians. [bench/](../bench/README.md) has the source and the commands, and
[bench/results.md](../bench/results.md) the ranges, the versions and the machine behind each number. Vein was 0.2.3, 0.4.4
for the web, and newer than 0.2.3 for the changes to the screen and the last table. Android builds and tests ran on GitHub's Linux machines; no phone
was used. The numbers from a translated emulator (x86_64, running arm64 code) are Vein's changes to the screen on an Android
emulator and, for Vein and Flutter, the whole last table; no other number here is.

**What you meet all day**, from a save to the change on screen: the middle of twenty saves, all three on one machine,
on an Android emulator and a headless browser that draw in software. Vein is the unreleased tree after 0.2.6.

| Seconds | Vein | Flutter | Expo | Compose |
|---|---|---|---|---|
| A changed word, emulator | **0.56** | 0.69 | 0.66 | 6.7 ¹ (no hot reload: build and start) |
| A changed line of logic, emulator ⁶ | 3.1 | **0.72** | 0.92 | |
| A changed word, browser | 0.26 | **0.13** | 0.27 | |
| A changed line of logic, browser ⁶ | 3.4 | **0.23** | 0.36 | |
| A second release build, Android | **3.5** | 20 | 26 | 1.4 ¹ |
| A second release build, web ⁷ | 25 | 26 | **2.6** | |

⁶ A text at each save that had not been compiled before, in a later run on another of GitHub's machines that is slower
for all three: compare along the row, not with the other rows. ⁷ Vein 0.4.4, 5 runs, on another machine again. Since
0.4.4 `vein build web` optimizes the whole app as one at every build, for a smaller download:
[what that costs](../bench/results.md#web).

A word or number that is drawn [does not wait for the compiler](design/literal-reload.md). **Anything else does, and
there Vein is far behind:** about four times Flutter on the emulator and fifteen times in the browser.
[bench/results.md](../bench/results.md) has the spread, the first saves and where the time goes.

**The rest.** Release APKs are for one CPU type, arm64. The first line of each pair is shrunk with R8, which Vein and
Flutter do as they come; the second is what each starter does.

| | Vein | Flutter | Expo | Compose |
|---|---|---|---|---|
| APK with R8, MB | 2.45 | 16.3 | | **1.30** |
| APK as the starter is, MB | 2.45 | 16.3 | 34.6 | 8.0 |
| First web load, brotli | 643 KB | 2.23 MB | **273 KB** | |
| First web load, gzip | 801 KB | 2.95 MB | **339 KB** | |
| Clean release build, Android, seconds | 46 | 29 | 395 | **7.2** ¹ |
| Clean release build, web, seconds | 31 | **26** | 31 | |
| New app to running, nothing cached, seconds | 147 | 194 | **28** ² | 158 |

The web loads are the bench app's. A new app from `vein new` loads 658 KB with brotli and 820 KB with gzip (the
`tasks` starter, which it makes unless told otherwise), or 589 and 733 KB (`blank`). Each of Vein's numbers includes its
font, Inter: 124 KB with brotli, 149 with gzip.

**On an x86_64 emulator with graphics in software, where Vein's arm64 code is translated.** These are not a phone's
numbers; only the relation says something. Flutter is given as arm64, translated like Vein.

| | Vein | Flutter | Expo (x86_64) | Compose (not translated) |
|---|---|---|---|---|
| Cold start, seconds | 2.8 | 1.9 | **1.2** | 1.3 |
| Memory with the list open, MB | 70 | 159 | 114 | **48** |
| While the list scrolls, ms from a frame to the next | 86 | 46 | 27 | **26** |

**Vein loses the start and the scrolling there**, a frame of the moving list taking twice Flutter's time and three times
Compose's. Most of it is [the painter and its wait](../bench/results.md#where-veins-86-ms-go), not the app's code.
Vein's scrolling on an Android phone has not been measured. On an iPhone, see [Behind](#behind).

¹ On another of GitHub's machines. ² Expo runs in Expo Go and builds nothing.

SwiftUI was not measured: it needs a Mac and a test iPhone ([what it would take](../bench/README.md#swift-and-swiftui-not-measured)).

## Behind

- **Smoothness on a phone is not finished.** On an iPhone 15 Pro at 120 Hz scrolling is close (0 to 1 late frames in about
  400), but changing tabs had 6 late frames in 441 and opening a chat 25 in 398. Those were measured before an
  animation could move [without drawing the screen again](components.md#without-drawing-the-screen-again), which an app
  has to ask for.
- **No frosted panels.** Vein blurs what passes under a bar, and what lies behind a gradient of yours that asks for it,
  but a sheet, a popover or a box of yours is solid. Flutter has `BackdropFilter` and Expo has `expo-blur`. We left it
  out on purpose: a blur has to copy the screen and blur it again in every frame in which something moves behind it,
  which costs passes and memory on the GPU, and Vein has one look that does without it.
- **Android is young.** Apps are drawn by Blood there too, but were only run in an emulator. `maps` is drawn from
  OpenStreetMap rather than by Google, purchases were not tried with Google Play itself, and TalkBack was not tried.
  See [platforms.md](platforms.md#android).
- **A change to code is slow to show.** 3.1 to 3.4 s from a save to the screen, where Flutter takes 0.23 to 0.72 and
  Expo 0.36 to 0.92 on the same machine; most of it is the Blood compiler. See [Measured](#measured).
- **Windows and Linux** get the web app, not a native one. Flutter builds native apps for both.
- **Addresses** (`vein.addresses`) are one `place` for the whole app. Expo Router also has nested routes and route files.
  A link from a real site has not been tried on a phone.
- **Wide screens** are not laid out by themselves. There are split views and sidebars, which you choose; without them
  cards stay in a column in the middle.
- **Text.** Cut at the end after some lines, but not in the middle or at the start. Words in several styles are one paragraph with
  `vein.rich`, and links in a paragraph work with `vein.linked_text`, but not the two together.
- **Languages written right to left** are not laid out that way. Flutter and SwiftUI do it by themselves. How Vein
  will is [designed](design/right-to-left.md), and comes after 1.0.
- **Effects on symbols.** SwiftUI's `variableColor`, `wiggle`, `breathe` and `rotate` are not there, nor is a part of a
  symbol lit after another: the platform draws each icon as one picture. Use `.Pulse` for something that goes on,
  `vein.progress_view` for something under way, and `v.follow` to turn a box. `blurReplace` is a plain fade.
- **Lists** have no masonry layout and report no rows coming into view. Sideways there is `vein.side_scroll`, which draws all
  that is in it.
- **Work in the background** is one scheduled run, time to finish something, and transfers. A browser does none of it
  for a closed page.
- **Push** goes through Apple, Google and the browser. There is no service of our own like Expo's to send through.
- **VoiceOver is partial.** It reads and taps everything drawn by Blood, but the rows of `reorder` cannot be moved
  with it (those of [`list`](lists.md) can), and on iPhone the app is not told which thing VoiceOver is on. A Mac app
  tells its screen reader what an iPhone app does, but in a multi-line editor not where the caret is.
- **Community.** Anyone can [publish a plugin](plugins.md), but there is no list of them and few exist. No updates over
  the air, no build service, and few people to ask.
- **iPhone and Mac apps need a Mac** with an Apple chip, as with Flutter. Android and web apps can also be made on Linux, and
  nothing can on Windows.
- **There is no Expo Go.** The app is built once with Xcode before hot reload starts, about 15 seconds.
- **The stores** are not uploaded to. The App Store goes through Xcode's window after `vein build ios`, and Google Play
  takes the bundle in its console.
- **The language moves.** Each Blood release may break code, and what Blood's own `ui` fixes is brought over by hand.

## Not tried yet

- **iPhone.** One phone was used, an iPhone 15 Pro: signing in, scrolling, reading Apple Health. The rest was seen in the
  simulator, with iOS 26.5 and 27.2. Purchases, a push that wakes a closed app, passkeys, and controls on the lock screen
  still need a real phone or an account.
- **Mac.** Tested on one Mac with macOS 27.2, without the parts that ask for permission: camera, location, contacts,
  notifications, Touch ID. Signing with a Developer ID and notarizing need an account. What the app tells a screen
  reader was read from outside; VoiceOver itself has not been used with it.
- **Web.** Tested in Chromium, Firefox and WebKit on a Mac. Not on Windows or Linux, and not in Safari itself.
