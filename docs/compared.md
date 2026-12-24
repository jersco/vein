# Next to Flutter and Expo

An honest list, written December 2026. Vein is a young framework on a pre-alpha language (Blood 0.0.19).

## Ahead

| | Vein | Flutter | Expo |
|---|---|---|---|
| Widgets | Written in Blood, buttons included | Written in Swift | Written in JavaScript, built as a separate bundle |
| Native code | One Blood file and one Swift file per module | Channels, or a code generator | A Swift module |
| Native project | None. Written from `app.json` each time | In your repository | None, or written by `prebuild` |
| Tests of whole screens | In milliseconds, without a device | In a widget tester | With another library |
| Setup of permissions and entitlements | Comes with the module | By hand in Xcode | Comes with the module |
| Liquid Glass | Drawn by the framework, any part adjustable | | |
| App size | 1.7 MB for the starter app, not compressed | | |

An empty cell was not checked. **Speed has not been compared side by side.** The numbers for this framework are in
[components.md](components.md#speed).

## Behind

- **Android is young.** Apps are drawn by Blood there too, but were only run in an emulator. Google Play's bundle and
  purchases, health, home and maps are missing, and TalkBack and turning the phone were not tried. See
  [platforms.md](platforms.md#android).
- **Windows and Linux** get the web app too, not a native one. Flutter builds native apps for both. See
  [platforms.md](platforms.md).
- **On the web** screens have no addresses, and the Back button leaves the app. Expo Router does this for you.
- **Work in the background** is one scheduled run, time to finish something, and transfers. A browser does none of it
  for a closed page.
- **Push** goes through Apple, Google and the browser. There is no service of our own like Expo's to send through.
- **VoiceOver is partial.** It reads and taps everything drawn by Blood, but the rows of `reorder` cannot be moved
  with it (those of [`list`](lists.md) can).
- **Languages.** There is no translation system, and right-to-left layout is untested.
- **Wide screens.** Cards stay in a column. There are no split views or sidebars.
- **Gestures.** No pinch to zoom or rotation.
- **Lists** have no horizontal or masonry layout, and report no rows coming into view.
- **Text.** One font style per piece of text. Links inside a paragraph need separate pieces.
- **Module arguments** are not checked between Blood and Swift.
- **Community.** No packages from others, no updates over the air, no build service, and few people to ask. The framework
  is a folder on your Mac: it is not published anywhere yet, so `vein` cannot update itself.
- **Only on a Mac** with an Apple chip can apps be made. Expo and Flutter also run on Windows and Linux.
- **There is no Expo Go.** The app is built once with Xcode before hot reload starts, about 15 seconds.
- **The App Store** still goes through Xcode's window after `vein build ios`.
- **The language moves.** Each Blood release may break code, and `pkg/ui` is a changed copy that has to be merged by hand.

## Where the look still differs from SwiftUI on iOS 27

- Menus and back buttons fade in; Apple's are also blurred while they do.
- A toggle, menu or button starts about 0.07 s later, when the finger lifts.
- A sheet is slightly lighter, and the chosen tab keeps its color under an alert.
- On Android and in the browser icons are other drawings, Material Symbols or your own, because Apple's may only be used
  on its devices.

## Not tried yet

- **iPhone.** Everything was tested in the iPhone 17 Pro simulator, with iOS 26.5 and 27.2. These need a real phone or an account: Face ID,
  haptics, the camera, tilt, purchases, hot reload over Wi-Fi, and 120 frames a second.
- **Mac.** Tested on one Mac with macOS 27.2, without the parts that ask for permission: camera, location, contacts,
  notifications, Touch ID. Signing with a Developer ID and notarizing need an account.
- **Web.** Tested in Chromium, Firefox and WebKit on a Mac. Not on Windows or Linux, and not in Safari itself.
