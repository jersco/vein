# The finish line

What Vein still gets before new features stop, and what is tested after that. The rule: **what iPhone, Android and the
web can all do is built for all three, behind one call.** Written on 24 December 2026.

✓ there, **build** to do, – the system or the browser does not allow it, or has nothing like it.

## 1. The rest of Expo's list

[native-features.md](../native-features.md) goes through every package of Expo's SDK. These are the ones where something
is missing that could be there.

| # | What | iPhone | Android | Web |
|---|---|---|---|---|
| 1 | `camera`: QR and bar codes | ✓ | ✓ with `barcodes` | ✓ |
| 2 | `video`: goes on in a small window | ✓ | ✓ | ✓ |
| 3 | `audio`: recording while the app is away | ✓ | ✓ | – |
| 4 | `media-library`: delete, mark as favorite, put into albums | ✓ | ✓ | – |
| 5 | `storereview`: ask inside the app | ✓ | ✓ | – |
| 6 | `splash-screen`: hold it until the app is ready | ✓ | ✓ | ✓ |
| 7 | `devicemotion`: the phone's attitude as angles | ✓ | ✓ | ✓ |
| 8 | `sharing`: receive what other apps share | ✓ | ✓ | ✓ for an installed app in Chromium |

Rows 4, 6, 7 and 8 were looked for in the code on 25 December 2026, where all four are: `library.delete`, `favorite`
and `add_to`; `screen.ready` with `"launch_hold"`; `sensors.watch_attitude`; and `receive` with the web's share target.
Their headless tests (`library`, `sensors`, `receive`, `screen`, and `cli`'s for the held launch screen and the share
target) passed that day on GitHub's Linux. The same day they were run with the Gallery and, for the launch screen, a
small app that calls `screen.ready` 3 seconds after its start and one that never does, both with `"launch_hold": 8`:

| | iPhone simulator, iOS 27.2 | Android 15 (API 35) emulator | Chromium 161 |
|---|---|---|---|
| Photo library (4) | Allowed in full. A favorite has the heart; a picture put into an album the app made is counted there; a system album takes none. Deleting asks: refused, nothing changes; allowed, it is gone | Allowed in full. A favorite is marked with no question, and a kept copy makes its album. Putting a picture into it and deleting ask, and a refusal changes nothing | – |
| Held launch screen (6) | Goes at the call, and after 8 seconds without one | The same | The same, and a tap on the cover reaches nothing |
| Attitude (7) | The simulator has no sensors, and the Gallery shows no Sensors section | "Pitch, roll, yaw" follows the emulator's sensors: a 30° tilt either way reads as 30° of pitch or of roll | Follows the orientation set from the developer tools. Without the permission, the row says why |
| Sharing into the app (8) | A link from Safari's share sheet; a photo from Photos, with the app closed | A link through the share sheet, sent by `adb`, with the app closed; words with it open; a picture with it away | The service worker, handed what a share posts: a link, a link given as text, words, a file. Not an installed app chosen in a system's share sheet |

Never tried on a real phone, so item 1 of [the testing](#3-then-features-stop) has to
([real-phones.md](real-phones.md) has the steps):

- **Codes (1).** Android was seen reading every kind on the emulator, from still pictures, not from a real camera. Not every way: a large Aztec held straight and a large Data Matrix at one slant were not read (docs/device.md).
  iPhone's simulator has no camera.
- **Small window (2).** Android was seen on the emulator: a playing video shrinks and plays on. On an iOS 27.2 simulator
  a video with `background: true` played on with the app away, in no window: the simulator has no picture in picture.
- **Recording (3).** Android was seen on the emulator, with the screen off, the app put away and the app taken out of the
  recent apps. On an iPhone simulator it went on with the app left.
- **Review (5).** On the iOS 27.2 simulator Apple's box came up. On the Android emulator nothing did: the app was not
  installed from Google Play. Google's box has not been seen.
- **Photo library (4), held launch screen (6), attitude (7), sharing into the app (8).** Simulator, emulator and browser
  only, as above.

Left for after 1.0, because few apps ask for them ([packages.md](packages.md)): watching a folder, the age range, any
Android action, airplane mode, how far a folding phone is open and `updates` (new code without the store). `blur-view` and `glass-effect`: Vein's look has neither.

Known and left for after 0.4.2: a test phone counts the system font's letters as Apple's also where Android draws Roboto,
which is about 7% narrower, and has no widths of the fonts of Windows or Linux.

## 2. What else helps

| # | What | iPhone | Android | Web |
|---|---|---|---|---|
| 14 | Text that stops after some lines with "…" | ✓ | ✓ | ✓ |
| 15 | Files, pictures and words dropped into the app | ✓ | ✓ | ✓ |
| 16 | The device's own language model | ✓ | ✓ (never run on a phone that has one) | – |
| 17 | The app's things in the phone's search | ✓ | ✓ | – |
| 18 | Reading the words in a picture | ✓ | ✓ | – |
| 19 | Crash reports that name the line of Blood, without anyone's service | ✓ | ✓ | ◐ the kind of stop; its line waits for Blood |
| 20 | Apple's privacy file, which the App Store asks for | ✓ | – | – |

The browser's own model (16) was dropped on 25 December 2026 as not needed now.

Looked for in the code on 25 December 2026, for the rows that said **build**:

- **Crash reports (19).** There on a phone: `report` sends a Blood stop with its file and line, without anyone's service.
  The file and line were seen in an iPhone simulator and a Mac app (Release builds, 24 December) and on an Android 14
  emulator (a release APK, 25 December; `scripts/test/android-crash-test.sh`, in CI). On the web it waits for Blood: a
  web build holds no lines ([building-on-blood.md](building-on-blood.md#where-a-browser-stopped)).

## What most apps need

These come before what is left above. [packages.md](packages.md) says what each is: forms, and errors and events in one
place. The packages are also put in order there, because names and calls may not change after 1.0.

Four kits of companies came on 25 December 2026, asked for by name: [Stripe](../stripe.md), [RevenueCat](../revenuecat.md),
[PostHog](../posthog.md) and [Better Auth](../betterauth.md). None has been tried with a real account yet: no payment, no
purchase, no sign-in with Apple or Google.

After 1.0: layout for Arabic and Hebrew ([right-to-left.md](right-to-left.md)). It touches every part. Decided on
24 December 2026.

## 3. Then features stop

When all of this is done, that is 0.3.0. A new idea goes on a list for after 1.0. From 0.3.0 to 1.0 only faults are
fixed, with one exception, and this is tried:

1. **Every feature on an iPhone, an Android phone and in a browser**, from the Gallery. One that never ran on a real phone
   says so in the docs.
2. **Old and new systems**: the oldest iPhone system we build for and the newest, Android 10 to 16, and Chrome, Safari,
   Firefox and Edge.
3. **Sizes**: the smallest iPhone, the largest, an iPad, a small and a large Android phone, on their sides, with large text.
4. **Screen readers**: VoiceOver and TalkBack through every page of the Gallery.
5. **Speed**: no late frames while scrolling on a 120 Hz phone, start time, and battery, next to Flutter and Expo.
6. **Bad days**: no network, no permission, a full disk, a call in the middle, the app put away and killed, an update over
   an old version.
7. **A real app** on all three, used for a week.

The exception, decided on 25 December 2026: **what a real app shows to be missing is built**, as a general part or
plugin. Two whole apps are being made to find it. The first list, from comparing a large SwiftUI app with what Vein has:
reading and driving a web page from Blood, writing to Health and hearing from it while the app is closed, a screen of the
app's own in the share sheet, smaller videos, a control that opens the app, and named actions for a screen reader. Several
windows are looked at on paper first.

1.0 is when all seven are done, no known crash is left, and someone who never saw Vein makes an app with only the docs.

## What 1.0 removes

The names that changed before 1.0 answer with the new one until then. 1.0 takes that away, since names may not change
after it:

- `cli/moved.blood`: the plugins and calls of an app that were renamed, said under the compiler's words.
- `moved` in `pkg/drive/wire/tools.blood`, and its callers: a tool asked for by an old name or in an old order.
