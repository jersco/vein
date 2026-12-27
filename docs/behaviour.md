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
  does that with `v.lazy_show`.
- Lines that are kept some other way, as a tree's or your own, take the same keys with `vein.bare.line_keys`: give it a
  `v.declared()` asked before the lines, how many there are and which one the keys are on.

`vein.list` goes from row to row with the arrows, round from either end to the other, and Home and End go to its first
and last row, also ones not drawn yet. `vein.tree` has a list's keys, beside its own for folders.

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

Opened from a right-to-left place, the panel is laid out right to left. An `x` of your own in `v.follow` is yours to
mirror.

`vein.sheet`, `vein.cover`, `vein.alert`, `vein.prompt`, `vein.confirmation_dialog`, `vein.toast`, `vein.popover` and
`vein.viewer` are made of it, and so are `vein.palette` and the menu of `vein.context_menu`.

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

### With a mouse, keys or a screen reader

What `vein.zoomable`, `vein.bare.zoom` and `v.zoom_by_fingers` zoom is worked without fingers too, with nothing for
you to add:

- A mouse's wheel zooms it toward the pointer, a quarter larger or smaller a notch, and notches that follow each other
  add up. Its right and middle button drag it.
- Two fingers on a trackpad move it, and it glides on as the system says. A pinch zooms it, and so does Ctrl or Command
  with the wheel or with the two fingers, on the web, iPad, Mac and Android alike. That wheel is a pinch for anything
  that is pinched, `v.pan(.Pinch)` too.
- A turn of the wheel that begins where it can move nothing is the page's. Over one that is as it was at first and
  shows all of itself, in a page that scrolls, the wheel scrolls the page whichever way it turns: a double click, a
  pinch or the keys zoom it first. A turn that began by moving or zooming it stays with it until the wheel rests, so no
  page runs on under it.
- It is one stop of the Tab key, with the focus ring. There the arrows move it, and go on while held; = or + and -
  zoom it about its middle; 0 takes it back to how it was at first. When nothing has the keyboard and it is the only
  one on the screen, those keys are for it. An arrow that cannot move it scrolls the page as ever. A key your app binds
  with `View.key` is your app's.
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

`p.pages` draws the pages in sight and the ones beside, so there may be thousands. `p.page(i)` says how page `i` stands:
`m.on`, and what `m.reached` and `m.unreached` declare cross-fades as the pages go by. `p.at` is where they are, counted
in pages, for `View.follow`: a picture that moves at another pace. Where a page fills its place, none of this draws your
view while the finger moves.

A page fills the width there is. `peek` lets its neighbours show, and `width` makes pages narrower, several in sight, as a
strip that a flick takes as far as it is worth. The first pages of an app are the same call at full height with
`wheel_turns`, and a "Next" button of its own that sends the next page: the pages glide there.

`vein.pager`, `vein.carousel`, `vein.page_pan` and the months of `vein.date_picker` are made of it. For something else
that a notch of a wheel should turn, `View.turns_by_wheel` gives it to the box's `.Sideways` pan.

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
