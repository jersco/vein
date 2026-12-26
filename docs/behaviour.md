# Behaviour without a look

`vein.bare` is what Vein's controls do, with nothing of how they look. You draw every box; touch, the mouse, the
keyboard, the focus ring, the screen reader's words and the numbers that move come with it. Vein's own controls are made
of the same calls, so yours behaves as they do.

Use it when the theme, a painter and the other ways of [styling.md](styling.md) do not reach what you want to draw.

## What your block is told

Every behaviour hands your block a `vein.bare.State`, written `{ mut v, move s => .. }`. The names are the same
everywhere, and are those of a grid's `board.CardAt`: what is so is a `bool`, what moves is a `ui.Slide`.

| Field | |
|---|---|
| `s.on` | on, ticked or chosen |
| `s.pressed` | a finger, the mouse or a key holds it |
| `s.lifted` | a finger carries it |
| `s.focused` | the keyboard is here and it should show |
| `s.disabled`, `s.busy` | from the `vein.Env` |
| `s.open`, `s.invalid`, `s.active` | for menus, fields and the lines of a list |
| `s.value` | the value of a range |
| `s.at`, `s.press`, `s.lift` | live numbers from 0 to 1: how far it is along, pressed and in the hand |
| `s.hovered(mut v)` | the mouse is over it |

The live numbers move your boxes with `View.follow` and `View.follow_last`, and `draw` does not run while they move.
`s.hovered` is a call because asking costs: `draw` then runs when the mouse comes and goes.

Your app owns every value. A behaviour keeps only what is passing, such as a finger or a highlight.

## A press

`vein.bare.press` is anything that can be pressed. The words are what a screen reader says; what you write inside that
is in them is not said again, and buttons inside work by themselves.

```blood
let ground = v.style(ui.Style { bg: .Some(ui.Color.from_rgb(0x222222u32, 1.0)), radius: 4.0 })
vein.bare.press(mut v, e, "go", "Start the run", ui.Box { pad: ui.Insets.all(12.0), style: ground }, .Start) { mut v, move s =>
    vein.span(mut v, e, "label", if s.pressed { "GO!" } else { "Start the run" }, .Headline, .White)
}
```

The box is as high as what you draw unless it says otherwise. Its style is the ground that is pressed: the focus ring
follows its corners, and the mouse tints it. Leave the style out and there is no ground.

A `vein.bare.PressSpec` after the message says what else it does:

| | |
|---|---|
| `give: 0.04` | it loses that much of its size under a finger |
| `dim: 0.4` | how faint it is while disabled |
| `on: .Some(s.sweet)` | it is chosen or not, as a filter is, and a screen reader says so |

`vein.pressable` is this with the theme's give and faintness.

## A switch and a tick

`vein.bare.toggle` is on or off. A press anywhere in its box turns it over, as do the space and enter keys, and a screen
reader hears a switch and its setting. `send` gets what it is to be, and your app keeps `on`.

In your block, `s.swipe(mut v)` says which box a finger may drag sideways, and `s.thumb(mut v)` which one moves.

```blood
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", ui.Box {}, s.wifi, { on => .Wifi(on) }) { mut v, move s =>
    v.col("track", ui.Box { w: .Fixed(52.0), h: .Fixed(32.0), pad: ui.Insets.all(2.0) }) { mut v =>
        s.swipe(mut v)
        v.col("thumb", ui.Box.fixed(28.0, 28.0)) { mut v =>
            s.thumb(mut v)
            vein.span(mut v, e, "knob", if s.on { "I" } else { "O" }, .Headline, .Primary)
        }
    }
}
```

The thumb is declared where it stands while off and goes `travel` points along. A finger that drags it is felt as it
passes the middle, and where it lets go is sent. Right to left both go the other way.

`vein.bare.ToggleSpec` says the rest: `travel` (20 points: a track of 52, a thumb of 28 and 2 round it need that),
`says: .Tick` for a box that is ticked, `drawn: true` where `draw` is to run while the thumb moves and `s.value` says
where it is, and `give`, `dim` and `lit` as a press has them.

`vein.toggle` and `vein.check` are made of it. `vein.toggle_look(mut v, e, s)` and `vein.check_look(mut v, e, s)` draw
Vein's switch and box from your `s`.

### The head of what opens

With `says: .Opens` a toggle is the head of a section, a question or a folder: a screen reader hears it as collapsed or
expanded, `s.open` says which, and `s.at` goes from 0 to 1 with what `vein.unfold` opens under it.

```blood
vein.bare.toggle(mut v, e, "faq", "Shipping", ui.Box { h: .Fixed(44.0) }, s.faq, { on => .Faq(on) }, vein.bare.ToggleSpec { says: .Opens }) { mut v, move s =>
    v.row("head", ui.Box { h: .Fill, align: .Center, gap: 8.0 }) { mut v =>
        vein.span(mut v, e, "sign", if s.open { "−" } else { "+" }, .Headline, .Secondary)
        vein.span(mut v, e, "title", "Shipping", .Body, .Primary)
    }
}
vein.unfold(mut v, e, "answer", s.faq) { mut v => vein.text(mut v, e, "words", "Two days.", .Body, .Secondary) }
```

## A value between two ends

`vein.bare.range` is a slider. A finger or the mouse drags the thumb from anywhere in its box, or taps the track to
send it there, and the arrow keys and a screen reader step it, with a knock at the ends and a tick at each step. Your block's boxes stand on top of each other in the
box: `s.thumb(mut v)` says which one moves, `s.fill(mut v)` which one grows with it, both declared at the start.

```blood
vein.bare.range(mut v, e, "volume", "Volume", ui.Box { h: .Fixed(44.0) }, s.volume, { x => .Volume(x) }) { mut v, move s =>
    v.col("line", ui.Box { h: .Fill, justify: .Center }) { mut v =>
        v.col("fill", ui.Box { w: .Fixed(14.0), h: .Fixed(4.0), style: blue }) { mut v => s.fill(mut v) }
    }
    v.col("knob", ui.Box { w: .Fixed(28.0), h: .Fill, justify: .Center }) { mut v =>
        s.thumb(mut v)
        vein.shape(mut v, "dot", .Fixed(28.0), .Fixed(28.0), e.color(.Accent), .Capsule, 0.0)
    }
}
```

`vein.bare.RangeSpec` says the rest: `range` (a `vein.Range`), `thumb` (how wide yours is, 28), `said` (what a screen
reader takes the value for, without it the percent), `drawn: true` where `draw` is to run while it moves and `s.pos`
says where the thumb is, `keeps_direction: true` for one that stays from the left in a right-to-left app, and `dim`.
Everywhere else it grows to the left there.

`vein.slider` is made of it. `vein.slider_with(.., [.Thumb])` draws a thumb or a line of your own on Vein's, and
`vein.slider_look(mut v, e, s)` draws Vein's from your `s`.

## Steps

`vein.bare.stepper` is a number with a step down and a step up: pressed once, or held to go on, faster after a second.
`st.less` and `st.more` are the two steps, wherever you put them, each with its own `State`; at an end a step is
disabled.

```blood
vein.bare.stepper(mut v, e, "guests", "Guests", ui.Box { w: .Fixed(96.0) }, s.guests, { n => .Guests(n) }) { mut v, move st =>
    v.row("steps", ui.Box { gap: 8.0 }) { mut v =>
        st.less(mut v, e, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "−", s.pressed) }
        st.more(mut v, e, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "+", s.pressed) }
    }
}
```

It takes a `vein.StepSpec` as `vein.stepper` does, which is made of it.

## One of several

`vein.bare.choose` is a row of segments or a tab bar, and anything else where one of a few is chosen. `c.option(..)` is
a place, pressed and read out as its words, wherever you put it; `s.on` is for the one that looks chosen. For places
side by side, `c.swipe(mut v)` lets a finger drag the thumb to another one, which is chosen when it lets go, and
`c.thumb(mut v, step)` says which box is the thumb: declared at the first place, `step` points from one to the next.
`c.sweep(mut v)` instead chooses each place as the finger passes onto it, as over stars or swatches.

```blood
vein.bare.choose(mut v, e, "pace", ui.Box { h: .Fixed(40.0) }, 3, s.pace, { i => .Pace(i) }) { mut v, move c =>
    c.swipe(mut v)
    v.row("under", ui.Box { h: .Fill }) { mut v =>
        v.col("thumb", ui.Box { w: .Fixed(100.0), h: .Fill, style: blue }) { mut v => c.thumb(mut v, 100.0) }
    }
    v.row("all", ui.Box { h: .Fill }) { mut v =>
        for i in 0u64..3u64 {
            c.option(mut v, e, i, PACES[i], ui.Box { w: .Fixed(100.0), h: .Fill, align: .Center, justify: .Center }) { mut v, move s =>
                vein.span(mut v, e, "label", PACES[i], .Body, if s.on { .White } else { .Primary })
            }
        }
    }
}
```

`vein.bare.ChooseSpec { drawn: true }` is for a thumb you place yourself from `c.place(mut v)`, which then has `draw`
run while it moves. `c.lit(mut v)` is the place that looks chosen and `c.lifted(mut v)` whether a finger has the thumb.

`vein.picker`'s segments are made of it.

## A field

`vein.bare.field` is a field that is typed in. Your block draws the label, the box and the message, and says where the
text is with `f.input`: the system's own text entry, with the keyboard for what it holds, autofill, Return going on to
the next field of a form, and its name for a screen reader, which is an argument of `f.input` so that it cannot be left
out. A block that never says `f.input` fails a test and says so on the console.

```blood
vein.bare.field(mut v, e, "email", ui.Box { gap: 4.0 }, vein.bare.FieldSpec { holds: .Email, wrong: email_wrong(s.email) }) { mut v, move f =>
    vein.span(mut v, e, "label", "Email", .Footnote, .Secondary)
    let look = v.style(ui.Style { bg: .Some(if f.focused { white } else { grey }), pad: ui.Insets.xy(12.0, 12.0) })
    f.input(mut v, e, "Email", "", s.email, ui.FieldSpec { h: .Fixed(44.0), style: look }) { move x => .Email(move x) }
    if f.invalid { vein.span(mut v, e, "wrong", email_wrong(s.email), .Footnote, .Red) }
}
```

The block is told in a `vein.bare.Field`: `f.focused`, `f.invalid` (somebody has typed there and left, or has tried to
send, and `wrong` says something), `f.disabled` and `f.shown`. While it is wrong, a button with `sends:` sends nothing.
For a password, `f.reveal(mut v, e)` makes a box the button that shows it, and `f.field()` is the field for
`View.takes_focus` and `View.field_state`. `v.caret(key)` and `v.claim_keys(key, ..)` find it by the box's key.

`vein.field` and `vein.text_field` are made of it.

## A row pulled aside

`vein.bare.swipe` is a row with buttons behind it, or one that is only pulled off. `actions` says what there is to do
and what each sends; how a button looks is yours. Two things go in your block: `w.button(mut v, e, i, box)` is the button
of `actions[i]`, drawn while it is in sight, and `w.row(mut v)` in a box of your own says that this is the row that
moves.

```blood
let acts: [vein.RowAction<Msg>; 2] = [vein.RowAction { words: "Pin", swipe: .Leading, msg: .Pin(id) }, vein.RowAction { words: "Delete", msg: .Delete(id) }]
vein.bare.swipe(mut v, e, "note", ui.Box {}, acts) { mut v, move w =>
    for i in 0..2u64 {
        let ground = v.style(ui.Style { bg: .Some(if i == 0 { blue } else { red }) })
        w.button(mut v, e, i, ui.Box { style: ground }) { mut v, move s =>
            vein.span(mut v, e, "what", if s.on { "Let go" } else { acts[i].words }, .Body, .White)
        }
    }
    v.col("row", ui.Box { pad: ui.Insets.all(16.0) }) { mut v =>
        w.row(mut v)
        vein.span(mut v, e, "words", "Buy milk", .Body, .Primary)
    }
}
```

A button's block is told in a `vein.bare.State`: `s.value` how much of it shows, from 0 to 1, `s.on` that a long pull
has it, `s.pressed`, `s.focused`. Your block is told in a `vein.bare.Swipe`: `w.x` and `w.value` say how far the row is
pulled aside, above zero toward the end of its line.

A finger pulls the row aside and it rests open; all the way across chooses the outermost button; touching elsewhere
closes it. Right to left it all goes the other way. A screen reader has the actions on the shut row. The keyboard opens
and closes it with Shift+F10 or the menu key, and Tab goes on to its buttons. `vein.SwipeSpec` says how it feels.

With `vein.SwipeSpec { away: true }` there are no buttons: the row is pulled off to a side that has an action, far
enough or with a flick, goes on out and sends it, and your app takes it away; what your app keeps, as when it asks first
and the answer is no, comes back by itself. This is how a toast is dismissed. The
keyboard then only sets `w.asked`: show a menu of your own if it should do something.

`vein.swipe_row` and the actions of a `vein.row`, a `vein.cell` and a `vein.list` are made of it.

## Something that opens

`vein.bare.layer` is anything that opens over the page: a sheet, a card by a button, a question, a page over the whole
window, a message at the foot. Your app keeps whether it is open. You draw what is behind it and what is in it; the
layer keeps the rest: it lies on top of what opened before it, the keyboard and a screen reader stay in it and go back
as it closes, and a touch or click outside, Escape, Android's Back and a reader's Dismiss send your message.

```blood
vein.bare.layer(mut v, e, "filters", s.open, .Some(.Closed), vein.bare.LayerSpec { stands: .Foot }) { mut v, move o =>
    let dim = v.style(ui.Style { bg: .Some(shadow), pad: ui.Insets.zero() })
    v.rect("shade", ui.Box { h: .Fill, style: dim })
    v.follow_last(o.at, [ui.Stop { at: 0.0, opacity: 0.0 }, ui.Stop { at: 1.0 }])
    v.decorative()
    let ground = v.style(ui.Style { bg: .Some(white), radius: 4.0, corners: .Rounded })
    o.panel(mut v, e, ui.Box { style: ground }) { mut v, move p =>
        p.pull(mut v)
        p.inside(mut v, ui.Box { pad: ui.Insets.all(20.0) }) { mut v => filters(mut v, e) }
    }
}
```

The message is `.None` for one that nothing but the app closes. The block is asked **only while it is open**. Once your
app says it is not, what was drawn last goes by itself, as `o.at` runs back to 0: move your boxes with `v.follow`, do
not read where they are, and make the styles they need inside the block.

`vein.bare.LayerSpec` says what kind it is:

| | |
|---|---|
| `stands:` | where the panel goes: `.Middle`, `.Foot`, `.Window`, `.By(rect)` |
| `holds:` | what cannot be reached behind it: `.All` (a sheet, a question), `.Touch` (a menu), `.Nothing` (a message) |
| `kept: true` | only the app closes it. Escape and Back still reach a `v.on_back(msg)` said in the block: say something there, or a person is stuck |
| `motion:`, `fades:` | how `at` moves, and whether it still does with less motion asked for |
| `here: true` | what the app declares after it lies over it |
| `half:` | for a panel at the foot: how much of it is seen where it rests first |

What the block is told, in a `vein.bare.Layer`:

| | |
|---|---|
| `o.at` | from 0, gone, to 1, there. At the foot it is how much is in sight, and a finger moves it |
| `o.came` | goes to 1 with `at` and stays: for what happens only on the way in |
| `o.pulled` | how far a finger has pulled a `.Window` one away: follow it |
| `o.lifted` | a finger pulls it |
| `o.left` | they have just asked to leave, for one whose open you keep in the view |
| `p.from_x`, `p.from_y` | in `panel`'s block, the point it comes out of: grow from there |

**The panel.** `o.panel` puts a box where `stands` says, never past the window, the system's bars or the keyboard, also
with large text and after the phone is turned, and it is a dialog to a screen reader. What is in it is stacked, as in a
`v.stack`. `p.inside` is the part that scrolls when the window has less room than it wants; it lies directly in the
panel, wherever you call it, and at the foot what is last in it can be scrolled clear of the home indicator.

**Standing by something.** Keep the rect you opened from, such as `vein.System.pressed`. The panel goes where that
control goes as the page scrolls or the window changes. When the control is gone, the panel stays where it was, within
the window; close it then if it was about the control.

**One on another.** A menu in a sheet, a question over a sheet: a touch outside, Escape, Back and Dismiss close the one
on top, and the keyboard goes back one step.

**Pulling it away.** `p.pull(mut v)` says which box a finger takes it by: down at the foot and over the whole window. `p.covers(mut v)` in that box keeps a tap there from what scrolls under it, for a head the body goes under.
A list in that box takes the finger in turns with it: the list scrolls to its top and then the panel comes, without
lifting.

`p.focus(mut v)` gives the field declared last the keyboard as it opens. `p.tells(mut v, words, kind, urgent)` says the
words of a message that holds nothing, which a screen reader would not notice otherwise. `vein.bare.held(mut v)` is what
a held finger, or the Menu key, did to a box: `.Began(rect)` is where to open from.

Opened from a right-to-left place, the panel is laid out right to left. An `x` of your own in `v.follow` is yours to
mirror.

`vein.sheet`, `vein.cover`, `vein.alert`, `vein.prompt`, `vein.confirmation_dialog`, `vein.toast`, `vein.popover` and
`vein.viewer` are made of it.

## Something looked at closely

`vein.bare.zoom` is a place two fingers pinch: a photo, a map, a drawing. One finger drags it once it is zoomed in, and a
second tap zooms in where it lands and out again. `z.content` holds what the fingers move; what else your block draws
lies over it and stays where it is.

```blood
vein.bare.zoom(mut v, e, "map", ui.Box { h: .Fixed(300.0) }) { mut v, move z =>
    z.content(mut v) { mut v => plan(mut v, e) }
    v.col("badge", ui.Box { pad: ui.Insets.all(8.0) }) { mut v =>
        v.follow(z.at, [ui.Stop { at: 1.0, opacity: 0.0 }, ui.Stop { at: 1.3 }])
        vein.text(mut v, e, "how", "Zoomed in", .Footnote, .Secondary)
    }
}
```

The block is told in a `vein.bare.Zoom`: `z.at` is how many times as large it is, 1 at rest, and moves with the fingers
without `draw`. `vein.bare.ZoomSpec { most: 4.0, turns: false }` says how far it goes, and whether two fingers turn it too.

`vein.zoomable` is made of it, and `vein.viewer` of that.

## Rows that change places

`vein.bare.reorder` is rows that are held, dragged and dropped. `send` gets the place a row came from and the place it
goes to, and your block draws row `i`:

```blood
vein.bare.reorder(mut v, e, "steps", s.steps.len(), { from, to => .Move(from, to) }) { mut v, i, move s =>
    let ground = v.style(ui.Style { bg: .Some(if s.lifted { raised } else { page }) })
    v.col("step", ui.Box { pad: ui.Insets.all(16.0), style: ground }) { mut v =>
        vein.span(mut v, e, "words", s.steps[i], .Body, .Primary)
    }
}
```

`s.lifted` while the row is carried or on its way to its place, `s.value` from 0 to 1 as it comes up into the hand,
`s.active` while any row is up, `s.focused` while the keyboard is on it. What is carried is drawn over the others, the
others make room on springs, and no `draw` runs for the finger until it passes a neighbour.

A screen reader has "Move up" and "Move down" on every row. With the keyboard in a row, Option+Up and Option+Down move
it; a row with nothing to press is a stop of the Tab key. The keyboard and the screen reader's cursor go with the row,
so that the same key again moves the same row. For a part of your own that moves things by key or by name, `v.key` and
`v.spoken_action` take the id to go to.

`vein.reorder` is made of it.

## A row wider than its place

`vein.bare.strip` is a row that a finger or a mouse drags sideways. A flick glides on as a list's does, and it springs
back from past either end. Right to left it starts at the right.

```blood
vein.bare.strip(mut v, e, "scopes", ui.Box { h: .Fixed(44.0), gap: 8.0 }) { mut v, move s =>
    for i in 0..names.len() { chip(mut v, e, i, names[i]) }
}
```

`s.at` is how far it is scrolled, in points, as a slide your own boxes can follow with no `draw` (a fade at an end, an
arrow), and `s.most` the most it can be. Give several strips one `View.slide` after the box and they move together.

`vein.side_scroll`, `vein.scroll_row` and the sideways columns of `vein.table` are moved as it is.

## Cards of a grid

`board.bare.grid`, after `vein add board`, is the same for cards in columns and rows: your block draws every part and is
told how it is in a `board.CardAt`. See [With no look at all](components.md#with-no-look-at-all).

## One part of your own

`vein.toggle_with` is `vein.toggle` with the parts you name drawn by you, as `board.Grid.own` does for a grid's cards:
`.Track`, `.Thumb` or both. `s.part` says which is asked for. The track is the switch's box, the thumb a box of the
knob's size that goes where the knob goes. The rest stays Vein's, and `_look` draws Vein's part from the same `s`, to
keep it and add to it.

```blood
vein.toggle_with(mut v, e, "wifi", "Wi-Fi", s.wifi, { on => .Wifi(on) }, [.Thumb]) { mut v, move s =>
    vein.toggle_look(mut v, e, s)
    vein.image(mut v, e, "tick", "checkmark", 14.0, .Primary)
}
```
