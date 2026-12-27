# Results

Medians, with the lowest and highest in brackets. How each was measured: [README.md](README.md). Every run's line is in
`raw/`, and `python3 scripts/summary.py raw/NAME.txt` gives its medians again. Numbers from different machines are not comparable.

## A change to the screen: what you meet all day

GitHub, 4 cores, AMD EPYC 9V45: one machine, one session after another, nothing else on it. An x86_64 emulator with
graphics in software, where **Vein's arm64 code is translated** and Flutter's and Expo's is not, and a headless browser
that also draws in software. No phone. From the file being saved until a screenshot shows the change; a screenshot
takes 0.12–0.19 s on the emulator and 0.03 s in the browser, so smaller differences there say little. A **changed word**
is the title. Vein as it stood after 0.2.6, unreleased.

Twenty saves after the first: the middle, and in brackets what 95 in 100 are under.

| Seconds | Vein | Flutter | Expo |
|---|---|---|---|
| Emulator, changed word | **0.56** (0.69) | 0.69 (0.85) | 0.66 (0.71) |
| Browser, changed word | 0.26 (0.30) | **0.13** (0.16) | 0.27 (0.28) |

The first save of a session, timed by itself, once each:

| Seconds | Vein | Flutter | Expo |
|---|---|---|---|
| Emulator, changed word | **0.64** | 0.70 | 0.75 |
| Browser, changed word | 0.29 | **0.27** | 0.33 |

A **changed line of logic** is what number a row shows, the same line's work in all three, and a text that has not been
compiled before at each save: Blood keeps what it has compiled by its content, so a line switched between two texts is
mostly loaded again. These rows are from a later run, on another of GitHub's machines (4 cores, Intel Xeon 8573C) that is
slower for all three: compare along a row, not with the rows above. Vein with a compile store for each target.

| Seconds | Vein | Flutter | Expo |
|---|---|---|---|
| Emulator, changed logic | 3.05 (3.28) | **0.72** (0.81) | 0.92 (0.97) |
| Browser, changed logic | 3.41 (3.50) | **0.23** (0.26) | 0.36 (0.37) |
| Emulator, the first save | 3.10 | **1.06** | **1.06** |
| Browser, the first save | 3.43 | **0.40** | **0.40** |

On that machine `vein dev` itself said 2.8 s for a new text on the emulator and 2.3 s for one it had compiled before, and
3.0 and 2.0 s in the browser. An earlier run switched between two texts and gave 1.9 s for both.

**A word is level or close; a line of logic is where Vein loses:** about four times Flutter on the emulator and fifteen
times in the browser.

Compose has no hot reload from the command line: a build, an install and a start took 6.7 s (6.5–6.8), in an older run
on another machine.

In the Vein sessions on the emulator, and only there, the emulator dropped off `adb` for a moment a few times in every
run; why is not known. Those saves were timed again.

### Where Vein's time goes

The middle of the same saves, from the lines `vein dev` prints: the logic columns from the later run (Xeon 8573C), the word
columns from the first (EPYC 9V45). The parts of "sent" on the emulator were timed in an earlier session with temporary
lines that are not in the tree.

| Step, ms | Whose | Emulator, logic | Browser, logic | Emulator, word | Browser, word |
|---|---|---|---|---|---|
| The save is noticed | Vein | 14 | 14 | 14 | 14 |
| Compile and link, with a copy of the framework (7–15) | Blood, the copy Vein | 2500 | 2822 | | |
| Sent, taken over and drawn | Vein | 284 | 115 | 61 | 13 |
| **What `vein dev` says** | | **2795** | **2952** | **74** | **26** |
| What a screenshot sees | | 3050 | 3410 | 560 | 260 |

A changed line of logic is nine tenths compiler. In the earlier session, of 127 ms on the emulator about 51 pushed the
library, 4 loaded it and 72 swapped it in, 65 of them drawing the screen. A screenshot sees the change 0.2 to 0.5 s after Vein says it is there:
that is the screenshot itself and the software graphics still working on the frame. **The biggest step that is Vein's and
not the compiler's is that frame.** A probe with the same browser and settings on another of GitHub's machines (EPYC
7763) saw one frame of 0.53–0.58 s after every change, of a word or of code, and none in 3 idle seconds, while Vein had
said "on screen" after some 30 ms for a word. What the frame costs with a graphics chip was not measured. In the browser
new code is still drawn three times in one turn (`pkg/ui/ext/web/dev.js`); the frame was hardly longer for it (0.58 s against
0.53), so putting that right would win little.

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

GitHub, 4 cores, Intel Xeon Platinum 8573C, December 2026, Vein 0.4.4. Build times 5 runs. Bytes are everything the first
load fetched, engines from a CDN included.

| | Vein | Flutter | Expo |
|---|---|---|---|
| First load, brotli | 643 KB | 2.23 MB | **273 KB** |
| First load, gzip | 801 KB | 2.95 MB | 339 KB |
| Clean release build | 30.7 s | **26.0 s** | 30.5 s |
| After one changed word | 25.0 s ¹ | 26.0 s | **2.6 s** |

¹ Vein's held a check of the whole app, which the first rebuild after a clean one did then. Without that check the same
app takes 9.9 s, against 17.0 s with it: measured on another of GitHub's machines (AMD EPYC 9V74), 5 runs each, in turns
([the lines](raw/web.txt)).

Vein and Flutter draw on a canvas; Expo makes a page of HTML elements. **Vein's download is 2.4 times Expo's.**

Vein's starters, the apps `vein new` makes, measured the same way:

| First load | `tasks`, what `vein new` makes | `blank` |
|---|---|---|
| brotli | 658 KB | 589 KB |
| gzip | 820 KB | 733 KB |

Each of the Vein numbers includes the font Inter as it is, a TTF file: 124 KB brotli, 149 KB gzip.

**A changed word costs `vein build web` more since 0.4.4**, which optimizes the app as one whole at every build for a
smaller download. `vein dev` does not. The same new app (`tasks`) built as it is and without that, on one GitHub machine
(AMD EPYC 9V45), the middle of 3 runs ([the lines](raw/web-link.txt)):

| `vein build web` | without | as it is |
|---|---|---|
| First build | 13.3 s | 12.8 s |
| After one changed word | **2.0 s** | 7.7 s |
| Its "KB to load", compressed | 987 KB | **818 KB** |

The first rebuild after a clean one used to check the whole app again, because the build wrote what the plugins declare
into the workspace after it had compiled. The times above are without that. Those measured with it in were 18.8 s and
10.3 s.

## A later visit to a web app

GitHub, 4 cores, AMD EPYC 7763, December 2026, Vein as it stood after 0.5.2, unreleased. The app `vein new` makes
(`tasks`), built with `vein build web`, over HTTP/2 at 10 Mbit/s with a 50 ms round trip; headless Chromium, which draws
in software, started anew for each visit. Seconds until the app's first frame, 5 visits each
([the lines](raw/web-visit.txt)).

| Seconds | The host reads `_headers`: Netlify, Cloudflare Pages | Ten minutes for every file: GitHub Pages | No `Cache-Control` at all |
|---|---|---|---|
| The first visit | 1.52 | 1.54 | 1.53 |
| A later one | 0.46 | 0.46 | 0.46 |
| The first after a deploy that changed one word | 1.34 | 1.34 | 1.34 |
| The one after that | 0.46 | 0.47 | 0.47 |

- **A later visit** asks for `index.html`, sent whole (1.3 KB), and after the first frame for `sw.js`. Code, pictures and
  fonts come from the copy the service worker keeps. Chrome asks for `index.html` itself too while the worker starts, so
  the first host sees two requests for it.
- **After a deploy** it asks for `index.html` and every file of the new `code-…/` folder: 20 requests, 689 KB. 616 KB of
  that is `app.wasm`, which did change. The other 72 KB did not and come again only because the folder's name did, which
  is 0.06 s on this line. After the frame the worker makes its copy, taking unchanged files from the one before.

**The page is asked for at every visit.** Until now the worker passed the browser's own request on. Told ten minutes, or
nothing, the browser then answered it without asking: the first visit after a deploy showed the old build. On those two
hosts a later visit took 0.34 and 0.32 s that way, and asking costs 0.12 to 0.14 s. On the first host it was 0.47 and
0.46 s and is 0.46 s now. Asking with `cache: 'no-cache'` made that 0.51 s, because it waits for Chrome's own request for the
page to end; and given the browser's request, neither that nor `'reload'` reaches the server from a worker Chrome has only
just started.

**At an address** (`/notes/5`), or with a `?`, the browser's own request still goes to the server, once, and the front
page is asked for beside it (1.3 KB, without cookies). Measured on another day and machine (EPYC 9V45), the app given
addresses:

| Seconds, at an address, before and after | Netlify, Cloudflare Pages | GitHub Pages | No `Cache-Control` |
|---|---|---|---|
| A later visit | 0.35, 0.35 | 0.23, 0.36 | 0.22, 0.35 |
| The first after a deploy | 1.27, 1.28 | 0.21 (the old build), 1.28 | 0.21 (the old build), 1.28 |

**Offline** is on in every built web app: none has to ask for it. On the first host:

| Seconds to the first frame | |
|---|---|
| The server cannot be reached | 0.51 (0.50 before) |
| The line takes requests and answers none | 3.25, of which 3 are the wait for the network before the kept page is shown |

Nothing is missing for the app to open. What a plugin keeps only once it is first used (`web_later`) is not there before.

**Not taken**, each measured before the change above:

- *Navigation preload*, so that the page is asked for while the service worker still starts: 0.47 and 0.44 s with it,
  0.45 and 0.44 s without (8 visits each, another machine). The worker starts in 0.01 s here. A phone starts one more
  slowly, not measured.
- *Showing the kept page at once* and asking behind it would save about 0.14 s on every later visit, and show every deploy
  one visit late.
- *Waiting less than 3 s* would save up to 2 s on a line that answers nothing, and give the old build on a slow line that
  would have answered.

The hosts were imitated by a server of ours that compresses with gzip. Not measured: a real host, a phone, Safari,
Firefox, Brotli and HTTP/3.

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

## A shape from a file

The same corners of 8 bytes as a file of `assets/` (`ui.Kept.asset`) and as base64 in a `.blood` file, decoded once at
the start: 1 MiB is 131,072 corners, 5 MiB 655,360. "None" is the same app with three corners. Random numbers, the worst
there is for compression. The middle of 5 to 8 cold starts, the first after a build left out on the Mac and the
simulator ([the lines](raw/door-file.txt)). **No real phone:** an
iPhone simulator, an Android emulator that draws in software and translates Vein's arm64 code, a headless browser that
draws in software. Read a row across, not down.

| The door's first frame, ms | none | 1 MB file | 1 MB base64 | 5 MB file | 5 MB base64 |
|---|---|---|---|---|---|
| Mac app (Apple M4 Pro) | 278 | 285 | 276 | 284 | 293 |
| iPhone simulator | 1,886 | 1,838 | 1,905 | 1,830 | 2,009 |
| Android emulator | 1,096 | 942 | 1,033 | 1,027 | 1,078 |
| Web, from this machine: the shape | 199 | 208 | 213 | 238 | 265 |
| Web, 10 Mbit/s and 40 ms: the app shows | 706 | 696 | 1,488 | 696 | 4,642 |
| Web, 10 Mbit/s and 40 ms: the shape | 706 | 1,452 | 1,489 | 4,300 | 4,644 |

| Reading the file in that frame, ms | | 1 MB | | 5 MB | |
|---|---|---|---|---|---|
| Mac | | 0.3 | | 0.8 | |
| iPhone simulator | | 2.4 | | 1.1 | |
| Android emulator | | 6.3 | | 31 | |

| What is loaded or given out, MB | none | 1 MB file | 1 MB base64 | 5 MB file | 5 MB base64 |
|---|---|---|---|---|---|
| Web, first load, compressed | 0.49 | 1.38 | 1.47 | 4.92 | 5.37 |
| APK | 1.43 | 2.25 | 2.43 | 5.53 | 6.41 |
| Mac app, zipped | 1.59 | 2.40 | 2.59 | 5.69 | 6.58 |

| Memory, MB | none | 1 MB file | 1 MB base64 | 5 MB file | 5 MB base64 |
|---|---|---|---|---|---|
| Mac | 48 | 49 | 53 | 53 | 73 |
| iPhone simulator | 27 | 27 | 28 | 32 | 41 |
| Android emulator (PSS) | 56 | 58 | 63 | 63 | 81 |
| Web, WebAssembly memory | 7.6 | 7.6 | 11.9 | 7.6 | 29.3 |

- **At these sizes an installed app starts about as fast either way.** At 1 MB the difference is less than one start
  differs from the next; at 5 MB base64 is later by 10 to 180 ms. What a file saves is download and memory, and on the
  web the wait: the app shows as soon as one without a model, and the shape follows.
- On the Android emulator the 5 MB file takes 31 ms to read, where taking the decoded bytes takes 7 ms. The APK holds it
  compressed, so it is unpacked in that frame.
- `vein build web`'s "KB to load" does not count such a file, as it does not count pictures.

## A door drawn coarser

What `ui.Door { coarser: true }` can win, taken before it was built: a door over a whole window of 1170 by 2532 pixels
whose `fs` is slow on purpose (a loop), painted straight into the window as a door is, and into a picture with 1, 0.82,
0.67 and 0.5 of the window's pixels across that is then stretched over the window. **No phone.** Milliseconds a frame:

| | straight | 1 | 0.82 | 0.67 | 0.5 |
|---|---|---|---|---|---|
| Mac, Metal (time on the graphics chip) | 51.0 | 55.2 | 39.5 | 26.8 | 17.2 |
| Mac, Chromium | 53.4 | 52.0 | 47.4 | 28.4 | 16.4 |
| GitHub, Chromium that draws in software | 59.7 | 80.6 | 61.6 | 48.2 | 37.4 |
| The same, a longer loop | 199 | 221 | 157 | 111 | 72 |

A door that does nothing costs what the stretching costs: 3.2 straight and 5.6 stretched on the Mac with Metal, 6.1 and
6.6 in Chromium there, 14 and 27 in software.

- At 0.67 a slow door on a graphics chip takes about half the time. The first step, 0.82, wins less: a fifth on Metal, a
  tenth in Chromium on the same Mac.
- Where the processor draws, stretching the whole window costs 13 to 21 ms itself, and the first step can be slower than
  none. That is why the engine judges after the second step, and takes both back where they won no tenth.

## Words in the first frames on the web

A family of your own is waited for before the first frame (`pkg/ui/ext/web/main.js`), so words are never drawn in
another font and moved afterwards. Cold starts on a GitHub machine with the link slowed by `tc netem`, files compressed
with brotli, no cache and no service worker, a window of 390 by 844. The middle of 5 starts, of 3 for the Gallery
([the lines](raw/first-words.txt)). `app` is what `vein new` makes, with Inter (124 KB compressed); the Gallery has four
families (245 KB). **No real phone and no real Safari:** headless Chromium and Playwright's WebKit, drawing in software.

| ms from the navigation | App, 10 Mbit/s, 50 ms | App, 1.5 Mbit/s, 150 ms | Gallery, 10 Mbit/s | Gallery, 1.5 Mbit/s |
|---|---|---|---|---|
| Chromium: the fonts are here | 446 | 1,734 | 612 | 2,747 |
| Chromium: the code is here | 995 | 4,711 | 2,433 | 12,814 |
| Chromium: the first frame, with its words | 1,038 | 4,754 | 2,596 | 13,007 |
| WebKit: the fonts are here | 518 | 4,415 | 1,133 | 7,652 |
| WebKit: the code is here | 1,765 | 8,181 | 4,451 | 23,510 |
| WebKit: the first frame, with its words | 1,878 | 8,287 | 4,698 | 23,680 |

- **The fonts never held the first frame back:** the code comes last. All words are in their family in that frame, and
  none changed width later.
- **The second face of a family, for digits of one width, is no second download and next to no parsing:** one request
  for each file, and one more face of Inter is read in 0.5 ms in Chromium, under 1 ms in WebKit.
- **It did cost a second drawing.** Nothing asked for it at the start, so it turned up when first drawn, and Chromium
  then had all the words drawn again: 54 calls of `fillText` where 27 do (a digit of one width is a call of its own). It
  is asked for with the others now: 27, and the first frame as before (1,035 against 1,038 ms, 4,757 against 4,754).

