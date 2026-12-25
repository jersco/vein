# Results

Medians, with the lowest and highest in brackets. How each was measured: [README.md](README.md). Every run's line is in
`raw/`, and `python3 scripts/summary.py raw/NAME.txt` gives its medians again. Numbers from different machines are not comparable.

## A changed word to the screen: what you meet all day

GitHub, 4 cores, AMD EPYC 7763; the emulator on the same machine. 5 runs. Vein 0.2.3 compiled after every save, so its
column is a **compiled change**. Vein 0.2.6 sends a changed word or number that is drawn before it compiles
([how](../docs/design/literal-reload.md)); that is not measured here.

| Seconds | Vein 0.2.3 | Flutter | Expo | Compose |
|---|---|---|---|---|
| On the emulator | 3.8 (3.5–3.9) | **0.66** (0.61–0.68) | 0.96 (0.90–1.05) ¹ | 6.7 (6.5–6.8) ¹ |
| In a browser | 2.6 (2.6–2.9) | **0.28** (0.26–0.29) | **0.28** (0.27–0.30) ¹ | |

¹ Other jobs: Compose and Expo in the browser on an Intel Xeon 6975P, Expo on the emulator on a Xeon 8573C. Compose has no hot reload from the command line: this is a build, an install and
a start.

**Vein loses at a compiled change**, by six times to Flutter's hot reload on the emulator and four to Expo's, and by nine to both in a
browser.

## A new app

GitHub, 4 cores, Intel Xeon 8573C. 3 runs. What is built differs: Vein an optimised release APK, Flutter and Compose a
debug APK, Expo nothing (it runs in Expo Go).

| | Vein | Flutter | Compose | Expo |
|---|---|---|---|---|
| Commands | `vein new`, `vein setup android`, `vein run android` | `flutter create`, `flutter run` | `android create`, `./gradlew installDebug`, start | `create-expo-app`, `expo start` |
| Cold: downloaded | 1,451 MB | 1,520 MB | 506 MB | 232 MB, and 340 MB to the device |
| Cold: seconds | 147 (144–152) | 194 (194–195) | 158 (157–160) | 28 (27–28) |
| Warm: seconds | 37 (37–38) | 17 (17–18) | **4.9** (4.8–5.0) | 15 (15–15) |

Then installing it and showing the first screen, on a shared server's emulator under heavy load, 5 runs, cold / warm:
Vein 12 / 11 s, Flutter 13 / 14 s, Compose 7.6 / 8.0 s, Expo 38 / 23 s.

## Release builds for Android, arm64

GitHub, 4 cores, AMD EPYC 9V74, all three in turns in one job. 5 runs (Expo 3: one takes ten minutes).

| | Vein | Flutter | Expo | Compose |
|---|---|---|---|---|
| Clean: seconds | 46 (40–51) | 29 (26–32) | 395 (386–422) | 7.2 (6.9–8.2) ¹ |
| After one changed word | **3.5** (3.2–3.9) | 20 (20–21) | 26 (23–42) | 1.4 (1.3–6.5) ¹ |

¹ Compose ran in another job, on an Intel Xeon 6975P, with Gradle already running; 3 runs.

## APK size, one CPU type (arm64)

| MB | Vein | Flutter | Expo | Compose |
|---|---|---|---|---|
| Shrunk with R8 | 2.45 | 16.3 | | **1.30** |
| As the starter is | 2.45 | 16.3 | 34.6 | 8.0 |

R8 is on as Vein and Flutter come, and off in the Compose and Expo starters. Compose's APKs carry four CPU types, but
only 37 KB of native code in all. **Vein loses to a shrunk Compose app** by about two times.

## Web

GitHub, 4 cores, Intel Xeon 6975P. Build times 5 runs. Bytes are everything the first load fetched, engines from a CDN
included.

| | Vein | Flutter | Expo |
|---|---|---|---|
| First load, brotli | 620 KB | 2.23 MB | **273 KB** |
| First load, gzip | 802 KB | 2.95 MB | 339 KB |
| Clean release build | 18.9 s | 20.9 s | 23.0 s |
| After one changed word | 2.6 s | 21.2 s | **2.0 s** |

Vein and Flutter draw on a canvas; Expo makes a page of HTML elements. **Vein's download is 2.3 times Expo's.**

## Start, memory and scrolling

GitHub, 4 cores, AMD EPYC 9V74, an x86_64 emulator on the same machine with graphics in software. Release builds, 5 runs,
apps in turns, Vein as it stood after 0.2.6, unreleased. **Vein's arm64 code is translated on this emulator: read these
as a relation, never as a phone's numbers.** Flutter arm64 is translated too and is the like-for-like column.

| | Vein, translated | Flutter arm64, translated | Flutter x86_64 | Compose | Expo x86_64 |
|---|---|---|---|---|---|
| Cold start, seconds | 2.8 (2.6–5.2) | 1.9 (1.8–2.1) | 1.4 (1.3–1.5) | 1.3 (1.3–1.5) | **1.2** (1.1–1.3) |
| Memory with the list open, MB | 70 (70–73) | 159 (157–168) | 66 (63–67) | **48** (48–50) | 114 (114–115) |
| Memory after scrolling, MB | 81 (80–85) | 190 (184–195) | 77 (76–78) | **60** (57–65) | 191 (185–197) |
| Frames shown in eight flicks | 118 (87–120) | 183 (177–217) | 233 (227–238) | **383** (330–394) | 366 (357–383) |
| From one frame to the next, middle, ms | 86 (82–122) | 46 (44–46) | 44 (44–44) | **26** (25–27) | 27 (26–27) |
| The same, 9 in 10 are under, ms | 118 (114–250) | 58 (54–58) | 54 (54–54) | **38** (38–40) | 42 (42–46) |

**Vein loses the start and the scrolling.** A frame of the moving list comes every 86 ms, against 46 for Flutter
translated the same way and 26 for Compose. It was 250 ms until the plain inside of a large rectangle got a small program
of its own: the same build told to paint such rectangles whole still gives 250 on this machine. Its memory is as low as a
native Flutter build's.

### Where Vein's 86 ms go

The same five runs, with a build that also timed each event that drew. OpenGL ES, which is what Vein takes on this
emulator. These are differences of middles, so they are round figures.

| Part | ms |
|---|---|
| Blood: the finger, the app's logic, the view and its layout | 9 |
| The painter, as processor time of the app's thread | 42 |
| The painter waiting while the frame is handed over | 22 |
| Outside the app's event: the wait for the next frame, the compositor | 13 |

**The 42 ms are not all the painter's.** Painting large rectangles whole asks no more of the processor, yet that figure is
then 145 ms: this emulator counts part of the software graphics chip's work as time of the app's thread. How much cannot be
told here. Only the 9 ms are surely Blood's, and they too are translated code.

With Vulkan a frame comes every 106 ms (500 with large rectangles painted whole). **The emulator draws in software, and
no real phone has been measured:** nothing here says how Vein scrolls on one.
