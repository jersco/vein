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

`vein.bare.range` is a slider. A finger or the mouse on its box or beside the thumb moves it, as do the arrow keys and
a screen reader, with a knock at the ends and a tick at each step. Your block's boxes stand on top of each other in the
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
enough or with a flick, goes on out and sends it, and your app takes it away. This is how a toast is dismissed. The
keyboard then only sets `w.asked`: show a menu of your own if it should do something.

`vein.swipe_row` and the actions of a `vein.row`, a `vein.cell` and a `vein.list` are made of it.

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
