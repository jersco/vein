# Next to Flutter and Expo

An honest list, written December 2026. Vein is a young framework on a pre-alpha language (Blood 0.0.22).

## Ahead

| | Vein | Flutter | Expo |
|---|---|---|---|
| Widgets | Written in Blood, buttons included | Written in Swift | Written in JavaScript, built as a separate bundle |
| Native code | One Blood file and one Swift file per module | Channels, or a code generator | A Swift module |
| Native project | None. Written from `app.json` each time | In your repository | None, or written by `prebuild` |
| Tests of whole screens | In milliseconds, without a device | In a widget tester | With another library |
| Setup of permissions and entitlements | Comes with the plugin | By hand in Xcode | Comes with the plugin |
| App size | 1.7 MB for the starter app, not compressed | | |

An empty cell was not checked. **Speed has not been compared side by side.** The numbers for this framework are in
[components.md](components.md#speed).

## Behind

- **Smoothness on a phone is not finished.** On an iPhone 15 Pro at 120 Hz scrolling is close (0 to 1 late frames in about
  400), but changing tabs had 6 late frames in 441 and opening a chat 25 in 398. Those were measured before an
  animation could move [without drawing the screen again](components.md#without-drawing-the-screen-again), which an app
  has to ask for.
- **No blur of what is behind.** Vein cannot blur what lies under a bar, a sheet or a box of yours: bars fade into the
  page's color and panels are solid. Flutter has `BackdropFilter` and Expo has `expo-blur`. We took it out on purpose: a
  blur has to copy the screen and blur it again in every frame in which something moves behind it, which costs passes
  and memory on the GPU, and Vein has one look that does without it.
- **Android is young.** Apps are drawn by Blood there too, but were only run in an emulator. `maps` is drawn from
  OpenStreetMap rather than by Google, purchases were not tried with Google Play itself, and TalkBack was not tried.
  See [platforms.md](platforms.md#android).
- **Windows and Linux** get the web app, not a native one. Flutter builds native apps for both.
- **Addresses** (`vein.addresses`) are one `place` for the whole app. Expo Router also has nested routes and route files.
  A link from a real site has not been tried on a phone.
- **Wide screens** are not laid out by themselves. There are split views and sidebars, which you choose; without them
  cards stay in a column in the middle.
- **Text.** Cut at the end after some lines, but not in the middle or at the start. Words in several styles are one paragraph with
  `vein.rich`, and links in a paragraph work with `vein.linked_text`, but not the two together.
- **Languages written right to left** are not laid out that way. Flutter and SwiftUI do it by themselves. How Vein
  will is [designed](design/right-to-left.md), and comes after 1.0.
- **Effects on symbols.** SwiftUI's `variableColor`, `wiggle`, `breathe` and `rotate` are not there, nor is a part of a
  symbol lit after another: the platform draws each icon as one picture. Use `.Pulse` for something that goes on,
  `vein.progress_view` for something under way, and `v.follow` to turn a box. `blurReplace` is a plain fade.
- **Lists** have no masonry layout and report no rows coming into view. Sideways there is `vein.side_scroll`, which draws all
  that is in it.
- **Work in the background** is one scheduled run, time to finish something, and transfers. A browser does none of it
  for a closed page.
- **Push** goes through Apple, Google and the browser. There is no service of our own like Expo's to send through.
- **VoiceOver is partial.** It reads and taps everything drawn by Blood, but the rows of `reorder` cannot be moved
  with it (those of [`list`](lists.md) can), and on iPhone the app is not told which thing VoiceOver is on.
- **Community.** Anyone can [publish a plugin](plugins.md), but there is no list of them and few exist. No updates over
  the air, no build service, and few people to ask.
- **iPhone and Mac apps need a Mac** with an Apple chip, as with Flutter. Android and web apps can also be made on Linux, and
  nothing can on Windows.
- **There is no Expo Go.** The app is built once with Xcode before hot reload starts, about 15 seconds.
- **The stores** are not uploaded to. The App Store goes through Xcode's window after `vein build ios`, and Google Play
  takes the bundle in its console.
- **The language moves.** Each Blood release may break code, and what Blood's own `ui` fixes is brought over by hand.

## Not tried yet

- **iPhone.** One phone was used, an iPhone 15 Pro: signing in, scrolling, reading Apple Health. The rest was seen in the
  simulator, with iOS 26.5 and 27.2. Purchases, a push that wakes a closed app, passkeys, and controls on the lock screen
  still need a real phone or an account.
- **Mac.** Tested on one Mac with macOS 27.2, without the parts that ask for permission: camera, location, contacts,
  notifications, Touch ID. Signing with a Developer ID and notarizing need an account.
- **Web.** Tested in Chromium, Firefox and WebKit on a Mac. Not on Windows or Linux, and not in Safari itself.
