# What was awkward

Met on 24 December 2026 while planning an app for keeping track of what a home owns, and reading Vein to draw it. The app
was put aside before any screen was written. So **nothing below was compiled**: code under "would write" comes from the
signatures in the source. Only entry 6 was run into.

## 1. A QR code cannot be drawn

- **Wanted**: a printed tag whose code opens a thing's page; a code to show at a hand-over.
- **Would write**: an encoder of my own. The one in `cli/qr.blood` (141 lines) belongs to the tool, and apps cannot use
  it. Android's camera does not read codes either; that is being done on another branch.
- **Natural**, in `vein`:

```blood
qr(mut v, e, "tag", "https://example.com/things/7", 160.0)
```

## 2. The pulse line cannot show a value of your own

- **Wanted**: one row of strokes from a start date to a due date: the past in ink, the rest pale, **today in blue**, a
  mark where it ends.
- **In the way**: `vein.progress_view` draws past strokes and needle in one ink (the tint), has no second mark, is a row
  with the padding of one, and tells a screen reader a percentage. The function that draws the line is not public.
- **Would write** the whole line again:

```blood
let wide = v.room().w
v.canvas_static("span", ui.Size { w: wide, h: 18.0 }) { mut g =>
    let strokes = (wide / 4.0).to_u64()
    for i in 0..strokes {
        let x = i.to_f32() * 4.0 + 1.0
        let ink = if i.to_f32() / strokes.to_f32() < gone { e.of(e.theme.colors.primary) } else { e.of(e.theme.colors.tick) }
        g.line(ui.canvas.Pt.new(x, 5.0), ui.canvas.Pt.new(x, 13.0), ui.canvas.StrokeStyle { width: 2.0, ink })
    }
    g.line(ui.canvas.Pt.new(gone * wide, 0.0), ui.canvas.Pt.new(gone * wide, 18.0), ui.canvas.StrokeStyle { width: 2.0, ink: e.accent() })
}
```

- **Natural**: a public call in `vein` that takes the value, the marks and the inks, and words for a screen reader
  instead of a percentage:

```blood
pulse_line(mut v, e, "warranty", "2 months left", 0.8, [1.0])
```

## 3. A picture takes only points

- **Wanted**: a photo as wide as its card, 4 by 3. The same for every cell of a grid.
- **Would write** (`vein.framed` gives a box of the right shape, but the picture still asks for both numbers):

```blood
vein.framed(mut v, e, "hero", 4.0 / 3.0) { mut v =>
    let box = v.room()
    vein.picture(mut v, e, "photo", "asset:boiler.jpg", "The boiler", box.w, box.h, vein.PictureSpec {})
}
```

- **Natural**: `vein.picture` takes `ui.Sizing`, as `ui.Box` does, and a shape:

```blood
vein.picture(mut v, e, "photo", "asset:boiler.jpg", "The boiler", .Fill, .Hug, vein.PictureSpec { ratio: 4.0 / 3.0 })
```

## 4. Days cannot be counted or said

- **Wanted**: "Change it in 6 days", in a row, in a notification and in what a screen reader says.
- **Would write**: `e.day` says only Today, Tomorrow and Yesterday, else the date, and moving a date goes through two
  calls of `std`:

```blood
let due = std.time.civil_from_days(std.time.days_from_civil(e.today()) + 6)
let away = std.time.days_from_civil(due) - std.time.days_from_civil(e.today())
let words = e.count("in {n} day", "in {n} days", away.to_u64())   // and another pair for the past
```

- **Halfway there**: `vein.ticking` with `.Ago(moment)` draws "in 6 days" by itself. But it is a view of its own, not
  words to put in a sentence; it takes a moment, not a day; and its largest unit is the day ("in 800 days").
- **Natural**, on `Env`, translated, with months and years:

```blood
let words = e.until(due)   // "in 6 days", "3 days ago", "in 2 years"
```

## 5. A widget cannot be shown in the app, or pictured in a test

- **Wanted**: a screen that shows "this is your widget" before someone adds it, and a picture of it with the other
  screens (`vein test --pictures`).
- **Would write** it twice, as `widget.View` only packs bytes for SwiftUI and Android to draw:

```blood
// widget/widget.blood
v.text("Change the filter", widget.Font { size: 16.0, weight: .Semibold })
// and in the app, to look like it
vein.text(mut v, e, "widget", "Change the filter", .Headline, .Primary)
```

- **Natural**: a call that draws an app's own `widget.draw` in a box of a widget's size:

```blood
widget_preview(mut v, e, "preview", .Small, data)
```

## 6. A plan cannot name a call that does not exist yet

- **Wanted**: to write the proposed QR call into this file.
- **Happened**: `node scripts/docs.mjs` failed: docs/design/dogfood.md:11 uses vein.qr, which does not exist. The script
  already lets pages in `docs/design` name a `vein` command that is not there yet, but not a call.
- **Would write**: the proposal without its package, as above.
- **Natural**: in `scripts/docs.mjs`, the same exception for both:

```js
if (!names || plan(page) || names.has(m[2]) /* … */) continue
```

## Vein Go: what the launcher ran into

Met while writing `apps/go`, an app made of public parts and one plugin of its own.

### The start of an app is hard to find

- **Wanted**: to do something as Go opens.
- **Happened**: I looked on `ui.App`, found nothing, and wrote a way around it. It is `phone.Event.Started`, in the
  `phone` plugin, which an app that makes no calls has no reason to add.
- **How often**: once.
- **Natural**: the page about the app loop says where the start is, or `vein new` adds the line.

### A plugin's calls have no short form

- **Wanted**: `gohost.connect(mut cmds, hosts, port)`.
- **Had to write**, or a wrapper for each call in the plugin, as `camera.shoot` is one:

```blood
let _ = native.send(mut cmds, gohost.Call.Connect { hosts: c.hosts.clone(), port: c.port.to_i64() })
```

- **How often**: 16 times in `apps/go/app.blood`.
- **Natural**: `@derive(native.Calls)` makes the short form too.

### An answer to a question is a number

- **Wanted**: each action of an alert to name its message.
- **Had to write**: `{ i => .Trust(i) }` and then `if yes == 1`, where 1 is the place of the button. Cancel and the
  other one change places without the compiler knowing.
- **How often**: twice.
- **Natural**: an action carries its message.

```blood
vein.Action { words: "Trust", msg: .Some(.Trust) }
```

### Bytes are pushed one at a time

- **Wanted**: to add a slice of bytes to a `Vec<u8>`, and the bytes of a `str`.
- **Had to write**: `for b in bytes { to.push(b) }`. `extend` takes an owned `Vec`, so a `[u8]` or a view does not fit.
- **How often**: five times, with a helper.
- **Natural**: `extend` takes a slice (Blood's standard library).

### Moving something to the front of a list

- **Wanted**: the computer just used to be first.
- **Had to write**: a new list, since `insert` and `remove` can fail and `update` has no way to say so.
- **How often**: twice.

### A sheet's bar cuts Cancel before its title

- **Wanted**: a sheet with Cancel, a title and Done that stays whole at 320 wide with large text.
- **Had to write**: the bar with no title, and the title as the heading of the sheet's one section. As it was, "Cancel"
  was drawn as "Can…".
- **How often**: once, in the sheet for an address.
- **Natural**: the title gives way first; the two buttons are never cut.

### Uneven space at large text

- **Wanted**: even space around a sheet's first line and around a button whose words take two lines.
- **Had to write**: nothing; left as it is. The sheet's body starts right under the bar's buttons, and a two-line
  destructive button has more room below its words than above.
- **How often**: every sheet, and both Forget buttons.
- **Natural**: the same room on both sides.
