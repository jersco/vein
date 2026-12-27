# Vein next to Expo

What an app can do with the phone, package by package of Expo's SDK (version 58, December 2026), and how to do the same
in Vein. [device.md](device.md) shows how to call each plugin, and [platforms.md](platforms.md#what-works-where) has the
details of the Mac and the web. The calls side by side are in [Coming from Expo](coming-from-expo.md).

✓ all of it, ◐ part of it, – not there. Blank: it means nothing on that platform.

## The screen

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `keep-awake` | `application.stay_awake` | ✓ | ✓ | ✓ | ✓ | |
| `screen-orientation` | `screen.lock` | ✓ | ✓ | ◐ | | A browser holds it only in full screen. iPads and large Android screens may not listen |
| `brightness` | `screen.set_brightness` | ✓ | ✓ | – | – | Browsers cannot |
| `screen-capture` | `screen.protect`, `screen.watch_capture` | ✓ | ✓ | – | ◐ | |
| `status-bar` | `screen.status_bar` | ✓ | ✓ | – | | |
| `navigation-bar` | `screen.bottom_bar` | | ✓ | – | | |
| `system-ui` | The theme's ground colors the window and bars | ✓ | ✓ | ✓ | ✓ | |
| `safe-area-context` | `safe` in layout | ✓ | ✓ | ✓ | ✓ | |
| `splash-screen` | A launch picture, `screen.ready` | ✓ | ✓ | ✓ | | [Held](platforms.md#the-launch-screen) until the app is ready, ten seconds at most |
| `hinge` | | – | – | – | | Later: few phones fold |

## Pictures and video

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `image` | `vein.image`, `vein.picture` | ✓ | ✓ | ✓ | ✓ | |
| `imagemanipulator` | `photos.edit` | ✓ | ✓ | ✓ | ✓ | |
| `imagepicker` | `photos.pick`, of pictures, videos or both; `camera.take`, `take_video` for the camera app | ◐ | ◐ | ◐ | ◐ | Filming was not tried on an iPhone, whose simulator has no camera. `photos.cropper` is a crop screen |
| `camera` | `camera`, with `record` and `finish` for video, and flash, light and zoom | ◐ | ◐ | ◐ | ◐ | QR and bar codes are read on iPhone, Mac, Android (with the `barcodes` package, which is ML Kit) and in every browser. Recording, flash, light and zoom were not tried on an iPhone or a Mac |
| `media-library` | `library`: albums, pictures newest first, `copy`, `save` into an album, `delete`, `favorite`, `add_to`; `photos.save` adds one without looking | ◐ | ◐ | ◐ | ◐ | A browser only saves. Neither reading nor changing was tried on a Mac |
| A video compressor (`react-native-compressor`) | `compress`: an MP4 of at most so many bytes | ◐ | ◐ | ◐ | ◐ | Tried with test videos on a simulator, an emulator and in Chrome, not on a real phone or a Mac. A browser needs WebCodecs, and reads MP4 and MOV |
| `video-thumbnails` | `photos.frame` | ✓ | ✓ | ✓ | ✓ | |
| `live-photo` | `livephoto` | ✓ | | ◐ | ✓ | A browser shows one but cannot pick it |
| A document scanner (part of `camera`) | `scanner` | ✓ | ✓ | – | – | Android needs Google Play services |
| Text recognition (ML Kit, Vision) | `ocr` | ✓ | ◐ | – | ✓ | The words in a picture, with where each stands. Android has no model for Cyrillic, Greek, Arabic, Hebrew or Thai |
| `video` | `video.view`, with volume, speed, where to begin, and `video.seek` | ✓ | ◐ | ✓ | ✓ | Picture in picture on Android was tried on an emulator only |

## Sound

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `audio` | `sound` for short sounds, `recorder` to record, `player` for long listening with lock screen controls | ✓ | ✓ | ✓ | ✓ | Recording while the app is away was tried on Android's emulator, not on an iPhone |
| `speech` | `sound.speak`, `sound.voices` | ✓ | ✓ | ✓ | ✓ | |

Turning what someone says into words is `dictation` in Vein, which Expo's SDK does not have.

## Sensors

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `accelerometer`, `gyroscope`, `magnetometer` | `sensors.sense` | ✓ | ✓ | ◐ | – | Few browsers hand these out |
| `barometer` | `sensors.sense` | ✓ | ✓ | – | – | |
| `light-sensor` | `sensors.sense` | | ✓ | ◐ | | iPhones tell apps nothing about the room's light |
| `devicemotion` | `sensors.watch`, `sensors.watch_attitude` and `sensors.sense` | ✓ | ✓ | ✓ | | Phones and tablets. Safari on an iPhone asks first, after a tap. How fast it turns is `gyroscope`, above |
| `pedometer` | `sensors.watch_steps`, `sensors.steps_between` | ✓ | ◐ | – | | Android keeps no history of steps |

## Going out to other apps

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `mail-composer` | `compose.mail` | ✓ | ✓ | ◐ | ✓ | A browser opens the mail app, without files |
| `sms` | `compose.message` | ✓ | ✓ | ◐ | ✓ | The same |
| `print` | `printing` | ✓ | ✓ | ◐ | ✓ | A browser makes a PDF only of pictures |
| `sharing` | `share`, and `receive` for what other apps share into yours | ✓ | ✓ | ◐ | ◐ | The web receives only [as an installed app](device.md#what-others-share-into-the-app) in Chrome and Edge. Receiving on a real iPhone and the Mac, and from a system's share sheet into an installed web app, is not tried |
| `linking` | `application.open`, `application.can_open`, `native.Life.Opened`, and `"domains"` for your site's links | ◐ | ◐ | ◐ | ◐ | A browser only knows web, mail and telephone links |
| `intent-launcher` | Links, and `application.open_settings` | | ◐ | | | Later: any Android action |
| `webbrowser` | `web.open`, `web.sign_in`, `web.finish` | ✓ | ✓ | ✓ | ✓ | On a Mac a page of `web.open` is Safari's and `finish` leaves it |
| `webview` | `webview.page`, `webview.browser` | ✓ | ✓ | ◐ | ✓ | On the web, `webview.browser` opens other sites in a tab |
| `storereview` | `review.request` | ✓ | ◐ | | ✓ | Play shows its box only to apps installed from Play: elsewhere nothing happens |

## The device

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `device` | `device.about` | ✓ | ✓ | ◐ | ✓ | A browser does not name the phone |
| `application`, `constants` | `application.about` | ✓ | ✓ | ◐ | ✓ | It also says which store the copy came from |
| `battery` | `device.watch_battery` | ✓ | ✓ | ◐ | ✓ | |
| `network`, `netinfo` | `device.watch_network`, `device.network_address` | ◐ | ◐ | ◐ | ◐ | Later: airplane mode |
| `cellular` | `cellular.about` | ◐ | ✓ | ◐ | | iPhones no longer name the carrier. Android names the generation from version 13 |
| `localization` | `application.locale`, `application.watch_clock` | ✓ | ✓ | ◐ | ✓ | A browser does not say the currency |
| `crypto` | Blood's `std.crypto`, with `secure.seed` for randomness | ✓ | ✓ | ✓ | ✓ | |
| `haptics` | `haptics` | ✓ | ✓ | ◐ | | |
| `clipboard` | `clipboard` | ◐ | ◐ | ◐ | ◐ | Words everywhere. Pictures with `copy_picture` and `paste_picture` ran on the iPhone simulator and the Android emulator, not in a browser or on a Mac |
| `local-authentication` | `biometrics` | ✓ | ✓ | – | ✓ | |

## Data and files

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `filesystem` | `files`, `http` with `save_to`, and `transfers` for what goes on while the app is away | ✓ | ✓ | ✓ | ✓ | A browser tells `modified` only of files the app wrote with `files.write` or that were picked. Later: watching a folder |
| `document-picker` | `files.pick` | ✓ | ✓ | ✓ | ✓ | |
| `sqlite` | `sqlite.run`, `sqlite.batch` | ✓ | ✓ | ✓ | ✓ | A browser keeps the whole database after each change, so it suits megabytes, not gigabytes |
| `securestore` | `secure` | ✓ | ✓ | ◐ | ◐ | `put_locked` (Face ID, a finger) is not in a browser, and on a Mac only in an app Apple signed for it |
| `async-storage` | Saved app state, `sqlite`, `files` | ✓ | ✓ | ✓ | ✓ | |
| `blob`, `asset`, `font` | In the framework | ✓ | ✓ | ✓ | ✓ | |
| `calendar` | `calendar.add`, `agenda`, `change`, `remove`, `remind`, `reminders`, `complete` | ✓ | ◐ | – | ◐ | Android keeps no reminders an app can reach. A browser only hands out a calendar file. A repeating appointment is not changed or removed yet |
| `contacts` | `contacts.pick`, `contacts.all` | ✓ | ✓ | ◐ | ◐ | A browser only picks, and only Chrome on Android |

## Messages, background and accounts

| Expo package | In Vein | iPhone | Android | Web | Mac | What to know |
|---|---|---|---|---|---|---|
| `notifications` | `notify`, `push` | ✓ | ✓ | ◐ | ✓ | At a time, daily, weekly, monthly or every so often; no yearly one. A browser shows local ones only while the app is open |
| `background-task`, `background-fetch`, `task-manager` | `background` | ✓ | ✓ | – | ✓ | A browser has no schedule |
| `location` | `location`, `geofence`, `trip` | ◐ | ◐ | ◐ | ◐ | `location.once` and `watch` take Expo's accuracies, balanced by default, and `last` gives the place the phone remembers. `location.address_of` and `find` go from a place to its address and back. A browser cannot. Both ways answered on an iOS 27.2 simulator and an Android 15 emulator; an iPhone may [find a landmark's name elsewhere](device.md#addresses) |
| `apple-authentication` | `appleid` | ✓ | | – | ✓ | No ready-made button. On the web, sign in with `web.sign_in` |
| `auth-session` | `web.sign_in`, `secure.challenge` | ✓ | ✓ | ✓ | ✓ | |
| `app-integrity` | `attest` | ✓ | ✓ | – | ◐ | Not yet tried against Apple's or Google's service |
| `tracking-transparency` | `tracking` | ✓ | | | ◐ | Android has no such question, and its advertising id takes Google's ads library, which Vein does not bring |
| `age-range` | | – | – | | | Later: new, and few apps must |
| `updates`, `manifests` | | – | – | ✓ | – | Later: new code without the store. The web is new on every visit |
| `widgets` | `widgets`, and [widgets.md](widgets.md) | ✓ | ◐ | | – | Android: Home Screen only. A Live Activity is a notification there. Widgets, it and Quick Settings tiles ran on an Android 15 emulator. The iPhone's controls ran in Control Center on an iOS 27 simulator |
| `app-intents` | `shortcuts`, with `"actions"` in app.json | ✓ | | | ◐ | Spotlight is `search`, below. Android has no Siri, but gets the quick actions on the icon |
| `maps`, `map-view` | `maps` | ✓ | ◐ | ✓ | ✓ | Android draws OpenStreetMap's tiles: no key, no satellite pictures without a tile service of yours |
| `stripe` | `stripe`, and [stripe.md](stripe.md) | ✓ | ✓ | ✓ | ◐ | Stripe's own payment sheet; `store` sells digital goods. No real payment has been tried. On a Mac it builds and has not been run |

## Beyond Expo's SDK

Apps often want these, which Expo leaves to others.

| What | In Vein |
|---|---|
| Apple's privacy manifest | Written at every build from the plugins and `app.json` ([plugins.md](plugins.md#privacy)); no upload has been tried |
| Passkeys | `passkeys`, on iPhone, Mac, Android and the web |
| Accounts on your own server, as `@better-auth/expo` | `betterauth`, with the [server you have](betterauth.md) |
| Health data | `health`: Apple Health, and Health Connect on Android |
| In-app purchases | `store`: the App Store and Google Play. Or [`revenuecat`](revenuecat.md), with RevenueCat's own kits, paywall and Customer Center, on the web too. No real purchase has been tried |
| Home Screen quick actions | `shortcuts`, on iPhone and Android |
| PostHog (`posthog-react-native`) | [`posthog`](posthog.md): events, people, flags, errors and crashes. No session replay, surveys or autocapture |
| Events, errors and crashes to your own server | `report`: kept until the app has sent them, and no service built in. Run on an Android emulator, in headless Chrome, in an iPhone simulator and as a Mac app; on no real phone |
| The phone's language model | `ai`: Apple's on-device model, and Gemini Nano through ML Kit on the Android phones that have it, streamed or as a struct. Run on a Mac's model and in an iPhone simulator, never on a real iPhone; the Android side has never met a model. ML Kit brings Google's terms and sends Google metrics |
| Spotlight, app search | `search`: a hit opens the app at its address. On Android the launcher lists only the 11 newest, by title; seen on a Pixel emulator only. On a Mac not yet tried |
| Bluetooth Low Energy | `ble`: finding, connecting, reading, writing, notifications. Not yet run against a device: it needs a real phone |
| NFC | `nfc`: reading and writing NDEF tags. Not yet run against a tag: it needs a real phone. An iPhone also needs a paid team |

A plugin of your own is a plugin: [plugins.md](plugins.md).

## Components

Expo wraps the system's own views for these. Vein draws its own, so they need no native code.

| Expo package | In Vein |
|---|---|
| `slider`, `segmented-control`, `picker`, `date-time-picker`, `view-pager` | `vein.slider`, the segmented and menu pickers, `date_picker`, `time_picker`, `pager` |
| `checkbox` | `vein.toggle`, or `vein.check` for a row with a box to tick |
| `flash-list` | Lazy lists |
| `linear-gradient`, `mesh-gradient`, `masked-view`, `skia`, `gl-view`, `svg`, `symbols` | Drawn by the framework: gradients, clipping, shapes, paths and icons |
| `blur-view`, `glass-effect` | No view of that kind. A gradient can blur what lies behind it (`ui.Gradient.soften`), as the edge under a bar does ([compared.md](compared.md)) |
| `reanimated`, `gesture-handler`, `keyboard-controller` | Built in. Two fingers pinch and turn with `pan(.Pinch)`, and `vein.zoomable` zooms a picture |
| `router`, `screens`, `ui` | Navigation in `vein`, and `vein.addresses` for the web's address bar. A link does not open a page on a phone yet |

Expo's build tools and services (`expo`, `dev-client`, `dev-menu`, `build-properties`, `brownfield`, `fingerprint`,
`server`, `observe`) have their counterpart in the `vein` command.
