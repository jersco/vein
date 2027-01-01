# Every component

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `vein` offers, by part. [Components](../components.md) shows how they are used together.

- [Accordion](#accordion): `Fold`, `accordion`
- [Address](#address): `addresses`, `Link`, `Link.text`, `link`, `Link.on`, `Link.query`, `At`, `At.read`, `At.is`, `At.under`, `At.word`, `At.number`, `At.query`, `At.link`, `At.from_url`
- [Alert](#alert): `Action`, `alert`, `prompt`, `confirmation_dialog`
- [Arrive](#arrive): `Arrival`, `arrive`
- [Behaviour alone](#behaviour-alone): `CarriedBoxes`, `carry_open`, `carry_close`, `ChooseSpec`, `Choice`, `choose`, `choice`, `Choice.place`, `Choice.lifted`, `Choice.lit`, `Choice.option`, `Choice.area`, `Choice.thumb`, `Choice.swipe`, `Choice.sweep`, `FieldSpec`, `Field`, `field`, `Field.input`, `Field.code`, `digits`, `Field.reveal`, `Field.clear`, `Field.left`, `field_key`, `Field.field`, `HeaderSpec`, `Header`, `header`, `Header.scroll`, `Header.arrives`, `Header.leaves`, `Header.grows`, `Header.holds`, `Header.crosses`, `Header.back_key`, `Header.leading`, `Header.trailing`, `Header.has_foot`, `Header.foot`, `Place`, `LayerSpec`, `Layer`, `layer`, `Layer.rises`, `Layer.covers`, `Layer.pull`, `Layer.panel`, `Layer.inside`, `Layer.focus`, `Layer.tells`, `Held`, `held`, `ListTap`, `ListKeys`, `ListSpec`, `List`, `List.follow`, `Lines`, `list`, `line_keys`, `keys_under`, `lines`, `Lines.lazy`, `Lines.stop`, `Lines.line`, `Swept`, `sweep`, `PagesSpec`, `Paging`, `pages`, `Paging.pages`, `Paging.page`, `PaletteLine`, `Finding`, `palette`, `Finding.leave`, `Finding.field`, `Finding.rows`, `matched`, `PressSpec`, `press`, `State.paint`, `AreaSpec`, `press_area`, `also_says`, `press_state`, `hold`, `takes_drops`, `shortcut`, `shows_copied`, `RangeSpec`, `range`, `progress`, `Steps`, `stepper`, `Steps.less`, `Steps.more`, `Spot`, `read`, `read_back`, `reorder`, `Carried`, `carry_row`, `ResizeSpec`, `resize`, `SidebarPart`, `sidebar`, `SplitPart`, `split`, `State`, `Part`, `State.of`, `State.stop`, `State.hovered`, `Strip`, `strip`, `Swipe`, `swipe`, `Swipe.shows`, `Swipe.button`, `Swipe.row`, `table_head`, `table_row`, `TabsSpec`, `tabs`, `State.mark`, `State.still`, `State.places`, `State.reached`, `State.unreached`, `State.place_wide`, `State.boxes`, `Says`, `ToggleSpec`, `toggle`, `State.swipe`, `State.thumb`, `State.fill`, `TooltipSpec`, `tooltip`, `tree`, `WheelSpec`, `wheel`, `ZoomSpec`, `Zoom`, `zoom`, `Zoom.content`
- [Bottom accessory](#bottom-accessory): `bottom_accessory`
- [Button](#button): `ButtonStyle`, `ControlSize`, `Role`, `ButtonSpec`, `button`, `buttons`, `button_row`, `pressable`, `IconSpec`, `icon_button`, `bar_group`, `bar_item`, `bar_chip`, `ActionSpec`, `action_button`
- [Callout](#callout): `CalloutKind`, `CalloutSpec`, `callout`
- [Card](#card): `CardSpec`, `card`, `card_head`, `card_link`, `News`, `Stat`, `stat`, `stat_link`, `tiles`
- [Cell](#cell): `Ends`, `Cell`, `cell`
- [Check](#check): `check`, `check_look`
- [Chip](#chip): `chip`
- [Choices](#choices): `Choice`, `Choices`, `choices`
- [Code field](#code-field): `CodeSpec`, `code_field`
- [Color panel](#color-panel): `ColorPanel`, `ColorTap`, `ColorSpec`, `ColorPanel.follow`, `parse_hex`, `hex_code`, `color_panel`
- [Color picker](#color-picker): `color_picker`
- [Colors](#colors): `Tone`, `tone`, `same`, `Colors`, `Fills`, `Tinted`
- [Combobox](#combobox): `ComboTap`, `Combobox`, `Combobox.follow`, `ComboSpec`, `combobox`
- [Context menu](#context-menu): `context_menu`, `one_thing`, `on_hold`
- [Copy button](#copy-button): `Copied`, `Copied.mark`, `Copied.at`, `CopyPhase`, `CopyEvent`, `copy_step`, `CopySpec`, `copy_button`
- [Cover](#cover): `cover`
- [Date picker](#date-picker): `Month`, `DateTap`, `Month.of`, `Month.next`, `Month.previous`, `Month.days`, `Month.blanks`, `Env.weekday_column`, `DayLook`, `DayMark`, `DateSpec`, `date_picker`
- [Date range](#date-range): `DateRange`, `RangeTap`, `DateRange.follow`, `RangeSpec`, `date_range`
- [Description](#description): `Entry`, `description_list`
- [Draw](#draw): `table`, `table_with`
- [Drop area](#drop-area): `DropTap`, `DropSpec`, `drop_area`
- [Edge](#edge): `EdgeForm`, `Edge`
- [Env](#env): `System`, `System.follow`, `Env`, `System.env`, `Env.say`, `Env.fill`, `Env.count`, `Env.in_language`, `System.say`, `System.fill`, `Env.with`, `Env.in_bar`, `Env.disabled`, `Env.loading`, `Env.is_disabled`, `Env.tuned`, `Env.ringed`, `Env.unseen`, `TextStyle`, `Ink`, `Env.pt`, `Env.over_media`, `Env.face`, `Env.type_at`, `Env.type_of`, `Env.font_in`, `Env.font`, `Env.of`, `Env.lifted`, `Env.card`, `Env.color`, `Env.accent`, `Env.fill_ink`, `Env.on_fill`, `Env.words_in`, `Env.corners`, `Env.outlined`, `Env.keyed`, `Pane`, `Env.pane`, `pane`, `centered`, `shape`
- [Feel](#feel): `Take`, `Feel`
- [Find](#find): `Flash`, `flash_step`, `find_field`, `Find`, `Find.jump`, `Find.flash`, `found`
- [Flow](#flow): `StepEvent`, `Steps`, `steps`
- [Foot](#foot): `over_foot`
- [Header](#header): `Bar`, `Refresh`, `BarTap`, `navigation`, `hero_navigation`, `screen`, `scroll_edge`
- [Hold button](#hold-button): `HoldSpec`, `hold_button`
- [Hooks](#hooks): `live`, `drive`, `release`, `Anim`, `animate`, `clock`, `waited`, `shakes`, `Ease`, `Key`, `keyframes`, `after`, `Pose`, `fade`, `rise`, `fall`, `from_left`, `from_right`, `pop`, `Appear`, `appear`, `swap`
- [Icons](#icons): `Icon`, `Icon.name`
- [Keys](#keys): `Chord`, `chord`, `chord_signs`, `chord_words`, `Keys`, `Keys.step`, `Keys.holds`, `KeySize`, `keycap`, `key_hint`, `hint_down`
- [Layout](#layout): `column`, `OnLine`, `WhenFull`, `Beside`, `beside`, `beside_with`, `padded`, `middle`, `framed`, `Aside`, `aside`
- [Liftable](#liftable): `Lift`, `LiftSpec`, `liftable`, `liftable`
- [Linked](#linked): `Words`, `LinkedLook`, `linked_text`
- [List](#list): `lazy_section`, `lazy_grid`, `Section`, `Reorder`, `RowLook`, `ListMotion`, `ScrollTo`, `ListSpec`, `RowSpec`, `Side`, `RowPart`, `ListRow`, `Gesture`, `Stage`, `ListEvent`, `list`, `list_rows`
- [List row](#list-row): `RowPicture`, `Detail`, `Row`, `row`, `row_with`
- [Markdown](#markdown): `MarkdownEvent`, `MarkdownSpec`, `markdown`, `markdown_of`, `markdown_with`
- [Markdown edit](#markdown-edit): `MarkdownEdit`, `markdown_edit`
- [Markdown editor](#markdown-editor): `MarkdownDraft`, `MarkdownSaid`, `MarkdownDraft.take`, `MarkdownEditorSpec`, `markdown_editor`
- [Markdown styles](#markdown-styles): `markdown_styles`
- [Masonry](#masonry): `Masonry`, `MasonryEvent`, `masonry`, `masonry_sized`
- [Menu](#menu): `MenuPlace`, `MenuSpec`, `menu`, `menu_with`, `Picked`, `Picked.run`, `command_menu`
- [Meter](#meter): `MeterSpec`, `meter`
- [Metrics](#metrics): `Shape`, `Mouse`, `Sizes`
- [Motion](#motion): `glide`, `unfold`
- [Navigation](#navigation): `Path`, `Path.push`, `Path.pop`, `Path.clear`, `Path.at`, `Path.len`, `navigation_stack`
- [Numbers](#numbers): `DateStyle`, `Env.whole`, `Env.decimal`, `Env.percent`, `Env.short`, `Env.amount`, `Env.parse_decimal`, `Env.date`, `Env.day`, `Env.today`, `Env.date_of`, `Env.clock`, `Env.first_weekday`, `Env.month_name`, `Env.weekday_name`
- [Offer](#offer): `Offer`
- [Pages](#pages): `CrumbTap`, `Breadcrumb`, `Breadcrumb.follow`, `breadcrumb`, `pagination`
- [Palette](#palette): `Command`, `PalettePage`, `Palette`, `PaletteTap`, `Palette.follow`, `Palette.into`, `commands`, `palette`
- [Panes](#panes): `Panes`, `PaneTap`, `Panes.follow`, `PanesSpec`, `panes`
- [Parts](#parts): `Component`, `PartKind`, `part_of`, `over`, `moves`, `Parts`, `card_part`, `fill_rect`, `stroke_rect`
- [Picker](#picker): `PickerLook`, `PickerSpec`, `picker`
- [Picture](#picture): `PictureSpec`, `picture`, `avatar`, `Member`, `avatar_group`
- [Popover](#popover): `popover`
- [Progress](#progress): `progress_view`, `activity`
- [Progress parts](#progress-parts): `progress_parts`
- [Pulse](#pulse): `Pulse`, `Pulse.rise`, `Pulse.ticks`
- [Range](#range): `Range`
- [Rating](#rating): `rating`
- [Reading](#reading): `ReadingSpec`, `reading`, `aloud`, `figures`
- [Reorder](#reorder): `move_item`, `move_buttons`, `reorder`, `edge_speed`
- [Rich](#rich): `Run`, `rich`, `rich_line`, `Run.marking`
- [Row](#row): `in_section`, `spacer`, `heading`, `heading_with`, `section`, `Env.wide_page`, `form`
- [Shadows](#shadows): `Shadow`, `Shadows`
- [Sheet](#sheet): `Detent`, `SheetBar`, `SheetTap`, `sheet`, `sheet_foot_h`
- [Sheet bar](#sheet-bar): `sheet_bar`, `foot`, `leading`, `trailing`, `head`
- [Side scroll](#side-scroll): `side_scroll`
- [Sidebar](#sidebar): `SidebarItem`, `Sidebar`, `SidebarTap`, `Sidebar.follow`, `SidebarAct`, `sidebar_step`, `SidebarPart`, `SidebarSpec.drawer`, `SidebarSpec`, `sidebar_view`
- [Skeleton](#skeleton): `skeleton_row`, `skeleton_card`, `skeleton`, `placeholder`
- [Slider](#slider): `slider`, `slider_with`, `slider_look`
- [Space](#space): `Gap`, `Space`, `Env.space`, `Env.margin`, `Env.over_caps`
- [Split](#split): `Split`, `SplitTap`, `Split.follow`, `Split.clear`, `Split.back`, `Split.show`, `Split.shown`, `Split.chosen`, `SplitSpec`, `Columns`, `split_columns`, `split_view`, `Env.beside`, `Env.shows_back`, `Env.chosen`
- [Split button](#split-button): `SplitButton`, `SplitButtonTap`, `SplitButton.follow`, `split_button`
- [Springs](#springs): `spring`, `springs`, `instant_spring`, `snap_spring`, `settle_spring`, `reflow_spring`, `glide_spring`, `morph_spring`, `pop_spring`, `Motion`, `Motion.paced`
- [State tile](#state-tile): `TileState`, `TileEvent`, `StateTile`, `state_tile`
- [Stepper](#stepper): `StepSpec`, `stepper`
- [Strike](#strike): `StrikeSpec`, `strike`
- [Styled editor](#styled-editor): `EditorKey`, `EditorSaid`, `EditorSpec`, `styled_editor`
- [Swipe](#swipe): `SwipeSide`, `RowAction`, `Face`, `delete_action`, `SwipeSpec`, `SwipeStage`, `swipe_row`, `Pages`, `pager`, `carousel`, `Paged`, `page_pan`, `page_dots`, `scroll_row`
- [Tab bar](#tab-bar): `Tab`, `Env.above_tabs`, `Env.over_tabs`, `tab_view`, `tab_view_look`
- [Table](#table): `TableCell`, `Column`, `CellAt`, `TableSelect`, `TableNarrow`, `TableSpec`, `TableSort`, `Chosen`, `Chosen.has`, `Chosen.count`, `Chosen.clear`, `Chosen.set`, `Table`, `Table.at_cell`, `Table.row`, `TablePress`, `TableTap`, `TableDid`, `Table.follow`, `Table.changed`
- [Text](#text): `text`, `span`, `ticking`, `image`, `image_in`, `label`, `badge`, `status`, `divider`, `content_unavailable`, `content_unavailable_with`
- [Text field](#text-field): `text_field`, `FieldOptions`, `field`, `Env.field_box`, `text_editor`, `growing_lines`, `growing_height`, `growing_field`, `FieldButton`, `search_field`
- [Theme](#theme): `Theme`, `TextMotion`, `ProgressForm`, `Density`, `Forms`, `States`, `Only`, `Kinds`, `Theme.only`
- [Themes](#themes): `Theme.fit`
- [Time field](#time-field): `TimeField`, `TimeTap`, `TimeField.follow`, `time_field`, `parse_time`
- [Toasts](#toasts): `Notice`, `ToastTap`, `Toasts`, `Toasts.add`, `Toasts.len`, `Toasts.follow`, `toasts`, `ToastRole`, `ToastAction`, `ToastSpec`, `toast`
- [Toggle](#toggle): `toggle`, `toggle_with`, `toggle_look`
- [Tooltip](#tooltip): `TipPhase`, `TipEvent`, `tip_step`, `TipSide`, `TipSpec`, `tooltip`
- [Tree](#tree): `TreeItem`, `Tree`, `TreeTap`, `TreeEdit`, `TreeSpec`, `TreeNews`, `opened_tree`, `Tree.is_open`, `Tree.set_open`, `Tree.follow`, `Tree.edit`, `tree`, `editable_tree`
- [Type](#type): `Design`, `family`, `Type`
- [Viewer](#viewer): `Viewer`, `viewer`
- [Week strip](#week-strip): `WeekSpec`, `week_strip`
- [Wheel](#wheel): `wheel`, `time_picker`, `date_wheel`, `duration_picker`
- [Workbench](#workbench): `Workbench`, `WorkbenchTap`, `Workbench.follow`, `WorkbenchSpec`, `workbench_layout`, `WorkbenchPart`, `workbench_view`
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

### vein.accordion

A card of heads of which `open` shows what is under it. A head that is pressed sends the one to open, or nothing when
it was the open one. `body` draws what is under head `i`, as the rows of the card: texts, toggles, buttons.

```blood
vein.accordion(mut v, e, "faq", folds, s.open, { i => .Open(i) }) { mut v, i =>
    vein.text(mut v, e, "answer", answers[i], .Body, .Secondary)
}
```

```blood
pub fn accordion<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, folds: Vec<Fold>, open: Option<u64>, send: |Option<u64>| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Address

### vein.addresses

The one line in `draw` that gives an app's pages their addresses. `here` is the place shown now, and `go` makes the
message for a place that comes from outside: the browser's Back and Forward, a reload, a link.

```blood
vein.addresses(mut v, s.here()) { a => .Go(Place.place(a)) }
```

On the web the address bar follows `here`. A new place makes a new entry when the person did something just before,
and takes the old one's place when they did not, as when `on` sends someone who is not signed in elsewhere, or when
only the query changed. While a layer is open or `View.on_back` is declared, the browser's Back takes that step.

`go` only shows the place: anybody can write an address and send it.

```blood
pub fn addresses<P: vein.Address + std.Clone, Msg>(mut v: ui.View<Msg>, here: P, go: |vein.At| -> Msg)
```

### Link

The address of one place, percent-encoded. Make one with `vein.link`.

```blood
pub struct Link { text: str }
```

### vein.Link.text

The address as it stands in a browser, such as "/recipes/5?sort=new".

```blood
pub fn Link.text(l: Link) -> str
```

### vein.link

The address of the place under these parts: `vein.link(["recipes", name])`. Any words may be a part, also "", "/" or
"..": they are encoded. No parts is the first page, "/".

```blood
pub fn link(parts: [str]) -> Link
```

### vein.Link.on

The whole web address of a place, to share or copy: `share.link(mut c, s.here().address().on("example.com"))`
gives "https://example.com/recipes/5". Name one of "domains" in app.json, and a phone that has the app opens it
there. With "web_base", name the folder too: "example.com/app".

```blood
pub fn Link.on(l: Link, site: str) -> str
```

### vein.Link.query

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

### vein.At.read

Reads a path such as "/recipes/5?sort=new", as `Link.text` writes it: what a notification or a code you scanned
carries. A whole link with a site or a scheme in front goes through `At.from_url`.

```blood
pub fn At.read(path: str) -> At
```

### vein.At.is

Whether the address is this one part: `a.is("settings")`. `a.is("")` is the first page.

```blood
pub fn At.is(a: At, part: str) -> bool
```

### vein.At.under

What follows `part`, when the address starts with it and goes on: "/recipes/5" under "recipes" is "/5".

```blood
pub fn At.under(a: At, part: str) -> Option<At>
```

### vein.At.word

The one part that is left, decoded, whatever it says.

```blood
pub fn At.word(a: At) -> Option<str>
```

### vein.At.number

The one part that is left, where it is a number: figures only, and no more of them than a `u64` holds.

```blood
pub fn At.number(a: At) -> Option<u64>
```

### vein.At.query

What the query says for `name`, the first time it says it.

```blood
pub fn At.query(a: At, name: str) -> Option<str>
```

### vein.At.link

The address as it came, for the place that stands for one the app does not know: the browser keeps showing it.

```blood
pub fn At.link(a: At) -> Link
```

### vein.At.from_url

The address in a link from outside: `https://` one of `domains`, or one of the app's own `schemes`. `.None` for
any other, which is not the app's to open. A link that is too long or not well formed is an `At` that matches
nothing.

```blood
pub fn At.from_url(url: str, domains: [str], schemes: [str]) -> Option<At>
```

## Alert

### Action

One choice in an alert, dialog or menu. The rest shows in menus only: `symbol`; `divider`, a line above it;
`header`, the small title of a part of the menu that starts with this choice; and `tick`, which makes it a
`Toggle`, ticked when `.Some(true)`; and `keys`, its shortcut, "cmd+d". A menu that has one does that choice when
the keys are pressed, open or not, for as long as it is declared. A `disabled` one is grey and does nothing.

```blood
pub struct Action { pub words: str, pub role: Role = .Normal, pub symbol: str = "", pub divider: bool = false, pub header: str = "", pub tick: Option<bool> = .None, pub keys: str = "", pub disabled: bool = false }
```

### vein.alert

A question in the middle of the screen. Two actions sit side by side when their words fit, Cancel on the left; more
are stacked, and a stack ends with Cancel. `send` gets the index.
Keep drawing it with `open: false`, so that it can leave.

```blood
pub fn alert<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, title: str, message: str, actions: [Action], send: |u64| -> Msg)
```

### vein.prompt

An alert with a line to write in, such as a name for what is being kept: SwiftUI's `TextField` in an `.alert`.
`write` gets the whole new text on every change. `options` set the line up as a `field` is, such as with a hint or a
number keyboard.

```blood
vein.prompt(mut v, e, "name", s.naming, "Name it", "", s.name, [vein.Action { words: "Save" }], { x => .Name(x) }, { i => .Answer(i) })
```

```blood
pub fn prompt<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, title: str, message: str, value: str, actions: [Action], write: |move str| -> Msg, send: |u64| -> Msg, options: FieldOptions = FieldOptions {})
```

### vein.confirmation_dialog

Choices in a dialog in the middle of the screen. `from` is usually the `System.pressed` you saved when it opened, and
`.None` hides it. `send` gets the index, or `.None` for a tap outside.

```blood
pub fn confirmation_dialog<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, from: Option<ui.Rect>, title: str, actions: [Action], send: |Option<u64>| -> Msg)
```

## Arrive

### Arrival

How an `arrive` comes.

```blood
pub struct Arrival {
    /// What arrives at one moment is numbered from 0, and comes one after another. From the sixth on they come together.
    pub order: u64 = 0
    /// Held back, as under a launch screen, until this is false.
    pub waits: bool = false
    /// False for what was here already, which stays still.
    pub new: bool = true
    /// How much of it shows as it sets off, from 0 to 1. For what takes the place of something else, such as the page of
    /// a tab, some of it, so that nothing blinks.
    pub shows: f32 = 0.0
    /// How far below its place it sets off, in points.
    pub rise: f32 = 12.0
}
```

### vein.arrive

Say it inside a box: the box comes up into its place, showing as it comes, when it is new to the screen. It can be
touched and read from the first frame. Nothing of it runs `draw`, and with Reduce Motion it is simply there.

```blood
v.col_ix(food.id, ui.Box {}) { mut v =>
    vein.arrive(mut v, e, vein.Arrival { new: food.id == s.just_added })
    food_row(mut v, e, food)
}
```

A row of a long list that draws only what is on screen is new again each time it is scrolled back to: there, `new`
is true of what was just added and nothing else.

```blood
pub fn arrive<Msg>(mut v: ui.View<Msg>, e: Env, spec: Arrival = Arrival {})
```

## Behaviour alone

### CarriedBoxes

The boxes of a copy that is in the hand, between `carry_open` and `carry_close`.

```blood
pub struct CarriedBoxes { over: ui.Group, card: ui.Group }
```

### vein.bare.carry_open

A copy of what a finger holds, over everything in the layer it is called in (`View.present`): what is declared from
here to `carry_close` is drawn `wide` points wide, with its corner at `x`, `y` of the window. With `by`, two numbers
that are a place in the window (`View.lift`), it goes with them without `draw`, and `x`, `y` are where on it it is
held, from its corner. Nothing in it takes a touch, and it reads the way the place that asked does.

```blood
let _ = v.present("carried", ui.Layer { open: true, holds: .Nothing }) { mut v, move _at =>
    let copy = vein.bare.carry_open(mut v, e, x, y, 160.0)
    card(mut v)
    vein.bare.carry_close(mut v, move copy)
}
```

```blood
pub fn carry_open<Msg>(mut v: ui.View<Msg>, e: vein.Env, x: f32, y: f32, wide: f32, by: Option<(ui.Slide, ui.Slide)> = .None) -> vein.bare.CarriedBoxes
```

### vein.bare.carry_close

Ends what `carry_open` began.

```blood
pub fn carry_close<Msg>(mut v: ui.View<Msg>, move copy: vein.bare.CarriedBoxes)
```

### ChooseSpec

`drawn: true` runs `draw` while the thumb moves, for one that `c.place` draws; without it `c.thumb` moves it with
none. `dim` is how faint it all is while disabled. `thumb: false` is for places with nothing that moves under the
chosen one, such as stars.

```blood
pub struct ChooseSpec { pub drawn: bool = false, pub dim: f32 = 1.0, pub thumb: bool = true }
```

### Choice

The several places of a `vein.bare.choose`, handed to your block: place each with `c.option`, what moves under the
chosen one with `c.thumb`, and say with `c.swipe` or `c.sweep` what a finger that slides does.

```blood
pub struct Choice {
    /// How many there are.
    pub count: u64
    /// The one your app has chosen.
    pub chosen: u64
    /// A finger, the mouse or a key holds one of them.
    pub pressed: bool
    pub disabled: bool
    /// Waiting: see `Env.loading`.
    pub busy: bool
    /// The thumb's place among them, 0 at the first. While a finger drags, `grip` is what is added to it until the thumb
    /// has caught up.
    pub at: ui.Slide
    pub grip: ui.Slide
    /// The box of the behaviour, under which each option is told apart.
    id: ui.Id
    /// Where the view holds the message of the first place; the others follow it.
    first: u32
    drawn: bool
    /// The springs that take the thumb to the chosen place and to a finger.
    slide: motion.Token
    follow: motion.Token
}
```

### vein.bare.choose

One of `count` choices, `chosen` by your app, of which `send` gets the index. Your block draws all of it: put what
you like in the box `b`, and each place with `c.option`.

```blood
vein.bare.choose(mut v, e, "pace", ui.Box { h: .Fixed(40.0) }, 3, s.pace, { i => .Pace(i) }) { mut v, move c =>
    c.swipe(mut v)
    v.row("thumb", ui.Box { h: .Fill }) { mut v =>
        v.col("box", ui.Box { w: .Fixed(100.0), h: .Fill, style: blue }) { mut v => c.thumb(mut v, 100.0) }
    }
    v.row("all", ui.Box { h: .Fill }) { mut v =>
        for i in 0..3 {
            c.option(mut v, e, i, paces[i], ui.Box { w: .Fixed(100.0), h: .Fill, align: .Center, justify: .Center }) { mut v, move s =>
                vein.span(mut v, e, "label", paces[i], .Body, if s.on { .White } else { .Primary })
            }
        }
    }
}
```

```blood
pub fn choose<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, count: u64, chosen: u64, send: |u64| -> Msg, spec: ChooseSpec = ChooseSpec {}, body: |mut ui.View<Msg>, move Choice| -> ())
```

### vein.bare.choice

The choice alone, in the box that is open, where `choose` is a box too many: its places are your own boxes side by
side in that one, each with `c.area`, and `c.sweep` is asked in it.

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

```blood
pub fn choice<Msg>(mut v: ui.View<Msg>, e: vein.Env, count: u64, chosen: u64, send: |u64| -> Msg, spec: ChooseSpec = ChooseSpec {}) -> Choice
```

### vein.bare.Choice.place

Where the thumb is, in places: between two of them while it moves. In a `draw` that runs as it moves, so with
`drawn: true` for all but a finger.

```blood
let x = c.place(mut v) * wide
```

```blood
pub fn Choice.place<Msg>(c: Choice, mut v: ui.View<Msg>) -> f32
```

### vein.bare.Choice.lifted

A finger carries the thumb.

```blood
let big = c.lifted(mut v)
```

```blood
pub fn Choice.lifted<Msg>(c: Choice, mut v: ui.View<Msg>) -> bool
```

### vein.bare.Choice.lit

The place that looks chosen: the chosen one, and while a finger drags the thumb the one under it.

```blood
let shown = c.lit(mut v)
```

```blood
pub fn Choice.lit<Msg>(c: Choice, mut v: ui.View<Msg>) -> u64
```

### vein.bare.Choice.option

Place `i`, which a screen reader says as `words`: a press of all of the box `b`, with your drawing in it. `s.on` is
for the one that looks chosen. `b.style` is what the press itself draws, and the focus ring follows it.

```blood
c.option(mut v, e, 0, "Easy", ui.Box.fixed(80.0, 40.0)) { mut v, move s => easy(mut v, s.on) }
```

```blood
pub fn Choice.option<Msg>(c: Choice, mut v: ui.View<Msg>, e: vein.Env, i: u64, words: str, b: ui.Box, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.Choice.area

Place `i` as all of the box that is open, which a screen reader says as `words`, with your drawing before or after
it: what `option` presses. `look` is what the press itself draws, and the focus ring follows it.

```blood
let s = c.area(mut v, e, 0, "Easy", ui.StyleId.none())
```

```blood
pub fn Choice.area<Msg>(c: Choice, mut v: ui.View<Msg>, e: vein.Env, i: u64, words: str, look: ui.StyleId) -> State
```

### vein.bare.Choice.thumb

The box this is called in is what moves under the chosen place: declared at the first one, `step` points from one
place to the next. It follows the finger and slides to what your app chose.

```blood
c.thumb(mut v, 80.0)
```

```blood
pub fn Choice.thumb<Msg>(c: Choice, mut v: ui.View<Msg>, step: f32)
```

### vein.bare.Choice.swipe

The box this is called in holds the places side by side and nothing else: a finger that slides over it takes the
thumb along, and lets it settle on the nearest place, which `send` gets.

```blood
c.swipe(mut v)
```

```blood
pub fn Choice.swipe<Msg>(c: Choice, mut v: ui.View<Msg>)
```

### vein.bare.Choice.sweep

The box this is called in holds the places side by side: a finger that slides onto one chooses it at once, as over
stars or swatches.

```blood
c.sweep(mut v)
```

```blood
pub fn Choice.sweep<Msg>(c: Choice, mut v: ui.View<Msg>)
```

### FieldSpec

What a field holds (the keyboard it gets, and what the phone or browser fills in) and what is wrong with it, as a
plain function of your data says it: "" while nothing is. `part` is the key of the field inside its box, for one that
must keep a key of its own; left out it is the box's. `asked` is for a field that your app sends the keyboard to, as
a search that a shortcut opens: each time the number goes up it takes it, and 0 never asks. With `escape_clears`
Escape empties what is written.

```blood
pub struct FieldSpec { pub holds: ui.Content = .Text, pub wrong: str = "", pub part: str = "", pub asked: u64 = 0, pub escape_clears: bool = false }
```

### Field

What the block of a `field` is told. It reads as a `State` does: what is so is a `bool`.

```blood
pub struct Field {
    /// It is typed in.
    pub focused: bool = false
    /// It is time to say what is wrong: somebody has typed there and left, or has tried to send.
    pub invalid: bool = false
    pub disabled: bool = false
    /// A password that is shown as it is written.
    pub shown: bool = false
    /// The field, wherever in the box `input` is said.
    id: ui.Id
    box: ui.Id
    part: str
    holds: ui.Content
    wrong: str
    asked: bool
    escape_clears: bool
}
```

### vein.bare.field

A field drawn by you: what is typed, the keyboard it gets, Return going on to the next field of a form, a button
with `sends:` waiting while it is wrong, and its name for a screen reader, tied to what you write around it. Your
block draws the label, the box and the message, and says where the text is with `f.input`. `b` is the box around all
of it, and `v.caret(key)` and `v.claim_keys(key, ..)` find the field in it.

```blood
vein.bare.field(mut v, e, "email", ui.Box { gap: 4.0 }, vein.bare.FieldSpec { holds: .Email, wrong: email_wrong(s.email) }) { mut v, move f =>
    vein.span(mut v, e, "label", "Email", .Footnote, .Secondary)
    let look = v.style(ui.Style { bg: .Some(if f.focused { white } else { grey }), pad: ui.Insets.xy(12.0, 12.0) })
    f.input(mut v, e, "Email", "", s.email, ui.FieldSpec { h: .Fixed(44.0), style: look }) { move x => .Email(move x) }
    if f.invalid { vein.span(mut v, e, "wrong", email_wrong(s.email), .Footnote, .Red) }
}
```

```blood
pub fn field<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, spec: FieldSpec = FieldSpec {}, body: |mut ui.View<Msg>, move Field| -> ())
```

### vein.bare.Field.input

The text of the field, where this is called: typed into, or while it is disabled shown as it is. `name` is what a
screen reader calls it, and must be said; `hint` is shown in grey while it is empty; `look` is how high it is and the
style of its box and words. `send` gets the whole new text on every change.

```blood
f.input(mut v, e, "Email", "you@example.org", s.email, ui.FieldSpec { h: .Fixed(44.0), style: look }) { move x => .Email(move x) }
```

```blood
pub fn Field.input<Msg>(f: Field, mut v: ui.View<Msg>, e: vein.Env, name: str, hint: str, value: str, look: ui.FieldSpec, send: |move str| -> Msg)
```

### vein.bare.Field.code

`input` for a code: digits alone, at most `places` of them, whatever else is typed or pasted. Give the field
`holds: .Code` for the keyboard of figures and the code a phone offers from a message. Draw the boxes yourself from
`vein.bare.digits` and lay this over them.

```blood
f.code(mut v, e, "Code", s.code, 6, ui.FieldSpec { h: .Fixed(56.0), style: unseen }) { move x => .Code(move x) }
```

```blood
pub fn Field.code<Msg>(f: Field, mut v: ui.View<Msg>, e: vein.Env, name: str, value: str, places: u64, look: ui.FieldSpec, send: |move str| -> Msg)
```

### vein.bare.digits

The first `most` digits in `words`: what a field for a code holds.

```blood
let typed = vein.bare.digits(s.code, 6)
```

```blood
pub fn digits(words: str, most: u64) -> str
```

### vein.bare.Field.reveal

Makes the box this is called in the button that shows a password as it is written, and hides it again. Draw what it
looks like beside it: `f.shown` says which it is.

```blood
f.reveal(mut v, e)
```

```blood
pub fn Field.reveal<Msg>(f: Field, mut v: ui.View<Msg>, e: vein.Env)
```

### vein.bare.Field.clear

Makes the box this is called in the button that empties the field: `msg` is what does it. Draw what it looks like
beside it, and call it only while there is something to empty. A disabled field has none.

```blood
if s.search != "" { f.clear(mut v, e, .Search("")) }
```

```blood
pub fn Field.clear<Msg>(f: Field, mut v: ui.View<Msg>, e: vein.Env, move msg: Msg)
```

### vein.bare.Field.left

Sends what `then` makes when the keyboard goes from the field that `f.input` has just said: somebody tapped
elsewhere, or went on to something else. Say it right after `f.input`.

```blood
f.input(mut v, e, "Name", "", s.name, ui.FieldSpec { h: .Fixed(44.0) }) { move x => .Name(move x) }
f.left(mut v, { => .Some(.Done) })
```

```blood
pub fn Field.left<Msg>(f: Field, mut v: ui.View<Msg>, then: || -> Option<Msg>)
```

### vein.bare.field_key

A key of a field's own, as the arrows of one that holds a time: it sends `msg` while the field declared since `mark`,
a `v.declared()` asked before it, is typed in. In the block of a `field`, `if f.focused { v.key(..) }` says the same.

```blood
let mark = v.declared()
vein.field(mut v, e, "n", vein.FieldOptions { holds: .Number }, s.n) { move x => .Typed(move x) }
vein.bare.field_key(mut v, e, mark, .Up, ui.Mods {}, .More)
```

```blood
pub fn field_key<Msg>(mut v: ui.View<Msg>, e: vein.Env, mark: u64, key: ui.KeyIn, mods: ui.Mods, move msg: Msg)
```

### vein.bare.Field.field

The field, for `View.field_state` and `View.takes_focus`.

```blood
let id = f.field()
```

```blood
pub fn Field.field(f: Field) -> ui.Id
```

### HeaderSpec

What a header is told of its page.

```blood
pub struct HeaderSpec {
    /// Ask for a way back. A column of a `split_view` has one by itself.
    pub back: bool = false
    /// No way back, also where one would come by itself.
    pub no_back: bool = false
    /// `false` for a page that scrolls itself or not at all, such as a map or a chat.
    pub scrolls: bool = true
    pub refresh: vein.Refresh = .Off
    /// How far the page scrolls until what stands at its top is under the header: `Header.on` is true from there.
    /// 0 where the header's own title is the one to read all along.
    pub gone: f32 = 48.0
    /// The last points of that way, over which `Header.arrives` brings a box in.
    pub arriving: f32 = 16.0
    /// How close to the page's top a scroll view of its own has to come for `Header.scrolled` to count it.
    pub near: f32 = 0.0
    /// The box of the header over the page: give it a height. What scrolls under it cannot be tapped there.
    pub bar: ui.Box = ui.Box {}
    /// The page's color. `.None` is the theme's.
    pub ground: Option<ui.Color> = .None
    /// Between what the page puts side by side in its header, and between what it puts in its foot.
    pub gap: f32 = 8.0
    pub foot_gap: f32 = 8.0
}
```

### Header

How a header and its page stand, told to the blocks that draw them. What moves does so without `draw`: ask for it
with a call on this, inside the box that is to move.

```blood
pub struct Header {
    /// What stands at the top of the page has gone under the header, as `Header.leaves` has it: the header's own title,
    /// which `Header.arrives` begins to bring here, is the one to read.
    pub on: bool
    /// Loading what a pull asked for.
    pub busy: bool
    /// There is a way back: see `Header.back_key`.
    pub back: bool
    /// Points the page is pulled down to refresh it, in a `draw` that runs while it moves.
    pub pull: f32
    /// Points the page has scrolled, and points it is pulled past its top, for `View.follow`.
    pub scrolled: ui.Slide
    pub pulled: ui.Slide
    scrolls: bool
    calm: bool
    gone: f32
    arriving: f32
    /// Of a page on its way in or out: how far the pages move and by which number.
    wide: f32
    moving: bool
    level: f32
    pages: ui.Slide
    msg: u32
}
```

### vein.bare.header

A page with a header over it, drawn by you. `page` draws what lies under the header: `h.scroll` with what stands at
its top and the page's own content in it, and after that what stays at the foot. `over` draws what lies on the page
but does not scroll, such as an edge. `bar` draws the header itself.

The behaviour keeps the way back and tells a screen reader of it, takes the pull that refreshes, holds the header in
place while pages come and go, ties what you ask to the scroll with no `draw`, and reads the header before the page.
The whole box of the header, `HeaderSpec.bar`, takes a tap: nothing scrolled under it is pressed there, and a finger
or a wheel still scrolls the page from there.
`back` is what the way back sends and `refresh` what a pull does; with `.None` there is none. What the page says of
`vein.leading`, `vein.trailing` and `vein.foot` is placed by `h.leading`, `h.trailing` and `h.foot`.

```blood
vein.bare.header(mut v, e, "page", vein.bare.HeaderSpec { bar: ui.Box { h: .Fixed(56.0) } }, .Some(.Back), .None,
    { mut v, move h => h.scroll(mut v, ui.Box { h: .Fill }) { mut v => content(mut v) } },
    { _v, move _h => },
    { mut v, move h => v.col("title", ui.Box {}) { mut v => h.arrives(mut v); vein.text(mut v, e, "words", "Trails", .Headline, .Primary) } })
```

```blood
pub fn header<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, spec: HeaderSpec, move back: Option<Msg>, move refresh: Option<Msg>,
    page: |mut ui.View<Msg>, move Header| -> (), over: |mut ui.View<Msg>, move Header| -> (), bar: |mut ui.View<Msg>, move Header| -> ())
```

### vein.bare.Header.scroll

What scrolls, or with `HeaderSpec.scrolls` false a plain column. Call it once, in the `page` block: what stands at
the top of the page, such as a large title, goes first in it.

```blood
h.scroll(mut v, ui.Box { h: .Fill }) { mut v =>
    vein.text(mut v, e, "large", "Trails", .LargeTitle, .Primary)
    content(mut v)
}
```

```blood
pub fn Header.scroll<Msg>(h: Header, mut v: ui.View<Msg>, b: ui.Box, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.Header.arrives

The open box comes in, rising by `rise` points, over the last of the way on which the top of the page goes under the
header. Until it begins to come a screen reader is not told of it twice. Nothing with `HeaderSpec.gone` 0.

```blood
v.col("small", ui.Box {}) { mut v => h.arrives(mut v); vein.text(mut v, e, "words", "Trails", .Headline, .Primary) }
```

```blood
pub fn Header.arrives<Msg>(h: Header, mut v: ui.View<Msg>, rise: f32 = 8.0)
```

### vein.bare.Header.leaves

The open box fades as the top of the page goes under the header, and is gone before the header's own title begins to
come (`Header.arrives`): a large title and a small one seen at once would be one blot. Nothing with
`HeaderSpec.gone` 0.

```blood
v.col("rule", ui.Box {}) { mut v => h.leaves(mut v); rule(mut v) }
```

```blood
pub fn Header.leaves<Msg>(h: Header, mut v: ui.View<Msg>)
```

### vein.bare.Header.grows

What was declared last grows by `share` as the page is pulled `whole` points past its top, and no more, from the
edge words begin at. Not with Reduce Motion.

```blood
vein.text(mut v, e, "large", "Trails", .LargeTitle, .Primary)
h.grows(mut v, 0.05)
```

```blood
pub fn Header.grows<Msg>(h: Header, mut v: ui.View<Msg>, share: f32, whole: f32 = 96.0)
```

### vein.bare.Header.holds

The open box stays where it is while a page under it comes or goes, and fades into the other page's: a row of keys.

```blood
v.row("keys", ui.Box { h: .Fill }) { mut v => h.holds(mut v); h.trailing(mut v) }
```

```blood
pub fn Header.holds<Msg>(h: Header, mut v: ui.View<Msg>)
```

### vein.bare.Header.crosses

Inside a box that `holds`: two titles in one place would be one blot, so the old one has gone before the new one
shows.

```blood
v.col("words", ui.Box {}) { mut v => h.crosses(mut v); vein.text(mut v, e, "title", "Trails", .Headline, .Primary) }
```

```blood
pub fn Header.crosses<Msg>(h: Header, mut v: ui.View<Msg>)
```

### vein.bare.Header.back_key

The way back, drawn by you in the box `b`: pressed by touch, mouse and keyboard, said as `words` by a screen reader
and given to Android's Back. Its focus ring has corners of `round`. Nothing where there is no way back (`h.back`).

```blood
h.back_key(mut v, e, ui.Box.fixed(44.0, 44.0), "Back", 8.0) { mut v, move s =>
    v.system_symbol("icon", "chevron.backward", 24.0, 17.0, ui.FACE_MEDIUM, .Color { color: e.color(if s.pressed { .Secondary } else { .Primary }) })
}
```

```blood
pub fn Header.back_key<Msg>(h: Header, mut v: ui.View<Msg>, e: vein.Env, b: ui.Box, words: str, round: f32, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.Header.leading

What the page says of `vein.leading`, placed in the open box.

```blood
h.leading(mut v)
```

```blood
pub fn Header.leading<Msg>(h: Header, mut v: ui.View<Msg>)
```

### vein.bare.Header.trailing

What the page says of `vein.trailing`, placed in the open box: the page's actions.

```blood
h.trailing(mut v)
```

```blood
pub fn Header.trailing<Msg>(h: Header, mut v: ui.View<Msg>)
```

### vein.bare.Header.has_foot

Whether the page says anything of `vein.foot`.

```blood
if h.has_foot(v) { v.col("foot", ui.Box {}) { mut v => h.foot(mut v) } }
```

```blood
pub fn Header.has_foot<Msg>(h: Header, v: ui.View<Msg>) -> bool
```

### vein.bare.Header.foot

What the page says of `vein.foot`, placed in the open box.

```blood
h.foot(mut v)
```

```blood
pub fn Header.foot<Msg>(h: Header, mut v: ui.View<Msg>)
```

### Place

Where a layer's panel stands.

```blood
pub enum Place {
    /// In the middle of the window.
    Middle
    /// At the window's foot, up from below it: a sheet, a message.
    Foot
    /// Over the whole window.
    Window
    /// By what it opened from, such as the `vein.System.pressed` you kept: under it or over it, wherever there is room.
    /// It goes where that goes as the page scrolls or the window changes.
    By(ui.Rect)
}
```

### LayerSpec

How a layer is, beyond whether it is open.

```blood
pub struct LayerSpec {
    pub stands: vein.bare.Place = .Middle
    /// What cannot be reached behind it: `.All` for a sheet or a question, `.Touch` for a menu, `.Nothing` for a toast.
    pub holds: ui.Holds = .All
    /// Only the app closes it: a touch outside does nothing, a screen reader has no Dismiss, and a pull gives a little and
    /// lets go. Escape, Back and the reader's scrub still reach a `View.on_back` said in the block.
    pub kept: bool = false
    /// How `at` moves.
    pub motion: motion.Token = motion.SETTLE
    /// `at` still moves for someone who asked for less motion: for what only fades with it then.
    pub fades: bool = false
    /// A box the app declares after it with `ui.Style { overlay: true }` lies over it, such as a notice over a sheet.
    pub here: bool = false
    /// For a panel at the foot: how many points of it are seen where it rests first. A pull takes it on to all of it.
    /// 0: it has one height.
    pub half: f32 = 0.0
}
```

### Layer

What the block of a `layer` is told. It is asked only while the layer is open: what it drew last leaves by itself, so
follow `at` and do not read where it is.

```blood
pub struct Layer {
    /// From 0, gone, to 1, there, and back. For a panel at the foot it is how much of it is in sight, and a finger moves it.
    pub at: ui.Slide
    /// Goes to 1 with `at` and stays: for what happens only on the way in.
    pub came: ui.Slide
    /// How far a finger has pulled one over the whole window away, from 0 to 1.
    pub pulled: ui.Slide
    /// A finger pulls it.
    pub lifted: bool = false
    /// What it stands by, for a panel you place yourself: the rectangle of `.By`, or where the box it was opened
    /// `beside` was last seen, and the whole window without either. In `panel`'s block it is where that is now.
    pub from: ui.Rect
    /// They have just asked to leave: a touch outside, Escape, Back or a screen reader. For one whose open you keep in the
    /// view and not in your app.
    pub left: bool = false
    /// In `panel`'s block: the point of the panel it comes out of, as parts of its width and height.
    pub from_x: f32 = 0.5
    pub from_y: f32 = 0.5
    /// The layer's own box and its panel's: what is kept of it stands under them, however deep it is asked for.
    id: ui.Id = ui.Id.none()
    box: ui.Id = ui.Id.none()
    spec: vein.bare.LayerSpec
    /// Where the view holds the message that closes it.
    closed: Option<u32> = .None
    /// It was opened from a right-to-left place. Its tree reads that way too, so a box placed by the window's
    /// coordinates says `.LeftToRight` for itself, and what is in it says this again.
    rtl: bool = false
    window: ui.Size
    /// For a panel at the foot: its points in sight at 1, and the part of them where it rests first.
    full: f32 = 0.0
    share: f32 = 0.0
    /// The panel is held to a height, and no higher than `room`.
    held: bool = false
    /// It was opened `beside` a box.
    by_box: bool = false
    room: f32 = 0.0
    /// How much of a panel's foot lies under the home indicator.
    under: f32 = 0.0
    /// Something lifted out of it has left it: it is out of the way until that is let go.
    off: bool = false
}
```

### vein.bare.layer

Something that opens over the page while `open`, drawn by you: it lies on top of what opened before it, keeps the
keyboard and a screen reader in it and gives them back, and a touch outside, Escape, Android's Back and a screen
reader's Dismiss send `closed` (`.None` for one nothing sends), to the one on top only. Your app keeps `open`; once it
is false, what was drawn last goes with `at`.

What your block declares lies over the whole window: what is behind the panel as you like, and the panel with
`o.panel`, which puts it where `spec.stands` says, never past the window or under the keyboard.

`beside` is the key of a box declared just before, in the same box, that it opens from. It then stands by that box,
whatever `spec.stands` says, and `o.from` is where the box was last seen, scrolled, zoomed or turned.

It all reads the way the place that asked for it does. A box you place by the window's coordinates, such as by
`o.from`, gives itself `direction: .LeftToRight`, and what is in it `.RightToLeft`.

```blood
vein.bare.layer(mut v, e, "filters", s.open, .Some(.Closed), vein.bare.LayerSpec { stands: .Foot }) { mut v, move o =>
    let ground = v.style(ui.Style { bg: .Some(white), radius: 4.0, corners: .Rounded })
    o.panel(mut v, e, ui.Box { style: ground }) { mut v, move p =>
        p.pull(mut v)
        p.inside(mut v, ui.Box { pad: ui.Insets.all(20.0) }) { mut v => filters(mut v, e) }
    }
}
```

```blood
pub fn layer<Msg: std.Clone>(mut v: ui.View<Msg>, e: vein.Env, key: str, open: bool, move closed: Option<Msg>, spec: vein.bare.LayerSpec = vein.bare.LayerSpec {}, beside: str = "", body: |mut ui.View<Msg>, move vein.bare.Layer| -> ())
```

### vein.bare.Layer.rises

For a panel at the foot that you place yourself: says that `full` points of it are in sight at 1, and that it can rest
with `half` of them too. What it gives has `at` going from where it was seen to where it rests, also when the window
or `full` changes under it, and knows how far `pull` takes it. `panel` does this by itself.

```blood
let p = o.rises(mut v, 480.0)
v.follow(p.at, [ui.Stop { at: 0.0, y: 480.0 }, ui.Stop { at: 1.0 }])
```

```blood
pub fn Layer.rises<Msg>(o: vein.bare.Layer, mut v: ui.View<Msg>, full: f32, half: f32 = 0.0) -> vein.bare.Layer
```

### vein.bare.Layer.covers

Fills the box it is called in, unseen, and keeps a tap there from what lies under it: for a sheet's head, which the
body scrolls under. With `Layer.pull` in the same box a finger still moves the panel.

```blood
p.pull(mut v)
p.covers(mut v)
```

```blood
pub fn Layer.covers<Msg>(_: vein.bare.Layer, mut v: ui.View<Msg>)
```

### vein.bare.Layer.pull

The box this is called in pulls it away: a finger takes a panel at the foot down, and one over the whole window by
`pulled`. Let go below `away` of the way, it sends what closes it. A list in the box takes the finger in turns with it:
it scrolls to its top and then the panel comes, without lifting. `per` is how many points of the finger are all of the
way, the panel's height without it. A `kept` one gives a little and lets go.

```blood
p.pull(mut v)
```

```blood
pub fn Layer.pull<Msg>(o: vein.bare.Layer, mut v: ui.View<Msg>, per: f32 = 0.0, away: f32 = 0.5)
```

### vein.bare.Layer.panel

The panel, where `spec.stands` says: a box `b.w` wide and `b.h` high, or as high as what is in it, never past the
window, the system's bars or the keyboard, and a dialog to a screen reader unless the layer holds nothing. `b.style` is
its ground: make it in the layer's block. Your block draws what is in it, and is told where it comes out of, in
`from_x` and `from_y`. A panel at the foot goes up and down with `at` by itself.

What may be higher than the window goes in `p.inside`, which then scrolls.

```blood
o.panel(mut v, e, ui.Box { w: .Fixed(280.0), style: ground }) { mut v, move p =>
    v.follow(p.at, [ui.Stop { at: 0.0, opacity: 0.0, scale: 0.9 }, ui.Stop { at: 1.0 }])
    p.inside(mut v, ui.Box { pad: ui.Insets.all(16.0) }) { mut v => words(mut v, e) }
}
```

```blood
pub fn Layer.panel<Msg>(o: vein.bare.Layer, mut v: ui.View<Msg>, e: vein.Env, b: ui.Box, body: |mut ui.View<Msg>, move vein.bare.Layer| -> ())
```

### vein.bare.Layer.inside

In `panel`'s block, what is in the panel: it scrolls when the window has less room than it wants, and at the foot it
can be scrolled clear of the home indicator. `b` is the box around it, such as its padding and the gap between its
parts.

```blood
p.inside(mut v, ui.Box { gap: 8.0, pad: ui.Insets.all(16.0) }) { mut v => words(mut v, e) }
```

```blood
pub fn Layer.inside<Msg>(o: vein.bare.Layer, mut v: ui.View<Msg>, b: ui.Box, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.Layer.focus

The field declared last takes the keyboard as the layer opens.

```blood
o.focus(mut v)
```

```blood
pub fn Layer.focus<Msg>(_o: vein.bare.Layer, mut v: ui.View<Msg>)
```

### vein.bare.Layer.tells

Says `words`, just written, to a screen reader as they come up, for a layer that holds nothing: nothing else tells
whoever cannot see it that it is there. `kind` is what it is besides, such as "warning", and an `urgent` one cuts in.

```blood
o.tells(mut v, "Saved", "", false)
```

```blood
pub fn Layer.tells<Msg>(_o: vein.bare.Layer, mut v: ui.View<Msg>, words: str, kind: str, urgent: bool)
```

### Held

What a held finger, or the keys that ask for a context menu, did to a box: what opens a layer from it.

```blood
pub enum Held {
    No
    /// A finger has rested on it, and where it is.
    Began(ui.Rect)
    /// The finger is still down.
    On
    /// The finger is up.
    Let
    /// The finger went on and took the thing with it.
    Taken
    /// Asked for by the Menu key, Shift+F10 or Control-Return, and where it is.
    Keys(ui.Rect)
}
```

### vein.bare.held

What a held finger did to the box this is called in, to open something from it. With `slides` the finger may go on
into what opens and let go there, as into a menu. Without `keys` the keys that ask for a context menu are left to
whatever else answers them.

```blood
if vein.bare.held(mut v) is .Began(at) { v.answer(.Peek(at)) }
```

```blood
pub fn held<Msg>(mut v: ui.View<Msg>, slides: bool = false, keys: bool = true) -> vein.bare.Held
```

### ListTap

What the keys of a `list` ask for. `List.follow` does the sums for where they are, or do your own.

```blood
pub enum ListTap {
    /// The keys go to line `i`.
    To(u64)
    /// A letter was typed: the next line that begins with it.
    Type(u32)
    /// Return on line `i`.
    Pick(u64)
    /// Space on line `i`.
    Toggle(u64)
    /// Shift and an arrow: line `i` is chosen too. Only with `many`.
    Extend(u64)
    /// Choose all. Only with `many`.
    All
}
```

### ListKeys

Who has the keyboard: the list, or a text field over it that keeps it, as a combobox's, where only Up, Down and
Return are the list's.

```blood
pub enum ListKeys {
    List
    Field
}
```

### ListSpec

`many` is for a list of which several can be chosen. `dim` is how faint it all is while disabled. Without `counts` a
screen reader hears only a line's words, and that a chosen one is: for lines that do something, as a menu's. Where
such lines have checkmarks, `ticks` has it hear of the others that they can be chosen.

```blood
pub struct ListSpec { pub many: bool = false, pub keys: ListKeys = .List, pub dim: f32 = 1.0, pub counts: bool = true, pub ticks: bool = false }
```

### List

Where the keys are: your app keeps it, and says what else is chosen.

```blood
pub struct List { pub at: Option<u64> = .None }
```

### vein.bare.List.follow

Takes the keys where `t` says, among the lines that say `words`, one for each.

```blood
.Files(t) => s.list.follow(t, s.names.view_of())
```

```blood
pub fn List.follow(mut l: List, t: ListTap, words: [str])
```

### Lines

The lines of a `list` or of `lines`, handed to your block: make each with `l.line`.

```blood
pub struct Lines {
    /// How many there are.
    pub count: u64
    /// The line the keys are on, if your app keeps one.
    pub at: Option<u64>
    pub disabled: bool
    /// Whether a screen reader hears each line's place, and of one that is not chosen that it can be.
    counts: bool
    ticks: bool
    /// The list's own scope, under which each line is told apart, and the stop that has the keys.
    id: ui.Id
    keys: ui.Id
    /// How many times the keys have moved, so that the line they come to is brought into view, and whether they did
    /// just now.
    turn: u64
    moved: bool
}
```

### vein.bare.list

`count` lines that the arrow keys, Home, End, Return, Space and typed letters go through. `at` is the line they are
on, kept by your app, which gets a `ListTap` from `send`; with `.None` the keyboard's own focus is the line and
only the arrow keys move it, as in a menu. Your block draws all of it, and may be a `v.lazy`.

Your own `v.key` in the block wins over the list's, and while a text field in the list has the keyboard the list
leaves the keys to it.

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
```

```blood
pub fn list<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, count: u64, at: Option<u64>, send: |ListTap| -> Msg, spec: ListSpec = ListSpec {}, body: |mut ui.View<Msg>, move Lines| -> ())
```

### vein.bare.line_keys

The keys of `count` lines, from line `at`: Up, Down, Home, End, Return and Space, and with `many` Shift with an arrow
and Cmd+A. They are heard while nothing has the keyboard, or something declared since `mark` (a `v.declared()` asked
before the lines) that takes no words. A `list` has them; call it for lines of your own that are kept otherwise, as
a tree's. `.None` for `at`: Down goes to the first line and Up to the last. `then` is where the keyboard goes.

```blood
let mark = v.declared()
files(mut v, e)
vein.bare.line_keys(mut v, e, mark, names.len(), s.at, { t => .Files(t) })
```

```blood
pub fn line_keys<Msg>(mut v: ui.View<Msg>, e: vein.Env, mark: u64, count: u64, at: Option<u64>, send: |ListTap| -> Msg, many: bool = false, then: ui.Id = ui.Id.none())
```

### vein.bare.keys_under

The keys of lines that open under a text field, which keeps the keyboard, as a combobox's suggestions do: Up and Down
go through `count` of them, round at the ends, Return picks line `at` and Escape sends `away`. Call it while they are
open. A `list` with `keys: .Field` does the same for lines that stay, without going round.

```blood
if s.open { vein.bare.keys_under(mut v, names.len(), s.at, { t => .Names(t) }, .Close) }
```

```blood
pub fn keys_under<Msg>(mut v: ui.View<Msg>, count: u64, at: u64, send: |ListTap| -> Msg, move away: Msg)
```

### vein.bare.lines

`count` lines that the arrow keys move the keyboard through, as a menu's: your app keeps nothing of where they are,
and Return and Space press the one that has the keyboard. `spec.many` and `spec.keys` say nothing here.

```blood
vein.bare.lines(mut v, e, "sorts", ui.Box {}, names.len()) { mut v, move l =>
    for i in 0..names.len() {
        v.stack_ix(i, ui.Box { h: .Fixed(32.0) }) { mut v =>
            let _ = l.line(mut v, e, i, names[i], chosen == i, .Choose(i))
            v.row("words", ui.Box { h: .Fill, align: .Center }) { mut v =>
                v.read_once()
                vein.span(mut v, e, "name", names[i], .Body, .Primary)
            }
        }
    }
}
```

```blood
pub fn lines<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, count: u64, spec: ListSpec = ListSpec {}, body: |mut ui.View<Msg>, move Lines| -> ())
```

### vein.bare.Lines.lazy

The lines as a `View.lazy` list, when there are many: only those near the screen are made, and the page goes to the
line the keys come to, however far that is. `guess` is about how high a line is.

```blood
vein.bare.list(mut v, e, "files", ui.Box {}, names.len(), s.list.at, { t => .Files(t) }) { mut v, move l =>
    l.lazy(mut v, "lines", 32.0) { mut v, i => file_line(mut v, e, l, i) }
}
```

```blood
pub fn Lines.lazy<Msg>(l: Lines, mut v: ui.View<Msg>, key: str, guess: f32, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.bare.Lines.stop

The stop of line `i`, for what asks about one before it is made, such as a mark that lies under all the lines.

```blood
let lit = v.is_hovered(l.stop(i))
```

```blood
pub fn Lines.stop(l: Lines, i: u64) -> ui.Id
```

### vein.bare.Lines.line

Makes the `v.stack` this is called in line `i`: a press of all of it sends `msg`, under what you draw in it after,
which begins with `v.read_once()` where it says `words` again. A screen reader says `words`, whether it is `chosen`
and its place among them. `s.on` is `chosen` and `s.active` says that the keys are on it.

```blood
let s = l.line(mut v, e, i, names[i], chosen == i, .Choose(i))
```

```blood
pub fn Lines.line<Msg>(l: Lines, mut v: ui.View<Msg>, e: vein.Env, i: u64, words: str, chosen: bool, move msg: Msg) -> State
```

### Swept

What a finger that slides over lines is doing: see `sweep`.

```blood
pub struct Swept {
    /// The line it is on.
    pub on: Option<u64>
    /// The one it has just let go on.
    pub let_go: Option<u64>
}
```

### vein.bare.sweep

A finger that slides over lines and lets go on one, as in a menu: it may be the finger whose holding opened them, and
lifting it where it rested chooses nothing. `area` is where the lines lie in the window and `ends` how far down it
each ends. Call it in a box that holds them, and in every draw while they are up. It ticks as it comes to another
line. Which of them are disabled is yours to know. Lines that scroll keep the finger: do not sweep those.

```blood
let area = v.where_is(v.scope_id().child("sorts"), ui.Rect.zero())
let swept = vein.bare.sweep(mut v, area, [32.0, 64.0, 96.0])
if swept.let_go is .Some(i) { v.answer(.Choose(i)) }
```

```blood
pub fn sweep<Msg>(mut v: ui.View<Msg>, area: ui.Rect, ends: [f32]) -> Swept
```

### PagesSpec

How the pages lie and turn.

```blood
pub struct PagesSpec {
    /// The width of a page, or 0 for all there is. Pages of a width of their own lie several in sight, as a strip of
    /// photos, and a flick goes as far as it is worth.
    pub width: f32 = 0.0
    pub gap: f32 = 12.0
    /// How much of the neighbouring pages shows at the sides, so that a person sees there is more; 0 is none.
    pub peek: f32 = 0.0
    /// A mouse's ordinary wheel, up and down, turns them too, and at the last page either way scrolls what they are in
    /// as ever. Without it only a wheel that goes sideways does (tilted, or with Shift): pages in a page that scrolls
    /// would otherwise stop it under the mouse.
    pub wheel_turns: bool = false
    /// What a screen reader says for the page shown, in place of "Page 2 of 5": "Photo 2 of 5".
    pub said: str = ""
}
```

### Paging

The pages, handed to your block: `p.pages` declares them and `p.page` says how one stands, for marks of your own.

```blood
pub struct Paging {
    /// Where the pages stand, counted in pages: 1.5 is half way from the second to the third. Follow it with
    /// `View.follow`, as for a picture that moves at another pace. Your block is not drawn on the way.
    pub at: ui.Slide
    /// The page your app says is shown.
    pub chosen: u64
    pub count: u64
    /// Where `p.pages` says how wide it came out.
    wide: ui.Slide
    width: f32
    gap: f32
    peek: f32
    /// A screen reader is on.
    read: bool
    /// `PagesSpec.wheel_turns`.
    wheel: bool
}
```

### vein.bare.pages

One page at a time of `count`, `at` the one your app says is shown, drawn by you in a box `b`. A finger turns them,
and two fingers on a trackpad, a push to a page; so do a wheel (see `PagesSpec.wheel_turns`), the arrow keys with the
keyboard on them and a screen reader, which is told "Page 2 of 5" and comes to each page in turn, the pages following.
Right to left the next page lies to the left, as in Photos, and what follows `p.at` yourself goes that way too; with
`wheel_turns` they stay left to right.
`send` gets the page that was turned to. What is pressed on a page keeps its own taps.

Where a page fills its place, the finger moves it and what `p.page` draws with no `draw` until it lets go.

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
```

```blood
pub fn pages<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, count: u64, at: u64, send: |u64| -> Msg, spec: PagesSpec = PagesSpec {}, body: |mut ui.View<Msg>, move Paging| -> ())
```

### vein.bare.Paging.pages

The pages of `vein.bare.pages`, in a box `b` as high as you make it: `body` draws page `i`. Only those in sight and
one more on each side are drawn, so `count` may be all the weeks of a century.

```blood
pub fn Paging.pages<Msg>(p: Paging, mut v: ui.View<Msg>, b: ui.Box, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.bare.Paging.page

How page `i` stands, for a mark of your own: a dot, a bar, a picture of the page. `m.on` is the page shown, and what
`m.reached` and `m.unreached` declare fades from one mark to the next with the pages, with no `draw`.

```blood
let m = p.page(i)
m.unreached(mut v) { mut v => bar(mut v, faint) }
m.reached(mut v) { mut v => bar(mut v, ink) }
```

```blood
pub fn Paging.page(p: Paging, i: u64) -> State
```

### PaletteLine

One line of what a palette found: a heading, or a command.

```blood
pub struct PaletteLine {
    pub head: bool
    /// The heading, or the command's name.
    pub words: str
    pub detail: str = ""
    pub symbol: str = ""
    pub keys: str = ""
    pub disabled: bool = false
}
```

### Finding

What a palette shows now, and what its field and rows send: see `palette`.

```blood
pub struct Finding<Msg> {
    pub open: bool
    pub busy: bool
    /// The words in the field.
    pub typed: str
    /// The lines, headings and all, in the order they stand.
    pub lines: Vec<PaletteLine> = []
    /// How many of them are commands, and which of those is chosen.
    pub count: u64 = 0
    pub on: u64 = 0
    /// The further list that shows: its name and what its empty field says. "" without one.
    pub title: str = ""
    pub hint: str = ""
    /// What closes the palette.
    pub close: Msg
    asked: u64 = 0
    presses: Vec<Msg> = []
    takes: Vec<Msg> = []
    /// Return and Backspace, each only where it does something.
    enter: Vec<Msg> = []
    back: Vec<Msg> = []
    page: Vec<Msg> = []
}
```

### vein.bare.palette

Everything a command palette does but its look. Call it once in `draw`, where `vein.palette` would stand: it binds
the keys of every command and cmd+k, searches what `state.typed` asks for, and hands back what to show. `state` and
`list` are those of `vein.palette`, and `Palette.follow` follows what `send` makes.

Draw it in a `vein.bare.layer` that is open while `state.open` and closes with `p.close`: the field with `p.field`,
the lines with `p.rows`, and all around them what you like.

```blood
let p = vein.bare.palette(mut v, e, s.palette, s.commands(), { move t => .Palette(t) })
vein.bare.layer(mut v, e, "find", p.open, .Some(p.close.clone())) { mut v, move o =>
    let ground = v.style(ui.Style { bg: .Some(e.card(v)), radius: 8.0 })
    o.panel(mut v, e, ui.Box { w: .Fixed(360.0), pad: ui.Insets.all(8.0), style: ground }) { mut v, move _ =>
        p.field(mut v, "Search", ui.FieldSpec { h: .Fixed(40.0) }, { move words => .Palette(.Typed(move words)) })
        p.rows(mut v, e, 320.0, { i => 36.0 }) { mut v, i, move s =>
            vein.text(mut v, e, "words", p.lines[i].words, if s.on { .Headline } else { .Body }, .Primary)
        }
    }
}
```

```blood
pub fn palette<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, state: vein.Palette<Msg>, list: [vein.Command<Msg>], send: |move vein.PaletteTap<Msg>| -> Msg) -> Finding<Msg>
```

### vein.bare.Finding.leave

What leaves a further list for the one before, for a chip that names it: `.None` in the first.

```blood
pub fn Finding.leave<Msg: std.Clone>(p: Finding<Msg>) -> Option<Msg>
```

### vein.bare.Finding.field

The field, with what it does while the palette is up: it takes the keyboard, Backspace in it while empty leaves a
further list, the way back does the same, cmd+k closes, and a screen reader is told what is chosen as it is typed.
`typed` makes `.Typed` of what is in it. `look.h` should be set. The arrows and Return are `rows`'.

```blood
p.field(mut v, "Search", ui.FieldSpec { h: .Fixed(40.0) }, { move words => .Palette(.Typed(move words)) })
```

```blood
pub fn Finding.field<Msg: std.Clone + std.Storable>(p: Finding<Msg>, mut v: ui.View<Msg>, e: vein.Env, hint: str, look: ui.FieldSpec, typed: |move str| -> Msg)
```

### vein.bare.Finding.rows

The lines, in a box `high` points high that scrolls, with all that makes them a list under the field: Up and Down go
round, Return and a press choose, the mouse takes the choice when it moves, and the chosen one stays in sight.
`tall(i)` is how high `lines[i]` is, and `line` draws it: a heading where `lines[i].head`, else a command, with
`s.on` for the chosen one. It draws nothing while there are no lines: say so yourself where `p.count` is 0.

```blood
p.rows(mut v, e, 320.0, { i => 36.0 }) { mut v, i, move s => command(mut v, e, p.lines[i].words, s.on) }
```

```blood
pub fn Finding.rows<Msg: std.Clone + std.Storable>(p: Finding<Msg>, mut v: ui.View<Msg>, e: vein.Env, high: f32, tall: |u64| -> f32, line: |mut ui.View<Msg>, u64, move State| -> ())
```

### vein.bare.matched

Where the letters that were typed stand in `words`, as runs of a first letter and how many: what a row shows in
stronger ink. Empty when they are not all there.

```blood
let runs = vein.bare.matched(p.lines[i].words, p.typed)
```

```blood
pub fn matched(words: str, typed: str) -> Vec<(u64, u64)>
```

### PressSpec

What a press does besides being pressed. `give` is how much of its size it loses under a finger, `dim` how faint it
is while disabled. `on` makes it one that is chosen or not, as a filter is, and a screen reader says so. With `lit`
its ground fills with that color under a finger and fades once it is up. A screen reader says `hint` after the words:
what the press does, where the words do not.

`sinks` is how many points what you draw goes down under a finger, on `theme.motion.touch`. `painter` draws the ground
under it in `App.paint`, told `index`; in `vein.moves` it also hears of the finger and the mouse by the clock, for a glow,
a glint or sparks. One that is `refused` shakes its head under a finger: the message is sent all the same, so that your
app can say why, unless it is disabled too, when nothing is.

```blood
pub struct PressSpec {
    pub give: f32 = 0.0
    pub dim: f32 = 1.0
    pub on: Option<bool> = .None
    pub lit: Option<ui.Color> = .None
    pub hint: str = ""
    pub sinks: f32 = 0.0
    pub painter: u32 = 0u32
    pub index: u64 = 0u64
    pub refused: bool = false
}
```

### vein.bare.press

Anything that can be pressed, drawn by you: touch, mouse, keyboard, the focus ring and what a screen reader says
come with it. `words` is what a screen reader says; what you write inside that is in them is not said twice, and
buttons inside work by themselves. `b` is the box around what you draw, as high as its content unless it says
otherwise; `b.style` is the ground that is pressed, which the focus ring follows and the mouse tints.

```blood
let ground = v.style(ui.Style { bg: .Some(ui.Color.from_rgb(0x222222u32, 1.0)), radius: 4.0 })
vein.bare.press(mut v, e, "go", "Start the run", ui.Box { pad: ui.Insets.all(12.0), style: ground }, .Start) { mut v, move s =>
    vein.span(mut v, e, "label", if s.pressed { "GO!" } else { "Start the run" }, .Headline, .White)
}
```

```blood
pub fn press<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, move msg: Msg, spec: PressSpec = PressSpec {}, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.State.paint

Has `painter` draw on the box that is open, told how the thing is and `index`: one look for a press, a place of a choice,
a step and a switch of your own. In `vein.moves` it hears of the finger and the mouse by the clock. `look` is the style
the box has where nothing is painted.

```blood
c.option(mut v, e, i, names[i], ui.Box.fixed(100.0, 44.0)) { mut v, move s =>
    s.paint(mut v, e, vein.moves(KEY), if s.on { 1 } else { 0 })
    vein.span(mut v, e, "name", names[i], .Body, .Primary)
}
```

```blood
pub fn State.paint<Msg>(s: State, mut v: ui.View<Msg>, e: vein.Env, painter: u32, index: u64 = 0u64, look: ui.StyleId = ui.StyleId.none())
```

### AreaSpec

What an area that is pressed says besides its words. `on` makes it one that is chosen or not, `switch` one that is on
or off, and `hint` is said after the words. With `many` it is one of a set, `on` whether it is picked, and `many`
whether several can be. With `busy` it waits: nothing to press, and said as loading. `off` is whether it takes no
press, which without it is what the `vein.Env` says.

```blood
pub struct AreaSpec { pub on: Option<bool> = .None, pub switch: Option<bool> = .None, pub many: Option<bool> = .None, pub hint: str = "", pub busy: bool = false, pub off: Option<bool> = .None }
```

### vein.bare.press_area

What is pressed, as one box of the one that is open, where `press` is a box too many: you draw under it and over it
yourself. `words` is what a screen reader says and, in a style that shows them, what stands on it. `look` is the style
of its ground, which the focus ring follows. `View.follow_last` after it moves it, by the `press` of `press_state`.
While it takes no press it is its shape alone, which a screen reader hears dimmed.

```blood
v.stack("go", ui.Box.fixed(44.0, 44.0)) { mut v =>
    let s = vein.bare.press_state(mut v, e, "key")
    v.col("face", ui.Box { w: .Fill, h: .Fill, style: ground }) { mut v => v.decorative(); v.follow(s.press, shrink) }
    vein.bare.press_area(mut v, e, "key", "Add a bed", .Fill, .Fill, v.style(e.unseen()), .Add)
}
```

```blood
pub fn press_area<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, w: ui.Sizing, h: ui.Sizing, look: ui.StyleId, move msg: Msg, spec: AreaSpec = AreaSpec {})
```

### vein.bare.also_says

What was declared last also says this, of an `AreaSpec`'s `on`, `switch`, `many` and `hint`: for a button that is
already made, such as the page you are on among others.

```blood
vein.button(mut v, e, "page", "3", .Page(2))
vein.bare.also_says(mut v, vein.bare.AreaSpec { on: .Some(true), hint: "Page 3" })
```

```blood
pub fn also_says<Msg>(mut v: ui.View<Msg>, spec: AreaSpec)
```

### vein.bare.press_state

How the area `key` of the box that is open is, for what you draw around it: ask before you declare it, where its
ground depends on the answer. `s.press` is the live number that goes to 1 under a finger.

```blood
pub fn press_state<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str) -> State
```

### vein.bare.hold

A press that is held, in the box that is open, as a walkie-talkie's key is: `starts` is sent as a finger has held it,
`ends` when it lets go, and the keyboard stays up under it. With `msg` a tap sends that instead; without, and with
both ends, a tap turns it on and the next turns it off, and a screen reader hears a switch. With no `words` there is
nothing to press. `s.pressed` is whether a finger is on it, and `s.on` whether it is running: held, or turned on by a
tap. One that is disabled while a finger holds it lets go, and sends `ends`.

```blood
v.stack("talk", ui.Box.fixed(56.0, 56.0)) { mut v =>
    let s = vein.bare.hold(mut v, e, "go", "Talk", v.style(e.unseen()), .None, .Some(.Talk), .Some(.Done))
    v.col("in", ui.Box { w: .Fill, h: .Fill, align: .Center, justify: .Center }) { mut v =>
        v.decorative()
        vein.span(mut v, e, "say", if s.on { "Listening" } else { "Talk" }, .Headline, .Primary)
    }
}
```

```blood
pub fn hold<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, look: ui.StyleId, msg: Option<Msg>, starts: Option<Msg>, ends: Option<Msg>, spec: AreaSpec = AreaSpec {}) -> State
```

### vein.bare.takes_drops

The box this is called first in takes files, words and links that are dragged onto it: `kinds` as `files.pick` names them, plus
"public.plain-text" and "public.url". `send` gets what was let go. `s.at` is 1 while something it takes is held over
it, -1 while something it refuses is, and 0 otherwise, for `View.follow`. For a press as well, for the picker, put a
`press_area` over what you draw.

```blood
v.stack("photos", ui.Box { h: .Fixed(120.0) }) { mut v =>
    let s = vein.bare.takes_drops(mut v, e, ["public.image"], { move got => .Added(move got.files) })
    v.col("glow", ui.Box { w: .Fill, h: .Fill, style: glow }) { mut v => v.decorative(); v.follow(s.at, lit) }
    vein.bare.press_area(mut v, e, "open", "Choose photos", .Fill, .Fill, v.style(e.unseen()), .Pick)
}
```

```blood
pub fn takes_drops<Msg>(mut v: ui.View<Msg>, e: vein.Env, kinds: [str], send: |move ui.Dropped| -> Msg) -> State
```

### vein.bare.shortcut

A shortcut as `vein.chord` reads it, "cmd+s" or "shift+opt+k", heard wherever the keyboard is while this is
declared: what `vein.commands` binds each of its commands with, and a menu the keys of its lines. An alert or a sheet
over the page holds it back. Where `keys` names no key, nothing is bound.

```blood
vein.bare.shortcut(mut v, "cmd+s", .Save)
```

```blood
pub fn shortcut<Msg>(mut v: ui.View<Msg>, keys: str, move msg: Msg)
```

### vein.bare.shows_copied

Whether the check mark of a copy button shows, in the box that is open: for two seconds after `copied` changes, as
`vein.Copied` counts. Each copy starts them again.

```blood
pub fn shows_copied<Msg>(mut v: ui.View<Msg>, copied: u64) -> bool
```

### RangeSpec

What a `range` is besides its value. `thumb` is how wide your thumb is, in points: the finger keeps to its middle,
and it goes as far as the box is wide, less that. With `drawn` `draw` runs while it moves and `s.pos` says where it
is, for what you paint yourself. `keeps_direction` keeps it from the left in a right-to-left app, as the time line of a
player. `said` is what a screen reader takes the value for, such as "12 °C"; without it, the percent. `dim` is how
faint it is while disabled. `by` is how far a key or a screen reader's step goes, for a range without steps whose
hundredth is too fine, such as a hue's 36th: the finger is not held to it.

```blood
pub struct RangeSpec {
    pub range: vein.Range = vein.Range {}
    pub thumb: f32 = 28.0
    pub drawn: bool = false
    pub keeps_direction: bool = false
    pub said: str = ""
    pub dim: f32 = 1.0
    pub by: f32 = 0.0
}
```

### vein.bare.range

A slider drawn by you: a finger or the mouse on it or beside it, the arrow keys, what a screen reader says and how it
steps, a knock at the ends and a tick at each step. `send` gets the new value; your app keeps it. `b` is the box the
finger works in, as wide as it is, and what you draw stands on top of itself in it.

In your block `s.thumb(mut v)` says which box moves, declared at the start of the box, and `s.fill(mut v)` which one
grows with it.

```blood
vein.bare.range(mut v, e, "volume", "Volume", ui.Box { h: .Fixed(44.0) }, s.volume, { x => .Volume(x) }) { mut v, move s =>
    v.col("knob", ui.Box { w: .Fixed(28.0), h: .Fill, justify: .Center }) { mut v =>
        s.thumb(mut v)
        vein.shape(mut v, "dot", .Fixed(28.0), .Fixed(28.0), e.color(.Accent), .Capsule, 0.0)
    }
}
```

```blood
pub fn range<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, value: f32, send: |f32| -> Msg, spec: RangeSpec = RangeSpec {}, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.progress

A value that is only read, from 0 to 1, drawn by you: a progress bar of your own. A screen reader hears `words` and
how far it is as one thing, so words of yours that say the same are `v.decorative()`. `b` is the box around what you
draw. `s.at` glides to the value with no `draw`, `s.fill(mut v)` makes a box grow with it, right to left too, and
`s.pos` is the value in a `draw`.

```blood
vein.bare.progress(mut v, e, "up", "Upload", ui.Box { h: .Fixed(8.0), style: track }, s.done) { mut v, move s =>
    v.col("fill", ui.Box { w: .Fixed(0.0), h: .Fill, style: blue }) { mut v => s.fill(mut v) }
}
```

```blood
pub fn progress<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, value: f32, body: |mut ui.View<Msg>, move State| -> ())
```

### Steps

The two steps of a `stepper`, for your block to place where it wants them.

```blood
pub struct Steps {
    pub value: i64 = 0
    less: State
    more: State
    less_words: str
    more_words: str
}
```

### vein.bare.stepper

A number that goes up and down by steps, drawn by you: a press on a step, holding it to repeat, the keyboard and
what a screen reader says ("Decrement words", "Increment words"). `send` gets the new value; your app keeps it. At an
end its step is disabled. `b` is the box around both.

In your block `st.less(mut v, box) { .. }` and `st.more(mut v, box) { .. }` are the two steps, wherever you put
them, each told how it is.

```blood
vein.bare.stepper(mut v, e, "guests", "Guests", ui.Box { w: .Fixed(96.0) }, s.guests, { n => .Guests(n) }) { mut v, move st =>
    v.row("steps", ui.Box { gap: 8.0 }) { mut v =>
        st.less(mut v, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "−", s.pressed) }
        st.more(mut v, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "+", s.pressed) }
    }
}
```

```blood
pub fn stepper<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, value: i64, send: |i64| -> Msg, spec: vein.StepSpec = vein.StepSpec {}, body: |mut ui.View<Msg>, move Steps| -> ())
```

### vein.bare.Steps.less

The step down: a box of your own that is pressed, held to repeat, and told how it is.

```blood
st.less(mut v, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "−", s.pressed) }
```

```blood
pub fn Steps.less<Msg>(st: Steps, mut v: ui.View<Msg>, e: vein.Env, b: ui.Box, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.Steps.more

The step up, as `less`.

```blood
st.more(mut v, e, ui.Box.fixed(44.0, 44.0)) { mut v, move s => sign(mut v, e, "+", s.pressed) }
```

```blood
pub fn Steps.more<Msg>(st: Steps, mut v: ui.View<Msg>, e: vein.Env, b: ui.Box, body: |mut ui.View<Msg>, move State| -> ())
```

### Spot

What is at a place of a drawing that is read: the step there, and in `still` the area it stays that step in, from the
box's left and top, so that `draw` runs again only past it. With `on` false a mouse reads nothing there, as off the
round of a pie: a finger still does.

```blood
pub struct Spot { pub step: u64, pub still: Option<ui.Rect> = .None, pub on: bool = true }
```

### vein.bare.read

Reads a drawing along: the step a finger has slid to, a mouse is over, or the arrows and a screen reader have come
to, and `.None` with none; and whether it is those last that read, for you to `View.announce` it then. Draw the
marker and the words yourself. Nothing of it is sent to your app, and `draw` runs only when the step changes.

Call it first in the box that is read, in every draw. `pick` says what is at a place, from the box's left and top,
with `rect` the box on screen. The steps go from `first` up to `count`. `how` is the finger's slide. Left and Right
go one step, Home and End to the first and the last, and Escape lets go; each new step under a finger is felt. A
screen reader finds the box as `words`, where you say any, and swipes up and down through the steps.

```blood
v.col("week", ui.Box {}) { mut v =>
    let (at, keyed) = vein.bare.read(mut v, "Week", 0u64, 7u64, .Sideways) { x, _y, rect => .Some(vein.bare.Spot { step: (x / rect.w * 7.0).to_u64() }) }
    let day = at ?? 6u64
    if keyed && at is .Some(_) { v.announce(names[day].clone()) }
    vein.text(mut v, e, "day", names[day], .Headline, .Primary)
}
```

```blood
pub fn read<Msg>(mut v: ui.View<Msg>, words: str, first: u64, count: u64, how: ui.Pan, pick: |f32, f32, ui.Rect| -> Option<vein.bare.Spot>) -> (Option<u64>, bool)
```

### vein.bare.read_back

The history behind what is read, for a drawing wider than its box: a sideways drag moves `at`, how far back it
stands out of `most`, for `View.follow` to show, a flick glides on, and `draw` runs again only as the finger passes
half of `wide` from where it last ran. Read such a drawing by a held finger (`.Hold`). `.0` says that a finger drags
it now; `.1`, once, where it comes to rest as the finger leaves.

```blood
let (dragged, rests) = vein.bare.read_back(mut v, off, wide_all - wide, wide)
```

```blood
pub fn read_back<Msg>(mut v: ui.View<Msg>, at: ui.Slide, most: f32, wide: f32) -> (bool, Option<f32>)
```

### vein.bare.reorder

Rows that change places, drawn by you. Hold one until it lifts, then drag it; the others make room on springs and
your app hears only what was decided. The springs and the knocks are `Theme.feel`'s. A screen reader has "Move up" and "Move down" on every row, and with the
keyboard in a row Option+Up and Option+Down move it.

`send` gets the place a row came from and the place it goes to: `vein.move_item(mut s.items, from, to)`. Your block
draws row `i`, and is told in `s` how it is: `s.lifted` while it is carried or on its way to its place, `s.value`
from 0 to 1 as it comes up into the hand, `s.active` while any row is up, `s.focused` while the keyboard is on it.

```blood
vein.bare.reorder(mut v, e, "steps", s.steps.len(), { from, to => .Move(from, to) }) { mut v, i, move s =>
    let ground = v.style(ui.Style { bg: .Some(if s.lifted { raised } else { page }) })
    v.col("step", ui.Box { pad: ui.Insets.all(16.0), style: ground }) { mut v =>
        vein.span(mut v, e, "words", s.steps[i], .Body, .Primary)
    }
}
```

```blood
pub fn reorder<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, count: u64, send: |u64, u64| -> Msg, body: |mut ui.View<Msg>, u64, move State| -> ())
```

### Carried

What a row carried through a long list did just now.

```blood
pub enum Carried {
    Lifted
    /// It went past another row, which made room.
    Crossed
    /// It was let go: `.Some` where it is to move.
    Dropped(Option<ui.ListMove>)
}
```

### vein.bare.carry_row

Picks up and carries the row `key` of a list laid out by `View.list_place`, however long: call it in the row, with the
list's own id and shape. `how` is `.Lift` for a row that is held first, `.Any` for a grip. The rows make room by
themselves, the page follows at its edges, and on `.Dropped` your app moves the row. For a short list of your own
boxes, `reorder` needs none of this.

```blood
if vein.bare.carry_row(mut v, e, list, shape, key, .Lift) is .Some(c) && c is .Dropped(.Some(m)) { v.answer(.Move(m)) }
```

```blood
pub fn carry_row<Msg>(mut v: ui.View<Msg>, e: vein.Env, list: ui.Id, shape: ui.ListShape, key: u64, how: ui.Pan) -> Option<Carried>
```

### ResizeSpec

What a `resize` is besides its size. `first` is what two presses, the Return key and a screen reader's press send, such
as the size it starts with, or 0 for you to read so. `said` is what a screen reader takes the size for, such as "40%".
With `below` the line lies flat, and a drag up or down changes a height.

```blood
pub struct ResizeSpec { pub first: f32 = 0.0, pub said: str = "", pub below: bool = false }
```

### vein.bare.resize

A divider drawn by you: a finger or the mouse drags it, two presses put the size back, the arrow keys and a screen
reader step it, and right to left it goes the other way. `at` is a `View.slide` of yours that holds the size in
points: it follows the finger, a little past `ends` too, so size what stands beside it by it. `send` gets the new
size once the finger leaves it or a key steps it, `ends.step` points at a time (24 without one); your app keeps it.
`b` is the box the finger works in. With no `words` it is for a finger and a mouse alone, as a second place to drag.

```blood
let at = v.slide("width", s.width)
v.row("split", ui.Box { h: .Fill }) { mut v =>
    v.col("side", ui.Box { w: .Fixed(v.slide_now(at).x) }) { mut v => vein.text(mut v, e, "files", "Files", .Body, .Primary) }
    vein.bare.resize(mut v, e, "bar", "Divider", ui.Box { w: .Fixed(12.0), h: .Fill }, at, vein.Range { min: 120.0, max: 400.0 }, { x => .Width(x) }) { mut v, move s =>
        vein.shape(mut v, "line", .Fixed(2.0), .Fill, e.color(if s.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
    }
}
```

```blood
pub fn resize<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, at: ui.Slide, ends: vein.Range, send: |f32| -> Msg, spec: ResizeSpec = ResizeSpec {}, body: |mut ui.View<Msg>, move State| -> ())
```

### SidebarPart

What a `sidebar` asks its block to draw.

```blood
pub enum SidebarPart {
    /// The column of places, beside the page or in the drawer: the box is the sidebar's width and the window's height.
    Places
    /// The page of the place with this number. The box lies beside the places, or over all of the window.
    Page(u64)
    /// The line on the sidebar's edge: the box is the strip that a finger or the mouse drags it by. `s.focused` says
    /// that the keys are on it.
    Divider
    /// What lies over the page behind the drawer: the box is the window. A press there puts the drawer away.
    Shade
}
```

### vein.bare.sidebar

A sidebar, drawn by you: it stands beside the page where there is room, and elsewhere it is a drawer that a finger
pulls out from the edge and puts away, that a press beside it, Escape and cmd+B close, and that a screen reader hears
as a dialog. Each place's `keys` choose it. Its edge is dragged to size it, and dragged well past `spec.min` it
closes. The arrow keys and a screen reader move the edge too: after the places stands a `vein.bare.resize` that says
how wide they are, and whose Return puts that back as `spec` has it. Your app keeps `side`, which has that width,
and passes what `send` got to `side.follow`, as with `vein.sidebar_view`.

Your block draws each `SidebarPart`, and `s` says how the sidebar stands: `s.on` that your app has it showing,
`s.open` that there is no room beside the page and it is a drawer, `s.pos` how much of it is there from 0 to 1 and
`s.at` the number that moves so, for a `View.follow`. For the divider `s.lifted` says that a finger holds the edge.

A place's row is a press that says which is chosen (`vein.bare.press` with `on`). The key that shows or hides the
places is yours, and `vein.sidebar_step` says what it sends. Of `spec`, `footer`, `button`, `button_symbol` and
`buttons` are `vein.sidebar_view`'s look, and say nothing here.

```blood
let places: Vec<vein.SidebarItem> = [vein.SidebarItem { words: "Inbox" }, vein.SidebarItem { words: "Sent" }]
vein.bare.sidebar(mut v, e, "side", places, s.side, vein.SidebarSpec {}, { t => .Side(t) }) { mut v, move s, move part =>
    if part is .Page(_) { vein.text(mut v, e, "words", "The page", .Body, .Primary) }
}
```

```blood
pub fn sidebar<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, places: Vec<vein.SidebarItem>, side: vein.Sidebar, spec: vein.SidebarSpec, send: |vein.SidebarTap| -> Msg, body: |mut ui.View<Msg>, move State, move SidebarPart| -> ())
```

### SplitPart

What a `split` asks its block to draw.

```blood
pub enum SplitPart {
    /// What column `i` holds, as the `column` of a `vein.split_view` gets it: the box is the column, or the screen.
    Page(u64)
    /// The line on a column's edge: the box is the strip that a finger or the mouse drags it by, and lies over both
    /// columns. `s.focused` says that the keys are on it.
    Divider
}
```

### vein.bare.split

The columns of an app, drawn by you: which of them stand, which one a narrow window shows and the swipe from the edge
that goes back, and the drag of an edge. Your app keeps `split` and passes what `send` got to `split.follow`, as with
`vein.split_view`.

The arrow keys and a screen reader move an edge too: after the column it ends stands a `vein.bare.resize` that says
how wide that column is, and whose Return puts it back as `spec` has it.

Your block draws each `SplitPart`. A page gets the `Env` of its column, for its own header, rows and keys: hand it to
them. For the divider, `s.lifted` says that a finger holds the edge, and `s.hovered(v)` that the mouse is over it.
In a narrow window the screens push as `vein.navigation_stack`'s do, on your theme's background and `pushed_dim`.

```blood
vein.bare.split(mut v, e, "mail", s.mail, vein.SplitSpec {}, { t => .Mail(t) }) { mut v, move e, move s, move part =>
    match part {
        .Page(i) => vein.text(mut v, e, "words", if i == 0 { "The list" } else { "The letter" }, .Body, .Primary)
        .Divider => vein.shape(mut v, "line", .Fixed(1.0), .Fill, e.color(if s.lifted { .Tint } else { .Tertiary }), .Sharp, 0.0)
    }
}
```

```blood
pub fn split<Msg: std.Storable, T: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, split: vein.Split<T>, spec: vein.SplitSpec, send: |vein.SplitTap| -> Msg, body: |mut ui.View<Msg>, move vein.Env, move State, move SplitPart| -> ())
```

### State

How the thing you draw is, with the same names in every behaviour of `vein.bare`. What is so is a `bool`; what moves
is a `ui.Slide`, so that `View.follow` moves, grows, fades and recolors your boxes by it with no `draw`, as
`board.CardAt` does for a grid. Your app owns every value: a behaviour keeps only what is passing, such as a finger.

```blood
pub struct State {
    /// On, ticked or chosen.
    pub on: bool = false
    /// A finger, the mouse or a key holds it.
    pub pressed: bool = false
    /// A finger carries it.
    pub lifted: bool = false
    /// The keyboard is here and it should show.
    pub focused: bool = false
    pub disabled: bool = false
    /// Waiting: see `Env.loading`.
    pub busy: bool = false
    /// A menu, a disclosure or an overlay is open.
    pub open: bool = false
    /// A field that says what is wrong with it.
    pub invalid: bool = false
    /// The line the arrow keys or a sliding finger are on.
    pub active: bool = false
    /// The value of a range.
    pub value: f32 = 0.0
    /// Where a range's thumb is, from 0 to 1. In a `draw` that runs as it moves.
    pub pos: f32 = 0.0
    /// The number what you draw moves by, from 0 to 1: a thumb's place, how far something is open.
    pub at: ui.Slide
    /// From 0 to 1 as a finger comes down on it.
    pub press: ui.Slide
    /// From 0 to 1 as it comes into the hand.
    pub lift: ui.Slide
    /// Which part your block is asked for, where a component of Vein's lets you draw some of its parts.
    pub part: Part = .Whole
    /// The stop that is pressed.
    id: ui.Id = ui.Id.none()
    /// Where the view holds the message a drag sends, how far a thumb goes and on what spring, and whether `draw`
    /// runs while it moves.
    msg: u32 = 0u32
    travel: f32 = 0.0
    spring: motion.Token = motion.SETTLE
    drawn: bool = false
    /// Of `toggle_with` and `slider_with`: your block's box already goes where the thumb goes, so a look fills it.
    placed: bool = false
    /// Of `tabs`, whose mark has two edges and goes with a finger: its other edge and the finger, the place chosen
    /// and the one under the finger.
    trail: ui.Slide = ui.Slide { id: ui.Id.none(), x: 0.0, v: 0.0, to: 0.0, held: false }
    hand: ui.Slide = ui.Slide { id: ui.Id.none(), x: 0.0, v: 0.0, to: 0.0, held: false }
    chosen: u64 = 0u64
    /// Of `tabs`: the place under a sliding finger, or the chosen one.
    pub lit: u64 = 0u64
    count: u64 = 0u64
    air: f32 = 0.0
    /// Of a place of `tabs`: which it is, the number its color goes by, and whether it goes by that or by `at`.
    index: u64 = 0u64
    ink: ui.Slide = ui.Slide { id: ui.Id.none(), x: 0.0, v: 0.0, to: 0.0, held: false }
    by_mark: bool = false
    /// What is added to a range's place while the thumb catches up with a finger, and how far past an end it gives, as
    /// parts of the way. `s.thumb` follows them; a canvas of your own follows `at`, `grip` and `past`.
    pub grip: ui.Slide = ui.Slide { id: ui.Id.none(), x: 0.0, v: 0.0, to: 0.0, held: false }
    pub past: ui.Slide = ui.Slide { id: ui.Id.none(), x: 0.0, v: 0.0, to: 0.0, held: false }
}
```

### Part

A part of a component of Vein's that your block can draw in its place, as a `board.Part` is of a grid.

```blood
pub enum Part {
    /// All of it: what a behaviour alone hands out.
    Whole
    /// What a thumb moves on.
    Track
    /// What moves.
    Thumb
    /// What a range has filled up to its thumb.
    Fill
}
```

### vein.bare.State.of

The same state, asked for another part.

```blood
vein.toggle_look(mut v, e, s.of(.Thumb))
```

```blood
pub fn State.of(s: State, part: Part) -> State
```

### vein.bare.State.stop

The stop that is pressed, for what asks about one: `View.is_hovered`, `vein.live`.

```blood
let id = s.stop()
```

```blood
pub fn State.stop(s: State) -> ui.Id
```

### vein.bare.State.hovered

The mouse is over it. A call and not a field: who asks has `draw` run when the mouse comes and goes, and nobody
else pays for that.

```blood
let lit = s.hovered(mut v)
```

```blood
pub fn State.hovered<Msg>(s: State, mut v: ui.View<Msg>) -> bool
```

### Strip

Where a strip stands.

```blood
pub struct Strip {
    /// Points it is scrolled: a slide your own boxes can follow with no `draw`, as for a fade at an end.
    pub at: ui.Slide
    /// The most it can be scrolled: 0 while all of it fits.
    pub most: f32
}
```

### vein.bare.strip

A row wider than its place, drawn by you: a finger or a mouse drags it, a flick glides on as a list's does, and it
springs back from past either end. Right to left it starts at the right and goes the other way.

`b` is its place, with a height of your own; `b.gap` and `b.pad` are those of the row in it. Your block declares what
is in the row, from its start to its end, and is told where it stands. Give several strips one `View.slide` as
`moved` (after `b`) and they move together.

```blood
vein.bare.strip(mut v, e, "scopes", ui.Box { h: .Fixed(44.0), gap: 8.0 }) { mut v, move s =>
    for i in 0..names.len() { vein.button(mut v, e, "chip$i", names[i], .Pick(i)) }
}
```

```blood
pub fn strip<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, moved: Option<ui.Slide> = .None, body: |mut ui.View<Msg>, move Strip| -> ())
```

### Swipe

A row that is pulled aside, handed to your block. Draw its buttons with `w.button`, and say with `w.row` which box is
the row that moves.

```blood
pub struct Swipe {
    /// Points the row is pulled aside: above zero toward the end of its line, where the leading buttons come out.
    pub x: f32 = 0.0
    /// The same as a part of the row's width, from -1 to 1.
    pub value: f32 = 0.0
    /// The keyboard or a screen reader has just asked for what the row can do.
    pub asked: bool = false
    /// The row, for a menu that hangs from it.
    pub id: ui.Id
    /// How high the row is.
    pub high: f32 = 0.0
    /// 1, or -1 where the app reads from the right.
    way: f32 = 1.0
    off: bool = false
    /// The buttons in sight.
    shown: Vec<SwipeShown> = []
}
```

### vein.bare.swipe

A row with buttons behind it, drawn by you. A finger pulls it aside and it rests open, all the way across chooses the
outermost button, and touching elsewhere closes it. Right to left it all goes the other way round. A screen reader
has the actions on the row, and the keyboard opens and closes it with Shift+F10 or the menu key: Tab then goes on to
its buttons.

`actions` says what there is to do and what each sends; how a button looks is yours, so their `color` and `face` are
only what you make of them. In your block `w.button(mut v, e, i, box) { .. }` is the button of `actions[i]`, drawn
while it is in sight, and `w.row(mut v)` in a box of your own says that this is the row that moves.

With `vein.SwipeSpec { away: true }` there are no buttons: the row is pulled off to a side that has an action, far
enough or with a flick, goes on out and sends it. Your app then takes it away; a row your app keeps, as when it asks
first and the answer is no, comes back by itself.

```blood
let acts: [vein.RowAction<Msg>; 2] = [vein.RowAction { words: "Pin", swipe: .Leading, msg: .Pin }, vein.RowAction { words: "Delete", msg: .Delete }]
vein.bare.swipe(mut v, e, "note", ui.Box {}, acts) { mut v, move w =>
    for i in 0..2u64 {
        w.button(mut v, e, i, ui.Box {}) { mut v, move s => vein.span(mut v, e, "what", acts[i].words, .Body, .Primary) }
    }
    v.col("row", ui.Box { pad: ui.Insets.all(16.0) }) { mut v =>
        w.row(mut v)
        vein.span(mut v, e, "words", "Buy milk", .Body, .Primary)
    }
}
```

```blood
pub fn swipe<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, actions: [vein.RowAction<Msg>], spec: vein.SwipeSpec = vein.SwipeSpec {}, body: |mut ui.View<Msg>, move Swipe| -> ())
```

### vein.bare.Swipe.shows

How much of the button of `actions[i]` shows, from 0 to 1: 0 while it is not in sight.

```blood
let faded = w.shows(0)
```

```blood
pub fn Swipe.shows(w: Swipe, i: u64) -> f32
```

### vein.bare.Swipe.button

The button of `actions[i]`, while it is in sight: a press of its own, with your drawing in it. It is as wide as the
row has room for, `b.h` high (or as high as the row), with `b.pad` kept free around it, and `b.style` is what the
press itself draws. `s.value` is how much of it shows, `s.on` says that a long pull has it.

```blood
w.button(mut v, e, 0, ui.Box { h: .Fixed(44.0) }) { mut v, move s => trash(mut v, e, s.on) }
```

```blood
pub fn Swipe.button<Msg>(w: Swipe, mut v: ui.View<Msg>, e: vein.Env, i: u64, b: ui.Box, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.Swipe.row

The box this is called in is the row that is pulled aside, and moves over the buttons.

```blood
w.row(mut v)
```

```blood
pub fn Swipe.row<Msg>(w: Swipe, mut v: ui.View<Msg>)
```

### vein.bare.table_head

Makes the `v.stack` this is called in the head of column `col` of a table you draw: a press of all of it sorts the
rows by the column, and with Shift within what is sorted already. It lies under what you draw after. A screen reader
says `words`, which way the rows are sorted by it, and not your drawing again where that begins with `v.read_once()`.
`ground` is a style of yours for what is pressed. `s.on` says that the rows are sorted by this column: `table.sort`
says which way.

```blood
v.stack("fruit", ui.Box { w: .Fixed(160.0), h: .Fill }) { mut v =>
    let h = vein.bare.table_head(mut v, e, s.table, 0, "Fruit", { move t => .Table(move t) })
    v.row("words", ui.Box { h: .Fill, align: .Center }) { mut v =>
        v.read_once()
        vein.span(mut v, e, "name", "Fruit", if h.on { .Headline } else { .Body }, .Primary)
    }
}
```

```blood
pub fn table_head<Msg>(mut v: ui.View<Msg>, e: vein.Env, table: vein.Table, col: u64, words: str, send: |move vein.TableTap| -> Msg from {}, ground: ui.StyleId = ui.StyleId.none()) -> State
```

### vein.bare.table_row

Makes the `v.stack` this is called in the row `place` places down a table you draw, among the rows that `spec` and
`data` tell of. A press of all of it, under what you draw after, chooses as the platform does: a mouse this row
alone, with Cmd this one too, with Shift all from the last to this one, and a finger asks for it to be opened. A
screen reader says every cell after the name of its column, the row's place among all of them and whether it is
chosen, so what you draw begins with `v.read_once()`. `ground` is a style of yours for what is pressed.

The row the keyboard is at has its keys: Up and Down (with Shift they choose on), Left, Right (the other way about
right to left), Home and End along its cells, Return, Space, Escape, Cmd+A and Cmd+C. It is kept in sight as they move, so the rows may be a `v.lazy`
of many thousands: only those on screen are made.

`s.on` says that the row is chosen and `s.active` that the keys are on it, `table.at_cell(place, col)` that they are
on a cell of it, and `table.row(place, rows)` which row of your data it is.

```blood
v.scroll("body", ui.Box { h: .Fill }) { mut v =>
    v.lazy("rows", rows, 32.0) { mut v, place =>
        v.stack_ix(place, ui.Box { h: .Fixed(32.0) }) { mut v =>
            let r = vein.bare.table_row(mut v, e, place, spec(), s.table, s.fruit, { move t => .Table(move t) })
            v.row("cells", ui.Box { w: .Fill, h: .Fill, align: .Center }) { mut v =>
                v.read_once()
                cells(mut v, e, s, place, r.on)
            }
        }
    }
}
```

```blood
pub fn table_row<Msg, R: vein.TableRows>(mut v: ui.View<Msg>, e: vein.Env, place: u64, spec: vein.TableSpec, table: vein.Table, data: R, send: |move vein.TableTap| -> Msg from {}, ground: ui.StyleId = ui.StyleId.none()) -> State
```

### TabsSpec

How the places are laid out and move.

```blood
pub struct TabsSpec {
    /// The air inside the box, round the places.
    pub air: f32 = 0.0
    /// The springs of the mark's edge that goes ahead and of the one that comes after: the farther apart they are, the
    /// more the mark stretches on its way. `.None` is the theme's.
    pub ahead: Option<motion.Token> = .None
    pub behind: Option<motion.Token> = .None
    /// Whether a finger can slide along the places and choose where it lets go.
    pub slides: bool = true
}
```

### vein.bare.tabs

Places of equal width in the box `b`, drawn by you: each is pressed, says its words and badge to a screen reader and
which is chosen, and `send` gets the place that was picked. Your app keeps `chosen`. A finger that slides along the
box carries the mark and picks where it lets go.

In your block `t.mark` declares what goes to the chosen place, and `t.places` the places, in the order they are
seen. The mark goes without `draw`, stretches on its way, and a second pick catches it where it is, as fast as it
is.

```blood
vein.bare.tabs(mut v, e, "tabs", ui.Box { h: .Fixed(56.0) }, tabs, s.tab, { i => .Tab(i) }) { mut v, move t =>
    t.mark(mut v, 16.0, 2.0, v.style(ui.Style { bg: .Some(ink), pad: ui.Insets.zero() })) { mut v => }
    t.places(mut v, e, tabs) { mut v, move p, i =>
        vein.text(mut v, e, "name", tabs[i].words, .Caption, if p.on { .Primary } else { .Secondary })
    }
}
```

```blood
pub fn tabs<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, b: ui.Box, tabs: [vein.Tab], chosen: u64, send: |u64| -> Msg, spec: TabsSpec = TabsSpec {}, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.State.mark

What goes to the chosen place: a box `w` by `h` points in the middle of a place, filled, rounded and cut as `style`
says, `w` of 0 for a whole place. On its way it is wider. What your block declares in it goes with it: see
`State.still` for what stays.

```blood
t.mark(mut v, 0.0, 44.0, v.style(ui.Style { bg: .Some(well), radius: 12.0, pad: ui.Insets.zero() })) { mut v => }
```

```blood
pub fn State.mark<Msg>(t: State, mut v: ui.View<Msg>, w: f32, h: f32, style: ui.StyleId, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.State.still

Inside `State.mark`, a box as large as the whole of `tabs` that stays where the places are while the mark goes over
it: what is drawn in it again, in other colors, turns those colors where the mark is, and nowhere else. `w` and `h`
are the mark's and `high` is the height of your box.

```blood
pub fn State.still<Msg>(t: State, mut v: ui.View<Msg>, w: f32, h: f32, high: f32, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.State.places

The places, one beside the other: `body` draws each, told how it is and which it is. All of a place is pressed, and
what `body` declares lies one over the other in it.
`p.on` is the chosen one, `p.at` goes to 1 as it becomes the one chosen or under the finger, and `p.press` as a
finger comes down on it. What should change as the mark gets there, and not at the press, goes in `p.reached` and
`p.unreached`.

```blood
t.places(mut v, e, tabs) { mut v, move p, i => v.system_symbol("icon", tabs[i].symbol, 24.0, 20.0, ui.FACE_MEDIUM, .Color { color: e.color(.Primary) }) }
```

```blood
pub fn State.places<Msg>(t: State, mut v: ui.View<Msg>, e: vein.Env, tabs: [vein.Tab], body: |mut ui.View<Msg>, move State, u64| -> ())
```

### vein.bare.State.reached

Inside `State.places`, for the place `p`: what `body` declares shows as the mark reaches this place and goes as the
mark leaves it, without `draw`, over a box as large as the one this is called in. Draw what the chosen place looks
like here, and in `State.unreached` what the others look like.

```blood
t.places(mut v, e, tabs) { mut v, move p, i =>
    v.stack("icon", ui.Box.fixed(24.0, 24.0)) { mut v =>
        p.unreached(mut v) { mut v => v.system_symbol("rest", tabs[i].symbol, 24.0, 20.0, ui.FACE_MEDIUM, .Color { color: e.color(.Secondary) }) }
        p.reached(mut v) { mut v => v.system_symbol("chosen", tabs[i].symbol, 24.0, 20.0, ui.FACE_MEDIUM, .Color { color: e.color(.Primary) }) }
    }
}
```

```blood
pub fn State.reached<Msg>(p: State, mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.State.unreached

The other half of `State.reached`: what shows while the mark is not at this place.

```blood
p.unreached(mut v) { mut v => vein.text(mut v, e, "name", tabs[i].words, .Caption, .Secondary) }
```

```blood
pub fn State.unreached<Msg>(p: State, mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

### vein.bare.State.place_wide

The width of one place, for a mark that is not to be wider than its place.

```blood
t.mark(mut v, std.num.min<f32>(56.0, t.place_wide() - 8.0), 44.0, v.style(pill)) { mut v => }
```

```blood
pub fn State.place_wide(t: State) -> f32
```

### vein.bare.State.boxes

A box for each place, where `places` has its, with nothing to press: for what `State.still` shows. `body` draws in
the middle of each and is told which it is.

```blood
t.still(mut v, 56.0, 44.0, 56.0) { mut v =>
    t.boxes(mut v) { mut v, i => v.system_symbol("icon", tabs[i].symbol, 24.0, 20.0, ui.FACE_MEDIUM, .Color { color: e.color(.Primary) }) }
}
```

```blood
pub fn State.boxes<Msg>(t: State, mut v: ui.View<Msg>, body: |mut ui.View<Msg>, u64| -> ())
```

### Says

What a screen reader takes a toggle for.

```blood
pub enum Says {
    /// A switch, on or off.
    Switch
    /// Something that is ticked or not.
    Tick
    /// The head of what opens under it: it is said as expanded or collapsed, `s.open` is so, and `s.at` goes along with
    /// `vein.unfold`.
    Opens
}
```

### ToggleSpec

How a toggle moves and reads. `travel` is how far the thumb goes, in points: the track's width, less the thumb's,
less the air round it. With `drawn` `draw` runs while the thumb moves and `s.value` says where it is, for what you
paint yourself; without, the thumb follows a live number and `draw` does not run. The rest is as a `PressSpec`'s.

```blood
pub struct ToggleSpec { pub travel: f32 = 20.0, pub says: Says = .Switch, pub drawn: bool = false, pub give: f32 = 0.0, pub dim: f32 = 1.0, pub lit: Option<ui.Color> = .None }
```

### vein.bare.toggle

On or off, drawn by you: a press anywhere in the box, the space and enter keys, what a screen reader says, and for
a thumb you mark, a finger that drags it. `send` gets what it is to be; your app keeps `on`. `b` is the box, as a
`press`'s: `b.style` is the ground that is pressed.

In your block `s.swipe(mut v)` says which box a finger may drag sideways, and `s.thumb(mut v)` which one moves.

```blood
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", ui.Box {}, s.wifi, { on => .Wifi(on) }) { mut v, move s =>
    v.col("track", ui.Box { w: .Fixed(52.0), h: .Fixed(32.0), pad: ui.Insets.all(2.0) }) { mut v =>
        s.swipe(mut v)
        v.col("thumb", ui.Box.fixed(28.0, 28.0)) { mut v =>
            s.thumb(mut v)
            vein.text(mut v, e, "knob", if s.on { "I" } else { "O" }, .Headline, .Primary)
        }
    }
}
```

```blood
pub fn toggle<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, b: ui.Box, on: bool, send: |bool| -> Msg, spec: ToggleSpec = ToggleSpec {}, body: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.State.swipe

The box this is called in is dragged sideways by a finger: the thumb goes with it, is felt as it passes the middle,
and where it is let go is sent. Right to left it goes the other way round.

```blood
s.swipe(mut v)
```

```blood
pub fn State.swipe<Msg>(s: State, mut v: ui.View<Msg>)
```

### vein.bare.State.thumb

The box this is called in is the thumb: declared where it stands while off or at the least, it goes along as it is
turned on or the value grows, and follows the finger. Right to left it goes the other way.

```blood
s.thumb(mut v)
```

```blood
pub fn State.thumb<Msg>(s: State, mut v: ui.View<Msg>)
```

### vein.bare.State.fill

The box this is called in is what is filled up to the thumb: declared at the start, half as wide as the thumb, it
grows as far as the thumb goes. It is the box's own ground that grows (`style`), not what is in it.

```blood
v.col("fill", ui.Box { w: .Fixed(14.0), h: .Fixed(4.0), style: blue }) { mut v => s.fill(mut v) }
```

```blood
pub fn State.fill<Msg>(s: State, mut v: ui.View<Msg>)
```

### TooltipSpec

Where a tooltip of your own stands: `side` and `lean` are those of `vein.TipSpec`. `size` is how large what you draw
is, where you know it. Without it what you drew is measured, and it is seen a frame later. A screen reader says `keys`
after the words, as you write them.

```blood
pub struct TooltipSpec { pub side: vein.TipSide = .Below, pub lean: f32 = 0.0, pub size: Option<ui.Size> = .None, pub keys: str = "" }
```

### vein.bare.tooltip

A tooltip drawn by you. `body` draws the control, and `tip` what comes by it: when the mouse has rested on it, at once
if another tooltip was just up, when the keyboard reaches it and while a finger is held on it. A press puts it away
until the mouse has left. It is drawn over all that is on the screen, on the side asked for while there is room and
inside the window, and takes no tap. A screen reader says `words` after the control.

`s.open` is whether it is up, and `s.at` goes from 0 to 1 as it comes and back as it goes: follow it, and `draw` does
not run meanwhile.

```blood
let ground = v.style(ui.Style { bg: .Some(black), radius: 6.0, pad: ui.Insets.xy(8.0, 4.0) })
vein.bare.tooltip(mut v, e, "tip", "Water the bed", vein.bare.TooltipSpec { side: .Above }, { mut v => drop(mut v, e) }) { mut v, move s =>
    v.col("bubble", ui.Box { style: ground }) { mut v =>
        v.follow(s.at, [ui.Stop { at: 0.0, opacity: 0.0, y: 4.0 }, ui.Stop { at: 1.0 }])
        vein.text(mut v, e, "words", "Water the bed", .Footnote, .White)
    }
}
```

```blood
pub fn tooltip<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, spec: vein.bare.TooltipSpec, body: |mut ui.View<Msg>| -> (), tip: |mut ui.View<Msg>, move State| -> ())
```

### vein.bare.tree

A tree whose lines are drawn by you. `items`, `state` and `send` are those of `vein.editable_tree`, and `Tree.edit`
follows what it sends; with `spec.renames` and `spec.moves` off it only opens, closes and chooses. Only the lines
near the screen are made. A press opens or closes a folder, the arrows work as in Finder, a line is held and carried
into a folder, and a screen reader hears each line's words and whether it is open.

`line` draws the line of `items[i]`, over all its width: `s.on` is chosen, `s.open` a folder that is open,
`s.lifted` the one in the hand and `s.active` the folder it would go into. Indent it by `items[i].depth`.

`over` draws what lies over the lines: with `s.lifted`, the card that goes with the finger, else what stands before
the name of line `i` while it is written, such as the line's indent. The field it is written in is the tree's, a
`vein.text_field` over the rest of the line.

```blood
vein.bare.tree(mut v, e, "files", s.items, s.files, { move t => .Files(t) }, vein.TreeSpec {}, { mut v, i, move s =>
    let pad = ui.Insets { left: 12.0 + 16.0 * items[i].depth.to_f32(), top: 0.0, right: 12.0, bottom: 0.0 }
    v.row("line", ui.Box { w: .Fill, h: .Fill, align: .Center, pad }) { mut v =>
        vein.span(mut v, e, "words", items[i].words, if s.on { .Headline } else { .Body }, .Primary)
    }
}) { mut v, i, move s =>
    if s.lifted { vein.text(mut v, e, "card", items[i].words, .Body, .Primary) }
    else { v.rect("before", ui.Box { w: .Fixed(12.0 + 16.0 * items[i].depth.to_f32()), h: .Fill }) }
}
```

```blood
pub fn tree<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, items: [vein.TreeItem], state: vein.Tree, send: |move vein.TreeEdit| -> Msg from {}, spec: vein.TreeSpec, line: |mut ui.View<Msg>, u64, move State| -> (), over: |mut ui.View<Msg>, u64, move State| -> ())
```

### WheelSpec

`line` is how far a finger goes from one choice to the next, and how high the parts above and below the middle that
turn it by one start. A `round` one begins again after its last. `off` is whether it takes no hand, which without it
is what the `vein.Env` says.

```blood
pub struct WheelSpec { pub line: f32 = 44.0, pub round: bool = false, pub off: Option<bool> = .None }
```

### vein.bare.wheel

A wheel of `count` choices with `chosen` in the middle, in the box that is open: a finger turns it, flicks it on and
it comes to rest on one, which `send` gets; a press above or below the middle turns it by one; to the keyboard and a
screen reader it is one value, `words`, said as `said`. Your block draws it, and `s.value` is where it is, in
choices: 2.5 is half way from the third to the fourth. `draw` runs as it turns. On a round wheel the number goes on
past both ends.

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

```blood
pub fn wheel<Msg: std.Storable>(mut v: ui.View<Msg>, e: vein.Env, words: str, said: str, count: u64, chosen: u64, spec: WheelSpec, send: |u64| -> Msg, body: |mut ui.View<Msg>, move State| -> ())
```

### ZoomSpec

How many times as large it gets, and whether two fingers turn it too.

```blood
pub struct ZoomSpec {
    pub most: f32 = 4.0
    pub turns: bool = false
}
```

### Zoom

What the block of a `zoom` is told.

```blood
pub struct Zoom {
    /// How many times as large it is: 1 at rest. Follow it.
    pub at: ui.Slide
    x: ui.Slide
    y: ui.Slide
    turn: ui.Slide
}
```

### vein.bare.zoom

Two fingers pinch what `z.content` holds, one finger drags it once it is zoomed in, and a second tap zooms in where
it lands and out again, drawn by you. `b` is its place, which cuts off what goes past it: what else your block draws
lies over the content and stays where it is. `draw` does not run while it moves.

```blood
vein.bare.zoom(mut v, e, "map", ui.Box { h: .Fixed(300.0) }) { mut v, move z =>
    z.content(mut v) { mut v => plan(mut v, e) }
    v.col("badge", ui.Box { pad: ui.Insets.all(8.0) }) { mut v =>
        v.follow(z.at, [ui.Stop { at: 1.0, opacity: 0.0 }, ui.Stop { at: 1.3 }])
        vein.text(mut v, e, "how", "Zoomed in", .Footnote, .Secondary)
    }
}
```

```blood
pub fn zoom<Msg>(mut v: ui.View<Msg>, _e: vein.Env, key: str, b: ui.Box, spec: vein.bare.ZoomSpec = vein.bare.ZoomSpec {}, body: |mut ui.View<Msg>, move vein.bare.Zoom| -> ())
```

### vein.bare.Zoom.content

What the fingers move, filling the place: say it right in the block of `zoom`.

```blood
z.content(mut v) { mut v => plan(mut v, e) }
```

```blood
pub fn Zoom.content<Msg>(z: vein.bare.Zoom, mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

## Bottom accessory

### vein.bottom_accessory

Draws `body` and, while `shown`, a bar over its foot with your `content` on the tab bar's own surface. The bar
springs up, leaves the way it came with what it showed last, sinks with the tab bar as a page covers it, and is out
of the way while the keyboard is up. The surface has no padding of its own: `content` brings its own, and whatever a
tap or a held finger does. Give the pages in `body` the `Env` it hands you: they keep clear of the bar by it. In a
`tab_view`, start from `e.above_tabs()`:

```blood
vein.tab_view(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }) { mut v =>
    vein.bottom_accessory(mut v, e.above_tabs(), "song", s.playing, { mut v => vein.button(mut v, e, "pause", s.song.clone(), .Pause, vein.ButtonSpec { style: .Plain }) }) { mut v, move e => s.page(mut v, e) }
}
```

```blood
pub fn bottom_accessory<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shown: bool, content: |mut ui.View<Msg>| -> (), body: |mut ui.View<Msg>, move Env| -> ())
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
    /// Not `.No`: it sends the fields before it, its form. The keyboard's Return key on the last of them says this word
    /// and presses it, and while one is wrong no press sends.
    pub sends: ui.Sends = .No
}
```

### vein.button

In a section a plain button is the whole row, as in SwiftUI. `symbol` is an SF Symbol before the words.

```blood
vein.button(mut v, e, "save", "Save", .Save)
vein.button(mut v, e, "new", "New plant", .New, vein.ButtonSpec { style: .Prominent }, "plus")
```

```blood
pub fn button<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, words: str, move msg: Msg, spec: ButtonSpec = ButtonSpec {}, symbol: str = "")
```

### vein.buttons

Buttons side by side. When their words do not fit like that, they stand one over the other, each as wide as the
row, as Apple's do, and none is cut. Write the one that goes ahead last: it is at the right end, or on top.
With `fill: true` they share the row equally.

```blood
vein.buttons(mut v, e, "ask") { mut v =>
    vein.button(mut v, e, "later", "Not now", .Later, vein.ButtonSpec { style: .Bordered, fill: true })
    vein.button(mut v, e, "go", "Allow notifications", .Allow, vein.ButtonSpec { style: .Prominent, fill: true })
}
```

```blood
pub fn buttons<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### vein.button_row

A row that does something, with a word about it on the right.

```blood
pub fn button_row<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: str, move msg: Msg)
```

### vein.pressable

A button made of your own content, like SwiftUI's `Button { } label: { }` with a style of your own. `b` is its box:
size, padding and surface (`b.style`: background, corners). It is as tall as its content unless `b` says otherwise,
and buttons inside it work by themselves. `words` is what VoiceOver says: what is written inside
that is in them is not read a second time, the rest is.

It gives way under a finger by `theme.state.press_shrink`. `body` gets 1 while a finger is on it and 0 otherwise,
to look pressed in a way of its own; what should move there follows a `v.live` number of its own.

```blood
let card = ui.Box { pad: ui.Insets.all(16.0), style: v.style(ui.Style { bg: .Some(e.of(e.theme.colors.card)), corners: .Squircle, radius: e.theme.shape.card }) }
vein.pressable(mut v, e, "run", "Morning run", card, .Open) { mut v, down =>
    vein.span(mut v, e, "name", "Morning run", .Headline, .Primary)
}
```

```blood
pub fn pressable<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, b: ui.Box, move msg: Msg, body: |mut ui.View<Msg>, f32| -> ())
```

### IconSpec

The symbol of an `icon_button` at a size and in a color of its own, for one that stands for a picture, such as the
person in a profile button. Without them it has the theme's size and the text's color.

```blood
pub struct IconSpec { pub points: Option<f32> = .None, pub color: Option<ui.Color> = .None }
```

### vein.icon_button

A button that is one symbol with nothing behind it, like the ones in a navigation bar. `words` is what VoiceOver says.

```blood
pub fn icon_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg, spec: IconSpec = IconSpec {})
```

### vein.bar_group

Buttons of a bar that stand together on one ground, as toolbar items placed together do: `count` of them, each a
`bar_item` declared with the `Env` that `body` gets.

```blood
vein.bar_group(mut v, e, "tools", 2) { mut v, move e =>
    vein.bar_item(mut v, e, "share", "Share", "square.and.arrow.up", .Share)
    vein.bar_item(mut v, e, "more", "More", "ellipsis", .More)
}
```

```blood
pub fn bar_group<Msg>(mut v: ui.View<Msg>, around: Env, key: str, count: u64, body: |mut ui.View<Msg>, move Env| -> ())
```

### vein.bar_item

One button of a `bar_group`: a symbol, named `words` for VoiceOver.

```blood
pub fn bar_item<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg)
```

### vein.bar_chip

A button of a bar with whatever you draw on its ground, side by side: a count, a picture, a ring. `words` is what
VoiceOver says for all of it.

```blood
vein.bar_chip(mut v, e, "streak", "6 days in a row", .Streak) { mut v, move e =>
    vein.span(mut v, e, "days", "6", .Headline, .Primary)
}
```

```blood
pub fn bar_chip<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, move msg: Msg, body: |mut ui.View<Msg>, move Env| -> ())
```

### ActionSpec

A `labelled` button says its words beside its icon. While what it opened is `open`, its icon is a cross. One that
`floats` stands over the page at the bottom end of the `stack` it is declared in: declare it after the page, and give
it the `Env` with room for a tab bar (`above_tabs`) when there is one.

```blood
pub struct ActionSpec { pub labelled: bool = false, pub open: bool = false, pub floats: bool = false }
```

### vein.action_button

The button for the one thing a screen is for: beside the tab bar (a `trailing` of the `tab_view`), as high as it, or
anywhere else. `words` is what VoiceOver says.

```blood
v.stack("screen", ui.Box { h: .Fill }) { mut v =>
    page(mut v, e)
    vein.action_button(mut v, e, "add", "Add bed", "plus", .Add, vein.ActionSpec { floats: true })
}
```

```blood
pub fn action_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, symbol: str, move msg: Msg, spec: ActionSpec = ActionSpec {})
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

### vein.callout

`words` on a ground of their own, with the symbol of its kind and whatever `actions` draws under them, such as a
button. A screen reader says the kind of a warning and of an error, and an error as soon as it appears.

```blood
vein.callout(mut v, e, "trial", "Your trial ends on Friday.", vein.CalloutSpec { kind: .Warning }) { mut v =>
    vein.button(mut v, e, "pay", "Keep it", .Pay, vein.ButtonSpec { style: .Bordered, size: .Small })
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

### vein.card

Something that belongs together on a ground of its own: a head, if `spec` has one, and whatever `body` draws.

```blood
vein.card(mut v, e, "plan", vein.CardSpec { title: "This week", symbol: "calendar" }) { mut v =>
    vein.text(mut v, e, "about", "Three runs and a long ride.", .Body, .Secondary)
}
```

```blood
pub fn card<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: CardSpec, body: |mut ui.View<Msg>| -> ())
```

### vein.card_head

The head of a card with `actions` at its end, such as a button for more: call it first in a `card` whose spec is
`CardSpec {}`. A card whose spec has a title, a detail or a symbol already has its head, which stays the only one:
this then draws its `actions` alone.

```blood
vein.card(mut v, e, "plan", vein.CardSpec {}) { mut v =>
    vein.card_head(mut v, e, vein.CardSpec { title: "This week" }) { mut v => vein.icon_button(mut v, e, "more", "More", "ellipsis", .More) }
    vein.text(mut v, e, "about", "Three runs and a long ride.", .Body, .Secondary)
}
```

```blood
pub fn card_head<Msg>(mut v: ui.View<Msg>, e: Env, spec: CardSpec, actions: |mut ui.View<Msg>| -> ())
```

### vein.card_link

A card that is one button, such as a summary that opens its page. `words` is what a screen reader calls it. It goes
down under a finger, and a mouse over it lights it.

```blood
vein.card_link(mut v, e, "run", "Open the morning run", vein.CardSpec { title: "Morning run" }, .Open) { mut v => ... }
```

```blood
pub fn card_link<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, spec: CardSpec, move msg: Msg, body: |mut ui.View<Msg>| -> ())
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

### vein.stat

A tile with one number: its name, the number, how it changed, and under that what `body` draws, such as a small
chart. `body` is told how wide it can be.

```blood
vein.stat(mut v, e, "steps", vein.Stat { name: "Steps", value: e.whole(8240.0), change: "+12%", news: .Good }) { mut v, wide =>
    chart.plot(mut v, e, "week", chart.sparkline([4.0, 6.0, 5.0, 8.0], wide, 32.0))
}
```

```blood
pub fn stat<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Stat, body: |mut ui.View<Msg>, f32| -> ())
```

### vein.stat_link

A `stat` that is one button, such as the number that opens its history.

```blood
pub fn stat_link<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Stat, move msg: Msg, body: |mut ui.View<Msg>, f32| -> ())
```

### vein.tiles

`count` things in as many columns as fit where they are, each at least `narrowest` points at the standard text size:
one column on a narrow phone with large text, more where there is room, and never more columns than things.

```blood
vein.tiles(mut v, e, "today", 4, 150.0) { mut v, i => vein.stat(mut v, e, "stat", stats[i].clone()) { mut _v, _w => () } }
```

```blood
pub fn tiles<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, narrowest: f32, body: |mut ui.View<Msg>, u64| -> ())
```

## Cell

### Ends

How a row ends.

```blood
pub enum Ends {
    None
    /// An arrow that points on: the row leads to another screen. Hidden where that screen stands beside it.
    Arrow
    /// An arrow that points down: a press opens a list to choose from.
    Menu
    /// An arrow that turns: down while what the row heads is open. Put that in an `unfold` after the row.
    Open(bool)
    /// Your content ends in a button 44 points wide. The row leaves less room after it.
    Button
}
```

### Cell

What the place of a row does. Leave out what it has not got.

```blood
pub struct Cell<Msg> {
    /// What a tap on the row sends. Without one it is not pressed.
    pub tap: Option<Msg> = .None
    pub ends: Ends = .None
    /// Swiped, held for a menu, or chosen with a screen reader.
    pub actions: Vec<RowAction<Msg>> = []
    /// What a screen reader calls a row that is pressed. Empty, it reads the words in it.
    pub said: str = ""
    /// What it adds after that, such as "Opens the meal".
    pub hint: str = ""
    /// Change it to shade the row for a moment and scroll it into view, as after a search: see `Find`. 0 does nothing.
    pub flash: u64 = 0
}
```

### vein.cell

The place of a row, with your own content: the room around it, the line between it and the one above, the press, the
arrow at its end and what else can be done with it. It is as high as its content, and never lower than a row of one
line. Controls in the content work by themselves. In a `section` it is a row of the card. `row` is the usual content
in one.

```blood
vein.cell(mut v, e, "trend", vein.Cell { tap: .Some(.Trend), ends: .Arrow }) { mut v =>
    vein.span(mut v, e, "name", "Weight", .Body, .Primary)
    vein.spacer(mut v)
    vein.span(mut v, e, "value", "82 kg", .Body, .Secondary)
}
```

```blood
pub fn cell<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, move what: Cell<Msg>, body: |mut ui.View<Msg>| -> ())
```

## Check

### vein.check

A row with a round box to tick, as in Reminders. `send` gets what the box is to be, as a `toggle`'s does.

```blood
vein.check(mut v, e, "water", "Water the basil", s.watered, { on => .Watered(on) })
```

```blood
pub fn check<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, send: |bool| -> Msg)
```

### vein.check_look

Vein's round box, ticked while `s.on`, from what a `toggle`'s block is told.

```blood
vein.bare.toggle(mut v, e, "water", "Water the basil", ui.Box {}, s.watered, { on => .Watered(on) }, vein.bare.ToggleSpec { says: .Tick }) { mut v, move s =>
    vein.check_look(mut v, e, s)
}
```

```blood
pub fn check_look<Msg>(mut v: ui.View<Msg>, around: Env, s: bare.State)
```

## Chip

### vein.chip

A small key to choose or filter by, which stays down while it is chosen. Put several in a `scroll_row`.

```blood
pub fn chip<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, move msg: Msg, said: str = "")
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
pub struct Choices { pub options: Vec<vein.Choice>, pub picked: Vec<u64> = [], pub many: bool = false }
```

### vein.choices

A card for each option, with a round mark where one is picked and a square one where several are. The app holds
`picked`: `send` says which card was pressed, and the app picks it, or with `many` takes it back too. Up and down
move the keyboard from card to card and space presses it.

```blood
let options: Vec<vein.Choice> = [vein.Choice { title: "Oat" }, vein.Choice { title: "Soy", detail: "More protein" }]
vein.choices(mut v, e, "milk", vein.Choices { options, picked: s.milk.clone() }, { i => .Milk(i) })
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

### vein.code_field

`code` in as many boxes as it has places. It is one field: a paste or the code the phone offers from the message
fills every box at once, and whatever is no digit is left out. `send` gets the digits; the last one is there when
there are `places` of them.

```blood
vein.code_field(mut v, e, "code", s.code, x => .Code(x), vein.CodeSpec { label: "Code from the message" })
// In on():  .Code(x) => { s.code = x.clone(); if s.code.len() == 6 { check it } }
```

```blood
pub fn code_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, code: str, send: |move str| -> Msg, spec: CodeSpec = CodeSpec {})
```

## Color panel

### ColorPanel

The color chosen in a `color_panel`. Keep one in your state with the color to begin with,
`ink: vein.ColorPanel = vein.ColorPanel { rgb: 0x3b82f6 }`, pass what it sends to `follow`, and read `rgb` and `alpha`.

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

### vein.ColorPanel.follow

```blood
pub fn ColorPanel.follow(mut c: ColorPanel, tap: ColorTap)
```

### vein.parse_hex

The color a code such as "#3B82F6", "3b82f6" or "#38f" says, or `.None` for words that are no such code.

```blood
pub fn parse_hex(words: str) -> Option<u32>
```

### vein.hex_code

The code of a color, such as "#3B82F6".

```blood
pub fn hex_code(rgb: u32) -> str
```

### vein.color_panel

Any color at all: a square of shades for the hue of the strip under it, a strip for how see-through where asked,
the code of the color to read or write, and ready-made colors. A finger or a mouse goes where it is put; the arrow
keys and a screen reader move in steps.

```blood
vein.color_panel(mut v, e, "ink", s.ink, { move t => .Ink(t) }, vein.ColorSpec { opacity: true })
// In on():  .Ink(t) => s.ink.follow(t)
```

```blood
pub fn color_panel<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, state: ColorPanel, send: |move ColorTap| -> Msg, spec: ColorSpec = ColorSpec {})
```

## Color picker

### vein.color_picker

`ColorPicker`, as a row of swatches to tap or slide over. Colors are `0xRRGGBB`; `names` are for VoiceOver.

```blood
pub fn color_picker<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, colors: [u32], names: [str], chosen: u64, send: |u64| -> Msg)
```

## Colors

### Tone

A color for light mode and one for dark mode, as `0xRRGGBB`, with their opacity.

```blood
pub struct Tone { pub light: u32, pub dark: u32, pub light_a: f32 = 1.0, pub dark_a: f32 = 1.0 }
```

### vein.tone

A color for light and one for dark, as 0xRRGGBB.

```blood
pub fn tone(light: u32, dark: u32) -> Tone
```

### vein.same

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
    /// What is behind the chosen segment, tab or row, and the words or icon on it.
    pub chosen: Option<Tone> = .Some(Tone { light: 0xe8e8e8u32, dark: 0x363636u32 })
    pub on_chosen: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    /// The rule over the chosen tab: the one spot of color in the bar.
    pub tab_mark: Option<Tone> = .Some(Tone { light: 0x3b5cf6u32, dark: 0x7698fdu32 })
    /// The words of the chosen tab, and the others. `.None` is the color of the icon.
    pub tab_chosen: Option<Tone> = .Some(Tone { light: 0x161616u32, dark: 0xfafafau32 })
    pub tab_rest: Option<Tone> = .Some(Tone { light: 0x5c5c5cu32, dark: 0xaeaeaeu32 })
    /// What is behind the chosen chip. `.None` is a pale tint. A line of the tint goes round it either way.
    pub chip_chosen: Option<Tone> = .None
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
    /// The tab bar, and the fill of a place under the mouse.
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
    pub disabled_fill: Option<Tone> = .Some(Tone { light: 0x000000u32, dark: 0xffffffu32, light_a: 0.06, dark_a: 0.09 })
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

### vein.Combobox.follow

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

### vein.combobox

A field that suggests from a list as you type, and takes words of your own too. The list floats under the field, or
over it where there is more room there, and words that begin with what was typed come first. A press on a
suggestion, or the arrow keys and Return, puts it in the box. A press outside, Escape and the chevron put the list
away.

```blood
vein.combobox(mut v, e, "city", vein.ComboSpec { label: "City", hint: "Type a city" }, s.city, ["Lisbon", "London"], { move t => .City(t) })
// and in `on`:  .City(t) => s.city.follow(t)
```

```blood
pub fn combobox<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, o: ComboSpec, state: Combobox, options: [str], send: |move ComboTap| -> Msg)
```

## Context menu

### vein.context_menu

Holding a finger on what `body` draws opens a menu of `actions` beside it, and the one chosen sends its `msg`. It
keeps itself open and closes itself: there is nothing to keep in your app. `vein.row` and `vein.cell` do this with
their `actions` by themselves. A screen reader has `actions` by name (`View.spoken_action`). By keyboard, Shift+F10, the Menu key or Control-Return on it open the same menu, and
Return does where there is nothing else to press. Opened so inside a swipe row or a list's row, the row's actions
follow its own.

What stays bright while the menu is up is what was held. Around all that is on a card, that is the whole card (see
`one_thing`).

```blood
vein.context_menu(mut v, e, "note", [vein.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete }]) { mut v =>
    vein.text(mut v, e, "words", "Hold me", .Body, .Primary)
}
```

```blood
pub fn context_menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move actions: Vec<RowAction<Msg>>, body: |mut ui.View<Msg>| -> ())
```

### vein.one_thing

Says that the box open now is one thing to the eye: it lies on a ground of its own, or fills one, as a card does. A
`context_menu` around all that is in it then keeps the whole box bright while its menu is up, not only what the menu
is around. Call it first in a box with no gap. `card`, `card_link` and a board's columns say it themselves.

```blood
v.col("tile", ui.Box { pad: ui.Insets.all(16.0), style: ground }) { mut v =>
    vein.one_thing(mut v)
    vein.context_menu(mut v, e, "plan", [vein.RowAction { words: "Delete", msg: .Delete }]) { mut v => vein.text(mut v, e, "words", "Plan", .Body, .Primary) }
}
```

```blood
pub fn one_thing<Msg>(mut v: ui.View<Msg>)
```

### vein.on_hold

Holding a finger on what `body` draws sends where it is, for something of your own that opens there. For a menu of
things to do, `context_menu` keeps its own state.

```blood
pub fn on_hold<Msg: std.Storable>(mut v: ui.View<Msg>, key: str, held: |ui.Rect| -> Msg, body: |mut ui.View<Msg>| -> ())
```

## Copy button

### Copied

Which copy button was pressed last. Keep one in your app, `copied: vein.Copied = vein.Copied {}`, call `mark` when
you put something on the clipboard, and give each button `at` of its own key.

```blood
pub struct Copied {
    pub key: str = ""
    pub times: u64 = 0
}
```

### vein.Copied.mark

```blood
pub fn Copied.mark(mut c: Copied, key: str)
```

### vein.Copied.at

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

### vein.copy_step

What a copy button shows next.

```blood
pub fn copy_step(phase: CopyPhase, event: CopyEvent) -> CopyPhase
```

### CopySpec

With `words` it is a bordered button that says them, such as "Copy the prompt", and "Copied" after its check mark. It
is as wide as the longer of the two, so nothing beside it moves.

```blood
pub struct CopySpec { pub words: bool = false }
```

### vein.copy_button

Two pages, or a check mark for two seconds after `copied` changes. It only sends `msg`: the app copies, with the
`clipboard` plugin.

```blood
vein.copy_button(mut v, e, "command", "Copy the command", s.copied.at("command"), .Copy("command"))
```

```blood
pub fn copy_button<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, copied: u64, move msg: Msg, spec: CopySpec = CopySpec {})
```

## Cover

### vein.cover

SwiftUI's `fullScreenCover`: it comes up from the bottom, over the whole window, from wherever it is asked for
(`View.present`), and stands there until `open` turns false. At its head is the bar of a sheet: `bar.cancel`, the
title and `bar.done`, or a cross when there is none of them. There is no tap beside it and no pull down, as a finger
in it may be scrolling a list or zooming a photo. One with `bar.kept` is left only by its own buttons; with nothing
else in `bar` it has no bar at all, and `body` is the whole of it.

`body` fills the window, also under the bar and the screen's own edges, and is told in points what of it to keep
clear of them. A list or a `form` in it sees to that by itself.

```blood
vein.cover(mut v, e, "run", s.running, vein.SheetBar { title: "Intervals", cancel: "End" }, { t => .Run(t) }) { mut v, move clear =>
    v.col("page", ui.Box { h: .Fill, pad: clear }) { mut v => clock(mut v, e) }
}
```

A `leading` or `trailing` said in the body goes into the bar, as into a sheet's.

Behind it, once it is all the way up, nothing is drawn. For someone who asked for less motion it fades.

```blood
pub fn cover<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, body: |mut ui.View<Msg>, move ui.Insets| -> ())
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

### vein.Month.of

```blood
pub fn Month.of(d: std.time.Date) -> Month
```

### vein.Month.next

```blood
pub fn Month.next(m: Month) -> Month
```

### vein.Month.previous

```blood
pub fn Month.previous(m: Month) -> Month
```

### vein.Month.days

```blood
pub fn Month.days(m: Month) -> u64
```

### vein.Month.blanks

How many empty cells come before the 1st when weeks start on Sunday.

```blood
pub fn Month.blanks(m: Month) -> u64
```

### vein.Env.weekday_column

How many days into the user's week a day is, counted from 1970: the column it stands in, in a calendar.

```blood
pub fn Env.weekday_column(e: Env, day: i64) -> u64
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

### vein.date_picker

A month of days, `chosen` one of them, `shown` the month on the screen. It sends what was tapped, and the month a
finger or an arrow turned to.

    vein.date_picker(mut v, e, "due", s.date, s.month) { d => .Date(d) }
    vein.date_picker(mut v, e, "log", s.date, s.month, { d => .Date(d) }, vein.DateSpec { marks: s.marks(), mark: .Strokes })

```blood
pub fn date_picker<Msg>(mut v: ui.View<Msg>, around: Env, key: str, chosen: std.time.Date, shown: Month, send: |DateTap| -> Msg, spec: DateSpec = DateSpec {})
```

## Date range

### DateRange

The days chosen in a `date_range`. Keep one in your state, `stay: vein.DateRange = vein.DateRange {}`, and pass what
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

### vein.DateRange.follow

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

### vein.date_range

A calendar where a press chooses the first day and the next the last, with one band over the run between.

```blood
vein.date_range(mut v, e, "weeks", s.weeks, t => .Weeks(t), vein.RangeSpec { spans: true })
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

### vein.description_list

A card of names and their values. A long value wraps and is shown whole.

```blood
vein.description_list(mut v, e, "order", [vein.Entry { name: "Order", value: "#4821" }, vein.Entry { name: "Paid with", value: "Card ending 4242" }])
```

```blood
pub fn description_list<Msg>(mut v: ui.View<Msg>, e: Env, key: str, details: Vec<Entry>)
```

## Draw

### vein.table

Rows of cells under named columns, inside the height there is. Only the rows on screen are built, so a hundred
thousand cost what a screenful does. A press on a head sorts, with shift within what is sorted already.

```blood
// `s.invoices` is a `vein.TableRows`, and `s.table` a `vein.Table`.
vein.table(mut v, e, "invoices", spec(), s.table, s.invoices) { move t => .Table(move t) }
// in `on`, with the same columns and rows:
.Table(t) => if s.table.follow(t, spec(), s.invoices) is .Some(.Open(row)) { s.open = row }
```

```blood
pub fn table<Msg: std.Clone + std.Storable, R: vein.TableRows>(mut v: ui.View<Msg>, e: Env, key: str, spec: TableSpec, state: Table, data: R, send: |move TableTap| -> Msg from {})
```

### vein.table_with

The same with cells of your own: `cell` draws those of the columns marked `own`, inside the room the column has.

```blood
vein.table_with(mut v, e, "invoices", spec(), s.table, s.invoices, { move t => .Table(move t) }) { mut v, at =>
    vein.status(mut v, e, "state", s.invoices.state(at.row), .Green)
}
```

```blood
pub fn table_with<Msg: std.Clone + std.Storable, R: vein.TableRows>(mut v: ui.View<Msg>, e: Env, key: str, spec: TableSpec, state: Table, data: R, send: |move TableTap| -> Msg from {}, cell: |mut ui.View<Msg>, CellAt| -> ())
```

## Drop area

### DropTap

What `vein.drop_area` reports: it was pressed, so ask for files (`files.pick`), or something was let go on it.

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

### vein.drop_area

A box that takes files dragged onto it and reports a press, for the picker. While something is held over it, it says
whether it will take it.

```blood
vein.drop_area(mut v, e, "photos", { move t => .Photos(t) }, vein.DropSpec { kinds: ["public.image"], hint: "PNG or JPEG" })
```

```blood
pub fn drop_area<Msg>(mut v: ui.View<Msg>, e: Env, key: str, send: |move DropTap| -> Msg, spec: DropSpec = DropSpec {})
```

## Edge

### EdgeForm

How the edge is drawn. `.Auto` is a fade, under a bar one that blurs what scrolls as well, and a hairline where a
page's header is a window's. `.Fade` is the fade alone, and `.Both` the fade with the hairline.

```blood
pub enum EdgeForm { Auto, Fade, Line, Both, Nothing }
```

### Edge

The look of the edge. Change it for every bar with `Theme.edge`, for the header, the tab bar or sheets with
`Theme.only`, and for one page, row or box with `Env.with`:

```blood
vein.Theme { edge: vein.Edge { form: .Line } }                                   // hairlines, no fades
vein.Theme {}.only(.TabBar, vein.Only { edge: .Some(vein.Edge { length: 96.0 }) })
vein.navigation(mut v, e.with { t => t.edge.form = .Nothing }, "page", bar, send) { mut v => body(mut v) }
```

Draw your own with `Parts.edge`: `p.index` is the side it lies on (0 top, 1 bottom, 2 left, 3 right), `p.fill` the
color, at its strength, and `p.w` by `p.h` the box to draw in, which reaches from that side as far as the fade does.
It comes in with the page as the others do.

```blood
pub struct Edge {
    pub form: EdgeForm = .Auto
    /// Under a bar the fade reaches from the screen's side to six tenths of this past the bar. Where what scrolls is cut
    /// at the edge instead, as a row of chips in a card or the body above a sheet's foot, it takes half of this.
    pub length: f32 = 56.0
    /// How much of its color there is where it is strongest, from 0 to 1. Under a bar the strongest is just short of all of it.
    pub strength: f32 = 1.0
    /// How far what scrolls under a bar is blurred at the screen's side, in points, down to nothing where the fade ends;
    /// the fade is then laid lighter, since the blur carries the rest of the way. For `.Auto` alone. 0 is the fade alone,
    /// which is also what is drawn where the painter cannot blur (an Android chip older than OpenGL ES 3.1, or the Vulkan
    /// painter), and where the person asks for less to show through or the phone saves power.
    pub blur: f32 = 2.8
    /// What it is filled with. `.None` is what lies under: the page, the sheet or the card. A `.Of` color cannot go in
    /// `Theme.only`; give it a name in `Colors.own`.
    pub color: Option<Ink> = .None
}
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
    /// The window's size when no keyboard covers part of it: what says where a `tab_view` has its places.
    window: ui.Size = ui.Size { w: 0.0, h: 0.0 }
}
```

### vein.System.follow

Follows a system event. Call it for every event, before `ui.ios.route`.

```blood
pub fn System.follow<Msg>(mut s: System, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent)
```

### Env

Every component takes one. Make it at the top of `draw`: `let e = s.system.env(vein.Theme {})`.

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
    /// `System.window`.
    window: ui.Size = ui.Size { w: 0.0, h: 0.0 }
    /// The page takes the column of `space.wide`: see `wide_page`.
    broad: bool = false
}
```

### vein.System.env

```blood
pub fn System.env(s: System, theme: Theme) -> Env
```

### vein.Env.say

Words of your own, in the owner's language. Write the English sentence in the call, as a literal: `vein` finds it
there and `words/<lang>.json` translates it. Without a translation it is shown as written.

```blood
vein.button(mut v, e, "save", e.say("Save"), .Save)
vein.button(mut v, e, "book", e.say("Book|verb"), .Book)   // shows "Book"
```

```blood
pub fn Env.say(e: Env, key: str) -> str
```

### vein.Env.fill

A sentence with gaps, filled by name. A translation puts them where its language wants them.

```blood
vein.label(mut v, e, "hello", e.fill("Hello, {name}", [("name", s.name.clone())]))
```

```blood
pub fn Env.fill(e: Env, key: str, gaps: [(str, str)]) -> str
```

### vein.Env.count

A sentence that counts: `one` for 1, `other` for the rest, or the forms the owner's language has. `{n}` is the
number, as they write numbers. Its other gaps are filled as `fill` does.

```blood
vein.label(mut v, e, "sets", e.count("{n} set", "{n} sets", s.sets))
vein.label(mut v, e, "left", e.count("{n} set left, {name}", "{n} sets left, {name}", left, [("name", s.name.clone())]))
```

```blood
pub fn Env.count(e: Env, one: str, other: str, n: u64, gaps: Vec<(str, str)> = []) -> str
```

### vein.Env.in_language

This part of the screen in one of the app's other languages, such as "de", or in English, "en". Months and days are
then named in it too. Numbers and dates stay written as the phone's owner writes them.

```blood
let shown = if s.german { e.in_language("de") } else { e }
```

```blood
pub fn Env.in_language(e: Env, tag: str) -> Env
```

### vein.System.say

`Env.say` outside `draw`, for `on`: the words of a notification.

```blood
pub fn System.say(s: System, key: str) -> str
```

### vein.System.fill

`Env.fill` outside `draw`.

```blood
pub fn System.fill(s: System, key: str, gaps: [(str, str)]) -> str
```

### vein.Env.with

The same `Env` with the theme changed, for one place or a part of the screen:

```blood
let red = e.with { t => t.colors.tint = vein.same(0xdc2626u32) }
vein.button(mut v, red, "delete", "Delete", .Delete, vein.ButtonSpec { style: .Prominent })
```

What `Theme.only` set for a kind has the last word over this, inside that kind of component. To beat it for one
place, narrow first and change after: `e.tuned(.Button).with { t => t.shape.control = 40.0 }`.

```blood
pub fn Env.with(e: Env, change: |mut Theme| -> ()) -> Env
```

### vein.Env.in_bar

For a row of your own at the top of a sheet or a page: an `icon_button` drawn with it stands on a ground, as those
of a bar do. The `leading` and `trailing` of a sheet or a page do so by themselves.

```blood
pub fn Env.in_bar(e: Env) -> Env
```

### vein.Env.disabled

Controls take no touches and look faint while `off`: `vein.toggle(mut v, e.disabled(!s.online), ...)`.

```blood
pub fn Env.disabled(e: Env, off: bool) -> Env
```

### vein.Env.loading

A button shows a spinner for its words and takes no touches while `busy`. Other controls are disabled.

```blood
pub fn Env.loading(e: Env, busy: bool) -> Env
```

### vein.Env.is_disabled

```blood
pub fn Env.is_disabled(e: Env) -> bool
```

### vein.Env.tuned

The `Env` as `Theme.only` wants it for one kind of component. Every component starts with it.

```blood
pub fn Env.tuned(e: Env, kind: Component) -> Env
```

### vein.Env.ringed

`s` with the theme's focus ring color, for a control the keyboard can reach. One that stands in no `pane` or Vein
root, which say the color for what is in them, has the engine's own red ring without it.

```blood
pub fn Env.ringed(e: Env, s: ui.Style) -> ui.Style
```

### vein.Env.unseen

The style of a button that shows nothing of its own, but for the ring of the keyboard in the theme's color.

```blood
pub fn Env.unseen(e: Env) -> ui.Style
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
const PROTEIN: vein.Ink = .Own(0)
vein.Theme { colors: vein.Colors { own: [vein.tone(0xe0245eu32, 0xff5c8au32); 8] } }
vein.span(mut v, e, "grams", "32 g", .Body, PROTEIN)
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

### vein.Env.pt

Points for a size that follows the user's text size.

```blood
pub fn Env.pt(e: Env, size: f32) -> f32
```

### vein.Env.over_media

For controls that lie over a video or a picture: light on dark in both looks, as what is under them is not the theme's.

```blood
pub fn Env.over_media(e: Env) -> Env
```

### vein.Env.face

The face number of a design at a weight, `ui.FACE_REGULAR` to `_BOLD`, for text you set yourself. A family that
app.json does not have is the system font.

```blood
pub fn Env.face(e: Env, design: Design, weight: u8) -> u8
```

### vein.Env.type_at

The theme's font at `size` points. `weight` is `ui.FACE_REGULAR`, `_MEDIUM`, `_SEMIBOLD` or `_BOLD`.

```blood
pub fn Env.type_at(e: Env, size: f32, weight: u8, align: ui.TextAlign) -> ui.Font
```

### vein.Env.type_of

The same in another design than the theme's, for one text: `e.type_of(vein.family("Caveat"), e.pt(24.0), ui.FACE_BOLD, .Left)`.

```blood
pub fn Env.type_of(e: Env, design: Design, size: f32, weight: u8, align: ui.TextAlign) -> ui.Font
```

### vein.Env.font_in

A text style in another design: `e.font_in(vein.family("Caveat"), .Title)`.

```blood
pub fn Env.font_in(e: Env, design: Design, style: TextStyle) -> ui.Font
```

### vein.Env.font

```blood
pub fn Env.font(e: Env, style: TextStyle) -> ui.Font
```

### vein.Env.of

A theme color as it is now, in light or dark mode.

```blood
pub fn Env.of(e: Env, t: Tone) -> ui.Color
```

### vein.Env.lifted

`c` where it is drawn: on a sheet it is washed with `colors.lift`, so that it stays above the sheet.

```blood
pub fn Env.lifted<Msg>(e: Env, v: ui.View<Msg>, c: ui.Color) -> ui.Color
```

### vein.Env.card

The color of a card drawn here: `colors.card`, lifted on a sheet.

```blood
pub fn Env.card<Msg>(e: Env, v: ui.View<Msg>) -> ui.Color
```

### vein.Env.color

```blood
pub fn Env.color(e: Env, ink: Ink) -> ui.Color
```

### vein.Env.accent

The tint as something is filled with it. `color(.Tint)` is what words and icons in the tint take, which a look may
make lighter than the fill (`Colors.tinted`).

```blood
pub fn Env.accent(e: Env) -> ui.Color
```

### vein.Env.fill_ink

The color a mark of `ink` is filled with, such as a bar of a chart: the tint as fills take it, and the named colors as
`Colors.fills` has them. A component of your own that fills with an `Ink` asks for this.

```blood
pub fn Env.fill_ink(e: Env, ink: Ink) -> ui.Color
```

### vein.Env.on_fill

White or black, whichever can be read better on `fill`.

```blood
pub fn Env.on_fill(e: Env, fill: ui.Color) -> ui.Color
```

### vein.Env.words_in

The same `Env`, in which words in the tint, such as a plain button's, are in `ink` instead. Fills and switches keep
the tint.

```blood
vein.button(mut v, e.words_in(.Secondary), "manage", "Manage…", .Manage)
```

```blood
pub fn Env.words_in(e: Env, ink: Ink) -> Env
```

### vein.Env.corners

The corners for a radius of the theme.

```blood
pub fn Env.corners(e: Env, r: f32) -> ui.CornerShape
```

### vein.Env.outlined

`s` with corners of radius `r`, and the theme's outline when it has one.

```blood
pub fn Env.outlined(e: Env, s: ui.Style, r: f32) -> ui.Style
```

### vein.Env.keyed

`s` as a key that can be pressed: its ground catches the light along the top edge when it is dark, and stands on a
lip when it is light. `high` is how high it is.

```blood
pub fn Env.keyed(e: Env, s: ui.Style, r: f32, high: f32) -> ui.Style
```

### Pane

A floating surface. `Knob` is the moving part of a control.

```blood
pub enum Pane { Bar, Panel, Knob }
```

### vein.Env.pane

The style of a pane with corner radius `r`: the theme's panel color, or its knob's, and the shadow under it.

```blood
pub fn Env.pane(e: Env, pane: Pane, r: f32) -> ui.Style
```

### vein.pane

Any content on a floating surface. Set the size in `b`. Declare it after what it should cover.

```blood
pub fn pane<Msg>(mut v: ui.View<Msg>, e: Env, key: str, b: ui.Box, kind: Pane, radius: f32, body: |mut ui.View<Msg>, move Env| -> ())
```

### vein.centered

Padding that centers one line of `pt` text in a field or button `h` high, with `x` at its sides:
`ui.Style { pad: vein.centered(12.0, 44.0, 17.0) }`. Without it the words sit at the top.

```blood
pub fn centered(x: f32, h: f32, pt: f32) -> ui.Insets
```

### vein.shape

A colored shape. Use `.Capsule`, `.Circle`, `.Rounded` or `.Squircle` for the corners.

```blood
pub fn shape<Msg>(mut v: ui.View<Msg>, key: str, w: ui.Sizing, h: ui.Sizing, color: ui.Color, corners: ui.CornerShape, radius: f32)
```

## Feel

### Take

What takes a card up. `.Hold` is a finger that rests on it. `.Touch` is any finger that moves on it, for a page that
is being arranged: a page that scrolls is then scrolled beside its cards.

```blood
pub enum Take { Hold, Touch }
```

### Feel

Change it for every page with `Theme.feel`, and for one with `Env.with`:

```blood
vein.Theme { feel: vein.Feel { lean: 0.0, haptics: false } }
board.grid(mut v, e.with { t => t.feel.wobble = 2.0 }, "home", grid, send) { mut v, at => body(mut v, at) }
```

A spring that is `.None` is the theme's own (`Theme.motion`).

```blood
pub struct Feel {
    /// Times as large a card is in the hand, 1 for no larger. `.None` is each component's own.
    pub lift: Option<f32> = .None
    /// How much a carried card leans as it is pulled along: 1 is Vein's, 0 none.
    pub lean: f32 = 1.0
    pub take: Take = .Hold
    /// The spring the others make room on.
    pub room: Option<motion.Spring> = .None
    /// The spring a card that was let go comes down on.
    pub drop: Option<motion.Spring> = .None
    /// The spring it rises into the hand on.
    pub rise: Option<motion.Spring> = .None
    /// The phone's knock as a card is taken and lands, and a tick at each new place.
    pub haptics: bool = true
    /// Degrees a card of an arranged page sways either way, as the icons of a home screen do. 0 for none. A large card
    /// sways less.
    pub wobble: f32 = 0.0
    /// Points a card that stands free on an arranged page is inside its place, on each side.
    pub stand: f32 = 4.0
}
```

## Find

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

### vein.flash_step

`jump` is the row's `Row.flash`, and `since` the seconds gone by since it last changed.

```blood
pub fn flash_step(phase: Flash, jump: u64, since: f32) -> Flash
```

### vein.find_field

The search field of a sidebar: compact, with the signs of `shortcut` at its end where there is a mouse, until
something is typed, and a button that clears it after. `asked` goes up each time the app's shortcut wants it to take the keyboard. Escape
clears it.

```blood
pub fn find_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, asked: u64, send: |move str| -> Msg, shortcut: str = "cmd+k")
```

### Find

Where a search of the settings stands. Keep one in your app, `find: vein.Find = vein.Find {}`.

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

### vein.Find.jump

Goes to the row `key`, which `flash` then shades.

```blood
pub fn Find.jump(mut f: Find, key: str)
```

### vein.Find.flash

What to put in `Row.flash` or `Cell.flash` for the row `key`.

```blood
pub fn Find.flash(f: Find, key: str) -> u64
```

### vein.found

Whether `words` are all in `text`, ignoring case.

```blood
pub fn found(text: str, words: str) -> bool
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
    /// On a phone the answers stand at the foot of the page, by the thumb, and the question stays at the top. What does
    /// not fit between them scrolls with it. A wider window keeps them under the question.
    pub low: bool = false
    /// False where a pick is all there is to do, and the app goes on from it by itself. The button's room stays, so
    /// that the answers stand at one height from page to page. The app goes on from a pick of what is already chosen
    /// too, or whoever came back has no way on.
    pub button: bool = true
}
```

### vein.steps

Fills the screen it is given, such as a page without a bar or a `cover` drawn at the root, over the tabs. The app holds `at`, so it can pass questions
over; `body` draws the answers of the page with that number, also of the one on its way out. Pages slide forward or
back, and only fade for someone who asked for less motion. Back is also Android's Back and a swipe from the left
edge, and Return is "Continue". Right to left the pages and the swipe are the other way round.

```blood
vein.steps(mut v, e, "ask", vein.Steps { at: s.at, of: 2, title: titles[s.at], ready: s.ready() }, { x => .Step(x) }) { mut v, at =>
    if at == 0 { s.goal_answers(mut v, e) } else { s.day_answers(mut v, e) }
}
```

```blood
pub fn steps<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move flow: Steps, send: |StepEvent| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Foot

### vein.over_foot

How many points at the foot of the window to keep clear of right now: the home indicator, or what floats there, such
as the bar of a `tab_view` with a `bottom_accessory` over it. `toast` stands this high by itself. It is for something
of your own that you declare beside those bars rather than in them, such as a key that floats:

```blood
v.col("fab", ui.Box { h: .Fill, justify: .End, align: .End, pad: ui.Insets { left: 0.0, top: 0.0, right: 16.0, bottom: vein.over_foot(v, e) + 12.0 } }) { mut v => key(mut v, e) }
```

Ask after the bars are declared. A page that has the whole window and one under the keyboard have none of them, and
nor has the window while a sheet, a cover or a dialog at its foot lies over them.

```blood
pub fn over_foot<Msg>(v: ui.View<Msg>, e: Env) -> f32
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

### vein.navigation

A screen with a navigation bar over a scrolling `form`. Your app keeps its own path of screens and
draws the top one, giving each a different `key`. A page of `places_view` uses it too: beside a sidebar that a mouse
uses, the bar is a window's header. A title too long for the room in the bar is shown large under it, and its
subtitle with it.

The titles take their fonts from the theme: `text.large_title`, `text.title` (the weight), `text.headings` (the design)
and `text.headline` for the small one. Change them for bars alone with `Theme.only` or `Env.with` for `.NavBar`.

```blood
pub fn navigation<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, send: |BarTap| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### vein.hero_navigation

`navigation` whose page begins with a hero, such as a dish's photo or a place's map: `high` points of `hero`, as wide
as the page, reaching under the header, with the header's buttons on it. The large title stands under it, and the
header takes its own ground once the hero has gone under it. It is at most 45 % of the window's height, so that a
phone lying down keeps its page, and `hero` is given the width and height it has. Pulled down, it grows from its top, except
with Reduce Motion. Where the header is a window's, on a `split_view`'s page with a mouse, it stands under it. With
`high` 0 this is `navigation`, and the page does not move when one becomes the other.

```blood
vein.hero_navigation(mut v, e, "dish", vein.Bar { title: s.name.clone(), back: true }, { _t => .Back }, 260.0,
    { mut v, wide, high => vein.picture(mut v, e, "photo", s.photo.clone(), "", wide, high, vein.PictureSpec { radius: .Some(0.0) }) }) { mut v => .. }
```

```blood
pub fn hero_navigation<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, send: |BarTap| -> Msg, high: f32, hero: |mut ui.View<Msg>, f32, f32| -> (), body: |mut ui.View<Msg>| -> ())
```

### vein.screen

`navigation` for a bar with nothing to tap.

```blood
vein.screen(mut v, e, "about", vein.Bar { title: "About" }) { mut v => vein.text(mut v, e, "v", "1.0", .Body, .Primary) }
```

```blood
pub fn screen<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, bar: Bar, body: |mut ui.View<Msg>| -> ())
```

### vein.scroll_edge

The edge of a bar of your own, over content scrolled beneath it, from the top of the box it is put in (with `foot`,
from its foot, for a bar at the bottom): at full strength for `solid` points, then gone over `fade`, as `Theme.edge`
draws Vein's own bars. `opacity` fades all of it. Name the scroll view, or the box with one, that runs under it in
the open container as `under`, and it comes in only as that goes under.

```blood
v.stack("page", ui.Box { h: .Fill }) { mut v =>
    v.scroll("list", ui.Box { h: .Fill }) { mut v => rows(mut v) }
    vein.scroll_edge(mut v, e, "edge", e.look.safe.top + 44.0, 24.0, under: "list")
}
```

```blood
pub fn scroll_edge<Msg>(mut v: ui.View<Msg>, e: Env, key: str, solid: f32, fade: f32, opacity: f32 = 1.0, under: str = "", foot: bool = false)
```

## Hold button

### HoldSpec

What a `hold_button` shows and does besides its press.

```blood
pub struct HoldSpec<Msg> {
    pub sign: str = ""
    /// All the signs it changes among, for one that changes its own.
    pub signs: Vec<str> = []
    /// On a plate of the accent.
    pub loud: bool = false
    pub starts: Option<Msg> = .None
    pub ends: Option<Msg> = .None
}
```

### vein.hold_button

A key with one symbol that can be pressed and held. `words` is what a screen reader calls it.

A press sends `msg`. Held, it sends `starts`, and on letting go `ends`, as a microphone does. Without `msg`, a press
does what a hold does, for whoever cannot hold: one sends `starts` and the next `ends`, and a screen reader says
whether it is on. The key remembers that itself, so if something else can end what it started, give it a `msg` and
let your app decide. A `loud` key stands on a plate of the accent. To change its symbol in place, give `signs` all it
changes among: the new one grows out of the old, and `""` is none, with nothing to press.

```blood
vein.hold_button(mut v, e, "talk", "Talk", .None, vein.HoldSpec { sign: "mic", starts: .Some(.Talk), ends: .Some(.Done) })
```

```blood
pub fn hold_button<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, words: str, msg: Option<Msg>, spec: HoldSpec<Msg>)
```

## Hooks

### vein.live

The number that moves a component, so that you can follow it or take it over. `.None` before the component was
drawn, and for kinds that have none to give.

Call it where you draw the component, with the same `key`: a toggle's knob is 0 off and 1 on, a slider's thumb 0 to
1, and a sheet, menu, alert, popover, toast or disclosure group 0 gone and 1 all there.

```blood
let open = vein.live(v, "filters", .Sheet)
let dim = if open is .Some(s) { s.x } else { 0.0 }
```

```blood
pub fn live<Msg>(v: ui.View<Msg>, key: str, kind: Component) -> Option<ui.Slide>
```

### vein.drive

Puts a component's animation at `x` and holds it there, as a finger would: a sheet half open, or a disclosure group
opened by how far the page was scrolled. Call it in every draw while you drive it, then `release` it.

```blood
pub fn drive<Msg>(mut v: ui.View<Msg>, key: str, kind: Component, x: f32)
```

### vein.release

Lets go of a driven animation, which springs on to `to`. The component still goes where its own state says once you
stop asking, so change that state too (open the sheet, set the toggle).

```blood
pub fn release<Msg>(mut v: ui.View<Msg>, key: str, kind: Component, to: f32, token: motion.Token)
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

### vein.animate

`v.spring` that also says when it has finished, to start the next thing.

```blood
let a = vein.animate(mut v, "fill", s.progress, e.theme.motion.settle)
if a.arrived { v.answer(.Filled) }
```

```blood
pub fn animate<Msg>(mut v: ui.View<Msg>, name: str, target: f32, token: motion.Token) -> Anim
```

### vein.clock

Seconds since `running` turned true, 0 while it is false. The page is drawn in every frame while it runs, so stop it
(`running: false`) when what you show is done. With Reduce Motion on it is already long past every end.

```blood
pub fn clock<Msg>(mut v: ui.View<Msg>, name: str, running: bool) -> f32
```

### vein.waited

Whether `secs` seconds have passed since `running` turned true; false while it is false. For something that only
waits: nothing is drawn meanwhile, and one draw is asked for when the time is up. Waiting is not
moving, so it takes as long under Reduce Motion.

```blood
pub fn waited<Msg>(mut v: ui.View<Msg>, name: str, running: bool, secs: f32) -> bool
```

### vein.shakes

The box that is open shakes its head, once each time `no` turns true: a wrong code, a press that is turned down. With
Reduce Motion it stays still, so say what is wrong in words or color too.

```blood
v.row("code", ui.Box {}) { mut v =>
    vein.shakes(mut v, "wrong", s.wrong)
    places(mut v)
}
```

```blood
pub fn shakes<Msg>(mut v: ui.View<Msg>, name: str, no: bool, points: f32 = 6.0)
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

### vein.keyframes

The value at `t` seconds of keyframes in order of time. Before the first it is the first, after the last the last.

```blood
let t = vein.clock(mut v, "shake", s.wrong)
let x = vein.keyframes(t, [vein.Key { at: 0.0, value: 0.0 }, vein.Key { at: 0.08, value: -10.0 }, vein.Key { at: 0.16, value: 8.0 }, vein.Key { at: 0.26, value: 0.0 }])
```

```blood
pub fn keyframes(t: f32, keys: [Key]) -> f32
```

### vein.after

How far a spring from 0 to 1 is that starts `delay` seconds into the clock `t`. For sequences: give each step its
own delay. For a list, `vein.after(t, i.to_f32() * 0.04, spring)` staggers the rows.

```blood
pub fn after(t: f32, delay: f32, token: motion.Token) -> f32
```

### Pose

How something looks on its way: moved, scaled and faded.

```blood
pub struct Pose { pub dx: f32 = 0.0, pub dy: f32 = 0.0, pub scale: f32 = 1.0, pub opacity: f32 = 1.0 }
```

### vein.fade

The ways to appear that come with the framework. Each takes how far along it is, 0 gone and 1 there, so writing your
own is writing one more of these:

```blood
fn swing(p: f32) -> vein.Pose { vein.Pose { dx: (1.0 - p) * -60.0, scale: 0.8 + 0.2 * p, opacity: p } }
vein.appear(mut v, e, "card", s.shown, vein.Appear { pose: .Some(swing) }) { mut v => ... }
```

```blood
pub fn fade(p: f32) -> Pose
```

### vein.rise

Comes up into its place as it fades in.

```blood
pub fn rise(p: f32) -> Pose
```

### vein.fall

Comes down into its place as it fades in.

```blood
pub fn fall(p: f32) -> Pose
```

### vein.from_left

Comes in from the left.

```blood
pub fn from_left(p: f32) -> Pose
```

### vein.from_right

Comes in from the right.

```blood
pub fn from_right(p: f32) -> Pose
```

### vein.pop

Grows to its size as it fades in.

```blood
pub fn pop(p: f32) -> Pose
```

### Appear

How to appear. `pose` is `vein.fade` when left out, and `token` the theme's `settle`. `delay` is in seconds.

```blood
pub struct Appear {
    pub pose: Option<fn(f32) -> Pose> = .None
    pub delay: f32 = 0.0
    pub token: Option<motion.Token> = .None
}
```

### vein.appear

Any piece of the page that comes and goes its own way. Keep calling it with `shown: false` so that it can leave: it
is gone from the page once it has. A spring with bounce overshoots a little, as `pop` shows well.

```blood
pub fn appear<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shown: bool, how: Appear, body: |mut ui.View<Msg>| -> ())
```

### vein.swap

Content that changes: when `which` does, the old leaves as the new one comes, both by `how.pose`. `body` draws the
content for a number, such as a step of a form or the chosen segment.

```blood
pub fn swap<Msg>(mut v: ui.View<Msg>, e: Env, key: str, which: u64, how: Appear, body: |mut ui.View<Msg>, u64| -> ())
```

## Icons

### Icon

Where the names differ. Leave one empty to use Apple's there:

```blood
vein.image(mut v, e, "like", vein.Icon { apple: "hand.thumbsup.fill", android: "thumb_up.fill", web: "lucide:thumbs-up" }.name(), 20.0, .Tint)
```

`android` also takes a Material Symbols name, with `.fill` for the filled one.

```blood
pub struct Icon { pub apple: str, pub android: str = "", pub web: str = "" }
```

### vein.Icon.name

The three in one text, which is how every component takes it.

```blood
pub fn Icon.name(i: Icon) -> str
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

### vein.chord

A shortcut as Vein writes them: "cmd+shift+k", "opt", "enter". The names are "cmd", "shift", "opt" (or "alt"),
"ctrl", "enter", "escape", "tab", "space", "backspace", "delete", "up", "down", "left", "right", "home", "end",
"f1" to "f12", or one character.

```blood
pub fn chord(words: str) -> Chord
```

### vein.chord_signs

The signs of the keys of a shortcut, one for each, in the order a Mac writes them: "cmd+shift+k" is ⇧, ⌘, K.

```blood
pub fn chord_signs(words: str) -> Vec<str>
```

### vein.chord_words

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

### vein.Keys.step

Takes in one system event and says whether any key changed.

```blood
pub fn Keys.step(mut k: Keys, ev: ui.engine.HostEvent) -> bool
```

### vein.Keys.holds

Whether every key of `words` is held.

```blood
pub fn Keys.holds(k: Keys, words: str) -> bool
```

### KeySize

How large a keycap is.

```blood
pub enum KeySize { Small, Large }
```

### vein.keycap

One key of a keyboard with `label` on it, going down while `down` is true. It sits on a side that it sinks into.

```blood
pub fn keycap<Msg>(mut v: ui.View<Msg>, e: Env, key: str, label: str, down: bool, size: KeySize = .Small)
```

### vein.key_hint

The keys of a shortcut side by side in a tray, as it is written in Vein: "cmd+k". Each goes down while it is held.
They are read from the left in a right-to-left app too.

```blood
pub fn key_hint<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shortcut: str, size: KeySize = .Small)
```

### vein.hint_down

Which caps of a shortcut are down, one for each of `chord_signs`, `since` seconds after the last press. A modifier
goes down on its own, and the last key with the whole shortcut. Where the system does not say when a key comes up, a
press is over after a moment.

```blood
pub fn hint_down(shortcut: str, held: Keys, since: f32) -> Vec<bool>
```

## Layout

### vein.column

Things under each other, `gap` apart. A group inside is a column with a smaller step.

```blood
vein.column(mut v, e, "head", .Lines) { mut v =>
    vein.span(mut v, e, "weight", "182.4 lb", .LargeTitle, .Primary)
    vein.span(mut v, e, "about", "Trend weight", .Subheadline, .Secondary)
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

### vein.beside

Things side by side, centred on each other, `gap` apart. When there is no room their words give way, the longest
first, and no word is broken; what still does not fit goes to the next line.

With a `spacer` in it, or a column of words, it never wraps: what comes after stands at the far end and keeps its
width, what comes before gives way down to two lines, and after that the two stand one over the other, the value
under its words.

```blood
vein.beside(mut v, e, "total", .Near) { mut v =>
    vein.span(mut v, e, "what", "Eaten today", .Body, .Primary)
    vein.spacer(mut v)
    vein.span(mut v, e, "how_much", "2,140 kcal", .Body, .Secondary)
}
```

```blood
pub fn beside<Msg>(mut v: ui.View<Msg>, e: Env, key: str, gap: Gap, body: |mut ui.View<Msg>| -> ())
```

### vein.beside_with

`beside` on a shared baseline or along the top, or one that stacks when full instead of wrapping.

```blood
vein.beside_with(mut v, e, "figure", vein.Beside { gap: .Tight, line: .Baseline }) { mut v =>
    vein.span(mut v, e, "n", "1,847", .LargeTitle, .Primary)
    vein.span(mut v, e, "unit", "kcal", .Footnote, .Secondary)
}
```

```blood
pub fn beside_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Beside, body: |mut ui.View<Msg>| -> ())
```

### vein.padded

A box with `pad` inside and no ground. With a ground it is a `card`.

```blood
vein.padded(mut v, e, "note", .Group) { mut v => vein.text(mut v, e, "t", "Nothing here yet.", .Body, .Secondary) }
```

```blood
pub fn padded<Msg>(mut v: ui.View<Msg>, e: Env, key: str, pad: Gap, body: |mut ui.View<Msg>| -> ())
```

### vein.middle

In the middle of what is there, both ways: an empty state, a spinner.

```blood
vein.middle(mut v, e, "wait") { mut v => vein.activity(mut v, e, "spin") }
```

```blood
pub fn middle<Msg>(mut v: ui.View<Msg>, _e: Env, key: str, body: |mut ui.View<Msg>| -> ())
```

### vein.framed

As wide as there is room, and `wide_by_high` times as wide as it is high: a picture, a video, a map.

```blood
vein.framed(mut v, e, "cover", 16.0 / 9.0) { mut v => v.col("map", ui.Box.fill()) { mut _v => () } }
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

### vein.aside

A side at the start and a main part beside it, each a column of its own. Where the main part would get too narrow
they stand one over the other.

```blood
vein.aside(mut v, e, "page", vein.Aside {}, { mut v =>
    vein.text(mut v, e, "filters", "Filters", .Headline, .Primary)
}) { mut v =>
    vein.text(mut v, e, "results", "12 results", .Body, .Primary)
}
```

```blood
pub fn aside<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Aside, side: |mut ui.View<Msg>| -> (), main: |mut ui.View<Msg>| -> ())
```

## Liftable

### Lift

Something to lift with `vein.liftable`. `kind` says which targets take it and begins "app.", such as
"app.building"; `value` says which one it is, and `name` is what it is called, for a screen reader. With `aside` the
sheet or panel it comes out of gets out of the way as it leaves, and comes back after. A finger holds it, and then
drags; a mouse drags it at once. With `at_once` a finger need not hold: it lifts as soon as one drags it, across if
it stands in a list or a sheet, so that up and down still scroll.

```blood
pub struct Lift { pub kind: str, pub value: str, pub name: str, pub aside: bool = false, pub at_once: bool = false }
```

### LiftSpec

How something lifted lies: its copy in the hand on `ground` (`ui.StyleId.none()` for none), and the thing where it
stands shown `away` as much while the copy is away, 1 as it is.

```blood
pub struct LiftSpec { pub ground: ui.StyleId = ui.StyleId.none(), pub away: f32 = 1.0 }
```

### vein.liftable

Lets what `body` draws be lifted and let go on a `View.on_drop` that takes `what.kind`: the target is sent
`what.value` in `ui.Dropped.words`, with the point of it where it was let go. Let go anywhere else it goes back, and
nothing is sent. Escape, Back, a second finger or the system taking the touch call it off.

`body` is called for the thing where it stands, with `s.open` while its copy is away, and again for the copy in the
hand, with `s.lifted`.

The keyboard stops on it, and Return picks it up; with controls of its own in it, Shift+F10 or Control-Return does.
A screen reader has "Pick up" on it. Then each target on screen that would take it has "Put here", which puts it at
the target's middle: where the point matters, give another way to say it. Escape leaves it where it was.

```blood
vein.bare.liftable(mut v, e, "farm", vein.Lift { kind: "app.building", value: "farm", name: "Farm", aside: true }) { mut v, move s =>
    vein.text(mut v, e, "farm", "Farm", .Body, if s.open { .Secondary } else { .Primary })
}
```

```blood
pub fn liftable<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, what: vein.Lift, spec: vein.bare.LiftSpec = vein.bare.LiftSpec {}, body: |mut ui.View<Msg>, move vein.bare.State| -> ())
```

### vein.liftable

Lets what `body` draws be picked up and let go on a `View.on_drop` that takes `what.kind`, which is sent
`what.value` with the point of it where it was let go. `body` draws the thing: it stands as drawn, fades while its
copy is in the hand (`s.open`), and the copy (`s.lifted`) lies on a card with a shadow. Let go anywhere else it
flies back, and nothing is sent. See `vein.bare.liftable` for the keyboard, a screen reader and calling it off.

A target that is over is lit, and may ask what is over it to draw it there, or refuse it: `View.held_over` and
`View.refuse_drop`.

```blood
vein.liftable(mut v, e, "farm", vein.Lift { kind: "app.building", value: "farm", name: "Farm", aside: true }) { mut v, move s =>
    vein.text(mut v, e, "farm", "Farm", .Body, .Primary)
}
```

```blood
pub fn liftable<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, what: vein.Lift, body: |mut ui.View<Msg>, move vein.bare.State| -> ())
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

### vein.linked_text

SwiftUI's `Text` with links in it. It wraps in `wide` points, which it has to be told: the width of the screen less
what is beside it.

```blood
vein.linked_text(mut v, e, "legal", [
    vein.Words { words: "By continuing you agree to the " }, vein.Words { words: "Terms", go: .Some(.Terms) }, vein.Words { words: "." }
], v.width() - 32.0, vein.LinkedLook { style: .Footnote })
```

VoiceOver reads the sentence as one, and then each link.

```blood
pub fn linked_text<Msg: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, parts: [Words<Msg>], wide: f32, look: LinkedLook = LinkedLook {})
```

## List

### vein.lazy_section

A `section` of `count` rows, of which only those near the screen are drawn: for long ones. It goes inside a `form`,
`navigation` or sheet. `header` and `footer` are the words over and under the card, or "". `guess` is about how
high a row is, 52 for one line of text. `body` draws one row with `row`, `text` and so on.

`id` gives the key of the row at a place, as in `list`: a tick, a swipe and whatever else a row has going stay with
it when rows before it are added or removed.

```blood
vein.lazy_section(mut v, e, "tasks", s.tasks.len(), 52.0, "Tasks", "", { i => s.tasks[i].id }) { mut v, i =>
    vein.check(mut v, e, "done", s.tasks[i].text, s.tasks[i].done, { _on => .Toggle(s.tasks[i].id) })
}
```

```blood
pub fn lazy_section<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, guess: f32, header: str, footer: str, id: |u64| -> u64, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.lazy_grid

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
    pub make_room: motion.Token = motion.REFLOW
    pub appear: motion.Token = motion.REFLOW
    /// A row that is taken away.
    pub leave: motion.Token = motion.REFLOW
    /// A swiped row going back or staying open.
    pub swipe: motion.Token = motion.REFLOW
    /// The circles of edit mode.
    pub edit: motion.Token = motion.REFLOW
    pub scroll: motion.Token = motion.SETTLE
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
    /// The row closure draws the press itself, such as a ripple: `ListRow.pressed` goes from 0 to 1 on a spring, and
    /// `draw` runs while it does. Without this it is 0 or 1, and a press costs no `draw`.
    pub ripple: bool = false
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
    /// 0 to 1: under a finger, when rows are buttons. In between only with `ListSpec.ripple`.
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

### vein.list

The list `key` of `spec.count` rows. `id` gives the key of the row at a place, which stays the same when rows are
added, removed or moved: that is how rows know where to go. `body` draws a row with `row`, `text`,
`vein.cell` and so on. `send` turns what happens into your messages. Put it in a `form`, `navigation`,
`sheet` or other scroll view.

```blood
vein.list(mut v, e, "fruit", vein.ListSpec { count: s.fruit.len(), delete: true }, { i => s.fruit[i].id }, { x => .Fruit(x) }) { mut v, r =>
    if r.part is .Row { vein.text(mut v, e, "name", s.fruit[r.row].name, .Body, .Primary) }
}
```

```blood
pub fn list<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: ListSpec, id: |u64| -> u64, send: |ListEvent| -> Msg, body: |mut ui.View<Msg>, ListRow| -> ())
```

### vein.list_rows

The same with `row` saying what each row is like: its own buttons, whether it moves or is selected, its look.
`body` and `send` are each called from one place, which is what lets the closures inside them work.

```blood
pub fn list_rows<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: ListSpec, id: |u64| -> u64, row: |u64| -> RowSpec, send: |ListEvent| -> Msg, body: |mut ui.View<Msg>, ListRow| -> ())
```

## List row

### RowPicture

The picture at the start of a row.

```blood
pub enum RowPicture { None, Symbol(str), Image(str), Letters(str) }
```

### Detail

One thing of the line under a row's title: words, a symbol, or a colored letter with its value.

```blood
pub enum Detail {
    Words(str)
    Symbol(str)
    Mark(str, Tone, str)
    /// A command, in the monospaced face. It stands on a line of its own.
    Code(str)
}
```

### Row

What a row shows and does. Only the title has to be said.

```blood
pub struct Row<Msg> {
    pub title: str
    /// A quieter line under the title.
    pub caption: str = ""
    /// A line of small things under it: words, symbols, colored letters with their values, a command.
    pub detail: Vec<Detail> = []
    pub picture: RowPicture = .None
    /// At the end, quieter: what is set, how much. Where it does not fit beside the words it stands under them.
    pub value: str = ""
    /// What a tap on the row sends. Without one it is not pressed.
    pub tap: Option<Msg> = .None
    pub ends: Ends = .None
    /// Swiped, held for a menu, or chosen with a screen reader.
    pub actions: Vec<RowAction<Msg>> = []
    /// Change it to shade the row for a moment and scroll it into view, as after a search: see `Find`. 0 does nothing.
    pub flash: u64 = 0
}
```

### vein.row

A row of a list. In a `section` it is a row of the card.

```blood
vein.row(mut v, e, "wifi", vein.Row { title: "Wi-Fi", value: "Home", tap: .Some(.Wifi), ends: .Arrow })
```

```blood
pub fn row<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, move what: Row<Msg>)
```

### vein.row_with

A row with something of your own at its end: a switch, a badge, a button. It stays a thing of its own to a finger,
a screen reader and the keyboard when the row is pressed too. With a button 44 points wide, say `ends: .Button`.

```blood
vein.row_with(mut v, e, "sound", vein.Row { title: "Sound effects", picture: .Symbol("speaker.wave.2") }) { mut v =>
    vein.toggle(mut v, e, "on", "Sound effects", s.sound, { on => .Sound(on) }, true)
}
```

```blood
pub fn row_with<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, move what: Row<Msg>, end: |mut ui.View<Msg>| -> ())
```

## Markdown

### MarkdownEvent

What a press in a `markdown` asks for. Nothing happens by itself: your app opens, copies and ticks.

```blood
pub enum MarkdownEvent {
    /// A link was pressed: the web, mail, or one of your `schemes`. Open it, with `web.open` for the web.
    Open(str)
    /// Put `words` on the clipboard. For a code block's key, then `mark(key)` your `vein.Copied` for its check mark.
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
    /// The text is still coming in, as a reply does: marks that are half written are not shown, and inside a `scroll`
    /// only what is near the screen is made, until it ends.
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

### vein.markdown

Reads `text` as Markdown and draws it. For a text that is long or grows, keep a `markdown.Document` in your app and
draw it with `markdown_of`, so that it is not read again at every change.

```blood
vein.markdown(mut v, e, "reply", s.reply, { move x => .Text(x) })
```

```blood
pub fn markdown<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, text: str, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec = MarkdownSpec {})
```

### vein.markdown_of

Draws a document that your app keeps, such as one that grows while a reply streams in.

```blood
v.scroll("page", ui.Box { h: .Fill }) { mut v => vein.markdown_of(mut v, e, "doc", s.doc, { move x => .Text(x) }, vein.MarkdownSpec { lazy: true }) }
```

```blood
pub fn markdown_of<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, d: markdown.Document, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec = MarkdownSpec {})
```

### vein.markdown_with

`markdown_of` with drawing of your own: `own` is asked for every block, with a copy of it that is yours, and what it returns `true` for it has drawn.
So a fenced block ```` ```chart ```` becomes your chart, and any other block can look as you like.

```blood
vein.markdown_with(mut v, e, "doc", s.doc, { move x => .Text(x) }, vein.MarkdownSpec {}) { mut v, move block =>
    if block.kind is .Code { info, .. } { if info == "weight" { weight_chart(mut v, s); return true } }
    false
}
```

```blood
pub fn markdown_with<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, d: markdown.Document, send: |move MarkdownEvent| -> Msg, spec: MarkdownSpec, own: |mut ui.View<Msg>, move markdown.Block| -> bool)
```

## Markdown edit

### MarkdownEdit

What `markdown_edit` does to the selected words: marks around them, a mark before their lines, or what Return does.

```blood
pub enum MarkdownEdit { Bold, Italic, Code, Link, List, Task, Quote, Heading, Indent, Outdent, Enter }
```

### vein.markdown_edit

The edit for `what`, with bytes `from` to `to` of `words` selected. A mark that is already there is taken away.
Return (`.Enter`) goes on with a list, a task or a quote, and ends it on an empty item.

```blood
// A button of your own, for the editor under "note":
if v.selected("note") is .Some((from, to)) { vein.button(mut v, e, "bold", "Bold", .Edit(vein.markdown_edit(s.text, from, to, .Bold))) }
// and give the editor what it sent: vein.EditorSpec { edit: s.edit }
```

```blood
pub fn markdown_edit(words: str, from: u64, to: u64, what: vein.MarkdownEdit) -> ui.TextEdit from
```

## Markdown editor

### MarkdownDraft

What a `markdown_editor` holds: the words, plain Markdown, and an edit it has yet to type. Keep it in your state,
give it what the editor says with `take`, and read `words`.

```blood
pub struct MarkdownDraft {
    pub words: str
    pub edit: Option<ui.TextEdit> = .None
}
```

### MarkdownSaid

What a `markdown_editor` says. Hand it to `MarkdownDraft.take`.

```blood
pub enum MarkdownSaid {
    /// The words as they are now.
    Words(str),
    /// Return, or words put over a selection: see `vein.EditorSaid`.
    Entered(u64, u64, str),
    /// A button or a key asks for this, with these bytes selected.
    Do(vein.MarkdownEdit, u64, u64),
    Undo,
    /// A press in the preview. `take` ticks a box; opening a link or copying code is yours.
    Pressed(vein.MarkdownEvent),
}
```

### vein.MarkdownDraft.take

Takes what the editor said: the new words, or an edit for it to type.

```blood
.Note(said) => s.note.take(move said)
```

```blood
pub fn MarkdownDraft.take(mut d: vein.MarkdownDraft, move said: vein.MarkdownSaid)
```

### MarkdownEditorSpec

```blood
pub struct MarkdownEditorSpec {
    /// How many lines high the words are; 0 fills the height it is given.
    pub lines: u64 = 0
    /// The keyboard comes up with it.
    pub begins: bool = false
    /// The row of buttons under the words, which stands over a phone's keyboard.
    pub bar: bool = true
    /// The words plain, and on a window wide enough how they read beside them. A box ticked there is ticked in the words.
    pub preview: bool = false
}
```

### vein.markdown_editor

Markdown written as it is: marks fade beside the words they style. Return goes on with a list and ends it on an empty
item, Tab indents, an address pasted onto words makes them a link, and Command or Ctrl with B, I and K do what the
buttons do.

```blood
vein.markdown_editor(mut v, e, "note", "Write", s.note, { move said => .Note(move said) })
// In on():  .Note(said) => s.note.take(move said)
```

```blood
pub fn markdown_editor<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, hint: str, draft: vein.MarkdownDraft, send: |move vein.MarkdownSaid| -> Msg, spec: MarkdownEditorSpec = MarkdownEditorSpec {})
```

## Markdown styles

### vein.markdown_styles

The runs for a `styled_editor` of Markdown: bytes `from` to `to` of `words`, a stretch from the start of a paragraph
to the end of one. The words stay as they are typed; only how they are drawn says what they are.

```blood
vein.styled_editor(mut v, e, "note", "Write", s.text, { words, from, to => vein.markdown_styles(e, words, from, to) }, { move said => .Editor(move said) })
```

```blood
pub fn markdown_styles(e: Env, words: str, from: u64, to: u64) -> Vec<ui.TextRun>
```

## Masonry

### Masonry

What a `masonry` is like. Only `count` has to be given.

```blood
pub struct Masonry {
    pub count: u64
    pub columns: u64 = 2
    /// As many columns as fit with each at least this wide, and never fewer than `columns`. 0 is always `columns`.
    pub least_width: f32 = 0.0
    /// Between columns, and between the items of one.
    pub gap: Gap = .Near
    /// About how high an item is, in points.
    pub guess: f32 = 200.0
    /// Report `.More` when this many items or fewer are left below the screen. 0 is never.
    pub more: u64 = 0
}
```

### MasonryEvent

What a `masonry` tells your app.

```blood
pub enum MasonryEvent {
    /// Few items are left below the screen (`Masonry.more`): load the next ones.
    More
}
```

### vein.masonry

`spec.count` items in columns, each in the column that is shortest when its turn comes, inside a page that scrolls.
Only those near the screen are drawn. `id` gives each a key, as for `list`: its height and, while the app runs, its
column go with the key. New items at the end move nothing; a change further up places everything from there on again,
and a new width places all again, both around the item at the top of the screen. A screen reader and the Tab key take
the items by number.

```blood
let spec = vein.Masonry { count: s.photos.len(), more: 6 }
vein.masonry(mut v, e, "wall", spec, { i => s.photos[i].id }, { _ => .LoadMore }) { mut v, i => card(mut v, e, s.photos[i]) }
```

```blood
pub fn masonry<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: Masonry, id: |u64| -> u64, send: |MasonryEvent| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.masonry_sized

The same when the app knows how high each item is at a given width, in points, before drawing it: pictures whose
sides it knows. Every place is then exact from the start.

```blood
vein.masonry_sized(mut v, e, "wall", spec, { i => s.photos[i].id }, { i, width => width / s.photos[i].ratio }, { _ => .LoadMore }) { mut v, i =>
    photo(mut v, e, s.photos[i])
}
```

```blood
pub fn masonry_sized<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, spec: Masonry, id: |u64| -> u64, height: |u64, f32| -> f32, send: |MasonryEvent| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

## Menu

### MenuPlace

Where a menu opens: `At` what opened it, as SwiftUI's `Menu` does. `On` it, for a button that was held (`on_hold`)
and is smaller than the menu: its top is just above the button, as on iOS. `Beside` it, for something held that
should stay in sight.

```blood
pub enum MenuPlace { At, On, Beside }
```

### MenuSpec

`checked` puts a checkmark on one choice.

```blood
pub struct MenuSpec { pub place: MenuPlace = .At, pub checked: Option<u64> = .None }
```

### vein.menu

A menu at `from`, what opened it, such as the button that was tapped. `.None` for `from` hides it, and while it is
open it goes where the control at `from` goes. `send` gets the index, or `.None` for a tap outside: keep it open after
a choice to tick several. A finger can also slide over the choices and let go on one, even the finger whose holding
opened the menu.

```blood
vein.menu(mut v, e, "sort", [vein.Action { words: "Name" }, vein.Action { words: "Date" }], s.from, { i => .Sort(i) })
```

```blood
pub fn menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, actions: [Action], from: Option<ui.Rect>, send: |Option<u64>| -> Msg, spec: MenuSpec = MenuSpec {})
```

### vein.menu_with

`menu` with lines of your own: your block draws what is in each, with `s.value` its place in `actions`, `s.on` a
tick, `s.active` under a finger, the mouse or a press, `s.pressed` and `s.disabled`. The panel and how it grows, the
plate, titles and dividers, keys, the slide and what a screen reader hears stay Vein's; the words in `actions` are
what it hears, and how wide and high the lines are comes from them.

```blood
vein.menu_with(mut v, e, "tint", actions, s.from, { i => .Tint(i) }) { mut v, move s =>
    let i = s.value.to_u64()
    swatch(mut v, e, i)
    vein.span(mut v, e, "name", actions[i].words, .Body, .Primary)
}
```

```blood
pub fn menu_with<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, actions: [Action], from: Option<ui.Rect>, send: |Option<u64>| -> Msg, spec: MenuSpec = MenuSpec {}, body: |mut ui.View<Msg>, move vein.bare.State| -> ())
```

### Picked

What a `command_menu` was closed with: the chosen command's own message, if one was chosen.

```blood
pub struct Picked<Msg> { msgs: Vec<Msg> }
```

### vein.Picked.run

Sends the chosen command's message.

```blood
.More(picked) => { s.more = .None; picked.run(mut cmds) }
```

```blood
pub fn Picked.run<Msg: std.Clone + std.Storable>(p: Picked<Msg>, mut cmds: ui.Cmds<Msg>)
```

### vein.command_menu

A menu of what the app can do, at `from`: the same `vein.Command`s the palette and `commands` take. A `group` heads its
part, and `keys` are shown: `commands` or the palette hears them, and the menu itself while it is open. `send` gets
what was picked, or nothing for a tap outside: close the menu and `run` it.

```blood
pub fn command_menu<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, from: Option<ui.Rect>, commands: [Command<Msg>], send: |move Picked<Msg>| -> Msg)
```

## Meter

### MeterSpec

How a `meter` reads.

```blood
pub struct MeterSpec {
    /// What is aimed at or kept under, counted as the value is. It is marked on the scale. 0 marks none.
    pub goal: f32 = 0.0
    /// What the far end stands for. 0 is a little past the goal, or the value once that is further.
    pub top: f32 = 0.0
    /// The strokes up to the value.
    pub ink: Ink = .Primary
    /// The needle at the value.
    pub needle: Ink = .Tint
    /// How high the needle is, in points. 0 is the theme's pulse line with its needle.
    pub high: f32 = 0.0
    /// What a screen reader says. Empty, the meter says nothing, as beside a number that says it.
    pub words: str = ""
}
```

### vein.meter

A scale as wide as the box it is in, lit up to `value`, with a needle there and a mark at the goal. It sweeps out
from nothing when it appears and travels to each new value, on `theme.motion.grow`. Nothing of that runs `draw`,
and with Reduce Motion it is simply there.

```blood
vein.meter(mut v, e, "kcal", 1285.0, vein.MeterSpec { goal: 2545.0, words: "1,285 of 2,545 calories" })
```

```blood
pub fn meter<Msg>(mut v: ui.View<Msg>, around: Env, key: str, value: f32, spec: MeterSpec)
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
    /// The tab bar and what stands before and after it are one piece: one ground holds them all, so that an
    /// `action_button` beside the bar is a key of it rather than a second thing over the page.
    pub tab_joined: bool = false
    /// In a window 900 points wide or more, and more than 500 high, the places of a `tab_view` stand down the left as a
    /// sidebar. Off, they stay in the bar at the foot.
    pub tab_beside: bool = true
    /// A small square of colour that stands for something, as beside a name in a legend.
    pub mark: f32 = 2.0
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
    pub field_pad: f32 = 16.0
    pub search_h: f32 = 44.0
    pub progress_h: f32 = 14.0
    pub activity: f32 = 20.0
    pub gauge: f32 = 58.0
    /// The figures of a reading, and how large its unit is beside them.
    pub reading: f32 = 40.0
    pub reading_unit: f32 = 0.42
    pub check: f32 = 20.0
    /// A box of a code field, at its widest, and the figure in it.
    pub code_w: f32 = 46.0
    pub code_h: f32 = 52.0
    pub code_text: f32 = 22.0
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
    pub tab_text: f32 = 11.0
    /// Clear inside a tab bar, round its places.
    pub tab_air: f32 = 5.0
    /// The widest a sheet gets in a large window, and the little bar at its top.
    pub sheet_max: f32 = 560.0
    pub grabber_w: f32 = 36.0
    pub grabber_h: f32 = 4.0
    /// From the top of a sheet to it.
    pub grabber_top: f32 = 7.0
    pub sheet_bar: f32 = 52.0
    /// How far under the safe area a large sheet on a phone stops.
    pub sheet_top: f32 = 10.0
    /// Between a sheet's bar and its body.
    pub sheet_inset: f32 = 8.0
    /// How large the page is drawn behind a sheet pulled all the way up. With 1 it is left as it is, its corners too: for a
    /// page that is dear to paint, such as a world, which would otherwise be painted anew all the while a sheet moves.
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
    /// A `board.grid`: the narrowest a column gets before there is one less (two at least), the space between cards, and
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

### vein.glide

A number on its way to `target`. It begins at `start` when the component appears, where `v.spring` would begin at
the end.

```blood
pub fn glide<Msg>(mut v: ui.View<Msg>, name: str, start: f32, target: f32, token: motion.Token) -> f32
```

### vein.unfold

What opens out from under what stands above it: as high as the part of its way it is on and cut off meanwhile, so
that what follows moves with it, and not there at all while it is shut. Turned around midway it goes back from where
it is. `accordion` is made of it. Among the rows of a section, what it opens are rows
of that card too: put them in a `section` of their own to set them in a step.

```blood
vein.unfold(mut v, e, "reply", s.replying) { mut v =>
    vein.button(mut v, e, "send", "Send", .Send)
}
```

```blood
pub fn unfold<Msg>(mut v: ui.View<Msg>, e: Env, key: str, open: bool, body: |mut ui.View<Msg>| -> ())
```

## Navigation

### Path

The screens pushed on a `navigation_stack`, newest last. `T` is whatever tells your screens apart. A popped one
stays in `left`, so that it can still be drawn while it slides away.

```blood
pub struct Path<T> { pub items: Vec<T> = [], pub left: Vec<T> = [] }
```

### vein.Path.push

```blood
pub fn Path.push<T>(mut p: Path<T>, move screen: T)
```

### vein.Path.pop

```blood
pub fn Path.pop<T>(mut p: Path<T>)
```

### vein.Path.clear

Back to the first screen.

```blood
pub fn Path.clear<T>(mut p: Path<T>)
```

### vein.Path.at

The screen `level` pushes deep, or the one that just left. Your `screen` closure asks this for what to draw.

```blood
pub fn Path.at<T: std.Clone>(p: Path<T>, level: u64) -> Option<T>
```

### vein.Path.len

```blood
pub fn Path.len<T>(p: Path<T>) -> u64
```

### vein.navigation_stack

`NavigationStack`: a new screen slides in from the right over the last one, and a finger from the left edge pulls
it back out; right to left both are the other way round. `root` draws the first screen and `screen` the one that `path.at` gives for a level, each with its own
`navigation`. Answer `back` with `path.pop()`.

```blood
pub fn navigation_stack<Msg, T: std.Clone>(mut v: ui.View<Msg>, e: Env, key: str, path: Path<T>, move back: Msg, root: |mut ui.View<Msg>| -> (), screen: |mut ui.View<Msg>, u64| -> ())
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

### vein.Env.whole

A whole number: 9,300, or 9.300, 9 300 or 12,34,567 where that is how it is written.

```blood
vein.label(mut v, e, "steps", "${e.whole(s.steps)} steps")
```

```blood
pub fn Env.whole(e: Env, x: f64) -> str
```

### vein.Env.decimal

Exactly `places` digits after the decimal point.

```blood
pub fn Env.decimal(e: Env, x: f64, places: u64) -> str
```

### vein.Env.percent

`share` of a whole, so 0.25 is 25%.

```blood
pub fn Env.percent(e: Env, share: f64) -> str
```

### vein.Env.short

Short, for where there is little room: 950, 1.2K, 12.5K, 125K, 3.4M. Say `whole` to a screen reader.

```blood
pub fn Env.short(e: Env, x: f64) -> str
```

### vein.Env.amount

A number with its unit, which is a word of the app's: "82.5 kg". At most `places` digits after the point, and no
zeros at their end. The unit does not break away from its number.

```blood
pub fn Env.amount(e: Env, x: f64, places: u64, unit: str) -> str
```

### vein.Env.parse_decimal

What a person typed into a field for numbers. The last of "." and "," is the decimal point when both are there, and
one alone is too, unless it is the sign the owner groups with and three digits follow it: "1.234" is 1234 in
Germany. Spaces are passed over. `.None` for what is not a number.

```blood
pub fn Env.parse_decimal(e: Env, text: str) -> Option<f64>
```

### vein.Env.date

The day `d` in the order and with the signs of the owner.

```blood
pub fn Env.date(e: Env, d: std.time.Date, style: vein.DateStyle) -> str
```

### vein.Env.day

"Today", "Yesterday" or "Tomorrow" where `d` is one of those here and now, and the date otherwise.

```blood
pub fn Env.day(e: Env, d: std.time.Date, style: vein.DateStyle) -> str
```

### vein.Env.today

The day it is where the phone is, as of the last event. In `on`, it is `e.date_of(cmds.now())`.

```blood
pub fn Env.today(e: Env) -> std.time.Date
```

### vein.Env.date_of

The day of a moment, where the phone is. `moment` is seconds since 1970, as `Cmds.now` gives them.

```blood
pub fn Env.date_of(e: Env, moment: f64) -> std.time.Date
```

### vein.Env.clock

The time of day of a moment, as the phone's clock shows it: "14:05" or "2:05 PM".

```blood
pub fn Env.clock(e: Env, moment: f64) -> str
```

### vein.Env.first_weekday

0 Sunday to 6 Saturday: the day a week begins with for the owner.

```blood
pub fn Env.first_weekday(e: Env) -> u64
```

### vein.Env.month_name

The name of month `m`, 1 to 12.

```blood
pub fn Env.month_name(e: Env, m: u64, short: bool) -> str
```

### vein.Env.weekday_name

The name of weekday `d`, 0 Sunday to 6 Saturday.

```blood
pub fn Env.weekday_name(e: Env, d: u64, short: bool) -> str
```

## Offer

### Offer

One thing of an app that somebody may want to see alone: a scene, a model, a page in some state. `App.offers` lists them, for
a studio (the plugin `beside`) and for `vein do offers`, so that neither has to know the app. Who picks one opens its address.

```blood
pub fn App.offers(_s: App) -> Vec<vein.Offer> {
    [vein.Offer { group: "Pages", name: "An empty list", address: "/list?show=empty" }]
}
```

Only a `vein dev` build is asked. It is part of no build for people unless something else in the app uses it.

```blood
pub struct Offer {
    /// Under which head it stands.
    pub group: str = ""
    pub name: str
    /// As in a link into the app, from its first `/`.
    pub address: str
}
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

### vein.Breadcrumb.follow

Opens and closes the menu. The step to go to, when one was chosen. `pressed` is `vein.System.pressed`.

```blood
pub fn Breadcrumb.follow(mut s: Breadcrumb, tap: CrumbTap, pressed: ui.Rect) -> Option<u64>
```

### vein.breadcrumb

The way down to where you are: a name for each place, each a button back to it, the last one where you are now.
Where they do not all fit, as many from the end as do, and "…" opens a menu of the others. Where not even two fit,
one button goes up a step and the name of this place stands beside it.

```blood
vein.breadcrumb(mut v, e, "path", ["Library", "Recipes", "Soups"], s.path, { move t => .Path(t) })
// and in `on`:  .Path(t) => if s.path.follow(t, s.system.pressed) is .Some(i) { s.up_to(i) }
```

```blood
pub fn breadcrumb<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, names: [str], state: Breadcrumb, send: |move CrumbTap| -> Msg)
```

### vein.pagination

Which of `pages` you are on, from 0, with a way to the others: their numbers where there is room, and where there is
not, "Page 3 of 20" between two arrows.

```blood
vein.pagination(mut v, e, "pages", s.page, 20, { i => .Page(i) })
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

### vein.Palette.follow

Opens, closes and searches the palette, and sends the chosen command's message.

```blood
.Palette(t) => s.palette.follow(t, mut cmds)
```

```blood
pub fn Palette.follow<Msg: std.Clone + std.Storable>(mut p: Palette<Msg>, t: PaletteTap<Msg>, mut cmds: ui.Cmds<Msg>)
```

### vein.Palette.into

Shows a further list in the palette and opens it if it is not: the projects to move to, after "Move to…" was
chosen. Backspace in the empty field goes back.

```blood
.PickProject => s.palette.into("Move to", "Which project?", s.projects())
```

```blood
pub fn Palette.into<Msg>(mut p: Palette<Msg>, title: str, hint: str, move list: Vec<Command<Msg>>)
```

### vein.commands

Binds the keys of every command that has some, wherever the keyboard is in the app, and lists the commands in the
menu bar of a Mac or an iPad, a menu for each group. An alert or sheet over the page holds them back. `palette` does
this itself: call it in an app that wants the keys and the menu bar and no palette.

```blood
vein.commands(mut v, s.commands())
```

```blood
pub fn commands<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, list: [Command<Msg>])
```

### vein.palette

The command palette. Declare it once in `draw`, anywhere: it lies over everything while `state.open`, and cmd+k
(Ctrl+K off Apple's devices) opens it. Every command's keys are bound, open or not. Type to search, the arrows and
Return choose, Escape or a tap outside closes. A header button can open it: `.Open`.

```blood
vein.palette(mut v, e, "palette", s.palette, s.commands(), { move t => .Palette(t) })
```

```blood
pub fn palette<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, state: Palette<Msg>, list: [Command<Msg>], send: |move PaletteTap<Msg>| -> Msg)
```

## Panes

### Panes

How wide, or how tall, a person left the first pane. Keep one in your state, `editor: vein.Panes = vein.Panes {}`, and pass what
it sends to `follow`. Save `size` to bring it back another day.

```blood
pub struct Panes {
    /// The first pane in points; 0 is as the spec has it.
    pub size: f32 = 0.0
}
```

### PaneTap

```blood
pub enum PaneTap {
    /// The first pane was made this wide; 0 puts it back.
    Size(f32)
}
```

### vein.Panes.follow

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

### vein.panes

`first` and `second` in the room there is, as tall as what holds them. A drag of the divider resizes them, the
arrow keys do with the keyboard on it, and a double click or Return puts it back: the divider is `vein.bare.resize`,
which draws one of your own. Right to left the first pane stands at the right. Where the room is narrower than
`min + other` they stand one over the other, each half as high, and so they do where `below` has too little height.

```blood
vein.panes(mut v, e, "editor", vein.PanesSpec { start: 240.0 }, s.editor, t => .Editor(t), { mut v, e =>
    vein.text(mut v, e, "files", "Files", .Body)
}, { mut v, e =>
    vein.text(mut v, e, "text", "Text", .Body)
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
    Date, Wheel, Chip, Rating, Skeleton, Badge, Toast, Popover, Menu, Dialog, Alert, Sheet, NavBar, TabBar
    Link, Disclosure, Picture, Text
}
```

### PartKind

The parts of components that you can draw yourself. `vein.part_of(p)` says which one `App.paint` is asked for.

```blood
pub enum PartKind {
    Button, IconButton, ToggleTrack, ToggleKnob, SliderTrack, SliderFill, SliderThumb, Segment, TabHighlight, Groove
    ProgressTrack, ProgressFill, Grabber, Sheet, Panel, Toast, TabBar, Chip, Badge, Field, Edge
    CardFrame, CardPlace, Card
}
```

### vein.part_of

Which part of a component `App.paint` is asked for.

```blood
pub fn part_of(p: ui.Painted) -> PartKind
```

### vein.over

Painter `n` draws on top of the part and keeps what the theme draws: a ripple over a button.

```blood
pub fn over(n: u32) -> u32
```

### vein.moves

Painter `n` moves by the clock: it is called again for every picture, without `draw`, until it says `g.rest()`, and is told
how long ago the finger and the mouse came and went (`p.touched`, `p.let_go`, `p.pointed`). For a glow that spreads from the
finger, a glint that runs along an edge, sparks as a key is let go. Rest as soon as all has arrived: `p.quiet(secs)`.

```blood
vein.Theme { parts: vein.Parts { button: vein.moves(KEY) } }
```

```blood
pub fn moves(n: u32) -> u32
```

### Parts

Which painter draws each part: a number of your own, from 1, that `App.paint` is called with. 0 draws the part as the
theme says. A painter draws all of the part's background, unless the number is wrapped in `vein.over`.

```blood
const SQUARE: u32 = 1
vein.Theme { parts: vein.Parts { toggle_knob: SQUARE } }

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
    /// What lies over what scrolls under a bar: see `Edge`.
    pub edge: u32 = 0u32
    /// The ground of a card a person arranges, and the place a carried one would land in. `p.on` is 1 for the card in
    /// the hand.
    pub card_frame: u32 = 0u32
    pub card_place: u32 = 0u32
    /// The ground of a `card`, a `card_link`, a `stat` and of a `section`'s rows. `p.press` is how far a `card_link` or a
    /// `stat_link` is pressed.
    pub card: u32 = 0u32
}
```

### vein.card_part

Has the theme's painter for a card's frame or landing place draw on the box that is open, which `look` styles, if
there is one: for a part of your own that moves cards about. `on` is 1 for a card in the hand.

```blood
pub fn card_part<Msg>(mut v: ui.View<Msg>, e: Env, part: PartKind, look: ui.Style, on: f32)
```

### vein.fill_rect

A filled rectangle with round corners, for a painter.

```blood
pub fn fill_rect(mut g: ui.canvas.Ctx, r: ui.Rect, radius: f32, ink: ui.Color)
```

### vein.stroke_rect

The outline of the same, `width` points wide, inside `r`.

```blood
pub fn stroke_rect(mut g: ui.canvas.Ctx, r: ui.Rect, radius: f32, width: f32, ink: ui.Color)
```

## Picker

### PickerLook

Side by side (SwiftUI's `.segmented`), or one row per choice with a checkmark on the chosen one (`.inline`).

```blood
pub enum PickerLook { Segments, Rows }
```

### PickerSpec

`height` and `text` are the segments' own, 0 for the theme's: a small one beside a card's title is 26 with 15.

```blood
pub struct PickerSpec { pub look: PickerLook = .Segments, pub height: f32 = 0.0, pub text: f32 = 0.0 }
```

### vein.picker

One of `choices`, of which `send` gets the index. Tap a segment, or slide the plate to it.

```blood
vein.picker(mut v, e, "pace", ["Easy", "Fast"], s.pace, { i => .Pace(i) })
vein.picker(mut v, e, "plan", ["Free", "Plus"], s.plan, { i => .Plan(i) }, vein.PickerSpec { look: .Rows })
```

```blood
pub fn picker<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, choices: [str], chosen: u64, send: |u64| -> Msg, spec: PickerSpec = PickerSpec {})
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

### vein.picture

A picture `w` by `h` points large: a web address, a path from `photos` or `files`, or `asset:name.png` for a
file in the app's `assets` folder. `words` is what VoiceOver says; leave it empty for decoration.

```blood
pub fn picture<Msg>(mut v: ui.View<Msg>, e: Env, key: str, source: str, words: str, w: f32, h: f32, spec: PictureSpec)
```

### vein.avatar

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

### vein.avatar_group

People as round pictures that lie on each other, `most` of them or as many as fit, and then how many more there
are. A screen reader reads their names as one sentence.

```blood
vein.avatar_group(mut v, e, "team", [vein.Member { name: "Ann Lee" }, vein.Member { name: "Bo Cruz" }])
```

```blood
pub fn avatar_group<Msg>(mut v: ui.View<Msg>, e: Env, key: str, people: [Member], size: f32 = 32.0, most: u64 = 4)
```

## Popover

### vein.popover

Any content in a panel `w` wide next to `from`, usually the `System.pressed` you saved. `.None` hides it.
An `h` of 0 is as high as what is in it, below `from` or above it, wherever there is more room. It is never wider or
higher than the window: one that would be is held to it, over what it came from if need be, and scrolls. It goes where
what it came from goes. A tap outside sends `closed`.

```blood
vein.popover(mut v, e, "tip", s.from, 260.0, 0.0, .Closed) { mut v => vein.text(mut v, e, "words", "More about it", .Body, .Primary) }
```

```blood
pub fn popover<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, from: Option<ui.Rect>, w: f32, h: f32, move closed: Msg, body: |mut ui.View<Msg>| -> ())
```

## Progress

### vein.progress_view

`ProgressView(value:)`, from 0 to 1. Leave `words` empty for the bar alone.

```blood
pub fn progress_view<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32)
```

### vein.activity

`ProgressView()`: a short pulse line that rises and falls, for a wait of unknown length. `size` is its side in points,
or the theme's with 0.

```blood
pub fn activity<Msg>(mut v: ui.View<Msg>, around: Env, key: str, size: f32 = 0.0)
```

## Progress parts

### vein.progress_parts

Progress in steps that can be counted: `value` from 0 to 1 across `parts` strokes, a part of one filled in part.
Leave `words` empty for the strokes alone. With `next` the step to do now stands out.

```blood
vein.progress_parts(mut v, e, "steps", "Setting up", 4.0 / 9.0, 9)
```

```blood
pub fn progress_parts<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32, parts: u64, next: bool = false)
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

### vein.Pulse.rise

How far the rise reaches `off` strokes from the value: 1 at it, 0 from `reach` on, round at both ends. A `Near`
stroke of a line rises the same way.

```blood
pub fn Pulse.rise(p: Pulse, off: f32) -> f32
```

### vein.Pulse.ticks

Ticks `from` to `to` of a dial about `mid`, one every `step` radians on from `start`, each from `inner` points out
by `long`: one dashed arc, however many.

```blood
pub fn Pulse.ticks(p: Pulse, mut g: ui.canvas.Ctx, mid: ui.canvas.Pt, inner: f32, long: f32, start: f32, step: f32, from: u64, to: u64, ink: ui.Color)
```

## Range

### Range

The values a `slider` can take. `step: 0.0` is continuous.

```blood
pub struct Range { pub min: f32 = 0.0, pub max: f32 = 1.0, pub step: f32 = 0.0 }
```

## Rating

### vein.rating

`most` stars, the first `value` of them filled. Tap one, or slide over them.

```blood
pub fn rating<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: u64, most: u64, send: |u64| -> Msg)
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

### vein.reading

```blood
vein.reading(mut v, e, "kcal", "1,840", vein.ReadingSpec { unit: "kcal", words: "Eaten today" })
```

`shown` is the number as you write it, separators and all: "1,840", "12:05", "-3.5". A screen reader says the words,
the number and the unit as one.

```blood
pub fn reading<Msg>(mut v: ui.View<Msg>, around: Env, key: str, shown: str, spec: ReadingSpec)
```

### vein.aloud

Words of no size: they are for a screen reader, and nothing that looks at the screen is to find them.

```blood
pub fn aloud<Msg>(mut v: ui.View<Msg>, key: str, words: str)
```

### vein.figures

The figures of a reading, for a component that sets a number of its own: the middle of a dial, the value of a chart.
Those that change roll: see `View.transition`. They say nothing to a screen reader: say the value beside them.

```blood
pub fn figures<Msg>(mut v: ui.View<Msg>, e: Env, key: str, shown: str, font: ui.Font, ink: ui.Color)
```

## Reorder

### vein.move_item

Takes the item at `from` and puts it back at `to`, as a `.Move` of a `board.grid` or a `reorder` says.

```blood
pub fn move_item<T>(mut items: Vec<T>, from: u64, to: u64)
```

### vein.move_buttons

"Move up" and "Move down" for a screen reader, on the card or row at place `at` (from 0) of `of`. `name` is said with
them where the words alone would not tell which; `.None` is for an end with no way to go. `up_to` and `down_to` are
where the reader's cursor goes: see `View.spoken_action`.

```blood
pub fn move_buttons<Msg>(mut v: ui.View<Msg>, e: Env, name: str, at: u64, of: u64, move up: Option<Msg>, move down: Option<Msg>, up_to: ui.Id = ui.Id.none(), down_to: ui.Id = ui.Id.none())
```

### vein.reorder

`onMove`: rows that change places. Hold one until it lifts, then drag it. How far it lifts, its springs and its knocks
are `Theme.feel`'s. `send` gets the place it came from and
the place it goes to: `vein.move_item(mut s.items, from, to)`. VoiceOver offers "Move up" and "Move down" on every
row, and with the keyboard in a row Option+Up and Option+Down move it. `vein.bare.reorder` is the same with rows
drawn your way.

```blood
pub fn reorder<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, send: |u64, u64| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.edge_speed

Points a second something scrolls by while a held thing's finger is at `y`, inside `port` (what scrolls, on the
screen), up below zero: faster the nearer its head or foot.

```blood
pub fn edge_speed(y: f32, port: ui.Rect) -> f32
```

## Rich

### Run

A stretch of words drawn one way. `face` is `ui.FACE_REGULAR` to `ui.FACE_BOLD`, `ui.FACE_ITALIC` added to one of
them, or `ui.FACE_MONO`. A "\n" in the words starts a new line.

```blood
pub struct Run { pub words: str, pub color: ui.Color, pub face: u8 = ui.FACE_REGULAR, pub underline: bool = false, pub struck: bool = false }
```

### vein.rich

Wraps the runs as one paragraph `width` wide, in text `size` points high with `gap` more between its lines. A
screen reader reads it as one text.

```blood
vein.rich(mut v, e, "reply", [vein.Run { words: "You have ", color: e.color(.Primary) }, vein.Run { words: "560 kcal", color: e.color(.Primary), face: ui.FACE_BOLD }, vein.Run { words: " left.", color: e.color(.Primary) }], 17.0, v.width() - 32.0, 3.0)
```

```blood
pub fn rich<Msg>(mut v: ui.View<Msg>, e: Env, key: str, runs: Vec<Run>, size: f32, width: f32, gap: f32)
```

### vein.rich_line

`runs` on one line, cut with "…" where they are longer than `width`: a name in a row of a list.

```blood
vein.rich_line(mut v, e, "name", [vein.Run { words: food.name, color: e.color(.Primary) }], 17.0, v.room().w)
```

```blood
pub fn rich_line<Msg>(mut v: ui.View<Msg>, e: Env, key: str, runs: Vec<Run>, size: f32, width: f32)
```

### vein.Run.marking

The run in the parts to draw it with `typed` standing out: cut around the first place `typed` stands in its words,
that part in `color`; the run as it is where it does not. Neither capitals nor accents count: "creme" stands in
"Crème brûlée".

```blood
let name = vein.Run { words: food.name, color: e.color(.Primary), face: ui.FACE_SEMIBOLD }
vein.rich_line(mut v, e, "name", name.marking(query, e.color(.Tint)), 17.0, v.room().w)
```

```blood
pub fn Run.marking(r: Run, typed: str, color: ui.Color) -> Vec<Run>
```

## Row

### vein.in_section

Whether what is drawn here stands as a row of a section, which pads it from the sides: for a component of your own.

```blood
pub fn in_section<Msg>(v: ui.View<Msg>) -> bool
```

### vein.spacer

Takes the room that is left in a row, and so pushes what follows to the end.

```blood
pub fn spacer<Msg>(mut v: ui.View<Msg>)
```

### vein.heading

A heading over a card. With a button at its end, as "See all" or "Edit", use `heading_with`.

```blood
pub fn heading<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str)
```

### vein.heading_with

A heading with something of your own at its end. The words stand where a `heading` has them, and a button at the end
reaches over the line's edges. Where the two do not fit side by side, the end goes under the words. A button there
needs no size of its own beyond `.Small`: a finger still gets its 44 points.

```blood
vein.heading_with(mut v, e, "agent", "Control with an agent") { mut v =>
    vein.button(mut v, e, "install", "Install skill", .Install, vein.ButtonSpec { style: .Bordered, size: .Small })
}
vein.section(mut v, e, "rows", "", "") { mut v => agent_rows(mut v, e) }
```

```blood
pub fn heading_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, end: |mut ui.View<Msg>| -> ())
```

### vein.section

SwiftUI's `Section`: a rounded card of rows with lines between them. Inside another section it is a step in: its
rows are rows of the same card, set in from the left, as under a row that opens.

```blood
pub fn section<Msg>(mut v: ui.View<Msg>, e: Env, key: str, header: str, footer: str, body: |mut ui.View<Msg>| -> ())
```

### vein.Env.wide_page

The same `Env` for a page that wants more than the column of a page of rows: one with a table, charts or a board of
cards. Give it to `form` or a `navigation` page.

```blood
vein.navigation(mut v, e.wide_page(), "sales", vein.Bar { title: "Sales" }, .Bar) { mut v => s.figures(mut v, e) }
```

```blood
pub fn Env.wide_page(e: Env) -> Env
```

### vein.form

SwiftUI's `Form`, and `List` in its inset grouped style: a scrolling page of sections.

```blood
pub fn form<Msg>(mut v: ui.View<Msg>, e: Env, key: str, body: |mut ui.View<Msg>| -> ())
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
back button, which sends `.Dismiss`. Without a title or any of the three there is no bar. The bar's letters grow to
1.6 times their size and no further, so that the two buttons are never cut. A title with too little room between
them is set smaller, and where it would still not show whole it stands under them.

A `stacked` sheet leaves the one under it in sight, and that one says `covered` while it does: it draws back at
its sides and is shaded, so the two read as a pile. `floats` is how tall a `foot` that floats over the end of the body
is, such as a tray the list is seen to go on under: it is held as it is, with no ground, and the body scrolls on under
it and far enough to clear it. A body that opens with a large title
of its own gives `collapses`, how far it scrolls until that has left: then the bar shows `title`. A `kept` sheet is
left only by its buttons: it has no cross, a tap outside does nothing, and a pull gives a little and lets go
(SwiftUI's `interactiveDismissDisabled`). A sheet that pushes pages names the one on show in `page`: each keeps its
own scrolling, so a page opens at its top and the one left is found as it was. A `foot` with margins of its
own says `own_foot`: the sheet then holds it on its ground as it is, with no margins and no fade.

```blood
pub struct SheetBar { pub title: str = "", pub subtitle: str = "", pub cancel: str = "", pub done: str = "", pub back: bool = false, pub detent: Detent = .Medium, pub stacked: bool = false, pub floats: f32 = 0.0, pub disabled: bool = false, pub collapses: f32 = 0.0, pub kept: bool = false, pub covered: bool = false, pub hangs: f32 = 0.0, pub page: str = "", pub own_foot: bool = false, pub sends: bool = false }
```

### SheetTap

`Dismiss` is Cancel, the cross, back, a tap outside or a pull down.

```blood
pub enum SheetTap { Dismiss, Done }
```

### vein.sheet

Comes up from the bottom, over the whole window, from wherever it is asked for (`View.present`). At half height and
as high as its content (`.Fit`) it is a card that floats; pulled up, it grows to the edges. In a wide window it is a
card in the middle, as high as what it holds up to 620 points (860 for `.Large`, which is that high whatever it
holds, as is one with a scroller or a view of its own that takes the room there is). When `open` turns false it goes by
itself.

Parts said in the body go where a sheet has room for them. A `foot` is held under what scrolls, which fades out above
it, and above the keyboard when that is up: a button as wide as itself, or a box of your own such as a chat's. It has
to be part of the sheet, as a layer laid over a sheet hides the sheet from VoiceOver. A body with less in it than the
sheet shows is as high as what is seen of it, so a box in it with `h: .Fill`, or a spacer, takes the room that is left:
what is centred is centred, what ends at the foot stands just over it, and it scrolls once it is higher. That holds at
every height but `.Fit`. `leading` and `trailing` are
parts of the bar, as in a page's header: see `sheet_bar`. A `head` is held over what scrolls, such as a search field;
with nothing in `bar` the sheet has no row of its own, so the head is all there is and can draw a `sheet_bar`.

```blood
vein.sheet(mut v, e, "new", s.open, vein.SheetBar { title: "New bed" }, { t => .Sheet(t) }) { mut v =>
    form(mut v, e)
    vein.foot(mut v) { mut v => vein.button(mut v, e, "plant", "Plant it", .Plant, vein.ButtonSpec { style: .Prominent, size: .Large, fill: true }) }
}
```

```blood
pub fn sheet<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, bar: SheetBar, send: |SheetTap| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### vein.sheet_foot_h

How tall the `foot` of the sheet `key` turned out, or `guess` before its first layout: for a page that has to know
what is left for it, such as a chat over a box that grows. Ask where the sheet is called.

```blood
pub fn sheet_foot_h<Msg>(mut v: ui.View<Msg>, key: str, guess: f32) -> f32
```

## Sheet bar

### vein.sheet_bar

The row at the top of a sheet: `back` or `cancel`, the title with its subtitle, and at the end `done`. A sheet with
none of the three has a cross there, unless it is `kept`. A `sheet` draws this itself; draw it in a
`head` of your own when the sheet's bar is part of one.

`leading` comes after `back` or `cancel` and `trailing` before what ends the row. Draw them with the `Env` they get:
in it an `icon_button` stands on a ground of its own, as in a page's header, and so do `bar_group` and `bar_chip`.
A title of your own, such as a running clock that opens a menu, goes in `leading`, with `title` left empty.

```blood
vein.sheet_bar(mut v, e, vein.SheetBar { title: "Ask" }, { t => .Sheet(t) }, { mut _v, move _e => () },
    { mut v, move e => vein.icon_button(mut v, e, "history", "Earlier chats", "clock.arrow.circlepath", .History) })
```

```blood
pub fn sheet_bar<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, bar: SheetBar, send: |SheetTap| -> Msg, leading: |mut ui.View<Msg>, move Env| -> (), trailing: |mut ui.View<Msg>, move Env| -> ())
```

### vein.foot

What stays under what scrolls, said from inside the body of the sheet, screen or card around.

```blood
vein.sheet(mut v, e, "new", s.open, bar, { t => .Sheet(t) }) { mut v =>
    vein.text(mut v, e, "words", "A new list", .Body, .Primary)
    vein.foot(mut v) { mut v => vein.button(mut v, e, "make", "Make it", .Make, vein.ButtonSpec { fill: true }) }
}
```

Where the call stands in the body does not matter, and two show one under the other. With none, no room is kept.
A sheet and a screen lay out what is said one under the other, as written: for two buttons side by side put
`vein.buttons` in it. A card lays it out side by side at its end, and one over the other, the last on top, where
that does not fit.
The nearest component around that has a place for a part takes it: a sheet and a screen keep all three, a card its
foot, a tab view `leading` and `trailing`. With none around that keeps it, a part is drawn where it stands. A `v.memo`
that says one is not replayed: it is drawn every time, so keep what is costly in a memo of its own. All of this holds
for `leading` and `trailing` too.

```blood
pub fn foot<Msg>(mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

### vein.leading

What stands at the start of the bar of the sheet or screen around, after its way back or "Cancel", or before the
tab bar of a tab view.

```blood
pub fn leading<Msg>(mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

### vein.trailing

What stands at the end of that bar, before "Done" or the cross, or after the tab bar.

```blood
pub fn trailing<Msg>(mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

### vein.head

What is held over what scrolls in the sheet around, under its bar, such as a search field with its buttons. See
`sheet`.

```blood
pub fn head<Msg>(mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ())
```

## Side scroll

### vein.side_scroll

`wide` is how wide what is in it is, `h` how high it is, and `w` how wide its place is (the room there is, when
not given). `body` declares what is in it, left to right. A flick glides on as a list's does, and it springs back from
past either end. Give several strips one `View.slide` as `moved`, and they move together.

It is cut where the screen ends, or at the inner edge of the card, box, sheet or column it lies in, where an end
with more beyond it fades (`Theme.edge`) into what lies under. Give `fade` where that is not to be seen from the
boxes around, such as over a picture.

```blood
vein.side_scroll(mut v, e, "scopes", 560.0, 44.0) { mut v =>
    for i in 0..names.len() { vein.button(mut v, e, "chip$i", names[i], .Pick(i)) }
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

Where a sidebar stands. Keep one in your app, `side: vein.Sidebar = vein.Sidebar {}`, and pass what it sends to `follow`.

```blood
pub struct Sidebar {
    pub chosen: u64 = 0
    /// Shown beside the page, in a wide window.
    pub open: bool = true
    /// Pulled out over the page, in a narrow one.
    pub out: bool = false
    /// How wide a drag on its edge or a key left it, counted as `SidebarSpec.width` is, before larger text grows it; 0
    /// is as the spec has it. Save it to have it come back: one outside `min..max` is drawn inside them.
    pub width: f32 = 0.0
}
```

### SidebarTap

```blood
pub enum SidebarTap {
    Chosen(u64), Open(bool), Out(bool)
    /// A drag on its edge or a key left it this wide: see `Sidebar.width`.
    Width(f32)
}
```

### vein.Sidebar.follow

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

### vein.sidebar_step

What `act` asks of a sidebar that stands at `side`, or `.None` when nothing changes. `narrow` is a window with no room
beside the page, and `min` is the narrowest a drag on the edge leaves it, in the measure of the width `.Sized` says.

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

### vein.SidebarSpec.drawer

Whether, in a window `wide` across, there is no room beside the page and the sidebar is a drawer over it. Where
that starts grows with the text, as the sidebar does.

```blood
let narrow = spec.drawer(e, v.width())
```

```blood
pub fn SidebarSpec.drawer(spec: SidebarSpec, e: Env, wide: f32) -> bool
```

### SidebarSpec

```blood
pub struct SidebarSpec {
    /// How wide the sidebar starts, and how far a drag on its edge takes it: what was left since is `Sidebar.width`.
    /// Drag it well past `min` to close it.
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
    pub button_symbol: str = "sidebar.leading"
    pub footer: bool = false
}
```

### vein.sidebar_view

`body` draws each `SidebarPart`. `send` gets what a tap, a drag or a shortcut asks for.

```blood
vein.sidebar_view(mut v, e, "side", places(), s.side, vein.SidebarSpec {}, { t => .Sidebar(t) }) { mut v, part =>
    if part is .Page(i) { page(mut v, e, i) }
}
```

```blood
pub fn sidebar_view<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, items: Vec<SidebarItem>, side: Sidebar, move spec: SidebarSpec, send: |SidebarTap| -> Msg, body: |mut ui.View<Msg>, move SidebarPart| -> ())
```

## Skeleton

### vein.skeleton_row

A row on its way: a picture and two lines that breathe, as high and as far in as a `row`. Put several in a
`section` where the rows will be.

```blood
vein.section(mut v, e, "coming", "", "") { mut v => for i in 0..3 { vein.skeleton_row(mut v, e, "coming $i") } }
```

```blood
pub fn skeleton_row<Msg>(mut v: ui.View<Msg>, around: Env, key: str, picture: bool = true)
```

### vein.skeleton_card

A `card` on its way: the shape of its head and `lines` of text that breathe on a card's ground.

```blood
if s.plan is .None { vein.skeleton_card(mut v, e, "plan") }
```

```blood
pub fn skeleton_card<Msg>(mut v: ui.View<Msg>, around: Env, key: str, lines: u64 = 2)
```

### vein.skeleton

Grey lines that breathe where text will be, while it loads.

```blood
pub fn skeleton<Msg>(mut v: ui.View<Msg>, around: Env, key: str, lines: u64)
```

### vein.placeholder

One gray bar that breathes where a word, a number or a picture will be, `w` by `h`, for a placeholder in the shape of
what is on its way.

```blood
pub fn placeholder<Msg>(mut v: ui.View<Msg>, around: Env, key: str, w: ui.Sizing, h: f32)
```

## Slider

### vein.slider

As wide as the space around it. `words` is what VoiceOver says. The needle stays under the finger, or catches up with
one that came down beside it, the strokes around it rise, and the line gives a little past its ends.

```blood
pub fn slider<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32, send: |f32| -> Msg, range: Range = Range {})
```

### vein.slider_with

`slider` with parts of your own: name them in `own`, `.Thumb`, `.Track` or both, and your block is asked for those,
with `s.part` saying which. The thumb is a box as wide as a thumb that goes where the needle goes. The rest stays
Vein's, and `vein.slider_look` draws Vein's part from the same `s`.

```blood
vein.slider_with(mut v, e, "volume", "Volume", s.volume, { x => .Volume(x) }, [.Thumb]) { mut v, move s =>
    vein.shape(mut v, "dot", .Fixed(20.0), .Fixed(20.0), e.color(.Accent), .Capsule, 0.0)
}
```

```blood
pub fn slider_with<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: f32, send: |f32| -> Msg, own: Vec<bare.Part>, range: Range = Range {}, body: |mut ui.View<Msg>, move bare.State| -> ())
```

### vein.slider_look

Vein's slider, drawn from what a `range`'s block is told: all of it, or with `s.of(.Track)` the line without its
needle, or with `s.of(.Thumb)` the needle alone. `range` is the range the behaviour has, for the strokes of its steps.

```blood
vein.bare.range(mut v, e, "volume", "Volume", ui.Box { h: .Fixed(44.0) }, s.volume, { x => .Volume(x) }) { mut v, move s =>
    vein.slider_look(mut v, e, s)
}
```

```blood
pub fn slider_look<Msg>(mut v: ui.View<Msg>, around: Env, s: bare.State, range: Range = Range {})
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
    /// A page of rows and words gets no wider than this: in a wider window it stays in the middle, so that a row's name
    /// is not far from its value and a line is not too long to read.
    pub widest: f32 = 640.0
    /// The same for a page that asked for more with `Env.wide_page`, as one with a table, charts or a board of cards: it
    /// takes the window up to this. A `widest` that is larger counts there too.
    pub wide: f32 = 1200.0
    /// A run of words gets no wider than this, at the standard text size, so that a line is not too long to read with
    /// ease: a message in a conversation.
    pub reading: f32 = 560.0
    /// The height of a row with one line of text.
    pub row: f32 = 52.0
    /// One number for denser (below 1) or airier: it multiplies the steps, and the height of rows and buttons. What a
    /// finger touches stays at least `theme.size.touch`, and text does not change.
    pub density: f32 = 1.0
    /// How far the steps grow with the reader's text. Past this only words, and what stands in a line with them, grow:
    /// air that grew with them would leave them no room.
    pub grows_to: f32 = 1.35
    /// How far the lines between rows stand in from both sides of their card. 0 runs them from edge to edge; below 0
    /// they start under the words and stop `group` short of the edge.
    pub line_inset: f32 = 0.0
}
```

### vein.Env.space

The step `gap` in points: it grows with large text as far as `Space.grows_to` and follows `Space.density`, to the half
point.

```blood
v.row("tools", ui.Box { gap: e.space(.Near) }) { mut v => ... }
```

```blood
pub fn Env.space(e: Env, gap: Gap) -> f32
```

### vein.Env.margin

The distance from the sides of a page `wide` points across to what is on it.

```blood
pub fn Env.margin(e: Env, wide: f32) -> f32
```

### vein.Env.over_caps

How much of a line of `style` is empty above its capitals. A ground with words at its top takes this off its top
padding, so the air over the words looks like the air at the sides.

```blood
pub fn Env.over_caps(e: Env, style: TextStyle) -> f32
```

## Split

### Split

What is chosen in a `split_view`, column by column, and how wide a drag left the columns. Keep one in your app,
`mail: vein.Split<u64> = vein.Split {}`, and pass what it sends to `follow`.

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

### vein.Split.follow

```blood
pub fn Split.follow<T>(mut s: Split<T>, t: SplitTap)
```

### vein.Split.clear

Lets go of the choice for column `column` and of what was chosen further on: for something that was deleted.

```blood
pub fn Split.clear<T>(mut s: Split<T>, column: u64)
```

### vein.Split.back

Steps back: undoes the last choice, and keeps it to be drawn while its screen slides out.

```blood
pub fn Split.back<T>(mut s: Split<T>)
```

### vein.Split.show

Chooses `item` in the column before `column`, which then shows it. What was chosen further on is gone.

```blood
pub fn Split.show<T>(mut s: Split<T>, column: u64, move item: T)
```

### vein.Split.shown

What column `column` is to draw: what is chosen for it, or on its way out what was.

```blood
pub fn Split.shown<T: std.Clone>(s: Split<T>, column: u64) -> Option<T>
```

### vein.Split.chosen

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

### vein.split_columns

The columns of a split view in `room` points with `depth` things chosen. `kept` is what drags left.

```blood
pub fn split_columns(room: f32, spec: SplitSpec, kept: [f32; 2], depth: u64) -> Columns
```

### vein.split_view

The columns of an app: column 0 is what there is to choose from, column 1 shows what was chosen there, and with
three columns the last shows what was chosen in the middle one. `column` draws each by its number. Side by side
their edges can be dragged, and the arrow keys and a screen reader move them too. Without the room for that they are
screens that push, and a finger from the left edge (right to left, the right one) goes back. Give each its own
`vein.navigation` or `vein.screen`: the back button comes by itself where one is needed.

```blood
vein.split_view(mut v, e, "mail", s.mail, vein.SplitSpec {}, { t => .Mail(t) }) { mut v, move e, column =>
    if column == 0 { inbox(mut v, e, s) } else { letter(mut v, e, s.mail.shown(column)) }
}
```

Choose with `s.mail.show(1, id)`, and light the chosen row with `e.chosen(s.mail.chosen(1) == .Some(id))`.

```blood
pub fn split_view<Msg: std.Storable, T: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, split: Split<T>, spec: SplitSpec, send: |SplitTap| -> Msg, column: |mut ui.View<Msg>, move Env, u64| -> ())
```

### vein.Env.beside

Whether this column of a `split_view` lies beside others.

```blood
pub fn Env.beside(e: Env) -> bool
```

### vein.Env.shows_back

Whether the bar of this column needs a back button: it was pushed, or what led to it is out of sight.

```blood
pub fn Env.shows_back(e: Env) -> bool
```

### vein.Env.chosen

The `Env` for the row of a list in a `split_view`, `on` when it is the chosen one: it stays lit while what it shows
lies beside it, and it has no arrow as a row that pushes has.

```blood
pub fn Env.chosen(e: Env, on: bool) -> Env
```

## Split button

### SplitButton

Where the menu of a `split_button` opened from. Keep one in your state, `save: vein.SplitButton = vein.SplitButton {}`,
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

### vein.SplitButton.follow

What the person chose from the menu, or `.None`: the menu only opened or closed.

```blood
pub fn SplitButton.follow(mut s: SplitButton, tap: SplitButtonTap, pressed: ui.Rect) -> Option<u64>
```

### vein.split_button

Two buttons that read as one: `words`, which sends `msg`, and an arrow that opens `actions` as a menu. A plain
button has no ground to split, so it is drawn bordered. With `fill` the words take what the arrow leaves.

```blood
let others: Vec<vein.Action> = [vein.Action { words: "Save as…" }, vein.Action { words: "Save a copy" }]
vein.split_button(mut v, e, "save", "Save", .Save, s.save, others, t => .SaveMenu(t), vein.ButtonSpec { style: .Prominent })
// In on():  .SaveMenu(t) => if s.save.follow(t, system.pressed) is .Some(i) { ... }
```

```blood
pub fn split_button<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, move msg: Msg, state: SplitButton, actions: [Action], send: |move SplitButtonTap| -> Msg, spec: ButtonSpec = ButtonSpec {}, symbol: str = "")
```

## Springs

### vein.spring

A spring that takes about `duration` seconds, with `bounce` from 0, none, to 1.

```blood
pub fn spring(duration: f32, bounce: f32) -> motion.Token
```

### vein.springs

A spring that comes (`duration`, `bounce`) and goes (`out`, `out_bounce`) differently.

```blood
pub fn springs(duration: f32, bounce: f32, out: f32, out_bounce: f32) -> motion.Token
```

### vein.instant_spring

Tied to the pointer: hover, a press taking hold, catching up with a finger.

```blood
pub fn instant_spring() -> motion.Token
```

### vein.snap_spring

Small controls answering a click: a switch, a sliding plate, a tab's line.

```blood
pub fn snap_spring() -> motion.Token
```

### vein.settle_spring

The usual change of state.

```blood
pub fn settle_spring() -> motion.Token
```

### vein.reflow_spring

Layout moving out of the way: rows closing a gap, a box changing size.

```blood
pub fn reflow_spring() -> motion.Token
```

### vein.glide_spring

Large surfaces travelling: sheets, drawers, screens.

```blood
pub fn glide_spring() -> motion.Token
```

### vein.morph_spring

One shape becoming another: a menu out of its button.

```blood
pub fn morph_spring() -> motion.Token
```

### vein.pop_spring

A release with a little life in it: presses and confirmations.

```blood
pub fn pop_spring() -> motion.Token
```

### Motion

The spring each kind of movement is on. They are Rune's, and only presses, marks and shapes that change into others
bounce, a little. With Reduce Motion on, all of them jump to their end.

```blood
vein.Theme { motion: vein.Motion { slide: vein.spring(0.5, 0.4) } }
vein.Theme { motion: vein.Motion {}.paced(1.5) }       // everything 1.5 times as long
```

```blood
pub struct Motion {
    /// A button swelling under a finger, and letting go.
    pub press: motion.Token = pop_spring()
    /// A card picked up to be moved, and set down.
    pub lift: motion.Token = snap_spring()
    /// Down under the finger at once, and slowly up again.
    pub touch: motion.Token = springs(0.1, 0.0, 0.2, 0.0)
    /// A plate, thumb or lens going to another place.
    pub slide: motion.Token = snap_spring()
    /// The knob of a toggle that was tapped.
    pub travel: motion.Token = snap_spring()
    /// Catching up with a finger that came down somewhere else.
    pub follow: motion.Token = instant_spring()
    /// A checkmark, star or ring turning up, and leaving.
    pub mark: motion.Token = pop_spring()
    /// A menu running out of its control as a drop, and how soon it can be seen.
    pub droplet: motion.Token = morph_spring()
    pub appear: motion.Token = instant_spring()
    /// A panel with a tail, out of its point.
    pub point: motion.Token = morph_spring()
    pub alert: motion.Token = settle_spring()
    /// The command palette, coming and going: at once, as a window of the system does.
    pub palette: motion.Token = springs(0.14, 0.0, 0.1, 0.0)
    pub sheet: motion.Token = glide_spring()
    pub toast: motion.Token = settle_spring()
    /// One screen pushing another away.
    pub push: motion.Token = glide_spring()
    /// The default change of state: bars, fades, chips.
    pub settle: motion.Token = settle_spring()
    /// Layout moving out of the way: rows, a disclosure group, a new value of a chart.
    pub reflow: motion.Token = reflow_spring()
    /// Small indicators, such as the lit tab.
    pub snap: motion.Token = snap_spring()
    /// A chart growing out of its base.
    pub grow: motion.Token = reflow_spring()
    /// A calendar or a pager turning to another page.
    pub turn: motion.Token = glide_spring()
    /// A wheel coming to rest after a flick.
    pub spin: motion.Token = spring(0.7, 0.0)
}
```

### vein.Motion.paced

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
    pub state: vein.TileState = .Done
    /// It has a cross that takes it off, at once: adding it again undoes that.
    pub removable: bool = false
    /// Its side in points. A removable tile stands 12 points higher and wider, for the cross.
    pub side: f32 = 80.0
    /// The name its place is known by (`View.shared`), for a `viewer` to open out of it.
    pub from: str = ""
}
```

### vein.state_tile

A tile `what.side` points square that `body` draws, cut to the theme's inner corners; `body` is told the side. Over
it: a ring while it goes, a key to try again when it failed, and a cross when it can be removed. A row of them in a
`scroll_row` is a strip of attachments.

```blood
vein.state_tile(mut v, e, "photo", vein.StateTile { words: "Photo", state: s.state, removable: true }, { x => .Tile(x) }) { mut v, side =>
    vein.picture(mut v, e, "p", s.path.clone(), "", side, side, vein.PictureSpec {})
}
```

```blood
pub fn state_tile<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, what: StateTile, send: |TileEvent| -> Msg, body: |mut ui.View<Msg>, f32| -> ())
```

## Stepper

### StepSpec

The value stays from `min` to `max`. `by` is how far one press goes. `name` is what VoiceOver calls the value, when
`words` also shows it: with `name: "Calories"` the buttons are "Decrement Calories" and "Increment Calories".

```blood
pub struct StepSpec {
    pub min: i64 = 0
    pub max: i64 = 100
    pub by: i64 = 1
    pub name: str = ""
    /// What a screen reader says for the two steps, in your own words: "One guest fewer".
    pub less: str = ""
    pub more: str = ""
}
```

### vein.stepper

A label with minus and plus. `send` gets the new value. Holding one repeats it. With no `words` it is the minus and
plus alone, to stand after a value of your own.

```blood
vein.stepper(mut v, e, "guests", "Guests", s.guests, { n => .Guests(n) }, vein.StepSpec { min: 1, max: 9 })
```

```blood
pub fn stepper<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, value: i64, send: |i64| -> Msg, spec: StepSpec = StepSpec {})
```

## Strike

### StrikeSpec

How a row is struck: where its box is, and how tall it is.

```blood
pub struct StrikeSpec {
    /// The side the row's box is on, which the wash sets out from, so that what was pressed is seen to cause it.
    pub from: vein.Side = .Leading
    /// The row's height, which the wash covers.
    pub tall: f32 = 44.0
}
```

### vein.strike

The row takes a faint wash of the accent with a bright line at its foot, once, as `done` becomes true: a set, a
task, something off a shopping list. Say it after the row, in the same column, done or not, under a key of its own.
It takes no height of its own, a row that was done before it was first shown stays still, and unticking shows
nothing. Nothing of it runs `draw`, and with Reduce Motion it is left out. A knock under the finger is the app's to
give (`haptics`).

```blood
vein.check(mut v, e, "basil", "Water the basil", s.watered, { on => .Watered(on) })
vein.strike(mut v, e, "struck", s.watered)
// Where the box stands at the end of its row:
vein.strike(mut v, e, "struck", set.done, from: .Trailing)
```

```blood
pub fn strike<Msg>(mut v: ui.View<Msg>, e: Env, key: str, done: bool, spec: StrikeSpec = StrikeSpec {})
```

## Styled editor

### EditorKey

The keys an editor hands to the app: Tab, Shift+Tab, and Command or Ctrl with B, I and K.

```blood
pub enum EditorKey { Tab, BackTab, Bold, Italic, Link }
```

### EditorSaid

What a `styled_editor` says: all of its words as they are now, or a key it left to you.

`Entered(from, to, under)` follows the `Text` of a Return, or of words put over a selection in one go, as by a paste:
bytes `from` to `to` of the words are what was entered, and `under` is what was there. Continue a list from it, or
make a link of a pasted address. Undo never says it.

```blood
pub enum EditorSaid { Text(str), Key(vein.EditorKey), Entered(u64, u64, str) }
```

### EditorSpec

```blood
pub struct EditorSpec {
    /// How many lines high it is; 0 fills the height it is given.
    pub lines: u64 = 0
    /// Words for the editor to type itself, so that its undo holds them. It is typed when it appears or changes.
    pub edit: Option<ui.TextEdit> = .None
    /// The keyboard comes up with it.
    pub begins: bool = false
    /// The color under the words. Left out, the card's color on a card, and elsewhere what is under the screen shows.
    pub behind: Option<Tone> = .None
    /// A number of yours: change it when `style` would now answer differently for the same words.
    pub look: u64 = 0
    /// Room left and right of the words. Left out, what a row has on a card, and what a field has elsewhere.
    pub inset: Option<f32> = .None
}
```

### vein.styled_editor

An editor of plain words that are drawn as `style` says: marks dimmed, headings larger, code in color. `value` and
what `send` hears are always plain text. The editor is the system's, with its spelling, dictation, input methods,
selection and undo; only the looks are yours.

`style` is given the words and a stretch of them from the start of a paragraph to the end of one, and returns the
runs in that stretch, in order and none over another. It is asked only for what changed. `v.selected(key)` says
what is selected, `v.caret(key)` where the caret is, and `v.claim_keys` takes the arrows and Return for a list at
the caret.

```blood
vein.styled_editor(mut v, e, "note", "Write", s.text, { words, from, to => vein.markdown_styles(e, words, from, to) }, { move said => .Editor(move said) })
// In on():  .Editor(.Text(t)) => s.text = t.clone()
```

```blood
pub fn styled_editor<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, style: |str, u64, u64| -> Vec<ui.TextRun>, send: |move EditorSaid| -> Msg, spec: EditorSpec = EditorSpec {})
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
    /// What choosing it sends. In a `vein.list`, whose actions are a `RowAction<u64>`, it is the number reported as
    /// `.Action`; `vein.DELETE` is reported as `.Delete`.
    pub msg: Msg
    pub face: Face = .Icon
    /// Points it takes, or 0 for the list's.
    pub width: f32 = 0.0
}
```

### Face

How a button shows what it does: its symbol (or its words when it has none), its words, one above the other, side by
side, or whatever `vein.list`'s row closure draws for it.

```blood
pub enum Face { Icon, Words, Over, Beside, Own }
```

### vein.delete_action

The usual delete button of a `vein.list`.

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
    /// No buttons come out: the row is pulled off to a side that has an action, far enough or with a flick, and sends
    /// it. Your app then takes the row away. For `vein.bare.swipe` and `vein.list`.
    pub away: bool = false
}
```

### SwipeStage

What a swipe just did.

```blood
pub enum SwipeStage { None, Started, Crossed, Released, Settled }
```

### vein.swipe_row

`swipeActions`: a row, drawn by `body`, with buttons behind it. Pull it aside to see them, or all the way to choose
the outermost. Pulling another row or touching elsewhere closes it. `vein.list` has this and more for long lists.

```blood
vein.swipe_row(mut v, e, "note", [
    vein.RowAction { words: "Pin", symbol: "pin", swipe: .Leading, msg: .Pin(id) },
    vein.RowAction { words: "Delete", symbol: "trash", role: .Destructive, msg: .Delete(id) },
]) { mut v => vein.cell(mut v, e, "words", vein.Cell {}) { mut v => vein.text(mut v, e, "w", "Milk", .Body, .Primary) } }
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
    /// The arrows a mouse gets at the sides. Off where what is on a page stands at its edges.
    pub arrows: bool = true
    /// What a screen reader says for the page shown, in place of "Page 2 of 5": the week, the month, a name.
    pub said: str = ""
}
```

### vein.pager

`TabView` in its page style: one page of `count` at a time, `at` the one to show. Swipe to turn, with a finger or
two on a trackpad. A wheel that goes sideways turns them, with the keyboard on it the arrow keys do, a screen reader
swipes it up and down and comes to each page in turn, and a mouse has an arrow at each side.
Only the pages in sight are drawn, so `count` may be all the weeks of a century.

`vein.bare.pages` is the same behaviour with marks of your own.

```blood
pub fn pager<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, at: u64, spec: Pages, send: |u64| -> Msg, body: |mut ui.View<Msg>, u64| -> ())
```

### vein.carousel

The same without your app knowing the page: for pictures, tips and other things to look through. It sends nothing, so
there is nothing for the arrow keys to turn; a screen reader comes to every page, the pages following.

```blood
pub fn carousel<Msg>(mut v: ui.View<Msg>, e: Env, key: str, count: u64, spec: Pages, body: |mut ui.View<Msg>, u64| -> ())
```

### Paged

Where `page_pan` found its pages.

```blood
pub struct Paged {
    /// From one page to the next, and the width of the window they are seen through.
    pub step: f32
    pub view: f32
    /// The page a swipe just turned to.
    pub turned: Option<u64>
}
```

### vein.page_pan

Turns pages under a finger. `pos` is where they stand, a `slide` of yours counted in pages, out of `count`. Unless a
finger holds them or a swipe has just turned them, they rest at page `at`; with `.None` they stay where a swipe left
them. Pass `mirrored` where you lay your pages from the right, as reading goes right to left: the next one then lies to
the left.

```blood
pub fn page_pan<Msg>(mut v: ui.View<Msg>, pos: ui.Slide, count: u64, at: Option<u64>, spec: Pages, mirrored: bool = false) -> Paged
```

### vein.page_dots

The dots follow the finger too: the one of the page in the middle is the darkest.

```blood
pub fn page_dots<Msg>(mut v: ui.View<Msg>, e: Env, count: u64, at: f32)
```

### vein.scroll_row

`ScrollView(.horizontal)`: what `body` declares side by side in a strip `height` points high. It runs to the edge of
the screen, or in a card, a box, a sheet or a column to its inner edge, where an end with more beyond it fades
(`Theme.edge`).

The row takes `height` of the page. What is in it is touched, and shows, in a band a finger high about that where
`height` is less, so a row of chips given their own height stands as far from what is over it as anything else does.

```blood
vein.scroll_row(mut v, e, "chips", e.pt(e.theme.size.chip_h), 8.0) { mut v =>
    for name in names { vein.chip(mut v, e, name, name, false, .Pick) }
}
```

```blood
pub fn scroll_row<Msg>(mut v: ui.View<Msg>, e: Env, key: str, height: f32, gap: f32, body: |mut ui.View<Msg>| -> ())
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

### vein.Env.above_tabs

The same `Env` with room left at the bottom for a tab bar. Give it to the screens inside a `tab_view`. Room that
is already larger stays, such as what `bottom_accessory` leaves.

```blood
pub fn Env.above_tabs(e: Env) -> Env
```

### vein.Env.over_tabs

The same `Env` for a page that wants the whole screen, such as a chat, though it is pushed inside a tab: the tab
bar and a `bottom_accessory` sink out of its way as it comes in, with the finger too, and rise again on the way back.

```blood
vein.navigation_stack(mut v, e, "stack", s.path, .Back, { mut v => s.chats(mut v, e) }) { mut v, _level => s.chat(mut v, e.over_tabs()) }
```

Where no page should show the bar, put the `tab_view` in the root of the stack instead: pages then cover it.

```blood
pub fn Env.over_tabs(e: Env) -> Env
```

### vein.tab_view

Draws the chosen tab's screen, `body`, under a floating tab bar. Inside it, pass `e.above_tabs()`.
Tap a tab, or slide along the bar and let go on one.

In a window 900 points wide or more, and more than 500 high, the places stand down the left as a sidebar and the
screen lies beside them; what is said `leading` and `trailing` stands under the places. `shape.tab_beside` keeps the
bar. It takes `s.system.follow`, which says how large the window is.

A `leading` said in the body stands before the bar and a `trailing` after it, and the bar takes the room they leave.
An `action_button` goes with it:

```blood
vein.tab_view(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }) { mut v =>
    vein.trailing(mut v) { mut v => vein.action_button(mut v, e, "add", "Add", "plus", .Add) }
    s.page(mut v, e.above_tabs())
}
```

```blood
pub fn tab_view<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, tabs: [Tab], chosen: u64, send: |u64| -> Msg, body: |mut ui.View<Msg>| -> ())
```

### vein.tab_view_look

Vein's look of the places of a tab bar, from how `vein.bare.tabs` says they are: the icon with the name under it,
and a short rule of the signal color that runs to the chosen one. For a bar of your own that keeps Vein's places,
inside its ground:

```blood
vein.bare.tabs(mut v, e, "tabs", ui.Box { h: .Fixed(56.0) }, tabs, s.tab, { i => .Tab(i) }) { mut v, move t =>
    vein.tab_view_look(mut v, e, tabs, t)
}
```

```blood
pub fn tab_view_look<Msg>(mut v: ui.View<Msg>, e: Env, tabs: [Tab], t: vein.bare.State)
```

## Table

### TableCell

What one cell holds.

```blood
pub enum TableCell {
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
    /// Numbers stand at the end of their column, under their head: on the right, or on the left right to left.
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
    /// You draw its cells, in `vein.table_with`. `row_cell` still says what they hold, which is what they are sorted and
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
    /// How many of the rows there are chosen, at `version` for `live_rows` rows: set by `Table` when it sees the
    /// rows. Keys of rows that are gone stay in `keys`, for their rows may come back, and are not counted here.
    live: u64 = 0
    live_at: u64 = 0
    live_rows: Option<u64> = .None
}
```

### vein.Chosen.has

```blood
pub fn Chosen.has(c: Chosen, key: u64) -> bool
```

### vein.Chosen.count

How many of `rows` rows are chosen. Where the rows were counted for this choice and this many rows, that count:
keys of rows that are gone are not in it. Until then, as many keys as there are.

```blood
pub fn Chosen.count(c: Chosen, rows: u64) -> u64
```

### vein.Chosen.clear

```blood
pub fn Chosen.clear(mut c: Chosen)
```

### vein.Chosen.set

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

### vein.Table.at_cell

Whether the arrow keys are on the cell in column `col` of the row `place` places down: draw it picked.

```blood
pub fn Table.at_cell(t: Table, place: u64, col: u64) -> bool
```

### vein.Table.row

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
    Edit(u64, u64, TableCell)
    /// Do the action at this place in `spec.actions`, to the row of your data and to whatever else is chosen with it.
    Act(u64, u64)
}
```

### vein.Table.follow

Takes in what happened, with the same columns and rows that `vein.table` takes.

```blood
pub fn Table.follow<R: vein.TableRows>(mut t: Table, tap: TableTap, spec: TableSpec, data: R) -> Option<TableDid>
```

### vein.Table.changed

Call it once your rows are there, and when they change: it sorts them and adds up the columns, and both are kept
until you call it again. A table never told adds up its summed columns at every draw, over all rows.

```blood
pub fn Table.changed<R: vein.TableRows>(mut t: Table, spec: TableSpec, data: R)
```

## Text

### vein.text

Words in one of the theme's styles. With `lines`, no more than that many: the last ends in "…" where there is
more. `v.cut_off(key)` then says whether there is.

```blood
pub fn text<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, style: TextStyle, ink: Ink, lines: u64 = 0)
```

### vein.span

Text only as wide as its words, for use inside a row or stack.

```blood
pub fn span<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, style: TextStyle, ink: Ink, least: f32 = 1.0)
```

### vein.ticking

Text that counts by itself: a countdown, a stopwatch or "3 min ago". `draw` does not run for it, and only what can be
seen wakes the app. Moments are seconds since 1970, as `Cmds.now` and `System.now` give them.

```blood
vein.ticking(mut v, e, "rest", .Down(s.ends), .Title, .Primary)     // 1:30 down to 0:00
vein.ticking(mut v, e, "run", .Up(s.started), .Body, .Secondary)    // 0:00 and up
vein.ticking(mut v, e, "sent", .Ago(sent), .Footnote, .Secondary)   // now, 3 min ago
```

```blood
pub fn ticking<Msg>(mut v: ui.View<Msg>, e: Env, key: str, t: ui.Ticking, style: TextStyle, ink: Ink)
```

### vein.image

SwiftUI's `Image(systemName:)`: any SF Symbol, `size` points high. Its box is a whole number of
points, so at 1x and 2x the raster the host draws is exactly the size it is drawn at.

```blood
pub fn image<Msg>(mut v: ui.View<Msg>, e: Env, key: str, symbol: str, size: f32, ink: Ink, weight: u8 = ui.FACE_REGULAR)
```

### vein.image_in

A symbol as large as fits `size`, like `Image(systemName:).resizable().scaledToFit()`.

```blood
pub fn image_in<Msg>(mut v: ui.View<Msg>, e: Env, key: str, symbol: str, size: ui.Size, weight: u8, ink: Ink)
```

### vein.label

A symbol and words in one line.

```blood
pub fn label<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, symbol: str)
```

### vein.badge

A count in a red capsule.

```blood
pub fn badge<Msg>(mut v: ui.View<Msg>, around: Env, key: str, words: str)
```

### vein.status

A state as a dot of its colour and its word: paid, late, running. The word says it, the colour is for the eye.

```blood
pub fn status<Msg>(mut v: ui.View<Msg>, e: Env, key: str, words: str, ink: Ink, size: TextStyle = .Body)
```

### vein.divider

A hairline across, in the color of lines.

```blood
pub fn divider<Msg>(mut v: ui.View<Msg>, e: Env, key: str)
```

### vein.content_unavailable

An icon, a title and a line of detail, for a screen with nothing to show.

```blood
pub fn content_unavailable<Msg>(mut v: ui.View<Msg>, e: Env, key: str, title: str, symbol: str, detail: str)
```

### vein.content_unavailable_with

The same with whatever `actions` draws under the words, one under the other, such as a button that makes the first one. In a narrow or
low place, such as a card, `small` draws it with less around it. On a page, one that is not `small` stands in the
middle of what is left under what is over it, with all that is declared after it (`View.middles_rest`).

```blood
vein.content_unavailable_with(mut v, e, "none", "No runs yet", "figure.run", "Your runs show up here.") { mut v =>
    vein.button(mut v, e, "start", "Start a run", .Start, vein.ButtonSpec { style: .Prominent })
}
```

```blood
pub fn content_unavailable_with<Msg>(mut v: ui.View<Msg>, e: Env, key: str, title: str, symbol: str, detail: str, actions: |mut ui.View<Msg>| -> (), small: bool = false)
```

## Text field

### vein.text_field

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
    /// What it holds: the keyboard it gets, and what the phone or browser fills in. A password is drawn as dots, with a
    /// button that shows it.
    pub holds: ui.Content = .Text
    /// Of the box and of its words, in points at the default text size. The words stay in the middle. 0 is the theme's.
    pub height: f32 = 0.0
    pub size: f32 = 0.0
    pub weight: u8 = ui.FACE_REGULAR
    /// The words stand on the right, as a number in a column does.
    pub right: bool = false
    // Around a field that stands alone:
    /// Over the box.
    pub label: str = ""
    /// Under the box.
    pub note: str = ""
    /// What is wrong with what is written, as a plain function of your data says it: "" while nothing is. It stands
    /// under the box, red, once somebody has typed there and left, or has tried to send, and while a form's field is
    /// wrong its button sends nothing. So only say what typing can put right: what a server refused is words of its own.
    pub wrong: str = ""
    /// In the box: an SF Symbol before the words, and what they count after them, such as "kg".
    pub symbol: str = ""
    pub unit: str = ""
    /// Room kept clear at the right end of a field that stands alone, for a control of yours laid over it.
    pub keeps: f32 = 0.0
}
```

### vein.field

`text_field` with a name of its own, words around it, what it holds, or another height and size.

```blood
vein.field(mut v, e, "weight", vein.FieldOptions { label: "Weight", hint: "0", unit: "kg", holds: .Decimal, wrong: weight_wrong(s.weight) }, s.weight) { move x => .Weight(move x) }
```

Fields and a button with `sends:` make a form: Return goes from field to field and the last one presses the button.

```blood
vein.field(mut v, e, "email", vein.FieldOptions { hint: "Email", holds: .Email, wrong: email_wrong(s.email) }, s.email) { move x => .Email(move x) }
vein.field(mut v, e, "password", vein.FieldOptions { hint: "Password", holds: .Password }, s.password) { move x => .Password(move x) }
vein.button(mut v, e, "go", "Sign in", .SignIn, vein.ButtonSpec { style: .Prominent, sends: .Go })
```

```blood
pub fn field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, o: FieldOptions, value: str, send: |move str| -> Msg)
```

### vein.Env.field_box

The box of a field that stands alone: a soft fill, and in it a line that comes with the keyboard.

```blood
pub fn Env.field_box(e: Env, typed_in: bool, wrong: bool) -> ui.Style
```

### vein.text_editor

SwiftUI's `TextEditor`: many lines, `lines` of them before it scrolls. `send` gets the whole new text.

```blood
pub fn text_editor<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, lines: u64, send: |move str| -> Msg)
```

### vein.growing_lines

How many lines `value` wraps to in `width` points, in the body font: at least one, at most `most`.

```blood
pub fn growing_lines<Msg>(mut v: ui.View<Msg>, e: Env, value: str, width: f32, most: u64) -> u64
```

### vein.growing_height

How high a `growing_field` of `lines` lines is: the lines and 12 points above and below them.

```blood
pub fn growing_height(e: Env, lines: u64) -> f32
```

### vein.growing_field

SwiftUI's `TextField(axis: .vertical)`, as a chat's box has it: words with no box behind them, `lines` lines high
(`growing_lines` says how many the words need), which scrolls past that. Return starts a new line. The words reach the
sides of the field and stand 12 points under its top. `send` gets the whole new text. On a card give `behind`,
the color under the words: then what Blood draws there shows through, and the color is only for the first frame. Left out,
what is under the screen shows. With `begins` the keyboard comes up with the field.
`sends` names the Return key Send, for a box that takes a line break as sending.

```blood
let n = vein.growing_lines(mut v, e, s.draft, w, 5)
vein.growing_field(mut v, e, "say", "Reply", s.draft, n) { move x => .Draft(move x) }
// On a card:
vein.growing_field(mut v, e, "note", "Add a note", s.note, n, { move x => .Note(move x) }, .Some(e.theme.colors.card))
```

```blood
pub fn growing_field<Msg>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, lines: u64, send: |move str| -> Msg, behind: Option<Tone> = .None, begins: bool = false, sends: bool = false)
```

### FieldButton

A button at the end of a `search_field`, such as one that scans a barcode. `words` is what VoiceOver says.

```blood
pub struct FieldButton<Msg> { pub symbol: str, pub words: str, pub msg: Msg }
```

### vein.search_field

SwiftUI's `.searchable` field: a box with a magnifying glass, a clear button, and a button of your own at its `end`:

```blood
vein.search_field(mut v, e, "search", "Foods", s.search, { move x => .Search(move x) }, .Some(vein.FieldButton { symbol: "barcode.viewfinder", words: "Scan a barcode", msg: .Scan }))
```

```blood
pub fn search_field<Msg: std.Clone>(mut v: ui.View<Msg>, around: Env, key: str, hint: str, value: str, send: |move str| -> Msg, end: Option<FieldButton<Msg>> = .None)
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
    /// What lies over the end of what scrolls, where it goes under a bar or out of a box.
    pub edge: Edge = Edge {}
    /// How the rows of a `list` look.
    pub rows: RowLook = RowLook {}
    /// How what is carried feels in the hand: see `vein.Feel`.
    pub feel: Feel = Feel {}
    /// Seconds between the lights that pass over an arranged page of cards at rest. 0 for none.
    pub card_light: f32 = 6.0
    /// Which way a component is built where looks differ in more than color and size.
    pub forms: Forms = forms_of()
}
```

### TextMotion

What the words of components do when they change: see `View.transition`. `.None` is nothing at all.

```blood
vein.Theme { text_motion: vein.TextMotion { numbers: .Fade, words: .None } }
```

```blood
pub struct TextMotion {
    /// A value in a `row`, a badge, a stepper's number, a chart's reading and other numbers.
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
    /// The step of lightness a control under the mouse takes: a light ground gets darker by it, dark ink lighter. 0 is
    /// SwiftUI, which shows nothing.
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
    /// The edge of the header (`.NavBar`), the tab bar (`.TabBar`) or sheets (`.Sheet`).
    pub edge: Option<Edge> = .None
}
```

### Kinds

`Only` for every kind, packed small, because every `Env` carries it.

```blood
pub struct Kinds {
    any: u64 = 0u64
    /// 0 keeps the theme's, else the radius and 1.
    radius: [u16; 32] = [0u16; 32]
    /// 0 keeps the theme's, else the place of the `Ink` and 1.
    tint: [u8; 32] = [0u8; 32]
    /// 0 keeps the theme's, else an `Edge` as `edge_packed` writes it.
    edge: [u32; 32] = [0u32; 32]
}
```

### vein.Theme.only

The same theme with something different for one kind of component:

```blood
vein.Theme {}.only(.Button, vein.Only { radius: .Some(4.0), tint: .Some(.Purple) }).only(.Toggle, vein.Only { tint: .Some(.Green) })
```

```blood
pub fn Theme.only(t: Theme, kind: Component, o: Only) -> Theme
```

## Themes

### vein.Theme.fit

`t` as this device wants it. `System.env` calls it, so an app does not. Where the pointer is a mouse it takes
the values of `Theme.mouse`, and `Forms.density` can hold it to one or the other: `t.forms.density = .Touch`.

```blood
pub fn Theme.fit(t: Theme, mouse: bool) -> Theme
```

## Time field

### TimeField

What is being typed into a `time_field`. Keep one in your state, `starts: vein.TimeField = vein.TimeField {}`, and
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

### vein.TimeField.follow

The new time in minutes after midnight, or `.None` where it did not change.

```blood
pub fn TimeField.follow(mut s: TimeField, tap: TimeTap) -> Option<i64>
```

### vein.time_field

`minutes` after midnight, chosen as the device does it. A finger turns the wheels of `time_picker`. With a mouse it
is a field that says `label`: type "14:30", "1430" or "2:30 pm"; the up and down arrows go a minute, an hour with
Shift. It is written the way the owner of the device writes times.

```blood
vein.time_field(mut v, e, "starts", "Starts", s.minutes, s.starts, { move t => .Starts(t) })
// In on():  .Starts(t) => if s.starts.follow(t) is .Some(m) { s.minutes = m }
```

```blood
pub fn time_field<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, label: str, minutes: i64, state: TimeField, send: |move TimeTap| -> Msg)
```

### vein.parse_time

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

### vein.Toasts.add

Puts `n` at the end of the line.

```blood
pub fn Toasts.add(mut s: Toasts, move n: Notice)
```

### vein.Toasts.len

How many wait, the one that shows with them.

```blood
pub fn Toasts.len(s: Toasts) -> u64
```

### vein.Toasts.follow

Lets the next one come. The number to put back when Undo was chosen, and nothing otherwise.

```blood
pub fn Toasts.follow(mut s: Toasts, tap: ToastTap) -> Option<u64>
```

### vein.toasts

A `toast` for each `Notice` in turn, the next rising as the last one leaves. Draw it once, anywhere in `draw`.

```blood
vein.toasts(mut v, e, "toasts", s.toasts, { move t => .Toasts(t) })
// when something is removed:  s.toasts.add(vein.Notice { words: "Deleted", undo: .Some(id) })
// and in `on`:  .Toasts(t) => if s.toasts.follow(t) is .Some(id) { s.restore(id) }
```

```blood
pub fn toasts<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, state: Toasts, send: |move ToastTap| -> Msg)
```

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

### vein.toast

A short message that rises from the bottom. Keep drawing it with `open: false` so that it can leave. It sends `closed` when
it is pushed down, and by itself after `seconds`, or after 8 with an action. While a screen reader is on, one with an
action stays and has a button that dismisses it, which only that reads.

```blood
vein.toast(mut v, e, "toast", s.gone, "Deleted", "trash", .UndoGone, .Some(vein.ToastSpec { action: .Some(vein.ToastAction { words: "Undo", msg: .Undo }) }))
```

```blood
pub fn toast<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, open: bool, words: str, symbol: str, move closed: Msg, move spec: Option<ToastSpec<Msg>> = .None)
```

## Toggle

### vein.toggle

`send` gets the new setting. Tap the row, or drag the switch. With `labels_hidden` the switch is drawn alone, no
wider than itself, for a row that has its own words; `words` is still what VoiceOver says.

```blood
pub fn toggle<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, send: |bool| -> Msg, labels_hidden: bool = false)
```

### vein.toggle_with

`toggle` with parts of your own: name them in `own`, `.Thumb`, `.Track` or both, and your block is asked for those,
with `s.part` saying which. The track is the switch's box, the thumb a box of the knob's size that goes where the
knob goes. The rest stays Vein's, and `vein.toggle_look` draws Vein's part from the same `s`.

```blood
vein.toggle_with(mut v, e, "wifi", "Wi-Fi", s.wifi, { on => .Wifi(on) }, [.Thumb]) { mut v, move s =>
    vein.toggle_look(mut v, e, s)
    vein.image(mut v, e, "tick", "checkmark", 14.0, .Primary)
}
```

```blood
pub fn toggle_with<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, on: bool, send: |bool| -> Msg, own: Vec<bare.Part>, body: |mut ui.View<Msg>, move bare.State| -> ())
```

### vein.toggle_look

Vein's switch, drawn from what a `toggle`'s block is told: all of it, or with `s.of(.Track)` or `s.of(.Thumb)` the
one part. In a block of `bare.toggle` it takes the colors, shapes and painters of the theme with it.

```blood
vein.bare.toggle(mut v, e, "wifi", "Wi-Fi", ui.Box {}, s.wifi, { on => .Wifi(on) }) { mut v, move s =>
    vein.toggle_look(mut v, e, s)
}
```

```blood
pub fn toggle_look<Msg>(mut v: ui.View<Msg>, around: Env, s: bare.State)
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

### vein.tip_step

What a tooltip does next.

```blood
pub fn tip_step(phase: TipPhase, event: TipEvent) -> TipPhase
```

### TipSide

Which side of its control a tooltip comes on. Where the window has no room there it takes the other side, and it
never passes the window's edges. It is drawn over all that is on the screen, so a card or a list that clips what is in
it does not cut the tooltip.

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

### vein.tooltip

`body` draws the control, and `words` come by it. It takes no room of its own.

```blood
vein.tooltip(mut v, e, "tip", "Show the sidebar", vein.TipSpec { keys: "cmd+b" }) { mut v =>
    vein.icon_button(mut v, e, "side", "Show the sidebar", "sidebar.leading", .Side)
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

Which folders are open and what is chosen. Keep one in your state, `files: vein.Tree = vein.Tree {}`, and pass what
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
    /// The keys go to this line: Home and End.
    To(u64)
    /// Return and Space: what is chosen is pressed.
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
    /// How high a line is, in points at the normal text size; 0 is the theme's touch size.
    pub row: f32 = 0.0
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

### vein.opened_tree

A tree with these folders open and this line chosen, for one that should not start closed.

```blood
pub fn opened_tree(folders: [u64], chosen: Option<u64> = .None) -> Tree
```

### vein.Tree.is_open

```blood
pub fn Tree.is_open(t: Tree, id: u64) -> bool
```

### vein.Tree.set_open

```blood
pub fn Tree.set_open(mut t: Tree, id: u64, open: bool)
```

### vein.Tree.follow

Follows a tap or a key. `.Some` is the id of a line that is no folder and was pressed, or chosen with Return: what
your app opens. `t.chosen` is what the arrows are on.

```blood
pub fn Tree.follow(mut t: Tree, tap: TreeTap, items: [TreeItem]) -> Option<u64>
```

### vein.Tree.edit

`follow` for an `editable_tree`: it renames and moves the lines in your `items` itself, and says what was done so
that you can keep it.

```blood
// In on():  .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { keep what changed }
```

```blood
pub fn Tree.edit(mut t: Tree, change: TreeEdit, mut items: Vec<TreeItem>) -> Option<TreeNews>
```

### vein.tree

The tree of `items`, as tall as its lines, of which only those near the screen are drawn: ten thousand are as quick
as ten. Put it in a `form`, `navigation`, `sheet` or other scroll view, as a `list`. A press opens or closes a
folder. With the keyboard the arrows work as in Finder: up and down move, right opens a folder and then goes into
it, left closes it and then goes to the folder around it, Return presses.

```blood
let items: Vec<vein.TreeItem> = [vein.TreeItem { id: 1u64, words: "Photos", folder: true }, vein.TreeItem { id: 2u64, words: "Beach.jpg", depth: 1u64 }]
vein.tree(mut v, e, "files", items, s.files, t => .Files(t))
// In on():  .Files(t) => if s.files.follow(t, s.items) is .Some(id) { open the file }
```

For lines a person renames and carries into folders there is `editable_tree`.

```blood
pub fn tree<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, items: [TreeItem], state: Tree, send: |TreeTap| -> Msg from {})
```

### vein.editable_tree

`tree` for lines a person changes. Holding a line and letting go, a click with the other button or F2 writes its
name in place; holding and carrying it puts it into a folder, and so do `opt` and the arrows left and right. A
screen reader has "Rename", "Move to …" and "Move out" on the chosen line. `Tree.edit` follows what it sends.

```blood
vein.editable_tree(mut v, e, "files", s.items, s.files, { move t => .Files(t) })
// In on():  .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { keep what changed }
```

```blood
pub fn editable_tree<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, items: [TreeItem], state: Tree, send: |move TreeEdit| -> Msg from {}, spec: TreeSpec = TreeSpec {})
```

## Type

### Design

The system's own font and its cuts, or a family of your own. `.System`, `.Rounded`, `.Serif`, `.Mono` and `.Wide` are
San Francisco, SF Pro Rounded, New York, SF Mono and SF Pro Expanded on Apple's devices, and the nearest the other
systems have. `.Family` is made with `vein.family("Inter")`, a name from `"fonts"` in app.json. `.Custom` is the family
named by `"font"` there, or the first of `"fonts"`.

```blood
pub enum Design { System, Rounded, Serif, Mono, Custom, Wide, Family(u32) }
```

### vein.family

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
    /// How small a number may be set, as a share of its size, before it is cut: see `ui.Font.shrinks`.
    pub figure_least: f32 = 0.7
    /// The same for the words of buttons, segments, tabs and the bars of sheets. Titles and running text never shrink.
    pub label_least: f32 = 0.85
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

### vein.viewer

Full screen on the theme's dark ground, a swipe apart, over the whole window: pinch or tap twice to look closer, pull down or press
Escape to leave. `body` is told which one to draw, and the width and height of the box it has for it. `send` gets the one swiped to, or `.None`
to close. Draw it after what it opens out of.

```blood
vein.viewer(mut v, e, "look", vein.Viewer { open: s.open, count: s.paths.len(), from: s.paths.clone() }, { at => .Look(at) }) { mut v, i, w, h =>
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

### vein.week_strip

Seven days in a row, `chosen` one of them, turned by a finger week by week. It sends the day tapped, or after a turn
the same weekday of the week it came to, so the app keeps one date and nothing else.

    vein.week_strip(mut v, e, "week", s.date) { d => .Day(d) }
    vein.week_strip(mut v, e, "week", s.date, { d => .Day(d) }, vein.WeekSpec { marks: s.marks(), last: .Some(e.today()) })

```blood
pub fn week_strip<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, chosen: std.time.Date, send: |std.time.Date| -> Msg, spec: WeekSpec = WeekSpec {})
```

## Wheel

### vein.wheel

`count` choices on a wheel, `chosen` in the middle. `text` gives the words of one. A wheel of amounts, whose first and
last choice start with a figure ("5", "120 cm", "-3"), has a scale of ticks at its side that passes a mark as it
turns (`theme.pulse`); a wheel of names has none. Several go side by side in a
`row`. `words` is what VoiceOver calls it.

```blood
pub fn wheel<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, words: str, count: u64, chosen: u64, text: |u64| -> str, send: |u64| -> Msg)
```

### vein.time_picker

`DatePicker` for a time of day. `minutes` counts from midnight. `whole_day` shows 24 hours instead of AM and PM.

```blood
pub fn time_picker<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, minutes: i64, whole_day: bool, send: |i64| -> Msg)
```

### vein.date_wheel

`DatePicker` in its wheel style: `chosen` between `first` and `last`, day, month and year in the order the owner of
the phone writes them. A turn past an end, or to a day the month does not have, goes to the nearest there is.

```blood
pub fn date_wheel<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, chosen: std.time.Date, first: std.time.Date, last: std.time.Date, send: |std.time.Date| -> Msg)
```

### vein.duration_picker

A length of time up to a day, in minutes.

```blood
pub fn duration_picker<Msg: std.Storable>(mut v: ui.View<Msg>, e: Env, key: str, minutes: i64, send: |i64| -> Msg)
```

## Workbench

### Workbench

What is kept of a workbench: whether its rail and its inspector stand. Keep one in your app,
`bench: vein.Workbench = vein.Workbench {}`, and pass what `workbench_view` sends to `follow`.

```blood
pub struct Workbench {
    /// The rail at the left stands.
    pub side: bool = true
    /// The inspector at the right stands.
    pub inspector: bool = false
}
```

### WorkbenchTap

What a tap or a key asks of a workbench.

```blood
pub enum WorkbenchTap {
    /// Show or hide the rail: the rail's button, or its keys (`cmd+b` as written).
    ToggleSide
    /// Show or hide the inspector.
    ToggleInspector
    /// The rail stands, or not.
    Side(bool)
    /// The inspector stands, or not.
    Inspector(bool)
}
```

### vein.Workbench.follow

```blood
pub fn Workbench.follow(mut b: Workbench, t: WorkbenchTap)
```

### WorkbenchSpec

What a window folds away first, in the order it goes: the inspector, then the rail. The middle keeps `main_min`
points as long as it can, so a narrow window loses its sides before it loses its work.

```blood
pub struct WorkbenchSpec {
    /// How much of the window the work in the middle needs at the least, before the sides fold.
    pub main_min: f32 = 520.0
    /// How wide the rail starts.
    pub side_w: f32 = 240.0
    /// How wide the inspector starts.
    pub inspector_w: f32 = 300.0
    /// How high the top row is. Where the window's own buttons stand over the app, the row is in line with them and at
    /// least as high as they need; else it is under what the system has at the top. 0 is the theme's `nav_bar`.
    pub bar_h: f32 = 0.0
    /// The top row stands. Without it the rail, the work and the inspector reach the window's top edge.
    pub bar: bool = true
    /// The strip at the foot stands, and `body` is asked for it.
    pub foot: bool = false
    /// The area the window's own buttons take at its top left, when the system draws them over the app, as a Mac's
    /// three buttons over a clear title bar. The top row starts after them. Left `.None`, a window that is used with
    /// a mouse and has something of the system's over its top has them, 70 points wide and `safe.top` high.
    pub buttons: Option<ui.Size> = .None
    /// The ground the frame paints behind its slots. Left `.None`, it is the theme's `background`. A colour with
    /// no opacity paints nothing, and what stands behind the frame (a canvas, a picture) shows through.
    pub ground: Option<ui.Color> = .None
    /// The rail's keys, such as "cmd+b": they show and hide it wherever the keyboard is. "" binds nothing.
    pub side_keys: str = "cmd+b"
    /// The inspector's keys, as `side_keys`. "" binds nothing.
    pub inspector_keys: str = ""
    /// The rail's words in the menu bar, with `side_keys` beside them. "" puts nothing there.
    pub side_words: str = ""
    /// The inspector's words in the menu bar, as `side_words`. "" puts nothing there.
    pub inspector_words: str = ""
}
```

### vein.workbench_layout

Which of a workbench's sides stand in a window `wide` across: a side the app folded stays folded; of the sides
that stand, the inspector goes first when the middle would be left less than `spec.main_min`.

```blood
pub fn workbench_layout(wide: f32, spec: WorkbenchSpec, bench: Workbench) -> (bool, bool)
```

### WorkbenchPart

What a `workbench_view` asks its body to draw, in the order it stands.

```blood
pub enum WorkbenchPart {
    /// In the top row, after the window's own buttons: the app's name, its tools, its transport.
    Bar
    /// In the rail at the left.
    Side
    /// The work, in the middle: what is left of the window.
    Main
    /// In the inspector at the right.
    Inspector
    /// In the strip at the foot, when `spec.foot` is on.
    Foot
}
```

### vein.workbench_view

The workbench: `body` draws each `WorkbenchPart` that stands, in its slot, with the slot's own size as
`v.width()` and `v.height()`. `send` gets what the rail's and the
inspector's keys and menu words ask for; the app answers with `bench.follow(tap)`. The middle is drawn last in
the row but takes what the sides leave.

```blood
vein.workbench_view(mut v, e, "bench", s.bench, vein.WorkbenchSpec { foot: true }, { t => .Bench(t) }) { mut v, part =>
    match part {
        .Bar => title(mut v, e),
        .Side => places(mut v, e),
        .Main => desk(mut v, e),
        .Inspector => controls(mut v, e),
        .Foot => status(mut v, e),
    }
}
```

```blood
pub fn workbench_view<Msg: std.Storable>(mut v: ui.View<Msg>, around: Env, key: str, bench: Workbench, spec: WorkbenchSpec, send: |WorkbenchTap| -> Msg, body: |mut ui.View<Msg>, move WorkbenchPart| -> ())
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

### vein.rich_starts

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

### vein.zoomable

Two fingers pinch what `body` declares, one finger drags it once it is zoomed in, and a second tap zooms in where
it lands and out again. `body` fills the place, `spec.w` by `spec.h`. `draw` does not run while it moves.

```blood
vein.zoomable(mut v, e, "plan", vein.Zoomable { h: 300.0 }) { mut v =>
    vein.text(mut v, e, "words", "Look closer", .Title, .Primary)
}
```

```blood
pub fn zoomable<Msg>(mut v: ui.View<Msg>, e: Env, key: str, spec: Zoomable, body: |mut ui.View<Msg>| -> ())
```
