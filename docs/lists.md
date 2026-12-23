# Lists

`sui.list` is one list that can do all of this together, on 100,000 rows: rows that move to their places when the data
changes, swipe actions, reordering, selection, sections with titles that stay, loading more, and your own animations.
Only the rows near the screen are drawn. Put it in a `navigation`, `form` or `sheet`, or any view that scrolls.

To see it, open Lists in the Gallery and go to "Lists that move".

## Ten rows with delete

```blood
pub struct Fruit { pub id: u64, pub name: str }
pub enum FruitMsg { Fruit(sui.ListEvent) }

pub fn fruit_list(mut v: ui.View<FruitMsg>, e: sui.Env, fruit: [Fruit]) {
    sui.list(mut v, e, "fruit", sui.ListSpec { count: fruit.len(), delete: true, empty: "No Fruit" }, { i => fruit[i].id }, { x => .Fruit(x) }) { mut v, r =>
        if r.part is .Row { sui.row(mut v, e, "row") { mut v => sui.span(mut v, e, "name", fruit[r.row].name, .Body, .Primary) } }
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
- **What to send** when something happens: a `sui.ListEvent`, wrapped in your message.
- **The row.** It is called for rows, and for whatever else you say you draw yourself (`r.part`).

## Events

| `ListEvent` | When |
|---|---|
| `Delete { row, key }` | The delete button, or a long pull |
| `Action { row, key, id }` | One of your buttons, by its `Swipe.id` |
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
pub enum TaskMsg { Tasks(sui.ListEvent) }

pub fn task_list(mut v: ui.View<TaskMsg>, e: sui.Env, tasks: [Task]) {
    let spec = sui.ListSpec { count: tasks.len(), delete: true }
    sui.list_rows(mut v, e, "tasks", spec, { i => tasks[i].id }, { i => sui.RowSpec { leaving: tasks[i].leaving } }, { x => .Tasks(x) }) { mut v, r =>
        if r.part is .Row { sui.row(mut v, e, "row") { mut v => sui.span(mut v, e, "name", "Task ${tasks[r.row].id}", .Body, .Primary) } }
    }
}

pub fn task_on(mut tasks: Vec<Task>, msg: TaskMsg) {
    match msg {
        .Tasks(x) => match x {
            .Delete { key, .. } => for t in mut tasks { if t.id == key { t.leaving = true } }
            .Gone { key } => tasks.retain { t => t.id != key }
            .Action { .. } | .Move(_) | .Select { .. } | .Tap { .. } | .More | .Stage { .. } => ()
        }
    }
}
```

`list_rows` is `list` with one more closure: a `sui.RowSpec` for each row. It says whether the row is `selected` or
`leaving`, can be moved (`movable`) or chosen (`selectable`), what a screen reader calls it (`label`), and gives it its
own buttons or look. Write the row closure where you call the list: Blood does not let you keep it in a variable.

## Swipe actions

```blood
pub enum MailMsg { Mail(sui.ListEvent) }

pub fn mail_list(mut v: ui.View<MailMsg>, e: sui.Env, subjects: [str]) {
    let spec = sui.ListSpec {
        count: subjects.len()
        leading: [sui.Swipe { words: "Read", symbol: "envelope.open", color: .Some(e.theme.colors.tint), id: 1 }]
        trailing: [sui.delete_action(), sui.Swipe { words: "Flag", symbol: "flag", color: .Some(sui.same(0xff9230u32)), id: 2, face: .Over, width: 80.0 }]
        swipe: sui.SwipeSpec { give: 0.5, far: 0.6 }
    }
    sui.list(mut v, e, "mail", spec, { i => i }, { x => .Mail(x) }) { mut v, r =>
        match r.part {
            .Row => sui.row(mut v, e, "row") { mut v => sui.span(mut v, e, "subject", subjects[r.row], .Body, .Primary) }
            .Header(_) | .Footer(_) | .Action(_, _, _) | .Empty => ()
        }
    }
}
```

The first button of a side is the one at the edge of the screen, and the one a long pull chooses. One row is open at a
time, and scrolling closes it. `face` is `.Icon`, `.Words`, `.Over` (icon above words), `.Beside`, or `.Own`: then the
row closure draws the button, as part `.Action(side, place, shown)`, where `shown` goes from 0 to 1 as it comes out.

`SwipeSpec` sets the width of a button (`slot`), whether a long pull chooses (`full`) and how far it has to go (`far`),
how far a row has to be pulled to stay open (`open`), the resistance past the last button (`give`) and how much a flick
counts (`fling`).

## Reordering and edit mode

`reorder: .Hold` lifts a row that is held. `.Handle` puts a handle at its end. The page scrolls when a dragged row is
near the top or bottom. `editing: true` shows circles to choose rows with, and handles when rows can be reordered;
swiping is off meanwhile. You keep what is chosen, and say so in `RowSpec.selected`.

To keep rows out of places: `RowSpec.movable: false` for a row that stays put, and on a `Section`, `keeps: true` for
rows that may not leave it and `closed: true` for a group that takes none in.

## Sections

Give `sections` instead of `count`. The rows are numbered through all of them.

```blood
pub enum BoardMsg { Board(sui.ListEvent) }

pub fn board(mut v: ui.View<BoardMsg>, e: sui.Env) {
    let groups: Vec<sui.Section> = [sui.Section { count: 3, title: "To do" }, sui.Section { count: 2, title: "Done", footer: "Kept for a week.", closed: true }]
    sui.list(mut v, e, "board", sui.ListSpec { sections: move groups, reorder: .Handle }, { i => i }, { x => .Board(x) }) { mut v, r =>
        if r.part is .Row { sui.row(mut v, e, "row") { mut v => sui.span(mut v, e, "name", "Card ${r.row} in group ${r.section}", .Body, .Primary) } }
    }
}
```

Titles and footers stay on screen while their rows are in view (`sticky: false` turns that off). `own_header` and
`own_footer` have the row closure draw them, as parts `.Header(group)` and `.Footer(group)`.

## Loading, refreshing, scrolling

- **More rows:** `more: 5` sends `.More` when five rows or fewer are left below the screen, once for each count of
  rows.
- **Pull to refresh** belongs to the screen: `refresh` in the `sui.Bar` of `navigation`.
- **Empty:** `empty`, `empty_symbol` and `empty_hint`, or `own_empty: true` to draw part `.Empty` yourself.
- **To a row:** `scroll_to: .Some(sui.ScrollTo { row: 500, turn: s.turn })`. Raise `turn` to ask again. A page that is
  still growing may not reach that far yet: it goes on there for a second more, unless a finger moves it. `row: sui.END`
  is the end of the list.
- **Far from the end:** `away: 240.0` sends `.Away(true)` once the end is more than 240 points below the screen and
  `.Away(false)` once it is back, for a button that goes there with `row: sui.END`.
- **A chat:** `stays_at_end: true` opens at the last row and stays there as rows arrive, unless the person has scrolled
  up. Older rows added above do not move what is on screen.
  Where something floats over the foot of the page (a box over a `layered_sheet`), `under` is the points of the
  page below the list that it covers, so that the last row stays above it.

## Looks

`Theme.rows` is a `sui.RowLook` for every list in the app, `ListSpec.look` for one list and `RowSpec.look` for one row.
Each replaces the one before **as a whole**, so give all you want to differ. It has the background and pressed color,
corner, inset, the gap between rows (with one, every row is a card), least height, the separator line and its insets,
and the scale, corner and shadow of a lifted row. A row is painted with `bg`; `filled: false` paints nothing behind it, for rows of cards whose soft shadows would otherwise be painted over by the row after. A row is cut off at its edges; `clips: false` lets what it draws
reach past them, such as the shadow of a card inside a plain row.

```blood
pub fn cards() -> sui.RowLook {
    sui.RowLook { corner: .Some(16.0), inset: 16.0, gap: 8.0, line: false, lift_scale: 1.06, lift_shadow: 0.3 }
}
```

`plain: true` draws rows across the whole width instead of in a card. When every row has the same height, `row_height`
makes a long list a little faster, and `scroll_to` exact.

## Hooks into the movement

`ListSpec.motion` is a `sui.ListMotion`: a spring each for rows making room, appearing, leaving, a swiped row, edit
mode and scrolling to a row.

```blood
pub fn bouncy() -> sui.ListMotion {
    sui.ListMotion { make_room: ui.motion.SETTLE, leave: ui.motion.SETTLE }
}
```

The row closure gets a `sui.ListRow` that says how far along each animation is, so a row can draw itself from it:
`came` (0 to 1, appearing), `gone` (leaving), `swiped` (points aside), `lifted` (0 to 1), `editing` (0 to 1),
`pressed` (0 to 1) and `selected`. With `stages: true` you also hear when each gesture starts and ends.

## Screen readers

Rows offer their buttons as actions, and "Move up" and "Move down" when they can be reordered. A row is named by
`RowSpec.label` in them, so give one.

## Other components

`lazy_section` and `lazy_grid` are for long lists that are only looked at. `swipe_row` gives one row of a `section`
swipe actions, and `reorder` lets a few rows change places.
