# Lists

`vein.list` is one list that can do all of this together, on 100,000 rows: rows that move to their places when the data
changes, swipe actions, reordering, selection, sections with titles that stay, loading more, and your own animations.
Only the rows near the screen are drawn. Put it in a `navigation`, `form` or `sheet`, or any view that scrolls.

To see it, open Lists in the Gallery and go to "Lists that move".

## Ten rows with delete

```blood
pub struct Fruit { pub id: u64, pub name: str }
pub enum FruitMsg { Fruit(vein.ListEvent) }

pub fn fruit_list(mut v: ui.View<FruitMsg>, e: vein.Env, fruit: [Fruit]) {
    vein.list(mut v, e, "fruit", vein.ListSpec { count: fruit.len(), delete: true, empty: "No Fruit" }, { i => fruit[i].id }, { x => .Fruit(x) }) { mut v, r =>
        if r.part is .Row { vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.span(mut v, e, "name", fruit[r.row].name, .Body, .Primary) } }
    }
}

pub fn fruit_on(mut fruit: Vec<Fruit>, msg: FruitMsg) {
    match msg {
        .Fruit(x) => if x is .Delete { key, .. } { fruit.retain { f => f.id != key } }
    }
}
```

The three closures:

- **The key** of the row at a place. It stays the same when rows are added, removed or moved. That is how a row knows
  where to slide to. Do not give the place itself as the key, unless rows never move.
- **What to send** when something happens: a `vein.ListEvent`, wrapped in your message.
- **The row.** It is called for rows, and for whatever else you say you draw yourself (`r.part`).

## Events

| `ListEvent` | When |
|---|---|
| `Delete { row, key }` | The delete button, or a long pull |
| `Action { row, key, id }` | One of your buttons, by the number in its `msg` |
| `Move(m)` | A row was dropped somewhere else |
| `Select { row, key }` | A tap in edit mode |
| `Tap { row, key }` | A tap, with `tap: true` |
| `More` | `more` rows or fewer are left below the screen |
| `Away(far)` | the end went more than `away` points below the screen, or came back |
| `Gone { key }` | A leaving row has finished leaving |
| `Stage { key, what, stage }` | With `stages: true`: a swipe or drag started, crossed, was released, settled |

To do a `Move`, take the row out of your data at `m.from` and put it in at `m.to`:

```blood
pub fn move_row(mut names: Vec<str>, m: ui.ListMove) {
    let order: Vec<u64> = [i for i in 0..names.len() if i != m.from]
    let next: Vec<str> = [names[if i == m.to { m.from } else { order[if i > m.to { i - 1 } else { i }] }].clone() for i in 0..names.len()]
    names = move next
}
```

With sections, `m.from_group`, `m.to_group` and `m.to_index` say which group it left and where in the other it went.

## A row that leaves

Taking a row out of your data closes the others up. To have it shrink away first, say it is leaving, and take it out
when the list reports that it is gone:

```blood
pub struct Task { pub id: u64, pub leaving: bool = false }
pub enum TaskMsg { Tasks(vein.ListEvent) }

pub fn task_list(mut v: ui.View<TaskMsg>, e: vein.Env, tasks: [Task]) {
    let spec = vein.ListSpec { count: tasks.len(), delete: true }
    vein.list_rows(mut v, e, "tasks", spec, { i => tasks[i].id }, { i => vein.RowSpec { leaving: tasks[i].leaving } }, { x => .Tasks(x) }) { mut v, r =>
        if r.part is .Row { vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.span(mut v, e, "name", "Task ${tasks[r.row].id}", .Body, .Primary) } }
    }
}

pub fn task_on(mut tasks: Vec<Task>, msg: TaskMsg) {
    match msg {
        .Tasks(x) => match x {
            .Delete { key, .. } => for t in mut tasks { if t.id == key { t.leaving = true } }
            .Gone { key } => tasks.retain { t => t.id != key }
            .Action { .. } | .Move(_) | .Select { .. } | .Tap { .. } | .More | .Away(_) | .Stage { .. } => ()
        }
    }
}
```

`list_rows` is `list` with one more closure: a `vein.RowSpec` for each row. It says whether the row is `selected` or
`leaving`, can be moved (`movable`) or chosen (`selectable`), what a screen reader calls it (`label`), and gives it its
own buttons or look. Write the row closure where you call the list: Blood does not let you keep it in a variable.

## Swipe actions

```blood
pub enum MailMsg { Mail(vein.ListEvent) }

pub fn mail_list(mut v: ui.View<MailMsg>, e: vein.Env, subjects: [str]) {
    let spec = vein.ListSpec {
        count: subjects.len()
        leading: [vein.RowAction { words: "Read", symbol: "envelope.open", color: .Some(e.theme.colors.tint), swipe: .Leading, msg: 1u64 }]
        trailing: [vein.delete_action(), vein.RowAction { words: "Flag", symbol: "flag", color: .Some(vein.same(0xff9230u32)), face: .Over, width: 80.0, msg: 2u64 }]
        swipe: vein.SwipeSpec { give: 0.5, far: 0.6 }
    }
    vein.list(mut v, e, "mail", spec, { i => i }, { x => .Mail(x) }) { mut v, r =>
        match r.part {
            .Row => vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.span(mut v, e, "subject", subjects[r.row], .Body, .Primary) }
            .Header(_) | .Footer(_) | .Action(_, _, _) | .Empty => ()
        }
    }
}
```

Each button is a `vein.RowAction`: its words, symbol, `role` and `color`, and `msg`, which in a list is the number
reported as `.Action`. The first button of a side is the one at the edge of the screen, and the one a long pull chooses. One row is open at a
time, and scrolling closes it. `face` is `.Icon`, `.Words`, `.Over` (icon above words), `.Beside`, or `.Own`: then the
row closure draws the button, as part `.Action(side, place, shown)`, where `shown` goes from 0 to 1 as it comes out.

`SwipeSpec` sets the width of a button (`slot`), whether a long pull chooses (`full`) and how far it has to go (`far`),
how far a row has to be pulled to stay open (`open`), the resistance past the last button (`give`) and how much a flick
counts (`fling`).

## A row of its own

`vein.swipe_row` gives the same buttons to any row, one in a `vein.section` for instance. There one list holds both sides,
each action says which (`swipe: .Leading`, `.Trailing`, or `.Off` for one a screen reader has but no button shows), and
`msg` is your own message.

```blood
pub enum NoteMsg { Pin(u64), Delete(u64) }

pub fn note_row(mut v: ui.View<NoteMsg>, e: vein.Env, id: u64, words: str) {
    let actions: Vec<vein.RowAction<NoteMsg>> = [
        vein.RowAction { words: "Pin", symbol: "pin", swipe: .Leading, msg: .Pin(id) }
        vein.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) }
    ]
    vein.swipe_row(mut v, e, "note.${id}", actions) { mut v =>
        vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.text(mut v, e, "words", words, .Body, .Primary) }
    }
}
```

## Rows that are one button

`vein.row` is the row most lists are made of: a picture, a title with a line under it and a value at the end, any of
which can be left out ([all of it](components.md#rows)). You give it what to show and the messages to send. `tap` is
for the row and `actions` are swiped to, or done by a screen reader, which hears the row as one button with those
words and offers each action by name (`p.act(mut app, "Porridge", "Delete")`). A test finds it by some of them: `testing.containing("Porridge")`. `row_with` adds a button of its own at the
end.

```blood
pub enum Meal { Open(u64), Again(u64), Delete(u64), Undo, Kept }

pub fn meal_row(mut v: ui.View<Meal>, e: vein.Env, id: u64, name: str, at: str) {
    vein.row_with(mut v, e, "meal.${id}", vein.Row {
        title: name.clone(), picture: .Symbol("fork.knife")
        detail: [.Words(at.clone()), .Mark("P", e.theme.colors.tint, "14 g"), .Words("320 g")], value: "410 kcal"
        tap: .Some(.Open(id)), ends: .Button
        actions: [vein.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) }]
    }) { mut v =>
        vein.icon_button(mut v, e, "again", "Log again", "plus", .Again(id))
    }
}
```

The title takes 2 lines at most, 3 from a text size of 1.2, and ends in "…" where there is more. Where the value does
not fit beside the words, as on a narrow phone with large text, it stands under them, and the detail goes on to more
lines.

For content of your own, `vein.cell` makes the whole row one button. It reads the words in it, unless you give it
`said`, and a button inside it still works by itself.

```blood
pub fn weight_row(mut v: ui.View<Meal>, e: vein.Env, kilos: str) {
    vein.cell(mut v, e, "weight", vein.Cell { tap: .Some(.Open(0)), hint: "Opens the trend" }) { mut v =>
        vein.span(mut v, e, "name", "Weight", .Body, .Primary)
        vein.spacer(mut v)
        vein.span(mut v, e, "value", kilos, .Body, .Secondary)
    }
}
```

## A menu where it is held

`vein.row` and `vein.cell` also open their `actions` as a menu when the row is held. `vein.context_menu` does
the same around anything else you draw. It keeps itself open and closes itself, so there is nothing to keep in your app:
the line chosen sends its `msg`.

```blood
pub fn held_note(mut v: ui.View<Meal>, e: vein.Env, id: u64, words: str) {
    vein.context_menu(mut v, e, "note.${id}", [vein.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) }]) { mut v =>
        vein.text(mut v, e, "words", words.clone(), .Body, .Primary)
    }
}
```

On something that can be picked up (a row of `vein.reorder` or of a `list` with `reorder: .Hold`, a card of
`board.grid` or `board.columns`), holding opens the menu, and a finger that goes on 10 points closes it and takes the
thing along. So a line there is tapped: sliding from the hold onto a line works only where nothing lifts.

For something of your own that opens at a held place, `vein.on_hold` sends you where it is.

## Toasts that undo

A toast can undo what a row did. With an `action` it sends `closed` by itself after 8 seconds (`seconds` to choose),
so there is nothing to time yourself. While a screen reader is on it stays, with a button that dismisses it, which only
the screen reader reads.

```blood
pub fn meal_gone(mut v: ui.View<Meal>, e: vein.Env, gone: bool) {
    vein.toast(mut v, e, "gone", gone, "Meal deleted", "trash", .Kept, .Some(vein.ToastSpec { action: .Some(vein.ToastAction { words: "Undo", msg: .Undo }) }))
}
```

## Reordering and edit mode

`reorder: .Hold` lifts a row that is held, also one with a [menu where it is held](#a-menu-where-it-is-held).
`.Handle` puts a handle at its end. The page scrolls when a dragged row is
near the top or bottom. `editing: true` shows circles to choose rows with, and handles when rows can be reordered;
swiping is off meanwhile. You keep what is chosen, and say so in `RowSpec.selected`.

To keep rows out of places: `RowSpec.movable: false` for a row that stays put, and on a `Section`, `keeps: true` for
rows that may not leave it and `closed: true` for a group that takes none in.

## Sections

Give `sections` instead of `count`. The rows are numbered through all of them.

```blood
pub enum BoardMsg { Board(vein.ListEvent) }

pub fn board(mut v: ui.View<BoardMsg>, e: vein.Env) {
    let groups: Vec<vein.Section> = [vein.Section { count: 3, title: "To do" }, vein.Section { count: 2, title: "Done", footer: "Kept for a week.", closed: true }]
    vein.list(mut v, e, "board", vein.ListSpec { sections: move groups, reorder: .Handle }, { i => i }, { x => .Board(x) }) { mut v, r =>
        if r.part is .Row { vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.span(mut v, e, "name", "Card ${r.row} in group ${r.section}", .Body, .Primary) } }
    }
}
```

Titles and footers stay on screen while their rows are in view (`sticky: false` turns that off). `own_header` and
`own_footer` have the row closure draw them, as parts `.Header(group)` and `.Footer(group)`. The Tab key does not
count a pinned title as a bar: going back up with Shift+Tab, the row it stops on can be partly under the title.

## Loading, refreshing, scrolling

- **More rows:** `more: 5` sends `.More` when five rows or fewer are left below the screen, once for each count of
  rows.
- **Pull to refresh** belongs to the screen: `refresh` in the `vein.Bar` of `navigation`.
  A line of strokes lights from the middle as far as the page is pulled, and a wave runs through it while it loads.
- **Empty:** `empty`, `empty_symbol` and `empty_hint`, or `own_empty: true` to draw part `.Empty` yourself.
- **To a row:** `scroll_to: .Some(vein.ScrollTo { row: 500, turn: s.turn })`. Raise `turn` to ask again. A page that is
  still growing may not reach that far yet: it goes on there for a second more, unless a finger moves it. `row: vein.END`
  is the end of the list.
- **Far from the end:** `away: 240.0` sends `.Away(true)` once the end is more than 240 points below the screen and
  `.Away(false)` once it is back, for a button that goes there with `row: vein.END`.
- **A chat:** `stays_at_end: true` opens at the last row and stays there as rows arrive, unless the person has scrolled
  up. Older rows added above do not move what is on screen.
  Where something floats over the foot of the page (a box over a sheet), `under` is the points of the
  page below the list that it covers, so that the last row stays above it.

## Rows that come into view

`v.on_visible(seen: msg)`, after a node, sends `seen` once it has been seen, `gone` when it no longer is: for
impressions, a video that plays only while it can be seen, or loading what a row shows.

```blood
v.text_box("title", post.title, .Fill, .Hug, st)
v.on_visible(seen: .Seen(post.id), after: 1.0, gone: .Some(.Left(post.id)))
```

- `share: 0.5` is how much of the node, or of the page if it is larger than that, has to show; 0.0 is any of it.
- `after` is how many seconds it has to have shown.
- It is gone when it is scrolled out, under a sheet or another page, no longer drawn, or the app leaves the screen, and
  seen again it sends `seen` again.
- A node is told apart by its identity, so give rows keys (`vein.list` does). Where one place shows one thing after
  another, `of: post.id` says which: the old one is gone and the new one has yet to be seen.
- `draw` does not run to watch, and an app that watches nothing pays nothing.

For paging use `more` (above), which does not wait for a row to be seen.

## Columns of unequal height

`vein.masonry` puts pictures or cards of unequal height in columns, each in the column that is shortest when its turn
comes, and draws only those near the screen.

```blood
let spec = vein.Masonry { count: s.photos.len(), least_width: 150.0, more: 6 }
vein.masonry_sized(mut v, e, "wall", spec, { i => s.photos[i].id }, { i, width => width / s.photos[i].ratio }, { _ => .LoadMore }) { mut v, i =>
    photo(mut v, e, s.photos[i])
}
```

- `columns: 2` is how many; with `least_width`, as many as fit at least that wide, and never fewer than `columns`.
- `masonry_sized` is told each height for a width, so every place is exact from the start. `masonry` finds heights out
  by drawing, and `guess` is about how high an item is.
- `more` is as for `list`: `.More` when that many items or fewer are left below the screen, once for each count.
- New items at the end move nothing. A change further up places everything from there on again, and a new width places
  all again, both around the item at the top of the screen.
- A screen reader and the Tab key take the items by number, not column by column.

## Looks

`Theme.rows` is a `vein.RowLook` for every list in the app, `ListSpec.look` for one list and `RowSpec.look` for one row.
Each replaces the one before **as a whole**, so give all you want to differ. It has the background and pressed color,
corner, inset, the gap between rows (with one, every row is a card), least height, the separator line and its insets,
and the scale, corner and shadow of a lifted row. A row is painted with `bg`; `filled: false` paints nothing behind it, for rows of cards whose soft shadows would otherwise be painted over by the row after. A row is cut off at its edges; `clips: false` lets what it draws
reach past them, such as the shadow of a card inside a plain row.

```blood
pub fn cards() -> vein.RowLook {
    vein.RowLook { corner: .Some(16.0), inset: 16.0, gap: 8.0, line: false, lift_scale: 1.06, lift_shadow: 0.3 }
}
```

`plain: true` draws rows across the whole width instead of in a card. When every row has the same height, `row_height`
makes a long list a little faster, and `scroll_to` exact.

## Hooks into the movement

`ListSpec.motion` is a `vein.ListMotion`: a spring each for rows making room, appearing, leaving, a swiped row, edit
mode and scrolling to a row.

```blood
pub fn bouncy() -> vein.ListMotion {
    vein.ListMotion { make_room: ui.motion.SETTLE, leave: ui.motion.SETTLE }
}
```

The row closure gets a `vein.ListRow` that says how far along each animation is, so a row can draw itself from it:
`came` (0 to 1, appearing), `gone` (leaving), `swiped` (points aside), `lifted` (0 to 1), `editing` (0 to 1),
`pressed` (0 to 1) and `selected`. With `stages: true` you also hear when each gesture starts and ends.

## Screen readers

Rows offer their buttons as actions, and "Move up" and "Move down" when they can be reordered. A row is named by
`RowSpec.label` in them, so give one. What is written in a row that can be pressed, and is in its label, is not read a
second time: put the rest a screen reader should hear, such as a time, in the label too or leave it written.

## Other components

`lazy_section` is a `section` for many rows, of which only those near the screen are drawn. It takes each row's key, as
`list` does, so that a tick or a swipe stays with its row when others come or go. `lazy_grid` is for a long grid of cells
that are only looked at. `reorder` lets a few rows change places.
