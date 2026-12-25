# What changed

The newest first. Until 1.0, a middle number that goes up may ask for changes in your app: they stand under "To change".

## Unreleased

- Long screens scroll, and are typed in, many times faster: a long chat, a long answer or code block, a list of
  thousands of rows that are all there. What a screen reader is told was looked up with a search through everything on
  the screen for each thing on it, in every frame.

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
