# Cards a person rearranges

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `board` offers, added with `vein add board`. [Components](../components.md) shows how it is used.

- [Cards a person rearranges](#cards-a-person-rearranges): `grid`, `ColumnsSpec`, `columns`, `Column`, `Board`, `Tap`, `Board.follow`, `Spec`, `columns`, `Card`, `Grid`, `Part`, `Event`, `CardAt`, `Held`, `held`, `grid`, `grid_look`, `Columns`, `Row`, `Layout`

## Cards a person rearranges

### board.grid

All that `board.grid` does, with nothing drawn: your body is asked for every `board.Part`, `.Card` and the others, and
draws each or leaves it empty. Lifting, carrying, scrolling at the edges, dropping, leaving, the keys and VoiceOver
come with it, as do `Grid.layout` and `theme.feel`. `Grid.own` says nothing here.

The keys have no picture until you draw one: the box of `.Remove` and `.Resize` is pressed and pulled all the same.

```blood
board.bare.grid(mut v, e, "home", board.Grid { cards: s.cards(), arranging: s.arranging, bare: true }, { x => .Cards(x) }) { mut v, at =>
    if at.part == .Card { vein.text(mut v, e, "name", s.name(at.id), .Body, .Primary) }
    if at.part == .Remove { vein.text(mut v, e, "gone", "x", .Body, .Primary) }
}
```

```blood
pub fn grid<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, move grid: board.Grid, send: |board.Event| -> Msg, body: |mut ui.View<Msg>, board.CardAt| -> ())
```

### ColumnsSpec

How `columns` lies. `column` is the least a column is wide; with less room than all need side by side, one fills the
screen. `ground` is the style behind a column and `card` behind a card, which its press follows. `space` is between
the cards and inside a column. `foot` is how high what you draw under a single column is, such as dots.

```blood
pub struct ColumnsSpec { pub column: f32 = 240.0, pub ground: ui.StyleId = ui.StyleId.none(), pub card: ui.StyleId = ui.StyleId.none(), pub space: f32 = 8.0, pub foot: f32 = 0.0 }
```

### board.columns

All that `board.columns` does, drawn by you: cards are carried from column to column, a narrow screen shows one column
and turns to the next, each column scrolls its own and only the cards near the screen are made, and the keyboard and a
screen reader move them; right to left the first column is at the right. `columns`, `state`, `send` and `name` are those
of `board.columns`.

`head` draws the head of column `c`, and `card` what is on card `id`: with `s.lifted` it is the one in the hand.
`foot` draws what is under a column that fills the screen, told which of them shows, from 0.

```blood
let ground = v.style(ui.Style { bg: .Some(e.color(.Tertiary)), radius: 4.0 })
board.bare.columns(mut v, e, "plan", s.columns.view_of(), s.plan, { t => .Plan(t) }, { id => "Card $id" }, { mut v, c =>
    vein.text(mut v, e, "title", s.columns[c].title, .Headline, .Primary)
}, { mut v, id, move s => vein.text(mut v, e, "words", "Card $id", .Body, .Primary) }, { mut v, at => dots(mut v, e, at) }, board.bare.ColumnsSpec { card: ground })
```

```blood
pub fn columns<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, columns: [board.Column], state: board.Board, send: |board.Tap| -> Msg, name: |u64| -> str, head: |mut ui.View<Msg>, u64| -> (), card: |mut ui.View<Msg>, u64, move vein.bare.State| -> (), foot: |mut ui.View<Msg>, f32| -> (), spec: ColumnsSpec = ColumnsSpec {})
```

### Column

```blood
pub struct Column {
    pub id: u64
    pub title: str
    /// The cards in it, from the top, by their ids.
    pub cards: Vec<u64> = []
}
```

### Board

Which column a `board.columns` shows where only one fills the screen. Keep one in your state, `plan: board.Board = board.Board {}`,
and pass what it sends to `follow`.

```blood
pub struct Board {
    pub at: u64 = 0
}
```

### Tap

```blood
pub enum Tap {
    Press(u64)
    /// The card was let go in this column, `index` cards from its top.
    Move { card: u64, column: u64, index: u64 }
    Show(u64)
}
```

### board.Board.follow

Follows a tap: it moves the card in `columns` itself. `.Some` is a card that was pressed, for your app to open.
Save `columns` to keep where things were put.

```blood
pub fn Board.follow(mut b: Board, tap: Tap, mut columns: Vec<Column>) -> Option<u64>
```

### Spec

```blood
pub struct Spec {
    /// The least a column is wide. With less room than all of them need side by side, one fills the screen and its
    /// neighbour peeks in.
    pub column: f32 = 240.0
}
```

### board.columns

`columns` side by side, each scrolling its own cards, in all the room there is. `card` draws what is on a card and
`name` says what it is called, for a screen reader. Only the cards near the screen are made, as in `vein.list`, so a
board of thousands costs what a screenful does. Hold a card and carry it to where it belongs; near the side of a
narrow screen the next column comes. With the keyboard on a card, Option and an arrow move it; a screen reader has
the same as actions. Right to left the first column is at the right, and the next one comes from the left.

```blood
board.columns(mut v, e, "plan", s.columns, s.plan, t => .Plan(t), { id => "Card $id" }, { mut v, e, id =>
    vein.text(mut v, e, "words", "Card $id", .Body, .Primary)
})
// In on():  .Plan(t) => if s.plan.follow(t, mut s.columns) is .Some(id) { open card id }
```

```blood
pub fn columns<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, columns: [Column], state: Board, send: |Tap| -> Msg, name: |u64| -> str, card: |mut ui.View<Msg>, vein.Env, u64| -> (), spec: Spec = Spec {})
```

### Card

One card of a `grid`.

```blood
pub struct Card {
    /// Stays the same wherever the card goes.
    pub id: u64
    /// Takes two columns where the others take one: the whole width of a phone. A wide window shows as many columns
    /// of `theme.size.card_min` points as fit, so two wide cards can stand side by side there.
    pub wide: bool = false
    /// Its name for VoiceOver, as in "Move up Protein".
    pub label: str = ""
    /// While the page is arranged, the card has a handle on its corner: tapped or pulled, it asks for its other size.
    /// Such a card is then at least 76 points tall, so that its key and its handle each have a finger's room.
    pub resizes: bool = false
    /// Whether the other size is a larger one, which says which way the corner is pulled. Left out, a card of one column
    /// grows and a wider one shrinks.
    pub grows: Option<bool> = .None
    /// Columns it takes. A `wide` card takes at least two. No card is wider than the grid.
    pub across: u64 = 1
    /// Rows it takes: see `Layout.row` for how tall that is.
    pub down: u64 = 1
}
```

### Grid

```blood
pub struct Grid {
    pub cards: Vec<board.Card>
    /// Every card stands free on the page with a key that takes it away, and what is on the cards takes no touch.
    pub arranging: bool = false
    /// Your body draws the whole card, its ground and its padding, `at.w` wide and as tall as it likes. Round it as
    /// `theme.shape.card` does: the shadow and the edge of a lifted card follow that. For photos, coloured cards and
    /// icons.
    pub bare: bool = false
    /// Where cards that are taken away go to and come back from, such as a row of those that are off: that box's
    /// `View.scope_id`. Left out, or while that box is not there, a card shrinks and fades where it stands.
    pub tray: ui.Id = ui.Id.none()
    /// The parts your body draws in Vein's place. It is then asked for them too, with `at.part` saying which.
    pub own: Vec<board.Part> = []
    /// Columns, rows and gaps. Left out, halves and wide cards.
    pub layout: board.Layout = board.Layout {}
}
```

### Part

A part of a card of a `grid`, and of what stands round it. The grid keeps what each one does: where it is, how it
moves, what a finger and VoiceOver can do with it. These say only what it looks like.

```blood
pub enum Part {
    /// What is on the card. Always yours.
    Card
    /// What the card lies on, with its shadows: a box of the card's size, under what is on it.
    Under
    /// What shines over the card: the edge of a lifted one, the light that passes, the frame a pulled corner stretches.
    Over
    /// The place the card in the hand would land in, at that place's size.
    Place
    /// The key that takes a card away, in a box of 44 points at its top corner, where its words end.
    Remove
    /// The handle that resizes a card, in a box of 44 points at its bottom corner there.
    Resize
}
```

### Event

What the person did. Places are places in `Grid.cards`.

```blood
pub enum Event {
    /// `vein.move_item(mut s.cards, from, to)`. `from` and `to` are the same when a card was touched and left.
    Move(u64, u64)
    /// The key that takes a card away was tapped and the card has shrunk out of sight: take it out of `cards`. One that
    /// you keep comes back. The tap itself is first told as a `Move` of the card onto itself. With nothing to see going,
    /// as with Reduce Motion, this comes with the tap.
    Remove(u64)
    /// The handle of a card that `resizes` was tapped, or pulled and let go. Give the card its other size: `wide`,
    /// `across` and `down`, or what is on it. It grows or shrinks on a spring while the others make room.
    Resize(u64)
}
```

### CardAt

The card being drawn, and how it is, with the names of `vein.bare.State`: what is so is a `bool`, what moves is a
`ui.Slide`. For `.Card`, `w` is the width inside its padding, or the whole card's in a `bare` grid; for the other
parts `w` and `h` are the size of the part's box. While its handle is pulled far enough that letting go would resize
it, `w` and `wide` already say what it would be.

A finger that carries a card costs no `draw`, so what moves all the time comes as a number for `View.follow`.

```blood
pub struct CardAt {
    pub id: u64
    pub w: f32
    /// It takes more than one column.
    pub wide: bool
    /// It is in the hand.
    pub lifted: bool
    pub part: board.Part
    pub h: f32
    /// The page is being arranged.
    pub editing: bool
    /// It was let go and has not got to its place yet.
    pub settling: bool
    /// Its handle is pulled far enough that letting go resizes it.
    pub armed: bool
    /// From 0 to 1 as it comes up into the hand. It overshoots a little, as a spring does.
    pub lift: ui.Slide
    /// From 0 to 1 as it comes to stand free on the arranged page.
    pub free: ui.Slide
    /// How far a finger has pulled its handle, across and down, in points.
    pub pull_x: ui.Slide
    pub pull_y: ui.Slide
    /// Where on the card the finger took hold, from 0 to 1.
    pub grab_x: f32
    pub grab_y: f32
    /// A finger or a key holds the arranged card.
    pub pressed: bool
    /// The keyboard is on the arranged card.
    pub focused: bool
    /// From `vein.Env`.
    pub disabled: bool
    /// Above 0 while it passes over other cards on its way to its new place.
    pub passing: ui.Slide
    /// From 0 to 1 as it goes away, after its key.
    pub leaving: ui.Slide
    /// The grid runs right to left: the key is at the card's left and the handle at its bottom left.
    pub mirrored: bool
    /// What Vein's own parts need besides.
    shine: Shine
}
```

### Held

The card in the hand of a grid: its place in `Grid.cards`, and the place it would go to if let go now.

```blood
pub struct Held { pub from: u64, pub to: u64 }
```

### board.held

The card that is in the hand of the grid declared with `key` in this box, for what your app shows meanwhile, such as
a place to drop it on. `.None` while there is none.

```blood
if board.held(mut v, "home") is .Some(up) { vein.text(mut v, e, "moving", names[up.from].clone(), .Footnote, .Secondary) }
board.grid(mut v, e, "home", board.Grid { cards }, send) { mut v, at => body(mut v, at) }
```

```blood
pub fn held<Msg>(mut v: ui.View<Msg>, key: str) -> Option<board.Held>
```

### board.grid

Cards in columns that a person can put in their own order, resize and take away. Heights come from what is on the
cards, or from `layout.row`. Holding a card lifts it, also when not `arranging`. On a card with a `context_menu` of its own the hold shows
the menu, and a finger that goes on lifts the card. Your app keeps the order, `grid.cards`, and whether it is being
arranged. A card that comes or goes while the grid is on screen comes from `grid.tray` or goes there. With the
keyboard on a card, Option and an arrow move it.

The body draws what is on each card. Name a `board.Part` in `grid.own` and it is asked to draw that too, in Vein's
place: what a card lies on, what shines over it, the landing place, the key and the handle. `board.grid_look` draws
Vein's look of a part from the same `CardAt`, so a body can keep it and add to it.

```blood
board.grid(mut v, e, "home", board.Grid { cards: s.cards(), arranging: s.arranging }, { x => .Cards(x) }) { mut v, at =>
    vein.text(mut v, e, "name", s.name(at.id), .Headline, .Primary)
}
```

```blood
pub fn grid<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, move grid: Grid, send: |Event| -> Msg, body: |mut ui.View<Msg>, CardAt| -> ())
```

### board.grid_look

Vein's look of one part of a grid's card, from the `CardAt` your body gets: the grid calls it for every part that is
not in `Grid.own`, and a body that has a part there can call it too and draw on top. `.Card` has no look of Vein's.

```blood
board.grid(mut v, e, "home", board.Grid { cards: s.cards(), own: [.Place] }, { x => .Cards(x) }) { mut v, at =>
    if at.part is .Place { vein.text(mut v, e, "here", "Here", .Caption, .Secondary) }
    else { vein.text(mut v, e, "name", s.name(at.id), .Headline, .Primary) }
}
```

```blood
pub fn grid_look<Msg>(mut v: ui.View<Msg>, e: vein.Env, at: board.CardAt)
```

### Columns

How many columns a grid has.

```blood
pub enum Columns {
    /// As many of `theme.size.card_min` points as fit, and at least two.
    Auto
    Count(u64)
    /// As many as fit that are at least this many points wide, and at least one.
    Least(f32)
}
```

### Row

How tall a row is.

```blood
pub enum Row {
    /// As tall as the tallest of the cards in it. A card of two rows is as tall as both with the gap between them, and
    /// makes them taller only when what is on it needs that.
    Content
    /// This many points.
    Fixed(f32)
    /// As tall as a column is wide.
    Square
}
```

### Layout

How a grid lays its cards out. Left out, it is Vein's page of cards: halves and wide ones.

```blood
board.Layout { columns: .Count(4), row: .Square }
```

A card takes `Card.across` columns and `Card.down` rows. One wider than the grid is as wide as the grid. They are
placed in the order of `cards`, which is also the order of VoiceOver, of the keys and of `Move`.

```blood
pub struct Layout {
    pub columns: board.Columns = .Auto
    /// Points between cards, across and down. `.None` is `theme.size.card_gap`.
    pub gap: Option<f32> = .None
    pub row: board.Row = .Content
    /// `false`: a lone card keeps its width. `true` (the default): it fills its row in a grid of two columns only, such
    /// as a phone's, except while the page is arranged. A card that should be wide in a wider grid takes a wider size
    /// itself (`Card.wide`, `Card.across`).
    pub stretch: bool = true
    /// A small card later in the order fills a hole that an earlier, wider one left. Off, no card stands before the one
    /// that comes before it.
    pub fill: bool = true
    /// Where a row that its cards do not fill stands: at its start, in its middle (`.Center`) or at its end;
    /// `.Baseline` is `.Start`. A lone card that `stretch` widens fills its row. A row that a card of several rows stands
    /// in stays where it is.
    pub short: ui.Align = .Start
}
```
