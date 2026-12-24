# The finish line

What Vein still gets before new features stop, and what is tested after that. The rule: **what iPhone, Android and the
web can all do is built for all three, behind one call.** Written on 24 December 2026.

✓ there, **build** to do, – the system or the browser does not allow it, or has nothing like it.

## 1. The rest of Expo's list

[native-features.md](../native-features.md) goes through every package of Expo's SDK. These are the ones where something
is missing that could be there.

| # | What | iPhone | Android | Web |
|---|---|---|---|---|
| 1 | `camera`: QR and bar codes | ✓ | **build** | **build** for Safari and Firefox. Chromium has it |
| 2 | `video`: goes on in a small window | ✓ | **build** | ✓ |
| 3 | `audio`: recording while the app is away | **build** | **build** | – |
| 4 | `media-library`: delete, mark as favorite, put into albums | **build** | **build** | – |
| 5 | `storereview`: ask inside the app | ✓ | **build** | – |
| 6 | `splash-screen`: hold it until the app is ready | **build** | **build** | **build** |
| 7 | `devicemotion`: the phone's attitude as angles | **build** | **build** | **build** |
| 8 | `sharing`: receive what other apps share | ✓ | ✓ | **build** for an installed app in Chromium |
| 9 | `filesystem`: watch a folder | **build** | **build** | – |
| 10 | `age-range`: the person's age group, where a law asks for it | **build** | **build** | – |
| 11 | `intent-launcher`: any Android action | – | **build** | – |
| 12 | `network`: airplane mode | – | **build** | – |
| 13 | `hinge`: how far a folding phone is open | – | **build** | **build** where the browser tells |

Not from that list: `updates` (new code without the store) and `stripe` (a company's own kit), before 1.0. `blur-view` and
`glass-effect`: Vein's look has neither.

## 2. What else helps

| # | What | iPhone | Android | Web |
|---|---|---|---|---|
| 14 | Text that stops after some lines with "…" | **build** | **build** | **build** |
| 15 | Files, pictures and words dropped into the app | **build** | **build** | **build** |
| 16 | The device's own language model | ✓ | **build** | **build** where the browser has one |
| 17 | The app's things in the phone's search | ✓ | **build** | – |
| 18 | Reading the words in a picture | **build** | **build** | – |
| 19 | Crash reports that name the line of Blood, without anyone's service | **build** | **build** | **build** |
| 20 | Apple's privacy file, which the App Store asks for | **build** | – | – |

Waiting for a decision: layout for Arabic and Hebrew ([right-to-left.md](right-to-left.md)). It touches every part, so it
comes before the testing or after 1.0, not between.

## 3. Then features stop

When both tables are done, that is 0.3.0. A new idea goes on a list for after 1.0. From 0.3.0 to 1.0 only faults are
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
