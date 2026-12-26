# Cards a person rearranges

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `board` offers, added with `vein add board`. [Components](../components.md) shows how it is used.

- [Cards a person rearranges](#cards-a-person-rearranges): `Column`, `Board`, `Tap`, `Board.follow`, `Spec`, `columns`, `Card`, `Grid`, `Event`, `CardAt`, `grid`

## Cards a person rearranges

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
the same as actions.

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
    /// While the page is arranged, the card shows a key at its foot that asks for its other size. Such a card is then at
    /// least 76 points tall, so that each of its two keys has a finger's room.
    pub resizes: bool = false
}
```

### Grid

```blood
pub struct Grid {
    pub cards: Vec<board.Card>
    /// Every card shows its marks and a key that takes it away, and what is on the cards takes no touch.
    pub arranging: bool = false
    /// Your body draws the whole card, its ground and its padding, `at.w` wide and as tall as it likes. Round it as
    /// `theme.shape.card` does: the shadow and the edge of a lifted card follow that. For photos and coloured cards.
    pub bare: bool = false
}
```

### Event

What the person did. Places are places in `Grid.cards`.

```blood
pub enum Event {
    /// `vein.move_item(mut s.cards, from, to)`. `from` and `to` are the same when a card was touched and left.
    Move(u64, u64)
    Remove(u64)
    /// The corner key of a card that `resizes`. Give it its other size: `wide`, or what is on it. The card grows or
    /// shrinks on a spring while the others make room.
    Resize(u64)
}
```

### CardAt

The card being drawn: `w` points wide inside its padding, or the whole card's width in a `bare` grid.

```blood
pub struct CardAt {
    pub id: u64
    pub w: f32
    pub wide: bool
    pub lifted: bool
}
```

### board.grid

Cards in columns that a person can put in their own order and take away. Heights come from what is on the cards.
Holding a card lifts it, also when not `arranging`. On a card with a `context_menu` of its own the hold shows the
menu, and a finger that goes on lifts the card.
Your app keeps the order, `grid.cards`, and whether it is being arranged.

```blood
board.grid(mut v, e, "home", board.Grid { cards: s.cards(), arranging: s.arranging }, { x => .Cards(x) }) { mut v, at =>
    vein.text(mut v, e, "name", s.name(at.id), .Headline, .Primary)
}
```

```blood
pub fn grid<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, move grid: Grid, send: |Event| -> Msg, body: |mut ui.View<Msg>, CardAt| -> ())
```
