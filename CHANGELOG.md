# What changed

The newest first. Until 1.0, a middle number that goes up may ask for changes in your app: they stand under "To change".

## Unreleased

**Fixed**: an Android app that changed all the time, such as one with a running clock, saved nothing while it was open.

What `App.save` gives is now written the same way everywhere: at once, at most once a second while the app is busy, and at
once when it is left ([when it is written](docs/start.md#when-it-is-written)). The web keeps it in IndexedDB: saving no
longer holds up a page after every change, and a state of more than 3 MB is kept. What was kept before is moved over on
the first start; an app put back to an earlier Vein starts empty in a browser.

## 0.2.4

**Fixed**: on Android 10 to 13 the first touch closed the app, in every version of Vein until now: it asked the phone for a
time only Android 14 can give. An app built for Android with an earlier Vein should be built again.

**Fixed**: while `vein dev web` ran, another program on your computer could listen to what was asked of the app and
answer for it. Now only the page Vein opens can be used by `vein do`; a page you open by hand still gets new code.

**To change**: `phone.ask_review` is now `review.ask`, in the module `review`. Add `review` to your app's `deps` in
package.blood; only apps that have it carry Google's review library.

**What a screen reader hears**

- `chart.funnel`, `chart.heat` and `chart.pie` say each thing once. A pie with a hole and no `middle` says "Total: …".
- A chart says its `words` first, not as part of its last step. `sui.skeleton` says "Loading": it said nothing.
- Headings of Markdown are headings.

**For agents**

- `vein do record` writes what is done to a running app, by a finger, a mouse or an agent, as a test in the app's own
  words, and runs it once without a screen. What a secret field holds is never written, also when the app shows the
  password meanwhile: the test says where to put your own.
- `vein do logs` gives the app's last lines and `vein do timings` how long the last action took to come to rest.
  In a line, what follows the name of a password, a token or a cookie is hidden, also in a query and in JSON in the
  middle of it, in an address and in a header. A value on the line after its name is not seen.
- A recording writes a link that was opened, such as one that sets a new password, without what is secret in it.
- Android: the token of a `vein dev` run goes into the app's own folder. Another app on the phone could have set it
  through the launcher. A `"dev": true` written into app.json no longer reaches an app built for people.

**Text that fits**

- A line can be set smaller before it wraps or is cut: `ui.Font.shrinks(0.7)`, and `v.one_size()` for parts that stand
  side by side as equals.
- Numbers (readings, a row's value, table cells) shrink to 0.7 before they are cut, and a number is never broken in two.
  The words of buttons, segments, tabs and sheet bars shrink to 0.85. Titles and running text keep their size.
- A segmented control whose words do not fit scrolls sideways, and a tab bar shows all its names a size smaller before
  it shows only the open one's.
- `sui.span` takes `least:`, how small its words may be set.

**Charts**

- Charts are a package of their own, `chart`. The core no longer holds them.
- To change: run `vein add chart`, then write `chart.` where a chart had `sui.`. `sui.chart` is `chart.plot`,
  `sui.chart_with` is `chart.plot_with` and `sui.Chart` is `chart.Plot`. `chart.gauge` takes a
  `chart.Gauge { words, shown, value }`. `sui.trend` and `sui.bars` are gone: write the `.Line` or `.Bars` mark.
  `sui.heat_with` is gone: give `chart.Heat` a `tells` slide.
- A screen reader hears each series of a radar as one row, its name with its value.
- `Component.Chart` and `size.chart_reading` are gone: neither changed anything.

**To change**

- `ListRow.pressed` is now only 0 or 1: the row follows the finger without running `draw`. A row that reads the value on
  its way passes `ripple: true` in its `ListSpec`.

**Motion**

- Presses, picks and changes in `sui` controls move without running `draw`: it runs for the change, not for the way there.
- Motion takes its real time however slowly frames come. A browser that draws a few a second no longer plays a glide in
  slow motion.

**Lists**

- `v.on_visible(seen: msg, after: 1.0, gone: .Some(other), of: key)` tells the app what has come into view and what has
  gone, for paging, impressions and videos. An app that does not use it pays nothing.
- `sui.masonry`: columns of unequal height, as lazy as `sui.list`.

**The palette**

- A list that changes or scrolls under a resting mouse no longer takes the choice from the keyboard. `v.pointer_at()`
  tells a draw where the mouse was.

**The app's start and links**

- They reach every app, with or without the `phone` module: `native.life(r)` in `App.heard` answers `Started` and
  `Opened(link)`. `phone.heard` goes on giving `.Started` and `.Opened`, so nothing changes for an app that uses it.
- A plugin of your own that must run from the start says `"early": true` in its `module.json`, on every platform. Until
  now only an iPhone read it; Android and the web started a list of Vein's own plugins and none of yours.

**Your plugin can do what Vein's can**

- `module.json` takes `"config"`, `"practice"`, `"web_credentials"`, `"actions"`, `"share_page"`, `"web_worker"` and
  `"app_group"`: the parts of a build that only Vein's own plugins had, by name. Swift and Kotlin plugins have `config`,
  what app.json says. See [plugins](docs/plugins.md#a-part-in-the-build).
- A key that nothing reads, in `app.json` or in `module.json`, now stops the build and names the one nearest to it: take
  it out or spell it right.

**Fakes are each module's own**

- A test's ready answers moved out of `testing` into a package of the module they are for, which a plugin of yours can
  have too. In your app: name the fake's module beside `testing` in `package.blood`, as in
  `Dep { name: "http.fake", allow_ffi: true }`, and write the new name. `node scripts/use-fakes.mjs FOLDER` does both.
- In your app: `testing.http` -> `http.fake.got`, `offline` -> `http.fake.offline`, `place` -> `location.fake.at`,
  `notifications` -> `notify.fake.access`, `push_token` and `push_message` -> `push.fake.token` and `.message`,
  `due`, `transferred` and `transfer_failed` -> `background.fake.due`, `.finished` and `.transfer_failed`, `crossed`
  and `moved` -> `geofence.fake.crossed` and `.moved`, `apple_person` -> `appleid.fake.signed_in`, `passkey_made` and
  `passkey_used` -> `passkeys.fake.made` and `.signed_in`, `loud`, `spoken` and `silent` -> `speech.fake.level`,
  `.words` and `.ended`, `picked` -> `photos.fake.picked`, `screen_can`, `screenshot`, `recording` and `brightness` ->
  `screen.fake.can` and the same names, `saved` -> `library.fake.saved`, `motion_here`, `reading(0, …)` and `attitude`
  -> `motion.fake.here`, `.reading(.Accelerometer, …)` and `.attitude`, `voices` -> `sound.fake.voices`, `locale`,
  `device`, `cellular` and `address` -> the same names in `phone.fake`, `track_at`, `track_finished`, `next_track` and
  `previous_track` -> `player.fake.at`, `.finished`, `.next` and `.previous`, `scanner_here` and `scanned` ->
  `scanner.fake.here` and `.pages`, `livephoto_here` and `live_picked` -> `livephoto.fake.here` and `.picked`.
- What a fake answers is now the module's own event. In your app: `.slowly(2.0)` after one -> a fourth argument to
  `p.fake`, as in `p.fake("http.send", http.fake.got(200, ""), "", 2.0)`.

**Where there is little room**

- `sui.item_row`: a title takes two lines, three with large text, and then ends in "…"; the value moves under the words when
  both do not fit. `sui.labeled_content`: a long value stays whole and goes under its name.

**The phone**

- `web` is two packages. `web` opens a page in the system's browser and signs in; `webview` shows pages inside the app,
  with `webview.Browser` and `webview.page`. An app that only signs in carries no page view, browser, Share or clipboard.
- `search` works on Android, in the launcher's search: it finds titles only, among the app's 11 newest things, and was
  seen on a Pixel emulator only.
- What is typed in stays above the keyboard on a phone on its side and after a turn, in the phone's own fields too. What
  you scrolled away from stays where it is when the keyboard comes or goes.
- `screen.ready` and `"launch_hold"` in app.json: the launch screen stays until the app has something to show, ten
  seconds at most, on iPhone, Android and the web.
- `motion.watch_attitude`: pitch, roll and yaw, the same on all three.
- `receive` in an installed web app, in Chrome and Edge: it is offered in the share sheet.
- QR and bar codes are read in Safari, Firefox and every other browser without a reader of its own. The reader, about
  400 KB compressed, is fetched when a camera reads codes, never with the app. It works in a worker of its own.
- "Can this device?" and "may the app?" are answered in the same words: `native.Here` (`.Yes`, or why not) and
  `native.Access` (`.CanAsk`, `.Allowed`, `.Partly`, `.SettingsOnly`, `.Forbidden`). `notify` has `here` and `access`
  beside `ask`, and `nfc` has `cancel`.

**Building blocks**

- `sui.hold_button` without a `msg` can be used by somebody who cannot hold: one press sends `starts`, the next `ends`,
  and a screen reader says whether it is on.
- `chat.bubble`: one message of a conversation, at the sender's side.
- The parts of a conversation are a package of their own, `chat`, and the card grid and the columns of cards are
  another, `board`. An app that does not use them no longer carries them.
- What stands in a `chat.entry_box` in the field's place, such as a line of words, keeps the field's height.

**The device**

- `camera` reads QR codes on Android too, in an app that adds the new `barcodes` package:
  [ZXing](https://github.com/zxing/zxing), about 0.2 MB. An app that only takes pictures carries none of it. Bar codes
  are not yet shown to work there.
- Picture in picture on Android, for a video with `background: true`, as on iPhone.
- `review.ask` shows the App Store's or Google Play's review box, and does nothing where it cannot be shown.
- A recording goes on while the app is away, on both phones, when app.json has `"background_recording"`.
  Swiping the app away ends it. [What the stores ask of such an app](docs/device.md#recording-while-the-app-is-away).
- While the app is not on screen, only the newest `At` of a recording or of `player` waits for it, not ten for every
  second away. A plugin of your own marks such an event with `@native.Events(newest: true)`.

**Fixed**

- `vein add home` in an app with no widget builds for the iPhone again.
- Two apps with the same name in one project are two apps to Xcode: each takes its package's name too, and so do the files
  `vein build` makes. Before, asking for one could build the other.
- A built web app did not start in Firefox.
- `webview.Browser` on the web: "Open it", after an address typed for another site, opened the one before.
- `webview.Browser` offers "Open in…" for web addresses only: for any other the phones did nothing.

**To change**

- in your app: one that uses a conversation's parts runs `vein add chat`, and `sui.composer`, `sui.Composer`, `sui.Composing`,
  `sui.working`, `sui.heard_line`, `sui.entry_box`, `sui.EntryBox`, `sui.Mention`, `sui.mentioned`, `sui.MentionField` and
  `sui.mention_field` are now `chat.` and the same name.
- in your app: one that rearranges cards runs `vein add board`: `sui.card_grid` is `board.grid`, `sui.CardGrid` `board.Grid`,
  `sui.Card` `board.Card`, `sui.CardEvent` `board.Event`, `sui.CardAt` `board.CardAt`, `sui.board` `board.columns`,
  `sui.BoardColumn` `board.Column`, `sui.Board` `board.Board`, `sui.BoardTap` `board.Tap` and `sui.BoardSpec`
  `board.Spec`. `sui.card`, the plain box, stays.
- in your app, only if it shows pages inside itself: `vein add webview`, and write `webview.` for `web.` in `Browser`,
  `BrowserTap`, `Shown`, `browser`, `page`, `tell`, `Do`, `Page`, `Rules`, `Trouble`, `judge`, `host_of`, `host_name` and
  `scheme_of`, and for the events of a page (`webview.Event`: `Changed`, `Broke`, `Said`, `Scrolled`, `Left`,
  `Elsewhere`). `web.open`, `web.sign_in`, `web.outside` and their `web.Event` stay. In a test the view is
  `"webview.page"`.
- in your app, only if a `match` on `web.Event` has `_` after `Closed`, `Back` and `Failed`: take it out.
- in your app: `notify.Event.Allowed(yes)` is now `.Access(may)`: `yes` was `may == .Allowed || may == .Partly`.
- in your app: `nfc.Event.Here(yes)` is now `.Here(here)`: `yes` was `here == .Yes`.
- in your app: `testing.notifications(false)` is now `notify.fake.access(.SettingsOnly)`.
- in your app, only if your code does one of these: a `match` on `motion.Event` without `_` takes a branch for
  `Attitude`, and a `motion.Here` you write yourself, as in a test, names `angles` too.

## 0.2.3

**Building blocks**

- Text can stop after a number of lines, the last argument of `sui.text` and `v.text_box`: it ends in "…" at a word, and
  `v.cut_off(key)` says whether to show "More".
- `sui.state_tile` and `sui.viewer`: a tile for one thing with a state (ready, on its way, failed), and anything full screen,
  with a pinch and a pull to leave.
- `sui.entry_box` and `sui.hold_button`: the composer's box and its key, for a box of your own.
- Two recipes in docs/components.md, from public parts alone: a track with two thumbs, and things carried between
  boxes.
- On Android 13 and later, Back closes an open "@" list before the keyboard, and the list follows its field when the screen
  turns.
- `sui.drop_area` lights up while something is held over it: before, it only did when something else drew the screen.
  Dragging was tried with real files in Chromium.
- A finger that comes down on a text field and scrolls no longer brings up the keyboard. A tap still does.
- `sui.unfold`, what `disclosure_group` and `accordion` are made of, and `v.spoken_action`: what a gesture does, offered to a
  screen reader by name.

**The device**

- `model` works on Android too, on the few phones that have Gemini Nano, through Google's ML Kit. Google's terms bind you: not
  for an app that people under 18 are likely to use, nor for medical advice, and ML Kit sends Google metrics about its use.
  [Read this first](docs/device.md). It has never answered on a real phone yet. An app without `model` carries none of it.

**The painter**

- What Blood 0.0.22 fixed in its own `ui` is in ours, and `scripts/update-blood.sh ui VERSION` brings the next release's.

**The tool**

- `vein dev web sim mac` runs several places at once: a save is compiled once for each kind of machine and goes to all of
  them. While it runs, `i`, `a`, `w`, `m` and `p` open more places, and `?` lists the keys.
- New commands: `vein devices`, `vein open FILE|ADDRESS`, `vein run WHERE` and `vein config`, the first and last with `--json`.
  A mistyped word gets the nearest right one, and a command ends with 0, 1, 2 or 3 by what went wrong.
- `vein test` is much faster for a package with many tests: it compiles them in one run, as large as the computer's free
  memory allows, and no longer checks the code twice.
- From a checkout, `./vein` compiles itself again only when its code is different, not when git gave the files a new time.
- `vein test --part 2/6` runs one share of the tests, for several machines at once. `--on web` runs only
  the files with tests that start from the launched app, no longer all others first.
- `vein do` and `vein mcp` have the rest of a hand (`hold`, `swipe`, `drag`, `pinch`, `scroll`, `key`, `back`) and say what an
  app did: `why`, `state` and `requests`, with passwords and tokens hidden inside the app. They work on Android too.
- `vein mcp --install` shows what it changes in a file, and changes nothing else in it. `--dry-run` only shows it.
- A control that is switched off is still what it is to a screen reader, and says that it is unavailable.
- `vein measure APP android|web|phone|sim` says how long a cold start takes, step by step.
- The first Android build is shorter: Blood and Kotlin compile at the same time.

## 0.2.2

**To change**, only if you wrote a plugin before 0.2.0: calls are declared in the plugin's `enum Call`, and that is the one way
now. Gone are `native.call` with a name as a string, `on("name")` in Kotlin and `on(waiting:)` in Swift, classes that end in
`Module`, and a `.js` file that exports a function. [docs/plugins.md](docs/plugins.md) shows a whole plugin.

**Building blocks**

- `sui.drop_area` and `v.on_drop`: files, words and links dragged in from outside, in browsers, on an iPad, a Mac and Android.
  A press opens the picker where there is nothing to drag. Tested with a pretended drag, not yet with a real one.

**The phone**

- Everything here was tried in simulators and an emulator, not yet on a phone in the hand.
- `model`: the language model that is on the iPhone or Mac itself. Ask it, or have it fill in a struct of yours. Nothing leaves
  the device.
- `search`: things of your app in Spotlight.
- iPhone: a tap on a notification reaches the app also when the app was closed. Before, the tap was lost, or it ended the app.
- `vein build` writes Apple's privacy manifest from what each plugin and `app.json` say, and names what gives no reason. See
  [docs/plugins.md](docs/plugins.md#privacy).
- Android: a video with `background: true` goes on in a small window when the app is left.
- Android, TalkBack: a scroll that moves nothing is not offered again.

**Better**

- Vein is built with Blood 0.0.22.
- Every part takes its space from one scale, `theme.space`: 12 typed gaps are left of 121. With large text the space between
  things grows, and the room inside a card stays even.
- A short label keeps its line beside a word that is too long for its row.
- A test that counts a call no plugin has fails, as one that fakes it does.
- `module.json` is only for what the files cannot say. Most plugins need none.

## 0.2.1

**Building blocks**

- A list at the caret: `v.list_at_caret` keeps a list by the words being typed and lends it the arrow keys, Return and Escape.
  `sui.mention_field` and the names in `sui.composer` are made with it.
- Charts: ranges from low to high, points sized or grouped with a trend line, and lines in steps.
- `sui.color_panel`, `sui.editable_tree` (rename a line, carry it into a folder), and panes one above the other.
- Markdown: code stands on its line's baseline, a wide table wraps before it scrolls, and a long reply costs the same per word
  as a short one.

**The phone**

- `photos.cropper`: a crop screen, drawn in Blood, that gives back the cut picture.
- Android: a Live Activity is a notification that stays, and a Live Update on Android 16. Controls are Quick Settings tiles there
  and Control Center controls on iPhone, from one declaration. Tried on an Android 15 emulator.
- Links: `vein build` writes the files your site must serve, from `apple_team` and `android.sha256` in `app.json`. See
  [docs/links.md](docs/links.md).

**For builders of plugins**

- A plugin in five minutes: [docs/plugins.md](docs/plugins.md). `vein add` prints the lines to paste, and an error in a plugin
  names its own folder.
- `vein build APP sim` makes the iPhone app for a simulator, without an Apple team.

**Better**

- A heading of its own (`sui.heading`, `sui.section_heading`) stands by the card it heads. In 0.2.0 it stood by the card before.
- `vein test --on web` waits until a page truly rests, also on a slow computer.

## 0.2.0

**For agents and scripts.** `vein do` sees and uses a running app: it reads the screen as words, taps, types, waits and takes
pictures. `vein mcp` offers the same to Claude Code, Cursor and Codex. It exists only while `vein dev` runs, only on your
computer. It was tried in a browser and in the iPhone simulator. See [docs/agents.md](docs/agents.md).

**New parts**

- Markdown: all of CommonMark and GitHub's extras, for whole documents and for replies that stream in.
- Charts from marks that go together: lines, bars, areas, candlesticks, a second axis; radar and funnel. Nothing leaves its box.
- Table, tree, panes, split button, combobox, command menu, steps and choices, cards, accordion, callout, description list,
  breadcrumb, pages, skeletons, toasts with Undo, avatar group, time and date range, code field, carousel, board.
- Layout parts and one spacing scale (`e.space`), so that gaps agree everywhere. See [docs/components.md](docs/components.md).
- Text motion: numbers roll, words fade or push, letters come one by one, icons change into each other.
- Addresses: a link opens its page, on the web with Back and Forward, and on iPhone and Android.

**The phone**

- Home Screen widgets on Android, from the code that makes the iPhone's.
- The photo library, video recording, Bluetooth and NFC. Bluetooth and NFC were never tried with a real device or tag.
- App bundles for Google Play: `vein build APP android --bundle`.
- The browser inside the app follows its page and goes back within it.

**Better**

- A tap on a tab bar or a floating button counts while the page under it still glides.
- Scrolling lights up nothing under the finger.
- Text wraps or shrinks before it leaves its container.

**To change**

- There is one look now. `glass`, `frosted`, `GlassKnobs` and what belonged to them are gone: use `card`, or a box with a ground
  of the theme's.
- `bar_chart`, `line_chart`, `series_chart`, `track_chart` and the `sparkline_…` ones became `sui.chart` with marks, and
  `ring_chart` became `sui.pie`.

## 0.1.0

The first one: apps in Blood for iPhone, Mac, Android and the web, `vein` on Mac and Linux, 39 plugins for what phones can do.
