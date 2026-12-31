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

`toggle_with`, `slider_with` and `menu_with` are built; `picker_with`, `select_with` come with their behaviours.
`vein.bare.Part` names the parts (`Track`, `Thumb`, `Fill`, and later `Trigger`, `Ground`, `Line`); `Whole` is what a
block of the behaviour alone is given.

### Names

One rule: the behaviour is `vein.bare.<what it does>`; the ready component keeps `vein.<name>`; with parts of your own
it is `vein.<name>_with`; Vein's look from a state is `vein.<name>_look`. Markers
are methods of `State` named after the part.

## The keyboard under a sheet that is pulled

It stays up during the pull and goes at release. To follow the finger as in Contacts would take UIKit's own driven
dismissal: a `UIScrollView`'s `keyboardDismissMode` is tied to its own drag, and putting fields in a presented controller
is a large change in the host. Looked at on 26 December 2026 and left: do not start it again without a new way.

## Right to left and Reduce Motion

The engine mirrors layout under `direction: .RightToLeft` and does not mirror `v.shift`, `ui.Stop.x` or a drag
([right-to-left.md](right-to-left.md)). The behaviours do it where they move something: markers mirror their offset,
drags turn over. So a thumb placed with `t.thumb` is right in both, and one placed with a `v.follow` of your own is yours
to mirror. The left and right keys are not turned over yet: `View.adjusts` binds them and a screen reader's steps to the
same messages (`pkg/ui`). Vein's own slider keeps its direction (`keeps_direction`), as it did. Reduce Motion needs
nothing: the slides jump.

## Which component needs which behaviour

Every public part of `vein`, `board`, `chart` and `chat` that draws, 199 of them, has one mark:

- **a**: made of a behaviour in `vein.bare`. It presses, drags, types and says nothing by itself.
- **b**: to be made of one, or so far only in part.
- **c**: only a look or a movement. Nothing to press, drag, type or announce.
- **d**: not made of one, and not to be: it would only repeat blocks that are there. The line names what an app that
  draws its own takes.

`scripts/check/behaviours.mjs` holds the table to the code: a part without a line fails, and so does one marked **a** or
**c** that calls `press_box`, `View.on_click`, `View.pan`, `View.key`, `View.describe` or the like by itself.

Sixteen behaviours and a seventeenth for two fingers: `press`, `wheel`, `toggle`, `range`, `stepper`, `field`, `choose`, `list` (lines with a
highlight, keys and type ahead), `layer` (what opens over the page), `strip` (a row wider than its place), `swipe`, `reorder`, `split` (columns side by side), `sidebar` (a column of places or a drawer), `pages`
(tabs, pagers, stacks), `liftable` (something lifted and let go elsewhere) and `zoom`. A chip, a segment, a rating, a day, a tab and a line of a tree are one of them with
another drawing.

| Components | Mark | Behaviour | Family |
|---|---|---|---|
| `vein.pressable`, `vein.card_link`, `vein.stat_link` | a | press | — |
| `vein.toggle`, `vein.toggle_with`, `vein.toggle_look`, `vein.check`, `vein.check_look` | a | toggle | — |
| `vein.slider`, `vein.slider_with`, `vein.slider_look` | a | range | — |
| `vein.stepper` | a | stepper | — |
| `vein.text_field` | a | field | — |
| `vein.button`, `vein.button_row`, `vein.icon_button`, `vein.bar_item`, `vein.bar_chip`, `vein.action_button`, `vein.chip`, `vein.copy_button` | a | press — `press`, or `press_area` where the look is one box of several; a key drawn by you is a `press`, so none has a bare form of its own | — |
| `vein.hold_button` | a | press (`hold`) — held, or turned on and off by a tap. What repeats while held is `stepper` | — |
| `vein.drop_area` | a | press (`takes_drops`) — also takes files dragged onto it | — |
| `vein.linked_text`, `vein.rich`, `vein.markdown`, `vein.markdown_of`, `vein.markdown_with` | a | press — links in running words, ticks and the keys over a selection. Running words are no behaviour to draw anew: style them | — |
| `vein.callout`, `vein.state_tile` | a | press | charts and containers |
| `vein.steps` | d | a flow of your own is `vein.navigation_stack` (the slide, the swipe back, Android's Back) with `vein.bare.progress`, `bare.press` and `bare.shortcut`: [behaviour.md](../behaviour.md) has it | charts and containers |
| `vein.choices` | a | press — one of a set (`many`); a card of your own is a `press_area` with `on` and `many`, so no bare form | — |
| `vein.picker` | a | choose — its segments; its rows are press, a whole row | — |
| `vein.rating`, `vein.color_picker` | a | choose (`choice`, sweep) | — |
| `vein.date_picker` | a | press, pages — its days and arrows are pressed; its months turn as pages do | foundation |
| `vein.date_range`, `vein.week_strip`, `vein.pagination`, `vein.breadcrumb` | a | press — a day, a chip, a page or a step is a press that says whether it is chosen: nothing else is shared, so no bare form | — |
| `vein.wheel`, `vein.time_picker`, `vein.date_wheel`, `vein.duration_picker` | a | wheel — a wheel that snaps: it does not fit choose, whose places are all there | — |
| `chart.under_finger`, `chart.plot`, `chart.plot_with`, `chart.heat`, `chart.pie`, `chart.radar` | a | read — a finger reads along a chart, and the keys and a screen reader step it; not choose, which keeps your app's value | charts and containers |
| `vein.color_panel` | a | range — two strips, and its square of two axes, which is range's own and not public: one part of ours has a use for it | — |
| `vein.panes` | a | resize — a divider that is dragged; not range, which takes a tap and a finger anywhere in its box and goes sideways only | charts and containers |
| `vein.progress_view` | a | range (`progress`) — a value that is only read: a screen reader hears it, a fill grows with it | — |
| `vein.field`, `vein.search_field`, `vein.code_field`, `vein.time_field` | a | field — with its keys of a button that shows a password or empties it, of a code's digits and of the arrows of a time; a button of your own at a search's end is a press | — |
| `vein.growing_field`, `vein.text_editor`, `vein.styled_editor`, `vein.markdown_editor` | a | field — the system's own editor: what is typed, selected and said is the system's, with no box of ours around it (draw yours behind it), so no bare form | — |
| `vein.combobox` | a | field, list (`keys_under`), layer, press — the box, the keys, what floats and its lines: all of them are yours to draw from those four, so it has no bare form of its own | — |
| `vein.menu`, `vein.menu_with`, `vein.command_menu` | a | list, layer — the lines and their slide, the panel; the keys of a line are `shortcut` | — |
| `vein.split_button` | a | press, list, layer — two buttons and a menu | — |
| `vein.commands` | a | press (`shortcut`) — keys and the menu bar, with nothing drawn | — |
| `chat.composer`, `chat.entry_box`, `chat.working` | a | field, press | charts and containers |
| `chat.mention_field` | a | field, list — the names offered at the caret are `bare.lines` | charts and containers |
| `chat.heard_line` | c | none: a picture of what is heard | charts and containers |
| `vein.popover` | a | layer | — |
| `vein.alert`, `vein.prompt`, `vein.confirmation_dialog`, `vein.sheet`, `vein.cover`, `vein.toast`, `vein.toasts` | a | layer | — |
| `vein.tooltip` | a | `vein.bare.tooltip`: it waits for a resting mouse or a held finger, and stands what you draw on a layer of the engine's own, which takes no tap | overlays |
| `vein.bottom_accessory` | a | layer — a bar at the foot of its page, which gives it room | shell |
| `vein.on_hold` | a | layer — its `held` | — |
| `vein.context_menu` | a | layer, list — a held finger opens it (`bare.held`); its lines are a menu's | — |
| `vein.palette` | a | `vein.bare.palette`: made of `vein.bare.layer` and `vein.bare.list`, with the search, the field's keys and the further lists its own | overlays |
| `vein.sheet_bar` | a | press — its keys are Vein's buttons, which are made of press | — |
| `vein.zoomable`, `vein.viewer` | a | zoom — two fingers, a double tap | — |
| `vein.list`, `vein.list_rows` | a | list, press, swipe, reorder — the arrows go from row to row, as in `bare.lines`; a swiped row is `swipe`'s and a carried one `carry_row`'s | lists |
| `vein.row`, `vein.row_with`, `vein.cell` | a | press — a whole row that is pressed, with its switch, its tick or what it opens | lists |
| `vein.find_field` | a | field | lists |
| `vein.tree`, `vein.editable_tree` | a | `vein.bare.tree`: made of `vein.list` with a list's keys (`bare.line_keys`), and of what opens, carries and renames its lines | lists |
| `vein.table`, `vein.table_with` | d | a table of your own is `vein.bare.table_head` and `table_row`, `bare.resize` at a column's edge, `bare.held` for a row's menu and `bare.field` in a cell. Its own heads and rows run on the same presses, without their press animation | lists |
| `vein.swipe_row` | a | swipe | lists |
| `vein.reorder`, `vein.move_buttons` | a | reorder | lists |
| `vein.liftable` | a | liftable — `vein.bare.liftable` is it without the card | lists |
| `vein.accordion` | a | press — heads that open what is under them | lists |
| `vein.unfold` | c | none: opens room for what is there |  |
| `vein.side_scroll`, `vein.scroll_row` | a | strip — a row wider than its place | lists |
| `vein.pager`, `vein.carousel`, `vein.page_pan` | a | pages — one page of several, turned by a finger, a wheel, keys or a screen reader | lists |
| `vein.page_dots` | c | none: dots that are told where the pages are |  |
| `vein.tab_view`, `vein.tab_view_look` | a | tabs — the bar is `vein.bare.tabs`, and `tab_view_look` is Vein's drawing of it | shell |
| `vein.navigation_stack` | d | nothing of a look: you draw every page, and its head with `vein.bare.header`. The slide and the swipe back are the platform's own way, which `theme.motion.push` paces | shell |
| `vein.sidebar_view` | a | sidebar — a column of places or a drawer over the page, its finger, its edge and its keys | shell |
| `vein.workbench_view` | a | sidebar, split — named slots on one ground; the rail folds as a sidebar does, the row as a split does, and the fold keys and menu words are `shortcut` | shell |
| `vein.split_view` | a | split — which columns stand, the swipe back and the edges | shell |
| `vein.navigation`, `vein.hero_navigation`, `vein.screen` | a | header — made of `vein.bare.header` | shell |
| `board.bare.grid`, `board.grid_look` | a | reorder — the grid's behaviour, its own in `pkg/board`, and Vein's look of it | board |
| `board.grid` | d | `board.bare.grid` is it without the look | board |
| `board.bare.columns`, `board.columns` | a | reorder — the columns' behaviour, its own in `pkg/board`, and Vein's look of it | board |
| `board.held` | c | none: says which card is in the hand | board |
| `vein.card`, `vein.card_head`, `vein.stat`, `vein.tiles`, `vein.description_list`, `vein.text`, `vein.span`, `vein.ticking`, `vein.image`, `vein.image_in`, `vein.label`, `vein.rich_line`, `vein.badge`, `vein.status`, `vein.divider`, `vein.content_unavailable`, `vein.content_unavailable_with`, `vein.picture`, `vein.avatar`, `vein.avatar_group`, `vein.reading`, `vein.aloud`, `vein.figures`, `vein.pane`, `vein.shape`, `vein.Env.card`, `vein.Env.lifted`, `vein.card_part`, `vein.one_thing`, `vein.keycap`, `vein.key_hint` | c | none: grounds, words and pictures |  |
| `vein.growing_lines` | c | none: counts the lines that words need |  |
| `vein.skeleton`, `vein.skeleton_row`, `vein.skeleton_card`, `vein.placeholder`, `vein.activity`, `vein.progress_parts`, `vein.meter`, `chart.gauge`, `chart.funnel`, `chat.bubble` | c | none: waiting and reading a number |  |
| `vein.column`, `vein.beside`, `vein.beside_with`, `vein.padded`, `vein.middle`, `vein.framed`, `vein.aside`, `vein.buttons`, `vein.bar_group`, `vein.heading`, `vein.heading_with`, `vein.section`, `vein.form`, `vein.spacer`, `vein.in_section`, `vein.lazy_section`, `vein.lazy_grid`, `vein.masonry`, `vein.masonry_sized`, `vein.scroll_edge`, `vein.foot`, `vein.leading`, `vein.trailing`, `vein.head`, `vein.sheet_foot_h`, `vein.over_foot` | c | none: places things |  |
| `vein.arrive`, `vein.strike`, `vein.glide`, `vein.live`, `vein.drive`, `vein.release`, `vein.animate`, `vein.clock`, `vein.waited`, `vein.appear`, `vein.swap`, `vein.shakes`, `vein.addresses` | c | none: moves things, or is told things; draws nothing to touch |  |

### Who builds what

A family changes only its own files, and adds its own lines to this table, `docs/behaviour.md` and the changelog.

| Family | Behaviour files in `pkg/vein/bare` | Components' files |
|---|---|---|
| foundation | `state`, `press`, `toggle`, `range`, `field`, `choose`, `wheel`, `list` | `controls/`, `overlays/menu`, `markdown/`, `markdown_editor`, `foundation/linked` and `rich` |
| overlays | `layer`, `zoom` | the rest of `overlays/`, `foundation/zoomable` |
| lists | `swipe`, `reorder`, `liftable`, `strip` | `lists/`, `table/`, `layout/side_scroll`, `containers/accordion`, `unfold` in `foundation/motion` |
| shell | `split`, `sidebar`, `pages` | `shell/` |
| charts and containers | `read`, `resize` | `pkg/chart`, `pkg/chat`, `containers/` but the accordion |
| board | none of its own | `pkg/board` |

Order: `press` and `choose` are there, so every family can start. `layer` is wanted early: menus, the palette and the
combobox's list stand on it. Toasts want `swipe`, the pages of a pager and of tabs are one `pages`: shell and lists agree
on it before either writes it. `State` and `Part` are the foundation's: a family asks for a name rather than adding its
own.

### `item` and `track` again

[blocks.md](blocks.md) said no to `item` (menu, palette, tree and sidebar rows differ in height, ground and padding) and
to `track` (only `color_panel` would use it). Both reasons were about sharing looks between our own parts, and they still
hold for that. What is new is that an app draws: `bare.option` is `item` without its look, so the differences are the
caller's, and `bare.range` is `track` without its look. [packages.md](packages.md) said no to "a layer of behavior
without looks" because only our own parts would use it. Now apps do.
