# Right to left (a design, not built)

For Arabic, Hebrew, Persian and Urdu, an app reads from the right: what was on the left is on the right. SwiftUI and
Flutter do this by themselves. So should Vein, without a change to the app or to its components.

## The rule

A component is written as if the app read from the left. **The engine turns it over at its two edges**: where layout
comes out, and where a finger comes in. Nothing in between knows.

The direction is that of the words the app is showing (`ar`, `he`, `fa`, `ur` and their like), not of the phone: an app
without Arabic words stays as it is on an Arabic phone, as Apple's apps do.

## What the engine mirrors by itself

| | How |
|---|---|
| Rows, grids, insets, `align`, `justify`, stacked buttons | After layout, one pass: `x = screen - x - w`. It runs only when the app reads from the right. |
| Text `.Left` and `.Right` | They mean the start and the end, and are swapped. |
| Drags, swipes, sliders, switches, pagers, the back gesture | The finger's `x` and its movement are turned over before a component hears of them. So the back gesture starts at the right edge. |
| Pushes, slides, `v.shift`, `ui.Stop { x }` | Sideways offsets change sign: a new screen comes in from the left. |
| Sideways scrolling | It starts at the right end. |
| Left and right arrow keys | Swapped. |
| Symbols named `forward`, `backward`, `leading`, `trailing` | The mirrored drawing. `chevron.left` stays a chevron to the left. |
| Hit testing, VoiceOver, native views | They follow from layout. |

The safe area's left and right are sides of the glass, not of the reading order, so `e.look.safe` hands them over
swapped, and they land where they belong.

## What it must not mirror

| | Why |
|---|---|
| Canvas drawings and pictures | A check mark, a logo or a photo has no reading direction. One that has asks for it: `v.mirrors_last()` (progress and slider tracks, the arrow of a send button). |
| Numbers, also `sui.reading`, which sets digit by digit | They are read from the left in every language. |
| Players and their timeline, waveforms | They show the way a tape runs. |
| Clocks, rings and dials | They go round as a clock does. |
| Maps, video, the camera | The world is as it is. |
| Panels placed at a rectangle that was measured (menu, popover, tooltip, a dragged row) | The rectangle is already where it is on the screen. |

Charts **are** mirrored, time running from right to left, as Apple's are. `sui.ChartSpec` can say no.

## Saying "not this one"

One mark, on the box just declared, as `v.decorative()` is:

```blood
v.row("transport", ui.Box { justify: .Center }) { mut v => controls(mut v, e) }
v.keeps_direction()
```

Everything inside is laid out and touched as written. The box itself still stands where a mirrored screen puts it. A
component that must know asks `e.right_to_left`, and few should have to.

## Words in both directions in one line

| Host | What its text layout does now |
|---|---|
| iPhone, Mac | CoreText orders the runs and picks the line's direction from its first letter. The caret already follows it. |
| Android | `drawText` does the same for each line it is given. |
| Web | The canvas orders the runs but takes every line as left to right. The host has to set `direction` from the first letter. |

So an Arabic sentence with an English name in it is right without work, except on the web. Where the first letter gives
the wrong direction, the translator puts the mark U+200F in front. Lines start at the leading edge of the screen's
direction, whatever their own.

Three things need more than the host:

- **`sui.rich` and `sui.linked_text`** place word by word. Mirrored, an English phrase of two words inside Arabic would
  come out in reverse. They have to lay out runs of one direction as one piece.
- **Letter spacing** on the web is drawn letter by letter, which breaks joined scripts. No spacing for those.
- **Arabic fonts.** The theme's own fonts have no Arabic or Hebrew; each host falls back to its system's. That is to be
  looked at on each.

## Tests

```blood
p.right_to_left()
p.show(mut app)
assert p.rect("Back").x > 200.0
assert p.accessible(mut app)
```

`p.right_to_left()` turns the screen over without any Arabic words, as `p.dark()` turns it dark, and
`testing.looks()` gets one such phone, so every screen that is checked is checked that way too. `p.language("ar")`
does it through the app's own words.

## Order of building

1. Layout, text alignment and safe area, with `p.right_to_left()` and the mark. Most screens are right after this.
2. Fingers and movement: drags, the back gesture, pushes, scrolling, keys.
3. Symbols, canvases that mirror, the components in the second table, charts.
4. Hosts: the web's line direction, `rich` and `linked_text`, fonts, a phone set to Arabic on each host.
