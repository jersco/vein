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
| App size | 1.7 MB for the starter app, not compressed | | |

An empty cell was not checked. **Speed has not been compared side by side.** The numbers for this framework are in
[components.md](components.md#speed).

## Behind

- **Smoothness on a phone is not finished.** On an iPhone 15 Pro at 120 Hz scrolling is close (0 to 1 late frames in about
  400), but changing tabs had 6 late frames in 441 and opening a chat 25 in 398. Animations that move without drawing the
  app again are being built.
- **Android is young.** Apps are drawn by Blood there too, but were only run in an emulator. Google Play's bundle and
  purchases, `home` and `maps` are missing, and TalkBack was not tried. See [platforms.md](platforms.md#android).
- **Windows and Linux** get the web app, not a native one. Flutter builds native apps for both.
- **On the web** screens have no addresses, and the Back button leaves the app. Expo Router does this for you.
- **Wide screens.** Cards stay in a column. There are no split views or sidebars.
- **Text.** No limit on the number of lines, and no cutting in the middle. Words in several styles are one paragraph with
  `sui.rich`, and links in a paragraph work with `sui.linked_text`, but not the two together.
- **Languages.** `phone.locale` says how somebody writes numbers and dates, but nothing writes them for you. There is no
  translation system, and right-to-left layout is untested.
- **Gestures.** No pinch to zoom, and no turning with two fingers.
- **Lists** have no masonry layout and report no rows coming into view. Sideways there is `sui.side_scroll`, which draws all
  that is in it.
- **Work in the background** is one scheduled run, time to finish something, and transfers. A browser does none of it
  for a closed page.
- **Push** goes through Apple, Google and the browser. There is no service of our own like Expo's to send through.
- **VoiceOver is partial.** It reads and taps everything drawn by Blood, but the rows of `reorder` cannot be moved
  with it (those of [`list`](lists.md) can), and on iPhone the app is not told which thing VoiceOver is on.
- **Module arguments** are not checked between Blood and Swift.
- **Community.** No packages from others, no updates over the air, no build service, and few people to ask. New versions
  come with `git pull`.
- **iPhone and Mac apps need a Mac** with an Apple chip, as with Flutter. Android and web apps can also be made on Linux, and
  nothing can on Windows.
- **There is no Expo Go.** The app is built once with Xcode before hot reload starts, about 15 seconds.
- **The App Store** still goes through Xcode's window after `vein build ios`.
- **The language moves.** Each Blood release may break code, and what Blood's own `ui` fixes is brought over by hand.

## Not tried yet

- **iPhone.** One phone was used, an iPhone 15 Pro: signing in, scrolling, reading Apple Health. The rest was seen in the
  simulator, with iOS 26.5 and 27.2. Purchases, push while the app is closed, passkeys, and controls on the lock screen
  still need a real phone or an account.
- **Mac.** Tested on one Mac with macOS 27.2, without the parts that ask for permission: camera, location, contacts,
  notifications, Touch ID. Signing with a Developer ID and notarizing need an account.
- **Web.** Tested in Chromium, Firefox and WebKit on a Mac. Not on Windows or Linux, and not in Safari itself.
