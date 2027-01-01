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
| `hint: "Shows the steps"` | said after the words: what the press does, where they do not say it |
| `sinks: 2.0` | what you draw goes down that many points under a finger |
| `painter: vein.moves(3), index: 1` | `App.paint` draws the ground, see [styling.md](styling.md#your-own-drawing-of-a-part) |
| `refused: true` | it shakes its head under a finger and still sends, so that your app can say why; disabled too, it sends nothing |

`vein.shakes(mut v, "wrong", s.wrong)` has any box that is open shake its head once as `s.wrong` turns true.

`vein.pressable` is this with the theme's give and faintness. Vein's buttons, chips, links and keys are all made with
the calls here.

A key can press too: `vein.bare.shortcut(mut v, "cmd+s", .Save)` sends the message wherever the keyboard is, while it
is declared. It is what `vein.commands` and the keys of a menu's lines are made of. An alert or a sheet over the page
holds it back.

### Where a block is one box too many

`vein.bare.press_area` is what is pressed, as one box among yours: you draw under it and over it. `press_state`, asked
before it, says how it is, for a ground that depends on that.

```blood
v.stack("go", ui.Box.fixed(44.0, 44.0)) { mut v =>
    let s = vein.bare.press_state(mut v, e, "key")
    v.col("face", ui.Box { w: .Fill, h: .Fill, style: ground }) { mut v =>
        v.decorative()
        v.follow(s.press, [ui.Stop { at: 0.0 }, ui.Stop { at: 1.0, scale: 0.92 }])
    }
    vein.bare.press_area(mut v, e, "key", "Add a bed", .Fill, .Fill, v.style(e.unseen()), .Add)
}
```

Its `vein.bare.AreaSpec` says what else it is: `on:` chosen or not, `switch:` on or off, `hint:` words said after,
`busy:` waiting, and `off:` whether it takes no press, which without it is what the `vein.Env` says. For a button that
is already made, `vein.bare.also_says` adds the same to what was declared last:

```blood
vein.button(mut v, e, "page", "3", .Page(2))
vein.bare.also_says(mut v, vein.bare.AreaSpec { on: .Some(true), hint: "Page 3" })
```

### A key that is held

`vein.bare.hold` is a walkie-talkie's key: `starts` as a finger has held it, `ends` when it lets go. Without a message
for a tap, a tap turns it on and the next turns it off, and a screen reader hears a switch. `s.on` is whether it is
running, `s.pressed` whether a finger is on it. Disabled while a finger holds it, it lets go and sends `ends`.

```blood
v.stack("talk", ui.Box.fixed(56.0, 56.0)) { mut v =>
    let s = vein.bare.hold(mut v, e, "go", "Talk", v.style(e.unseen()), .None, .Some(.Talk), .Some(.Done))
    v.col("in", ui.Box { w: .Fill, h: .Fill, align: .Center, justify: .Center }) { mut v =>
        v.decorative()
        vein.span(mut v, e, "say", if s.on { "Listening" } else { "Talk" }, .Headline, .Primary)
    }
}
```

### Files dragged onto it

`vein.bare.takes_drops`, asked first in a box, makes it take files, words and links. `s.at` is 1 while something it
takes is held over it and -1 while something it refuses is. Put a `press_area` over your drawing for the picker.

```blood
v.stack("photos", ui.Box { h: .Fixed(120.0) }) { mut v =>
    let s = vein.bare.takes_drops(mut v, e, ["public.image"], { move got => .Added(move got.files) })
    v.col("glow", ui.Box { w: .Fill, h: .Fill, style: glow }) { mut v =>
        v.decorative()
        v.follow(s.at, [ui.Stop { at: -1.0, opacity: 0.0 }, ui.Stop { at: 0.0, opacity: 0.0 }, ui.Stop { at: 1.0 }])
    }
    vein.bare.press_area(mut v, e, "open", "Choose photos", .Fill, .Fill, v.style(e.unseen()), .Pick)
}
```

### A key that copies

`vein.bare.shows_copied(mut v, s.copied.at("command"))` is true for two seconds after a copy, as `vein.copy_button`'s
check mark shows: draw your own with it and a `press_area` whose `hint` is "Copied".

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
        vein.shape(mut v, "dot", .Fixed(28.0), .Fixed(28.0), e.accent(), .Capsule, 0.0)
    }
}
```

`vein.bare.RangeSpec` says the rest: `range` (a `vein.Range`), `thumb` (how wide yours is, 28), `said` (what a screen
reader takes the value for, without it the percent), `by` (how far a key or a screen reader steps one without steps,
without it a hundredth), `drawn: true` where `draw` is to run while it moves and `s.pos` says where the thumb is,
`keeps_direction: true` for one that stays from the left in a right-to-left app, and `dim`.
Everywhere else it grows to the left there.

`vein.slider` is made of it, and so are the strips of `vein.color_panel`. `vein.slider_with(.., [.Thumb])` draws a
thumb or a line of your own on Vein's, and `vein.slider_look(mut v, e, s)` draws Vein's from your `s`.

A value that is only read is `vein.bare.progress`, which `vein.progress_view` is made of: nothing to press or drag, a
screen reader hears the words and the percent as one thing, and `s.fill(mut v)` makes your box grow to the value with
no `draw`, from the right in a right-to-left app. Words of yours that say the same as its words are `v.decorative()`.

```blood
vein.bare.progress(mut v, e, "up", "Upload", ui.Box { h: .Fixed(8.0), style: track }, s.done) { mut v, move s =>
    v.col("fill", ui.Box { w: .Fixed(0.0), h: .Fill, style: blue }) { mut v => s.fill(mut v) }
}
```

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

Where the block is one box too many, `vein.bare.choice` is the same in the box that is open: each place is
`c.area(mut v, e, i, words, look)` as all of a box of your own in it, with your drawing before or after. Give it
`vein.bare.ChooseSpec { thumb: false }` where nothing moves under the chosen one.

```blood
v.row("stars", ui.Box { w: .Hug }) { mut v =>
    let c = vein.bare.choice(mut v, e, 5, s.stars - 1, { i => .Stars(i + 1) }, vein.bare.ChooseSpec { thumb: false })
    c.sweep(mut v)
    for i in 0..5 {
        v.stack_ix(i, ui.Box.fixed(44.0, 44.0)) { mut v =>
            let star = c.area(mut v, e, i, "${i + 1} stars", ui.StyleId.none())
            vein.span(mut v, e, "star", if i < s.stars { "★" } else { "☆" }, .Title, .Primary)
            v.decorative()
        }
    }
}
```

`vein.picker`'s segments, `vein.rating` and `vein.color_picker` are made of it. A day of a calendar and a card of
`vein.choices` share nothing with the others, so they are a `press_area` each, with `on:` and `many:`.

## A wheel

`vein.bare.wheel` is choices on a wheel that snaps: a finger turns and flicks it, a press above or below the middle
turns it by one, and to the keyboard and a screen reader it is one value. `s.value` is where it is, in choices, and
your block draws what is there. `vein.wheel` and the time, date and duration pickers are made of it.

```blood
v.stack("hours", ui.Box { h: .Fixed(200.0) }) { mut v =>
    vein.bare.wheel(mut v, e, "Hour", "${s.hour}", 24, s.hour, vein.bare.WheelSpec { line: 40.0, round: true }, { h => .Hour(h) }) { mut v, move s =>
        let first = std.f32.floor(s.value).to_i64() - 2
        for k in first..first + 6 {
            let hour = ((k % 24 + 24) % 24).to_u64()
            v.col_ix((k - first).to_u64(), ui.Box { h: .Fill, justify: .Center, align: .Center }) { mut v =>
                v.decorative()
                v.shift(0.0, (k.to_f32() - s.value) * 40.0)
                vein.span(mut v, e, "hour", "$hour", .Title, .Primary)
            }
        }
    }
}
```

`vein.bare.WheelSpec` says how far apart the choices are (`line`), whether it goes `round`, and `off`.

## Lines gone through with the keys

`vein.bare.list` is what the arrow keys, Home, End, Return, Space and typed letters do with lines of anything. Your app
keeps the line they are on, `at`, and what is chosen; your block draws the lines, and may be a `v.lazy`. `l.line(..)`
makes the `v.stack` it is called in a line: a press of all of it sends your message, a screen reader says its words,
whether it is chosen and its place ("3 of 40"), and `s.on` and `s.active` say how it is.

```blood
vein.bare.list(mut v, e, "files", ui.Box {}, names.len(), s.list.at, { t => .Files(t) }) { mut v, move l =>
    for i in 0..names.len() {
        v.stack_ix(i, ui.Box { h: .Fixed(32.0) }) { mut v =>
            let s = l.line(mut v, e, i, names[i], chosen == i, .Choose(i))
            v.row("words", ui.Box { h: .Fill, align: .Center }) { mut v =>
                v.read_once()
                vein.span(mut v, e, "name", names[i], if s.on { .Headline } else { .Body }, .Primary)
            }
        }
    }
}
// in `on`:  .Files(t) => {
//     s.list.follow(t, s.names.view_of())
//     if t is .Pick(i) { open(i) }
// }
```

| `t` | |
|---|---|
| `.To(i)` | Up, Down, Home, End |
| `.Type(ch)` | a letter was typed: `follow` goes to the next line that begins with it, "é" as well as "e" |
| `.Pick(i)`, `.Toggle(i)` | Return, Space |
| `.Extend(i)`, `.All` | Shift and an arrow, Cmd+A: with `vein.bare.ListSpec { many: true }` |

- The keys are the list's while nothing has the keyboard or something in the list has it. A text field in the list keeps
  them, and your own `v.key` in the block wins.
- Letters are heard once an arrow or Tab has brought the keyboard to the list.
- `ListSpec { keys: .Field }` is for lines under a text field that keeps the keyboard: Up, Down and Return only. For
  lines that open under one and close again, as a combobox's, `vein.bare.keys_under` has those keys, round at the ends,
  and Escape, with no box of its own:
  `if s.open { vein.bare.keys_under(mut v, names.len(), s.at, { t => .Names(t) }, .Close) }`
- With `.None` for `at` the keyboard itself goes from line to line with the arrows, and a press is all there is.
- With many lines, make them with `l.lazy(mut v, "lines", 32.0) { mut v, i => .. }` in place of the `for`: only those
  near the screen are made, and the page goes to the line the keys come to, however far it is. A `v.lazy` of your own
  does that with `v.lazy_show`. Where what a row has going must stay with it when rows before it come or go,
  `v.lazy_keyed` takes each row's key.
- Lines that are kept some other way, as a tree's or your own, take the same keys with `vein.bare.line_keys`: give it a
  `v.declared()` asked before the lines, how many there are and which one the keys are on.

`vein.list` goes from row to row with the arrows, round from either end to the other, and Home and End go to its first
and last row, also ones not drawn yet. `vein.tree` has a list's keys, beside its own for folders.

A row that has the keyboard keeps it however far the page is scrolled away: in `vein.list`, a `v.lazy`,
`vein.lazy_section`, `vein.lazy_grid`, a long markdown text and a tree. The next arrow or Tab goes back to it and on from
there. If it is gone from its list by then, the next arrow goes to the first row in sight.

## The lines of a menu

A menu of your own is an overlay (`vein.bare.layer`) with lines in it. `vein.bare.lines` is a list that keeps nothing:
the arrow keys move the keyboard from line to line, Home and End to the first and the last, and Return presses the one
that has it. With `ListSpec { counts: false }` a screen reader hears a line's words and no "2 of 6", and with
`ticks: true` as well it hears of an unticked line that it can be chosen. `vein.bare.sweep` is the finger that slides
over the lines and lets go on one, also the finger whose holding opened them, and `vein.bare.shortcut` a line's keys.
`vein.menu` is made of these.

```blood
vein.bare.layer(mut v, e, "sorts", s.from is .Some(_), .Some(.Closed), vein.bare.LayerSpec { stands: .By(near) }) { mut v, move o =>
    o.panel(mut v, e, ui.Box { w: .Fixed(200.0), style: ground }) { mut v, move p =>
        vein.bare.lines(mut v, e, "lines", ui.Box {}, names.len(), vein.bare.ListSpec { counts: false }) { mut v, move l =>
            let area = v.where_is(v.scope_id(), ui.Rect.zero())
            let swept = vein.bare.sweep(mut v, area, ends.view_of())
            if swept.let_go is .Some(i) { v.answer(.Sort(i)) }
            for i in 0..names.len() {
                v.stack_ix(i, ui.Box { h: .Fixed(44.0) }) { mut v =>
                    let row = l.line(mut v, e, i, names[i], s.sort == i, .Sort(i))
                    words(mut v, e, names[i], row.on, swept.on is .Some(n) && n == i)
                }
            }
        }
    }
}
```

To keep Vein's menu and draw only what is in its lines, use `vein.menu_with`: the panel, how it grows, the plate
under the finger, titles, dividers, keys, the slide and what a screen reader hears stay as they are.

```blood
vein.menu_with(mut v, e, "tint", actions, s.from, { i => .Tint(i) }) { mut v, move s =>
    let i = s.value.to_u64()
    swatch(mut v, e, i)
    vein.span(mut v, e, "name", actions[i].words, .Body, .Primary)
}
```

`ends` is how far down the lines each one ends. `l.stop(i)` is line `i`'s stop before it is made, for a mark that lies
under all the lines and asks which one is pressed or has the mouse.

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

What else a field does, each said where it is wanted:

| | |
|---|---|
| `f.clear(mut v, e, msg)` | makes a box the button that empties it; call it while there is something to empty |
| `FieldSpec { escape_clears: true }` | Escape empties it |
| `FieldSpec { asked: n }` | it takes the keyboard each time `n` goes up, as a search that a shortcut opens |
| `f.left(mut v, then)` | right after `f.input`: what `then` makes is sent as the keyboard leaves it |
| `f.code(mut v, e, name, value, places, look, send)` | `input` for a code: digits alone, at most `places`; `vein.bare.digits(value, places)` is what it holds, for your boxes |
| `vein.bare.field_key(mut v, e, mark, key, mods, msg)` | a key of a field's own, sent while the field declared since `mark = v.declared()` is typed in |

```blood
vein.bare.field(mut v, e, "find", ui.Box {}, vein.bare.FieldSpec { asked: s.asked, escape_clears: true }) { mut v, move f =>
    f.input(mut v, e, "Find", "", s.find, ui.FieldSpec { h: .Fixed(44.0) }) { move x => .Find(move x) }
    if s.find != "" {
        v.col("empty", ui.Box.fixed(44.0, 44.0)) { mut v =>
            f.clear(mut v, e, .Find(""))
            vein.image(mut v, e, "x", "xmark.circle.fill", 17.0, .Secondary)
        }
    }
}
```

The system's own editor for many lines (`vein.growing_field`, `vein.text_editor`, `vein.styled_editor`) has no box of
Vein's around it and no bare form: what you want around it, you draw around it. Suggestions under a field are
`vein.bare.keys_under` for its keys, `vein.bare.press_area` for each line and `vein.bare.layer` for what floats.

`vein.field`, `vein.text_field`, `vein.search_field`, `vein.code_field`, `vein.time_field` and the box of
`vein.combobox` are made of it.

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

While `e` is disabled the row stays shut, and no finger, key or screen reader does what is behind it.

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
| `here: true` | a box the app declares after it with `ui.Style { overlay: true }` lies over it. One that holds the window and is asked for in a page lies over everything |
| `half:` | for a panel at the foot: how much of it is seen where it rests first |

What the block is told, in a `vein.bare.Layer`:

| | |
|---|---|
| `o.at` | from 0, gone, to 1, there. At the foot it is how much is in sight, and a finger moves it |
| `o.came` | goes to 1 with `at` and stays: for what happens only on the way in |
| `o.pulled` | how far a finger has pulled a `.Window` one away: follow it |
| `o.lifted` | a finger pulls it |
| `o.left` | they have just asked to leave, for one whose open you keep in the view |
| `o.from` | where what it stands by is, for a panel you place yourself |
| `p.from_x`, `p.from_y` | in `panel`'s block, the point it comes out of: grow from there |

**The panel.** `o.panel` puts a box where `stands` says, never past the window, the system's bars or the keyboard, also
with large text and after the phone is turned, and it is a dialog to a screen reader. What is in it is stacked, as in a
`v.stack`. `p.inside` is the part that scrolls when the window has less room than it wants; it lies directly in the
panel, wherever you call it, and at the foot what is last in it can be scrolled clear of the home indicator.

**Standing by something.** Keep the rect you opened from, such as `vein.System.pressed`. The panel goes where that
control goes as the page scrolls or the window changes. When the control is gone, the panel stays where it was, within
the window; close it then if it was about the control.

Or name the box: `beside` after the spec is the key of a box declared just before the call, in the same box. The panel
stands by it, with no rect for your app to keep, and `o.from` says where it was last seen. `vein.context_menu` opens
so.

```blood
vein.button(mut v, e, "sort", "Sort", .Sorting)
vein.bare.layer(mut v, e, "sorts", s.sorting, .Some(.Sorted), vein.bare.LayerSpec { holds: .Touch }, "sort") { mut v, move o =>
    sorts(mut v, e, o)
}
```

**One on another.** A menu in a sheet, a question over a sheet: a touch outside, Escape, Back and Dismiss close the one
on top, and the keyboard goes back one step.

**Pulling it away.** `p.pull(mut v)` says which box a finger takes it by: down at the foot and over the whole window. `p.covers(mut v)` in that box keeps a tap there from what scrolls under it, for a head the body goes under; a finger there leaves the keyboard up.
A list in that box takes the finger in turns with it: the list scrolls to its top and then the panel comes, without
lifting.

`p.focus(mut v)` gives the field declared last the keyboard as it opens. `p.tells(mut v, words, kind, urgent)` says the
words of a message that holds nothing, which a screen reader would not notice otherwise. `vein.bare.held(mut v)` is what
a held finger, or the Menu key, did to a box: `.Began(rect)` is where to open from.

Opened from a right-to-left place, all of it is laid out right to left, what you declare beside the panel too. An `x`
of your own in `v.follow` is yours to mirror. A box you place by the window's coordinates, such as by `o.from`, gives
itself `direction: .LeftToRight`, and what is in it `.RightToLeft`.

`vein.sheet`, `vein.cover`, `vein.alert`, `vein.prompt`, `vein.confirmation_dialog`, `vein.toast`, `vein.popover` and
`vein.viewer` are made of it, and so are `vein.palette` and the menu of `vein.context_menu`.

## Words by a control

`vein.bare.tooltip` is what `vein.tooltip` is made of: the first block draws the control, the second what comes by it,
which may be a card with a picture as well as a few words. It comes when the mouse has rested on the control, at once if
another was just up, when the keyboard reaches it and while a finger is held on it, and a press puts it away. It stands
on the side asked for while there is room, inside the window, and takes no tap. A screen reader says the words after the
control.

```blood
let ground = v.style(ui.Style { bg: .Some(ui.Color.from_rgb(0x222222u32, 1.0)), radius: 6.0, pad: ui.Insets.xy(8.0, 4.0) })
vein.bare.tooltip(mut v, e, "tip", "Water the bed", vein.bare.TooltipSpec { side: .Above }, { mut v =>
    vein.icon_button(mut v, e, "water", "Water the bed", "drop", .Start)
}) { mut v, move s =>
    v.col("bubble", ui.Box { style: ground }) { mut v =>
        v.follow(s.at, [ui.Stop { at: 0.0, opacity: 0.0, y: 4.0 }, ui.Stop { at: 1.0 }])
        vein.text(mut v, e, "words", "Water the bed", .Footnote, .White)
    }
}
```

Follow `s.at` to bring it in: it goes from 0 to 1 and back, and `draw` does not run meanwhile. What you draw is measured,
so it is seen a frame after it comes. Where you know its size, `TooltipSpec { size: .. }` places it at once, and `keys`
is what a screen reader says after the words.

## Something looked at closely

`vein.bare.zoom` is a place two fingers pinch: a photo, a map, a drawing. One finger drags it once it is zoomed in, and a
second tap zooms in where it lands and out again. When one of two that pinch lifts, the other drags it on once it moves
again; two that lift together move nothing more. `z.content` holds what the fingers move; what else your block draws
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

Ground seen at a tilt (`v.zoom_by_fingers` with a `tilt`) that may turn is turned by two fingers all the way round
about the place between them, once they have turned 7 degrees and farther round than apart, so that a pinch that is not
quite straight only zooms, and stays where it is left. A flick of two fingers goes
on a little, unless motion is reduced or power saved, and a flick of one stops sooner than a list does. A double tap
brings the ground closer step by step, and from as close as it gets takes it back.
Ground with hills says in every `draw` how high the place in the middle stands, `v.ground_stands(z, up)` in points at its own size:
it is turned about that place, by whatever turns it, and not about the level under it.
[door.md](design/door.md#ground-seen-at-a-tilt) has how it is drawn.

The block is told in a `vein.bare.Zoom`: `z.at` is how many times as large it is, 1 at rest, and moves with the fingers
without `draw`. `vein.bare.ZoomSpec { most: 4.0, turns: false }` says how far it goes, and whether two fingers turn it too.

`vein.zoomable` is made of it, and `vein.viewer` of that.

### With a mouse, keys or a screen reader

What `vein.zoomable`, `vein.bare.zoom` and `v.zoom_by_fingers` zoom is worked without fingers too, with nothing for
you to add:

- A mouse's wheel zooms it toward the pointer, a quarter larger or smaller a notch, and notches that follow each other
  add up to one movement. A Mac's mouse, whose wheel sends many small steps, zooms with them too, a fast turn less than
  its steps together: the Mac has made more of it already. Its right and middle
  button drag it. Over tilted ground that turns, the right button turns it instead; with
  `ui.MouseHand { right_drags: true }` the middle one turns it and the right one drags. With
  `option_turns: true` a drag with Option (Alt on others) turns it too, for trackpads, which have no wheel to press. With `still: true` no hand moves it at all:
  a picture in the background.
- Command (Control on others) and a drag moves it, past what lies on it: a pin, or what a drag of its own moves. A
  frame drawn over it with `v.pan(.Frame)` takes the mouse's plain drag, and one with Command too, with its `mods`, as
  for adding to a selection (with `ui.MouseHand { command_drags: true }` that one moves it too). Where moving comes first, as on a map, say `v.pan(.ShiftFrame)`: a plain drag and one with
  Command move it, and Shift draws the frame.
- With `ui.MouseHand { edges: true }`, the last thing `v.zoom_by_fingers` takes, a mouse near an edge of tilted ground
  moves it that way, hovering there or dragging something on it, as in a strategy game: slowly from 56 points in, at
  full speed in the last 12. Where something lies over the ground, a bar or a button, only those last 12 count, so that
  reaching for it moves nothing. It is the edge of the zoomed box, not of the window, so that a map beside a panel moves
  at its own edge. It waits a moment first, so that crossing the edge does nothing, and picks up speed and runs out as
  with the keys (at once where motion is reduced). It is quiet outside the window and behind another one, under a sheet,
  while somebody types, and for a finger.
- The middle of what is seen of tilted ground goes up to a third of a view beside it, so that zooming near an edge
  keeps the place under the pointer there.
- Whatever zooms it, the place under the pointer, or in the middle of the two fingers, stays there in every picture on the
  way, and not only at its end: how large it is and where it lies are one movement. A finger that comes down on ground
  that still glides takes it as it is seen then, and zoomed past its end it goes back about the fingers. Beside tilted
  ground it is the nearest place of it that stays.
- A pointer at rest is told again when the ground moves under it, by a wheel, a key, an edge or a glide: `v.hover()`
  and `v.pan` inside what is zoomed hear the same place anew, so a tile lit under the pointer stays the one under it.
- Two fingers on a trackpad move it, and it glides on as the system says. A pinch zooms it, and so does Ctrl or Command
  with the wheel or with the two fingers, on the web, iPad, Mac and Android alike. That wheel is a pinch for anything
  that is pinched, `v.pan(.Pinch)` too.
- A turn of the wheel that begins where it can move nothing is the page's. Over one that is as it was at first and
  shows all of itself, in a page that scrolls, the wheel scrolls the page whichever way it turns: a double click, a
  pinch or the keys zoom it first. A turn that began by moving or zooming it stays with it until the wheel rests, so no
  page runs on under it.
- It is one stop of the Tab key, with the focus ring. There the arrows move it, and go on while held; = or + and - zoom
  it about its middle; 0 takes it back to how it was at first. When nothing has the keyboard and it is the only one on
  the screen, those keys are for it. An arrow that cannot move it scrolls the page as ever. A key your app binds with
  `View.key` is your app's.
- Keys held drive tilted ground: W, A, S and D or the arrows move it, Q and E (or Shift with left or right) turn it,
  where it turns, and Shift with a letter is twice as fast. It picks up speed and runs out, or starts and stops at once
  with reduced motion; a tap of a key moves it a step. The letters are places on the keyboard, so a French one drives
  with Z, Q, S and D. These keys are for the only tilted ground on the screen, whatever has the keyboard, but not while
  somebody types, and Up and Down stay a box's with `View.arrow_keys`.
- A screen reader meets it as "Zoom" with how large it is, such as "150%", which it adjusts: up is closer, down is
  farther.

## Rows that change places

`vein.bare.reorder` is rows that are held, dragged and dropped. `send` gets the place a row came from and the place it
goes to, and your block draws row `i`:

```blood
vein.bare.reorder(mut v, e, "steps", s.steps.len(), { from, to => .Move(from, to) }) { mut v, i, move st =>
    let ground = v.style(ui.Style { bg: .Some(if st.lifted { raised } else { page }) })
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
so that the same key again moves the same row. While `e` is disabled no row is picked up or moved. For a long list laid
out by `View.list_place`, of which only the rows near the screen exist, `vein.bare.carry_row` picks a row up, carries it
and says where it was let go: `vein.list` is made of it. For a part of your own that moves things by key or by name, `v.key` and
`v.spoken_action` take the id to go to.

`vein.reorder` is made of it.

## Something lifted and let go elsewhere

`vein.bare.liftable` is what `vein.liftable` is made of: what you draw can be picked up and let go on a `View.on_drop`
that takes its kind. See [Lifting and letting go](components.md#lifting-and-letting-go) for what it does.

```blood
let farm = vein.Lift { kind: "app.building", value: "farm", name: "Farm", aside: true }
vein.bare.liftable(mut v, e, "farm", farm) { mut v, move s =>
    vein.text(mut v, e, "farm", "Farm", .Body, if s.open { .Secondary } else { .Primary })
}
```

Your block draws the thing twice: where it stands, with `s.open` while its copy is away, and the copy in the hand, with
`s.lifted`. `vein.bare.LiftSpec { ground, away }` puts the copy on a ground of yours and fades the one that stands.

For something you carry yourself, `vein.bare.carry_open` and `vein.bare.carry_close` draw the copy of it that is in the
hand, over everything in the layer they are in, as `vein.bare.liftable` and `board.columns` do:

```blood
let _ = v.present("carried", ui.Layer { open: true, holds: .Nothing }) { mut v, move _at =>
    let copy = vein.bare.carry_open(mut v, e, 40.0, 80.0, 160.0)
    vein.span(mut v, e, "card", "Card", .Body, .Primary)
    vein.bare.carry_close(mut v, move copy)
}
```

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

## One page of several

`vein.bare.pages` is one page at a time out of several, with marks of your own: a viewer of photos, the first pages a new
user sees, a strip of pictures. Your app keeps which page is shown.

```blood
vein.bare.pages(mut v, e, "photos", ui.Box { gap: 8.0 }, s.photos.len(), s.photo, { i => .Photo(i) }, vein.bare.PagesSpec { peek: 24.0 }) { mut v, move p =>
    p.pages(mut v, ui.Box { h: .Fixed(260.0) }) { mut v, i => photo(mut v, e, s.photos[i]) }
    v.row("marks", ui.Box { h: .Fixed(4.0), gap: 4.0, justify: .Center }) { mut v =>
        for i in 0..s.photos.len() {
            v.stack_ix(i, ui.Box.fixed(16.0, 4.0)) { mut v =>
                let m = p.page(i)
                m.unreached(mut v) { mut v => bar(mut v, faint) }
                m.reached(mut v) { mut v => bar(mut v, ink) }
            }
        }
    }
}
// in `on`:  .Photo(i) => s.photo = i
```

A finger turns them, and two fingers on a trackpad, a push to a page however long it glides; so do a wheel that goes
sideways (tilted, or with Shift), the arrow keys and a screen reader. It is told "Page 2 of 5", or what `said` says in its
place, such as "Photo 2 of 5", and comes to each page in turn, the pages following. An ordinary wheel goes on scrolling
what the pages are in, unless `wheel_turns`: then a notch turns a page for as long as there is one that way.

Right to left the next page is on the left: a finger going right brings it, as do a wheel going left and the left arrow
key. With `wheel_turns` the pages stay left to right, so that a wheel going down still goes on.

`p.pages` draws the pages in sight and the ones beside, so there may be thousands. `p.page(i)` says how page `i` stands:
`m.on`, and what `m.reached` and `m.unreached` declare cross-fades as the pages go by. `p.at` is where they are, counted
in pages, for `View.follow`: a picture that moves at another pace. Where a page fills its place, none of this draws your
view while the finger moves.

A page fills the width there is. `peek` lets its neighbours show, and `width` makes pages narrower, several in sight, as a
strip that a flick takes as far as it is worth. The first pages of an app are the same call at full height with
`wheel_turns`, and a "Next" button of its own that sends the next page: the pages glide there.

`vein.pager`, `vein.carousel`, `vein.page_pan` and the months of `vein.date_picker` are made of it. For something else
that a notch of a wheel should turn, `View.turns_by_wheel` gives it to the box's `.Sideways` pan.

## A flow of steps

`vein.steps` is a first run or a form in steps, drawn Vein's way. One that looks like your own needs no block of its
own: `vein.navigation_stack` slides the steps over one another and lets a finger pull the last one back,
`vein.bare.progress` says how far along it is, `v.on_back` answers Android's Back, Escape and a screen reader's way
back, and `vein.bare.shortcut` lets Return go on. Every box is yours.

```blood
pub enum Msg { Next, Back }
pub struct Signup { pub path: vein.Path<u64> = vein.Path {} }

pub fn Signup.on(mut s: Signup, msg: Msg) {
    match msg {
        .Next => if s.path.len() < 2 { s.path.push(s.path.len() + 1) }
        .Back => s.path.pop()
    }
}

pub fn step(mut v: ui.View<Msg>, e: vein.Env, at: u64) {
    let track = v.style(ui.Style { bg: .Some(e.color(.Tertiary)), radius: 4.0, pad: ui.Insets.zero() })
    let blue = v.style(ui.Style { bg: .Some(e.color(.Tint)), radius: 4.0, pad: ui.Insets.zero() })
    let room = ui.Insets { top: e.look.safe.top + 20.0, right: 20.0, bottom: e.look.safe.bottom + 20.0, left: 20.0 }
    v.col("step", ui.Box { h: .Fill, gap: 16.0, pad: room }) { mut v =>
        let n = at + 1
        vein.bare.progress(mut v, e, "bar", "Step $n of 3", ui.Box { h: .Fixed(8.0), style: track }, n.to_f32() / 3.0) { mut v, move s =>
            v.col("fill", ui.Box { w: .Fixed(0.0), h: .Fill, style: blue }) { mut v => s.fill(mut v) }
        }
        let titles = ["Your name", "Your garden", "All set"]
        vein.text(mut v, e, "title", titles[at], .Title, .Primary)
        vein.bare.press(mut v, e, "go", "Continue", ui.Box { pad: ui.Insets.all(14.0), style: blue }, .Next) { mut v, move s =>
            vein.span(mut v, e, "label", "Continue", .Headline, .White)
        }
    }
}

pub fn signup(mut v: ui.View<Msg>, e: vein.Env, s: Signup) {
    vein.bare.shortcut(mut v, "enter", .Next)
    if s.path.len() > 0 { v.on_back(.Back) }
    vein.navigation_stack(mut v, e, "flow", s.path, .Back, { mut v => step(mut v, e, 0) }, { mut v, level => step(mut v, e, level) })
}
```

## Lines that open

`vein.bare.tree` is folders and files, or any outline: what `vein.tree` and `vein.editable_tree` are made of. You keep
`items` and a `vein.Tree` and follow what it sends with `Tree.edit`, exactly as for `editable_tree`. A press opens a
folder, the arrows work as in Finder, a line is held and carried into a folder, F2 writes its name, only the lines near
the screen are made, and a screen reader hears each line and can rename and move the chosen one.

The first block draws a line: `state.on` is chosen, `state.open` an open folder, `state.lifted` the line in the hand and
`state.active` the folder it would go into. The second draws what lies over the lines: the card at the finger, or what
stands before a name while it is written. The field itself is a `vein.text_field`.

```blood
pub enum Msg { Files(vein.TreeEdit) }
pub struct Notes { pub items: Vec<vein.TreeItem> = [], pub files: vein.Tree = vein.Tree {} }

pub fn Notes.on(mut s: Notes, msg: Msg) {
    match msg { .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { let _ = news } }
}

pub fn files(mut v: ui.View<Msg>, e: vein.Env, s: Notes) {
    vein.bare.tree(mut v, e, "files", s.items.view_of(), s.files, { move t => .Files(t) }, vein.TreeSpec { row: 36.0 }, { mut v, i, move state =>
        let ground = v.style(ui.Style { bg: .Some(if state.active || state.on { e.color(.Tertiary) } else { ui.Color.clear() }), pad: ui.Insets.zero() })
        let pad = ui.Insets { left: 8.0 + 16.0 * s.items[i].depth.to_f32(), top: 0.0, right: 8.0, bottom: 0.0 }
        v.row("line", ui.Box { w: .Fill, h: .Fill, align: .Center, gap: 8.0, pad, style: ground }) { mut v =>
            let mark = if !s.items[i].folder { "·" } else if state.open { "−" } else { "+" }
            vein.text(mut v, e, "mark", mark, .Body, .Secondary)
            vein.text(mut v, e, "words", s.items[i].words, .Body, .Primary)
        }
    }) { mut v, i, move state =>
        if state.lifted { vein.text(mut v, e, "card", s.items[i].words, .Headline, .Primary) }
        else { v.rect("before", ui.Box { w: .Fixed(24.0 + 16.0 * s.items[i].depth.to_f32()), h: .Fill }) }
    }
}
```

With `vein.TreeSpec { renames: false, moves: false }` it only opens, closes and chooses.

## Rows under heads

`vein.bare.table_head` and `vein.bare.table_row` are the heads and the rows of a table you draw, and `vein.table` is
made of them. Keep a `vein.Table` and hand it every `vein.TableTap`: it has what is sorted, what is chosen and where the
keys are, and your data is a `vein.TableRows`, as for `vein.table`. Call each first in a `v.stack` of your own: a press
of all of it lies under what you draw after, which begins with `v.read_once()`.

```blood
pub struct Fruit { pub id: u64, pub name: str, pub kilos: f64 }
pub struct Fruits { pub all: Vec<Fruit> = [] }
impl vein.TableRows for Fruits {
    fn row_count(rows: Self) -> u64 { rows.all.len() }
    fn row_key(rows: Self, row: u64) -> u64 { rows.all[row].id }
    fn row_cell(rows: Self, row: u64, col: u64) -> vein.TableCell {
        if col == 0 { .Words(rows.all[row].name.clone()) } else { .Number(rows.all[row].kilos) }
    }
}

fn fruit_spec() -> vein.TableSpec {
    vein.TableSpec { columns: [vein.Column { head: "Fruit" }, vein.Column { head: "Kilos", number: true }], select: .Many }
}
```

```blood
// in `draw`:
let wide = v.slide("wide", s.width)
let rows = s.fruit.all.len()
v.col("table", ui.Box { h: .Fill }) { mut v =>
    v.row("head", ui.Box { h: .Fixed(32.0) }) { mut v =>
        v.stack("fruit", ui.Box { w: .Fixed(v.slide_now(wide).x), h: .Fill }) { mut v =>
            let h = vein.bare.table_head(mut v, e, s.table, 0, "Fruit", { move t => .Table(move t) })
            v.row("words", ui.Box { w: .Fill, h: .Fill, align: .Center }) { mut v =>
                v.read_once()
                word(mut v, e, "Fruit", h.on)
            }
        }
        let size = vein.bare.ResizeSpec { first: 160.0 }
        vein.bare.resize(mut v, e, "edge", "Width of Fruit", ui.Box { w: .Fixed(12.0), h: .Fill }, wide, vein.Range { min: 80.0, max: 280.0 }, { x => .Width(x) }, size) { mut v, move r =>
            vein.shape(mut v, "line", .Fixed(2.0), .Fill, e.color(if r.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
        }
        v.stack("kilos", ui.Box { w: .Fill, h: .Fill }) { mut v =>
            let h = vein.bare.table_head(mut v, e, s.table, 1, "Kilos", { move t => .Table(move t) })
            v.row("words", ui.Box { w: .Fill, h: .Fill, align: .Center }) { mut v =>
                v.read_once()
                word(mut v, e, "Kilos", h.on)
            }
        }
    }
    v.scroll("body", ui.Box { h: .Fill }) { mut v =>
        v.lazy("rows", rows, 44.0) { mut v, place =>
            let row = s.table.row(place, rows)
            v.stack("row", ui.Box { h: .Fixed(44.0) }) { mut v =>
                let r = vein.bare.table_row(mut v, e, place, fruit_spec(), s.table, s.fruit, { move t => .Table(move t) })
                let fill = v.style(ui.Style { bg: .Some(e.color(.Tint).with_alpha(if r.on { 0.15 } else { 0.0 })) })
                v.row("cells", ui.Box { w: .Fill, h: .Fill, align: .Center, style: fill }) { mut v =>
                    v.read_once()
                    v.row("fruit", ui.Box { w: .Fixed(v.slide_now(wide).x + 12.0) }) { mut v =>
                        word(mut v, e, s.fruit.all[row].name.clone(), s.table.at_cell(place, 0))
                    }
                    word(mut v, e, e.decimal(s.fruit.all[row].kilos, 0), s.table.at_cell(place, 1))
                }
            }
        }
    }
}
```

```blood
// in `on`:
.Width(x) => s.width = x
.Table(t) => if s.table.follow(t, fruit_spec(), s.fruit) is .Some(.Open(row)) { s.open = .Some(row) }
```

- A head sorts, with Shift within what is sorted already. `h.on` says that the rows are sorted by it, `table.sort` which
  way.
- A row chooses as the platform does: a mouse this row alone, with Cmd this one too, with Shift all from the last; a
  finger opens it. A screen reader hears every cell after its column's name, the row's place among all and whether it is
  chosen.
- The row in hand has the keys: Up and Down (with Shift they choose on), Left, Right, Home and End along its cells,
  Return, Space, Escape, Cmd+A and Cmd+C. `r.active` says which row that is and `table.at_cell(place, col)` which cell.
- A tick box of your own is a `bare.press` that sends `.Press(place, .Also)`, and the one over them all sends `.All`.
- Widths are yours, here with `bare.resize` beside the head. A head that stays is one that lies outside the scroll.
  Columns moved, hidden or held at the start are `table.arranged`, `hidden` and `pinned`: lay yours out by them.
- Only the rows on screen are made in a `v.lazy`, however many there are.

The head's menu, a row's menu, typing in a cell, the list on a narrow screen and the sums are `vein.table`'s own.

## A drawing read along

`vein.bare.read` is a chart, or anything else that a finger slides over to read one step after another. Call it first in
the box that is read; it gives back the step, `.None` with none, and you draw the marker and the words. A function of
yours says which step is at a place, and in what area it stays that step, so that `draw` runs only when the step
changes. A mouse over it, the arrow keys once Tab reached it (Home, End and Escape too) and a screen reader's steps up
and down read it the same way; a new step under a finger is felt. Nothing is sent to your app.

```blood
v.col("week", ui.Box {}) { mut v =>
    let (at, keyed) = vein.bare.read(mut v, "Steps", 0u64, 7u64, .Sideways) { x, _y, rect =>
        let slot = rect.w / 7.0
        let i = std.num.min<u64>((x / slot).to_u64(), 6u64)
        .Some(vein.bare.Spot { step: i, still: .Some(ui.Rect { x: i.to_f32() * slot, y: 0.0, w: slot, h: rect.h }) })
    }
    if keyed && at is .Some(i) { v.announce("${DAYS[i]}: ${s.steps[i]}") }
    let day = at ?? 6u64
    vein.span(mut v, e, "words", "${DAYS[day]}: ${s.steps[day]}", .Headline, .Primary)
    bars(mut v, e, s.steps, day)
}
```

The words ("Steps") are what a screen reader finds it by; say each step it or the arrows come to when `keyed` is true.
`first` is the first step a key can reach. For a history wider than its box, `vein.bare.read_back` drags it sideways
with a flick that glides on, and the reading then takes a held finger (`.Hold`).

`chart.under_finger` is it for a row of places, and `chart.plot`, `heat`, `pie` and `radar` are read by it.

## A divider

`vein.bare.resize` is a size a finger or a mouse drags: the divider between two things. `at` is a `View.slide` of yours
that holds the size and follows the finger, so size what stands beside the divider by it; `send` gets the new size once
it is let go or a key steps it. Two presses put it back, as do Return and a screen reader's press; the arrow keys step it
by `ends.step`; right to left it goes the other way.

```blood
let at = v.slide("width", s.width)
v.row("split", ui.Box { h: .Fill }) { mut v =>
    v.col("side", ui.Box { w: .Fixed(v.slide_now(at).x) }) { mut v => files(mut v, e) }
    vein.bare.resize(mut v, e, "bar", "Divider", ui.Box { w: .Fixed(12.0), h: .Fill }, at, vein.Range { min: 120.0, max: 400.0 }, { x => .Width(x) }) { mut v, move s =>
        vein.shape(mut v, "line", .Fixed(2.0), .Fill, e.color(if s.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
    }
}
```

`vein.bare.ResizeSpec` says the rest: `first` (what two presses send back), `said` (what a screen reader takes the size
for) and `below` (the line lies flat and is dragged up and down). With no words it is for a finger and a mouse alone, as
a second place to drag. `vein.panes` is made of it.

## Columns side by side

`vein.bare.split` is the columns of `vein.split_view`: which of them stand, which one a narrow window shows, the swipe
from the edge that goes back and the drag of an edge. Your app keeps a `vein.Split` and passes what is sent to `follow`.
Your block draws each page, told its column's `Env`, and the line on an edge, told whether a finger holds it.

```blood
vein.bare.split(mut v, e, "mail", s.mail, vein.SplitSpec {}, { t => .Mail(t) }) { mut v, move e, move st, move part =>
    match part {
        .Page(i) => vein.text(mut v, e, "words", if i == 0 { "The list" } else { "The letter" }, .Body, .Primary)
        .Divider => vein.shape(mut v, "line", .Fixed(1.0), .Fill, e.color(if st.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
    }
}
```

In a narrow window the screens push as `vein.navigation_stack`'s do, on your theme's background and `pushed_dim`.

## A sidebar or a drawer

`vein.bare.sidebar` is what `vein.sidebar_view` does: a column of places beside the page where there is room, and a
drawer over it elsewhere. A finger pulls the drawer from the edge and puts it away, a press beside it, Escape and cmd+B
close it, each place's `keys` choose it, the edge is dragged to size it, and a screen reader hears the drawer as a
dialog. Your block draws the places, the page, the line on the edge and the shade behind the drawer. A row is a press
that says which place is chosen, and `vein.sidebar_step` says what a key of yours that shows or hides the places sends.

```blood
let places: Vec<vein.SidebarItem> = [vein.SidebarItem { words: "Inbox", keys: "cmd+1" }, vein.SidebarItem { words: "Sent", keys: "cmd+2" }]
let spec = vein.SidebarSpec {}
let narrow = spec.drawer(e, v.width())
let night = v.style(ui.Style { bg: .Some(ui.Color.from_rgb(0x1C1C1Eu32, 1.0)), corners: .Sharp })
vein.bare.sidebar(mut v, e, "side", places, s.side, spec, { t => .Side(t) }) { mut v, move st, move part =>
    match part {
        .Places => v.col("places", ui.Box { w: .Fill, h: .Fill, style: night }) { mut v =>
            for i in 0..places.len() {
                vein.bare.press(mut v, e, "p$i", places[i].words, ui.Box { h: .Fixed(44.0) }, .Side(.Chosen(i)), vein.bare.PressSpec { on: .Some(s.side.chosen == i) }) { mut v, move p =>
                    vein.span(mut v, e, "words", places[i].words, .Body, if p.on { .White } else { .Tertiary })
                }
            }
        }
        .Page(i) => v.col("page", ui.Box { w: .Fill, h: .Fill }) { mut v =>
            if vein.sidebar_step(s.side, narrow, spec.min, .Toggle) is .Some(t) { vein.button(mut v, e, "key", "Places", .Side(t)) }
            vein.text(mut v, e, "title", places[i].words, .Title, .Primary)
        }
        .Divider => vein.shape(mut v, "line", .Fixed(1.0), .Fill, e.color(if st.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
        .Shade => {
            v.rect("shade", ui.Box { w: .Fill, h: .Fill, style: night })
            v.follow_last(st.at, [ui.Stop { at: 0.0, opacity: 0.0 }, ui.Stop { at: 1.0, opacity: 0.4 }])
        }
    }
}
```

| What the block is told | |
|---|---|
| `s.on` | your app has the places showing |
| `s.open` | there is no room beside the page: they are a drawer over it |
| `s.pos`, `s.at` | how much of them is there, from 0 to 1, and the number that moves so, for `View.follow` |
| `s.lifted` | a finger holds the edge |

## The header of a page

`vein.bare.header` is a page with a header over it, and is what `vein.navigation` is made of. Its three blocks draw
what scrolls, what lies on the page without scrolling, and the header. It takes what the way back sends and what a pull
that refreshes sends. The whole of the header's box, `HeaderSpec.bar`, takes a tap: nothing that has scrolled under it
is pressed there, and a finger's drag or the wheel still scrolls the page from there.

```blood
let spec = vein.bare.HeaderSpec { back: true, gone: 56.0, bar: ui.Box { h: .Fixed(e.look.safe.top + 52.0) } }
vein.bare.header(mut v, e, "page", spec, .Some(.Back), .None,
    { mut v, move h =>
        h.scroll(mut v, page) { mut v =>
            vein.text(mut v, e, "large", "Trails", .LargeTitle, .Primary)
            h.grows(mut v, 0.05)
            vein.trailing(mut v) { mut v => vein.icon_button(mut v, e, "add", "Add", "plus", .Add) }
            rows(mut v)
        }
    },
    { _v, move _h => },
    { mut v, move h =>
        v.row("keys", ui.Box { h: .Fill, align: .End }) { mut v =>
            h.holds(mut v)
            h.back_key(mut v, e, ui.Box.fixed(44.0, 44.0), "Back", 8.0) { mut v, move s => chevron(mut v, e, s.pressed) }
            v.col("title", ui.Box { w: .Fill }) { mut v =>
                h.crosses(mut v)
                v.col("words", ui.Box {}) { mut v => h.arrives(mut v); vein.text(mut v, e, "small", "Trails", .Headline, .Primary) }
            }
            h.trailing(mut v)
        }
    })
```

`h` says how the header stands (`h.on` once the top of the page is under it, `h.back`, `h.busy`, `h.pull`, and the
slides `h.scrolled` and `h.pulled` for a `View.follow`), and what you call on it inside a box makes that box move as a
header's parts do, with no `draw`:

| Call | The box |
|---|---|
| `h.arrives(v)` | comes in as the top of the page goes under the header |
| `h.leaves(v)` | fades as it does, and is gone before the header's own title begins to come |
| `h.grows(v, share)` | grows when the page is pulled past its top (not with Reduce Motion) |
| `h.holds(v)` | stays while pages come and go, fading into the other page's |
| `h.crosses(v)` | is gone before the other page's shows: a title |

`h.back_key` presses the way back, by finger, mouse, keyboard and Android's Back. `h.leading`, `h.trailing` and
`h.foot` place what the page says of `vein.leading`, `vein.trailing` and `vein.foot`, so your header takes the same
actions as Vein's. The Gallery's "Headers" page ([header_looks.blood](../gallery/header_looks.blood)) draws a
newspaper's head and a floating capsule this way.

## Cards of a grid

`board.bare.grid`, after `vein add board`, is the same for cards in columns and rows: your block draws every part and is
told how it is in a `board.CardAt`. While `e` is disabled no card is lifted, resized, taken away or moved. See [With no look at all](components.md#with-no-look-at-all).

## Cards carried between columns

`board.bare.columns` is `board.columns` with nothing drawn, after `vein add board`. You keep the columns and a
`board.Board` and follow what it sends with `Board.follow`. Cards are held and carried, a screen with room for one
column shows one and turns to the next as a card is held by its side, each column scrolls its own and makes only the
cards near the screen, and the keyboard and a screen reader move them.

The blocks draw a column's head, a card (`state.lifted` is the one in the hand) and what is under a column that fills
the screen. `board.bare.ColumnsSpec` has the grounds behind a column and a card, the space, and how high that foot is.

```blood
pub enum Msg { Plan(board.Tap) }
pub struct Week { pub columns: Vec<board.Column> = [], pub plan: board.Board = board.Board {} }

pub fn Week.on(mut s: Week, msg: Msg) {
    match msg { .Plan(t) => if s.plan.follow(t, mut s.columns) is .Some(card) { let _ = card } }
}

pub fn week(mut v: ui.View<Msg>, e: vein.Env, s: Week) {
    let ground = v.style(ui.Style { bg: .Some(e.color(.Tertiary)), radius: 6.0 })
    let card = v.style(ui.Style { bg: .Some(e.card(v)), radius: 4.0, pad: ui.Insets.all(8.0) })
    board.bare.columns(mut v, e, "plan", s.columns.view_of(), s.plan, { t => .Plan(t) }, { id => "Card $id" }, { mut v, c =>
        vein.text(mut v, e, "title", s.columns[c].title, .Headline, .Primary)
    }, { mut v, id, move state =>
        let words = if state.lifted { "Holding $id" } else { "Card $id" }
        vein.text(mut v, e, "words", words, .Body, .Primary)
    }, { mut v, at => vein.page_dots(mut v, e, s.columns.len(), at) }, board.bare.ColumnsSpec { ground, card, foot: 8.0 })
}
```

## A command palette

`vein.bare.palette` is everything `vein.palette` does but its look. Call it in `draw`: it binds the keys of every
command and cmd+k, searches what was typed, and hands back what to show, `p`. You keep a `vein.Palette` and follow what
it sends with `Palette.follow`, as for `vein.palette`.

Draw it in a `vein.bare.layer` that closes with `p.close`. `p.field` is the field, with Backspace and the way back out of
a further list. `p.rows` are the lines: the arrows go round, Return and a press choose, the mouse takes the choice when
it moves, and the chosen one stays in sight. Your block draws a heading where `p.lines[i].head`, else a command;
`vein.bare.matched(p.lines[i].words, p.typed)` says which letters were typed, to set them apart. `p.title` names a
further list, and `p.leave()` is what a press on that name sends.

```blood
pub enum Msg { Found(vein.PaletteTap<Msg>), Water }
pub struct Garden { pub search: vein.Palette<Msg> = vein.Palette {}, pub watered: u64 = 0 }

pub fn Garden.on(mut s: Garden, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Found(t) => s.search.follow(t, mut cmds)
        .Water => s.watered += 1
    }
}

pub fn find(mut v: ui.View<Msg>, e: vein.Env, s: Garden) {
    let commands: Vec<vein.Command<Msg>> = [vein.Command { words: "Water the garden", send: .Water, keys: "cmd+g" }]
    let p = vein.bare.palette(mut v, e, s.search, commands, { move t => .Found(t) })
    vein.bare.layer(mut v, e, "find", p.open, .Some(p.close.clone())) { mut v, move o =>
        let ground = v.style(ui.Style { bg: .Some(e.card(v)), radius: 8.0 })
        o.panel(mut v, e, ui.Box { w: .Fixed(360.0), pad: ui.Insets.all(8.0), style: ground }) { mut v, move _p =>
            if p.title != "" { vein.text(mut v, e, "page", p.title, .Footnote, .Secondary) }
            p.field(mut v, e, "Search", ui.FieldSpec { h: .Fixed(40.0) }, { move words => .Found(.Typed(move words)) })
            if p.count == 0 { vein.text(mut v, e, "none", "Nothing by that name", .Body, .Secondary) }
            p.rows(mut v, e, 240.0, { i => 36.0 }) { mut v, i, move row =>
                let size: vein.TextStyle = if p.lines[i].head { .Footnote } else if row.on { .Headline } else { .Body }
                vein.text(mut v, e, "words", p.lines[i].words, size, .Primary)
            }
        }
    }
}
```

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
