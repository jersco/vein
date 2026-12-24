# Every component

<!-- Written by scripts/api.mjs from the comments in the code. Change those, not this page. -->

What `sui` offers, by part. [Components](../components.md) shows how they are used together.

- [Accordion](#accordion): `Fold`, `accordion`
- [Address](#address): `addresses`, `Link`, `Link.text`, `link`, `Link.on`, `Link.query`, `At`, `At.read`, `At.is`, `At.under`, `At.word`, `At.number`, `At.query`, `At.link`, `At.from_url`
- [Arrange](#arrange): `Card`, `CardGrid`, `CardEvent`, `move_item`, `CardAt`, `card_grid`, `reorder`
- [Board](#board): `BoardColumn`, `Board`, `BoardTap`, `Board.follow`, `BoardSpec`, `board`
- [Button](#button): `ButtonStyle`, `ControlSize`, `Role`, `ButtonSpec`, `button`, `buttons`, `button_row`, `pressable`, `icon_button`, `icon_button_sized`, `bar_group`, `bar_item`, `bar_chip`, `action_button`, `floating_button`
- [Callout](#callout): `CalloutKind`, `CalloutSpec`, `callout`
- [Card](#card): `CardSpec`, `card`, `card_with`, `card_link`, `card_foot`, `News`, `Stat`, `stat`, `stat_link`, `tiles`
- [Chart](#chart): `Mark`, `LineShape`, `Scale`, `Chart`, `trend`, `bars`, `sparkline`, `goal_place`, `under_finger`, `chart`, `chart_with`
- [Chat](#chat): `Composing`, `Composer`, `composer`, `heard_line`, `working`
- [Choices](#choices): `Choice`, `Choices`, `choices`
- [Code field](#code-field): `CodeSpec`, `code_field`
- [Color panel](#color-panel): `ColorPanel`, `ColorTap`, `ColorSpec`, `ColorPanel.follow`, `parse_hex`, `hex_code`, `color_panel`
- [Colors](#colors): `Tone`, `tone`, `same`, `Colors`, `Fills`, `Tinted`
- [Combobox](#combobox): `ComboTap`, `Combobox`, `Combobox.follow`, `ComboSpec`, `combobox`
- [Controls](#controls): `toggle`, `stepper`, `StepSpec`, `stepper_with`, `picker_segmented`, `picker_segmented_sized`, `picker_menu`, `picker_inline`, `color_picker`, `text_field`, `FieldOptions`, `field`, `text_editor`, `growing_lines`, `growing_height`, `growing_field`, `secure_field`, `FieldButton`, `search_field`, `progress_view`, `activity`, `check`
- [Copy button](#copy-button): `Copied`, `Copied.mark`, `Copied.at`, `CopyPhase`, `CopyEvent`, `copy_step`, `copy_button`, `copy_words_button`
- [Cover](#cover): `cover`, `cover_with`
- [Date picker](#date-picker): `Month`, `DateTap`, `Month.of`, `Month.next`, `Month.previous`, `Month.days`, `Month.blanks`, `DayLook`, `DayMark`, `DateSpec`, `date_picker`
- [Date range](#date-range): `DateRange`, `RangeTap`, `DateRange.follow`, `RangeSpec`, `date_range`
- [Description](#description): `Entry`, `description_list`, `description_list_with`
- [Dial](#dial): `gauge`
- [Draw](#draw): `table`, `table_with`
- [Drop area](#drop-area): `DropTap`, `DropSpec`, `drop_area`
- [Entry](#entry): `EntryBox`, `entry_box`, `hold_button`
- [Env](#env): `System`, `System.follow`, `Env`, `System.env`, `Env.say`, `Env.fill`, `Env.count`, `Env.in_language`, `System.say`, `System.fill`, `Env.with`, `Env.in_bar`, `Env.disabled`, `Env.loading`, `Env.is_disabled`, `Env.tuned`, `TextStyle`, `Ink`, `Env.pt`, `Env.face`, `Env.type_at`, `Env.type_of`, `Env.font_in`, `Env.font`, `Env.of`, `Env.lifted`, `Env.card`, `Env.color`, `Env.accent`, `Env.fill_ink`, `Env.on_fill`, `Env.words_in`, `Pane`, `Env.pane`, `pane`, `centered`, `shape`
- [Extras](#extras): `ToastRole`, `ToastAction`, `ToastSpec`, `toast`, `popover`, `on_hold`, `chip`, `skeleton`, `placeholder`, `rating`
- [Flow](#flow): `StepEvent`, `Steps`, `steps`
- [Funnel](#funnel): `Funnel`, `funnel`
- [Ghost](#ghost): `skeleton_row`, `skeleton_card`
- [Header](#header): `Bar`, `Refresh`, `BarTap`, `navigation`, `navigation_with`, `screen`, `screen_with`, `scroll_edge`
- [Heat](#heat): `Heat`, `heat`, `heat_with`
- [Held menu](#held-menu): `context_menu`
- [Hooks](#hooks): `live`, `drive`, `release`, `Anim`, `animate`, `clock`, `waited`, `Ease`, `Key`, `keyframes`, `after`, `Pose`, `fade`, `rise`, `fall`, `from_left`, `from_right`, `pop`, `Appear`, `appear`, `swap`
- [Icons](#icons): `Icon`, `Icon.name`
- [Item](#item): `RowButton`, `row_button`, `ItemPicture`, `Detail`, `ItemButton`, `Item`, `item_row`, `item_row_with`
- [Keys](#keys): `Chord`, `chord`, `chord_signs`, `chord_words`, `Keys`, `Keys.step`, `Keys.holds`, `KeySize`, `keycap`, `key_hint`, `hint_down`
- [Layout](#layout): `column`, `OnLine`, `WhenFull`, `Beside`, `beside`, `beside_with`, `padded`, `middle`, `framed`, `Aside`, `aside`
- [Linked](#linked): `Words`, `LinkedLook`, `linked_text`
- [List](#list): `lazy_section`, `lazy_grid`, `Section`, `Reorder`, `RowLook`, `ListMotion`, `ScrollTo`, `ListSpec`, `RowSpec`, `Side`, `RowPart`, `ListRow`, `Gesture`, `Stage`, `ListEvent`, `list`, `list_rows`
- [Markdown](#markdown): `MarkdownEvent`, `MarkdownSpec`, `markdown`, `markdown_of`, `markdown_with`
- [Mention](#mention): `Mention`, `mentioned`, `MentionField`, `mention_field`
- [Menu](#menu): `menu`, `menu_on`, `button_menu`, `menu_beside`, `Picked`, `Picked.run`, `command_menu`
- [Metrics](#metrics): `Shape`, `Mouse`, `Sizes`
- [Motion](#motion): `glide`, `unfold`
- [Navigation](#navigation): `navigation_link`, `disclosure_group`, `Path`, `Path.push`, `Path.pop`, `Path.clear`, `Path.at`, `Path.len`, `navigation_stack`
- [Now](#now): `Now`, `now_bar`, `now_bar_with`, `progress_parts`
- [Numbers](#numbers): `DateStyle`, `Env.whole`, `Env.decimal`, `Env.percent`, `Env.short`, `Env.amount`, `Env.parse_decimal`, `Env.date`, `Env.day`, `Env.today`, `Env.date_of`, `Env.clock`, `Env.first_weekday`, `Env.month_name`, `Env.weekday_name`
- [Pages](#pages): `CrumbTap`, `Breadcrumb`, `Breadcrumb.follow`, `breadcrumb`, `pagination`
- [Palette](#palette): `Command`, `PalettePage`, `Palette`, `PaletteTap`, `Palette.follow`, `Palette.into`, `commands`, `palette`
- [Panes](#panes): `Panes`, `PaneTap`, `Panes.follow`, `PanesSpec`, `panes`
- [Parts](#parts): `Component`, `PartKind`, `part_of`, `over`, `Parts`, `fill_rect`, `stroke_rect`
- [Picture](#picture): `PictureSpec`, `picture`, `avatar`, `Member`, `avatar_group`
- [Pie](#pie): `Part`, `Pie`, `pie`
- [Presentation](#presentation): `Action`, `alert`, `prompt`, `prompt_field`, `confirmation_dialog`
- [Pulse](#pulse): `Pulse`
- [Radar](#radar): `Series`, `Radar`, `radar`
- [Range](#range): `Range`
- [Reading](#reading): `ReadingSpec`, `reading`
- [Rich](#rich): `Run`, `rich`
- [Row](#row): `row`, `spacer`, `section`, `form`
- [Setting](#setting): `SettingSpec`, `setting`, `setting_block`, `setting_link`, `value_button`, `Flash`, `flash_step`, `section_heading`, `heading`, `folding`, `find_field`, `Find`, `Find.jump`, `Find.flash`, `found`
- [Shadows](#shadows): `Shadow`, `Shadows`
- [Sheet](#sheet): `Detent`, `SheetBar`, `SheetTap`, `sheet`, `footed_sheet`, `sheet_with`, `layered_sheet`, `sheet_foot_h`
- [Sheet bar](#sheet-bar): `sheet_bar`, `sheet_foot`
- [Side scroll](#side-scroll): `side_scroll`
- [Sidebar](#sidebar): `SidebarItem`, `Sidebar`, `SidebarTap`, `Sidebar.follow`, `SidebarAct`, `sidebar_step`, `SidebarPart`, `SidebarSpec`, `sidebar_view`
- [Slider](#slider): `slider`
- [Space](#space): `Gap`, `Space`, `Env.space`, `Env.margin`, `Env.over_caps`
- [Split](#split): `Split`, `SplitTap`, `Split.follow`, `Split.clear`, `Split.back`, `Split.show`, `Split.shown`, `Split.chosen`, `SplitSpec`, `Columns`, `split_columns`, `split_view`, `Env.beside`, `Env.shows_back`, `Env.chosen`
- [Split button](#split-button): `SplitButton`, `SplitButtonTap`, `SplitButton.follow`, `split_button`
- [Springs](#springs): `spring`, `springs`, `instant_spring`, `snap_spring`, `settle_spring`, `reflow_spring`, `glide_spring`, `morph_spring`, `pop_spring`, `Motion`, `Motion.paced`
- [State tile](#state-tile): `TileState`, `TileEvent`, `StateTile`, `state_tile`
- [Swipe](#swipe): `SwipeSide`, `RowAction`, `Face`, `delete_action`, `SwipeSpec`, `SwipeStage`, `swipe_row`, `Pages`, `pager`, `carousel`, `scroll_row`
- [Tab bar](#tab-bar): `Tab`, `Env.above_tabs`, `Env.over_tabs`, `tab_view`, `tab_view_with`
- [Table](#table): `Cell`, `Column`, `CellAt`, `TableSelect`, `TableNarrow`, `TableSpec`, `TableSort`, `Chosen`, `Chosen.has`, `Chosen.count`, `Chosen.clear`, `Chosen.set`, `Table`, `Table.row`, `TablePress`, `TableTap`, `TableDid`, `Table.follow`, `Table.changed`
- [Text](#text): `text`, `span`, `ticking`, `image`, `image_in`, `label`, `labeled_content`, `badge`, `status`, `divider`, `group_box`, `content_unavailable`, `content_unavailable_with`
- [Theme](#theme): `Theme`, `TextMotion`, `ProgressForm`, `Density`, `Forms`, `States`, `Only`, `Kinds`, `Theme.only`
- [Themes](#themes): `Theme.fit`
- [Time field](#time-field): `TimeField`, `TimeTap`, `TimeField.follow`, `time_field`, `parse_time`
- [Toasts](#toasts): `Notice`, `ToastTap`, `Toasts`, `Toasts.add`, `Toasts.len`, `Toasts.follow`, `toasts`
- [Tooltip](#tooltip): `TipPhase`, `TipEvent`, `tip_step`, `TipSide`, `TipSpec`, `tooltip`
- [Tree](#tree): `TreeItem`, `Tree`, `TreeTap`, `TreeEdit`, `TreeSpec`, `TreeNews`, `opened_tree`, `Tree.is_open`, `Tree.set_open`, `Tree.follow`, `Tree.edit`, `tree`, `editable_tree`
- [Type](#type): `Design`, `family`, `Type`
- [Viewer](#viewer): `Viewer`, `viewer`
- [Week strip](#week-strip): `WeekSpec`, `week_strip`
- [Wheel](#wheel): `wheel`, `time_picker`, `date_wheel`, `duration_picker`
- [Wrap](#wrap): `Bit`, `Piece`, `rich_starts`
- [Zoomable](#zoomable): `Zoomable`, `zoomable`

## Accordion

### Fold

One head of an `accordion`.

```blood
pub struct Fold {
    pub title: str
    /// A quieter line under the title, such as what is chosen inside.
    pub detail: str = ""
    pub symbol: str = ""
}
```

### sui.accordion

A card of heads of which `open` shows what is under it. A head that is pressed sends the one to open, or nothing when
it was the open one. `body` draws what is under head `i`, as the rows of the card: texts, toggles, buttons.

```blood
sui.accordion(mut v, e, "faq", folds, s.open, { i => .Open(i) }) { mut v, i =>
    sui.text(mut v, e, "answer", answers[i], .Body, .Secondary)
}
```

```blood
pub fn accordion<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, folds: Vec<Fold>, open: Option<u64>, send: |Option<u64>| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Address

### sui.addresses

The one line in `draw` that gives an app's pages their addresses. `here` is the place shown now, and `go` makes the
message for a place that comes from outside: the browser's Back and Forward, a reload, a link.

```blood
sui.addresses(mut v, s.here()) { a => .Go(Place.place(a)) }
```

On the web the address bar follows `here`. A new place makes a new entry when the person did something just before,
and takes the old one's place when they did not, as when `on` sends someone who is not signed in elsewhere, or when
only the query changed. While a layer is open or `View.on_back` is declared, the browser's Back takes that step.

`go` only shows the place: anybody can write an address and send it.

```blood
pub fn addresses<P: sui.Address + std.Clone, Msg>(mut v: ui.View<Msg>, here: P, go: |sui.At| -> Msg)
```

### Link

The address of one place, percent-encoded. Make one with `sui.link`.

```blood
pub struct Link { text: str }
```

### sui.Link.text

The address as it stands in a browser, such as "/recipes/5?sort=new".

```blood
pub fn Link.text(l: Link) -> str
```

### sui.link

The address of the place under these parts: `sui.link(["recipes", name])`. Any words may be a part, also "", "/" or
"..": they are encoded. No parts is the first page, "/".

```blood
pub fn link(parts: [str]) -> Link
```

### sui.Link.on

The whole web address of a place, to share or copy: `share.link(mut c, s.here().address().on("example.com"))`
gives "https://example.com/recipes/5". Name one of "domains" in app.json, and a phone that has the app opens it
there. With "web_base", name the folder too: "example.com/app".

```blood
pub fn Link.on(l: Link, site: str) -> str
```

### sui.Link.query

The same address with `name=value` after it, both encoded.

```blood
pub fn Link.query(move l: Link, name: str, value: str) -> Link
```

### At

An address that came in, taken apart and decoded. One that is too long or not well formed matches nothing: it is
only there as the `link` it came with.

```blood
pub struct At {
    parts: Vec<str>
    names: Vec<str>
    values: Vec<str>
    text: str
    broken: bool
}
```

### sui.At.read

Reads a path such as "/recipes/5?sort=new", as `Link.text` writes it: what a notification or a code you scanned
carries. A whole link with a site or a scheme in front goes through `At.from_url`.

```blood
pub fn At.read(path: str) -> At
```

### sui.At.is

Whether the address is this one part: `a.is("settings")`. `a.is("")` is the first page.

```blood
pub fn At.is(a: At, part: str) -> bool
```

### sui.At.under

What follows `part`, when the address starts with it and goes on: "/recipes/5" under "recipes" is "/5".

```blood
pub fn At.under(a: At, part: str) -> Option<At>
```

### sui.At.word

The one part that is left, decoded, whatever it says.

```blood
pub fn At.word(a: At) -> Option<str>
```

### sui.At.number

The one part that is left, where it is a number: figures only, and no more of them than a `u64` holds.

```blood
pub fn At.number(a: At) -> Option<u64>
```

### sui.At.query

What the query says for `name`, the first time it says it.

```blood
pub fn At.query(a: At, name: str) -> Option<str>
```

### sui.At.link

The address as it came, for the place that stands for one the app does not know: the browser keeps showing it.

```blood
pub fn At.link(a: At) -> Link
```

### sui.At.from_url

The address in a link from outside: `https://` one of `domains`, or one of the app's own `schemes`. `.None` for
any other, which is not the app's to open. A link that is too long or not well formed is an `At` that matches
nothing.

```blood
pub fn At.from_url(url: str, domains: [str], schemes: [str]) -> Option<At>
```

## Arrange

### Card

One card of a `card_grid`.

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

### CardGrid

```blood
pub struct CardGrid {
    pub cards: Vec<sui.Card>
    /// Every card shows its marks and a key that takes it away, and what is on the cards takes no touch.
    pub arranging: bool = false
    /// Your body draws the whole card, its ground and its padding, `at.w` wide and as tall as it likes. Round it as
    /// `theme.shape.card` does: the shadow and the edge of a lifted card follow that. For photos and coloured cards.
    pub bare: bool = false
}
```

### CardEvent

What the person did. Places are places in `CardGrid.cards`.

```blood
pub enum CardEvent {
    /// `sui.move_item(mut s.cards, from, to)`. `from` and `to` are the same when a card was touched and left.
    Move(u64, u64)
    Remove(u64)
    /// The corner key of a card that `resizes`. Give it its other size: `wide`, or what is on it. The card grows or
    /// shrinks on a spring while the others make room.
    Resize(u64)
}
```

### sui.move_item

Takes the item at `from` and puts it back at `to`, as a `.Move` of a `card_grid` or a `reorder` says.

```blood
pub fn move_item<T>(mut items: Vec<T>, from: u64, to: u64)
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

### sui.card_grid

Cards in columns that a person can put in their own order and take away. Heights come from what is on the cards.
Holding a card lifts it, also when not `arranging`; a card with a `context_menu` of its own keeps its menu then.
Your app keeps the order, `grid.cards`, and whether it is being arranged.

```blood
sui.card_grid(mut v, e, "home", sui.CardGrid { cards: s.cards(), arranging: s.arranging }, { x => .Cards(x) }) { mut v, at =>
    sui.text(mut v, e, "name", s.name(at.id), .Headline, .Primary)
}
```

```blood
pub fn card_grid<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move grid: CardGrid, send: |CardEvent| -> Msg, body: |mut ui.View<Msg>, CardAt| -> ())
```

### sui.reorder

`onMove`: rows that change places. Hold one until it lifts, then drag it. `send` gets the place it came from and
the place it goes to: `sui.move_item(mut s.items, from, to)`. VoiceOver offers "Move up" and "Move down" on every
row.

```blood
pub fn reorder<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, send: |u64, u64| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Board

### BoardColumn

```blood
pub struct BoardColumn {
    pub id: u64
    pub title: str
    /// The cards in it, from the top, by their ids.
    pub cards: Vec<u64> = []
}
```

### Board

Which column a `board` shows where only one fills the screen. Keep one in your state, `plan: sui.Board = sui.Board {}`,
and pass what it sends to `follow`.

```blood
pub struct Board {
    pub at: u64 = 0
}
```

### BoardTap

```blood
pub enum BoardTap {
    Press(u64)
    /// The card was let go in this column, `index` cards from its top.
    Move { card: u64, column: u64, index: u64 }
    Show(u64)
}
```

### sui.Board.follow

Follows a tap: it moves the card in `columns` itself. `.Some` is a card that was pressed, for your app to open.
Save `columns` to keep where things were put.

```blood
pub fn Board.follow(mut b: Board, tap: BoardTap, mut columns: Vec<BoardColumn>) -> Option<u64>
```

### BoardSpec

```blood
pub struct BoardSpec {
    /// The least a column is wide. With less room than all of them need side by side, one fills the screen and its
    /// neighbour peeks in.
    pub column: f32 = 240.0
}
```

### sui.board

`columns` side by side, each scrolling its own cards, in all the room there is. `card` draws what is on a card and
`name` says what it is called, for a screen reader. Hold a card and carry it to where it belongs; near the side of a
narrow screen the next column comes. With the keyboard on a card, Option and an arrow move it; a screen reader has
the same as actions.

```blood
sui.board(mut v, e, "plan", s.columns, s.plan, t => .Plan(t), { id => "Card $id" }, { mut v, e, id =>
    sui.text(mut v, e, "words", "Card $id", .Body, .Primary)
})
// In on():  .Plan(t) => if s.plan.follow(t, mut s.columns) is .Some(id) { open card id }
```

```blood
pub fn board<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, columns: [BoardColumn], state: Board, send: |BoardTap| -> Msg, name: |u64| -> str, card: |mut ui.View<Msg>, Env, u64| -> (), spec: BoardSpec = BoardSpec {})
```

## Button

### ButtonStyle

`Floating` is a `.Bordered` button to lie over other content: its ground lets nothing through.

```blood
pub enum ButtonStyle {
    Plain, Bordered, Prominent, Floating
    /// A style of your own: its number is a painter's, which `App.paint` draws behind the words. The words are tinted;
    /// the box has the size and corners of a `.Bordered` button.
    Own(u32)
}
```

### ControlSize

```blood
pub enum ControlSize { Small, Regular, Large }
```

### Role

```blood
pub enum Role { Normal, Cancel, Destructive }
```

### ButtonSpec

`ButtonSpec {}` is SwiftUI's default button.

```blood
pub struct ButtonSpec {
    pub style: ButtonStyle = .Plain
    pub size: ControlSize = .Regular
    pub role: Role = .Normal
    pub disabled: bool = false
    /// As wide as the space around it.
    pub fill: bool = false
    /// Only the symbol shows; the words are what a screen reader says.
    pub bare: bool = false
}
```

### sui.button

In a section a plain button is the whole row, as in SwiftUI. `symbol` is an SF Symbol before the words.

```blood
pub fn button<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, words: str, spec: ButtonSpec, move msg: Msg, symbol: str = "")
```

### sui.buttons

Buttons side by side. When their words do not fit like that, they stand one over the other, each as wide as the
row, as Apple's do, and none is cut. Write the one that goes ahead last: it is at the right end, or on top.
With `fill: true` they share the row equally.

```blood
sui.buttons(mut v, e, "ask") { mut v =>
    sui.button(mut v, e, "later", "Not now", sui.ButtonSpec { style: .Bordered, fill: true }, .Later)
    sui.button(mut v, e, "go", "Allow notifications", sui.ButtonSpec { style: .Prominent, fill: true }, .Allow)
}
```

```blood
pub fn buttons<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### sui.button_row

A row that does something, with a word about it on the right.

```blood
pub fn button_row<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: str, move msg: Msg)
```

### sui.pressable

A button made of your own content, like SwiftUI's `Button { } label: { }` with a style of your own. `b` is its box:
size, padding and surface (`b.style`: background, corners). It is as tall as its content unless `b` says otherwise,
and buttons inside it work by themselves. `words` is what VoiceOver says.

It gives way under a finger by `theme.state.press_shrink`. `body` gets 1 while a finger is on it and 0 otherwise,
to look pressed in a way of its own; what should move there follows a `v.live` number of its own.

```blood
let card = ui.Box { pad: ui.Insets.all(16.0), style: v.style(ui.Style { bg: .Some(e.of(e.theme.colors.card)), corners: .Squircle, radius: e.theme.shape.card }) }
sui.pressable(mut v, e, "run", "Morning run", card, .Open) { mut v, down =>
    sui.span(mut v, e, "name", "Morning run", .Headline, .Primary)
}
```

```blood
pub fn pressable<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, b: ui.Box, move msg: Msg, body: |mut ui.View<Msg>, f32| -> ())
```

### sui.icon_button

A button that is one symbol with nothing behind it, like the ones in a navigation bar. `words` is what VoiceOver says.

```blood
pub fn icon_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg)
```

### sui.icon_button_sized

`icon_button` with its symbol at `points` and in a color of its own, for one that stands for a picture,
such as the person in a profile button.

```blood
pub fn icon_button_sized<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, points: f32, color: ui.Color, move msg: Msg)
```

### sui.bar_group

Buttons of a bar that stand together on one ground, as toolbar items placed together do: `count` of them, each a
`bar_item` declared with the `Env` that `body` gets.

```blood
sui.bar_group(mut v, e, "tools", 2) { mut v, move e =>
    sui.bar_item(mut v, e, "share", "Share", "square.and.arrow.up", .Share)
    sui.bar_item(mut v, e, "more", "More", "ellipsis", .More)
}
```

```blood
pub fn bar_group<Msg>(mut v: ui.View<Msg>, around: Env, key: str, count: u64, body: |mut ui.View<Msg>, move Env| -> ())
```

### sui.bar_item

One button of a `bar_group`: a symbol, named `words` for VoiceOver.

```blood
pub fn bar_item<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg)
```

### sui.bar_chip

A button of a bar with whatever you draw on its ground, side by side: a count, a picture, a ring. `words` is what
VoiceOver says for all of it.

```blood
sui.bar_chip(mut v, e, "streak", "6 days in a row", .Streak) { mut v, move e =>
    sui.span(mut v, e, "days", "6", .Headline, .Primary)
}
```

```blood
pub fn bar_chip<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, move msg: Msg, body: |mut ui.View<Msg>, move Env| -> ())
```

### sui.action_button

The button for the one thing a screen is for: beside the tab bar (`tab_view_with`), as high as it, or anywhere else.
`words` is what VoiceOver says, and with `labelled` the button says it too, beside its icon. While what it opened is
`open`, its icon is a cross.

```blood
pub fn action_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg, labelled: bool = false, open: bool = false)
```

### sui.floating_button

An `action_button` that floats over the page at the bottom end of the `stack` it is declared in. Declare it after
the page, and give it the `Env` with room for a tab bar (`above_tabs`) when there is one.

```blood
v.stack("screen", ui.Box { h: .Fill }) { mut v =>
    page(mut v, e)
    sui.floating_button(mut v, e, "add", "Add bed", "plus", .Add)
}
```

```blood
pub fn floating_button<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, symbol: str, move msg: Msg, labelled: bool = false, open: bool = false)
```

## Callout

### CalloutKind

How much a callout matters. Its symbol and color follow.

```blood
pub enum CalloutKind { Note, Good, Warning, Error }
```

### CalloutSpec

What a callout has besides its words.

```blood
pub struct CalloutSpec<Msg> {
    pub kind: CalloutKind = .Note
    pub title: str = ""
    /// Another symbol than the kind's.
    pub symbol: str = ""
    /// A button at its end that takes it away.
    pub close: Option<Msg> = .None
}
```

### sui.callout

`words` on a ground of their own, with the symbol of its kind and whatever `actions` draws under them, such as a
button. A screen reader says the kind of a warning and of an error, and an error as soon as it appears.

```blood
sui.callout(mut v, e, "trial", "Your trial ends on Friday.", sui.CalloutSpec { kind: .Warning }) { mut v =>
    sui.button(mut v, e, "pay", "Keep it", sui.ButtonSpec { style: .Bordered, size: .Small }, .Pay)
}
```

```blood
pub fn callout<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, words: str, spec: CalloutSpec<Msg>, actions: |mut ui.View<Msg>| -> ())
```

## Card

### CardSpec

The head of a card. With all of it empty the card has no head.

```blood
pub struct CardSpec {
    pub title: str = ""
    /// A quieter line under the title.
    pub detail: str = ""
    /// A symbol before the title.
    pub symbol: str = ""
}
```

### sui.card

Something that belongs together on a ground of its own: a head, if `spec` has one, and whatever `body` draws.

```blood
sui.card(mut v, e, "plan", sui.CardSpec { title: "This week", symbol: "calendar" }) { mut v =>
    sui.text(mut v, e, "about", "Three runs and a long ride.", .Body, .Secondary)
}
```

```blood
pub fn card<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: CardSpec, body: |mut ui.View<Msg>| -> ())
```

### sui.card_with

The same with `actions` at the end of its head, such as a button for more. A `card_foot` at the end of `body` puts
its own at the foot.

```blood
pub fn card_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: CardSpec, actions: |mut ui.View<Msg>| -> (), body: |mut ui.View<Msg>| -> ())
```

### sui.card_link

A card that is one button, such as a summary that opens its page. `words` is what a screen reader calls it. It goes
down under a finger, and a mouse over it lights it.

```blood
sui.card_link(mut v, e, "run", "Open the morning run", sui.CardSpec { title: "Morning run" }, .Open) { mut v => ... }
```

```blood
pub fn card_link<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, spec: CardSpec, move msg: Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.card_foot

The foot of a card: a hairline and, under it, what `body` draws side by side, at the end. Call it last in the card.

```blood
sui.card_foot(mut v, e, "foot") { mut v => sui.button(mut v, e, "go", "Start", sui.ButtonSpec { style: .Prominent }, .Start) }
```

```blood
pub fn card_foot<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### News

Whether the change on a tile is good news. Its sign says the direction: the color only says how to take it.

```blood
pub enum News { Plain, Good, Bad }
```

### Stat

One number and what it means.

```blood
pub struct Stat {
    /// What it counts, over the number.
    pub name: str
    /// The number as it is shown, such as `e.whole(steps)`. It rolls to a new one.
    pub value: str
    pub unit: str = ""
    pub symbol: str = ""
    /// How it changed, with its sign: "+12%".
    pub change: str = ""
    pub news: News = .Plain
    /// What the change is against: "than last week".
    pub note: str = ""
}
```

### sui.stat

A tile with one number: its name, the number, how it changed, and under that what `body` draws, such as a small
chart. `body` is told how wide it can be.

```blood
sui.stat(mut v, e, "steps", sui.Stat { name: "Steps", value: e.whole(8240.0), change: "+12%", news: .Good }) { mut v, wide =>
    sui.chart(mut v, e, "week", sui.sparkline([4.0, 6.0, 5.0, 8.0], wide, 32.0))
}
```

```blood
pub fn stat<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Stat, body: |mut ui.View<Msg>, f32| -> ())
```

### sui.stat_link

A `stat` that is one button, such as the number that opens its history.

```blood
pub fn stat_link<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Stat, move msg: Msg, body: |mut ui.View<Msg>, f32| -> ())
```

### sui.tiles

`count` things in as many columns as fit where they are, each at least `narrowest` points at the standard text size:
one column on a narrow phone with large text, more where there is room, and never more columns than things.

```blood
sui.tiles(mut v, e, "today", 4, 150.0) { mut v, i => sui.stat(mut v, e, "stat", stats[i].clone()) { mut _v, _w => () } }
```

```blood
pub fn tiles<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, narrowest: f32, body: |mut ui.View<Msg>, u64| -> ())
```

## Chart

### Mark

What a chart draws, each a value for every step.

```blood
pub enum Mark {
    /// A line through the values. `fill` shades fading ground under it, `end` lights a dot on its last value, `faint` is
    /// thinner and paler, for what the others are held against, and there is a small dot at each step of `dots_at`.
    /// `smooth` averages over about that many steps each side; without it a line of more than 60 steps in view is
    /// averaged over a fiftieth of them, and `.Some(0.0)` draws every value.
    /// One `aside` is read on a scale of its own, written on the left in `Chart.aside`: a second axis. It is paler.
    /// With `shape: .Steps` it is level across each step and goes straight to the next: a price, a plan, a count that
    /// changes at once.
    Line { values: Vec<f32>, ink: Ink = .Primary, fill: bool = false, end: bool = false, faint: bool = false, dots_at: Vec<u64> = [], smooth: Option<f32> = .None, name: str = "", aside: bool = false, shape: sui.LineShape = .Smooth },
    /// The stretch between two values at each step, shaded: a likely range.
    Band { low: Vec<f32>, high: Vec<f32>, ink: Ink = .Primary },
    /// A small dot at each value: what a line was drawn from. Left out where more than 62 are in view.
    Dots { values: Vec<f32>, ink: Ink = .Secondary },
    /// A solid bar for each step, standing on 0, under it for a value below. A step of 0 has none. Several marks of
    /// bars stand side by side, or on each other with `Chart.stacked`, told apart by their shade unless given inks.
    Bars { values: Vec<f32>, ink: Ink = .Primary, name: str = "" },
    /// A candle for each step: a line from `low` to `high` and a body from `open` to `close`, hollow where it closed
    /// higher than it opened and solid where lower. Where there are more steps than room, several make one candle.
    Candles { open: Vec<f32>, high: Vec<f32>, low: Vec<f32>, close: Vec<f32>, ink: Ink = .Primary, name: str = "" },
    /// A bar from `low` to `high` at each step, round at both ends: a day's coldest and warmest, a night's sleep. A
    /// `.Line` of their average goes over them, and they are then paler.
    Ranges { low: Vec<f32>, high: Vec<f32>, ink: Ink = .Primary, name: str = "" },
    /// A point at each value, its area following `sizes`, where given: points against `at`, or bubbles. `groups` says
    /// which of `kinds` each is, told apart by shade and named under the chart. `trend` draws the straight line that
    /// fits them best. A finger reads the one nearest it. Past 200 of them every so many are drawn.
    Points { values: Vec<f32>, sizes: Vec<f32> = [], ink: Ink = .Primary, name: str = "", groups: Vec<u64> = [], kinds: Vec<str> = [], trend: bool = false },
    /// A dashed line at a value, written in bold on the scale: an average or a plan. With `words` it is a goal: far off
    /// a line's values it leaves the scale alone and is a chip in the corner that says them, such as "Goal 175 lb".
    /// Over bars the words stand on the line.
    Rule { value: f32, words: str = "" },
}
```

### LineShape

How a line gets from one value to the next.

```blood
pub enum LineShape { Smooth, Steps }
```

### Scale

The numbers beside a chart.

```blood
pub struct Scale {
    /// The bottom and top, in place of the values' own.
    pub range: Option<(f32, f32)> = .None
    /// The least a line's scale spans, so that small steps don't read as cliffs.
    pub least: f32 = 0.0
    /// Written after each number.
    pub suffix: str = ""
}
```

### Chart

```blood
pub struct Chart {
    /// What it is, for a screen reader.
    pub words: str = ""
    pub marks: Vec<sui.Mark> = []
    pub height: f32 = 180.0
    /// 0 is all the width there is.
    pub width: f32 = 0.0
    /// Where each step stands, rising, such as its day: a gap of a month is then longer than one of a day.
    pub at: Vec<f32> = []
    /// What each step is called: read out, and written under the chart where `dates` says nothing.
    pub names: Vec<str> = []
    /// Written under the chart, each at a place as `at` counts them.
    pub dates: Vec<(f32, str)> = []
    pub scale: sui.Scale = sui.Scale {}
    /// The scale of the lines that are `aside`. Its numbers stand on the lines of the other's.
    pub aside: sui.Scale = sui.Scale {}
    /// The grid, its numbers and what is written under. Without them it is a sparkline, which hears no finger:
    /// `sui.under_finger` around it reads it.
    pub axes: bool = true
    /// How much of `at` is in view. What is older scrolls back under a finger, and the scale is fitted to what comes to
    /// rest. A press and hold then reads a step. 0 shows everything.
    pub window: f32 = 0.0
    /// Several marks of bars stand on each other: the whole is each step's sum.
    pub stacked: bool = false
    /// Bars lie down, a row for each step with its name and number: for names too long to stand under a bar. The
    /// height is then what the rows take.
    pub lying: bool = false
    /// Each step is a column with its name under it, as the days of a week.
    pub columns: bool = false
    /// The column to shade, whose name is bold.
    pub today: Option<u64> = .None
    /// A step to read as if a finger were on it, such as `sui.under_finger` gives.
    pub mark: Option<u64> = .None
    /// Set to the step under the finger, or -1 without one, for what shows it above the chart: a slide of yours.
    ///
    /// ```blood
    /// let read = v.slide("read", -1.0)
    /// v.text("now", "${if read.x < 0.0 { last } else { s.values[read.x.to_u64()] }}", style)
    /// sui.chart(mut v, e, "c", sui.Chart { marks: [.Line { values: s.values.clone() }], tells: .Some(read) })
    /// ```
    pub tells: Option<ui.Slide> = .None
}
```

### sui.trend

A chart of one line, faded ground under it and its end lit.

```blood
sui.chart(mut v, e, "weight", sui.trend([181.0, 180.4, 179.8]))
```

```blood
pub fn trend(values: [f32]) -> sui.Chart
```

### sui.bars

A chart of bars, one for each value.

```blood
sui.chart(mut v, e, "steps", sui.bars([8200.0, 9100.0, 6420.0]))
```

```blood
pub fn bars(values: [f32]) -> sui.Chart
```

### sui.sparkline

A small line with nothing round it, `w` by `h`, for a row or a card.

```blood
sui.chart(mut v, e, "trend", sui.sparkline([181.0, 180.4, 179.8], 60.0, 26.0))
```

```blood
pub fn sparkline(values: [f32], w: f32, h: f32) -> sui.Chart
```

### sui.goal_place

Where words about a line at `goal` stand: at whichever of the end, the start and the middle the values are
farthest from it, and whether that is under it, as it is where they are over it.

```blood
pub fn goal_place(values: [f32], goal: f32) -> (ui.TextAlign, bool)
```

### sui.under_finger

Which of `places`, points from the left edge, a finger sliding sideways over what this is called in is nearest, and
`.None` with no finger on it. Call it in the column that holds a chart and what is said under it, give it to the
chart as its `mark`, and both can show the value.

```blood
v.col("week", ui.Box {}) { mut v =>
    let at = sui.under_finger(mut v, [(i.to_f32() + 0.5) * v.width() / 7.0 for i in 0..7u64])
    sui.chart(mut v, e, "chart", sui.Chart { marks: [.Line { values: s.week.clone() }], columns: true, names: days, mark: at })
    if at is .Some(i) { v.text("read", "${days[i]}: ${totals[i]}", style) }
}
```

```blood
pub fn under_finger<Msg>(mut v: ui.View<Msg>, places: [f32]) -> Option<u64>
```

### sui.chart

A chart: see `sui.Chart`. `sui.trend`, `sui.bars` and `sui.sparkline` make the plain ones.

```blood
pub fn chart<Msg>(mut v: ui.View<Msg>, e: Env, key: str, c: sui.Chart)
```

### sui.chart_with

A chart with something over it that hears which step a finger is on, so that one number on the page shows the latest
value and then the one being read.

```blood
sui.chart_with(mut v, e, "steps", sui.Chart { marks: [.Bars { values: s.steps.clone() }], names: s.days.clone() }) { mut v, move at =>
    let i = at ?? s.steps.len() - 1
    sui.reading(mut v, e, "now", "${s.steps[i]}", sui.ReadingSpec { unit: s.days[i].clone() })
}
```

```blood
pub fn chart_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, c: sui.Chart, head: |mut ui.View<Msg>, move Option<u64>| -> ())
```

## Chat

### Composing

What a `composer` is doing now.

```blood
pub enum Composing<Msg> {
    /// Words are being written, or nothing is yet.
    Writing
    /// The reply is on its way, and `stop` ends it. While there is something to send, the key sends it instead: say
    /// `.Answering` whenever a reply is coming, whatever is in the box.
    Answering { stop: Msg }
    /// Someone is talking. `heard` is how loud it is now, from 0 to 1; `done` takes what was said, `cancel` throws it
    /// away.
    Recording { heard: f32, done: Msg, cancel: Msg }
}
```

### Composer

What a `composer` holds and sends.

```blood
pub struct Composer<Msg> {
    pub words: str
    /// Shown while there are no words.
    pub hint: str = "Message"
    /// Sent by the key that shows when there is something to send.
    pub send: Msg
    /// There is something to send without words, such as a picture.
    pub ready: bool = false
    pub now: Composing<Msg> = .Writing
    /// The key before the field, such as for adding a picture.
    pub plus: Option<Msg> = .None
    /// The microphone at the end of the box. The key to send or stop comes in at its right and moves it over. Held, it
    /// records until it is let go: then `done` of `.Recording` is sent.
    pub talk: Option<Msg> = .None
    /// What a screen reader calls it.
    pub talks: str = "Dictate"
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 5
    /// Whom "@" offers to name, in a list at the caret: see `mention_field`.
    pub names: Vec<sui.Mention> = []
}
```

### sui.composer

The box a chat is written in: a key to add, the field, a microphone, and a key that sends or stops, which is there
only when there is something for it to do. `typed` gets the whole new text. What `above` draws, such as `chip`s or the pictures to be sent, stands over the box. Put it at the foot of
the screen: it grows upward.

```blood
sui.composer(mut v, e, "box", sui.Composer { words: s.draft, hint: "Reply", send: .Send, plus: .Some(.Plus), talk: .Some(.Talk) }, { move words => .Draft(move words) }) { mut v =>
    sui.chip(mut v, e, "about", "About Porridge", true, .Unmention)
}
```

```blood
pub fn composer<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, move what: Composer<Msg>, typed: |move str| -> Msg from {}, above: |mut ui.View<Msg>| -> ())
```

### sui.heard_line

The voice so far while it is recorded: a pulse line that comes in at the right, each stroke as high as it was loud.
Give how loud it is now, from 0 to 1, for as long as someone is talking. It draws itself on meanwhile, and what has
been heard is kept while `key` is on the screen. A `composer` shows one while it records.

```blood
sui.heard_line(mut v, e, "heard", s.loud, v.width() - 32.0, 44.0)
```

```blood
pub fn heard_line<Msg>(mut v: ui.View<Msg>, e: Env, key: str, heard: f32, wide: f32, high: f32)
```

### sui.working

What is being worked on, in a line: while `running` a short pulse line before the words. With `open` the line is a
button, with a chevron that shows whether what it opens is out (`expanded`). `failed` marks work that went wrong.

```blood
sui.working(mut v, e, "tools", "Looking at your week", s.running, .Some(.ShowSteps), s.steps_out)
```

```blood
pub fn working<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, words: str, running: bool, open: Option<Msg> = .None, expanded: bool = false, failed: bool = false)
```

## Choices

### Choice

One answer. `detail` is a second line, `symbol` an SF Symbol before the words.

```blood
pub struct Choice { pub title: str, pub detail: str = "", pub symbol: str = "", pub disabled: bool = false }
```

### Choices

The answers, and which of them are picked, counted from 0. With `many` any number can be picked.

```blood
pub struct Choices { pub options: Vec<sui.Choice>, pub picked: Vec<u64> = [], pub many: bool = false }
```

### sui.choices

A card for each option, with a round mark where one is picked and a square one where several are. The app holds
`picked`: `send` says which card was pressed, and the app picks it, or with `many` takes it back too. Up and down
move the keyboard from card to card and space presses it.

```blood
let options: Vec<sui.Choice> = [sui.Choice { title: "Oat" }, sui.Choice { title: "Soy", detail: "More protein" }]
sui.choices(mut v, e, "milk", sui.Choices { options, picked: s.milk.clone() }, { i => .Milk(i) })
```

```blood
pub fn choices<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move list: Choices, send: |u64| -> Msg)
```

## Code field

### CodeSpec

```blood
pub struct CodeSpec {
    /// How many digits the code has, 4 to 8.
    pub places: u64 = 6
    /// Over the boxes, and what a screen reader calls the field; "" says "Code".
    pub label: str = ""
    /// Why the code was refused; "" while it was not. When it turns up, the boxes shake once.
    pub wrong: str = ""
}
```

### sui.code_field

`code` in as many boxes as it has places. It is one field: a paste or the code the phone offers from the message
fills every box at once, and whatever is no digit is left out. `send` gets the digits; the last one is there when
there are `places` of them.

```blood
sui.code_field(mut v, e, "code", s.code, x => .Code(x), sui.CodeSpec { label: "Code from the message" })
// In on():  .Code(x) => { s.code = x.clone(); if s.code.len() == 6 { check it } }
```

```blood
pub fn code_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, code: str, send: |move str| -> Msg, spec: CodeSpec = CodeSpec {})
```

## Color panel

### ColorPanel

The color chosen in a `color_panel`. Keep one in your state with the color to begin with,
`ink: sui.ColorPanel = sui.ColorPanel { rgb: 0x3b82f6 }`, pass what it sends to `follow`, and read `rgb` and `alpha`.

```blood
pub struct ColorPanel {
    /// `0xRRGGBB`.
    pub rgb: u32 = 0
    /// 0 is all see-through, 1 solid.
    pub alpha: f32 = 1.0
    // Where the thumbs are. Grey has no hue and black no saturation, so these are kept beside the color.
    hue: f32 = 0.0
    sat: f32 = 0.0
    val: f32 = 0.0
    /// The color they are for, so that one your app sets moves them.
    of: u32 = 4294967295
    /// What is being written in the hex field.
    typed: Option<str> = .None
}
```

### ColorTap

```blood
pub enum ColorTap {
    /// Hue, saturation and brightness, each from 0 to 1.
    Pick(f32, f32, f32)
    Alpha(f32)
    Set(u32)
    Typed(str)
    Done
}
```

### ColorSpec

```blood
pub struct ColorSpec {
    /// A strip for how see-through it is.
    pub opacity: bool = false
    /// Colors to take at a press, `0xRRGGBB`, and their names for a screen reader.
    pub swatches: Vec<u32> = []
    pub names: Vec<str> = []
}
```

### sui.ColorPanel.follow

```blood
pub fn ColorPanel.follow(mut c: ColorPanel, tap: ColorTap)
```

### sui.parse_hex

The color a code such as "#3B82F6", "3b82f6" or "#38f" says, or `.None` for words that are no such code.

```blood
pub fn parse_hex(words: str) -> Option<u32>
```

### sui.hex_code

The code of a color, such as "#3B82F6".

```blood
pub fn hex_code(rgb: u32) -> str
```

### sui.color_panel

Any color at all: a square of shades for the hue of the strip under it, a strip for how see-through where asked,
the code of the color to read or write, and ready-made colors. A finger or a mouse goes where it is put; the arrow
keys and a screen reader move in steps.

```blood
sui.color_panel(mut v, e, "ink", s.ink, { move t => .Ink(t) }, sui.ColorSpec { opacity: true })
// In on():  .Ink(t) => s.ink.follow(t)
```

```blood
pub fn color_panel<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, state: ColorPanel, send: |move ColorTap| -> Msg, spec: ColorSpec = ColorSpec {})
```

## Colors

### Tone

A color for light mode and one for dark mode, as `0xRRGGBB`, with their opacity.

```blood
pub struct Tone { pub light: u32, pub dark: u32, pub light_a: f32 = 1.0, pub dark_a: f32 = 1.0 }
```

### sui.tone

A color for light and one for dark, as 0xRRGGBB.

```blood
pub fn tone(light: u32, dark: u32) -> Tone
```

### sui.same

The same color in light and dark mode.

```blood
pub fn same(rgb: u32) -> Tone
```

### Colors

```blood
pub struct Colors {
    pub tint: Tone = Tone { light: 0x3b5cf6u32, dark: 0x3b5cf6u32 }
    /// Text and icons on top of the tint.
    pub on_tint: Tone = Tone { light: 0xffffffu32, dark: 0xffffffu32 }
    pub primary: Tone = Tone { light: 0x161616u32, dark: 0xfafafau32 }
    pub secondary: Tone = Tone { light: 0x5c5c5cu32, dark: 0xaeaeaeu32 }
    pub tertiary: Tone = Tone { light: 0x6e6e6eu32, dark: 0x8f8f8fu32 }
    pub danger: Tone = Tone { light: 0xb82d35u32, dark: 0xf17471u32 }
    /// The page, and the cards on it.
    pub background: Tone = Tone { light: 0xffffffu32, dark: 0x161616u32 }
    pub card: Tone = Tone { light: 0xf8f8f8u32, dark: 0x1c1c1cu32 }
    /// A row under the finger.
    pub pressed: Tone = Tone { light: 0xedededu32, dark: 0x2a2a2au32 }
    /// Lines between rows.
    pub line: Tone = Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.08, dark_a: 0.08 }
    /// The line round a control, and where a window's regions meet: beside a sidebar, under a page's header and along a
    /// tab bar.
    pub outline: Tone = Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.14, dark_a: 0.16 }
    /// The light that the top edge of a dark button or a colored one catches.
    pub key_light: Tone = Tone { light: 0xffffffu32, dark: 0xffffffu32, light_a: 0.34, dark_a: 0.26 }
    /// Bordered buttons, and the same under the finger.
    pub fill: Tone = Tone { light: 0xffffffu32, dark: 0x262626u32 }
    /// The band in the middle of a wheel.
    pub wheel: Tone = Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.05, dark_a: 0.07 }
    pub fill_pressed: Tone = Tone { light: 0xf0f0f0u32, dark: 0x303030u32 }
    /// Steppers and the groove of a segmented picker, and the raised plate on its choice.
    pub groove: Tone = Tone { light: 0xf2f2f2u32, dark: 0x242424u32 }
    pub plate: Tone = Tone { light: 0xffffffu32, dark: 0x363636u32 }
    /// A segmented picker drawn another way: its groove instead of `groove`, a thin line round it (clear for none), and the words of the
    /// choices not picked instead of `primary`.
    pub segment_groove: Option<Tone> = .Some(Tone { light: 0xeeeeeeu32, dark: 0x111111u32 })
    pub segment_edge: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.0, dark_a: 0.0 })
    pub segment_rest: Option<Tone> = .Some(Tone { light: 0x5c5c5cu32, dark: 0xaeaeaeu32 })
    /// The plate under a segmented picker's choice, where it differs from `chosen`.
    pub segment_chosen: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0x363636u32 })
    /// The grip of a row that can be moved.
    pub handle: Option<Tone> = .None
    /// A field that stands alone: a shade over what is under it. The one that is typed in is `background`.
    pub field: Tone = Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.045, dark_a: 0.07 }
    /// The unfilled part of a slider or progress bar.
    pub track: Tone = Tone { light: 0xe8e8e8u32, dark: 0x2e2e2eu32 }
    /// The strokes of a slider or of progress past the value.
    pub tick: Tone = Tone { light: 0xcfcfcfu32, dark: 0x4a4a4au32 }
    /// A switch that is on. `.None` is the tint.
    pub switch_on: Option<Tone> = .None
    pub switch_off: Tone = Tone { light: 0x8c8c8cu32, dark: 0x6b6b6bu32 }
    /// A line round a switch that is off, for a groove that alone would hardly show. It fades as the switch turns on.
    pub switch_edge: Option<Tone> = .None
    /// The part of a toggle or slider that moves.
    pub knob: Tone = Tone { light: 0xffffffu32, dark: 0xffffffu32 }
    /// Menus, alerts and bars, and the buttons and chosen tab on them.
    pub panel: Tone = Tone { light: 0xffffffu32, dark: 0x222222u32 }
    /// A sheet lies above the page: at night it is a step lighter, as menus and alerts are.
    pub sheet: Tone = Tone { light: 0xffffffu32, dark: 0x222222u32 }
    /// What cards and keys on a sheet are washed with, so that they stay a step above it.
    pub lift: Tone = Tone { light: 0xffffffu32, dark: 0xffffffu32, light_a: 0.0, dark_a: 0.062 }
    pub panel_fill: Tone = Tone { light: 0xf0f0f0u32, dark: 0x343434u32 }
    /// What covers the screen behind an alert or sheet.
    pub dim: Tone = Tone { light: 0x000000u32, dark: 0x000000u32, light_a: 0.28, dark_a: 0.5 }
    /// The named colors of `Ink`.
    pub orange: Tone = Tone { light: 0x8a5f10u32, dark: 0xf2cf76u32 }
    pub yellow: Tone = Tone { light: 0xcb9f34u32, dark: 0xf2cf76u32 }
    pub green: Tone = Tone { light: 0x198b43u32, dark: 0x6bd586u32 }
    pub blue: Tone = Tone { light: 0x3250dfu32, dark: 0x7698fdu32 }
    pub purple: Tone = Tone { light: 0x6a3cc4u32, dark: 0xb89cf5u32 }
    /// The named colors of `Ink` where something is filled with them: bars, rings, lines and avatars.
    pub fills: Fills = Fills {}
    pub white: Tone = Tone { light: 0xffffffu32, dark: 0xffffffu32 }
    /// Colors of your own, which components take as `Ink.Own(0)` to `Ink.Own(7)`.
    pub own: [Tone; 8] = [Tone { light: 0x8a8a8eu32, dark: 0x98989fu32 }; 8]
    /// The band of a run of days in a calendar. `.None` is a pale tint.
    pub run: Option<Tone> = .None
    /// The little bar at the top of a sheet. `.None` is a shade of `primary`.
    pub grabber: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.18, dark_a: 0.24 })
    /// The ring around what the keyboard is on. `.None` goes with the tint (`tinted.ring`).
    pub focus: Option<Tone> = .None
    /// Over the screen that another one is being pushed across.
    pub pushed_dim: Tone = Tone { light: 0x000000u32, dark: 0x000000u32, light_a: 0.065, dark_a: 0.1 }
    // What follows is for looks that give a part a color of its own. `.None` leaves it as the colors above have it.
    /// The words of a bordered button. `.None` is the tint.
    pub on_fill: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    /// What is behind the chosen chip, segment or tab, and the words or icon on it.
    pub chosen: Option<Tone> = .Some(Tone { light: 0xe8e8e8u32, dark: 0x363636u32 })
    pub on_chosen: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    /// The icon of the chosen tab: the one spot of color in the bar. `.None` is `tab_chosen`'s.
    pub tab_mark: Option<Tone> = .Some(Tone { light: 0x3b5cf6u32, dark: 0x7698fdu32 })
    /// The words of the chosen tab, and the others. `.None` is the color of the icon.
    pub tab_chosen: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    pub tab_rest: Option<Tone> = .Some(Tone { light: 0x5c5c5cu32, dark: 0xaeaeaeu32 })
    /// The outline of a chip that is not chosen, which then has no fill.
    pub chip_edge: Option<Tone> = .None
    /// The line round or under a text field, and the same while it is typed in (`.None` is the focus ring's color).
    pub field_edge: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.0, dark_a: 0.0 })
    pub field_focus: Option<Tone> = .None
    pub knob_off: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0xecececu32 })
    /// The knob of a switch that is on, and the thumb of a slider. `.None` is `knob`.
    pub switch_knob: Option<Tone> = .Some(Tone { light: 0xf7f7f7u32, dark: 0xf2f2f2u32 })
    pub thumb: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0xf2f2f2u32 })
    /// The header of a section, and the lines between its rows.
    pub header: Option<Tone> = .Some(Tone { light: 0x5c5c5cu32, dark: 0xaeaeaeu32 })
    pub gap: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.08, dark_a: 0.08 })
    /// The tab bar, and the plate of the chosen tab.
    pub tab_bar: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0x222222u32 })
    pub tab_plate: Option<Tone> = .Some(Tone { light: 0xf0f0f0u32, dark: 0x363636u32 })
    /// A badge and its words.
    pub badge: Option<Tone> = .Some(Tone { light: 0xb82d35u32, dark: 0xc2363eu32 })
    pub on_badge: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0xffffffu32 })
    /// A toast, its words, and its icon and action.
    pub toast: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0x242424u32 })
    pub on_toast: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    pub toast_mark: Option<Tone> = .None
    /// The floating button and its icon.
    pub fab: Option<Tone> = .Some(Tone { light: 0x1c1c1cu32, dark: 0xf2f2f2u32 })
    pub on_fab: Option<Tone> = .Some(Tone { light: 0xffffffu32, dark: 0x161616u32 })
    /// The ground and words of a disabled button.
    pub disabled_fill: Option<Tone> = .Some(Tone { light: 0xf5f5f5u32, dark: 0x222222u32 })
    pub disabled_ink: Option<Tone> = .Some(Tone { light: 0x8f8f8fu32, dark: 0x6e6e6eu32 })
    /// What goes with one tint, where the tint itself is too deep or too pale for words. It holds while `tint` is the one it
    /// names: set a tint of your own and words, the focus ring and a `.Prominent` button take that.
    pub tinted: Option<Tinted> = .Some(Tinted {
        tint: Tone { light: 0x3b5cf6u32, dark: 0x3b5cf6u32 }, words: Tone { light: 0x3b5cf6u32, dark: 0xa2bcffu32 }
        ring: Tone { light: 0x7698fdu32, dark: 0xa2bcffu32 }, fill: Tone { light: 0x242424u32, dark: 0xf2f2f2u32 }, on_fill: Tone { light: 0xffffffu32, dark: 0x161616u32 }
    })
    /// The ground of what lies deeper than the page, such as a window's sidebar. `.None` is `background`.
    pub deep: Option<Tone> = .Some(Tone { light: 0xfafafau32, dark: 0x080808u32 })
    /// The line round a card, where it is fainter than the one round a control (`outline`).
    pub card_edge: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.08, dark_a: 0.08 })
}
```

### Fills

The named colors as areas, which need not be as deep as words. Picked to be told apart with color blindness too, and
so that either white or black letters stand 4.5 to 1 on each.

```blood
pub struct Fills {
    pub red: Tone = Tone { light: 0xd92e3cu32, dark: 0xd6364cu32 }
    pub orange: Tone = Tone { light: 0xec6f2du32, dark: 0xe06c2au32 }
    pub yellow: Tone = Tone { light: 0xd69e0bu32, dark: 0xc29210u32 }
    pub green: Tone = Tone { light: 0x0e9f8au32, dark: 0x19a08cu32 }
    pub blue: Tone = Tone { light: 0x3250dfu32, dark: 0x5b7bf7u32 }
    pub purple: Tone = Tone { light: 0x8250d8u32, dark: 0xa066e0u32 }
}
```

### Tinted

The colors that go with `tint`: of words and icons in it, of the focus ring, and of a `.Prominent` button and its words.

```blood
pub struct Tinted { pub tint: Tone, pub words: Tone, pub ring: Tone, pub fill: Tone, pub on_fill: Tone }
```

## Combobox

### ComboTap

What typing, a press or a key did to a `combobox`. Hand it to `Combobox.follow`.

```blood
pub enum ComboTap { Type(str), To(u64), Pick(str), Open, Close }
```

### Combobox

The words in a `combobox` and whether its suggestions are out. Keep one in your state for each box.

```blood
pub struct Combobox {
    pub text: str = ""
    pub open: bool = false
    /// The suggestion the arrow keys are on.
    pub at: u64 = 0
}
```

### sui.Combobox.follow

Does what was typed, pressed or keyed. `text` is then what the box says.

```blood
pub fn Combobox.follow(mut s: Combobox, tap: ComboTap)
```

### ComboSpec

What stands around a `combobox`.

```blood
pub struct ComboSpec {
    /// Over the box. A screen reader calls the box by it.
    pub label: str = ""
    pub hint: str = ""
    /// Under the box, and what is wrong with what is written, which takes its place.
    pub note: str = ""
    pub wrong: str = ""
    /// Suggestions shown at once. The arrow keys move through the rest, and typing narrows them.
    pub most: u64 = 6
}
```

### sui.combobox

A field that suggests from a list as you type, and takes words of your own too. The list floats under the field, or
over it where there is more room there, and words that begin with what was typed come first. A press on a
suggestion, or the arrow keys and Return, puts it in the box. A press outside, Escape and the chevron put the list
away.

```blood
sui.combobox(mut v, e, "city", sui.ComboSpec { label: "City", hint: "Type a city" }, s.city, ["Lisbon", "London"], { move t => .City(t) })
// and in `on`:  .City(t) => s.city.follow(t)
```

```blood
pub fn combobox<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, o: ComboSpec, state: Combobox, options: [str], send: |move ComboTap| -> Msg)
```

## Controls

### sui.toggle

`send` gets the new setting. Tap the row, or drag the switch. With `labels_hidden` the switch is drawn alone, no
wider than itself, for a row that has its own words; `words` is still what VoiceOver says.

```blood
pub fn toggle<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, send: |bool| -> Msg, labels_hidden: bool = false)
```

### sui.stepper

A label with minus and plus. `send` gets the new value, always between `min` and `max`. Holding one repeats it.

```blood
pub fn stepper<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: i64, min: i64, max: i64, send: |i64| -> Msg)
```

### StepSpec

`by` is how far one press goes. `name` is what VoiceOver calls the value, when `words` also shows it: with
`name: "Calories"` the buttons are "Decrement Calories" and "Increment Calories".

```blood
pub struct StepSpec {
    pub by: i64 = 1
    pub name: str = ""
}
```

### sui.stepper_with

`stepper` in other steps, or with a name of its own. With no `words` it is the minus and plus alone, to stand
after a value of your own.

```blood
pub fn stepper_with<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: i64, min: i64, max: i64, spec: StepSpec, send: |i64| -> Msg)
```

### sui.picker_segmented

`Picker` with `.segmented`: every choice side by side. `send` gets the index. Tap one, or slide the plate to it.

```blood
pub fn picker_segmented<Msg>(mut v: ui.View<Msg>, around: Env, key: str, choices: [str], chosen: u64, send: |u64| -> Msg)
```

### sui.picker_segmented_sized

`picker_segmented` at a height and text size of its own: a small one beside a card's title is 26 with 15.

```blood
pub fn picker_segmented_sized<Msg>(mut v: ui.View<Msg>, around: Env, key: str, choices: [str], chosen: u64, height: f32, text: f32, send: |u64| -> Msg)
```

### sui.picker_menu

`Picker` with `.menu`: a row showing the choice. Open a `menu` of the choices on `msg`.

```blood
pub fn picker_menu<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, choice: str, move msg: Msg)
```

### sui.picker_inline

`Picker` with `.inline`: one row per choice, with a checkmark on the chosen one.

```blood
pub fn picker_inline<Msg>(mut v: ui.View<Msg>, around: Env, key: str, choices: [str], chosen: u64, send: |u64| -> Msg)
```

### sui.color_picker

`ColorPicker`, as a row of swatches to tap or slide over. Colors are `0xRRGGBB`; `names` are for VoiceOver.

```blood
pub fn color_picker<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, colors: [u32], names: [str], chosen: u64, send: |u64| -> Msg)
```

### sui.text_field

One line of text. `send` gets the whole new text on every change.

```blood
pub fn text_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, send: |move str| -> Msg)
```

### FieldOptions

What a `field` shows and asks for. Everything left out is as `text_field` has it.

```blood
pub struct FieldOptions {
    /// Shown in grey while the field is empty.
    pub hint: str = ""
    /// What VoiceOver and tests call the field. Empty is the hint.
    pub name: str = ""
    pub keyboard: ui.Keyboard = .Text
    /// Of the box and of its words, in points at the default text size. The words stay in the middle. 0 is the theme's.
    pub height: f32 = 0.0
    pub size: f32 = 0.0
    pub weight: u8 = ui.FACE_REGULAR
    /// The words stand on the right, as a number in a column does.
    pub right: bool = false
    // Around a field that stands alone:
    /// Over the box.
    pub label: str = ""
    /// Under the box, and what is wrong with what is written, which takes its place and turns the box red.
    pub note: str = ""
    pub wrong: str = ""
    /// In the box: an SF Symbol before the words, and what they count after them, such as "kg".
    pub symbol: str = ""
    pub unit: str = ""
    /// Room kept clear at the right end of a field that stands alone, for a control of yours laid over it.
    pub keeps: f32 = 0.0
}
```

### sui.field

`text_field` with a name of its own, a keyboard, words around it, or another height and size.

```blood
sui.field(mut v, e, "weight", sui.FieldOptions { label: "Weight", hint: "0", unit: "kg", keyboard: .Decimal, wrong: s.wrong }, s.weight) { move x => .Weight(move x) }
```

```blood
pub fn field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, o: FieldOptions, value: str, send: |move str| -> Msg)
```

### sui.text_editor

SwiftUI's `TextEditor`: many lines, `lines` of them before it scrolls. `send` gets the whole new text.

```blood
pub fn text_editor<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, lines: u64, send: |move str| -> Msg)
```

### sui.growing_lines

How many lines `value` wraps to in `width` points, in the body font: at least one, at most `most`.

```blood
pub fn growing_lines<Msg>(mut v: ui.View<Msg>, e: Env, value: str, width: f32, most: u64) -> u64
```

### sui.growing_height

How high a `growing_field` of `lines` lines is: the lines and 12 points above and below them.

```blood
pub fn growing_height(e: Env, lines: u64) -> f32
```

### sui.growing_field

SwiftUI's `TextField(axis: .vertical)`, as a chat's box has it: words with no box behind them, `lines` lines high
(`growing_lines` says how many the words need), which scrolls past that. Return starts a new line. The words reach the
sides of the field and stand 12 points under its top. `send` gets the whole new text. On a card give `behind`,
the color under the words: then what Blood draws there shows through, and the color is only for the first frame. Left out,
what is under the screen shows. With `begins` the keyboard comes up with the field.
`sends` names the Return key Send, for a box that takes a line break as sending.

```blood
let n = sui.growing_lines(mut v, e, s.draft, w, 5)
sui.growing_field(mut v, e, "say", "Reply", s.draft, n) { move x => .Draft(move x) }
// On a card:
sui.growing_field(mut v, e, "note", "Add a note", s.note, n, { move x => .Note(move x) }, .Some(e.theme.colors.card))
```

```blood
pub fn growing_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, lines: u64, send: |move str| -> Msg, behind: Option<Tone> = .None, begins: bool = false, sends: bool = false)
```

### sui.secure_field

SwiftUI's `SecureField`. The password manager can fill it in, or suggest a strong password when it is `new`.

```blood
pub fn secure_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, new: bool, send: |move str| -> Msg)
```

### FieldButton

A button at the end of a `search_field`, such as one that scans a barcode. `words` is what VoiceOver says.

```blood
pub struct FieldButton<Msg> { pub symbol: str, pub words: str, pub msg: Msg }
```

### sui.search_field

SwiftUI's `.searchable` field: a box with a magnifying glass, a clear button, and a button of your own at its `end`:

```blood
sui.search_field(mut v, e, "search", "Foods", s.search, { move x => .Search(move x) }, .Some(sui.FieldButton { symbol: "barcode.viewfinder", words: "Scan a barcode", msg: .Scan }))
```

```blood
pub fn search_field<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, send: |move str| -> Msg, end: Option<FieldButton<Msg>> = .None)
```

### sui.progress_view

`ProgressView(value:)`, from 0 to 1. Leave `words` empty for the bar alone.

```blood
pub fn progress_view<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32)
```

### sui.activity

`ProgressView()`: a short pulse line that rises and falls, for a wait of unknown length.

```blood
pub fn activity<Msg>(mut v: ui.View<Msg>, around: Env, key: str)
```

### sui.check

A row with a round box to tick, as in Reminders.

```blood
pub fn check<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, move msg: Msg)
```

## Copy button

### Copied

Which copy button was pressed last. Keep one in your app, `copied: sui.Copied = sui.Copied {}`, call `mark` when
you put something on the clipboard, and give each button `at` of its own key.

```blood
pub struct Copied {
    pub key: str = ""
    pub times: u64 = 0
}
```

### sui.Copied.mark

```blood
pub fn Copied.mark(mut c: Copied, key: str)
```

### sui.Copied.at

```blood
pub fn Copied.at(c: Copied, key: str) -> u64
```

### CopyPhase

What a copy button shows.

```blood
pub enum CopyPhase {
    Idle
    /// The check mark, for the copy of this number.
    Copied(u64)
}
```

### CopyEvent

```blood
pub enum CopyEvent {
    /// The app copied: its count of copies for this button, 0 for none yet.
    Copied(u64)
    /// This many seconds have gone by since the last copy.
    Elapsed(f32)
}
```

### sui.copy_step

What a copy button shows next.

```blood
pub fn copy_step(phase: CopyPhase, event: CopyEvent) -> CopyPhase
```

### sui.copy_button

Two pages, or a check mark for two seconds after `copied` changes. It only sends `msg`: the app copies, with the
`clipboard` module.

```blood
sui.copy_button(mut v, e, "command", "Copy the command", s.copied.at("command"), .Copy("command"))
```

```blood
pub fn copy_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, copied: u64, move msg: Msg)
```

### sui.copy_words_button

A bordered button with words, such as "Copy the prompt", which say "Copied" after a check mark for two seconds after
`copied` changes. It is as wide as the longer of the two, so nothing beside it moves.

```blood
pub fn copy_words_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, copied: u64, move msg: Msg)
```

## Cover

### sui.cover

SwiftUI's `fullScreenCover`: it comes up from the bottom, over the whole window, from wherever it is asked for
(`View.present`), and stands there until `open` turns false. At its head is the bar of a sheet: `bar.cancel`, the
title and `bar.done`, or a cross when there is none of them. There is no tap beside it and no pull down, as a finger
in it may be scrolling a list or zooming a photo. One with `bar.kept` is left only by its own buttons; with nothing
else in `bar` it has no bar at all, and `body` is the whole of it.

`body` fills the window, also under the bar and the screen's own edges, and is told in points what of it to keep
clear of them. A list or a `form` in it sees to that by itself.

```blood
sui.cover(mut v, e, "run", s.running, sui.SheetBar { title: "Intervals", cancel: "End" }, { t => .Run(t) }) { mut v, move clear =>
    v.col("page", ui.Box { h: .Fill, pad: clear }) { mut v => clock(mut v, e) }
}
```

Behind it, once it is all the way up, nothing is drawn. For someone who asked for less motion it fades.

```blood
pub fn cover<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, body: |mut ui.View<Msg>, move ui.Insets| -> ())
```

### sui.cover_with

A `cover` with buttons of your own in its bar, as `sheet_with` has.

```blood
pub fn cover_with<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), body: |mut ui.View<Msg>, move ui.Insets| -> ())
```

## Date picker

### Month

The month a `date_picker` shows, which need not be the chosen date's.

```blood
pub struct Month { pub year: i32, pub month: u8 }
```

### DateTap

```blood
pub enum DateTap { Pick(std.time.Date), Show(Month) }
```

### sui.Month.of

```blood
pub fn Month.of(d: std.time.Date) -> Month
```

### sui.Month.next

```blood
pub fn Month.next(m: Month) -> Month
```

### sui.Month.previous

```blood
pub fn Month.previous(m: Month) -> Month
```

### sui.Month.days

```blood
pub fn Month.days(m: Month) -> u64
```

### sui.Month.blanks

How many empty cells come before the 1st when weeks start on Sunday.

```blood
pub fn Month.blanks(m: Month) -> u64
```

### DayLook

How the marks under or round the numbers are drawn, the same for every day.

```blood
pub enum DayLook {
    /// A short bar, filled as far as the day got.
    Line
    /// Five short upright strokes, lit as far as the day got: an amount.
    Strokes
    /// A dial of ticks round the number.
    Ring
}
```

### DayMark

What a day says beside its number: how much of what it aimed for.

```blood
pub struct DayMark {
    pub day: std.time.Date
    /// 1 is done, 0.5 half of it, 0 something that is only planned.
    pub share: f32 = 1.0
    pub ink: Ink = .Primary
    /// What a screen reader says for it: "2,100 calories".
    pub words: str = ""
}
```

### DateSpec

What a `date_picker` shows beyond the chosen day. Today is marked without asking.

```blood
pub struct DateSpec {
    /// With the chosen day, a run of days: one band joins them.
    pub from: Option<std.time.Date> = .None
    /// Days before `first` and after `last` are dim and cannot be picked.
    pub first: Option<std.time.Date> = .None
    pub last: Option<std.time.Date> = .None
    pub marks: Vec<DayMark> = []
    pub mark: DayLook = .Line
}
```

### sui.date_picker

A month of days, `chosen` one of them, `shown` the month on the screen. It sends what was tapped, and the month a
finger or an arrow turned to.

    sui.date_picker(mut v, e, "due", s.date, s.month) { d => .Date(d) }
    sui.date_picker(mut v, e, "log", s.date, s.month, { d => .Date(d) }, sui.DateSpec { marks: s.marks(), mark: .Strokes })

```blood
pub fn date_picker<Msg>(mut v: ui.View<Msg>, around: Env, key: str, chosen: std.time.Date, shown: Month, send: |DateTap| -> Msg, spec: DateSpec = DateSpec {})
```

## Date range

### DateRange

The days chosen in a `date_range`. Keep one in your state, `stay: sui.DateRange = sui.DateRange {}`, and pass what
it sends to `follow`.

```blood
pub struct DateRange {
    /// The first and the last day, both in the run. With only `from`, the next press says where it ends.
    pub from: Option<std.time.Date> = .None
    pub to: Option<std.time.Date> = .None
    /// The month on the screen; `.None` is the month of `to`, or else this one.
    month: Option<Month> = .None
}
```

### RangeTap

```blood
pub enum RangeTap {
    Day(std.time.Date)
    Show(Month)
    /// A ready-made run was pressed.
    Span(std.time.Date, std.time.Date)
}
```

### sui.DateRange.follow

Whether the run changed and has both its ends.

```blood
pub fn DateRange.follow(mut r: DateRange, tap: RangeTap) -> bool
```

### RangeSpec

```blood
pub struct RangeSpec {
    /// Offer "Last 7 days", "Last 30 days", "This month" and "Last month" above the calendar.
    pub spans: bool = false
    /// Days before `first` and after `last` cannot be picked.
    pub first: Option<std.time.Date> = .None
    pub last: Option<std.time.Date> = .None
}
```

### sui.date_range

A calendar where a press chooses the first day and the next the last, with one band over the run between.

```blood
sui.date_range(mut v, e, "weeks", s.weeks, t => .Weeks(t), sui.RangeSpec { spans: true })
// In on():  .Weeks(t) => if s.weeks.follow(t) { load from s.weeks.from to s.weeks.to }
```

```blood
pub fn date_range<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, state: DateRange, send: |RangeTap| -> Msg, spec: RangeSpec = RangeSpec {})
```

## Description

### Entry

One line of a `description_list`.

```blood
pub struct Entry {
    pub name: str
    pub value: str
}
```

### sui.description_list

A card of names and their values. A long value wraps and is shown whole.

```blood
sui.description_list(mut v, e, "order", [sui.Entry { name: "Order", value: "#4821" }, sui.Entry { name: "Paid with", value: "Card ending 4242" }])
```

```blood
pub fn description_list<Msg>(mut v: ui.View<Msg>, e: Env, key: str, details: Vec<Entry>)
```

### sui.description_list_with

The same with whatever `end` draws at the end of line `i`, such as a `copy_button` or a badge.

```blood
pub fn description_list_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, details: Vec<Entry>, end: |mut ui.View<Msg>, u64| -> ())
```

## Dial

### sui.gauge

`Gauge` with `.accessoryCircular`: a dial of ticks that light up to `value`, from 0 to 1, with `shown` in the middle
as a reading and `words` under it. The ticks rise at the value, as along a pulse line (`theme.pulse`).

```blood
pub fn gauge<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, shown: str, value: f32)
```

## Draw

### sui.table

Rows of cells under named columns, inside the height there is. Only the rows on screen are built, so a hundred
thousand cost what a screenful does. A press on a head sorts, with shift within what is sorted already.

```blood
// `s.invoices` is a `sui.TableRows`, and `s.table` a `sui.Table`.
sui.table(mut v, e, "invoices", spec(), s.table, s.invoices) { move t => .Table(move t) }
// in `on`, with the same columns and rows:
.Table(t) => if s.table.follow(t, spec(), s.invoices) is .Some(.Open(row)) { s.open = row }
```

```blood
pub fn table<Msg: std.Clone + std.Storable, R: sui.TableRows>(mut v: ui.View<Msg>, e: Env, key: str, spec: TableSpec, state: Table, data: R, send: |move TableTap| -> Msg from {})
```

### sui.table_with

The same with cells of your own: `cell` draws those of the columns marked `own`, inside the room the column has.

```blood
sui.table_with(mut v, e, "invoices", spec(), s.table, s.invoices, { move t => .Table(move t) }) { mut v, at =>
    sui.status(mut v, e, "state", s.invoices.state(at.row), .Green)
}
```

```blood
pub fn table_with<Msg: std.Clone + std.Storable, R: sui.TableRows>(mut v: ui.View<Msg>, e: Env, key: str, spec: TableSpec, state: Table, data: R, send: |move TableTap| -> Msg from {}, cell: |mut ui.View<Msg>, CellAt| -> ())
```

## Drop area

### DropTap

What `sui.drop_area` reports: it was pressed, so ask for files (`files.pick`), or something was let go on it.

```blood
pub enum DropTap { Press, Got(ui.Dropped) }
```

### DropSpec

```blood
pub struct DropSpec {
    /// What it takes, as `files.pick` names kinds, plus "public.plain-text" for words and "public.url" for a link. Any
    /// file when empty. Give the picker the same.
    pub kinds: Vec<str> = []
    /// What it says at rest, and under that. It has words of its own for both.
    pub title: str = ""
    pub hint: str = ""
}
```

### sui.drop_area

A box that takes files dragged onto it and reports a press, for the picker. While something is held over it, it says
whether it will take it.

```blood
sui.drop_area(mut v, e, "photos", { move t => .Photos(t) }, sui.DropSpec { kinds: ["public.image"], hint: "PNG or JPEG" })
```

```blood
pub fn drop_area<Msg>(mut v: ui.View<Msg>, e: Env, key: str, send: |move DropTap| -> Msg, spec: DropSpec = DropSpec {})
```

## Entry

### EntryBox

What an `entry_box` holds.

```blood
pub struct EntryBox {
    pub words: str
    /// Shown while there are no words.
    pub hint: str = ""
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 6
    /// Whom "@" offers to name, in a list at the caret: see `mention_field`.
    pub names: Vec<sui.Mention> = []
}
```

### sui.entry_box

A box to write in, with places around the words. `middle`, when it draws something, takes the field's place.

`above` stands over the box. `before` and `after` draw what stands at its two ends, at the foot when it is tall, such
as `icon_button`s and `hold_button`s: the words get the room they leave. `middle` is told how wide that room is.
`typed` gets the whole new text. A `composer` is made of this. A place that holds boxes with boxes of their own, such
as a row of keys, draws them in a function of yours that the block calls: Blood takes no block within a block here.

```blood
sui.entry_box(mut v, e, "note", sui.EntryBox { words: s.note, hint: "Note" }, { move w => .Note(move w) }, { mut _v => }, { mut _v => }, { mut _v, _wide => }, { mut v =>
    sui.hold_button(mut v, e, "save", "Save", "checkmark", .Some(.Save), true, .None, .None, [])
})
```

```blood
pub fn entry_box<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, move what: EntryBox, typed: |move str| -> Msg from {}, above: |mut ui.View<Msg>| -> (), before: |mut ui.View<Msg>| -> (), middle: |mut ui.View<Msg>, f32| -> (), after: |mut ui.View<Msg>| -> ())
```

### sui.hold_button

A key with one symbol that can be pressed and held. `words` is what a screen reader calls it.

A press sends `msg`. Held, it sends `starts`, and on letting go `ends`, as a microphone does. Without `msg` there is
no button, for a finger or a screen reader, so a key that can be held needs one too. A `loud` key stands on
a plate of the accent. To change its symbol in place, give `signs` all it changes among: the new one grows out of
the old, and `""` is none, with nothing to press.

```blood
sui.hold_button(mut v, e, "talk", "Talk", "mic", .Some(.Talk), false, .Some(.Talk), .Some(.Done), [])
```

```blood
pub fn hold_button<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, words: str, sign: str, msg: Option<Msg> = .None, loud: bool = false, starts: Option<Msg> = .None, ends: Option<Msg> = .None, signs: [str] = [])
```

## Env

### System

What iOS reports. The app keeps one of these, and `bridge.blood` keeps it current.

```blood
pub struct System {
    pub look: ui.ios.Look = ui.ios.Look {}
    /// The control pressed last. Pass it to `menu` or `confirmation_dialog` to open there.
    pub pressed: ui.Rect = ui.Rect { x: 0.0, y: 0.0, w: 0.0, h: 0.0 }
    /// The control under the finger right now, for how it looks. On a page that scrolls it comes a moment after the
    /// finger, so that a scroll does not light up what it begins on.
    pub held: ui.Id = ui.Id.none()
    /// The control the finger came down on last.
    pub touched: ui.Id = ui.Id.none()
    /// The next press shows on a page only when `ui.touch` says so.
    pub waits: bool = false
    /// The control the keyboard is on, such as the field being typed in.
    pub focused: ui.Id = ui.Id.none()
    /// What has the keyboard when the keyboard brought it there, not a finger or the mouse.
    pub key_focus: ui.Id = ui.Id.none()
    /// Where the finger came down on it, in points from its left and top edge.
    pub touch_x: f32 = 0.0
    pub touch_y: f32 = 0.0
    /// Which of the app's font families is at which place. The host says so before the first frame.
    pub families: ui.ios.Families = ui.ios.Families {}
    /// The time of the last event in seconds since 1970, and how far the time zone is ahead of UTC.
    pub now: f64 = 0.0
    pub zone: f64 = 0.0
    /// The keys held on a keyboard, for keycaps that go down with them.
    pub keys: Keys = Keys {}
    /// How the owner writes numbers and dates.
    pub locale: ui.Locale = ui.Locale {}
    /// The app's words in the owner's language.
    pub words: ui.Words = ui.Words {}
}
```

### sui.System.follow

Follows a system event. Call it for every event, before `ui.ios.route`.

```blood
pub fn System.follow<Msg>(mut s: System, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent)
```

### Env

Every component takes one. Make it at the top of `draw`: `let e = s.system.env(sui.Theme {})`.

It is passed by value, theme and all (about 5 KB), so a component may change its copy for its children. Those
copies take 2 to 3% of the time of a draw (release build, on a page of many controls), too little to pay for
sharing the theme. Should `Theme` grow much, measure again: `BLOOD_KEEP_SYMS=1 blood test FILE --release` keeps
the names that `sample` shows.

```blood
pub struct Env {
    pub look: ui.ios.Look = ui.ios.Look {}
    pub theme: Theme = Theme {}
    pub held: ui.Id = ui.Id.none()
    pub focused: ui.Id = ui.Id.none()
    /// What has the keyboard when the keyboard brought it there, not a finger or the mouse.
    pub key_focus: ui.Id = ui.Id.none()
    pub touch_x: f32 = 0.0
    pub touch_y: f32 = 0.0
    /// The control pressed last, also by a screen reader: what opens from it opens here.
    pub pressed: ui.Rect = ui.Rect { x: 0.0, y: 0.0, w: 0.0, h: 0.0 }
    pub families: ui.ios.Families = ui.ios.Families {}
    pub keys: Keys = Keys {}
    pub locale: ui.Locale = ui.Locale {}
    pub words: ui.Words = ui.Words {}
    now: f64 = 0.0
    zone: f64 = 0.0
    /// Controls drawn with this `Env` take no touches and look faint: see `disabled`.
    off: bool = false
    /// Controls drawn with this `Env` show that they are waiting: see `loading`.
    busy: bool = false
    /// In a `split_view`: the column lies beside others, its bar needs a back button, the row drawn is the chosen one.
    in_split: bool = false
    way_back: bool = false
    /// Where the `View` holds the answer of that back button, for a bar that says nothing itself.
    way_back_at: u32 = 0u32
    row_chosen: bool = false
    /// What the row shows lies beside it, so it has no arrow to another screen.
    row_beside: bool = false
    /// It is for the parts of a page's bar: buttons stand on a ground of their own there.
    barred: bool = false
    /// What `places_view` says to the page it draws.
    host: Host = Host {}
    /// The room at the foot of the screen without what floats there, once some was left for that. Below 0, none was.
    plain_foot: f32 = -1.0
    /// The page has the foot of the screen for itself: see `over_tabs`.
    alone: bool = false
}
```

### sui.System.env

```blood
pub fn System.env(s: System, theme: Theme) -> Env
```

### sui.Env.say

Words of your own, in the owner's language. Write the English sentence in the call, as a literal: `vein` finds it
there and `words/<lang>.json` translates it. Without a translation it is shown as written.

```blood
sui.button(mut v, e, "save", e.say("Save"), sui.ButtonSpec {}, .Save)
sui.button(mut v, e, "book", e.say("Book|verb"), sui.ButtonSpec {}, .Book)   // shows "Book"
```

```blood
pub fn Env.say(e: Env, key: str) -> str
```

### sui.Env.fill

A sentence with gaps, filled by name. A translation puts them where its language wants them.

```blood
sui.label(mut v, e, "hello", e.fill("Hello, {name}", [("name", s.name.clone())]))
```

```blood
pub fn Env.fill(e: Env, key: str, gaps: [(str, str)]) -> str
```

### sui.Env.count

A sentence that counts: `one` for 1, `other` for the rest, or the forms the owner's language has. `{n}` is the
number, as they write numbers. Its other gaps are filled as `fill` does.

```blood
sui.label(mut v, e, "sets", e.count("{n} set", "{n} sets", s.sets))
sui.label(mut v, e, "left", e.count("{n} set left, {name}", "{n} sets left, {name}", left, [("name", s.name.clone())]))
```

```blood
pub fn Env.count(e: Env, one: str, other: str, n: u64, gaps: Vec<(str, str)> = []) -> str
```

### sui.Env.in_language

This part of the screen in one of the app's other languages, such as "de", or in English, "en". Months and days are
then named in it too. Numbers and dates stay written as the phone's owner writes them.

```blood
let shown = if s.german { e.in_language("de") } else { e }
```

```blood
pub fn Env.in_language(e: Env, tag: str) -> Env
```

### sui.System.say

`Env.say` outside `draw`, for `on`: the words of a notification.

```blood
pub fn System.say(s: System, key: str) -> str
```

### sui.System.fill

`Env.fill` outside `draw`.

```blood
pub fn System.fill(s: System, key: str, gaps: [(str, str)]) -> str
```

### sui.Env.with

The same `Env` with the theme changed, for one place or a part of the screen:

```blood
let red = e.with { t => t.colors.tint = sui.same(0xdc2626u32) }
sui.button(mut v, red, "delete", "Delete", sui.ButtonSpec { style: .Prominent }, .Delete)
```

What `Theme.only` set for a kind has the last word over this, inside that kind of component. To beat it for one
place, narrow first and change after: `e.tuned(.Button).with { t => t.shape.control = 40.0 }`.

```blood
pub fn Env.with(e: Env, change: |mut Theme| -> ()) -> Env
```

### sui.Env.in_bar

For a row of your own at the top of a sheet or a page: an `icon_button` drawn with it stands on a ground, as those
of a bar do. `navigation_with` and `sheet_with` give their parts such an `Env` themselves.

```blood
pub fn Env.in_bar(e: Env) -> Env
```

### sui.Env.disabled

Controls take no touches and look faint while `off`: `sui.toggle(mut v, e.disabled(!s.online), ...)`.

```blood
pub fn Env.disabled(e: Env, off: bool) -> Env
```

### sui.Env.loading

A button shows a spinner for its words and takes no touches while `busy`. Other controls are disabled.

```blood
pub fn Env.loading(e: Env, busy: bool) -> Env
```

### sui.Env.is_disabled

```blood
pub fn Env.is_disabled(e: Env) -> bool
```

### sui.Env.tuned

The `Env` as `Theme.only` wants it for one kind of component. Every component starts with it.

```blood
pub fn Env.tuned(e: Env, kind: Component) -> Env
```

### TextStyle

SwiftUI's `Font.TextStyle`.

```blood
pub enum TextStyle { LargeTitle, Title, Title2, Title3, Headline, Body, Callout, Subheadline, Footnote, Caption, Caption2 }
```

### Ink

Colors by what they are for. `Red` is the theme's `danger`.

Colors of your own go wherever these do. Give them names, and let each theme say what they look like:

```blood
const PROTEIN: sui.Ink = .Own(0)
sui.Theme { colors: sui.Colors { own: [sui.tone(0xe0245eu32, 0xff5c8au32); 8] } }
sui.span(mut v, e, "grams", "32 g", .Body, PROTEIN)
```

`.Of(tone)` is a color that no theme changes.

```blood
pub enum Ink {
    Primary, Secondary, Tertiary, Tint, OnTint, Red, Orange, Yellow, Green, Blue, Purple, White
    /// One of `Colors.own`, from 0 to 7.
    Own(u32)
    Of(Tone)
}
```

### sui.Env.pt

Points for a size that follows the user's text size.

```blood
pub fn Env.pt(e: Env, size: f32) -> f32
```

### sui.Env.face

The face number of a design at a weight, `ui.FACE_REGULAR` to `_BOLD`, for text you set yourself. A family that
app.json does not have is the system font.

```blood
pub fn Env.face(e: Env, design: Design, weight: u8) -> u8
```

### sui.Env.type_at

The theme's font at `size` points. `weight` is `ui.FACE_REGULAR`, `_MEDIUM`, `_SEMIBOLD` or `_BOLD`.

```blood
pub fn Env.type_at(e: Env, size: f32, weight: u8, align: ui.TextAlign) -> ui.Font
```

### sui.Env.type_of

The same in another design than the theme's, for one text: `e.type_of(sui.family("Caveat"), e.pt(24.0), ui.FACE_BOLD, .Left)`.

```blood
pub fn Env.type_of(e: Env, design: Design, size: f32, weight: u8, align: ui.TextAlign) -> ui.Font
```

### sui.Env.font_in

A text style in another design: `e.font_in(sui.family("Caveat"), .Title)`.

```blood
pub fn Env.font_in(e: Env, design: Design, style: TextStyle) -> ui.Font
```

### sui.Env.font

```blood
pub fn Env.font(e: Env, style: TextStyle) -> ui.Font
```

### sui.Env.of

A theme color as it is now, in light or dark mode.

```blood
pub fn Env.of(e: Env, t: Tone) -> ui.Color
```

### sui.Env.lifted

`c` where it is drawn: on a sheet it is washed with `colors.lift`, so that it stays above the sheet.

```blood
pub fn Env.lifted<Msg>(e: Env, v: ui.View<Msg>, c: ui.Color) -> ui.Color
```

### sui.Env.card

The color of a card drawn here: `colors.card`, lifted on a sheet.

```blood
pub fn Env.card<Msg>(e: Env, v: ui.View<Msg>) -> ui.Color
```

### sui.Env.color

```blood
pub fn Env.color(e: Env, ink: Ink) -> ui.Color
```

### sui.Env.accent

The tint as something is filled with it. `color(.Tint)` is what words and icons in the tint take, which a look may
make lighter than the fill (`Colors.tinted`).

```blood
pub fn Env.accent(e: Env) -> ui.Color
```

### sui.Env.fill_ink

The color a mark of `ink` is filled with, such as a bar of a chart: the tint as fills take it, and the named colors as
`Colors.fills` has them. A component of your own that fills with an `Ink` asks for this.

```blood
pub fn Env.fill_ink(e: Env, ink: Ink) -> ui.Color
```

### sui.Env.on_fill

White or black, whichever can be read better on `fill`.

```blood
pub fn Env.on_fill(e: Env, fill: ui.Color) -> ui.Color
```

### sui.Env.words_in

The same `Env`, in which words in the tint, such as a plain button's, are in `ink` instead. Fills and switches keep
the tint.

```blood
sui.button(mut v, e.words_in(.Secondary), "manage", "Manage...", .Manage)
```

```blood
pub fn Env.words_in(e: Env, ink: Ink) -> Env
```

### Pane

A floating surface. `Knob` is the moving part of a control.

```blood
pub enum Pane { Bar, Panel, Knob }
```

### sui.Env.pane

The style of a pane with corner radius `r`: the theme's panel color, or its knob's, and the shadow under it.

```blood
pub fn Env.pane(e: Env, pane: Pane, r: f32) -> ui.Style
```

### sui.pane

Any content on a floating surface. Set the size in `b`. Declare it after what it should cover.

```blood
pub fn pane<Msg>(mut v: ui.View<Msg>, e: Env, key: str, b: ui.Box, kind: Pane, radius: f32, body: |mut ui.View<Msg>, move Env| -> ())
```

### sui.centered

Padding that centers one line of `pt` text in a field or button `h` high, with `x` at its sides:
`ui.Style { pad: sui.centered(12.0, 44.0, 17.0) }`. Without it the words sit at the top.

```blood
pub fn centered(x: f32, h: f32, pt: f32) -> ui.Insets
```

### sui.shape

A colored shape. Use `.Capsule`, `.Circle`, `.Rounded` or `.Squircle` for the corners.

```blood
pub fn shape<Msg>(mut v: ui.View<Msg>, key: str, w: ui.Sizing, h: ui.Sizing, color: ui.Color, corners: ui.CornerShape, radius: f32)
```

## Extras

### ToastRole

What a toast tells: news, something to look out for, or something that went wrong. The last two have a color of
their own, a symbol where the toast was given none, and are read out as a warning or an error.

```blood
pub enum ToastRole { Normal, Warning, Destructive }
```

### ToastAction

The button of a toast, such as Undo.

```blood
pub struct ToastAction<Msg> {
    pub words: str
    /// What choosing it sends. Close the toast when you hear it.
    pub msg: Msg
}
```

### ToastSpec

What a toast is beyond its words.

```blood
pub struct ToastSpec<Msg> {
    pub role: ToastRole = .Normal
    pub action: Option<ToastAction<Msg>> = .None
    /// It sends `closed` by itself after this long. At 0 one with an action does after 8 seconds, and one without stays
    /// until you close it. New words start its time again.
    pub seconds: f32 = 0.0
}
```

### sui.toast

A short message that rises from the bottom. Keep drawing it with `open: false` so that it can leave. It sends `closed` when
it is pushed down, and by itself after `seconds`, or after 8 with an action. While a screen reader is on, one with an
action stays and has a button that dismisses it, which only that reads.

```blood
sui.toast(mut v, e, "toast", s.gone, "Deleted", "trash", .UndoGone, .Some(sui.ToastSpec { action: .Some(sui.ToastAction { words: "Undo", msg: .Undo }) }))
```

```blood
pub fn toast<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, words: str, symbol: str, move closed: Msg, move spec: Option<ToastSpec<Msg>> = .None)
```

### sui.popover

Any content in a panel `w` wide next to `from`, usually the `System.pressed` you saved. `.None` hides it.
An `h` of 0 is as high as what is in it, below `from` or above it, wherever there is more room. A tap outside
sends `closed`.

```blood
pub fn popover<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, from: Option<ui.Rect>, w: f32, h: f32, move closed: Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.on_hold

Holding a finger on what `body` draws sends where it is, for something of your own that opens there. For a menu of
things to do, `context_menu` keeps its own state.

```blood
pub fn on_hold<Msg>(mut v: ui.View<Msg>, key: str, held: |ui.Rect| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.chip

A small key to choose or filter by, which stays down while it is chosen. Put several in a `scroll_row`.

```blood
pub fn chip<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, move msg: Msg, said: str = "")
```

### sui.skeleton

Grey lines that breathe where text will be, while it loads.

```blood
pub fn skeleton<Msg>(mut v: ui.View<Msg>, around: Env, key: str, lines: u64)
```

### sui.placeholder

One gray bar that breathes where a word, a number or a picture will be, `w` by `h`, for a placeholder in the shape of
what is on its way.

```blood
pub fn placeholder<Msg>(mut v: ui.View<Msg>, around: Env, key: str, w: ui.Sizing, h: f32)
```

### sui.rating

`most` stars, the first `value` of them filled. Tap one, or slide over them.

```blood
pub fn rating<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: u64, most: u64, send: |u64| -> Msg)
```

## Flow

### StepEvent

What a page of `steps` was asked to do.

```blood
pub enum StepEvent { Next, Back, Skip }
```

### Steps

The page shown now. `at` counts from 0 up to `of`.

```blood
pub struct Steps {
    pub at: u64
    pub of: u64
    pub title: str
    pub hint: str = ""
    /// Small words over the title, such as the part of the flow this is.
    pub section: str = ""
    /// The words of the button at the foot, "Continue" if empty.
    pub next: str = ""
    /// A plain word at the right of the bar that passes the question by, only when it has words.
    pub skip: str = ""
    /// Whether there is an answer to go on with. The button is off until then.
    pub ready: bool = true
    /// The button waits, for an answer on its way to a server.
    pub busy: bool = false
    pub back: bool = true
}
```

### sui.steps

Fills the screen it is given, such as a page without a bar or a `cover` drawn at the root, over the tabs. The app holds `at`, so it can pass questions
over; `body` draws the answers of the page with that number, also of the one on its way out. Pages slide forward or
back, and only fade for someone who asked for less motion. Back is also Android's Back and a swipe from the left
edge, and Return is "Continue".

```blood
sui.steps(mut v, e, "ask", sui.Steps { at: s.at, of: 2, title: titles[s.at], ready: s.ready() }, { x => .Step(x) }) { mut v, at =>
    if at == 0 { s.goal_answers(mut v, e) } else { s.day_answers(mut v, e) }
}
```

```blood
pub fn steps<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, move flow: Steps, send: |StepEvent| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Funnel

### Funnel

```blood
pub struct Funnel {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// The stages from the first down. Their shares are of the first.
    pub parts: Vec<sui.Part> = []
}
```

### sui.funnel

Every stage with its name, its number and what part of the first it is.

```blood
sui.funnel(mut v, e, "signups", sui.Funnel { parts: [sui.Part { words: "Visited", value: 900.0 }, sui.Part { words: "Signed up", value: 120.0 }] })
```

```blood
pub fn funnel<Msg>(mut v: ui.View<Msg>, e: Env, key: str, f: sui.Funnel)
```

## Ghost

### sui.skeleton_row

A row on its way: a picture and two lines that breathe, as high and as far in as an `item_row`. Put several in a
`section` where the rows will be.

```blood
sui.section(mut v, e, "coming", "", "") { mut v => for i in 0..3 { sui.skeleton_row(mut v, e, "coming $i") } }
```

```blood
pub fn skeleton_row<Msg>(mut v: ui.View<Msg>, around: Env, key: str, picture: bool = true)
```

### sui.skeleton_card

A `card` on its way: the shape of its head and `lines` of text that breathe on a card's ground.

```blood
if s.plan is .None { sui.skeleton_card(mut v, e, "plan") }
```

```blood
pub fn skeleton_card<Msg>(mut v: ui.View<Msg>, around: Env, key: str, lines: u64 = 2)
```

## Header

### Bar

`back: true` shows a back button, which a column of a `split_view` does by itself. `action` is the SF Symbol of a button on the right, or empty for none.

```blood
pub struct Bar {
    pub title: str = ""
    /// A smaller line in grey under the title.
    pub subtitle: str = ""
    /// SwiftUI's `.large` title, which scrolls with the page. `false` keeps a small one in the bar.
    pub large: bool = true
    pub back: bool = false
    /// No back button, also where one would come by itself.
    pub no_back: bool = false
    /// What VoiceOver calls the back button.
    pub back_words: str = "Back"
    pub action: str = ""
    /// What VoiceOver calls the action button.
    pub action_words: str = "Action"
    /// Pull the page down to refresh it: answer `.Refresh` by loading, and give `.Busy` until that is done.
    pub refresh: Refresh = .Off
    /// `false` for a page that scrolls itself or not at all, such as a map or a chat: the body gets the room under
    /// the bar, and the title is small.
    pub scrolls: bool = true
}
```

### Refresh

```blood
pub enum Refresh { Off, Ready, Busy }
```

### BarTap

```blood
pub enum BarTap { Back, Action, Refresh }
```

### sui.navigation

A screen with a navigation bar over a scrolling `form`. Your app keeps its own path of screens and
draws the top one, giving each a different `key`. A page of `places_view` uses it too: beside a sidebar that a mouse
uses, the bar is a window's header. A title too long for the room in the bar is shown large under it, and its
subtitle with it.

The titles take their fonts from the theme: `text.large_title`, `text.title` (the weight), `text.headings` (the design)
and `text.headline` for the small one. Change them for bars alone with `Theme.only` or `Env.with` for `.NavBar`.

```blood
pub fn navigation<Msg>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, send: |BarTap| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.navigation_with

`navigation` with parts of your own in the bar: `leading` after the back button, `trailing` at the right end. Draw
them with the `Env` they get: in it an `icon_button` is a button of the bar, a `bar_group` holds several in one, a
`bar_chip` holds whatever you draw, and a small `button` says a word.

```blood
sui.navigation_with(mut v, e, "home", sui.Bar { title: "Today", subtitle: "Friday" }, { _t => .None },
    { mut v, move e => sui.icon_button(mut v, e, "me", "Profile", "person", .Profile) },
    { mut v, move e => sui.icon_button(mut v, e, "add", "Add", "plus", .Add) }) { mut v => ... }
```

```blood
pub fn navigation_with<Msg>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, send: |BarTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), body: |mut ui.View<Msg>| -> ())
```

### sui.screen

`navigation` for a bar with nothing to tap.

```blood
sui.screen(mut v, e, "about", sui.Bar { title: "About" }) { mut v => sui.text(mut v, e, "v", "1.0", .Body, .Primary) }
```

```blood
pub fn screen<Msg>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, body: |mut ui.View<Msg>| -> ())
```

### sui.screen_with

`screen` with parts of your own in the bar, which say themselves what they do.

```blood
pub fn screen_with<Msg>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), body: |mut ui.View<Msg>| -> ())
```

### sui.scroll_edge

The fade under the clock and a bar of your own, over content scrolled beneath them, from the top of the box it is put
in: the page's color for `solid` points, then fading out over `fade`. `opacity` brings it in as the page leaves its top.

```blood
pub fn scroll_edge<Msg>(mut v: ui.View<Msg>, e: Env, key: str, solid: f32, fade: f32, opacity: f32)
```

## Heat

### Heat

```blood
pub struct Heat {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// A value for each cell: row by row, or a day after another. Cells with 0 or less are empty.
    pub values: Vec<f32> = []
    pub columns: Vec<str> = []
    pub rows: Vec<str> = []
    /// The day of the first value, counted from 1970: the values are then days, drawn as a calendar with a column a week.
    pub first: Option<i64> = .None
    pub ink: Ink = .Primary
}
```

### sui.heat

A calendar or a grid of how much.

```blood
sui.heat(mut v, e, "year", sui.Heat { words: "Steps", values: s.steps.clone(), first: .Some(s.first_day) })
```

```blood
pub fn heat<Msg>(mut v: ui.View<Msg>, e: Env, key: str, h: sui.Heat)
```

### sui.heat_with

A heat map with something over it that hears which cell a finger is on: its place among the values.

```blood
pub fn heat_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, h: sui.Heat, head: |mut ui.View<Msg>, move Option<u64>| -> ())
```

## Held menu

### sui.context_menu

Holding a finger on what `body` draws opens a menu of `actions` beside it, and the one chosen sends its `msg`. It
keeps itself open and closes itself: there is nothing to keep in your app. `item_row` and `row_button` do this with
their `actions` by themselves.

```blood
let inside = e
sui.context_menu(mut v, e, "note", [sui.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete }]) { mut v =>
    sui.text(mut v, inside, "words", "Hold me", .Body, .Primary)
}
```

```blood
pub fn context_menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move actions: Vec<RowAction<Msg>>, body: |mut ui.View<Msg>| -> ())
```

## Hooks

### sui.live

The number that moves a component, so that you can follow it or take it over. `.None` before the component was
drawn, and for kinds that have none to give.

Call it where you draw the component, with the same `key`: a toggle's knob is 0 off and 1 on, a slider's thumb 0 to
1, and a sheet, menu, alert, popover, toast or disclosure group 0 gone and 1 all there.

```blood
let open = sui.live(v, "filters", .Sheet)
let dim = if open is .Some(s) { s.x } else { 0.0 }
```

```blood
pub fn live<Msg>(v: ui.View<Msg>, key: str, kind: Component) -> Option<ui.Slide>
```

### sui.drive

Puts a component's animation at `x` and holds it there, as a finger would: a sheet half open, or a disclosure group
opened by how far the page was scrolled. Call it in every draw while you drive it, then `release` it.

```blood
pub fn drive<Msg>(mut v: ui.View<Msg>, key: str, kind: Component, x: f32)
```

### sui.release

Lets go of a driven animation, which springs on to `to`. The component still goes where its own state says once you
stop asking, so change that state too (open the sheet, set the toggle).

```blood
pub fn release<Msg>(mut v: ui.View<Msg>, key: str, kind: Component, to: f32, token: ui.motion.Token)
```

### Anim

A number on its way to `target`, and how the trip is going.

```blood
pub struct Anim {
    pub x: f32
    pub moving: bool = false
    /// True in one draw: the one in which it got there.
    pub arrived: bool = false
}
```

### sui.animate

`v.spring` that also says when it has finished, to start the next thing.

```blood
let a = sui.animate(mut v, "fill", s.progress, e.theme.motion.settle)
if a.arrived { v.answer(.Filled) }
```

```blood
pub fn animate<Msg>(mut v: ui.View<Msg>, name: str, target: f32, token: ui.motion.Token) -> Anim
```

### sui.clock

Seconds since `running` turned true, 0 while it is false. The page is drawn in every frame while it runs, so stop it
(`running: false`) when what you show is done. With Reduce Motion on it is already long past every end.

```blood
pub fn clock<Msg>(mut v: ui.View<Msg>, name: str, running: bool) -> f32
```

### sui.waited

Whether `secs` seconds have passed since `running` turned true; false while it is false. For something that only
waits: nothing is drawn meanwhile, and one draw is asked for when the time is up. Waiting is not
moving, so it takes as long under Reduce Motion.

```blood
pub fn waited<Msg>(mut v: ui.View<Msg>, name: str, running: bool, secs: f32) -> bool
```

### Ease

How a keyframe is reached from the one before it. `Hold` jumps there at its time.

```blood
pub enum Ease { Linear, In, Out, InOut, Hold }
```

### Key

A value at a time in seconds.

```blood
pub struct Key { pub at: f32, pub value: f32, pub ease: Ease = .InOut }
```

### sui.keyframes

The value at `t` seconds of keyframes in order of time. Before the first it is the first, after the last the last.

```blood
let t = sui.clock(mut v, "shake", s.wrong)
let x = sui.keyframes(t, [sui.Key { at: 0.0, value: 0.0 }, sui.Key { at: 0.08, value: -10.0 }, sui.Key { at: 0.16, value: 8.0 }, sui.Key { at: 0.26, value: 0.0 }])
```

```blood
pub fn keyframes(t: f32, keys: [Key]) -> f32
```

### sui.after

How far a spring from 0 to 1 is that starts `delay` seconds into the clock `t`. For sequences: give each step its
own delay. For a list, `sui.after(t, i.to_f32() * 0.04, spring)` staggers the rows.

```blood
pub fn after(t: f32, delay: f32, token: ui.motion.Token) -> f32
```

### Pose

How something looks on its way: moved, scaled and faded.

```blood
pub struct Pose { pub dx: f32 = 0.0, pub dy: f32 = 0.0, pub scale: f32 = 1.0, pub opacity: f32 = 1.0 }
```

### sui.fade

The ways to appear that come with the framework. Each takes how far along it is, 0 gone and 1 there, so writing your
own is writing one more of these:

```blood
fn swing(p: f32) -> sui.Pose { sui.Pose { dx: (1.0 - p) * -60.0, scale: 0.8 + 0.2 * p, opacity: p } }
sui.appear(mut v, e, "card", s.shown, sui.Appear { pose: .Some(swing) }) { mut v => ... }
```

```blood
pub fn fade(p: f32) -> Pose
```

### sui.rise

Comes up into its place as it fades in.

```blood
pub fn rise(p: f32) -> Pose
```

### sui.fall

Comes down into its place as it fades in.

```blood
pub fn fall(p: f32) -> Pose
```

### sui.from_left

Comes in from the left.

```blood
pub fn from_left(p: f32) -> Pose
```

### sui.from_right

Comes in from the right.

```blood
pub fn from_right(p: f32) -> Pose
```

### sui.pop

Grows to its size as it fades in.

```blood
pub fn pop(p: f32) -> Pose
```

### Appear

How to appear. `pose` is `sui.fade` when left out, and `token` the theme's `settle`. `delay` is in seconds.

```blood
pub struct Appear {
    pub pose: Option<fn(f32) -> Pose> = .None
    pub delay: f32 = 0.0
    pub token: Option<ui.motion.Token> = .None
}
```

### sui.appear

Any piece of the page that comes and goes its own way. Keep calling it with `shown: false` so that it can leave: it
is gone from the page once it has. A spring with bounce overshoots a little, as `pop` shows well.

```blood
pub fn appear<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shown: bool, how: Appear, body: |mut ui.View<Msg>| -> ())
```

### sui.swap

Content that changes: when `which` does, the old leaves as the new one comes, both by `how.pose`. `body` draws the
content for a number, such as a step of a form or the chosen segment.

```blood
pub fn swap<Msg>(mut v: ui.View<Msg>, e: Env, key: str, which: u64, how: Appear, body: |mut ui.View<Msg>, u64| -> ())
```

## Icons

### Icon

Where the names differ. Leave one empty to use Apple's there:

```blood
sui.image(mut v, e, "like", sui.Icon { apple: "hand.thumbsup.fill", android: "thumb_up.fill", web: "lucide:thumbs-up" }.name(), 20.0, .Tint)
```

`android` also takes a Material Symbols name, with `.fill` for the filled one.

```blood
pub struct Icon { pub apple: str, pub android: str = "", pub web: str = "" }
```

### sui.Icon.name

The three in one text, which is how every component takes it.

```blood
pub fn Icon.name(i: Icon) -> str
```

## Item

### RowButton

What a `row_button` says, and what else can be done with it.

```blood
pub struct RowButton<Msg> {
    /// What a screen reader calls the row. Empty, it reads the words that are in it.
    pub said: str = ""
    /// What it adds after that, such as "Opens the meal".
    pub hint: str = ""
    /// Swiped, held for a menu, or chosen with a screen reader.
    pub actions: Vec<RowAction<Msg>> = []
    /// The content ends in a button 44 points wide. The row leaves 10 points after it rather than 16, so that what is
    /// drawn inside the button stands as far from its edge as the words at the other end do.
    pub ends_in_button: bool = false
}
```

### sui.row_button

A row of a `section` with your own content, the whole of it one button that sends `msg`. It is as high as its content
and 8 points above and below, and never lower than a row of one line. Buttons in the content work by themselves.

```blood
sui.row_button(mut v, e, "trend", sui.RowButton { hint: "Opens the trend" }, .Trend) { mut v =>
    sui.span(mut v, e, "name", "Weight", .Body, .Primary)
    sui.spacer(mut v)
    sui.span(mut v, e, "value", "82 kg", .Body, .Secondary)
}
```

```blood
pub fn row_button<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move what: RowButton<Msg>, move msg: Msg, body: |mut ui.View<Msg>| -> ())
```

### ItemPicture

The picture at the start of an `item_row`. `.Own` is what the block of `item_row_with` draws, in the same square.

```blood
pub enum ItemPicture { None, Own, Symbol(str), Image(str), Letters(str) }
```

### Detail

One thing of the line under an `item_row`'s title: words, a symbol, or a colored letter with its value.

```blood
pub enum Detail { Words(str), Symbol(str), Mark(str, Tone, str) }
```

### ItemButton

The button at the end of an `item_row`.

```blood
pub struct ItemButton<Msg> {
    pub symbol: str
    /// What a screen reader calls it.
    pub words: str
    pub msg: Msg
}
```

### Item

What an `item_row` shows and does.

```blood
pub struct Item<Msg> {
    pub title: str
    /// Before the picture, in a narrow column of its own, such as a time.
    pub lead: str = ""
    pub picture: ItemPicture = .None
    pub detail: Vec<Detail> = []
    pub value: str = ""
    pub unit: str = ""
    pub button: Option<ItemButton<Msg>> = .None
    /// What a screen reader calls the row. Empty, it is put together from the words above.
    pub said: str = ""
    pub hint: str = ""
    /// What a tap on the row sends.
    pub tap: Msg
    /// Swiped, held for a menu, or chosen with a screen reader.
    pub actions: Vec<RowAction<Msg>> = []
}
```

### sui.item_row

A row of a list: a picture, a title with a line of detail under it, a value and a button, any of which can be left out.

```blood
sui.item_row(mut v, e, "meal.${id}", sui.Item {
    lead: "12:30", title: "Porridge with berries", picture: .Symbol("fork.knife"),
    detail: [.Mark("P", sui.same(0x3478f6u32), "14 g"), .Words("320 g")], value: "410", unit: "kcal",
    button: .Some(sui.ItemButton { symbol: "plus", words: "Log again", msg: .Again(id) }),
    tap: .Open(id),
    actions: [sui.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) }],
})
```

```blood
pub fn item_row<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, item: Item<Msg>)
```

### sui.item_row_with

An `item_row` whose `.Own` picture `picture` draws.

```blood
pub fn item_row_with<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, item: Item<Msg>, picture: |mut ui.View<Msg>| -> ())
```

## Keys

### Chord

A shortcut taken apart. `key` is `.None` for modifiers alone, such as "opt".

```blood
pub struct Chord {
    pub mods: ui.Mods = ui.Mods {}
    pub key: Option<ui.KeyIn> = .None
}
```

### sui.chord

A shortcut as Vein writes them: "cmd+shift+k", "opt", "enter". The names are "cmd", "shift", "opt" (or "alt"),
"ctrl", "enter", "escape", "tab", "space", "backspace", "delete", "up", "down", "left", "right", "home", "end",
"f1" to "f12", or one character.

```blood
pub fn chord(words: str) -> Chord
```

### sui.chord_signs

The signs of the keys of a shortcut, one for each, in the order a Mac writes them: "cmd+shift+k" is ⇧, ⌘, K.

```blood
pub fn chord_signs(words: str) -> Vec<str>
```

### sui.chord_words

The signs run together, "⇧⌘K".

```blood
pub fn chord_words(words: str) -> str
```

### Keys

Which keys are held. `s.system.follow` keeps them (`System.keys`), so keycaps go down with no code of your own.
Web and Apple say when a key comes up again. Where the system does not, a cap goes down for a moment and comes back.

```blood
pub struct Keys {
    pub mods: ui.Mods = ui.Mods {}
    pub key: Option<ui.KeyIn> = .None
    /// The system has said that a key or a modifier came up, so it will for every one.
    pub releases: bool = false
    /// Goes up with every key pressed, so that a second press of the same one is seen.
    pub presses: u64 = 0
}
```

### sui.Keys.step

Takes in one system event and says whether any key changed.

```blood
pub fn Keys.step(mut k: Keys, ev: ui.engine.HostEvent) -> bool
```

### sui.Keys.holds

Whether every key of `words` is held.

```blood
pub fn Keys.holds(k: Keys, words: str) -> bool
```

### KeySize

How large a keycap is.

```blood
pub enum KeySize { Small, Large }
```

### sui.keycap

One key of a keyboard with `label` on it, going down while `down` is true. It sits on a side that it sinks into.

```blood
pub fn keycap<Msg>(mut v: ui.View<Msg>, e: Env, key: str, label: str, down: bool, size: KeySize = .Small)
```

### sui.key_hint

The keys of a shortcut side by side in a tray, as it is written in Vein: "cmd+k". Each goes down while it is held.

```blood
pub fn key_hint<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shortcut: str, size: KeySize = .Small)
```

### sui.hint_down

Which caps of a shortcut are down, one for each of `chord_signs`, `since` seconds after the last press. A modifier
goes down on its own, and the last key with the whole shortcut. Where the system does not say when a key comes up, a
press is over after a moment.

```blood
pub fn hint_down(shortcut: str, held: Keys, since: f32) -> Vec<bool>
```

## Layout

### sui.column

Things under each other, `gap` apart. A group inside is a column with a smaller step.

```blood
sui.column(mut v, e, "head", .Lines) { mut v =>
    sui.span(mut v, e, "weight", "182.4 lb", .LargeTitle, .Primary)
    sui.span(mut v, e, "about", "Trend weight", .Subheadline, .Secondary)
}
```

```blood
pub fn column<Msg>(mut v: ui.View<Msg>, e: Env, key: str, gap: Gap, body: |mut ui.View<Msg>| -> ())
```

### OnLine

Where the things of a `beside` stand against each other, top to bottom.

```blood
pub enum OnLine { Center, Baseline, Top }
```

### WhenFull

What a `beside` does with what does not fit even once its words have given way.

```blood
pub enum WhenFull {
    /// It goes on to the next line.
    Wrap
    /// Everything stands one over the other.
    Stack
}
```

### Beside

How a `beside` is put together.

```blood
pub struct Beside {
    pub gap: Gap = .Near
    pub line: OnLine = .Center
    pub full: WhenFull = .Wrap
}
```

### sui.beside

Things side by side, centred on each other, `gap` apart. When there is no room their words give way, the longest
first, and no word is broken; what still does not fit goes to the next line.

With a `spacer` in it, or a column of words, it never wraps: what comes after stands at the far end and keeps its
width, what comes before gives way down to two lines, and after that the two stand one over the other, the value
under its words.

```blood
sui.beside(mut v, e, "total", .Near) { mut v =>
    sui.span(mut v, e, "what", "Eaten today", .Body, .Primary)
    sui.spacer(mut v)
    sui.span(mut v, e, "how_much", "2,140 kcal", .Body, .Secondary)
}
```

```blood
pub fn beside<Msg>(mut v: ui.View<Msg>, e: Env, key: str, gap: Gap, body: |mut ui.View<Msg>| -> ())
```

### sui.beside_with

`beside` on a shared baseline or along the top, or one that stacks when full instead of wrapping.

```blood
sui.beside_with(mut v, e, "figure", sui.Beside { gap: .Tight, line: .Baseline }) { mut v =>
    sui.span(mut v, e, "n", "1,847", .LargeTitle, .Primary)
    sui.span(mut v, e, "unit", "kcal", .Footnote, .Secondary)
}
```

```blood
pub fn beside_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Beside, body: |mut ui.View<Msg>| -> ())
```

### sui.padded

A box with `pad` inside and no ground. With a ground it is a `card`.

```blood
sui.padded(mut v, e, "note", .Group) { mut v => sui.text(mut v, e, "t", "Nothing here yet.", .Body, .Secondary) }
```

```blood
pub fn padded<Msg>(mut v: ui.View<Msg>, e: Env, key: str, pad: Gap, body: |mut ui.View<Msg>| -> ())
```

### sui.middle

In the middle of what is there, both ways: an empty state, a spinner.

```blood
sui.middle(mut v, e, "wait") { mut v => sui.activity(mut v, e, "spin") }
```

```blood
pub fn middle<Msg>(mut v: ui.View<Msg>, _e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### sui.framed

As wide as there is room, and `wide_by_high` times as wide as it is high: a picture, a video, a map.

```blood
sui.framed(mut v, e, "cover", 16.0 / 9.0) { mut v => v.col("map", ui.Box.fill()) { mut _v => () } }
```

```blood
pub fn framed<Msg>(mut v: ui.View<Msg>, _e: Env, key: str, wide_by_high: f32, body: |mut ui.View<Msg>| -> ())
```

### Aside

A side beside a main part. `side` and `least` are points at the standard text size.

```blood
pub struct Aside {
    /// How wide the side is.
    pub side: f32 = 320.0
    /// The narrowest the main part may get before the two stand one over the other.
    pub least: f32 = 360.0
    pub gap: Gap = .Part
    /// Stacked, the side goes under the main part and not over it.
    pub side_under: bool = false
}
```

### sui.aside

A side at the start and a main part beside it, each a column of its own. Where the main part would get too narrow
they stand one over the other.

```blood
sui.aside(mut v, e, "page", sui.Aside {}, { mut v =>
    sui.text(mut v, e, "filters", "Filters", .Headline, .Primary)
}) { mut v =>
    sui.text(mut v, e, "results", "12 results", .Body, .Primary)
}
```

```blood
pub fn aside<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Aside, side: |mut ui.View<Msg>| -> (), main: |mut ui.View<Msg>| -> ())
```

## Linked

### Words

Some of the words of a `linked_text`. With a `go` they are a link.

```blood
pub struct Words<Msg> { pub words: str, pub go: Option<Msg> = .None }
```

### LinkedLook

How a `linked_text` looks. `link` and `ink` color the links and the rest.

```blood
pub struct LinkedLook { pub style: TextStyle = .Body, pub ink: Ink = .Secondary, pub link: Ink = .Tint, pub align: ui.TextAlign = .Left }
```

### sui.linked_text

SwiftUI's `Text` with links in it. It wraps in `wide` points, which it has to be told: the width of the screen less
what is beside it.

```blood
sui.linked_text(mut v, e, "legal", [
    sui.Words { words: "By continuing you agree to the " }, sui.Words { words: "Terms", go: .Some(.Terms) }, sui.Words { words: "." }
], v.width() - 32.0, sui.LinkedLook { style: .Footnote })
```

VoiceOver reads the sentence as one, and then each link.

```blood
pub fn linked_text<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, parts: [Words<Msg>], wide: f32, look: LinkedLook = LinkedLook {})
```

## List

### sui.lazy_section

`count` rows as one card, inside a `form`, `navigation` or sheet. `guess` is about how high a row is, 52 for one
line of text. `body` draws one row with `row`, `text`, `navigation_link` and so on.

```blood
pub fn lazy_section<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, guess: f32, body: |mut ui.View<Msg>, u64| -> ())
```

### sui.lazy_grid

A grid of `count` cells in `columns` columns, `gap` points apart and about `guess` points high.

```blood
pub fn lazy_grid<Msg>(mut v: ui.View<Msg>, key: str, count: u64, columns: u64, gap: f32, guess: f32, body: |mut ui.View<Msg>, u64| -> ())
```

### Section

A group of a list's rows, with a title above that stays in view and words below. `keeps` holds its rows in while
they are reordered, and `closed` lets no others in. `own_header` and `own_footer` have the row closure draw them.

```blood
pub struct Section {
    pub count: u64
    pub title: str = ""
    pub footer: str = ""
    pub own_header: bool = false
    pub own_footer: bool = false
    pub keeps: bool = false
    pub closed: bool = false
}
```

### Reorder

How rows are picked up to change places: by holding them, or by a handle at their end.

```blood
pub enum Reorder { Off, Hold, Handle }
```

### RowLook

How a row looks. `Theme.rows` sets it for the app, `ListSpec.look` for one list and `RowSpec.look` for one row,
each taking the place of the one before as a whole.
What is left `.None` follows the rest of the theme.

```blood
pub struct RowLook {
    pub bg: Option<Tone> = .None
    pub pressed: Option<Tone> = .None
    pub corner: Option<f32> = .None
    /// Space at both sides, and between rows. With a gap every row is a card of its own.
    pub inset: f32 = 0.0
    pub gap: f32 = 0.0
    pub min_height: Option<f32> = .None
    /// The line between rows, and how far from the edges it starts and ends.
    pub line: bool = true
    pub line_left: Option<f32> = .None
    pub line_right: Option<f32> = .None
    pub line_color: Option<Tone> = .None
    /// False lets what a row draws reach past it, such as the shadow of a card inside it. Rows that swipe or are
    /// cards of their own want to be cut off at their edges.
    pub clips: bool = true
    /// False paints nothing behind a row, so that the shadow of the row next to it is not painted over. A row that
    /// swipes or is lifted still takes `bg` while it is off its place.
    pub filled: bool = true
    /// A row that is being dragged.
    pub lift_scale: f32 = 1.03
    pub lift_corner: f32 = 12.0
    pub lift_shadow: f32 = 0.11
    pub lift_blur: f32 = 18.0
    pub lift_dy: f32 = 4.0
}
```

### ListMotion

The springs a list moves on. Replace any of them.

```blood
pub struct ListMotion {
    /// Rows making room and closing up, and a row finding its place.
    pub make_room: ui.motion.Token = ui.motion.REFLOW
    pub appear: ui.motion.Token = ui.motion.REFLOW
    /// A row that is taken away.
    pub leave: ui.motion.Token = ui.motion.REFLOW
    /// A swiped row going back or staying open.
    pub swipe: ui.motion.Token = ui.motion.REFLOW
    /// The circles of edit mode.
    pub edit: ui.motion.Token = ui.motion.REFLOW
    pub scroll: ui.motion.Token = ui.motion.SETTLE
}
```

### ScrollTo

Scroll until row `row` is at the top: change `turn` to ask again.

```blood
pub struct ScrollTo { pub row: u64 = 0, pub turn: u64 = 0 }
```

### ListSpec

What a list is like. Only `count`, or `sections`, has to be given.

```blood
pub struct ListSpec {
    pub count: u64 = 0
    /// Instead of `count`: the rows in groups, in the order their numbers go.
    pub sections: Vec<Section> = []
    /// Buttons behind every row, from the edge of the screen. `RowSpec` can give a row its own.
    pub leading: Vec<RowAction<u64>> = []
    pub trailing: Vec<RowAction<u64>> = []
    /// Adds a delete button behind every row. A long pull chooses it.
    pub delete: bool = false
    pub swipe: SwipeSpec = SwipeSpec {}
    pub reorder: Reorder = .Off
    /// Circles to choose rows with, and handles when rows can be reordered. Swiping is off.
    pub editing: bool = false
    /// Rows are buttons: a tap is reported as `.Tap`.
    pub tap: bool = false
    pub look: Option<RowLook> = .None
    pub motion: ListMotion = ListMotion {}
    /// Rows across the whole width instead of a card.
    pub plain: bool = false
    /// The height of every row, when they are all the same: a little faster, and exact far down the list.
    pub row_height: f32 = 0.0
    pub header_height: f32 = 38.0
    pub footer_height: f32 = 32.0
    /// Section titles and footers stay at the top and bottom of the screen while their rows are in view.
    pub sticky: bool = true
    /// Points of the top and bottom that bars cover. `.None` is right inside `navigation`, a sheet or a `form`.
    pub pin_top: Option<f32> = .None
    pub pin_bottom: Option<f32> = .None
    /// Report `.More` when this many rows or fewer are left below the screen. 0 is never.
    pub more: u64 = 0
    /// What to show without rows. With no words the row closure draws it, as part `.Empty`.
    pub empty: str = ""
    pub empty_symbol: str = "tray"
    pub empty_hint: str = ""
    pub own_empty: bool = false
    pub scroll_to: Option<ScrollTo> = .None
    /// As a chat does: it opens at its last row and stays there as rows are added, unless the person has scrolled up.
    pub stays_at_end: bool = false
    /// Points of the page below the list's end that something floats over, as a chat's box does. A list that stays
    /// at its end stops that far above the foot of the view.
    pub under: f32 = 0.0
    /// Sends `.Away(true)` once the end of the list goes more than this many points below what shows, and
    /// `.Away(false)` once it is back: for a button that goes there. 0 sends neither.
    pub away: f32 = 0.0
    /// Report each stage of a swipe or a drag as `.Stage`.
    pub stages: bool = false
}
```

### RowSpec

What one row is like, beyond the list's `ListSpec`.

```blood
pub struct RowSpec {
    /// Its own buttons, which then replace the list's.
    pub leading: Vec<RowAction<u64>> = []
    pub trailing: Vec<RowAction<u64>> = []
    pub no_swipe: bool = false
    /// It can be picked up, and others can be dropped where it is.
    pub movable: bool = true
    pub selectable: bool = true
    pub selected: bool = false
    /// It shrinks away, and the list reports `.Gone` when it has: then take it out of your data.
    pub leaving: bool = false
    pub look: Option<RowLook> = .None
    /// What a screen reader calls it, such as the title in it.
    pub label: str = ""
}
```

### Side

```blood
pub enum Side { Leading, Trailing }
```

### RowPart

What the row closure is asked to draw. Most lists only ever see `.Row`.

```blood
pub enum RowPart {
    Row
    Header(u64)
    Footer(u64)
    /// The button `at` counted from the edge of the row's `side`, whose face is `.Own`, `shown` of its way out.
    Action(Side, u64, f32)
    Empty
}
```

### ListRow

The row being drawn, and how far along its animations are.

```blood
pub struct ListRow {
    pub part: RowPart
    /// Its place among all rows, and its key.
    pub row: u64
    pub key: u64
    pub section: u64
    pub index: u64
    /// 0 to 1: a new row arriving, or a leaving row going away.
    pub came: f32
    pub gone: f32
    /// Points it is pulled aside, to the right when positive.
    pub swiped: f32
    /// 0 to 1: picked up and dragged.
    pub lifted: f32
    /// 0 to 1: edit mode.
    pub editing: f32
    pub selected: bool
    /// 0 to 1: under a finger, when rows are buttons.
    pub pressed: f32
    /// Where the finger came down on the row, in points from its left and top edge: the middle of a ripple. Means
    /// something while `pressed` is above 0.
    pub touch_x: f32 = 0.0
    pub touch_y: f32 = 0.0
}
```

### Gesture

```blood
pub enum Gesture { Swipe, Drag }
```

### Stage

The stages of a gesture, in order: it started, crossed the point where letting go does something, was let go, and
the row came to rest.

```blood
pub enum Stage { Started, Crossed, Released, Settled }
```

### ListEvent

What a list tells your app. Keys are the ones your `id` closure gives.

```blood
pub enum ListEvent {
    /// A button behind a row, by its `RowAction.msg`.
    Action { row: u64, key: u64, id: u64 }
    Delete { row: u64, key: u64 }
    /// Take the row at `from` out of your data and put it in at `to`. `from_group` and `to_group` tell sections apart.
    Move(ui.ListMove)
    /// A row was tapped in edit mode.
    Select { row: u64, key: u64 }
    /// A row was tapped, with `tap: true`.
    Tap { row: u64, key: u64 }
    More
    /// A leaving row is gone.
    Gone { key: u64 }
    /// The end of the list went far below the screen, or came back (`ListSpec.away`).
    Away(bool)
    Stage { key: u64, what: Gesture, stage: Stage }
}
```

### sui.list

The list `key` of `spec.count` rows. `id` gives the key of the row at a place, which stays the same when rows are
added, removed or moved: that is how rows know where to go. `body` draws a row with `row`, `text`,
`navigation_link` and so on. `send` turns what happens into your messages. Put it in a `form`, `navigation`,
`sheet` or other scroll view.

```blood
sui.list(mut v, e, "fruit", sui.ListSpec { count: s.fruit.len(), delete: true }, { i => s.fruit[i].id }, { x => .Fruit(x) }) { mut v, r =>
    if r.part is .Row { sui.text(mut v, e, "name", s.fruit[r.row].name, .Body, .Primary) }
}
```

```blood
pub fn list<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: ListSpec, id: |u64| -> u64, send: |ListEvent| -> Msg, body: |mut ui.View<Msg>, ListRow| -> ())
```

### sui.list_rows

The same with `row` saying what each row is like: its own buttons, whether it moves or is selected, its look.
`body` and `send` are each called from one place, which is what lets the closures inside them work.

```blood
pub fn list_rows<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: ListSpec, id: |u64| -> u64, row: |u64| -> RowSpec, send: |ListEvent| -> Msg, body: |mut ui.View<Msg>, ListRow| -> ())
```

## Markdown

### MarkdownEvent

What a press in a `markdown` asks for. Nothing happens by itself: your app opens, copies and ticks.

```blood
pub enum MarkdownEvent {
    /// A link was pressed: the web, mail, or one of your `schemes`. Open it, with `web.open` for the web.
    Open(str)
    /// Put `words` on the clipboard. For a code block's key, then `mark(key)` your `sui.Copied` for its check mark.
    Copy { words: str, key: str }
    /// A task's box was pressed (with `tick`). `markdown.tick(text, at, done)` gives the text with it ticked.
    Tick { at: u64, done: bool }
    /// The selection was let go, with "". Nothing to do.
    Selected(str)
}
```

### MarkdownSpec

How a `markdown` is set.

```blood
pub struct MarkdownSpec {
    /// Only what is on screen is built. For long texts, inside a `scroll`. Long code and tables are then drawn in parts,
    /// so a `markdown_with` closure that draws its own tables or fenced blocks should return for blocks of any length.
    pub lazy: bool = false
    /// Words can be selected across paragraphs and lists, by holding a finger on them or dragging a mouse.
    pub select: bool = true
    /// Links of the app's own, such as "myapp": pressed, they are yours. A link with one looks like a chip.
    pub schemes: Vec<str> = []
    /// Pictures from the web and from the app are shown; without, only the words that stand for them.
    pub pictures: bool = true
    /// The text is still coming in, as a reply does: marks that are half written are not shown.
    pub streaming: bool = false
    /// The copies your app made, for the check mark on code blocks.
    pub copied: Copied = Copied {}
    /// Task boxes can be pressed, and send `Tick`.
    pub tick: bool = false
    /// The width it is set in. 0 takes the width of where it is.
    pub wide: f32 = 0.0
    /// The size of the words; 0 is the theme's body.
    pub size: f32 = 0.0
    /// The colour it stands on, when that is not the page's: wide tables and long lines of code fade into it.
    pub ground: Option<ui.Color> = .None
}
```

### sui.markdown

Reads `text` as Markdown and draws it. For a text that is long or grows, keep a `markdown.Document` in your app and
draw it with `markdown_of`, so that it is not read again at every change.

```blood
sui.markdown(mut v, e, "reply", s.reply, { move x => .Text(x) })
```

```blood
pub fn markdown<Msg>(mut v: ui.View<Msg>, e: Env, key: str, text: str, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec = MarkdownSpec {})
```

### sui.markdown_of

Draws a document that your app keeps, such as one that grows while a reply streams in.

```blood
v.scroll("page", ui.Box { h: .Fill }) { mut v => sui.markdown_of(mut v, e, "doc", s.doc, { move x => .Text(x) }, sui.MarkdownSpec { lazy: true }) }
```

```blood
pub fn markdown_of<Msg>(mut v: ui.View<Msg>, e: Env, key: str, d: markdown.Document, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec = MarkdownSpec {})
```

### sui.markdown_with

`markdown_of` with drawing of your own: `own` is asked for every block, with a copy of it that is yours, and what it returns `true` for it has drawn.
So a fenced block ```` ```chart ```` becomes your chart, and any other block can look as you like.

```blood
sui.markdown_with(mut v, e, "doc", s.doc, { move x => .Text(x) }, sui.MarkdownSpec {}) { mut v, move block =>
    if block.kind is .Code { info, .. } { if info == "weight" { weight_chart(mut v, s); return true } }
    false
}
```

```blood
pub fn markdown_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, d: markdown.Document, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec, own: |mut ui.View<Msg>, move markdown.Block| -> bool)
```

## Mention

### Mention

Someone, or something, that can be named in words. `detail` stands under the name in the list, with `picture` or
`symbol` before it.

```blood
pub struct Mention { pub name: str, pub detail: str = "", pub symbol: str = "", pub picture: str = "" }
```

### sui.mentioned

Which of `names` the words name, as places in `names`, each once, in the order the words first name them. A name
counts after `sign` where the sign starts a word, so not in an email address, written as it is in the list, and not
run on into more letters. Where two names fit, the longer one is meant.

```blood
let who = sui.mentioned(s.note, names)
```

```blood
pub fn mentioned(words: str, names: Vec<sui.Mention>, sign: str = "@") -> Vec<u64>
```

### MentionField

What `mention_field` writes and offers.

```blood
pub struct MentionField {
    pub words: str
    pub names: Vec<sui.Mention>
    /// Shown while there are no words.
    pub hint: str = ""
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 5
    /// What starts a name, such as "@" or "#".
    pub sign: str = "@"
    /// The tone of what is behind the field, when that is not the screen's own background: as `growing_field` takes it.
    pub behind: Option<sui.Tone> = .None
}
```

### sui.mention_field

A field that grows as `growing_field` does, where typing `sign` and some letters offers the names that fit in a list at
the caret. A tap, Return or Tab writes the chosen one and a space; Up and Down move through them and Escape closes the
list. The words stay plain text: read who they name with `mentioned`. `typed` gets the whole new text.

```blood
sui.mention_field(mut v, e, "note", sui.MentionField { words: s.note.clone(), names: s.names.clone(), hint: "Write a note" }) { move words => .Note(move words) }
```

```blood
pub fn mention_field<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, move what: MentionField, typed: |move str| -> Msg from {})
```

## Menu

### sui.menu

A menu at `from`. `checked` puts a checkmark on one choice, for `picker_menu`.
`.None` for `from` hides it, and while it is open it goes where the control at `from` goes. `send` gets the index, or
`.None` for a tap outside. A finger can also slide over the choices and let go on one, even the finger whose holding
opened the menu.

```blood
pub fn menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, actions: [Action], checked: Option<u64>, send: |Option<u64>| -> Msg)
```

### sui.menu_on

The same for a button that was held (`on_hold`), one smaller than the menu: the menu opens on the button, its top
just above it, as iOS does. `from` is what the button draws.

```blood
pub fn menu_on<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, actions: [Action], send: |Option<u64>| -> Msg)
```

### sui.button_menu

SwiftUI's `Menu`: the choices open at the button that was tapped, `from`. Keep it open after a choice to tick
several.

```blood
pub fn button_menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, actions: [Action], send: |Option<u64>| -> Msg)
```

### sui.menu_beside

The same next to `from`, for something held (`on_hold`) that should stay in sight.

```blood
pub fn menu_beside<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, actions: [Action], send: |Option<u64>| -> Msg)
```

### Picked

What a `command_menu` was closed with: the chosen command's own message, if one was chosen.

```blood
pub struct Picked<Msg> { msgs: Vec<Msg> }
```

### sui.Picked.run

Sends the chosen command's message.

```blood
.More(picked) => { s.more = .None; picked.run(mut cmds) }
```

```blood
pub fn Picked.run<Msg: std.Clone + std.Storable>(p: Picked<Msg>, mut cmds: ui.Cmds<Msg>)
```

### sui.command_menu

A menu of what the app can do, at `from`: the same `sui.Command`s the palette and `commands` take. A `group` heads its
part, and `keys` are shown: `commands` or the palette hears them, and the menu itself while it is open. `send` gets
what was picked, or nothing for a tap outside: close the menu and `run` it.

```blood
pub fn command_menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, commands: [Command<Msg>], send: |move Picked<Msg>| -> Msg)
```

## Metrics

### Shape

Corner radii and outlines, in points. 0 is a sharp corner.

```blood
pub struct Shape {
    pub card: f32 = 12.0
    /// Boxes and text fields inside a card.
    pub inner: f32 = 9.0
    pub control: f32 = 9.0
    /// Floating bars and the round buttons in them.
    pub bar: f32 = 16.0
    pub panel: f32 = 14.0
    /// A sheet, an alert and a dialog.
    pub sheet: f32 = 22.0
    /// Around cards, buttons and panels. 0 for none.
    pub outline: f32 = 1.0
    /// The icon of the chosen tab is filled, where it has a filled drawing.
    pub tab_fill: bool = false
    /// Between rows.
    pub line: f32 = 1.0
    /// Under cards.
    pub shadow_blur: f32 = 0.0
    pub shadow_dy: f32 = 0.0
    pub shadow: f32 = 0.0
    /// The band behind the middle of a wheel. As round as it is high at most.
    pub wheel: f32 = 9.0
    pub skeleton: f32 = 6.0
    /// Chips: below 0 is `control`.
    pub chip: f32 = 9.0
    /// The floating button: below 0 is `control`.
    pub fab: f32 = 16.0
    /// Menus: below 0 is `panel`.
    pub menu: f32 = 14.0
    /// Toasts: below 0 is half their height.
    pub toast: f32 = 12.0
    /// The box of a `check`. Below 0 it is a circle.
    pub check: f32 = 5.0
    // Below 0 these follow `control`, the knob running parallel to its track.
    /// The track of a switch and its knob.
    pub switch_track: f32 = 8.0
    pub switch_knob: f32 = 4.5
    /// The thumb of a slider.
    pub thumb: f32 = CAPSULE
    /// A badge. Below 0 it is round.
    pub badge: f32 = 6.0
}
```

### Mouse

What a mouse gets instead of a finger's values, at Rune's sizes: controls 24 to 32 points high, a switch of 24 by 16
and text of 13 points. What you set for a finger counts here too, unless you set the same value here:
`t.size.button = 36.0` counts everywhere, `t.mouse.size.button = 30.0` only for a mouse.

```blood
pub struct Mouse {
    pub size: Sizes = mouse_sizes()
    pub large_title: f32 = 20.0
    pub title1: f32 = 18.0
    pub title2: f32 = 16.0
    pub title3: f32 = 15.0
    pub headline: f32 = 13.0
    pub body: f32 = 13.0
    pub callout: f32 = 13.0
    pub subheadline: f32 = 13.0
    pub footnote: f32 = 12.0
    pub caption: f32 = 12.0
    pub caption2: f32 = 11.0
    pub section_size: f32 = 14.0
    /// How round corners are beside a finger's: a control is half as high for a mouse. It holds for every `Shape` but a
    /// `CAPSULE`, and for the two of a switch below.
    pub corner: f32 = 0.6
    /// `Shape.switch_track` and `switch_knob`, and `Space.row`.
    pub switch_track: f32 = 4.0
    pub switch_knob: f32 = 2.0
    pub row: f32 = 45.0
    /// The steps of `Space`: a mouse's page is denser.
    pub near: f32 = 6.0
    pub item: f32 = 8.0
    pub group: f32 = 12.0
    pub part: f32 = 20.0
    pub section: f32 = 24.0
    pub alone: f32 = 32.0
    pub pane_title: f32 = 18.5
}
```

### Sizes

The sizes inside components, in points at the default text size.

```blood
pub struct Sizes {
    /// The height of buttons of each `ControlSize`, the space left and right of their words, and the words.
    pub button_small: f32 = 32.0
    pub button: f32 = 40.0
    pub button_large: f32 = 48.0
    pub button_small_pad: f32 = 12.0
    pub button_pad: f32 = 16.0
    pub button_large_pad: f32 = 20.0
    pub button_small_text: f32 = 14.0
    pub button_text: f32 = 16.0
    pub button_large_text: f32 = 16.0
    /// Between a button's symbol and its words.
    pub button_symbol_gap: f32 = 6.0
    pub icon_button: f32 = 44.0
    pub icon_button_symbol: f32 = 20.0
    /// A toggle: its track, its knob, and how much the knob grows when it turns to a lens.
    pub switch_w: f32 = 42.0
    pub switch_h: f32 = 28.0
    pub switch_knob_w: f32 = 21.0
    pub switch_knob_h: f32 = 21.0
    pub slider_h: f32 = 44.0
    pub slider_track: f32 = 6.0
    pub thumb_w: f32 = 24.0
    pub thumb_h: f32 = 24.0
    pub stepper_w: f32 = 96.0
    pub stepper_h: f32 = 36.0
    pub segmented_h: f32 = 44.0
    pub segmented_text: f32 = 15.0
    pub field_h: f32 = 48.0
    /// From the side of a field that stands alone to its words, and to a search field's symbol.
    pub field_pad: f32 = 14.0
    pub search_h: f32 = 44.0
    pub progress_h: f32 = 14.0
    pub activity: f32 = 20.0
    pub gauge: f32 = 58.0
    /// The figures of a reading, and how large its unit is beside them.
    pub reading: f32 = 40.0
    pub reading_unit: f32 = 0.42
    /// The value over a chart.
    pub chart_reading: f32 = 28.0
    pub check: f32 = 20.0
    pub swatch: f32 = 44.0
    pub chip_h: f32 = 34.0
    pub chip_text: f32 = 15.0
    pub chip_pad: f32 = 12.0
    pub star: f32 = 19.0
    /// What a finger can touch of one star of a `rating`.
    pub star_hit: f32 = 44.0
    pub wheel_h: f32 = 216.0
    /// The band in the middle of a wheel, and how far its numbers are apart.
    pub wheel_line: f32 = 32.0
    pub badge: f32 = 20.0
    pub badge_text: f32 = 13.0
    pub nav_bar: f32 = 54.0
    /// The tab bar: how high it is, how far it stands in from the sides of the screen, how far it floats over the bottom
    /// at least, and how far it is from what stands beside it.
    pub tab_h: f32 = 56.0
    pub tab_side: f32 = 16.0
    pub tab_bottom: f32 = 12.0
    pub tab_gap: f32 = 8.0
    pub tab_icon: f32 = 22.0
    pub tab_text: f32 = 14.0
    /// Round the plate of the chosen tab, beside what is on that plate, and between a tab's icon and its name.
    pub tab_air: f32 = 5.0
    pub tab_pad: f32 = 12.0
    pub tab_label_gap: f32 = 6.0
    /// The widest a sheet gets in a large window, and the little bar at its top.
    pub sheet_max: f32 = 560.0
    pub grabber_w: f32 = 36.0
    pub grabber_h: f32 = 4.0
    /// From the top of a sheet to it.
    pub grabber_top: f32 = 7.0
    pub sheet_bar: f32 = 52.0
    /// How far what scrolls in a sheet fades out under its bar, and over its foot.
    pub sheet_fade: f32 = 10.0
    /// How far under the safe area a large sheet on a phone stops.
    pub sheet_top: f32 = 10.0
    /// Between a sheet's bar and its body.
    pub sheet_inset: f32 = 8.0
    /// How large the page is drawn behind a sheet pulled all the way up.
    pub sheet_behind: f32 = 0.93
    pub alert_w: f32 = 312.0
    /// The command palette in a wide window: how wide and at most how high its list is, how far under the top it
    /// stands, and a row of it, on any screen.
    pub palette_w: f32 = 560.0
    pub palette_h: f32 = 400.0
    pub palette_top: f32 = 80.0
    pub palette_row: f32 = 48.0
    /// A table: its head, a row, and the room left and right of what a cell holds.
    pub table_head: f32 = 44.0
    pub table_row: f32 = 46.0
    pub table_pad: f32 = 12.0
    /// A menu: the least it is wide, its lines, the air round them, and in a line its icon and the space beside things.
    pub menu_w: f32 = 208.0
    pub menu_row: f32 = 46.0
    pub menu_air: f32 = 6.0
    /// What a dividing line takes between two groups of a menu.
    pub menu_rule: f32 = 9.0
    /// The symbol of a screen with nothing to show.
    pub empty_symbol: f32 = 24.0
    pub menu_icon: f32 = 22.0
    pub menu_pad: f32 = 12.0
    /// The words over a group of choices.
    pub menu_head: f32 = 30.0
    /// A place in a sidebar.
    pub place_row: f32 = 44.0
    pub toast_h: f32 = 48.0
    // 0 leaves each of these out.
    /// The space left and right of the words of a plain button.
    pub plain_pad: f32 = 8.0
    /// The day of a `date_picker`, and its number (0 is `Type.title3`).
    pub day: f32 = 40.0
    pub day_text: f32 = 15.0
    /// How far a sheet at half height stands in from the sides of the screen.
    pub sheet_side: f32 = 8.0
    /// The grip of a row that can be moved: how many lines, how wide, how thick and how far apart.
    pub handle_lines: u64 = 3
    pub handle_w: f32 = 22.0
    pub handle_line: f32 = 1.5
    pub handle_gap: f32 = 3.5
    /// The floating button and its icon.
    pub fab: f32 = 56.0
    pub fab_symbol: f32 = 22.0
    /// The symbol of a button in the bar of a page.
    pub bar_symbol: f32 = 18.0
    /// A `card_grid`: the narrowest a column gets before there is one less (two at least), the space between cards, and
    /// the length and thickness of the marks at the corners of a card being arranged.
    pub card_min: f32 = 160.0
    pub card_gap: f32 = 12.0
    pub card_mark: f32 = 8.0
    pub card_mark_w: f32 = 1.5
    /// What a finger can touch of a button, chip or group of segments that shows smaller than this: the space around
    /// it is its own as well. 0 keeps it to what shows.
    pub touch: f32 = 44.0
}
```

## Motion

### sui.glide

A number on its way to `target`. It begins at `start` when the component appears, where `v.spring` would begin at
the end.

```blood
pub fn glide<Msg>(mut v: ui.View<Msg>, name: str, start: f32, target: f32, token: ui.motion.Token) -> f32
```

### sui.unfold

What opens out from under what stands above it: as high as the part of its way it is on and cut off meanwhile, so
that what follows moves with it, and not there at all while it is shut. Turned around midway it goes back from where
it is. `disclosure_group`, `accordion` and `folding` are made of it.

```blood
sui.unfold(mut v, e, "reply", s.replying) { mut v =>
    sui.button(mut v, e, "send", "Send", sui.ButtonSpec {}, .Send)
}
```

```blood
pub fn unfold<Msg>(mut v: ui.View<Msg>, e: Env, key: str, open: bool, body: |mut ui.View<Msg>| -> ())
```

## Navigation

### sui.navigation_link

A row that leads to another screen. Leave `symbol` or `detail` empty to hide it.

```blood
pub fn navigation_link<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, detail: str, move msg: Msg)
```

### sui.disclosure_group

A row that opens to show more rows. Made of a `tap_cell` and `unfold`.

```blood
pub fn disclosure_group<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, open: bool, move msg: Msg, body: |mut ui.View<Msg>| -> ())
```

### Path

The screens pushed on a `navigation_stack`, newest last. `T` is whatever tells your screens apart. A popped one
stays in `left`, so that it can still be drawn while it slides away.

```blood
pub struct Path<T> { pub items: Vec<T> = [], pub left: Vec<T> = [] }
```

### sui.Path.push

```blood
pub fn Path.push<T>(mut p: Path<T>, move screen: T)
```

### sui.Path.pop

```blood
pub fn Path.pop<T>(mut p: Path<T>)
```

### sui.Path.clear

Back to the first screen.

```blood
pub fn Path.clear<T>(mut p: Path<T>)
```

### sui.Path.at

The screen `level` pushes deep, or the one that just left. Your `screen` closure asks this for what to draw.

```blood
pub fn Path.at<T: std.Clone>(p: Path<T>, level: u64) -> Option<T>
```

### sui.Path.len

```blood
pub fn Path.len<T>(p: Path<T>) -> u64
```

### sui.navigation_stack

`NavigationStack`: a new screen slides in from the right over the last one, and a finger from the left edge pulls
it back out. `root` draws the first screen and `screen` the one that `path.at` gives for a level, each with its own
`navigation`. Answer `back` with `path.pop()`.

```blood
pub fn navigation_stack<Msg, T: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, path: Path<T>, move back: Msg, root: |mut ui.View<Msg>| -> (), screen: |mut ui.View<Msg>, u64| -> ())
```

## Now

### Now

What is under way. Plain words and numbers, so that the same value can fill a Live Activity.

```blood
pub struct Now {
    /// The small line over the title: "Rest".
    pub label: str = ""
    pub title: str = ""
    /// What stands at the end: "80 kg", "Ready".
    pub figure: str = ""
    /// A clock under the figure that counts by itself: `.Some(.Up(started))` or `.Some(.Down(ends))`.
    pub clock: Option<ui.Ticking> = .None
    /// Steps in all and steps done, drawn as strokes. No strokes while `parts` is 0.
    pub parts: u64 = 0
    pub done: u64 = 0
}
```

### sui.now_bar

Draws `body` and, while `now` is some, the bar over its foot. It springs up, leaves the way it came, and is out of
the way while the keyboard is up. A tap on it sends `open`. Give the pages in `body` the `Env` it hands you: they keep clear of the
bar by it. In a `tab_view`, start from `e.above_tabs()`:

```blood
sui.tab_view(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }) { mut v =>
    let now: Option<sui.Now> = if s.resting { .Some(sui.Now { label: "Rest", title: s.exercise.clone(), clock: .Some(.Down(s.ends)), parts: s.sets, done: s.done }) } else { .None }
    sui.now_bar(mut v, e.above_tabs(), "now", now, .Open) { mut v, move e => s.page(mut v, e) }
}
```

```blood
pub fn now_bar<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move now: Option<Now>, move open: Msg, body: |mut ui.View<Msg>, move Env| -> ())
```

### sui.now_bar_with

`now_bar` with a menu that opens when the bar is held: "Skip rest", "Cancel the order".

```blood
pub fn now_bar_with<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move now: Option<Now>, move open: Msg, move hold: Vec<RowAction<Msg>>, body: |mut ui.View<Msg>, move Env| -> ())
```

### sui.progress_parts

Progress in steps that can be counted: `value` from 0 to 1 across `parts` strokes, a part of one filled in part.
Leave `words` empty for the strokes alone.

```blood
sui.progress_parts(mut v, e, "steps", "Setting up", 4.0 / 9.0, 9)
```

```blood
pub fn progress_parts<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32, parts: u64)
```

## Numbers

### DateStyle

What a date is written with, shown for 24 December 2026, a Thursday, as an American writes it.

```blood
pub enum DateStyle {
    /// 12/24/2026
    Short
    /// Dec 24, 2026
    Medium
    /// Thursday, December 24, 2026
    Long
    /// Dec 24
    DayMonth
    /// December 2026
    Month
    /// Thu 24
    WeekdayDay
}
```

### sui.Env.whole

A whole number: 9,300, or 9.300, 9 300 or 12,34,567 where that is how it is written.

```blood
sui.label(mut v, e, "steps", "${e.whole(s.steps)} steps")
```

```blood
pub fn Env.whole(e: Env, x: f64) -> str
```

### sui.Env.decimal

Exactly `places` digits after the decimal point.

```blood
pub fn Env.decimal(e: Env, x: f64, places: u64) -> str
```

### sui.Env.percent

`share` of a whole, so 0.25 is 25%.

```blood
pub fn Env.percent(e: Env, share: f64) -> str
```

### sui.Env.short

Short, for where there is little room: 950, 1.2K, 12.5K, 125K, 3.4M. Say `whole` to a screen reader.

```blood
pub fn Env.short(e: Env, x: f64) -> str
```

### sui.Env.amount

A number with its unit, which is a word of the app's: "82.5 kg". At most `places` digits after the point, and no
zeros at their end. The unit does not break away from its number.

```blood
pub fn Env.amount(e: Env, x: f64, places: u64, unit: str) -> str
```

### sui.Env.parse_decimal

What a person typed into a field for numbers. The last of "." and "," is the decimal point when both are there, and
one alone is too, unless it is the sign the owner groups with and three digits follow it: "1.234" is 1234 in
Germany. Spaces are passed over. `.None` for what is not a number.

```blood
pub fn Env.parse_decimal(e: Env, text: str) -> Option<f64>
```

### sui.Env.date

The day `d` in the order and with the signs of the owner.

```blood
pub fn Env.date(e: Env, d: std.time.Date, style: sui.DateStyle) -> str
```

### sui.Env.day

"Today", "Yesterday" or "Tomorrow" where `d` is one of those here and now, and the date otherwise.

```blood
pub fn Env.day(e: Env, d: std.time.Date, style: sui.DateStyle) -> str
```

### sui.Env.today

The day it is where the phone is, as of the last event. In `on`, it is `e.date_of(cmds.now())`.

```blood
pub fn Env.today(e: Env) -> std.time.Date
```

### sui.Env.date_of

The day of a moment, where the phone is. `moment` is seconds since 1970, as `Cmds.now` gives them.

```blood
pub fn Env.date_of(e: Env, moment: f64) -> std.time.Date
```

### sui.Env.clock

The time of day of a moment, as the phone's clock shows it: "14:05" or "2:05 PM".

```blood
pub fn Env.clock(e: Env, moment: f64) -> str
```

### sui.Env.first_weekday

0 Sunday to 6 Saturday: the day a week begins with for the owner.

```blood
pub fn Env.first_weekday(e: Env) -> u64
```

### sui.Env.month_name

The name of month `m`, 1 to 12.

```blood
pub fn Env.month_name(e: Env, m: u64, short: bool) -> str
```

### sui.Env.weekday_name

The name of weekday `d`, 0 Sunday to 6 Saturday.

```blood
pub fn Env.weekday_name(e: Env, d: u64, short: bool) -> str
```

## Pages

### CrumbTap

What a press on a `breadcrumb` did. Hand it to `Breadcrumb.follow`.

```blood
pub enum CrumbTap { To(u64), More, Close }
```

### Breadcrumb

Whether a `breadcrumb`'s "…" menu is out, and where. Keep one in your state for each.

```blood
pub struct Breadcrumb { pub menu: Option<ui.Rect> = .None }
```

### sui.Breadcrumb.follow

Opens and closes the menu. The step to go to, when one was chosen. `pressed` is `sui.System.pressed`.

```blood
pub fn Breadcrumb.follow(mut s: Breadcrumb, tap: CrumbTap, pressed: ui.Rect) -> Option<u64>
```

### sui.breadcrumb

The way down to where you are: a name for each place, each a button back to it, the last one where you are now.
Where they do not all fit, as many from the end as do, and "…" opens a menu of the others. Where not even two fit,
one button goes up a step and the name of this place stands beside it.

```blood
sui.breadcrumb(mut v, e, "path", ["Library", "Recipes", "Soups"], s.path, { move t => .Path(t) })
// and in `on`:  .Path(t) => if s.path.follow(t, s.system.pressed) is .Some(i) { s.up_to(i) }
```

```blood
pub fn breadcrumb<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, names: [str], state: Breadcrumb, send: |move CrumbTap| -> Msg)
```

### sui.pagination

Which of `pages` you are on, from 0, with a way to the others: their numbers where there is room, and where there is
not, "Page 3 of 20" between two arrows.

```blood
sui.pagination(mut v, e, "pages", s.page, 20, { i => .Page(i) })
```

```blood
pub fn pagination<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, page: u64, pages: u64, send: |u64| -> Msg)
```

## Palette

### Command

One thing the app can do, or one thing in it that can be found. Say what the app can do once, as a list of these:
`commands` binds their keys, and `palette` shows them too.

```blood
pub struct Command<Msg> {
    /// "Move to…"
    pub words: str
    /// What choosing it sends.
    pub send: Msg
    pub symbol: str = ""
    /// "cmd+shift+m": pressed anywhere in the app, and shown at the end of its row.
    pub keys: str = ""
    /// The heading it stands under, such as "Actions".
    pub group: str = ""
    /// A second line.
    pub detail: str = ""
    pub disabled: bool = false
}
```

### PalettePage

A further list in the palette, such as the projects to move to.

```blood
pub struct PalettePage<Msg> { pub title: str, pub hint: str, pub commands: Vec<Command<Msg>> }
```

### Palette

What a palette is showing. Keep one in your app and hand it every `PaletteTap`.

```blood
pub struct Palette<Msg> {
    pub open: bool = false
    /// The words in the field. An app that fetches what to find reads them here.
    pub typed: str = ""
    /// What is searched besides the commands: notes, files, people. Set it when they change.
    pub things: Vec<Command<Msg>> = []
    /// Something is being fetched: the line under the field runs.
    pub busy: bool = false
    at: u64 = 0
    pages: Vec<PalettePage<Msg>> = []
    /// Goes up with every opening and page, so that the field is new and takes the keyboard.
    asked: u64 = 0
    /// Between a choice and the end of what it set off, so that `into` adds to the pages.
    chain: bool = false
}
```

### PaletteTap

What happened in a palette. Give it to `Palette.follow`.

```blood
pub enum PaletteTap<Msg> {
    Open
    Close
    Typed(str)
    /// The arrows or the mouse went to a row.
    At(u64)
    /// Backspace in an empty field of a further list.
    Back
    /// The chosen command's own message, and what comes after it.
    Choose(Vec<Msg>)
    Settled
}
```

### sui.Palette.follow

Opens, closes and searches the palette, and sends the chosen command's message.

```blood
.Palette(t) => s.palette.follow(t, mut cmds)
```

```blood
pub fn Palette.follow<Msg: std.Clone + std.Storable>(mut p: Palette<Msg>, t: PaletteTap<Msg>, mut cmds: ui.Cmds<Msg>)
```

### sui.Palette.into

Shows a further list in the palette and opens it if it is not: the projects to move to, after "Move to…" was
chosen. Backspace in the empty field goes back.

```blood
.PickProject => s.palette.into("Move to", "Which project?", s.projects())
```

```blood
pub fn Palette.into<Msg>(mut p: Palette<Msg>, title: str, hint: str, move list: Vec<Command<Msg>>)
```

### sui.commands

Binds the keys of every command that has some, wherever the keyboard is in the app, and lists the commands in the
menu bar of a Mac or an iPad, a menu for each group. An alert or sheet over the page holds them back. `palette` does
this itself: call it in an app that wants the keys and the menu bar and no palette.

```blood
sui.commands(mut v, s.commands())
```

```blood
pub fn commands<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, list: [Command<Msg>])
```

### sui.palette

The command palette. Declare it once in `draw`, anywhere: it lies over everything while `state.open`, and cmd+k
(Ctrl+K off Apple's devices) opens it. Every command's keys are bound, open or not. Type to search, the arrows and
Return choose, Escape or a tap outside closes. A header button can open it: `.Open`.

```blood
sui.palette(mut v, e, "palette", s.palette, s.commands(), { move t => .Palette(t) })
```

```blood
pub fn palette<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, state: Palette<Msg>, list: [Command<Msg>], send: |move PaletteTap<Msg>| -> Msg)
```

## Panes

### Panes

How wide, or how tall, a person left the first pane. Keep one in your state, `editor: sui.Panes = sui.Panes {}`, and pass what
it sends to `follow`. Save `size` to bring it back another day.

```blood
pub struct Panes {
    /// The first pane in points; 0 is as the spec has it.
    pub size: f32 = 0.0
    /// Presses on the divider, to tell a second one from a first.
    pressed: u64 = 0
}
```

### PaneTap

```blood
pub enum PaneTap {
    /// The first pane was made this wide; 0 puts it back.
    Size(f32)
    Press(u64)
}
```

### sui.Panes.follow

```blood
pub fn Panes.follow(mut p: Panes, tap: PaneTap)
```

### PanesSpec

```blood
pub struct PanesSpec {
    /// How wide the first pane starts.
    pub start: f32 = 280.0
    /// The least width of the first pane, and of the second. With less room than both need, one lies over the other.
    pub min: f32 = 200.0
    pub other: f32 = 280.0
    /// How far an arrow key moves the divider.
    pub step: f32 = 24.0
    /// The second pane stands below the first. `start`, `min` and `other` are then heights.
    pub below: bool = false
}
```

### sui.panes

`first` and `second` in the room there is, as tall as what holds them. A drag of the divider resizes them, the
arrow keys do with the keyboard on it, and a double click puts it back. Where the room is narrower than
`min + other` they stand one over the other, each half as high, and so they do where `below` has too little height.

```blood
sui.panes(mut v, e, "editor", sui.PanesSpec { start: 240.0 }, s.editor, t => .Editor(t), { mut v, e =>
    sui.text(mut v, e, "files", "Files", .Body)
}, { mut v, e =>
    sui.text(mut v, e, "text", "Text", .Body)
})
// In on():  .Editor(t) => s.editor.follow(t)
```

```blood
pub fn panes<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: PanesSpec, state: Panes, send: |PaneTap| -> Msg, first: |mut ui.View<Msg>, Env| -> (), second: |mut ui.View<Msg>, Env| -> ())
```

## Parts

### Component

For `Theme.only` and `Env.tuned`, which change the look of one kind of component.

```blood
pub enum Component {
    Button, IconButton, Toggle, Check, Slider, Stepper, Segmented, Picker, Swatches, Field, Search, Progress, Activity, Gauge
    Date, Wheel, Chart, Chip, Rating, Skeleton, Badge, Toast, Popover, Menu, Dialog, Alert, Sheet, NavBar, TabBar
    Link, Disclosure, Picture, Text
}
```

### PartKind

The parts of components that you can draw yourself. `sui.part_of(p)` says which one `App.paint` is asked for.

```blood
pub enum PartKind {
    Button, IconButton, ToggleTrack, ToggleKnob, SliderTrack, SliderFill, SliderThumb, Segment, TabHighlight, Groove
    ProgressTrack, ProgressFill, Grabber, Sheet, Panel, Toast, TabBar, Chip, Badge, Field
}
```

### sui.part_of

Which part of a component `App.paint` is asked for.

```blood
pub fn part_of(p: ui.Painted) -> PartKind
```

### sui.over

Painter `n` draws on top of the part and keeps what the theme draws: a ripple over a button.

```blood
pub fn over(n: u32) -> u32
```

### Parts

Which painter draws each part: a number of your own, from 1, that `App.paint` is called with. 0 draws the part as the
theme says. A painter draws all of the part's background, unless the number is wrapped in `sui.over`.

```blood
const SQUARE: u32 = 1
sui.Theme { parts: sui.Parts { toggle_knob: SQUARE } }

impl ui.App<Msg> for App {
    fn paint(_s: Self, mut g: ui.canvas.Ctx, p: ui.Painted) -> bool {
        if p.painter != SQUARE { return false }
        g.capsule(ui.canvas.Pt.new(p.h * 0.5, p.h * 0.5), ui.canvas.Pt.new(p.w - p.h * 0.5, p.h * 0.5), p.h, p.fill)
        true
    }
    ...
}
```

```blood
pub struct Parts {
    /// The body of a `button`, and of an `icon_button`. `p.index` is the `ButtonStyle`, in the order they are declared.
    pub button: u32 = 0u32
    pub icon_button: u32 = 0u32
    pub toggle_track: u32 = 0u32
    pub toggle_knob: u32 = 0u32
    pub slider_track: u32 = 0u32
    pub slider_fill: u32 = 0u32
    pub slider_thumb: u32 = 0u32
    /// The plate under the chosen segment, and under the chosen tab.
    pub segment: u32 = 0u32
    pub tab_highlight: u32 = 0u32
    /// The groove of a segmented picker and a stepper.
    pub groove: u32 = 0u32
    pub progress_track: u32 = 0u32
    pub progress_fill: u32 = 0u32
    /// The little bar at the top of a sheet, and the sheet itself.
    pub grabber: u32 = 0u32
    pub sheet: u32 = 0u32
    /// Alerts, dialogs, menus and popovers.
    pub panel: u32 = 0u32
    pub toast: u32 = 0u32
    pub tab_bar: u32 = 0u32
    pub chip: u32 = 0u32
    pub badge: u32 = 0u32
    pub field: u32 = 0u32
}
```

### sui.fill_rect

A filled rectangle with round corners, for a painter.

```blood
pub fn fill_rect(mut g: ui.canvas.Ctx, r: ui.Rect, radius: f32, ink: ui.Color)
```

### sui.stroke_rect

The outline of the same, `width` points wide, inside `r`.

```blood
pub fn stroke_rect(mut g: ui.canvas.Ctx, r: ui.Rect, radius: f32, width: f32, ink: ui.Color)
```

## Picture

### PictureSpec

`PictureSpec {}` fills its box with the theme's inner corners.

```blood
pub struct PictureSpec {
    pub fit: ui.Fit = .Fill
    /// `.None` is the theme's `Shape.inner`.
    pub radius: Option<f32> = .None
    /// Draws a photo icon until the picture is there. Turn it off for pictures you can see through.
    pub placeholder: bool = true
}
```

### sui.picture

A picture `w` by `h` points large: a web address, a path from `photos` or `files`, or `asset:name.png` for a
file in the app's `assets` folder. `words` is what VoiceOver says; leave it empty for decoration.

```blood
pub fn picture<Msg>(mut v: ui.View<Msg>, e: Env, key: str, source: str, words: str, w: f32, h: f32, spec: PictureSpec)
```

### sui.avatar

A round picture, or the first letters of `name` when `source` is empty or still loading.

```blood
pub fn avatar<Msg>(mut v: ui.View<Msg>, e: Env, key: str, source: str, name: str, size: f32)
```

### Member

One person of an `avatar_group`.

```blood
pub struct Member {
    pub name: str
    /// A picture's source, as `picture` takes it. Without one, or while it loads, the first letters show.
    pub picture: str = ""
}
```

### sui.avatar_group

People as round pictures that lie on each other, `most` of them and then how many more there are. A screen reader
reads their names as one sentence.

```blood
sui.avatar_group(mut v, e, "team", [sui.Member { name: "Ann Lee" }, sui.Member { name: "Bo Cruz" }])
```

```blood
pub fn avatar_group<Msg>(mut v: ui.View<Msg>, e: Env, key: str, people: [Member], size: f32 = 32.0, most: u64 = 4)
```

## Pie

### Part

One part of a whole.

```blood
pub struct Part {
    pub words: str
    /// What it holds. Nothing below 0 is a part of a whole.
    pub value: f32
    /// Parts of one ink are told apart by their shade.
    pub ink: Ink = .Primary
}
```

### Pie

```blood
pub struct Pie {
    /// What it is, for a screen reader.
    pub words: str = ""
    pub parts: Vec<sui.Part> = []
    /// How wide the hole is, as a share of the whole: 0 is a pie.
    pub hole: f32 = 0.64
    /// How wide and high the round is. It is no wider than there is room for.
    pub size: f32 = 200.0
    /// Written in the hole, such as "73 GB", in place of the parts' sum. A part being read is written over it.
    pub middle: str = ""
    /// A part to read as if a finger were on it.
    pub mark: Option<u64> = .None
}
```

### sui.pie

A donut of parts, or a pie with a `hole` of 0.

```blood
sui.pie(mut v, e, "macros", sui.Pie { parts: [sui.Part { words: "Protein", value: 140.0 }, sui.Part { words: "Fat", value: 70.0 }] })
```

```blood
pub fn pie<Msg>(mut v: ui.View<Msg>, e: Env, key: str, p: sui.Pie)
```

## Presentation

### Action

One choice in an alert, dialog or menu. The rest shows in menus only: `symbol`; `divider`, a line above it;
`header`, the small title of a part of the menu that starts with this choice; and `tick`, which makes it a
`Toggle`, ticked when `.Some(true)`; and `keys`, its shortcut, "cmd+d". A menu that has one does that choice when
the keys are pressed, open or not, for as long as it is declared. A `disabled` one is grey and does nothing.

```blood
pub struct Action { pub words: str, pub role: Role = .Normal, pub symbol: str = "", pub divider: bool = false, pub header: str = "", pub tick: Option<bool> = .None, pub keys: str = "", pub disabled: bool = false }
```

### sui.alert

A question in the middle of the screen. Two actions sit side by side when their words fit, Cancel on the left; more
are stacked, and a stack ends with Cancel. `send` gets the index.
Keep drawing it with `open: false`, so that it can leave.

```blood
pub fn alert<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, title: str, message: str, actions: [Action], send: |u64| -> Msg)
```

### sui.prompt

An alert with a line to write in, such as a name for what is being kept: SwiftUI's `TextField` in an `.alert`.
`write` gets the whole new text on every change.

```blood
pub fn prompt<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, title: str, message: str, hint: str, value: str, actions: [Action], write: |move str| -> Msg, send: |u64| -> Msg)
```

### sui.prompt_field

`prompt` with its line set up as a `field` is, such as with a number keyboard.

```blood
pub fn prompt_field<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, title: str, message: str, o: FieldOptions, value: str, actions: [Action], write: |move str| -> Msg, send: |u64| -> Msg)
```

### sui.confirmation_dialog

Choices in a dialog in the middle of the screen. `from` is usually the `System.pressed` you saved when it opened, and
`.None` hides it. `send` gets the index, or `.None` for a tap outside.

```blood
pub fn confirmation_dialog<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, from: Option<ui.Rect>, title: str, actions: [Action], send: |Option<u64>| -> Msg)
```

## Pulse

### Pulse

How a pulse line looks. Lengths in points.

```blood
pub struct Pulse {
    /// From stroke to stroke at most, and how wide one is.
    pub pitch: f32 = 6.0
    pub width: f32 = 2.0
    /// How high a stroke is far from the value, and how high the ones beside it are.
    pub rest: f32 = 8.0
    pub crest: f32 = 14.0
    /// How many strokes to each side the rise takes.
    pub reach: f32 = 3.0
    /// How high the needle at the value is. 0 draws none.
    pub needle: f32 = 0.0
}
```

## Radar

### Series

One thing measured on every axis.

```blood
pub struct Series {
    pub name: str = ""
    /// A value for each axis. Nothing is below the middle.
    pub values: Vec<f32> = []
    /// Series of one ink are told apart by their shade.
    pub ink: Ink = .Primary
}
```

### Radar

```blood
pub struct Radar {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// What each axis is called, clockwise from the top. 24 of them at most are drawn.
    pub axes: Vec<str> = []
    pub series: Vec<sui.Series> = []
    /// The value at the outer ring. 0 takes the largest there is.
    pub top: f32 = 0.0
    /// How high the whole may be, names and all.
    pub size: f32 = 260.0
    /// An axis to read as if a finger were on it.
    pub mark: Option<u64> = .None
}
```

### sui.radar

A shape for each series over axes from the middle.

```blood
sui.radar(mut v, e, "skills", sui.Radar { axes: ["Speed", "Range", "Comfort"], series: [sui.Series { name: "Now", values: [7.0, 4.0, 9.0] }] })
```

```blood
pub fn radar<Msg>(mut v: ui.View<Msg>, e: Env, key: str, r: sui.Radar)
```

## Range

### Range

The values a `slider` can take. `step: 0.0` is continuous.

```blood
pub struct Range { pub min: f32 = 0.0, pub max: f32 = 1.0, pub step: f32 = 0.0 }
```

## Reading

### ReadingSpec

How a reading is written beside its number.

```blood
pub struct ReadingSpec {
    pub unit: str = ""
    /// What a screen reader says before the number: "Eaten today".
    pub words: str = ""
    /// Points at the normal text size. 0 is `Sizes.reading`.
    pub size: f32 = 0.0
    pub ink: Ink = .Primary
}
```

### sui.reading

```blood
sui.reading(mut v, e, "kcal", "1,840", sui.ReadingSpec { unit: "kcal", words: "Eaten today" })
```

`shown` is the number as you write it, separators and all: "1,840", "12:05", "-3.5". A screen reader says the words,
the number and the unit as one.

```blood
pub fn reading<Msg>(mut v: ui.View<Msg>, around: Env, key: str, shown: str, spec: ReadingSpec)
```

## Rich

### Run

A stretch of words drawn one way. `face` is `ui.FACE_REGULAR` to `ui.FACE_BOLD`, `ui.FACE_ITALIC` added to one of
them, or `ui.FACE_MONO`. A "\n" in the words starts a new line.

```blood
pub struct Run { pub words: str, pub color: ui.Color, pub face: u8 = ui.FACE_REGULAR, pub underline: bool = false, pub struck: bool = false }
```

### sui.rich

Wraps the runs as one paragraph `width` wide, in text `size` points high with `gap` more between its lines. A
screen reader reads it as one text.

```blood
sui.rich(mut v, e, "reply", [sui.Run { words: "You have ", color: e.color(.Primary) }, sui.Run { words: "560 kcal", color: e.color(.Primary), face: ui.FACE_BOLD }, sui.Run { words: " left.", color: e.color(.Primary) }], 17.0, v.width() - 32.0, 3.0)
```

```blood
pub fn rich<Msg>(mut v: ui.View<Msg>, e: Env, key: str, runs: Vec<Run>, size: f32, width: f32, gap: f32)
```

## Row

### sui.row

A row with your own content. A row is 52 points high for one line of text.

```blood
pub fn row<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### sui.spacer

Takes the room that is left in a row, and so pushes what follows to the end.

```blood
pub fn spacer<Msg>(mut v: ui.View<Msg>)
```

### sui.section

SwiftUI's `Section`: a rounded card of rows with lines between them.

```blood
pub fn section<Msg>(mut v: ui.View<Msg>, e: Env, key: str, header: str, footer: str, body: |mut ui.View<Msg>| -> ())
```

### sui.form

SwiftUI's `Form`, and `List` in its inset grouped style: a scrolling page of sections.

```blood
pub fn form<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

## Setting

### SettingSpec

What a setting row has besides its name.

```blood
pub struct SettingSpec {
    pub symbol: str = ""
    /// A quieter line under the name.
    pub caption: str = ""
    /// A command under the name, in the monospaced face.
    pub command: str = ""
    /// The icon sits in the middle of the row rather than beside the name.
    pub icon_middle: bool = false
    /// Change it to shade the row for a moment and scroll it into view, as after a search. 0 does nothing.
    pub flash: u64 = 0
}
```

### sui.setting

A row for one setting, with `control` at its end.

```blood
sui.setting(mut v, e, "sound", "Sound effects", sui.SettingSpec { symbol: "speaker.wave.2" }) { mut v =>
    sui.toggle(mut v, e, "on", "Sound effects", s.sound, { on => .Sound(on) }, true)
}
```

```blood
pub fn setting<Msg>(mut v: ui.View<Msg>, around: Env, key: str, title: str, spec: SettingSpec, control: |mut ui.View<Msg>| -> ())
```

### sui.setting_block

A row of your own in a card of settings, with what `body` draws one under the other, divided from the rows around it
like theirs.

```blood
pub fn setting_block<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### sui.setting_link

A row that is one button, showing `value` with an arrow: into another screen, or, with `choose`, to a menu.

```blood
pub fn setting_link<Msg>(mut v: ui.View<Msg>, around: Env, key: str, title: str, spec: SettingSpec, value: str, choose: bool, move msg: Msg)
```

### sui.value_button

A value with its arrow, as a control of its own for the end of a `setting`: `choose` points it down, for a menu.

```blood
pub fn value_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: str, choose: bool, move msg: Msg)
```

### Flash

Where the shade of a found row stands.

```blood
pub enum Flash {
    Dark
    /// Shaded for the jump of this number.
    Lit(u64)
    /// That jump has been shown: it is not shaded again.
    Done(u64)
}
```

### sui.flash_step

`jump` is the row's `SettingSpec.flash`, and `since` the seconds gone by since it last changed.

```blood
pub fn flash_step(phase: Flash, jump: u64, since: f32) -> Flash
```

### sui.section_heading

A heading over a card, with what `actions` draws at its end.

```blood
sui.section_heading(mut v, e, "agent", "Control with an agent") { mut v =>
    sui.button(mut v, e, "install", "Install skill", sui.ButtonSpec { style: .Bordered, size: .Small }, .Install)
}
sui.section(mut v, e, "rows", "", "") { mut v => agent_rows(mut v, e) }
```

```blood
pub fn section_heading<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, actions: |mut ui.View<Msg>| -> ())
```

### sui.heading

A heading over a card with nothing at its end.

```blood
pub fn heading<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str)
```

### sui.folding

A heading that opens and closes what is under it: an arrow beside the words turns, and what follows moves with it.
Made of a button and `unfold`.

```blood
sui.folding(mut v, e, "dictation", "Dictation", s.dictation, .OpenDictation) { mut v =>
    sui.section(mut v, e, "rows", "", "") { mut v => dictation_rows(mut v, e) }
}
```

```blood
pub fn folding<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, open: bool, move msg: Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.find_field

The search field of a sidebar: compact, with the signs of `shortcut` at its end where there is a mouse, until
something is typed, and a button that clears it after. `asked` goes up each time the app's shortcut wants it to take the keyboard. Escape
clears it.

```blood
pub fn find_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, asked: u64, send: |move str| -> Msg, shortcut: str = "cmd+k")
```

### Find

Where a search of the settings stands. Keep one in your app, `find: sui.Find = sui.Find {}`.

```blood
pub struct Find {
    /// What is typed.
    pub words: str = ""
    /// The key of the row that was jumped to.
    pub row: str = ""
    /// Goes up with each jump, so that the row is shaded again.
    pub jumps: u64 = 0
}
```

### sui.Find.jump

Goes to the row `key`, which `spec_flash` then shades.

```blood
pub fn Find.jump(mut f: Find, key: str)
```

### sui.Find.flash

What to put in `SettingSpec.flash` for the row `key`.

```blood
pub fn Find.flash(f: Find, key: str) -> u64
```

### sui.found

Whether `words` are all in `text`, ignoring case.

```blood
pub fn found(text: str, words: str) -> bool
```

## Shadows

### Shadow

A shadow: how soft, how far down, and how dark. `blur` is what Figma and CSS call it, twice the radius of SwiftUI.

```blood
pub struct Shadow { pub blur: f32 = 0.0, pub dy: f32 = 0.0, pub alpha: f32 = 0.0 }
```

### Shadows

```blood
pub struct Shadows {
    /// Under the thumb of a slider.
    pub thumb: Shadow = Shadow { blur: 3.0, dy: 1.0, alpha: 0.16 }
    /// Under the plate of a segmented picker.
    pub plate: Shadow = Shadow { blur: 1.0, dy: 1.0, alpha: 0.2 }
    /// Under the tab bar and the floating button.
    pub float: Shadow = Shadow { blur: 28.0, dy: 8.0, alpha: 0.13 }
    /// Under bars, menus and sheets.
    pub panel: Shadow = Shadow { blur: 36.0, dy: 12.0, alpha: 0.16 }
    /// Under the small floating bars and round buttons. `.None` is `panel`'s.
    pub bar: Option<Shadow> = .Some(Shadow { blur: 4.0, dy: 1.0, alpha: 0.1 })
    /// Under bordered and prominent buttons: the lip of a key. Pressed, the button goes down onto it.
    pub button: Shadow = Shadow { blur: 1.0, dy: 1.5, alpha: 0.26 }
}
```

## Sheet

### Detent

`Both` opens at half height, and pulls up to all of it. `Fit` is as high as what is in it.

```blood
pub enum Detent { Medium, Large, Both, Fit }
```

### SheetBar

How a sheet looks and behaves. Its bar is the row of a page's header (see `sheet_bar`): the `title` and a smaller
`subtitle`, a cross at the end to leave by, and no words. Where something would be lost or saved, `cancel` is a
bordered button at the start and `done` a prominent one at the end, `disabled` until it can be used. `back` shows a
back button, which sends `.Dismiss`. Without a title or any of the three there is no bar.

A `stacked` sheet leaves the one under it in sight, and that one says `covered` while it does: it draws back at
its sides and is shaded, so the two read as a pile. `floats` is how tall what floats over the end of the body is,
for a `layered_sheet`: the body scrolls on under it, and far enough to clear it. A body that opens with a large title
of its own gives `collapses`, how far it scrolls until that has left: then the bar shows `title`. A `kept` sheet is
left only by its buttons: it has no cross, a tap outside does nothing, and a pull gives a little and lets go
(SwiftUI's `interactiveDismissDisabled`). A sheet that pushes pages names the one on show in `page`: each keeps its
own scrolling, so a page opens at its top and the one left is found as it was.

```blood
pub struct SheetBar { pub title: str = "", pub subtitle: str = "", pub cancel: str = "", pub done: str = "", pub back: bool = false, pub detent: Detent = .Medium, pub stacked: bool = false, pub floats: f32 = 0.0, pub disabled: bool = false, pub collapses: f32 = 0.0, pub kept: bool = false, pub covered: bool = false, pub hangs: f32 = 0.0, pub page: str = "" }
```

### SheetTap

`Dismiss` is Cancel, the cross, back, a tap outside or a pull down.

```blood
pub enum SheetTap { Dismiss, Done }
```

### sui.sheet

Comes up from the bottom, over the whole window, from wherever it is asked for (`View.present`). At half height and
as high as its content (`.Fit`) it is a card that floats; pulled up, it grows to the edges. In a wide window it is a
card in the middle. When `open` turns false it goes by itself.

```blood
pub fn sheet<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.footed_sheet

A `sheet` with `foot` held under the scrolling body: a `sheet_foot` with its one button, or a box of your own such
as a chat's. It has to be part of the sheet: a layer laid over a sheet hides the sheet from VoiceOver.

```blood
pub fn footed_sheet<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, body: |mut ui.View<Msg>| -> (), foot: |mut ui.View<Msg>| -> ())
```

### sui.sheet_with

A `footed_sheet` with parts of your own in its bar, as `navigation_with` has them in a page's: `leading` at the start
and `trailing` at the end. See `sheet_bar`.

```blood
sui.sheet_with(mut v, e, "summary", s.open, sui.SheetBar { title: "Upper A", subtitle: "Monday", detent: .Large }, { t => .Sheet(t) },
    { mut _v, move _e => () },
    { mut v, move e => sui.icon_button(mut v, e, "share", "Share", "square.and.arrow.up", .Share) },
    { mut v => summary(mut v) }, { mut _v => () })
```

```blood
pub fn sheet_with<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), body: |mut ui.View<Msg>| -> (), foot: |mut ui.View<Msg>| -> ())
```

### sui.layered_sheet

A `sheet_with` with `head` held over the scrolling body too, such as a search field with its own buttons, and `over`
laid on the end of the body, as `safeAreaInset` lays a bar that the list is seen to go on under. With nothing in
`bar` it has no row of its own: `head` is then all there is, and can draw a `sheet_bar`.

```blood
pub fn layered_sheet<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), head: |mut ui.View<Msg>| -> (), body: |mut ui.View<Msg>| -> (), foot: |mut ui.View<Msg>| -> (), over: |mut ui.View<Msg>| -> ())
```

### sui.sheet_foot_h

How tall the `foot` of the sheet `key` turned out, or `guess` before its first layout: for a page that has to know
what is left for it, such as a chat over a box that grows. Ask where the sheet is called.

```blood
pub fn sheet_foot_h<Msg>(mut v: ui.View<Msg>, key: str, guess: f32) -> f32
```

## Sheet bar

### sui.sheet_bar

The row at the top of a sheet: `back` or `cancel`, the title with its subtitle, and at the end `done`. A sheet with
none of the three has a cross there, unless it is `kept`. `sheet` and its kin draw this themselves; draw it in a
`head` of your own when the sheet's bar is part of one.

`leading` comes after `back` or `cancel` and `trailing` before what ends the row. Draw them with the `Env` they get:
in it an `icon_button` stands on a ground of its own, as in a page's header, and so do `bar_group` and `bar_chip`.
A title of your own, such as a running clock that opens a menu, goes in `leading`, with `title` left empty.

```blood
sui.sheet_bar(mut v, e, sui.SheetBar { title: "Ask" }, { t => .Sheet(t) }, { mut _v, move _e => () },
    { mut v, move e => sui.icon_button(mut v, e, "history", "Earlier chats", "clock.arrow.circlepath", .History) })
```

```blood
pub fn sheet_bar<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, bar: SheetBar, send: |SheetTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> ())
```

### sui.sheet_foot

The foot of a sheet, for the one thing to do: give the `foot` of a `footed_sheet` this, with a button as wide as
itself in it. It is held under what scrolls, which fades out above it, and above the keyboard when that is up.

```blood
sui.footed_sheet(mut v, e, "new", s.open, sui.SheetBar { title: "New bed" }, { t => .Sheet(t) }, { mut v => form(mut v, e) }, { mut v =>
    sui.sheet_foot(mut v, e) { mut v =>
        sui.button(mut v, e, "plant", "Plant it", sui.ButtonSpec { style: .Prominent, size: .Large, fill: true }, .Plant)
    }
})
```

```blood
pub fn sheet_foot<Msg>(mut v: ui.View<Msg>, e: Env, body: |mut ui.View<Msg>| -> ())
```

## Side scroll

### sui.side_scroll

`wide` is how wide what is in it is, `h` how high it is, and `w` how wide its place is (the window, when not
given). `body` declares what is in it, left to right. A flick glides on as a list's does, and it springs back from
past either end. Give several strips one `View.slide` as `moved`, and they move together. Give the colour under it
as `fade`, and an edge with more beyond it fades into that.

```blood
sui.side_scroll(mut v, e, "scopes", 560.0, 44.0) { mut v =>
    for i in 0..names.len() { sui.button(mut v, e, "chip$i", names[i], .Pick(i)) }
}
```

```blood
pub fn side_scroll<Msg>(mut v: ui.View<Msg>, e: Env, key: str, wide: f32, h: f32, body: |mut ui.View<Msg>| -> (), w: f32 = 0.0, gap: f32 = 8.0, lead: f32 = 0.0, moved: Option<ui.Slide> = .None, fade: Option<ui.Color> = .None)
```

## Sidebar

### SidebarItem

One place in a sidebar.

```blood
pub struct SidebarItem {
    pub words: str
    pub symbol: str = ""
    /// A count or a few words at the end.
    pub detail: str = ""
    /// Its keys, such as "cmd+1": they are shown at the end, and choose it.
    pub keys: str = ""
}
```

### Sidebar

Where a sidebar stands. Keep one in your app, `side: sui.Sidebar = sui.Sidebar {}`, and pass what it sends to `follow`.

```blood
pub struct Sidebar {
    pub chosen: u64 = 0
    /// Shown beside the page, in a wide window.
    pub open: bool = true
    /// Pulled out over the page, in a narrow one.
    pub out: bool = false
}
```

### SidebarTap

```blood
pub enum SidebarTap { Chosen(u64), Open(bool), Out(bool) }
```

### sui.Sidebar.follow

```blood
pub fn Sidebar.follow(mut s: Sidebar, t: SidebarTap)
```

### SidebarAct

What a hand or a key did to a sidebar.

```blood
pub enum SidebarAct {
    /// The header's button or cmd+B.
    Toggle
    /// Escape, or a press beside the drawer.
    Dismiss
    Choose(u64)
    /// A drag that pulls it out or puts it away has ended with `shown` of it on screen, from 0 to 1, moving `speed` of
    /// its width a second.
    Released { shown: f32, speed: f32, cancelled: bool }
    /// The drag on its edge has ended where it would be `width` wide.
    Sized { width: f32, cancelled: bool }
}
```

### sui.sidebar_step

What `act` asks of a sidebar that stands at `side`, or `.None` when nothing changes. `narrow` is a window with no room
beside the page, and `min` is the narrowest a drag on the edge leaves it.

```blood
pub fn sidebar_step(side: Sidebar, narrow: bool, min: f32, act: SidebarAct) -> Option<SidebarTap>
```

### SidebarPart

What a `sidebar_view` asks its body to draw.

```blood
pub enum SidebarPart {
    /// Above the places, such as a search field.
    Top
    /// Under them, when `footer` is on.
    Foot
    /// After the title in the page's header.
    Bar
    /// At the end of the page's header.
    Actions
    /// The page of the place with this number.
    Page(u64)
}
```

### SidebarSpec

```blood
pub struct SidebarSpec {
    /// How wide the sidebar starts, and how far a drag on its edge takes it. Drag it well past `min` to close it.
    pub width: f32 = 220.0
    pub min: f32 = 170.0
    pub max: f32 = 360.0
    /// A window narrower than this has no room beside the page: the sidebar is a drawer over it.
    pub narrow: f32 = 600.0
    /// The area the window's own buttons take at its top left, when the system draws them over the app. The sidebar
    /// starts under them, and with it closed the header starts after them. Left `.None`, a window that is used with a
    /// mouse and has something of the system's over its top, as a Mac's with its title bar hidden, has them.
    pub buttons: Option<ui.Size> = .None
    /// A button in the header shows and hides the sidebar even while it is there. Without it the button comes only when
    /// the sidebar is away.
    pub button: bool = false
    /// The picture of that button.
    pub button_symbol: str = "sidebar.left"
    pub footer: bool = false
}
```

### sui.sidebar_view

`body` draws each `SidebarPart`. `send` gets what a tap, a drag or a shortcut asks for.

```blood
sui.sidebar_view(mut v, e, "side", places(), s.side, sui.SidebarSpec {}, { t => .Sidebar(t) }) { mut v, part =>
    if part is .Page(i) { page(mut v, e, i) }
}
```

```blood
pub fn sidebar_view<Msg>(mut v: ui.View<Msg>, around: Env, key: str, items: Vec<SidebarItem>, side: Sidebar, spec: SidebarSpec, send: |SidebarTap| -> Msg, body: |mut ui.View<Msg>, move SidebarPart| -> ())
```

## Slider

### sui.slider

As wide as the space around it. `words` is what VoiceOver says. The needle stays under the finger, or catches up with
one that came down beside it, the strokes around it rise, and the line gives a little past its ends.

```blood
pub fn slider<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32, range: Range, send: |f32| -> Msg)
```

## Space

### Gap

A distance, named by what it separates. Closer means belongs together. `Env.space` gives its points.

```blood
pub enum Gap {
    None
    /// Two lines of one entry.
    Lines
    /// An icon from its words in a small control, a number from its note.
    Tight
    /// An icon from its words, controls side by side, a heading from what it heads.
    Near
    /// Entries in a card, and card from card.
    Item
    /// Groups in a card, and the inside of a card.
    Group
    /// Parts of a page, and a side from the main part.
    Part
    /// Section from section.
    Section
    /// The air round what stands alone on a page.
    Alone
}
```

### Space

The steps in points at the standard text size, for a finger. A mouse gets `Theme.mouse`'s.

```blood
pub struct Space {
    pub lines: f32 = 2.0
    pub tight: f32 = 4.0
    pub near: f32 = 8.0
    pub item: f32 = 12.0
    pub group: f32 = 16.0
    pub part: f32 = 24.0
    /// The whole distance between two sections.
    pub section: f32 = 32.0
    pub alone: f32 = 48.0
    /// From the sides of a page to what is on it: up to 600 points wide, from 600, and from 1000. They do not grow
    /// with large text.
    pub margin: f32 = 16.0
    pub margin_medium: f32 = 24.0
    pub margin_large: f32 = 32.0
    /// Cards get no wider than this. In a wider window they stay in the middle.
    pub widest: f32 = 760.0
    /// The height of a row with one line of text.
    pub row: f32 = 52.0
    /// One number for denser (below 1) or airier: it multiplies the steps, and the height of rows and buttons. What a
    /// finger touches stays at least `theme.size.touch`, and text does not change.
    pub density: f32 = 1.0
    /// How far the lines between rows stand in from both sides of their card. 0 runs them from edge to edge; below 0
    /// they start under the words and stop `group` short of the edge.
    pub line_inset: f32 = 0.0
}
```

### sui.Env.space

The step `gap` in points: it grows with large text and follows `Space.density`, to the half point.

```blood
v.row("tools", ui.Box { gap: e.space(.Near) }) { mut v => ... }
```

```blood
pub fn Env.space(e: Env, gap: Gap) -> f32
```

### sui.Env.margin

The distance from the sides of a page `wide` points across to what is on it.

```blood
pub fn Env.margin(e: Env, wide: f32) -> f32
```

### sui.Env.over_caps

How much of a line of `style` is empty above its capitals. A ground with words at its top takes this off its top
padding, so the air over the words looks like the air at the sides.

```blood
pub fn Env.over_caps(e: Env, style: TextStyle) -> f32
```

## Split

### Split

What is chosen in a `split_view`, column by column, and how wide a drag left the columns. Keep one in your app,
`mail: sui.Split<u64> = sui.Split {}`, and pass what it sends to `follow`.

```blood
pub struct Split<T> {
    /// What is chosen: the first item was chosen in the first column, the next one in the second.
    pub path: Vec<T> = []
    /// What a step back took away, still drawn while it slides out.
    left: Vec<T> = []
    /// How wide drags left the columns; 0 is as the spec has it.
    widths: [f32; 2] = [0.0, 0.0]
}
```

### SplitTap

```blood
pub enum SplitTap {
    /// A step back between screens that push: a swipe from the edge, Escape, or your own back button.
    Back
    /// Escape where the columns lie side by side: the last choice is let go.
    Dismiss
    /// A column was dragged to this width.
    Width(u64, f32)
}
```

### sui.Split.follow

```blood
pub fn Split.follow<T>(mut s: Split<T>, t: SplitTap)
```

### sui.Split.clear

Lets go of the choice for column `column` and of what was chosen further on: for something that was deleted.

```blood
pub fn Split.clear<T>(mut s: Split<T>, column: u64)
```

### sui.Split.back

Steps back: undoes the last choice, and keeps it to be drawn while its screen slides out.

```blood
pub fn Split.back<T>(mut s: Split<T>)
```

### sui.Split.show

Chooses `item` in the column before `column`, which then shows it. What was chosen further on is gone.

```blood
pub fn Split.show<T>(mut s: Split<T>, column: u64, move item: T)
```

### sui.Split.shown

What column `column` is to draw: what is chosen for it, or on its way out what was.

```blood
pub fn Split.shown<T: std.Clone>(s: Split<T>, column: u64) -> Option<T>
```

### sui.Split.chosen

What is chosen for column `column`, or `.None`: for lighting its row.

```blood
pub fn Split.chosen<T: std.Clone>(s: Split<T>, column: u64) -> Option<T>
```

### SplitSpec

```blood
pub struct SplitSpec {
    /// Two or three.
    pub columns: u64 = 2
    /// How wide the first columns start. The last has what is left.
    pub widths: [f32; 2] = [300.0, 300.0]
    /// The least width of the first column, of the middle one of three, and of the last. With less room than they need,
    /// screens push.
    pub min: [f32; 3] = [220.0, 240.0, 360.0]
}
```

### Columns

Which columns of a split view are there, and how wide each is.

```blood
pub struct Columns {
    pub first: u64
    /// 1 where they do not fit side by side.
    pub count: u64
    /// By column, 0 for one that is not there.
    pub widths: [f32; 3]
}
```

### sui.split_columns

The columns of a split view in `room` points with `depth` things chosen. `kept` is what drags left.

```blood
pub fn split_columns(room: f32, spec: SplitSpec, kept: [f32; 2], depth: u64) -> Columns
```

### sui.split_view

The columns of an app: column 0 is what there is to choose from, column 1 shows what was chosen there, and with
three columns the last shows what was chosen in the middle one. `column` draws each by its number. Side by side
their edges can be dragged. Without the room for that they are screens that push, and a finger from the left edge
goes back. Give each its own `sui.navigation` or `sui.screen`: the back button comes by itself where one is needed.

```blood
sui.split_view(mut v, e, "mail", s.mail, sui.SplitSpec {}, { t => .Mail(t) }) { mut v, move e, column =>
    if column == 0 { inbox(mut v, e, s) } else { letter(mut v, e, s.mail.shown(column)) }
}
```

Choose with `s.mail.show(1, id)`, and light the chosen row with `e.chosen(s.mail.chosen(1) == .Some(id))`.

```blood
pub fn split_view<Msg, T: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, split: Split<T>, spec: SplitSpec, send: |SplitTap| -> Msg, column: |mut ui.View<Msg>, move Env, u64| -> ())
```

### sui.Env.beside

Whether this column of a `split_view` lies beside others.

```blood
pub fn Env.beside(e: Env) -> bool
```

### sui.Env.shows_back

Whether the bar of this column needs a back button: it was pushed, or what led to it is out of sight.

```blood
pub fn Env.shows_back(e: Env) -> bool
```

### sui.Env.chosen

The `Env` for the row of a list in a `split_view`, `on` when it is the chosen one: it stays lit while what it shows
lies beside it, and it has no arrow as a row that pushes has.

```blood
pub fn Env.chosen(e: Env, on: bool) -> Env
```

## Split button

### SplitButton

Where the menu of a `split_button` opened from. Keep one in your state, `save: sui.SplitButton = sui.SplitButton {}`,
and pass what it sends to `follow` with `system.pressed`.

```blood
pub struct SplitButton {
    menu: Option<ui.Rect> = .None
}
```

### SplitButtonTap

```blood
pub enum SplitButtonTap {
    /// The arrow was pressed.
    More
    /// This one of the menu was chosen.
    Chose(u64)
    /// The menu was closed without a choice.
    Close
}
```

### sui.SplitButton.follow

What the person chose from the menu, or `.None`: the menu only opened or closed.

```blood
pub fn SplitButton.follow(mut s: SplitButton, tap: SplitButtonTap, pressed: ui.Rect) -> Option<u64>
```

### sui.split_button

Two buttons that read as one: `words`, which sends `msg`, and an arrow that opens `actions` as a menu. A plain
button has no ground to split, so it is drawn bordered. With `fill` the words take what the arrow leaves.

```blood
let others: Vec<sui.Action> = [sui.Action { words: "Save as…" }, sui.Action { words: "Save a copy" }]
sui.split_button(mut v, e, "save", "Save", sui.ButtonSpec { style: .Prominent }, .Save, s.save, others, t => .SaveMenu(t))
// In on():  .SaveMenu(t) => if s.save.follow(t, system.pressed) is .Some(i) { ... }
```

```blood
pub fn split_button<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, spec: ButtonSpec, move msg: Msg, state: SplitButton, actions: [Action], send: |move SplitButtonTap| -> Msg, symbol: str = "")
```

## Springs

### sui.spring

A spring that takes about `duration` seconds, with `bounce` from 0, none, to 1.

```blood
pub fn spring(duration: f32, bounce: f32) -> ui.motion.Token
```

### sui.springs

A spring that comes (`duration`, `bounce`) and goes (`out`, `out_bounce`) differently.

```blood
pub fn springs(duration: f32, bounce: f32, out: f32, out_bounce: f32) -> ui.motion.Token
```

### sui.instant_spring

Tied to the pointer: hover, a press taking hold, catching up with a finger.

```blood
pub fn instant_spring() -> ui.motion.Token
```

### sui.snap_spring

Small controls answering a click: a switch, a sliding plate, a tab's line.

```blood
pub fn snap_spring() -> ui.motion.Token
```

### sui.settle_spring

The usual change of state.

```blood
pub fn settle_spring() -> ui.motion.Token
```

### sui.reflow_spring

Layout moving out of the way: rows closing a gap, a box changing size.

```blood
pub fn reflow_spring() -> ui.motion.Token
```

### sui.glide_spring

Large surfaces travelling: sheets, drawers, screens.

```blood
pub fn glide_spring() -> ui.motion.Token
```

### sui.morph_spring

One shape becoming another: a menu out of its button.

```blood
pub fn morph_spring() -> ui.motion.Token
```

### sui.pop_spring

A release with a little life in it: presses and confirmations.

```blood
pub fn pop_spring() -> ui.motion.Token
```

### Motion

The spring each kind of movement is on. They are Rune's, and only presses, marks and shapes that change into others
bounce, a little. With Reduce Motion on, all of them jump to their end.

```blood
sui.Theme { motion: sui.Motion { slide: sui.spring(0.5, 0.4) } }
sui.Theme { motion: sui.Motion {}.paced(1.5) }       // everything 1.5 times as long
```

```blood
pub struct Motion {
    /// A button swelling under a finger, and letting go.
    pub press: ui.motion.Token = pop_spring()
    /// A card picked up to be moved, and set down.
    pub lift: ui.motion.Token = snap_spring()
    /// Down under the finger at once, and slowly up again.
    pub touch: ui.motion.Token = springs(0.1, 0.0, 0.2, 0.0)
    /// A plate, thumb or lens going to another place.
    pub slide: ui.motion.Token = snap_spring()
    /// The knob of a toggle that was tapped.
    pub travel: ui.motion.Token = snap_spring()
    /// Catching up with a finger that came down somewhere else.
    pub follow: ui.motion.Token = instant_spring()
    /// A checkmark, star or ring turning up, and leaving.
    pub mark: ui.motion.Token = pop_spring()
    /// A menu running out of its control as a drop, and how soon it can be seen.
    pub droplet: ui.motion.Token = morph_spring()
    pub appear: ui.motion.Token = instant_spring()
    /// A panel with a tail, out of its point.
    pub point: ui.motion.Token = morph_spring()
    pub alert: ui.motion.Token = settle_spring()
    /// The command palette, coming and going: at once, as a window of the system does.
    pub palette: ui.motion.Token = springs(0.14, 0.0, 0.1, 0.0)
    pub sheet: ui.motion.Token = glide_spring()
    pub toast: ui.motion.Token = settle_spring()
    /// One screen pushing another away.
    pub push: ui.motion.Token = glide_spring()
    /// The default change of state: bars, fades, chips.
    pub settle: ui.motion.Token = settle_spring()
    /// Layout moving out of the way: rows, a disclosure group, a new value of a chart.
    pub reflow: ui.motion.Token = reflow_spring()
    /// Small indicators, such as the lit tab.
    pub snap: ui.motion.Token = snap_spring()
    /// A chart growing out of its base.
    pub grow: ui.motion.Token = reflow_spring()
    /// A calendar or a pager turning to another page.
    pub turn: ui.motion.Token = glide_spring()
    /// A wheel coming to rest after a flick.
    pub spin: ui.motion.Token = spring(0.7, 0.0)
}
```

### sui.Motion.paced

Every spring taking `k` times as long. 0.5 is snappy, 2 is for looking at.

```blood
pub fn Motion.paced(m: Motion, k: f32) -> Motion
```

## State tile

### TileState

How far the thing on a `state_tile` has got.

```blood
pub enum TileState {
    /// On its way: how much of it is there, from 0 to 1.
    Going(f32)
    Failed
    Done
}
```

### TileEvent

```blood
pub enum TileEvent {
    /// A tap on the tile.
    Open
    Remove
    /// The key on one that failed.
    Retry
}
```

### StateTile

What a `state_tile` is about, besides what its body draws.

```blood
pub struct StateTile {
    /// What a screen reader calls it, such as "Photo, 2 of 3".
    pub words: str
    pub state: sui.TileState = .Done
    /// It has a cross that takes it off, at once: adding it again undoes that.
    pub removable: bool = false
    /// Its side in points. A removable tile stands 12 points higher and wider, for the cross.
    pub side: f32 = 80.0
    /// The name its place is known by (`View.shared`), for a `viewer` to open out of it.
    pub from: str = ""
}
```

### sui.state_tile

A tile `what.side` points square that `body` draws, cut to the theme's inner corners; `body` is told the side. Over
it: a ring while it goes, a key to try again when it failed, and a cross when it can be removed. A row of them in a
`scroll_row` is a strip of attachments.

```blood
sui.state_tile(mut v, e, "photo", sui.StateTile { words: "Photo", state: s.state, removable: true }, { x => .Tile(x) }) { mut v, side =>
    sui.picture(mut v, e, "p", s.path.clone(), "", side, side, sui.PictureSpec {})
}
```

```blood
pub fn state_tile<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, what: StateTile, send: |TileEvent| -> Msg, body: |mut ui.View<Msg>, f32| -> ())
```

## Swipe

### SwipeSide

Which side a swipe shows an action on. `.Off` is not behind the row at all: it is in the held menu and among a
screen reader's actions.

```blood
pub enum SwipeSide { Leading, Trailing, Off }
```

### RowAction

One thing a row can do. The same list gives the buttons behind it and what a screen reader can do with it. Without a
`color` its button is grey, or red when destructive.

```blood
pub struct RowAction<Msg> {
    pub words: str
    pub symbol: str = ""
    pub role: Role = .Normal
    pub color: Option<Tone> = .None
    pub swipe: SwipeSide = .Trailing
    /// What choosing it sends. In a `sui.list`, whose actions are a `RowAction<u64>`, it is the number reported as
    /// `.Action`; `sui.DELETE` is reported as `.Delete`.
    pub msg: Msg
    pub face: Face = .Icon
    /// Points it takes, or 0 for the list's.
    pub width: f32 = 0.0
}
```

### Face

How a button shows what it does: its symbol (or its words when it has none), its words, one above the other, side by
side, or whatever `sui.list`'s row closure draws for it.

```blood
pub enum Face { Icon, Words, Over, Beside, Own }
```

### sui.delete_action

The usual delete button of a `sui.list`.

```blood
pub fn delete_action() -> RowAction<u64>
```

### SwipeSpec

How a swipe feels.

```blood
pub struct SwipeSpec {
    /// Points a button takes.
    pub slot: f32 = 68.0
    /// Pulling all the way across chooses the outermost button, once past `far` of the row's width.
    pub full: bool = true
    pub far: f32 = 0.55
    /// The row stays open when let go past this share of its buttons' width.
    pub open: f32 = 0.5
    /// What is left of a finger's move past the last button, from 0 (it stops) to 1 (no resistance).
    pub give: f32 = 0.3
    /// How many seconds of a flick count toward where it goes.
    pub fling: f32 = 0.15
}
```

### SwipeStage

What a swipe just did.

```blood
pub enum SwipeStage { None, Started, Crossed, Released, Settled }
```

### sui.swipe_row

`swipeActions`: a row, drawn by `body`, with buttons behind it. Pull it aside to see them, or all the way to choose
the outermost. Pulling another row or touching elsewhere closes it. `sui.list` has this and more for long lists.

```blood
sui.swipe_row(mut v, e, "note", [
    sui.RowAction { words: "Pin", symbol: "pin", swipe: .Leading, msg: .Pin(id) },
    sui.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) },
]) { mut v => sui.row(mut v, e, "words") { mut v => sui.text(mut v, e, "w", "Milk", .Body, .Primary) } }
```

```blood
pub fn swipe_row<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, actions: [RowAction<Msg>], body: |mut ui.View<Msg>| -> ())
```

### Pages

How pages lie in a `pager` or `carousel`.

```blood
pub struct Pages {
    pub height: f32 = 200.0
    /// The width of a page, or 0 for all there is.
    pub width: f32 = 0.0
    pub gap: f32 = 12.0
    pub dots: bool = true
    /// How much of the neighbouring pages shows at the sides, so that a person sees there is more; 0 is none. A page
    /// is then narrower than the room, unless `width` says how wide it is.
    pub peek: f32 = 0.0
}
```

### sui.pager

`TabView` in its page style: one page of `count` at a time, `at` the one to show. Swipe to turn. With the keyboard
on it the arrow keys turn, a screen reader swipes it up and down, and a mouse has an arrow at each side.

```blood
pub fn pager<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, at: u64, spec: Pages, send: |u64| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

### sui.carousel

The same without your app knowing the page: for pictures, tips and other things to look through.

```blood
pub fn carousel<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, spec: Pages, body: |mut ui.View<Msg>, u64| -> ())
```

### sui.scroll_row

`ScrollView(.horizontal)`: what `body` declares side by side in a strip `height` points high.

```blood
pub fn scroll_row<Msg>(mut v: ui.View<Msg>, key: str, height: f32, gap: f32, body: |mut ui.View<Msg>| -> ())
```

## Tab bar

### Tab

```blood
pub struct Tab {
    pub words: str
    /// While the tab is chosen its filled drawing shows, as `house.fill` for `house`, with `shape.tab_fill`.
    pub symbol: str
    pub badge: str = ""
}
```

### sui.Env.above_tabs

The same `Env` with room left at the bottom for a tab bar. Give it to the screens inside a `tab_view`. Room that
is already larger stays, such as what `now_bar` leaves.

```blood
pub fn Env.above_tabs(e: Env) -> Env
```

### sui.Env.over_tabs

The same `Env` for a page that wants the whole screen, such as a chat, though it is pushed inside a tab: the tab
bar and a `now_bar` sink out of its way as it comes in, with the finger too, and rise again on the way back.

```blood
sui.navigation_stack(mut v, e, "stack", s.path, .Back, { mut v => s.chats(mut v, e) }) { mut v, _level => s.chat(mut v, e.over_tabs()) }
```

Where no page should show the bar, put the `tab_view` in the root of the stack instead: pages then cover it.

```blood
pub fn Env.over_tabs(e: Env) -> Env
```

### sui.tab_view

Draws the chosen tab's screen, `body`, under a floating tab bar. Inside it, pass `e.above_tabs()`.
Tap a tab, or slide along the bar and let go on one.

```blood
pub fn tab_view<Msg>(mut v: ui.View<Msg>, around: Env, key: str, tabs: [Tab], chosen: u64, send: |u64| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### sui.tab_view_with

`tab_view` with parts of your own beside the bar: `leading` before it and `trailing` after it. The bar takes the
room they leave. An `action_button` goes with it:

```blood
sui.tab_view_with(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }, { _v, move _e => () },
    { mut v, move e => sui.action_button(mut v, e, "add", "Add", "plus", .Add) }) { mut v => s.page(mut v, e.above_tabs()) }
```

```blood
pub fn tab_view_with<Msg>(mut v: ui.View<Msg>, around: Env, key: str, tabs: [Tab], chosen: u64, send: |u64| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> (), body: |mut ui.View<Msg>| -> ())
```

## Table

### Cell

What one cell holds.

```blood
pub enum Cell {
    Words(str)
    /// Written as the owner writes numbers, with the column's `places` and `unit`, and sorted by its value.
    Number(f64)
    /// Shown as written and sorted by the number: a date, a size, a state.
    Value(str, f64)
}
```

### Column

One column. `head` names it.

```blood
pub struct Column {
    pub head: str
    /// Numbers stand on the right, under their head.
    pub number: bool = false
    /// Digits after the point of a `.Number`, and its unit, a word of yours.
    pub places: u64 = 0
    pub unit: str = ""
    /// The foot of the column adds up its `.Number` cells.
    pub sum: bool = false
    /// Points. 0: as wide as its first cells need, and a share of what is left.
    pub w: f32 = 0.0
    /// Where there is no room for the columns and the table is a list: 1 is a row's title, 2 the value beside it, 3 and
    /// 4 the line under them, 0 is left out. With no ranks at all, the first four columns take those places.
    pub rank: u64 = 0
    /// You draw its cells, in `sui.table_with`. `row_cell` still says what they hold, which is what they are sorted and
    /// copied by and what a screen reader says.
    pub own: bool = false
    /// Its `.Words` and `.Number` cells can be typed in where they stand: a finger taps one, a mouse clicks it again in
    /// the chosen row. `.Edit` comes back with what was typed.
    pub edits: bool = false
}
```

### CellAt

The cell of a column of your own that is to be drawn: the row of your data, and the column. `small` says that it
stands on the second line of a row of a list, where words are small.

```blood
pub struct CellAt { pub row: u64, pub col: u64, pub small: bool = false }
```

### TableSelect

How rows are chosen: not at all, one at a time, or any number, with a box before each.

```blood
pub enum TableSelect { None, One, Many }
```

### TableNarrow

What a table does where its columns have no room: keep the first one and move the others sideways under a finger,
or show each row as a row of a list, by the columns' `rank`.

```blood
pub enum TableNarrow { Scroll, Rows }
```

### TableSpec

What a table shows. Make it again in each draw from your data.

```blood
pub struct TableSpec {
    pub columns: Vec<Column>
    pub select: TableSelect = .None
    pub narrow: TableNarrow = .Scroll
    /// The rows are on their way, or `failed` says why they did not come.
    pub loading: bool = false
    pub failed: str = ""
    /// What a table with no rows says, "No rows" when left empty.
    pub empty: str = ""
    /// Points high, its head and foot included. 0 takes the height there is.
    pub h: f32 = 0.0
    /// What can be done with a row, in a menu that opens when it is held, or by the button at its end under a mouse.
    /// It is for the chosen rows where the row is one of them, and else for that row, which is chosen.
    pub actions: Vec<Action> = []
}
```

### TableSort

One column the rows are sorted by.

```blood
pub struct TableSort { pub col: u64, pub down: bool }
```

### Chosen

Which rows are chosen, by their keys. `all` turns it round: every row but `keys`, which costs nothing for a hundred
thousand.

```blood
pub struct Chosen {
    pub all: bool = false
    /// Kept in order.
    keys: Vec<u64> = []
    /// Counts the changes, by which what is made from the chosen rows knows that it is old.
    version: u64 = 0
}
```

### sui.Chosen.has

```blood
pub fn Chosen.has(c: Chosen, key: u64) -> bool
```

### sui.Chosen.count

How many of `rows` rows are chosen.

```blood
pub fn Chosen.count(c: Chosen, rows: u64) -> u64
```

### sui.Chosen.clear

```blood
pub fn Chosen.clear(mut c: Chosen)
```

### sui.Chosen.set

```blood
pub fn Chosen.set(mut c: Chosen, key: u64, on: bool)
```

### Table

What the person has done to a table: keep one in your app and hand it every `TableTap`.

```blood
pub struct Table {
    /// The first one counts most.
    pub sort: Vec<TableSort> = []
    pub chosen: Chosen = Chosen {}
    /// The rows in the order shown, or empty for the order of your data.
    order: Vec<u64> = []
    /// The place on screen the keyboard is at, and where a range begins.
    cursor: u64 = 0
    /// The column the keyboard is at in that row, or none while it is at the row as a whole.
    across: Option<u64> = .None
    anchor: u64 = 0
    /// Counts the moves of the keyboard: each brings the row it lands on into sight.
    moves: u64 = 0
    /// The menu of columns to sort by is open, above a table that is a list.
    picking: bool = false
    /// The columns as the person arranged them, all of them by their places in `spec.columns`, those at the start first.
    /// Empty: as written. These four are what to keep, to open the table as it was left.
    pub arranged: Vec<u64> = []
    pub hidden: Vec<u64> = []
    /// How many of the first columns on screen stay where they are when the rest moves sideways.
    pub pinned: u64 = 0
    /// Points, by column. 0 is as wide as it comes out by itself.
    pub widths: Vec<f32> = []
    /// The column whose head's menu is open, and where the head was.
    head_menu: Option<u64> = .None
    /// The cell being typed in, as its place and column, what stands in it, what stood there and whose row it is.
    editing: Option<(u64, u64)> = .None
    draft: str = ""
    before: str = ""
    edit_key: u64 = 0
    head_at: ui.Rect = ui.Rect.zero()
    /// The column a finger may drag wider, and how wide it was when the drag began.
    sizing: Option<u64> = .None
    size_from: f32 = 0.0
    /// The place of the row whose menu is open, and where it was when it was held.
    menu: Option<u64> = .None
    menu_at: Option<ui.Rect> = .None
    /// What the columns add up to, over the chosen rows or all of them, so that no frame adds them again. They are of
    /// `summed_rows` rows and of the choice at `summed`, one past its version: 0 is never.
    sums: Vec<f64> = []
    /// What they add up to over all rows, by which a column is wide enough for its foot: it stays as wide when rows are
    /// chosen and the foot says less.
    widest: Vec<f64> = []
    summed: u64 = 0
    summed_rows: u64 = 0
}
```

### sui.Table.row

The row of your data that is `at` places down the table of `rows` rows.

```blood
pub fn Table.row(t: Table, at: u64, rows: u64) -> u64
```

### TablePress

How a press chooses.

```blood
pub enum TablePress {
    /// A mouse's: this row and no other.
    Only
    /// On the box, or with cmd: this row too, or no longer.
    Also
    /// With shift: all from the last one to this.
    Range
    /// A finger's on a row of a table with boxes: the row is opened, and the box chooses.
    Open
}
```

### TableTap

What happened in the table. Hand it to `Table.follow`.

```blood
pub enum TableTap {
    Sort(u64, bool)
    Press(u64, TablePress)
    All
    /// The keyboard goes `i64` rows down, choosing all it passes when the flag is set.
    Move(i64, bool)
    Open
    Toggle
    Clear
    Copy
    Retry
    /// Open the menu of columns to sort by, and what was picked in it.
    Pick
    Picked(Option<u64>)
    /// Open the menu of the row at a place, or at the keyboard's, and what was chosen in it.
    Menu(Option<u64>)
    Held(u64, ui.Rect)
    Acted(Option<u64>)
    /// Open the menu of a column's head, held at a place, and what was picked in it.
    HeadMenu(u64, ui.Rect)
    HeadActed(Option<u64>)
    /// Whatever menu is open was left.
    Shut
    /// Type in the cell at a place down the table and a column, what is in it by now, and the end of it: kept or not.
    Edit(u64, u64)
    Typed(str)
    Done
    Undo
    /// The keyboard goes `i64` columns along its row.
    Across(i64)
    /// The edge of a column, its width in points, is dragged this far; set on the first of the drag.
    Size(u64, bool, f32, f32)
}
```

### TableDid

What your app may want to act on.

```blood
pub enum TableDid {
    Chose
    Sorted
    /// The row of your data that is to be opened.
    Open(u64)
    /// The chosen rows, or the one at the keyboard, as lines of text with a tab between cells: put it on the clipboard.
    Copy(str)
    /// Ask for the rows again.
    Retry
    /// Put what was typed into the row of your data at this column, a `.Number` for a column of numbers and `.Words`
    /// for one of words, and call `Table.changed`.
    Edit(u64, u64, Cell)
    /// Do the action at this place in `spec.actions`, to the row of your data and to whatever else is chosen with it.
    Act(u64, u64)
}
```

### sui.Table.follow

Takes in what happened, with the same columns and rows that `sui.table` takes.

```blood
pub fn Table.follow<R: sui.TableRows>(mut t: Table, tap: TableTap, spec: TableSpec, data: R) -> Option<TableDid>
```

### sui.Table.changed

Call it once your rows are there, and when they change: it sorts them and adds up the columns, and both are kept
until you call it again.

```blood
pub fn Table.changed<R: sui.TableRows>(mut t: Table, spec: TableSpec, data: R)
```

## Text

### sui.text

Words in one of the theme's styles. With `lines`, no more than that many: the last ends in "…" where there is
more. `v.cut_off(key)` then says whether there is.

```blood
pub fn text<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, style: TextStyle, ink: Ink, lines: u64 = 0)
```

### sui.span

Text only as wide as its words, for use inside a row or stack.

```blood
pub fn span<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, style: TextStyle, ink: Ink)
```

### sui.ticking

Text that counts by itself: a countdown, a stopwatch or "3 min ago". `draw` does not run for it, and only what can be
seen wakes the app. Moments are seconds since 1970, as `Cmds.now` and `System.now` give them.

```blood
sui.ticking(mut v, e, "rest", .Down(s.ends), .Title, .Primary)     // 1:30 down to 0:00
sui.ticking(mut v, e, "run", .Up(s.started), .Body, .Secondary)    // 0:00 and up
sui.ticking(mut v, e, "sent", .Ago(sent), .Footnote, .Secondary)   // now, 3 min ago
```

```blood
pub fn ticking<Msg>(mut v: ui.View<Msg>, e: Env, key: str, t: ui.Ticking, style: TextStyle, ink: Ink)
```

### sui.image

SwiftUI's `Image(systemName:)`: any SF Symbol, `size` points high.

```blood
pub fn image<Msg>(mut v: ui.View<Msg>, e: Env, key: str, symbol: str, size: f32, ink: Ink)
```

### sui.image_in

A symbol as large as fits `size`, like `Image(systemName:).resizable().scaledToFit()`.

```blood
pub fn image_in<Msg>(mut v: ui.View<Msg>, e: Env, key: str, symbol: str, size: ui.Size, weight: u8, ink: Ink)
```

### sui.label

A symbol and words in one line.

```blood
pub fn label<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, symbol: str)
```

### sui.labeled_content

A name on the left and its value on the right.

```blood
pub fn labeled_content<Msg>(mut v: ui.View<Msg>, e: Env, key: str, name: str, value: str)
```

### sui.badge

A count in a red capsule.

```blood
pub fn badge<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str)
```

### sui.status

A state as a dot of its colour and its word: paid, late, running. The word says it, the colour is for the eye.

```blood
pub fn status<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, ink: Ink, size: TextStyle = .Body)
```

### sui.divider

A hairline across, in the color of lines.

```blood
pub fn divider<Msg>(mut v: ui.View<Msg>, e: Env, key: str)
```

### sui.group_box

A titled box around what belongs together, on a ground of its own.

```blood
pub fn group_box<Msg>(mut v: ui.View<Msg>, e: Env, key: str, title: str, body: |mut ui.View<Msg>| -> ())
```

### sui.content_unavailable

An icon, a title and a line of detail, for a screen with nothing to show.

```blood
pub fn content_unavailable<Msg>(mut v: ui.View<Msg>, e: Env, key: str, title: str, symbol: str, detail: str)
```

### sui.content_unavailable_with

The same with whatever `actions` draws under the words, one under the other, such as a button that makes the first one. In a narrow or
low place, such as a card, `small` draws it with less around it.

```blood
sui.content_unavailable_with(mut v, e, "none", "No runs yet", "figure.run", "Your runs show up here.") { mut v =>
    sui.button(mut v, e, "start", "Start a run", sui.ButtonSpec { style: .Prominent }, .Start)
}
```

```blood
pub fn content_unavailable_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, title: str, symbol: str, detail: str, actions: |mut ui.View<Msg>| -> (), small: bool = false)
```

## Theme

### Theme

```blood
pub struct Theme {
    pub colors: Colors = colors_of()
    pub text: Type = Type {}
    pub shape: Shape = Shape {}
    pub space: Space = Space {}
    /// Sizes of the parts of components, in points, for a finger.
    pub size: Sizes = size_of()
    /// What takes the place of `size`, the sizes of `text` and more where the pointer is a mouse (`Forms.density`).
    pub mouse: Mouse = mouse_of()
    /// The springs everything moves on.
    pub motion: Motion = motion_of()
    /// What the words of components do when they change.
    pub text_motion: TextMotion = TextMotion {}
    /// How pressed, hovered and disabled look.
    pub state: States = States {}
    pub shadows: Shadows = Shadows {}
    /// The row of strokes that sliders, progress and waiting are drawn with.
    pub pulse: Pulse = Pulse {}
    /// Painters of your own for parts such as a toggle's knob. See `parts.blood`.
    pub parts: Parts = parts_of()
    /// What differs for one kind of component. Set it with `Theme.only`.
    pub kinds: Kinds = Kinds {}
    /// How the rows of a `list` look.
    pub rows: RowLook = RowLook {}
    /// Which way a component is built where looks differ in more than color and size.
    pub forms: Forms = forms_of()
}
```

### TextMotion

What the words of components do when they change: see `View.transition`. `.None` is nothing at all.

```blood
sui.Theme { text_motion: sui.TextMotion { numbers: .Fade, words: .None } }
```

```blood
pub struct TextMotion {
    /// A value in `labeled_content`, a badge, a stepper's number, a chart's reading and other numbers.
    pub numbers: ui.TextChange = .Number
    /// A button's words and a screen's title.
    pub words: ui.TextChange = .Fade
}
```

### ProgressForm

What a progress bar is: a bar, or a recessed capsule with a field of dots, lit up to where it has got.

```blood
pub enum ProgressForm { Bar, Dots }
```

### Density

Who the sizes are for. `Device` draws the look's smaller sizes where the pointer is a mouse (a Mac, a desktop
browser) and its touch sizes elsewhere; the other two hold on every device.

```blood
pub enum Density { Device, Touch, Mouse }
```

### Forms

Which way a component is built, where a look differs in more than a color or a size.

```blood
pub struct Forms {
    pub progress: ProgressForm = .Bar
    pub density: Density = .Device
}
```

### States

How the states of a control look. Every number is a share from 0 to 1.

```blood
pub struct States {
    /// What is left of a disabled control's opacity. A disabled button gets gray words instead.
    pub disabled: f32 = 0.5
    /// How much darker (lighter in dark mode) a control under the mouse gets. 0 is SwiftUI, which shows nothing.
    pub hover: f32 = 0.04
    /// How much fainter a pressed button gets: one of only words, and one with a ground. A ground can get darker as well.
    pub press_fade: f32 = 0.4
    pub press_darken: f32 = 0.06
    /// How much a pressed button, a choice in an alert and a chip give way.
    pub press_shrink: f32 = 0.015
    pub chip_shrink: f32 = 0.02
    /// How strongly a pressed chip or choice is tinted with the text color.
    pub press_tint: f32 = 0.06
}
```

### Only

What differs for one kind of component: what is left out stays as the theme says.

```blood
pub struct Only {
    /// Every corner radius, in whole points. `CAPSULE` or more is round.
    pub radius: Option<f32> = .None
    /// The tint, as a color by what it is for, or one of your own.
    pub tint: Option<Ink> = .None
}
```

### Kinds

`Only` for every kind, packed small, because every `Env` carries it.

```blood
pub struct Kinds {
    any: u64 = 0u64
    /// 0 keeps the theme's, else the radius and 1.
    radius: [u16; 33] = [0u16; 33]
    /// 0 keeps the theme's, else the place of the `Ink` and 1.
    tint: [u8; 33] = [0u8; 33]
}
```

### sui.Theme.only

The same theme with something different for one kind of component:

```blood
sui.Theme {}.only(.Button, sui.Only { radius: .Some(4.0), tint: .Some(.Purple) }).only(.Toggle, sui.Only { tint: .Some(.Green) })
```

```blood
pub fn Theme.only(t: Theme, kind: Component, o: Only) -> Theme
```

## Themes

### sui.Theme.fit

`t` as this device wants it. `System.env` calls it, so an app does not. Where the pointer is a mouse it takes
the values of `Theme.mouse`, and `Forms.density` can hold it to one or the other: `t.forms.density = .Touch`.

```blood
pub fn Theme.fit(t: Theme, mouse: bool) -> Theme
```

## Time field

### TimeField

What is being typed into a `time_field`. Keep one in your state, `starts: sui.TimeField = sui.TimeField {}`, and
pass what it sends to `follow`.

```blood
pub struct TimeField {
    typed: Option<str> = .None
}
```

### TimeTap

```blood
pub enum TimeTap {
    Type(str)
    /// The wheel or an arrow key chose this many minutes after midnight.
    Set(i64)
    /// The field was left, or Return was pressed.
    Done
}
```

### sui.TimeField.follow

The new time in minutes after midnight, or `.None` where it did not change.

```blood
pub fn TimeField.follow(mut s: TimeField, tap: TimeTap) -> Option<i64>
```

### sui.time_field

`minutes` after midnight, chosen as the device does it. A finger turns the wheels of `time_picker`. With a mouse it
is a field that says `label`: type "14:30", "1430" or "2:30 pm"; the up and down arrows go a minute, an hour with
Shift. It is written the way the owner of the device writes times.

```blood
sui.time_field(mut v, e, "starts", "Starts", s.minutes, s.starts, { move t => .Starts(t) })
// In on():  .Starts(t) => if s.starts.follow(t) is .Some(m) { s.minutes = m }
```

```blood
pub fn time_field<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, label: str, minutes: i64, state: TimeField, send: |move TimeTap| -> Msg)
```

### sui.parse_time

Minutes after midnight that `words` say: "14:30", "14.30", "1430", "930", "9", "2:30pm", "2 p.m.". `.None` while
they say no time.

```blood
pub fn parse_time(words: str) -> Option<i64>
```

## Toasts

### Notice

One thing to tell in a `toasts` queue.

```blood
pub struct Notice {
    pub words: str
    pub symbol: str = ""
    pub role: ToastRole = .Normal
    /// With a number here the toast offers Undo, and `Toasts.follow` hands you the number back: whatever says what to
    /// put back, such as the id of what was removed.
    pub undo: Option<u64> = .None
}
```

### ToastTap

What happened to the toast of that number. Hand it to `Toasts.follow`.

```blood
pub enum ToastTap { Gone(u64), Undo(u64) }
```

### Toasts

The toasts that wait their turn. Keep one in your state.

```blood
pub struct Toasts {
    waiting: Vec<Notice> = []
    /// The number of the one that shows, and of the one that is leaving with what it said.
    turn: u64 = 0
    leaving: Option<Notice> = .None
}
```

### sui.Toasts.add

Puts `n` at the end of the line.

```blood
pub fn Toasts.add(mut s: Toasts, move n: Notice)
```

### sui.Toasts.len

How many wait, the one that shows with them.

```blood
pub fn Toasts.len(s: Toasts) -> u64
```

### sui.Toasts.follow

Lets the next one come. The number to put back when Undo was chosen, and nothing otherwise.

```blood
pub fn Toasts.follow(mut s: Toasts, tap: ToastTap) -> Option<u64>
```

### sui.toasts

A `toast` for each `Notice` in turn, the next rising as the last one leaves. Draw it once, anywhere in `draw`.

```blood
sui.toasts(mut v, e, "toasts", s.toasts, { move t => .Toasts(t) })
// when something is removed:  s.toasts.add(sui.Notice { words: "Deleted", undo: .Some(id) })
// and in `on`:  .Toasts(t) => if s.toasts.follow(t) is .Some(id) { s.restore(id) }
```

```blood
pub fn toasts<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, state: Toasts, send: |move ToastTap| -> Msg)
```

## Tooltip

### TipPhase

Where a tooltip stands.

```blood
pub enum TipPhase {
    Hidden
    /// The mouse is over it, and has not rested long enough.
    Waiting
    Shown
    /// The control was pressed: it says nothing more until the mouse has left.
    Dismissed
}
```

### TipEvent

```blood
pub enum TipEvent {
    /// The mouse is over the control. `warm` is just after another tooltip was up.
    Over { warm: bool }
    /// The keyboard has reached the control.
    Keyed
    Out
    /// The mouse has rested for this many seconds.
    Waited(f32)
    Pressed
}
```

### sui.tip_step

What a tooltip does next.

```blood
pub fn tip_step(phase: TipPhase, event: TipEvent) -> TipPhase
```

### TipSide

Which side of its control a tooltip comes on. Where the window has no room there it takes the other side, and it
never passes the window's edges. It is drawn where the control is, so a card or a list that clips what is in it clips
the tooltip as well: give it the side that has room.

```blood
pub enum TipSide { Below, Above, Before }
```

### TipSpec

```blood
pub struct TipSpec {
    /// Keys shown after the words, such as "cmd+b".
    pub keys: str = ""
    pub side: TipSide = .Below
    /// Under or over it, which of their sides line up: -1 the left, 0 the middles, 1 the right. A tooltip by an edge of
    /// the window takes that edge's.
    pub lean: f32 = 0.0
}
```

### sui.tooltip

`body` draws the control, and `words` come by it. It takes no room of its own.

```blood
sui.tooltip(mut v, e, "tip", "Show the sidebar", sui.TipSpec { keys: "cmd+b" }) { mut v =>
    sui.icon_button(mut v, e, "side", "Show the sidebar", "sidebar.left", .Side)
}
```

```blood
pub fn tooltip<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, spec: TipSpec, body: |mut ui.View<Msg>| -> ())
```

## Tree

### TreeItem

One line of a tree. Give all of them in the order they show when everything is open: what a folder holds comes
right after it, one deeper.

```blood
pub struct TreeItem {
    /// Names the line, whatever opens or closes around it.
    pub id: u64
    pub words: str
    pub depth: u64 = 0
    pub folder: bool = false
    /// An SF Symbol; "" is a folder or a page.
    pub symbol: str = ""
}
```

### Tree

Which folders are open and what is chosen. Keep one in your state, `files: sui.Tree = sui.Tree {}`, and pass what
it sends to `follow`.

```blood
pub struct Tree {
    /// The open folders, by id, in order.
    open: Vec<u64> = []
    pub chosen: Option<u64> = .None
    /// Grows when the chosen line should be brought into view.
    turn: u64 = 0
    /// The line being renamed, and what is written for it.
    renaming: Option<u64> = .None
    draft: str = ""
}
```

### TreeTap

```blood
pub enum TreeTap {
    Press(u64)
    Up
    Down
    Left
    Right
    /// Return: what is chosen is pressed.
    Enter
    Stays
}
```

### TreeEdit

What an `editable_tree` sends, for `Tree.edit`.

```blood
pub enum TreeEdit {
    /// What any tree does.
    Tap(TreeTap)
    Rename(u64)
    Typed(str)
    Done
    Undo
    /// The line goes into this folder, or with `.None` out to the top.
    Move(u64, Option<u64>)
}
```

### TreeSpec

What a person may change in an `editable_tree`.

```blood
pub struct TreeSpec {
    /// Hold a line and let go, click it with the other button or press F2 to write its name.
    pub renames: bool = true
    /// Hold a line and carry it into a folder; with the keyboard `opt` and the arrows left and right.
    pub moves: bool = true
}
```

### TreeNews

What `Tree.edit` found done, each with the id of the line.

```blood
pub enum TreeNews {
    /// A line that is no folder was pressed: your app opens it.
    Open(u64)
    Renamed(u64)
    Moved(u64)
}
```

### sui.opened_tree

A tree with these folders open and this line chosen, for one that should not start closed.

```blood
pub fn opened_tree(folders: [u64], chosen: Option<u64> = .None) -> Tree
```

### sui.Tree.is_open

```blood
pub fn Tree.is_open(t: Tree, id: u64) -> bool
```

### sui.Tree.set_open

```blood
pub fn Tree.set_open(mut t: Tree, id: u64, open: bool)
```

### sui.Tree.follow

Follows a tap or a key. `.Some` is the id of a line that is no folder and was pressed, or chosen with Return: what
your app opens. `t.chosen` is what the arrows are on.

```blood
pub fn Tree.follow(mut t: Tree, tap: TreeTap, items: [TreeItem]) -> Option<u64>
```

### sui.Tree.edit

`follow` for an `editable_tree`: it renames and moves the lines in your `items` itself, and says what was done so
that you can keep it.

```blood
// In on():  .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { keep what changed }
```

```blood
pub fn Tree.edit(mut t: Tree, change: TreeEdit, mut items: Vec<TreeItem>) -> Option<TreeNews>
```

### sui.tree

The tree of `items`, in all the room there is, with only the lines in sight drawn: ten thousand are as quick as
ten. A press opens or closes a folder. With the keyboard the arrows work as in Finder: up and down move, right
opens a folder and then goes into it, left closes it and then goes to the folder around it, Return presses.

```blood
let items: Vec<sui.TreeItem> = [sui.TreeItem { id: 1u64, words: "Photos", folder: true }, sui.TreeItem { id: 2u64, words: "Beach.jpg", depth: 1u64 }]
sui.tree(mut v, e, "files", items, s.files, t => .Files(t))
// In on():  .Files(t) => if s.files.follow(t, s.items) is .Some(id) { open the file }
```

For lines a person renames and carries into folders there is `editable_tree`.

```blood
pub fn tree<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, items: [TreeItem], state: Tree, send: |TreeTap| -> Msg from {})
```

### sui.editable_tree

`tree` for lines a person changes. Holding a line and letting go, a click with the other button or F2 writes its
name in place; holding and carrying it puts it into a folder, and so do `opt` and the arrows left and right. A
screen reader has "Rename", "Move to …" and "Move out" on the chosen line. `Tree.edit` follows what it sends.

```blood
sui.editable_tree(mut v, e, "files", s.items, s.files, { move t => .Files(t) })
// In on():  .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { keep what changed }
```

```blood
pub fn editable_tree<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, items: [TreeItem], state: Tree, send: |move TreeEdit| -> Msg from {}, spec: TreeSpec = TreeSpec {})
```

## Type

### Design

The system's own font and its cuts, or a family of your own. `.System`, `.Rounded`, `.Serif`, `.Mono` and `.Wide` are
San Francisco, SF Pro Rounded, New York, SF Mono and SF Pro Expanded on Apple's devices, and the nearest the other
systems have. `.Family` is made with `sui.family("Inter")`, a name from `"fonts"` in app.json. `.Custom` is the family
named by `"font"` there, or the first of `"fonts"`.

```blood
pub enum Design { System, Rounded, Serif, Mono, Custom, Wide, Family(u32) }
```

### sui.family

One of your own families, by its name in `"fonts"` in app.json. `vein` stops a build that has no family of this name.

```blood
pub fn family(name: str) -> Design
```

### Type

```blood
pub struct Type {
    pub design: Design = family("Inter")
    /// Titles and section headers.
    pub headings: Design = family("Inter")
    /// Multiplies every text size, on top of the size the user chose in Settings.
    pub scale: f32 = 1.0
    /// The room between the lines of text that wraps, as much as Apple's text styles have. 0 is the font's own height.
    pub leading: f32 = 1.0
    /// Text of two lines does not end in one short word, as in Apple's apps.
    pub settled: bool = true
    pub title: u8 = ui.FACE_SEMIBOLD
    /// The face of the title in the bar of a page or a sheet, in the `headings` design.
    pub bar_title: u8 = ui.FACE_SEMIBOLD
    /// The title in the header of a pane, such as the page beside a sidebar.
    pub pane_title: f32 = 18.0
    /// The design of an alert's title. `.None` is `headings`.
    pub alert_design: Option<Design> = .None
    /// The face of headlines, and of the words of buttons.
    pub headline_weight: u8 = ui.FACE_MEDIUM
    pub control_weight: u8 = ui.FACE_MEDIUM
    /// The design of the words of buttons. `.None` is `design`.
    pub control_design: Option<Design> = .None
    /// Letter spacing, in points, of the words of buttons and of section headers.
    pub control_tracking: f32 = 0.0
    /// The size of an alert's title. 0 is `headline`.
    pub alert_size: f32 = 0.0
    pub section_tracking: f32 = 0.0
    /// Letter spacing of large titles, in points, and half of it of the smaller headings. Below 0 sets them tighter.
    pub title_tracking: f32 = -0.2
    /// Section headers in capitals.
    pub caps: bool = false
    /// The face of section headers, apart from the titles: size (0 is `headline`), weight, and design (`.None` is
    /// `headings`). `Type { section_size: 13.0, caps: true }` is small capitals over the cards.
    pub section_size: f32 = 14.0
    pub section_weight: u8 = ui.FACE_MEDIUM
    pub section_design: Option<Design> = .None
    /// The size of each `TextStyle`, before `scale`.
    pub large_title: f32 = 28.0
    pub title1: f32 = 24.0
    pub title2: f32 = 20.0
    pub title3: f32 = 18.0
    pub headline: f32 = 16.0
    pub body: f32 = 16.0
    pub callout: f32 = 15.0
    pub subheadline: f32 = 15.0
    pub footnote: f32 = 13.0
    pub caption: f32 = 13.0
    pub caption2: f32 = 12.0
}
```

## Viewer

### Viewer

What a `viewer` shows.

```blood
pub struct Viewer {
    /// The one that shows, `.None` while it is closed.
    pub open: Option<u64>
    pub count: u64
    /// The name of each one's place on the screen (`View.shared`), for it to open out of and go back into. Without, it
    /// only fades and can be pulled away.
    pub from: Vec<str> = []
    /// Each one's width and height, in any unit, such as a picture's pixels (`View.picture_shape`): it is drawn in a box
    /// of that shape. Without, or 0 by 0, its box is the whole window.
    pub shapes: Vec<ui.Size> = []
}
```

### sui.viewer

Full screen on the theme's dark ground, a swipe apart, over the whole window: pinch or tap twice to look closer, pull down or press
Escape to leave. `body` is told which one to draw, and the width and height of the box it has for it. `send` gets the one swiped to, or `.None`
to close. Draw it after what it opens out of.

```blood
sui.viewer(mut v, e, "look", sui.Viewer { open: s.open, count: s.paths.len(), from: s.paths.clone() }, { at => .Look(at) }) { mut v, i, w, h =>
    v.picture("p", ui.Size { w, h }, s.paths[i].clone(), .Contain)
}
```

```blood
pub fn viewer<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, what: Viewer, send: |Option<u64>| -> Msg, body: |mut ui.View<Msg>, u64, f32, f32| -> ())
```

## Week strip

### WeekSpec

What a `week_strip` shows beyond the chosen day. Today is marked without asking.

```blood
pub struct WeekSpec {
    /// Days before `first` and after `last` are dim and cannot be picked, and the strip goes no further than their weeks.
    pub first: Option<std.time.Date> = .None
    pub last: Option<std.time.Date> = .None
    pub marks: Vec<DayMark> = []
    pub mark: DayLook = .Line
    /// The month over the days, and a key that leads back to today. Off for a page with a title of its own.
    pub head: bool = true
}
```

### sui.week_strip

Seven days in a row, `chosen` one of them, turned by a finger week by week. It sends the day tapped, or after a turn
the same weekday of the week it came to, so the app keeps one date and nothing else.

    sui.week_strip(mut v, e, "week", s.date) { d => .Day(d) }
    sui.week_strip(mut v, e, "week", s.date, { d => .Day(d) }, sui.WeekSpec { marks: s.marks(), last: .Some(e.today()) })

```blood
pub fn week_strip<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, chosen: std.time.Date, send: |std.time.Date| -> Msg, spec: WeekSpec = WeekSpec {})
```

## Wheel

### sui.wheel

`count` choices on a wheel, `chosen` in the middle. `text` gives the words of one. A wheel of amounts, whose first and
last choice start with a figure ("5", "120 cm", "-3"), has a scale of ticks at its side that passes a mark as it
turns (`theme.pulse`); a wheel of names has none. Several go side by side in a
`row`. `words` is what VoiceOver calls it.

```blood
pub fn wheel<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, count: u64, chosen: u64, text: |u64| -> str, send: |u64| -> Msg)
```

### sui.time_picker

`DatePicker` for a time of day. `minutes` counts from midnight. `whole_day` shows 24 hours instead of AM and PM.

```blood
pub fn time_picker<Msg>(mut v: ui.View<Msg>, e: Env, key: str, minutes: i64, whole_day: bool, send: |i64| -> Msg)
```

### sui.date_wheel

`DatePicker` in its wheel style: `chosen` between `first` and `last`, day, month and year in the order the owner of
the phone writes them. A turn past an end, or to a day the month does not have, goes to the nearest there is.

```blood
pub fn date_wheel<Msg>(mut v: ui.View<Msg>, e: Env, key: str, chosen: std.time.Date, first: std.time.Date, last: std.time.Date, send: |std.time.Date| -> Msg)
```

### sui.duration_picker

A length of time up to a day, in minutes.

```blood
pub fn duration_picker<Msg>(mut v: ui.View<Msg>, e: Env, key: str, minutes: i64, send: |i64| -> Msg)
```

## Wrap

### Bit

A stretch of words drawn one way. A "\n" in the words starts a new line.

```blood
pub struct Bit {
    pub words: str
    pub font: ui.Font
    pub color: ui.Color
    pub underline: bool = false
    pub struck: bool = false
    /// A plate behind the words, as code and mentions have.
    pub plate: Option<ui.Color> = .None
    /// The number of the link these words are, which the caller knows.
    pub link: Option<u64> = .None
    /// Points they stand above the line, as a footnote's number does.
    pub raised: f32 = 0.0
    /// The byte of the paragraph's plain words they begin at.
    pub at: u64 = 0
}
```

### Piece

Words of one bit that stand together on one line, `x` points from its start.

```blood
pub struct Piece {
    pub words: str
    pub bit: u64
    pub x: f32 = 0.0
    pub width: f32 = 0.0
    /// The space before them, and the bytes of the paragraph's plain words they stand for.
    pub lead: f32 = 0.0
    pub from: u64 = 0
    pub to: u64 = 0
}
```

### sui.rich_starts

Which word starts each line of a paragraph `width` wide, from how wide each word is and the space before it. As in
Apple's apps, the second of two lines is not left with one short word: `letters` is how many the last word has.

```blood
pub fn rich_starts(wides: Vec<f32>, spaces: Vec<f32>, letters: u64, width: f32) -> Vec<u64>
```

## Zoomable

### Zoomable

The size of its place (the window's width when `w` is not given), how many times as large it gets, and whether two
fingers turn it too.

```blood
pub struct Zoomable {
    pub w: f32 = 0.0
    pub h: f32 = 240.0
    pub most: f32 = 4.0
    pub turns: bool = false
}
```

### sui.zoomable

Two fingers pinch what `body` declares, one finger drags it once it is zoomed in, and a second tap zooms in where
it lands and out again. `body` fills the place, `spec.w` by `spec.h`. `draw` does not run while it moves.

```blood
sui.zoomable(mut v, e, "plan", sui.Zoomable { h: 300.0 }) { mut v =>
    sui.text(mut v, e, "words", "Look closer", .Title, .Primary)
}
```

```blood
pub fn zoomable<Msg>(mut v: ui.View<Msg>, _e: Env, key: str, spec: Zoomable, body: |mut ui.View<Msg>| -> ())
```
