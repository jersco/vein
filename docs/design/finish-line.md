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
and `add_to`; `screen.ready` with `"launch_hold"`; `motion.watch_attitude`; and `receive` with the web's share target.
Their headless tests (`library`, `motion`, `receive`, `screen`, and `cli`'s for the held launch screen and the share
target) passed that day on GitHub's Linux. No run of them on a simulator, an emulator or in a browser is written down.

Never tried on a real phone, so item 1 of [the testing](#3-then-features-stop) has to:

- **Codes (1).** Android was seen reading every kind on the emulator, from still pictures, not from a real camera. Not every way: a large Aztec held straight and a large Data Matrix at one slant were not read (docs/device.md).
  iPhone's simulator has no camera.
- **Small window (2).** Android was seen on the emulator: a playing video shrinks and plays on. Never on iPhone here.
- **Recording (3).** Android was seen on the emulator, with the screen off, the app put away and the app taken out of the
  recent apps.
  iPhone has only been compiled.
- **Review (5).** Neither store's box.
- **Photo library (4), held launch screen (6), attitude (7), sharing into the app (8).** None of these.

Left for after 1.0, because few apps ask for them ([packages.md](packages.md)): watching a folder, the age range, any
Android action, airplane mode, how far a folding phone is open and `updates` (new code without the store). `blur-view` and `glass-effect`: Vein's look has neither.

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
fixed, and this is tried:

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

1.0 is when all seven are done, no known crash is left, and someone who never saw Vein makes an app with only the docs.

## What 1.0 removes

The names that changed before 1.0 answer with the new one until then. 1.0 takes that away, since names may not change
after it:

- `cli/moved.blood`: the plugins and calls of an app that were renamed, said under the compiler's words.
- `moved` in `pkg/drive/wire/tools.blood`, and its callers: a tool asked for by an old name or in an old order.
