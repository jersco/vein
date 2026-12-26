# Behaviour without a look

An app changes a look in one of three steps, each made of the one below it:

1. **The ready component.** `vein.toggle(..)`, one line, Vein's look (theme, `only`, `with`, painters).
2. **One part of your own.** `vein.toggle_with(..) { mut v, t => .. }`: your thumb, your row, your trigger. The rest
   stays Vein's.
3. **The behaviour alone.** `vein.bare.toggle(..) { mut v, t => .. }`: you draw everything, and get touch, drag, mouse,
   keyboard, focus, screen reader words, haptics, right to left, Reduce Motion and the animated numbers.

Vein's own component is written with step 3 through its public calls, so a behaviour is written once.

Ideas come from [React Aria's render props](https://react-aria.adobe.com/styling) (the drawing is handed named states),
[its customization](https://react-aria.adobe.com/customization) (a hook under every component),
[Radix's parts](https://www.radix-ui.com/primitives/docs/components/slider) (track, range, thumb),
[Ark](https://ark-ui.com/docs/guides/component-state) and [Flutter's `RawMenuAnchor`](https://api.flutter.dev/flutter/widgets/RawMenuAnchor-class.html)
(a raw widget that leaves look and animation to the caller).

## The state your drawing gets

One `Copy` struct, `vein.bare.State`, with the same names in every part. It is the idea of `board.grid`'s `board.CardAt`
and reads the same way: what is so is a `bool` field, what moves is a `ui.Slide` for `View.follow`, and Vein's own look
is drawn from the same value (`vein.toggle_look(v, e, s)`), as the grid's is meant to be.

| Field | Meaning |
|---|---|
| `on` | on, ticked or chosen |
| `pressed` | a finger, the mouse or a key holds it |
| `lifted` | a finger carries it, as a card of a grid |
| `focused` | the keyboard is here and it should show; for a field, it is typed in |
| `disabled`, `busy` | from the `Env` |
| `open` | a menu, a disclosure or an overlay is open |
| `invalid` | a field tells what is wrong with it |
| `active` | the line the arrow keys or a sliding finger are on |
| `value` | a range's value |
| `pos` | where a range's thumb is, 0 to 1, in a `draw` that runs as it moves |
| `grip`, `past` | what is added to `at` while a range's thumb catches up with a finger, and past an end |
| `part` | which part the block is asked for, see "Level 2" |
| `at` | the live number the part moves by: thumb 0 to 1, open 0 to 1 |
| `press`, `lift` | the live numbers of a press and of being in the hand, 0 to 1 |
| `s.hovered(v)` | the mouse is over it. A call, not a field: asking makes the mouse's moving run `draw`, so only who asks pays |

The app still owns every value: the behaviour keeps only what is passing (a finger, a highlight).

## Two forms, sketched

**Form A, a block for each slot.** The behaviour lays the parts out and moves them; the app fills them.

**Form B, one block and marker calls.** The behaviour opens one box, makes all of it the thing that is pressed, and
hands the block the state. What the app has to say is what moves (`t.thumb(v)`), for a switch what a finger may drag
(`t.swipe(v)`), and for a field where the text is (`f.input(v, ..)`).

Both were written out for all four and put through the compiler.

### Toggle

```blood
// A: size of the track and thumb, then a block for each
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", s.wifi, { on => .Wifi(on) }, 52.0, 32.0, 28.0,
    { mut v, move t => shape(mut v, "bg", 52.0, 32.0, if t.on { green } else { grey }) },
    { mut v, move _t => shape(mut v, "dot", 28.0, 28.0, white) })

// B
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", ui.Box {}, s.wifi, { on => .Wifi(on) }) { mut v, move t =>
    v.col("track", ui.Box { w: .Fixed(52.0), h: .Fixed(32.0), pad: ui.Insets.all(2.0), style: ground(mut v, t.on) }) { mut v =>
        t.swipe(mut v)
        v.col("thumb", ui.Box.fixed(28.0, 28.0)) { mut v =>
            t.thumb(mut v)
            shape(mut v, "dot", 28.0, 28.0, white)
        }
    }
}
```

How far the thumb goes is `vein.bare.ToggleSpec { travel: 20.0 }`, which is what a track of 52 and a thumb of 28 need.

### Slider

```blood
// A
vein.bare.range(mut v, e, "volume", "Volume", s.volume, { x => .Volume(x) }, vein.bare.RangeSpec { thumb: 28.0 },
    { mut v, move _r => shape(mut v, "line", 200.0, 4.0, grey) },
    { mut v, move r => shape(mut v, "dot", 28.0, 28.0, if r.lifted { blue } else { white }) })

// B
vein.bare.range(mut v, e, "volume", "Volume", ui.Box { h: .Fixed(44.0) }, s.volume, { x => .Volume(x) }) { mut v, move r =>
    vein.shape(mut v, "line", .Fill, .Fixed(4.0), grey, .Capsule, 2.0)
    v.col("thumb", ui.Box.fixed(28.0, 28.0)) { mut v =>
        r.thumb(mut v)
        shape(mut v, "dot", 28.0, 28.0, if r.lifted { blue } else { white })
    }
}

// two ends (not built: no component of Vein's has two ends yet)
vein.bare.span(mut v, e, "price", "Price", s.low, s.high, { a, b => .Span(a, b) }) { mut v, move low, move high =>
    v.col("low", ui.Box.fixed(28.0, 28.0)) { mut v => low.thumb(mut v) }
    v.col("high", ui.Box.fixed(28.0, 28.0)) { mut v => high.thumb(mut v) }
}
```

The least, the most and the step are `vein.Range` in the spec. `vein.bare.stepper` is the same range by presses: its
block places the two steps with `st.less(..)` and `st.more(..)`, each with a state of its own.

### Menu and select

```blood
// A: trigger, ground of the panel, one line
vein.bare.select(mut v, e, "sort", "Sort by", names, s.sort, s.menu, { x => .Sort(x) },
    { mut v, move _m => vein.text(mut v, e, "now", names[s.sort], .Body, .Primary) },
    { mut v, move _m => ground(mut v, e) },
    { mut v, move o, i => line(mut v, e, names[i], o.on, o.active) })

// B
vein.bare.select(mut v, e, "sort", "Sort by", names, s.sort, s.menu, { x => .Sort(x) }) { mut v, move m =>
    vein.text(mut v, e, "now", names[s.sort], .Body, .Primary)
    vein.bare.panel(mut v, m, 220.0) { mut v =>
        ground(mut v, e)
        for i in 0..names.len() {
            vein.bare.option(mut v, m, i, names[i]) { mut v, move o => line(mut v, e, names[i], o.on, o.active) }
        }
    }
}
// in `on`:  .Sort(x) => if s.menu.follow(x) is .Some(i) { s.sort = i }
```

All of the block outside the panel is the trigger. The behaviour owns each option: its press, the arrow keys, Home and
End, typing a letter to go to the next that starts with it, a finger that slides and lets go, what a screen reader
hears, a press outside, Escape and Back. `s.menu` is a `vein.bare.Select` the app keeps, as it keeps a `Combobox`: open,
and which line is active.

### Text field

```blood
// A
vein.bare.field(mut v, e, "email", "Email", vein.bare.FieldSpec { wrong: s.wrong.clone() }, s.email, { move x => .Email(move x) },
    { mut v, move _f => label(mut v, e, "Email") },
    { mut v, move f => ground(mut v, e, f.focused, f.invalid) },
    { mut v, move f => if f.invalid { error(mut v, e, s.wrong) } })

// B
vein.bare.field(mut v, e, "email", ui.Box { gap: 4.0 }, vein.bare.FieldSpec { holds: .Email, wrong: s.wrong.clone() }) { mut v, move f =>
    label(mut v, e, "Email")
    v.stack("box", ui.Box { h: .Fixed(44.0) }) { mut v =>
        ground(mut v, e, f.focused, f.invalid)
        f.input(mut v, e, "Email", "", s.email, ui.FieldSpec { h: .Fixed(44.0), style: look }) { move x => .Email(move x) }
    }
    if f.invalid { error(mut v, e, s.wrong) }
}
```

The name is an argument of `f.input`, so a field without one does not compile. An empty one, and a field whose block
never says `f.input`, fail a test and are said on the console. The block gets a `vein.bare.Field` with the same words
for how it is (`focused`, `invalid`, `disabled`).

## The choice: B

| | A: a block per slot | B: one block and markers |
|---|---|---|
| Reading the app's code | positional blocks and numbers: which `{ .. }` is the thumb? | each box says what it is |
| What can be drawn | the parts and layout the behaviour chose | anything: a label inside, two things that move, no thumb |
| Easy to get wrong | hard: the behaviour owns the geometry | a forgotten `t.thumb`: it stands still. The press, drag, keys and words are there all the same |
| Cost | every block is expanded in the behaviour's layout | a few plain calls around one block |

What Blood decides here, each found with the sketches:

- Closures are only call arguments and have no names, and a function that is not `@inline` cannot take a block that
  holds a block. So the public function is `@inline`.
- An `@inline` function may use a block it was given at one place only, and cannot hand it on to another function. So a
  behaviour gathers every value it could send before the app's block runs (one step less, one more, where a finger let
  go), makes the messages in one place with `[send(x) for x in values]`, and gives the messages to plain functions. A
  marker such as `t.swipe` sends one of them by its number (`View.hold_msg`, `View.answer_held`), so no `Msg` needs to
  be `std.Clone`.
- The block for an `@inline` function has to be written there. A component of an app that passes its own `send` on
  writes `{ x => send(x) }`.
- The state is handed over with `move`, or the compiler takes the block to keep a view of it: `{ mut v, move t => .. }`,
  as `popover` and `sheet` do with where they stand.

A block per item (`option`, a line of yours) is the same in both. `State` holds numbers only, no function and no message:
a line of a menu is pressed by the number of a message the view keeps (`View.hold_msg`, `View.button_held`).

### Level 2

As `Grid.own` does it: name the parts you draw, the block is asked for those and `s.part` says which; the rest stays
Vein's, and `_look` from the same state draws Vein's part, to keep it and add to it.

```blood
vein.toggle_with(mut v, e, "wifi", "Wi-Fi", s.wifi, { on => .Wifi(on) }, [.Thumb]) { mut v, t =>
    vein.toggle_look(mut v, e, t)
    vein.image(mut v, e, "tick", "checkmark", 14.0, .Primary)
}
```

`toggle_with` and `slider_with` are built; `menu_with`, `picker_with`, `select_with` come with their behaviours.
`vein.bare.Part` names the parts (`Track`, `Thumb`, `Fill`, and later `Trigger`, `Ground`, `Line`); `Whole` is what a
block of the behaviour alone is given.

### Names

One rule: the behaviour is `vein.bare.<what it does>`; the ready component keeps `vein.<name>`; with parts of your own
it is `vein.<name>_with`; Vein's look from a state is `vein.<name>_look`. Markers
are methods of `State` named after the part.

## Right to left and Reduce Motion

The engine mirrors layout under `direction: .RightToLeft` and does not mirror `v.shift`, `ui.Stop.x` or a drag
([right-to-left.md](right-to-left.md)). The behaviours do it where they move something: markers mirror their offset,
drags turn over. So a thumb placed with `t.thumb` is right in both, and one placed with a `v.follow` of your own is yours
to mirror. The left and right keys are not turned over yet: `View.adjusts` binds them and a screen reader's steps to the
same messages (`pkg/ui`). Vein's own slider keeps its direction (`keeps_direction`), as it did. Reduce Motion needs
nothing: the slides jump.

## Which component needs which behaviour

"New" is a behaviour to make, "has" one that is shared already, "none" is only drawing and needs no layer.

| Component | Behaviour | Today | Order |
|---|---|---|---|
| `pressable`, `button`, `button_row`, `icon_button`, `action_button`, `bar_item`, `bar_chip`, `copy_button`, `card_link`, `stat_link`, `cell`, `row`, `chip` | `bare.press` | each on `press_box` | 1, built |
| `toggle`, `check` | `bare.toggle` (`says: .Switch` or `.Tick`) | two | 2, built |
| `chip` as a filter | `bare.press` with `on` | has press | 1 |
| `slider`, `stepper` | `bare.range` (`thumb`, `fill`) and `bare.stepper` (`less`, `more`) | two | 3, built |
| `panes` divider, `color_panel` | `bare.range` later | own | after |
| `text_field`, `field`, `combobox` (its field) | `bare.field` | has `declared` | 4, built |
| `search_field`, `find_field`, `code_field` | `bare.field` | own | later |
| `text_editor`, `growing_field`, `styled_editor`, `markdown_editor` | `bare.field` for the ties; the editor is the system's | own | after |
| `menu`, `command_menu`, `combobox` list, `split_button`, `breadcrumb` overflow, `context_menu`, `confirmation_dialog`, a new `select` | `bare.select` and `bare.menu` | two panels (menu's own, combobox's own) | 5 |
| `picker`, `rating`, `color_picker`, `choices`, `pagination`, `week_strip`, `date_picker` days | `bare.choose` | `plate` and `slid_over` | 6 |
| `popover`, `alert`, `prompt`, `sheet`, `cover`, `toast`, `toasts`, `tooltip`, `palette`, `viewer`, `bottom_accessory` | `bare.overlay` | `View.present` | 7 |
| `accordion`, `unfold`, rows with `.Open`, heads in a `cell`, `tree` folders | `bare.fold` | `unfold` | 8 |
| `reorder`, `board.grid`, `board.columns`, `swipe_row`, `editable_tree` carrying | a sorting behaviour, later; `swipe_row`'s actions too | about ten lines shared | later |
| `tab_view`, `sidebar_view` | `bare.choose` (t3/shell-polish's files: to adopt) | own | theirs |
| `wheel`, `time_picker`, `date_wheel`, `duration_picker`, `pager`, `carousel`, `zoomable`, `drop_area`, `hold_button` | each is its own behaviour already; a `bare` one when a second look is wanted | own | later |
| `navigation`, `screen`, `navigation_stack`, `split_view`, `table`, `tree` | pages and data, not controls (t3/shell-polish for bars) | own | none |
| `badge`, `card`, `card_head`, `stat`, `tiles`, `callout`, `description_list`, `text`, `span`, `label`, `image`, `picture`, `avatar`, `reading`, `divider`, `heading`, `section`, `form`, layout, `progress_view`, `progress_parts`, `activity`, `gauge`, `meter`, `skeleton`, `placeholder`, `status`, `content_unavailable`, `keycap`, `key_hint`, `linked_text`, `rich`, `markdown`, charts | none | drawing | none |

### `item` and `track` again

[blocks.md](blocks.md) said no to `item` (menu, palette, tree and sidebar rows differ in height, ground and padding) and
to `track` (only `color_panel` would use it). Both reasons were about sharing looks between our own parts, and they still
hold for that. What is new is that an app draws: `bare.option` is `item` without its look, so the differences are the
caller's, and `bare.range` is `track` without its look. [packages.md](packages.md) said no to "a layer of behavior
without looks" because only our own parts would use it. Now apps do.
