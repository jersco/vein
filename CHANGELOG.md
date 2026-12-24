# What changed

The newest first. Until 1.0, a middle number that goes up may ask for changes in your app: they stand under "To change".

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
