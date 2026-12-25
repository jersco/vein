# An audit of the packages: their seams and names, and the native code under them

25 December 2026, before 0.2.5. Ours is read from `pkg/plugins`. Expo's is read from its
[SDK 58 pages](https://docs.expo.dev/versions/latest/) and the build files and manifests in
[its repository](https://github.com/expo/expo) (commit `01bd5f1a`). Community libraries are read from their README.
`contacts`, `calendar` and the shared words of [packages.md](packages.md) are decided already: this checks the code
against them. Nothing here has changed a package.

## Seams and names: change before 0.2.5

Names change once, so these first. Worth: high, medium or low.

| # | Change | Why | Worth |
|---|---|---|---|
| 1 | split `people` into `contacts` and `calendar` (decided, not done) | An app that only reads contacts declares `READ_CALENDAR`, `WRITE_CALENDAR` and three calendar sentences | high |
| 2 | split `geofence`: keep fences, move `watch` to a new package, `trip` | `watch` needs the location only while in use ([Geofence.kt:56](../../pkg/plugins/geofence/Geofence.kt), [Geofence.swift:55](../../pkg/plugins/geofence/Geofence.swift)), but the package declares `ACCESS_BACKGROUND_LOCATION`: a run or delivery app faces [Google Play's review of background location](https://support.google.com/googleplay/android-developer/answer/9799150). Cost: after a restart of the phone only an app with that permission follows again | high |
| 3 | rename `home` to `widgets` | Expo and Apple say widgets; "Home" is Apple's smart home (HomeKit) | high |
| 4 | rename `speech` to `dictation` | Expo's `speech` reads text aloud, ours listens; reading aloud is in `sound`. Leave it there: it needs no permission | high |
| 5 | rename `scanner` to `paper` | "Scanner" reads as bar codes; it scans paper. `documents` would read as picking files | medium |
| 6 | rename `review.ask` to `review.request` | Everywhere else `ask` is a permission question, answered by `Access` | medium |
| 7 | split `background`: move `download`, `upload` to `transfers` | An app that only downloads declares the `fetch` and `processing` background modes and two task ids it never uses | medium |
| 8 | merge `sound.say` into `sound.speak` | Two calls for one act; Expo has one `speak` | medium |
| 9 | rename `model` to `ai` | Expo's new package is `expo-ai`. `model` does not mislead much: your call | low |

Not renames, but seams worth closing:

- **One owner of the audio session** in `pkg/native`, not a package. `sound`, `player`, `recorder`, `speech` and
  `video` each set it themselves, which is where several native faults come from. Expo moved the same into
  [expo-media-session](https://github.com/expo/expo/tree/main/packages/expo-media-session): "the audio session, audio
  focus and Now Playing". High.
- **`motion`** declares `ACTIVITY_RECOGNITION` for an app that only reads tilt. Let the app name it, as with `health`'s
  permissions, for one that counts steps. Expo declares it for all too. Medium.

## Callers: the odd ones out

The words are the table in [packages.md](packages.md#the-same-words-everywhere).

| Rule | Odd one out | Make it |
|---|---|---|
| `here()` is answered by `Here(native.Here)` | `search`, `shortcuts` answer a `bool`; `people` two bools | `native.Here` |
| | `biometrics` has no `here`: `kind` answers "" for none | add `here`, keep `kind` for the name |
| | `location`, `speech`, `library`, `haptics` cannot say "not on this device" before a call fails or does nothing | add `here` |
| `access()` and `ask()` | `people` has neither and asks at the first read | add both to `contacts` and `calendar` |
| | `health.ask` takes the kinds, answers `Asked`, and has no `access` | keep: iOS does not tell what may be read |
| `ask` means a permission | `review.ask` | `request` |
| `finish` ends what the app started and keeps what it made | `people.finish` ticks off a reminder | `calendar.complete` |
| `unwatch` for each `watch` | `geofence.unwatch` takes no id and returns one | `unwatch(id)`, returning nothing |
| Every started thing has its own stop | `sound` has none: the app calls `native.stop` | add `sound.cancel` |
| | `background` ends a schedule with `unschedule`, a transfer with `cancel` | goes away with the split |

`compose.Here`, `motion.Here` and `screen.Here` answer one `native.Here` for each part: that is fine. `haptics`,
`review` and `clipboard.copy` answer nothing, by design.

## Every package next to Expo

"Seam" says who joins or splits better for an app that needs one half.

| Ours | Expo, or the usual community library | Seam | Verdict |
|---|---|---|---|
| `appleid` | `apple-authentication` | Same | keep |
| `application` | `application`, `localization`, `linking`, `keep-awake` | Ours joins; no permission or library comes with any part | keep |
| `attest` | `@expo/app-integrity` | Same; Google's library only for who adds it | keep |
| `background` | `background-task`, `task-manager`; transfers are in `file-system` | Expo's is right about transfers | split (#7) |
| `barcodes` | in `camera`, with `barcodeScannerEnabled` to leave it out | Ours better: the reader comes only with who adds it | keep |
| `biometrics` | `local-authentication` | Same | keep, add `here` |
| `ble` | react-native-ble-plx | Same | keep |
| `camera` | `camera`, `image-picker`'s camera, react-native-vision-camera | Same joins. Expo can leave out the microphone's sentence (`microphonePermission: false`); ours always writes it | keep |
| `cellular` | `cellular` | Ours better: only a normal permission, where Expo asks `READ_PHONE_STATE` | keep |
| `clipboard` | `clipboard` | Same. Theirs can ask "is there text?" without iOS's paste question | keep; add `has` later (low) |
| `compose` | `mail-composer`, `sms` | Ours joins; neither needs anything. Apple's classes are "compose" too | keep |
| `device` | `device`, `battery`, `network` | Ours joins; one normal permission | keep |
| `files` | `file-system`, `document-picker` | Ours joins; no permission | keep |
| `geofence` | in `location` with `task-manager` | Better than Expo's for apps without fences, wrong for `watch` | split (#2) |
| `haptics` | `haptics` | Same | keep, add `here` |
| `health` | react-native-health (Apple), react-native-health-connect | Ours better: one call for both | keep |
| `home` | `widgets` | Same: widgets and Live Activities | rename (#3) |
| `http` | `fetch` and `WebSocket` of React Native | Same | keep |
| `library` | `media-library` | Same. Expo's name is clearer; Apple says "photo library" | keep |
| `livephoto` | `live-photo` | Ours also picks one | keep |
| `location` | `location` (also fences, following, activity) | Ours better: an app asks only for what it uses | keep, add `here` |
| `maps` | `maps`, react-native-maps | Same seam; Android draws OpenStreetMap, not Google's map | keep |
| `model` | `ai` (in the repository, not in SDK 58's pages) | Same | rename (#9), low |
| `motion` | `sensors`, `pedometer` | Same join | keep; permission above |
| `nfc` | react-native-nfc-manager | Same | keep |
| `notify`, `push` | `notifications` | Ours better: Expo's links Firebase into an app with local notifications only | keep |
| `passkeys` | react-native-passkey | Same | keep |
| `people` | `contacts`, `calendar` | Expo is right | split (#1) |
| `photos` | `image-picker`, `image-manipulator`, `video-thumbnails` | Ours better: no camera permission; Expo's picker declares `CAMERA` | keep |
| `player` | `audio`, react-native-track-player | Expo has one package and switches. Ours split is right: a background service and `WAKE_LOCK` only here | keep |
| `printing` | `print` | Same | keep |
| `receive` | `sharing` (both ways) | Ours better: the share extension and app group only for who receives | keep |
| `recorder` | `audio` | Ours better: the microphone only here | keep |
| `report` | `observe` (speed numbers, to Expo's service), Sentry | Ours sends nothing by itself | keep |
| `review` | `store-review` | Same | keep, rename the call (#6) |
| `scanner` | `camera`'s `scanDocumentAsync` | Ours better: Google's library only for who scans | rename (#5) |
| `screen` | `brightness`, `screen-orientation`, `screen-capture`, `status-bar`, `navigation-bar`, `splash-screen` | Ours joins; only normal permissions. Expo's capture package also declares `READ_MEDIA_IMAGES` | keep |
| `search` | `app-intents` (Spotlight entries) | Ours splits from `shortcuts`: fine | keep |
| `secure` | `secure-store` | Theirs can lock one value behind Face ID or a finger (`requireAuthentication`): ours cannot | keep; add that (medium). `Dice` still moves to the core (decided) |
| `share` | `sharing` | Same | keep |
| `shortcuts` | expo-quick-actions, `app-intents` | Ours joins; no permission | keep |
| `sound` | `audio`, `speech` | Ours joins short sounds and reading aloud; nothing comes with either | keep (#8) |
| `speech` | expo-speech-recognition | Same | rename (#4) |
| `sqlite` | `sqlite` | Same | keep |
| `store` | expo-iap, react-native-iap, RevenueCat | Same. Theirs let the app say a purchase is used up (`finishTransaction`); ours cannot: see the native gaps | keep the name (StoreKit's); add consumables |
| `tracking` | `tracking-transparency` | Ours better: no Google ads library | keep |
| `video` | `video` | Same | keep |
| `web` | `web-browser`, `auth-session` | Same. `web.outside` and `application.open` both hand a link to the browser | keep; drop `outside` (low) |
| `webview` | react-native-webview | Same | keep |

Where a row says only "keep", the calls have the shared shape: `here`, `access`, `ask` where they mean something,
events in one `Event`, `Failed(native.Error)`.

## Expo modules we have no package for

| Expo | What an app misses | Verdict | Worth |
|---|---|---|---|
| `age-range` | Apple's and Google's age signals, which [rules such as Texas's](https://developer.apple.com/news/?id=btkirlj8) make some apps read | planned after 1.0; look again if a law reaches our users | medium |
| Google sign-in (`@react-native-google-signin`, which [Expo points to](https://docs.expo.dev/guides/google-authentication/)) | The one-tap account sheet on Android; `web.sign_in` works | missing; comes cheaply with `androidx.credentials` (see passkeys) | medium |
| `stripe` | Cards, Apple Pay, Google Pay for physical goods | missing, by plan: a company's own kit, a plugin | low |
| `captureRef` (react-native-view-shot) | A picture of a view of the app | missing; a part of the framework, not a plugin | low |
| `intent-launcher` | Opening any Android action | missing, by plan | low |
| `updates`, `manifests` | New code without the store | by plan; the web has it anyway | low |
| `hinge` | A folding phone's angle | missing, by plan | low |

Covered without a package of their own: `asset`, `async-storage`, `blob`, `crypto`, `font`, `image`, `safe-area-context`,
`system-ui` (the framework and Blood); `constants` (`application.about`); `background-fetch` (`background`).
Looks and layout (`blur-view`, `glass-effect`, gradients, `symbols`, `svg`, pickers, lists, gestures, animation) are
the framework's business, and the developer tools (`router`, `dev-client`, `build-properties`) the `vein` command's.

## After 0.2.5

Decided, and not part of the renames:

1. One owner of the audio session in `pkg/native`, the first job after them: `sound`, `player`, `recorder`, `dictation`
   and `video` ask it, and none sets the session itself.
2. A value in `secure` behind Face ID or a finger.
3. Used-up purchases in `store`: today a consumable can be bought once.
4. `clipboard.has`, which asks without iOS's paste question.
5. Signing in with Google, with Android's `credentials` library, as passkeys would.
