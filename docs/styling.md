# Styling and animation

`vein.Theme {}` is Vein's look. Everything a component draws comes from the theme: colors, sizes, corners, springs,
shadows, and the drawing of its parts. The examples here are tests in `gallery/theme_doc_tests.blood`.

## The look

A white page, pale cards of rows with hairlines right across, raised white buttons with a thin ring, a small square
switch, one blue accent, Inter, and springs that do not bounce. It comes in light and dark, and looks the same on every
platform. Its colors, corners, sizes and springs are those of [Rune](https://github.com/anomalyco/rune), Anomaly's UI
library.

Two things carry it. **The pulse line** is a row of fine strokes that rise around a value, and swell under a finger:
sliders, progress and waiting are all drawn with it, and `theme.pulse` says how close the strokes are, how high they
stand and how far the rise reaches. A slider with steps has a longer stroke on each. **Keys** are what buttons look like:
a dark one catches the light along its top edge (`colors.key_light`), a light one stands on a lip (`shadows.button`), and
both go down onto it when pressed. The keys of a page's header are flat, with one outline, and their corners follow
`shape.bar`, so that they are cut as cards are. Blue is a signal and nothing else: the value of a slider, the rule over the open tab,
the field you type in.

```blood
let e = s.system.env(vein.Theme {})
```

It has two sizes. On a phone everything can be touched with a finger: 44 points at least, and words of 16. Where the
pointer is a mouse, on a Mac or in a desktop browser, it is Rune's own: controls 24 to 32 points high and words of 13.
`theme.forms.density = .Touch` or `.Mouse` holds it to one of them.

A mouse's row is 44 points high with one line of words or with two, so a section of both stays even. A finger's rows
keep more room over and under, and one of two lines is higher than one of one. Words that go on for longer, `vein.text`
that wraps or a row of more than two lines, keep a finger's room under a mouse too.

What you set counts everywhere, and `theme.mouse` is only for a mouse: `theme.size.button = 36.0` is every button's
height on both, and `theme.mouse.size.button = 30.0` changes it where there is a mouse. The same holds for the text
sizes, `shape.switch_track` and `switch_knob`, and `space.row`. A value counts as set when it differs from Vein's own:
to hold a mouse to what a finger gets by default (`theme.size.button = 40.0`), set it in `theme.mouse`.

A theme is a value, so change what you like:

```blood
let theme = vein.Theme {}
theme.colors.tint = vein.tone(0x0f766eu32, 0x5eead4u32)
```

### The font

`vein new` puts [Inter](https://rsms.me/inter/) into your app: the file and its license in `assets/`, and this line in
`app.json`, where the name "Inter" is given because the file calls itself "Inter Variable":

```json
{ "fonts": [{ "file": "assets/fonts/Inter.ttf", "family": "Inter" }] }
```

The file holds Latin, Greek and Cyrillic in weights 400 to 700. An app without it, or a language it does not have, gets
the system's font at the same sizes. To use the system's font on purpose:

```blood
vein.Theme { text: vein.Type { design: .System, headings: .System } }
```

Android's own manners, such as the back gesture and the shape of the keyboard's action key, stay Android's.

## Spacing

One scale (`vein.Gap`), named by what it separates. A component asks for a step, never a number; `e.space(.Near)`
gives its points, which follow the theme's density and grow with large text up to 1.35 times (`theme.space.grows_to`).
Past that only the words, and what stands in a line with them, grow.

| `vein.Gap` | finger | mouse | what it separates |
|---|---|---|---|
| `.Lines` | 2 | 2 | two lines of one entry |
| `.Tight` | 4 | 4 | an icon from its words in a small control, a number from its note |
| `.Near` | 8 | 6 | an icon from its words, controls side by side, a heading from what it heads |
| `.Item` | 12 | 8 | entries in a card, card from card |
| `.Group` | 16 | 12 | groups in a card, and the inside of a card |
| `.Part` | 24 | 20 | parts of a page, a side from the main part |
| `.Section` | 32 | 24 | section from section |
| `.Alone` | 48 | 32 | the air round what stands alone on a page |

The sides of a page are 16 points up to 600 wide, 24 from there and 32 from 1000 (`space.margin`, `margin_medium`,
`margin_large`), whatever the size of the text. The room inside a ground (a card, a row, an alert, a callout) keeps its
size too, on every side: only the space between things grows with large text, so words stay on one edge and a narrow
phone keeps its room. `theme.space.density` makes every step, row and button denser (below 1) or airier; what a finger
touches stays at least 44 points, and text does not change.

The rules:

- **Closer means belongs together.** Inside a thing < between things in a group < between groups < between sections.
- **What the eye sees counts.** The air over the first capitals and under the last baseline equals the air at the
  sides. A row that is first or last in a card adds none of its own to the card's.
- **Edges line up.** Headings, card content, row words, lines and charts share the same left and right edges.
- **Nested corners** are the outer corner less the padding.
- **Nothing left over**: no box keeps height for what it does not show.

`sh scripts/check/spacing.sh` fails when a component in `pkg/vein` types a new gap or padding as a number.

## Lay out a page

A form gives the page its margins, keeps it readable in a wide window and sets its sections 32 apart. Inside, say how
things stand, and how closely they belong together:

```blood
vein.form(mut v, e, "page") { mut v =>
    vein.card(mut v, e, "today", vein.CardSpec { title: "Today" }) { mut v =>
        vein.column(mut v, e, "figure", .Lines) { mut v =>
            vein.span(mut v, e, "n", "1,840 kcal", .LargeTitle, .Primary)
            vein.span(mut v, e, "about", "460 left of your target", .Subheadline, .Secondary)
        }
        vein.beside(mut v, e, "protein", .Near) { mut v =>
            vein.span(mut v, e, "name", "Protein", .Body, .Primary)
            vein.spacer(mut v)
            vein.span(mut v, e, "amount", "92 of 140 g", .Body, .Secondary)
        }
    }
    vein.section(mut v, e, "meals", "Meals", "") { mut v =>
        for meal in ["Breakfast", "Lunch"] { vein.row(mut v, e, meal, vein.Row { title: meal.clone(), picture: .Symbol("fork.knife"), tap: .Some(.Tapped), ends: .Arrow }) }
    }
}
```

| part | what it does |
|---|---|
| `vein.column(.., gap)` | under each other |
| `vein.beside(.., gap)`, `beside_with` | side by side; words give way first, then wrap. With a `vein.spacer` the rest stands at the far end, and goes under the words when they would take more than two lines |
| `vein.aside(.., vein.Aside {}, side, main)` | a side beside the main part, over it where narrow |
| `vein.tiles(.., count, narrowest)` | as many columns as fit, as high as each other |
| `vein.padded(.., pad)`, `vein.card` | room inside, without and with a ground |
| `vein.middle` | in the middle of what is there |
| `vein.framed(.., wide_by_high)` | a fixed proportion: a picture, a video |

In a box of your own, `align` and `justify` place what is inside a `v.row` or a `v.col`. A `v.stack` lays its children
over each other from its corner, and `align`, `justify` and `gap` in its `ui.Box` do nothing; nor do `align` and
`justify` on a `v.scroll`, a `v.grid` or a `v.list`. To put something in the middle, say it on a column inside:

```blood
v.stack("badge", ui.Box.fixed(56.0, 56.0)) { mut v =>
    v.col("in", ui.Box { h: .Fill, align: .Center, justify: .Center }) { mut v => v.text("count", "3", ui.StyleId.none()) }
}
```

`vein check` names each place where a box says what its call passes by.

The Gallery's Layout page shows each one, with a switch that shades the room they make:

![The Gallery's Layout page with its spaces shaded](layout.png)

## All, one kind, one place

```blood
// Everything.
let theme = vein.Theme { colors: vein.Colors { tint: vein.tone(0x7c3aedu32, 0xa78bfau32) }, shape: vein.Shape { control: 8.0 } }

// Every component of one kind: corners or tint.
let theme = vein.Theme {}.only(.Button, vein.Only { radius: .Some(6.0) }).only(.Toggle, vein.Only { tint: .Some(.Purple) })

// One place: one line, around the one control.
let red = e.with { t => t.colors.tint = vein.same(0xdc2626u32) }
vein.button(mut v, red, "delete", "Delete", .Delete, vein.ButtonSpec { style: .Prominent })
```

What `only` sets has the last word inside that kind of component, over `with` too. To beat it in one place, narrow
first: `e.tuned(.Button).with { t => t.shape.control = 44.0 }`. A size such as `size.button` already belongs to one
component, so set it in the theme as usual.

| In the theme | What it holds |
|---|---|
| `colors` | Every color, light and dark. `focus` is the keyboard's ring, `grabber` a sheet's little bar |
| `text` | Design, scale, the size of each text style |
| `shape` | Corner radii, outlines, card shadow |
| `space` | Margins, insets, row height, density |
| `size` | The size of each part: switch, thumb, buttons, tab bar, sheet, menu and so on |
| `motion` | The springs, by name |
| `state` | How pressed, hovered and disabled look |
| `shadows` | Under thumbs, plates, floating buttons and panels |
| `rows` | How the rows of a `list` look ([lists.md](lists.md)) |
| `parts` | Which painter of yours draws which part |
| `edge` | What lies over a page where it goes under a bar: [The edge](#the-edge) |
| `mouse` | The sizes of parts and of text where the pointer is a mouse |
| `pulse` | The row of strokes that sliders, progress and waiting are drawn with: how close, how high, how far they rise |
| `forms` | How a menu comes out, a bar or dots for progress, and whose sizes |
| `said` | The words components say by themselves, such as `cancel` |
| `kinds` | What differs for one kind of component, set with `only` |

Numbers from a SwiftUI, Figma or CSS design go in as they are. See-through colors mix as they do there, and a gradient
between two colors takes the same way through them as SwiftUI's. `shadow_blur` is Figma's and CSS's blur, which is twice
the `radius` of SwiftUI's `.shadow`: `.shadow(color: .black.opacity(0.08), radius: 10, y: 4)` is `shadow_blur: 20.0,
shadow_dy: 4.0, shadow_alpha: 0.08`.

`pkg/vein/foundation/theme.blood` lists every field, and `pkg/vein/tokens/` holds the values of the look.

## A color, a part, everything

Take the first that does the job. One switch, three times:

```blood
// A color: Vein's switch, in teal.
let teal = e.with { t => t.colors.tint = vein.same(0x0f766eu32) }
vein.toggle(mut v, teal, "wifi", "Wi-Fi", s.wifi) { on => .Wifi(on) }

// A part: your thumb, the rest Vein's.
vein.toggle_with(mut v, e, "wifi", "Wi-Fi", s.wifi, { on => .Wifi(on) }, [.Thumb]) { mut v, move t =>
    vein.toggle_look(mut v, e, t)
    v.col("mark", ui.Box { w: .Fill, h: .Fill, align: .Center, justify: .Center }) { mut v =>
        vein.image(mut v, e, "tick", if t.on { "checkmark" } else { "xmark" }, 12.0, .Secondary)
    }
}

// Everything: you draw it. The press, drag, keys, right to left and screen reader words stay.
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", ui.Box {}, s.wifi, { on => .Wifi(on) }) { mut v, move t =>
    let edge = v.style(ui.Style { border_w: 2.0, border: .Some(e.of(e.theme.colors.primary)), pad: ui.Insets.zero() })
    v.col("track", ui.Box { w: .Fixed(52.0), h: .Fixed(32.0), pad: ui.Insets.all(4.0), style: edge }) { mut v =>
        t.swipe(mut v)
        let ink = v.style(ui.Style { bg: .Some(e.of(if t.on { e.theme.colors.tint } else { e.theme.colors.primary })), pad: ui.Insets.zero() })
        v.col("thumb", ui.Box { w: .Fixed(24.0), h: .Fixed(24.0), style: ink }) { mut v => t.thumb(mut v) }
    }
}
```

`t` says how the control is: `t.on`, `t.pressed`, `t.focused`, `t.disabled`. For other controls, see [What each
component lets you change](#what-each-component-lets-you-change) for their parts and [behaviour.md](behaviour.md) for the
behaviour alone.

## Your own drawing of a part

A theme names a painter by number, one you choose, from 1. Your app draws it in `ui.App.paint`, which is called after
layout with the size the part is shown at. The part keeps the control's touches, keyboard, VoiceOver and springs. Where
a `View.follow` makes it wider or taller, as a sheet with two heights is narrower at half, `paint` is called again as
that changes, with no `draw`, so lines and corners keep their own width.

```blood
const SQUARE: u32 = 1
const DOTTED: u32 = 2

impl ui.App<Msg> for App {
    fn paint(_s: Self, mut g: ui.canvas.Ctx, p: ui.Painted) -> bool {
        match p.painter {
            SQUARE => vein.fill_rect(mut g, ui.Rect { x: 0.0, y: 0.0, w: p.w, h: p.h }, 0.0, p.fill)
            // A knob that grows as it is pressed, with a dot in the tint once it is on.
            DOTTED => {
                let grown = 2.0 * p.press
                vein.fill_rect(mut g, ui.Rect { x: 0.0 - grown, y: 0.0 - grown, w: p.w + 2.0 * grown, h: p.h + 2.0 * grown }, p.h, p.fill)
                if p.on > 0.0 { g.circle(ui.canvas.Pt.new(p.w * 0.5, p.h * 0.5), 4.0 * p.on, p.tint) }
            }
            _ => return false
        }
        true
    }
    ...
}

vein.Theme { parts: vein.Parts { toggle_knob: DOTTED, slider_thumb: SQUARE } }
```

`paint` answers whether it drew. On false the part has its ordinary look, so a theme that names a painter your app
does not have still shows every part; the first time, a line in the log says so.

A painter draws all of the part's background. `vein.over(n)` keeps what the theme draws and paints on top of it, as for a
glint on a button. A theme is a value, so `e.with { t => t.parts.toggle_knob = SQUARE }` paints one place only.

`ui.Painted` has the size `w` and `h`, how far the part is `on`, `press` (both from 0 to 1, animated),
`hovered`, `disabled`, `loading`, where the finger came down (`touch_x`, `touch_y`), `index` among several, how dark it
is (`night`), and colors that are already right for that: `tint`, `on_tint`, `ink`, `faint`, `fill`, `surface` and
`outline`, with the theme's `radius`. `vein.part_of(p)` says which part it is, so one painter can serve several.
`vein.fill_rect` and `vein.stroke_rect` draw rectangles with round corners.

A look that answers the finger by itself is a painter wrapped in `vein.moves(n)`. It is called for every picture, with no
`draw`, and is told how far the part is pressed (`press`, on `theme.motion.touch`) and how many seconds ago the finger came
down (`touched`), was lifted (`let_go`), and the mouse came or went (`pointed`). Say `g.rest()` once all of it has arrived, and
it costs nothing until something happens again:

```blood
// A light that spreads from where the finger fell, for a quarter of a second. `App.paint` calls it for painter 3.
fn glow(mut g: ui.canvas.Ctx, p: ui.Painted) -> bool {
    vein.fill_rect(mut g, ui.Rect { x: 0.0, y: 0.0, w: p.w, h: p.h }, p.radius, p.fill)
    if p.touched < 0.25 { g.circle(ui.canvas.Pt.new(p.touch_x, p.touch_y), p.touched * 200.0, p.tint.with_alpha(0.3)) }
    if p.quiet(0.4) { g.rest() }
    true
}
```

`vein.Parts { button: vein.moves(3) }` gives it to every button. With Reduce Motion it stands as it is once all has arrived. The same painter goes under a control of your own: in the block
of anything in `vein.bare`, `s.paint(mut v, e, vein.moves(GLOW), 0)` draws on the box that is open, told how `s` is.

The parts: `button`, `icon_button`, `toggle_track`, `toggle_knob`, `slider_track`, `slider_fill`, `slider_thumb`,
`segment`, `tab_highlight`, `groove`, `progress_track`, `progress_fill`, `grabber`, `sheet`, `panel` (alerts, menus,
popovers), `toast`, `tab_bar`, `chip`, `badge`, `field`, `edge`, `card_frame` (what a card lies on while cards are
moved about) and `card_place` (where the card in the hand would land). For a part of your own that moves cards about,
`vein.card_part(mut v, e, .CardPlace, look, 1.0)` has the theme's painter draw on the box that is open. `card` is the
ground of a `vein.card`, a `card_link`, a `stat` and of a `section`'s rows: one painter gives them all the same frame.

A button style of your own is a painter too: `vein.ButtonSpec { style: .Own(SQUIGGLE) }`. It has the size and corners of a
bordered button, with your painting behind the words.

Painters are called in apps on phones and the web, and in `vein test`. The desktop loops `ui.run`, `run_app` and
`step_with` do not call them, so there every part has its ordinary look.

A theme holds no functions, only numbers: see [blood-bugs.md](design/blood-bugs.md) for why.

## The edge

Where a page goes under the header or the tab bar, it is blurred and thinned out into the page's color along one long,
eased curve: the soft scroll edge of iOS, measured against it. It runs from the screen's own edge to a little past the
bar, and the blur grows towards the edge from nothing. The head of a sheet or a cover has the same one. It is not there
while nothing is under the bar: it comes in as the page scrolls, without `draw` running. A list's section header
pinned under the bar is part of the bar's foot and stays sharp: the edge is cut where the header begins.

Where nothing can be blurred, the fade alone keeps the title clear: it holds the page's color as far as the bar's words
and eases out from there. That is so in a browser or on an iPhone or Mac where the person asks for less to show through,
while a phone or Mac saves power, and on Android with a graphics chip older than OpenGL ES 3.1 or with the Vulkan
painter.

A sheet's foot and rows that scroll sideways inside a card or a column have a shorter fade with no blur, whole at the cut
and following the box's corners. A row on a page has none, since it runs to the screen's own edge, and iOS draws nothing
at the sides either.

The Gallery's Edges page (under Lists) shows it beside two drawn with a gradient of the app's own, which blurs what
lies behind it with `ui.Gradient.soften`.

`theme.edge` is that look, for all of them at once:

| Field | |
|---|---|
| `form` | `.Auto` (under a bar a blur and a fade; a hairline under a page's header that is a window's), `.Fade` (no blur), `.Line`, `.Both` or `.Nothing` |
| `length` | 56. Under a bar the edge reaches six tenths of it past the bar; where a box cuts what scrolls (a row, a sheet's foot) the fade takes half |
| `strength` | How much of its color there is where it is strongest, from 0 to 1. Under a bar the strongest is just short of all of it |
| `blur` | 2.8: how far what is under a bar is blurred at the screen's edge, in points, under `.Auto`. 0 is the fade alone |
| `color` | An `Ink` to fill it with. `.None` is what lies under: the page, the sheet or the card |

```blood
vein.Theme { edge: vein.Edge { form: .Line } }                                  // hairlines and no fades
vein.Theme {}.only(.TabBar, vein.Only { edge: .Some(vein.Edge { length: 96.0 }) })  // the tab bar alone
vein.side_scroll(mut v, e.with { t => t.edge.form = .Nothing }, "tags", 560.0, 44.0) { mut v => tags(mut v) }  // one row
```

`.NavBar` is the header, `.TabBar` the tab bar and `.Sheet` a sheet. To draw it yourself, give `theme.parts.edge` a
painter ([above](#your-own-drawing-of-a-part)): `p.index` is the side it lies on (0 top, 1 bottom, 2 left, 3 right),
`p.fill` the color at its strength, and `p.w` by `p.h` the box, which reaches from that side as far as the fade does.
It comes in with the page as the others do, and is not blurred: to soften what lies behind a gradient of your
own, give `ui.Gradient` a `soften`.

## Text

`theme.text` holds the design, sizes and weights. Two of its fields are about text that wraps:

- `leading` is the room between lines: 1 is what Apple's text styles have, 0 the font's own height.
- `settled` keeps one short word from standing alone on the last line, as in Apple's apps.

A line that does not fit can be set smaller before it wraps or is cut: `font.shrinks(0.7)`, as SwiftUI's
`minimumScaleFactor`. The layout picks the largest size that fits, and while something moves it does not grow back, so
a size never goes down and up. `v.one_size()` on a container gives all such texts in it the size of the smallest.

Vein's own parts do this by two fields of `theme.text`: `figure_least` (0.7) for numbers, and `label_least` (0.85) for the
words of buttons, segments, tabs and the bars of sheets. Titles and running text never shrink. A segmented control whose
words do not fit even then keeps their size and scrolls sideways.

A word is not broken between its letters. A label of up to three words with one too long for its box shrinks as far as
its font lets it, and then keeps one line, cut with "…". Longer text wraps as before, and so do Chinese, Japanese and
Thai, which set no spaces, and a word of more than 30 bytes, which is an address or a code. A box that you fix at two
lines or more is still the host's to wrap.

## States

- **Disabled and loading** come from the `Env`: `vein.toggle(mut v, e.disabled(!s.online), ...)`,
  `vein.button(mut v, e.loading(s.saving), ...)`. A loading button shows a spinner and takes no touches.
- **Pressed** is how much a control darkens, fades or shrinks: `theme.state`.
  On a page that scrolls it shows once the finger has rested for 120 ms, so a scroll lights up nothing it begins on; a
  quicker tap is heard at once and shows it for a moment after. What stands over a page, such as a tab bar, shows it at
  once, and so does a mouse. A component of your own gets all this from `s.system.held`, which `e.held` is.
- **Hovered**, on a Mac, the web and an iPad with a pointer: what can be pressed, down to a row that lights under a
  finger, takes a step of `theme.state.hover`, 4%: a light ground gets darker, and dark ink, such as a filled key,
  lighter by as much. `vein.Theme { state: vein.States { hover: 0.0 } }` shows nothing, as SwiftUI does.
- **Focused**: the keyboard gets a ring. `colors.focus` colors it.

## Motion

Every component moves on a spring with a name in `theme.motion`. Change one and everything that uses it follows.

```blood
vein.Theme { motion: vein.Motion { slide: vein.spring(0.5, 0.4) } }   // thumbs, plates and lenses bounce more
vein.Theme { motion: vein.Motion {}.paced(1.5) }                      // everything 1.5 times as long
```

`vein.spring(seconds, bounce)` makes one, and `vein.springs(...)` one that comes and goes differently. With Reduce Motion
on, everything jumps to its end; you write nothing for that.

Vein's own springs, for parts of yours that should move like the rest:

| | For |
|---|---|
| `vein.instant_spring()` | What is tied to the pointer: hover, a press taking hold |
| `vein.snap_spring()` | Small controls answering a tap |
| `vein.settle_spring()` | The usual change of state |
| `vein.reflow_spring()` | Layout moving out of the way |
| `vein.glide_spring()` | Large surfaces: sheets, drawers, screens |
| `vein.morph_spring()` | One shape becoming another: a menu out of its button |
| `vein.pop_spring()` | A release with a little life in it |

Changing the spring for one kind or one place works like
any other field.

### A component's own animation

`vein.live` reads the number that moves a component: a toggle's knob (0 off, 1 on), a slider's thumb, and how far a
sheet, menu, alert, popover, toast or disclosure group is open (0 to 1). Call it where you draw the component, with the
same key.

```blood
let knob = vein.live(v, "wifi", .Toggle)
let on: f32 = if knob is .Some(k) { k.x } else { 0.0 }
```

`vein.drive` holds that number where you want it, as a finger would, and `vein.release` lets it spring on. This opens a
disclosure group as the page scrolls:

```blood
let down = v.scroll_offset("page")
if down > 0.0 { vein.drive(mut v, "more", .Disclosure, ui.clamp01(down / 120.0)) }
vein.row(mut v, e, "more", vein.Row { title: "More", tap: .Some(.Open(!s.open)), ends: .Open(s.open) })
vein.unfold(mut v, e, "more.inside", s.open) { mut v => ... }
```

A scroll view can also be moved from inside it, for a drag held near the edge of a page. `v.autoscroll(speed)` moves
it by `speed` points a second for as long as draws ask, and says how far down it is, so the dragged thing can be
kept under the finger. A scroll view that moved is drawn again, so that what you keep there follows it; where nothing
does, pass `false` last, `v.autoscroll(speed, false)`, and its moving costs no draw.

For a number from a finger, see "Gestures of your own" in [components.md](components.md).

### Your own numbers, and what comes after

```blood
let a = vein.animate(mut v, "fill", s.volume, e.theme.motion.settle)
if a.arrived { v.answer(.Filled) }       // true in the one draw in which it got there
```

`vein.clock(mut v, name, running)` counts seconds while `running`. With it:

```blood
// A shake, in keyframes.
let t = vein.clock(mut v, "shake", s.wrong)
let x = vein.keyframes(t, [vein.Key { at: 0.0, value: 0.0 }, vein.Key { at: 0.08, value: -10.0 }, vein.Key { at: 0.16, value: 8.0 }, vein.Key { at: 0.26, value: 0.0 }])

// Stagger: each row starts a little after the one above.
let since = vein.clock(mut v, "rows", s.shown)
for i in 0..3u64 {
    let p = vein.after(since, i.to_f32() * 0.04, e.theme.motion.reflow)
    ...
}
```

`vein.after(t, delay, spring)` is also how to run steps one after another. A running clock redraws every frame, so stop
it when what you show is done.

### Appear, disappear, change

```blood
fn swing(p: f32) -> vein.Pose { vein.Pose { dx: (1.0 - p) * -60.0, scale: 0.8 + 0.2 * p, opacity: p } }

vein.appear(mut v, e, "card", s.shown, vein.Appear { pose: .Some(swing), delay: 0.1 }) { mut v => ... }
vein.swap(mut v, e, "steps", s.step, vein.Appear { pose: .Some(vein.from_right) }) { mut v, n => ... }
```

`appear` is for one piece that comes and goes; call it also while `shown` is false, so that it can leave. `swap` is for
content that changes: the old leaves as the new comes. A `Pose` says where the thing is when `p` of the way there.
`vein.fade`, `rise`, `fall`, `from_left`, `from_right` and `pop` come with it.

### From one place to another, and layout

- Give two things the same name with `v.shared("photo")`, right after each. When one takes over from the other, on the
  same page or the next, it grows out of where the other was.
- `ui.Style { animate: true }` moves a box to its new place when the layout changes, and `v.spring_size()` after a box
  with a fixed size grows and shrinks it there. Rows in a `section` and a `list` do this by themselves.

## Where a finger counts

A control smaller than 44 points answers to 44, where nothing else is under the finger. Nothing looks larger, a
neighbor never loses a touch, and a panel over a control still shields it. TalkBack is told of a control as at least
48 points, which Android asks, and finds it that far around.

In a `list` with `ripple: true`, `r.pressed` says how far a row is under a finger and `r.touch_x`, `r.touch_y` where,
for a ripple of your own. Without it `r.pressed` is 0 or 1 and a press never runs `draw`.

## What each component lets you change

`vein.Theme` fields, by component. Every component also follows `text`, `colors`, `motion` and `state`, and takes
`vein.Only` for its kind, `e.with` for one place, `e.disabled` and `e.loading`.

| Component | Size and shape | Color | Motion | Your own drawing |
|---|---|---|---|---|
| `button`, `button_row` | `size.button*` (height, padding, text), `shape.control`, `shape.outline` | `tint`, `fill`, `on_tint`, `danger`, `key_light` | `press`, `touch` | `parts.button`, `.Own(n)` |
| `icon_button` | `size.icon_button`, `size.icon_button_symbol`, `shape.bar` | `primary` | `press` | `parts.icon_button` |
| `action_button` | `size.fab`, `size.fab_symbol`, `shape.fab`, `shadows.float` | `fab`, `on_fab` | `touch`, `press` | — |
| `pressable` | your `ui.Box`, `state.press_shrink` | your box, `pressed` | `touch` | your own body |
| `toggle` | `size.switch_*`, `shape.control` | `switch_on`, `switch_off`, `knob` | `slide`, `travel` | `parts.toggle_track`, `parts.toggle_knob` |
| `slider` | `pulse`, `size.slider_h` | `tint`, `tick`, `primary` | `follow`, `lift` | `parts.slider_track`, `parts.slider_fill`, `parts.slider_thumb` |
| `stepper` | `size.stepper_*`, `shape.control` | `groove`, `fill_pressed` | `settle`, `touch` | `parts.groove` |
| `picker` | `size.segmented_*`, `shape.control`, `shadows.plate` | `groove`, `plate` | `slide`, `snap` | `parts.groove`, `parts.segment` |
| `picker`, `swatches` | `size.swatch`, `size.check` | `tint` | `mark` | — |
| `text_field`, `field`, `text_editor` | `size.field_h`, `size.field_pad`, `shape.inner` | `field`, `field_edge`, `field_focus`, `danger` | — | `parts.field` (`text_field` only) |
| `search_field` | `size.search_h`, `shape.control` | `field`, `secondary` | `mark` | `parts.field` |
| `progress_view`, `activity`, `gauge` | `pulse`, `size.activity`, `size.gauge` | `tint`, `tick`, a gauge's words `primary` and `secondary` | `reflow` | `parts.progress_track`, `parts.progress_fill` |
| `chip` | `size.chip_*`, `shape.control`, `state.chip_shrink` | `fill`, `tint`, `chip_chosen`, `on_chosen` | `settle`, `touch` | `parts.chip` |
| `badge` | `size.badge`, `size.badge_text` | `danger`, `white` | — | `parts.badge` |
| `reading` | `size.reading`, `size.reading_unit` (or its own `size`) | `primary` or its `ink`, `secondary` | `reflow` | — |
| `rating`, `skeleton` | `size.star`, `shape.skeleton` | `yellow`, `fill` | — | — |
| `wheel_picker` | `size.wheel_*`, `shape.wheel`, `text.title2`, `pulse` (the scale of a lone wheel of amounts) | `primary`, `wheel`, `tint`, `tertiary`, `tick` | `reflow`, `spin` | — |
| `date_picker`, `week_strip` | `size.day`, `size.day_text`, `size.touch`, `shape.control`, `pulse` (marks, today’s ring), `text.title3`, `text.footnote`, `text.caption` | `primary`, `secondary`, `tertiary`, `tint`, `on_tint`, `tick`, `run`, `fill_pressed` | `mark`, `turn` | — |
| `toast` | `size.toast_h` | `panel`, `tint` | `toast` | `parts.toast` |
| `sheet` | `size.sheet_*`, `size.grabber_*`, `shape.panel`, `text.headline`, `edge` | `sheet`, `grabber`, `dim` | `sheet` | `parts.sheet`, `parts.grabber`, `parts.edge` |
| `alert`, `confirmation_dialog`, `popover` | `size.alert_w`, `shape.panel` | `panel`, `panel_fill`, `dim` | `alert`, `point`, `appear` | `parts.panel` |
| `menu` and its like | `size.menu_*`, `shape.menu`, `shadows.panel` | `panel`, `panel_fill`, `line` | `droplet`, `follow` | `parts.panel` |
| `navigation`, `screen` | `size.nav_bar`, `size.bar_symbol`, `shape.control`, `edge` | `background`, `primary` | `settle` | `Bar`'s slots, `parts.edge` |
| `tab_view` | `size.tab_*`, `shape.bar`, `shape.tab_fill`, `shape.tab_joined`, `shadows.float`, `edge` | `tab_bar`, `tab_plate`, `tab_rest`, `tab_chosen`, `tab_mark` | `slide`, `press` | `parts.tab_bar`, `parts.tab_highlight`, `parts.edge` |
| `row` and `cell` that open or lead on | — | `primary`, `tertiary` | `reflow` | a `cell` of your own |
| `list`, `section`, `row` | `rows`, `space.row`, `shape.card` | `card`, `pressed`, `line` | `reflow` | `parts.card`, your own rows |
| `board.grid` | `size.card_*`, `space.group`, `shape.card`, `shadows.float` | `card`, `fill` (the key), `tint` (the light, the card in the hand, its place) | `lift`, `settle`, `reflow`, `sheet` | `card_frame`, `card_place` |
| charts | your size; a gauge `size.gauge` and `pulse` (its ticks) | each series' `Ink`, `line`, `tick`, `secondary`, `tertiary` | `grow`, `reflow` | — |

What stays fixed: the padding and gaps inside sheets, alerts, menus and bars, which were measured from iOS 27, and the
size of the text in a gauge.
