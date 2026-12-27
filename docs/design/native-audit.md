# An audit of the packages: their seams and names, and the native code under them

25 December 2026, before 0.2.5. Ours is read from `pkg/plugins`. Expo's is read from its
[SDK 58 pages](https://docs.expo.dev/versions/latest/) and the build files and manifests in
[its repository](https://github.com/expo/expo) (commit `01bd5f1a`). Community libraries are read from their README.
`contacts`, `calendar` and the shared words of [packages.md](packages.md) are decided already: this checks the code
against them. The native code under each package is at the end.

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
- **`sensors`** declares `ACTIVITY_RECOGNITION` for an app that only reads tilt. Let the app name it, as with `health`'s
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

`compose.Here`, `sensors.Here` and `screen.Here` answer one `native.Here` for each part: that is fine. `haptics`,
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
| `sensors` | `sensors`, `pedometer` | Same join | keep; permission above |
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

## Native code: what the platforms recommend

Checked 25 December 2026 against the code after the sound's owner went in, and each maker's own pages. `barcodes` is
not here: it is being replaced. Nothing was run on a phone for this table. Best first; paths are in `pkg/plugins`.

| Package | What one notices | Today | Use instead | Size / risk | Change |
|---|---|---|---|---|---|
| `store` Android | A consumable (coins, a tip) can be bought once. After that `buy` says Bought and charges nothing | [Store.kt:109](../../pkg/plugins/store/Store.kt) only acknowledges; [Store.kt:117](../../pkg/plugins/store/Store.kt) | [`consumeAsync`](https://developer.android.com/google/play/billing/integrate); the app says which ids are used up | medium / medium | done |
| `camera` iPhone | A photo is JPEG in a file named `.heic` | [Camera.swift:124](../../pkg/plugins/camera/Camera.swift), [Camera.swift:263](../../pkg/plugins/camera/Camera.swift) | [settings made for HEVC](https://developer.apple.com/documentation/avfoundation/capturing-still-and-live-photos): the default ones give JPEG | small / low | done |
| `camera` iPhone | Held sideways, the preview and photos should come out turned (read from the code, not run). Video and codes are turned | [Camera.swift:124](../../pkg/plugins/camera/Camera.swift), [Camera.swift:277](../../pkg/plugins/camera/Camera.swift) | [`RotationCoordinator`](https://developer.apple.com/documentation/avfoundation/avcapturedevice/rotationcoordinator) | medium / low | done |
| `store` iPhone | A purchase approved later, or made on another device, is not finished until the app first calls `store` | [Store.swift:10](../../pkg/plugins/store/Store.swift); `plugin.json` has no `early` | [listen from launch](https://developer.apple.com/documentation/storekit/transaction/updates): `"early": true` | small / low | done |
| `webview` Android | `<input type="file">` does nothing | [Webview.kt:279](../../pkg/plugins/webview/Webview.kt), no `onShowFileChooser` | [`onShowFileChooser`](https://developer.android.com/reference/android/webkit/WebChromeClient) | medium / low | done |
| `webview` Android | The app closes when the system kills the page's renderer | [Webview.kt:192](../../pkg/plugins/webview/Webview.kt), no `onRenderProcessGone` | [handle it](https://developer.android.com/develop/ui/views/layout/webapps/managing-webview), as iPhone does | small / low | done |
| `health` Android | The privacy screen Health Connect opens shows nothing of the app's policy; Play asks for it | [plugin.json:4](../../pkg/plugins/health/plugin.json) points at the app's own activity | [a screen with the policy](https://developer.android.com/health-and-fitness/health-connect/get-started) | small / low | done |
| `location` Android 10 | `here` can wait for ever indoors | [Location.kt:98](../../pkg/plugins/location/Location.kt), no time limit; GPS before network ([Location.kt:45](../../pkg/plugins/location/Location.kt)) | a limit, and network first; [fused provider](https://developer.android.com/develop/sensors-and-location/location/retrieve-current) for those who take the library | small / low | done |
| `video` Android | The screen goes dark while a video plays | [Video.kt:19](../../pkg/plugins/video/Video.kt) | [`keepScreenOn`](https://developer.android.com/develop/background-work/background-tasks/awake/screen-on) | small / low | done |
| `screen` Android 16 | On a tablet or unfolded phone `turn` is ignored while `here` says Yes | [Screen.kt:31](../../pkg/plugins/screen/Screen.kt) | [such screens ignore it](https://developer.android.com/about/versions/16/behavior-changes-16): answer `NoneHere` there | small / low | done |
| `scanner` Android | A beta library where a stable one is out | `document-scanner:16.0.0-beta1` in `plugin.json` | [16.0.0](https://developers.google.com/ml-kit/release-notes) | small / low | done |
| `location` Android | The compass points to magnetic north (iPhone: true north) and does not turn with the screen. It does both now: an Android 11 emulator said 359 without leave to know the place, 13 with it (east of true north, as where it was) and 103 with the screen turned a quarter. A 14 emulator turned with the screen too, but gave the app no place, so only magnetic north was seen there | [Location.kt:115](../../pkg/plugins/location/Location.kt) | [`GeomagneticField`, `remapCoordinateSystem`](https://developer.android.com/develop/sensors-and-location/sensors/sensors_position) | small / low | done |
| `geofence` Android | Fences stop for good, silently, after location is turned off and on | [Geofence.kt:93](../../pkg/plugins/geofence/Geofence.kt) restores only after a restart; [Geofence.kt:97](../../pkg/plugins/geofence/Geofence.kt) drops errors | [register again](https://developer.android.com/develop/sensors-and-location/location/geofencing) on `GEOFENCE_NOT_AVAILABLE` | medium / medium | done |
| `push` Android | Token calls are deprecated since Messaging 25.1.0; we ship 24.1.2 | [Push.kt:36](../../pkg/plugins/push/Push.kt), [Push.kt:118](../../pkg/plugins/push/Push.kt) | [registration by installation id](https://firebase.google.com/support/release-notes/android); app servers change too; [numbers and a proposal](#passkeys-before-android-14-push-by-installation-id) | medium / medium | not until Google names a date |
| `passkeys` Android 10-13 | `unavailable`, on phones that have passkeys | [Passkeys.kt:25](../../pkg/plugins/passkeys/Passkeys.kt); AndroidX's private keys copied by hand | [`androidx.credentials`](https://developer.android.com/identity/passkeys/create-passkeys) (Android 9+), costs size; [numbers and a proposal](#passkeys-before-android-14-push-by-installation-id) | medium / medium | done |
| `photos` Android 11-12 | The file browser opens where the photo picker is available. It opens the picker now, seen on an Android 14 emulator. The 11 and 12 images lack the system update that brings it (extension 0 or 1, it needs 2): they open the file browser as before, so the picker itself is not tried on 11 or 12 | [Photos.kt:109](../../pkg/plugins/photos/Photos.kt) | [`ACTION_PICK_IMAGES` where the SDK extension has it](https://developer.android.com/training/data-storage/shared/photo-picker) | small / low | done |
| `contacts` Android | `pick` asks to read all contacts to read one | [Contacts.kt:28](../../pkg/plugins/contacts/Contacts.kt) | [Android 17's picker](https://developer.android.com/about/versions/17/features/contact-picker); older: only what the picked address gives | medium / low | done |
| `transfers` Android 14+ | A large upload is cut off by the job time limit and starts again from zero | [Transfers.kt:147](../../pkg/plugins/transfers/Transfers.kt) | [user-initiated data transfer jobs](https://developer.android.com/develop/background-work/background-tasks/uidt) | medium / medium | done |
| `camera` Android | Preview sideways when the app is in landscape. It turns with the app now, seen both ways round on Android 12 and 14 emulators | [Camera.kt:353](../../pkg/plugins/camera/Camera.kt) scales, never turns | [turn by display rotation](https://developer.android.com/media/camera/camera2/camera-preview) | medium / low | done |
| `recorder` iPhone | A Bluetooth headset's microphone is not used (not tried with one) | [Audio.swift:108](../../pkg/native/ios/Audio.swift) | [`allowBluetoothHFP`](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/allowbluetoothhfp); it makes playback sound worse, so [headphones play and only AirPods record](audio.md#bluetooth-headphones-while-recording) | small / low | done |
| `haptics` Android | Buzzes may ignore the person's touch-feedback setting. With it off, an Android 12 and a 14 emulator now drop them | [Haptics.kt:9](../../pkg/plugins/haptics/Haptics.kt) | [`performHapticFeedback`](https://developer.android.com/develop/ui/views/haptics/haptic-feedback) for touches: each buzz is said to be a touch | small / low | done |
| `location` Android 13+ | Deprecated blocking geocoder, works today | [Location.kt:62](../../pkg/plugins/location/Location.kt) | [the listener forms](https://developer.android.com/reference/android/location/Geocoder) | small / low | done |
| `health` Android 10-13 | `unavailable`, where the Health Connect app works | [Health.kt:37](../../pkg/plugins/health/Health.kt) | [Health Connect's library](https://developer.android.com/health-and-fitness/health-connect/get-started): Kotlin and size | large / medium | leave until an app needs it |
| `biometrics` Android 10 | Passcode fallback by a deprecated call that the docs say may not combine there | [Biometrics.kt:18](../../pkg/plugins/biometrics/Biometrics.kt) | [`androidx.biometric`](https://developer.android.com/identity/sign-in/biometric-auth), costs size | small / low | leave: one old version |
| `secure` Mac, outside the store | Old keychain calls, on the way to deprecation | [Secure.swift:86](../../pkg/plugins/secure/Secure.swift) | [the data protection keychain](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) needs a signed, entitled app | medium / medium | leave: it is why they are there |

The sound faults the first reading found (music not coming back, other apps left quiet, a muted video, a call) are
fixed by [the sound's owner](audio.md). Not decided: `sound` plays a short sound with `MediaPlayer`, prepared while the
app waits ([Sound.kt:32](../../pkg/plugins/sound/Sound.kt)); `SoundPool` is Android's way for those, if a delay shows.

No deprecated call shows in an Xcode 26.3 build, because a warning needs a newer lowest version: the ones above are from
Apple's pages. `UIScreen.main` (deprecated in 26) is in [Pictures.swift:71](../../pkg/native/ios/Pictures.swift).
Android's other warnings (`defaultDisplay`, `Purchase.products`, the system-prompt check in `ai`) change nothing anyone
sees. The web code calls nothing deprecated that a search for the usual ones found, outside SQLite's own file.

## Passkeys before Android 14, push by installation id

**Push, decided 25 December 2026: stay with tokens until Google names a date or the old library stops building.** It
would change every app's server and cut off the phones whose server missed the new id. The numbers and the proposal
below stay for that day. Passkeys went in as proposed.

Release APKs of a new app, shrunk by R8, on 2026-12-25 (bytes as built, in MB of a million). Built only: none was run.

| The app | Today | With the new libraries |
|---|---|---|
| no plugin | 1.71 | |
| `passkeys` | 1.72 | 3.32 |
| `push` | 2.37 | 2.77 |
| both | not built | 3.94 |

**Passkeys on Android 10 to 13** go through `androidx.credentials` 1.6.0 and `credentials-play-services-auth`, on every
Android version, and the bundle keys copied by hand are gone. Only an app with `passkeys` pays: 1.6 MB, and 50 libraries
in `plugin.json`. A server changes nothing: the same `assetlinks.json` and `android:apk-key-hash` origin. Below 14 it
needs Google Play services 23.08 or newer, and the passkey is in Google's password manager:
[others can from 14](https://developers.google.com/identity/passkeys/supported-environments). The biometric library among
them declares two permissions, which we do not list.

Tried on emulators, with the Gallery: on Android 14 Google's sheet comes up and going back says `cancelled`. The route of
Android 10 to 13, forced on the same emulator, opens Google's screen, which refuses a site that does not name the app,
and `sign_in` says there is no passkey. The images of Android 11 to 12L carry a Play services that is too old, so `here`
says there are none. No passkey was made (no account, no such site), and no phone older than 14 was tried.

**Push by installation id** (Messaging 26.0.3, 71 libraries). Google names
[no end date](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids) for the token calls we make.

- **A server** sends the new id as `fid` or `fids`, with Firebase's Admin SDK at least Node 14.1.0, Java 9.10.0, Python
  7.5.0, Go 4.21.0 or .NET 3.6.0. For now `token` takes both, so one that stores what it is sent keeps working.
- **What breaks:** once a phone registers by its id, sends to its old token answer `UNREGISTERED` (404). A server that
  never hears the new id loses that phone.
- **Proposal:** Firebase's registering by itself (at every launch) turned off. `register` registers and answers
  `.Token`; from then the plugin does it again at each start, and `unregister` ends that. So an old token lives until the
  app is handed the new id. `.Token` says `service: "fid"`, so that a server knows which field to use. A server that
  looks for `"fcm"` has to learn the word; keeping `"fcm"` spares that, and it could not tell the two apart.
- Two libraries have to be left off the list by hand, or R8 refuses: `datastore-core-jvm`, which Gradle would drop for
  the Android one, and `javax.inject`, whose one interface `pkg/native` has already. Not tried with a Firebase project.

## Right as they are

Read and left alone, so that nobody checks again. Where a package is in the table above, only its other platforms count.

- `ai`: Foundation Models; ML Kit GenAI Prompt 1.0.0. No web.
- `appleid`: AuthenticationServices.
- `application`: UIKit, Android intents and locale data, `navigator.wakeLock`.
- `attest`: App Attest; Play Integrity 1.7.0.
- `background`: BGTaskScheduler; JobScheduler (WorkManager adds a library for the same); web Background Sync where there
  is.
- `ble`: CoreBluetooth; Android's GATT, with the old permissions up to 11; Web Bluetooth.
- `calendar`: EventKit; CalendarContract.
- `cellular`: CoreTelephony; TelephonyManager; `navigator.connection`, which tells speed, not the generation.
- `clipboard`, `compose`, `files`, `livephoto`, `receive`, `search`, `share`, `shortcuts`, `tracking`: the system's own.
- `contacts` iPhone: ContactsUI. `photos` iPhone: PhotosUI. `library`: PhotoKit and MediaStore.
- `device`: UIKit, Network, IOKit; BatteryManager, ConnectivityManager; `matchMedia`.
- `dictation`: SpeechAnalyzer from iOS 26, else SFSpeechRecognizer; SpeechRecognizer (on the device from Android 12).
- `http`: URLSession; a WebSocket client of our own on Android, which has none built in; `fetch`.
- `location` and `geofence` on an iPhone keep three calls Apple has deprecated or will: `CLGeocoder` (MapKit's answers
  lack the street, area and postcode), `headingOrientation` (its replacement starts at iOS 27, we at 17, and a simulator
  has no compass to try it on) and `CLCircularRegion` (no version named; `CLMonitor` would mean writing the fences anew).
- `maps`: MapKit; OpenStreetMap tiles by choice (no Google key), with the name, cache and credit
  [their rules](https://operations.osmfoundation.org/policies/tiles/) ask. That server promises nothing: apps with many
  users set their own.
- `sensors`: CoreMotion; SensorManager; DeviceMotion. Android has no past steps here.
- `nfc`: CoreNFC; reader mode; Web NFC.
- `notify`: UNUserNotificationCenter; AlarmManager and channels; web notifications.
- `player`: AVPlayer and Now Playing; MediaPlayer with a MediaSession service. Media3 is recommended and costs size.
- `printing`: UIPrintInteractionController; PrintManager.
- `report`: keeps to what it promises. It does not report native crashes.
- `review`: StoreKit; Play In-App Review.
- `sqlite`: SQLite of the system; SQLite's own WebAssembly build.
- `trip`: significant-change and standard location updates; a foreground service.
- `web`: ASWebAuthenticationSession and Safari; the browser by intent.
- `widgets`: WidgetKit and ActivityKit; AppWidgetProvider and RemoteViews.
