# Vein next to Flutter, Expo and Kotlin with Compose

One small app written four times, and what it costs to make, change, build and run it. Measured in December 2026. The
results are in [results.md](results.md), a short table is in [compared.md](../docs/compared.md).

## The app

A list of 1,000 rows, each with a picture and two lines; a tap opens a page of its own; a text field; one animation.
Each is written the way its own documentation starts, in `apps/`: [Vein](apps/vein/app.blood),
[Flutter](apps/flutter/lib/main.dart), [Expo](apps/expo/src/app/index.tsx) (Expo Router and Reanimated) and
[Compose](apps/compose/app/src/main/kotlin/com/example/cbench/Navigation.kt) (Navigation 3). They are not the same pixel
for pixel: Vein's pushed page is a card with the picture on the left, the others centre it, and Compose's template gives
its page no back arrow.

## Versions

| | |
|---|---|
| Vein | 0.4.4 for the web; 0.2.3 for the new app and the other builds; 0.2.5 with a later fix for slow frames for start and memory; the unreleased tree after 0.2.6 for scrolling and for changes to the screen. Blood 0.0.22, and 0.0.23 for the web |
| Flutter | 3.50.4 stable |
| Expo | SDK 58 (`expo` 58.1.5, React Native 0.88.2, React 19.3.0, Reanimated 4.7.1) |
| Compose | Kotlin 2.3.20, Compose BOM 2026.03.01, Android Gradle Plugin 9.0.1, Gradle 9.1.0 |
| Tools | Temurin 21.0.13.1, Android command line tools 17093898, build tools 36.0.0, Node 26.15.1 |

`create-expo-app@latest`, `flutter create` and `android create empty-activity` give what is current on the day, so a
later run gets later versions.

## How to repeat it

On a Linux x86_64 machine with KVM and `sudo` (a GitHub `ubuntu-latest` runner is one), from the folder that holds
`bench/`:

```sh
bash bench/cloud/new.sh      # a new app, cold and warm: seconds and bytes downloaded
bash bench/cloud/release.sh  # release builds, clean and second: seconds and size
bash bench/cloud/web.sh      # web builds and the bytes a browser gets
bash bench/cloud/visit.sh    # a first and a later visit to a deployed web app (needs playwright); AT=/notes/5: at an address
bash bench/cloud/r8.sh       # Compose's release APK with shrinking turned on
bash bench/cloud/run.sh      # cold start, memory and frames, on an emulator of its own
bash bench/cloud/dev.sh      # a changed word and a changed line of logic to the screen, emulator and web (needs playwright)
python3 bench/scripts/summary.py .run/out/NAME.txt   # one benchmark's lines at a time
```

The lines behind [results.md](results.md) are in `raw/`, one file for each benchmark, and the step by step measurement of
a start is in [start/](start/README.md).

Each job fetches Java, the Android tools, Node and Flutter from their makers into `~/bench`, checked against the
published checksums ([install.sh](scripts/install.sh)), with analytics off and no accounts. Vein is the checkout itself.
To remove it all, delete `~/bench`.

## What was measured

- **A new app to running.** The commands its documentation starts with. *Cold* has nothing cached and nothing the
  framework's tools fetch by themselves; *warm* is one more app after that. Bytes are counted by a proxy
  ([proxy.py](scripts/proxy.py)) that all the tools go through.
- **A change to seen.** A word (the title) or a line of logic (what number a row shows) is changed in the source file (the timed
  saves of logic each write a text that has not been compiled, so no tool can load what it made before),
  and the clock runs until the screen (or the page in a browser) shows it. Each is a session of its own: the first save
  by itself, then 20 ([devloop.js](scripts/devloop.js)). Compose has no hot reload from the command line, so its number
  is a build, an install and a start.
- **A visit to a web app.** From opening the page to the first frame the app draws, in headless Chromium, over HTTP/2
  with the line shaped by the kernel, so that the service worker waits for it too ([visit.mjs](scripts/visit.mjs)). The
  browser is started anew for each visit, as on another day: nothing is connected and no service worker runs. The
  certificate is one it trusts, because Chrome keeps no HTTP cache for one it only overlooks.
- **Release build.** Clean, with no build cache (Gradle's is turned off and Blood's compiled objects are deleted),
  then a second one after the word changed. Downloads are not timed: one build of each is made before.
- **Cold start.** `am start -W` after the app was stopped; and the time until the app's own log line says the content is
  there.
- **Memory** is the total PSS with the list open, and again after eight flicks.
- **Frames** are SurfaceFlinger's timestats over those eight flicks, four up and four down, the same for every app.
  They go in through the emulator's console, which, like a finger, does not wait for the app. `input swipe` does wait:
  it gave an app that was drawing slowly only a few places of each swipe, and the list hardly moved.

## What to distrust

- **The emulator is not a phone.** It is x86_64 with graphics in software. Only the relation between the numbers counts.
- **Vein and Flutter's arm64 builds were translated.** Vein builds for arm64 only, so on the x86_64 emulator its code is
  translated instruction by instruction. Flutter is there twice, as arm64 (translated, like Vein) and as x86_64, which
  shows what the translation costs. Expo's arm64 build does not start on that emulator (`libreactnative.so` is not
  found), so Expo is there as x86_64 only. Compose is Java bytecode either way.
- **GitHub's machines are not all the same.** Each job names its own in a `MACHINE` line. Numbers from one job can be
  compared; numbers from two jobs, only roughly.

## What you need before the first command

| | Installed beforehand | Accepted by hand |
|---|---|---|
| Vein | Vein's own source (34 MB), `unzip` | Google's SDK licence, by a flag |
| Flutter | Flutter (1.5 GB packed), JDK, Android SDK | Android SDK licences |
| Expo | Node | none for Expo Go |
| Compose | JDK, Android command line tools, platform and build tools (600 MB) | Android SDK licences |

Vein's `setup android` fetches the JDK, the SDK and the compiler itself, which is why its cold download is the largest.

## Swift and SwiftUI: not measured

Only Android and the web were measured. A comparison on iPhone would need, on a Mac with Xcode:

- the same app in SwiftUI (`NavigationStack`, `List`, `TextField`, one `withAnimation`), from Xcode's template;
- build times with `xcodebuild`, clean and after a changed word, and the size of the thinned arm64 app, for it and Vein;
- a test iPhone, because a simulator's start times, memory and frames say little: Instruments' App Launch and Animation
  Hitches templates give the start and the late frames;
- for a changed word to the screen, a build and install by script. SwiftUI's Previews are timed by hand only.
