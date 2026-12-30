# Components

Names follow SwiftUI. All of them are drawn by Blood, follow your theme, dark mode and text size, and none needs another
library. To see them, run the Gallery.

| For | `vein` |
|---|---|
| Screens | `navigation_stack` and `Path` (push, swipe back), `navigation` and `screen` ([a page's header](#headers-tabs-and-the-button-between-them)), `tab_view`, `sidebar_view` ([settings windows](#settings-windows)) |
| Groups | `section`, `heading`, `heading_with`, `row`, `row_with` and `cell` ([rows](#rows)), `form`, `card` ([cards](#cards-and-what-stands-on-a-page)), `accordion`, `spacer`, `divider` |
| Long lists | `list` ([lists.md](lists.md)), `masonry` for columns of unequal height, `lazy_section`, `lazy_grid`. 100,000 rows are fine |
| Buttons | `button`, `buttons` ([side by side](#buttons-side-by-side)), `button_row`, `icon_button`, `action_button`, `chip` |
| Choices | `toggle`, `check`, `slider`, `stepper`, `rating`, `picker`, `color_picker`, `color_panel` ([any color](#any-color)) |
| Dates and times | `date_picker`, `week_strip`, `date_range` and `time_field` ([calendars](#calendar-and-week-strip)), `date_wheel`, `time_picker`, `duration_picker`, `wheel` for anything else |
| Typing | `text_field`, `field` (a label, a note, a unit), `text_editor`, `growing_field`, `search_field`, `code_field` ([fields](#fields), [forms](#forms)) |
| A chat | `chat.composer`, `chat.working`, `chat.bubble`, after `vein add chat` ([below](#a-chat)) |
| Over the screen | `sheet` (drag it), `alert`, `confirmation_dialog`, `menu`, `context_menu`, `popover`, `cover`, `toast`, `webview.browser` ([a browser](device.md#a-browser-and-pages-in-a-screen)) |
| Under a finger | `swipe_row`, `reorder`, `pager`, `carousel`, `scroll_row`, `board.grid` ([below](#cards-a-person-lays-out)) and `board.columns` ([carried between columns](#cards-carried-between-columns)), after `vein add board` |
| Tables | `table`, `table_with`, `status` ([below](#tables)) |
| Showing | `text`, `span`, `reading` (a number that matters: large, rolling to a new value), `label`, `description_list`, `stat` and `tiles`, `badge`, `image` ([icons](fonts-and-icons.md#icons)), `picture`, `avatar`, `callout`, `content_unavailable`, `linked_text` (a sentence with links in it) |
| Charts | `chart`, `pie`, `heat`, `radar`, `funnel` ([below](#charts)), `ring_chart` |
| Waiting | `progress_view`, `progress_parts` (steps that can be counted), `activity`, `gauge`, `meter`, `skeleton`, `placeholder` |
| Over the tabs | `bottom_accessory`: a bar of your own, for what is playing or under way ([below](#a-bar-of-your-own-over-the-tabs)) |
| Looks | `pane`, `shape` |
| Movements | `arrive` (what is new comes into its place) and `strike` (a row answers as it is done) ([below](#arrive-and-strike)) |

`maps.map`, `video.view`, `webview.page` and `camera.preview` go in a screen the same way. `camera.live` is drawn by Blood, so it can also be animated. See [device.md](device.md).

```blood
vein.section(mut v, e, "wifi", "Network", "") { mut v =>
    vein.toggle(mut v, e, "on", "Wi-Fi", s.wifi) { on => .Wifi(on) }
}
```

- There are no bindings. A control shows the value you pass and sends a message; `on` saves the new value.
- `e` is a `vein.Env`: your theme, dark mode, text size and safe area. Keep a `system: vein.System` in your app, which is
  kept up to date for you, and start `draw` with `let e = s.system.env(theme)`, as the gallery does.
- Inside a `section`, a control becomes a full-width row. Use a `cell` to put several in one row.
  In a loop, a plain `v.col_ix(i, ui.Box {})` around each keeps them rows. A column with a gap, padding, a size or a
  style is a layout of your own: what is in it is drawn as it is.
- A `section` draws all of its rows each time `draw` runs: on a computer 200 ticked rows take under 2 ms and 1,000
  about 8 ms, which is all a 120 Hz phone has for a frame, and a phone is slower. From a few hundred rows on, use `list`
  or `lazy_section`, which draw only what is near the screen.
- A `sheet` opens half high with `Detent.Medium`, fills the screen with `.Large`, and is as high as what is in it with `.Fit`.
  In a large window it is a card in the middle, as high as what it holds up to 620 points. `.Large` is up to 860 high
  whatever it holds, and a body with a scroller or a view of its own that fills it, such as a map, keeps the card at its
  most. A `vein.list` is as high as its rows, so a sheet that searches or filters one gets lower as they go: ask
  for `.Large` there.
- A `cover` takes the whole window, under the bar of a sheet, until it is left there. Its body fills the window and is
  told what to keep clear of: `v.col("page", ui.Box { h: .Fill, pad: clear })`. `kept` leaves only your own buttons.
- A box of your own that is to lie over an open sheet, such as a notice or a photo viewer, comes after it with
  `overlay: true` in its style (without that it lies under the sheet, dimmed), and says `v.on_back(msg)` if Back and
  Escape are to close it before the sheet.

```blood
let over = v.style(ui.Style { overlay: true })
v.col("saved", ui.Box { style: over }) { mut v => vein.button(mut v, e, "got", "Saved", .Closed) }
```
- Draw sheets, alerts and menus last, in a full-screen `stack`. A menu opens over `s.system.pressed`,
  the control just tapped, so save that when you open it. `MenuSpec { place: .Beside }` leaves the control in sight, for a menu
  opened with `on_hold`. For what can be done with a row or a picture, `context_menu` keeps its own state: see
  [lists](lists.md).
  What was held stays bright while its menu is up. A `context_menu` around all that is on a `card`, a card of a
  `board.grid` or of a board's column keeps the whole card so; for a ground of your own, call `vein.one_thing(mut v)` first in its box.
  A mouse's right button (or ctrl and the click on a Mac) does what holding does, on rows, cards and anything with a
  `context_menu` or `on_hold`: there is nothing to add. It never presses, and drags nothing but what is zoomed; a
  [container that asks for it](#taps-on-anything-and-a-frame-drawn-over-things) hears it as a click.
  With only a keyboard, Shift+F10, the Menu key or ⌘ Return (Control-Return) opens what can be done with what has the
  focus: a menu that the arrows move through and Escape closes, after which the focus is back where it was. A `list`
  row, a `swipe_row` and a `context_menu` are one stop for the Tab key and do this by themselves. Where the row has
  nothing to press, Return alone opens it too. A `context_menu` in a swipe row makes one menu: its own lines, then
  the row's actions that it does not already say.
  `vein.menu(mut v, e, key, actions, from, send)` is SwiftUI's `Menu`, opening at the button that was tapped, and
  `MenuSpec { place: .On }` opens on a button that was held, its top just above it, as iOS does. With the keyboard, Down
  goes into an open menu and the arrows go from line to line.
  A menu opens under its button, or above it where there is more room, and is as wide as its longest line.
  `Action { divider: true, ... }` draws a line above a choice, and `header: "Exercises"` titles the part it starts.
- **Options** come last, in a struct with defaults: what a control is about, what it is now, what happens, then how it
  looks. `IconSpec` gives an `icon_button`'s symbol a size and a color of its own, and `PickerSpec` segments a height
  and text size of their own (a small one beside a card's title), or `.Rows` for one row per choice.
- **A choice from a menu** in a list is a row that ends so: `vein.row` with `value` and `ends: .Menu`, and a `menu`.
- A `SheetBar` can put a sheet aside with a symbol (`cancel_symbol: "chevron.down"`), and have a filled confirm
  (`prominent: true`) that is faint and dead until it can be used (`disabled: true`).
- A body that opens with a large title of its own gives the bar `collapses: 44.0`: the bar shows `title` only once
  the body has scrolled that far.
- **Open at a row**: `v.reveal()`, called first in the row's body, scrolls the scroll view around it so the row is in
  the middle, once: a long list of choices opens at the chosen one. It does so again when the page or sheet is opened
  again, or when the `turn` you give it changes. `align: ui.ScrollAlign.Nearest` moves only as far as it must.
- A sheet over a sheet: give the one on top `stacked: true`, and the one under it `covered: true` while it is there.
  The top one stands a little lower with no grabber, and the one under draws back and darkens behind it.
- **A head over the page**: a `vein.head` said in a sheet's body stays over the page, which scrolls under it. With `hangs: 98.0`, the points the head is high, it hangs over the page instead: the page starts
  below it and passes under it and the grabber. A list in such a page gives the same height plus 10.5 as `pin_top`, so
  that `scroll_to` lands below the head. A screen reader still comes to the head first. For another part that is
  declared late only to be drawn on top, `v.reads_first()`, called first in its box, does the same.
- **Open as the app starts**: a sheet, a cover or any other overlay that is open in the first draw is there at once and
  does not come up, so a welcome screen shows nothing of the app under it.
- **A ground of its own**: a cover stands on `theme.colors.background`. Give it an `Env` with another one, such as black
  for photos: `let dark = e` and `dark.theme.colors.background = …`.
- **Parts of a sheet** are said in its body, wherever it suits: `vein.head`, `vein.leading`, `vein.trailing` and
  `vein.foot`. A title of your own, such as a running clock that opens a menu, is a `leading`, with `title` left empty.
  A card keeps a `vein.foot` too, and lays its buttons side by side at its end. A sheet and a screen put what is said in
  a foot one under the other: for two side by side, put `vein.buttons` in it.
- **A body that fills a sheet**: with little in it, a sheet's body is as high as what is seen of the sheet at the
  height it is at, so `v.col("page", ui.Box { h: .Fill, justify: .End })` stands its contents just over the foot, and
  `.Center`, or a spacer of `.Fill` on each side, puts them in the middle. It scrolls once there is more. A `.Fit`
  sheet, and a large window's unless it is `.Large`, is as high as what is in it, so there is no room left to fill.
- **A chat in a sheet**: a `chat.composer` in `vein.foot`. What scrolls fades out above the box, however far it grows,
  and `vein.sheet_foot_h(mut v, key, guess)` says how tall the foot turned out where the page has to know. A key back to
  the newest message lies over the foot: a box of no height before the composer, shifted up with `v.shift`.
- **A foot with margins of its own** says `SheetBar { own_foot: true }`. One that lies over the end of a body seen to go
  on under it, such as a tray, gives its height as `floats`.

```blood
vein.sheet(mut v, e, "run", s.open, vein.SheetBar { cancel: "Minimize", done: "Finish" }, { t => .Sheet(t) }) { mut v =>
    vein.leading(mut v) { mut v => vein.span(mut v, e, "clock", "12:04", .Title2, .Primary) }
    vein.trailing(mut v) { mut v => vein.icon_button(mut v, e, "more", "More", "ellipsis", .More) }
    summary(mut v) }
```
- **Several buttons as one** in a page's or a sheet's bar: `vein.bar_group(mut v, e, "tools", 2) { mut v, move e => ... }`
  puts them on one ground, each a `vein.bar_item(mut v, e, "share", "Share", "square.and.arrow.up", .Share)`.
- **A head of your own in a sheet**, such as a search field over the list: `vein.head`. Leave its
  `SheetBar` empty and draw a `vein.sheet_bar` in the head where you want the bar.
- **A bar of your own over a page**: `vein.scroll_edge` is the edge that Vein's own bars have over what scrolls under
  them. Give it the key of the page as `under` and it comes in as the page goes under the bar;
  [The edge](styling.md#the-edge) says how it looks and how to change it.
- A field's `holds: .Decimal` (or `.Number`, `.Email`, `.Url`, `.Phone`) picks the keyboard on iPhone, Android
  and in a phone's browser. It doesn't limit what can be typed: check the text yourself. [Forms](#forms) has the rest.
- A component of your own is a function that takes a `body` and draws it inside `vein`'s parts:
  [A component of your own](#a-component-of-your-own). Write `@inline` over it: a function without that cannot be
  given a closure that holds another one, and `v.col(..) { mut v => .. }` is one ("closure is second-class").
  One closure can also hold too much: a function may expand at most 256 calls that take a closure, and each component
  is several, so about 40 sections written in one closure stop the build with "takes a block and reaches itself". Put
  groups of them in functions of their own.

A closure that keeps what it is given says so: `vein.text_field(mut v, e, "name", "Name", s.name) { move x => .Name(x) }`.

## Headers, tabs and the button between them

A page's header is a title and whatever you put at its two ends. The large title scrolls with the page, and as it goes
under the bar the small one comes in with it, as far as the finger has come, with no `draw`. A page pulled past its top
grows its large title a little. When a page is pushed or swiped back, the header of the one fades into the header of the
other where it stands. A screen reader reads the bar first, with its way back, and hears the title as a heading.

```blood
vein.screen(mut v, e, "today", vein.Bar { title: "Today", subtitle: "Friday" }) { mut v =>
    vein.leading(mut v) { mut v => vein.icon_button(mut v, e, "me", "Profile", "person", .Profile) }
    vein.trailing(mut v) { mut v =>
        vein.bar_chip(mut v, e, "streak", "6 days in a row", .Streak) { mut v, move e =>
            vein.image(mut v, e, "flame", "flame", 18.0, .Orange)
            vein.span(mut v, e, "days", "6", .Headline, .Primary)
        }
        vein.bar_group(mut v, e, "tools", 2) { mut v, move e =>
            vein.bar_item(mut v, e, "calendar", "Calendar", "calendar", .Calendar)
            vein.bar_item(mut v, e, "more", "More", "ellipsis", .Menu(true))
        } }
    ... }
```

| In the bar | |
|---|---|
| `icon_button` | One button |
| `bar_group` and `bar_item` | Several in one, for things that belong together |
| `bar_chip` | A button around anything you draw |
| `button`, small | A word, such as "Edit" |

In a bar a `button` has the corners of the keys beside it, so a sheet's Done matches its way back.

- `screen` is a page with only a title, and `navigation` adds
  what `Bar` does by itself: `back`, `action`, and `refresh` for a page that is pulled down.
- `large: false` keeps the title small, and `scrolls: false` gives the body the room under the bar, for a map or a chat.
- `hero_navigation` begins the page with a hero, such as a dish's photo, a product's pictures or a place's map: as wide
  as the page, reaching under the header, with the header's buttons on it and the large title under it. The header takes
  its own ground once the hero has scrolled under it. A pull stretches it (not with Reduce Motion), and it takes at most
  45 % of the window's height. The Gallery's **Lists** tab has one, "Hero".
- For a header that looks nothing like Vein's, `vein.bare.header` is the header without a look: it keeps the way back,
  the pull that refreshes, the title's handover to the scroll and the fade between pages, and takes the page's
  `vein.leading` and `vein.trailing` ([behaviour.md](behaviour.md#the-header-of-a-page)).
- `View.scroll_pull` is how far a page is pulled past its top, and `View.scroll_past` how far it has scrolled from its
  top, or with `foot: true` how far it has still to go, both for a `View.follow` of your own.

`tab_view` floats the tabs over the page. Each keeps its place, with its name under its icon (no names where one would
be too small to read), and a short rule runs to the chosen one. A finger can also slide along the bar. A `vein.leading` or `vein.trailing` said in its body stands beside the bar, such as the one
thing the app is for. With `shape: vein.Shape { tab_joined: true }` in the theme they stand on one ground with the bar,
as keys of it:

```blood
let tabs = [vein.Tab { words: "Today", symbol: "sun.max" }, vein.Tab { words: "Beds", symbol: "leaf", badge: "2" }]
vein.tab_view(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }) { mut v =>
    vein.trailing(mut v) { mut v => vein.action_button(mut v, e, "add", "Add", "plus", .Menu(!s.menu), vein.ActionSpec { labelled: false, open: s.menu }) }
    s.page(mut v, e.above_tabs()) }
```

In a window 900 points wide or more, and more than 500 high, such as an iPad on its side or a desktop window, the places
stand down the left as a sidebar and the screen lies beside them. `badge` stands at the end of its place, what is said
`leading` and `trailing` stands under the places, and a `bottom_accessory` stays under the page. The screen is the same
one: dragging a window wider or turning an iPad keeps where it is scrolled to and what is typed. `e.above_tabs()` leaves
no room there, so your app says nothing. `shape: vein.Shape { tab_beside: false }` keeps the bar. A phone on its side
is wide too, but low, and keeps the bar. The window's size comes with `s.system.follow`, as in every new app.

For a bar that looks nothing like Vein's, `vein.bare.tabs` is the bar without a look. You give it the box and draw two
things in it: `t.mark`, a box that goes to the chosen place and stretches on its way, and `t.places`, each told how it
is (`p.on`, and `p.at` and `p.press` for a `View.follow`). What should change as the mark gets to a place, such as the
color of its name, goes in `p.reached`, and what it looks like without the mark in `p.unreached`. It does the rest, as
`tab_view` does, with no `draw` while the mark moves:

```blood
vein.bare.tabs(mut v, e, "tabs", ui.Box { h: .Fixed(56.0) }, tabs, s.tab, { i => .Tab(i) }) { mut v, move t =>
    let ink = v.style(ui.Style { bg: .Some(e.color(.Primary)), radius: 1.0, pad: ui.Insets.zero() })
    t.mark(mut v, 16.0, 2.0, ink) { mut v => }
    t.places(mut v, e, tabs) { mut v, move p, i =>
        v.stack("name", ui.Box { h: .Fill }) { mut v =>
            p.unreached(mut v) { mut v => vein.text(mut v, e, "rest", tabs[i].words, .Caption, .Secondary) }
            p.reached(mut v) { mut v => vein.text(mut v, e, "chosen", tabs[i].words, .Caption, .Primary) }
        }
    }
}
```

To keep Vein's places inside a ground of your own, call `vein.tab_view_look(mut v, e, tabs, t)` in that block. The
Gallery's "Tab bars" page ([tab_bars.blood](../gallery/tab_bars.blood)) does, and draws a well and a pill of ink too.

Where the stack of pages stands decides what a pushed page does with the bar. All three follow the finger that swipes
back, and your app says nothing about the movement:

| You write | The bar |
| --- | --- |
| The `tab_view` in the root of a `navigation_stack` | goes with the root: every page comes in over it |
| A `navigation_stack` inside a tab | stays, also over the pages |
| The same, and a page drawn with `e.over_tabs()` | sinks, with the `bottom_accessory`, as that page comes in, and rises on the way back |

A page under the one on top keeps its place. One pushed again, after going back, starts at its top.

The last word of `action_button` says whether what it opens is open: the plus is a cross meanwhile. Without tabs,
`ActionSpec { floats: true }` puts the same button in the corner.

Android's Back gesture and VoiceOver's two-finger scrub press the way out of what is on the screen. The headers, sheets,
menus and dialogs here mark their own. A back or close button that you draw says so itself, just before it, and is found
by that whatever its words are and in whatever language:

```blood
v.way_out(.Back)
vein.icon_button(mut v, e, "back", "Back", "chevron.backward", .Leave)
```

`.Back` leaves a page. `.Dismiss` closes what lies on top, and comes first.

A sheet, a menu or a dialog that comes up takes a screen reader to its title, or else to its first words, and when it
goes, back to what was pressed to open it. `v.describe_dialog()` makes a box of your own one. On the web this happens
only for someone who pressed with the screen reader, so that nothing moves the focus under a mouse or a keyboard.

Blood's own calls for a screen reader say more of the thing declared last, or of a box when called first in it:
`describe_live_polite` has what it says spoken when that changes, `request_a11y_focus` moves the screen reader to it,
`describe_traversal` sets its place among its neighbours, and `describe_range` says how far along it is. For a thing
that goes up and down there is `v.adjusts`. An iPhone, Android and the web act on these.

A Mac app is built with the iPhone's host, and macOS hands what an iPhone would be told to a Mac's screen reader:
the words and roles, whether a thing is on, selected or disabled, a slider's steps, a row's actions, what is
announced, and a page up or down. In the single-line field being typed in, it also reads the caret and the selection;
in a longer editor it reads the words only. This is checked by reading the app from outside
(`scripts/test/mac-reader.swift`), not yet with VoiceOver on, so where its cursor goes of its own accord is not known.

Something with steps of its own, such as a browser, a wizard in a sheet or pages inside a menu, says what the way back
does while there is a step to go back. It is one call for Android's Back, Escape on a computer and VoiceOver's scrub:

```blood
if s.step > 0 { v.on_back(.Earlier) }
```

Declare it anywhere in the pushed page or in what the layer shows. The topmost one wins: nothing under a sheet, a menu
or a dialog has a say while it is up. Without it the way back closes the layer or leaves the page as ever, and a pushed
page follows Android's predictive back only then. `webview.Browser` and the command palette declare their own.

Two pages, the second pushed over the first:

```blood
pub enum Msg { Open, Back }

pub struct App {
    path: vein.Path<u64> = vein.Path<u64> {}
    /// Dark mode, text size, the time and more, kept up to date for you.
    system: vein.System = vein.System {}
}

// in screen, after `let e = s.system.env(look())`
vein.navigation_stack(mut v, e, "home", s.path, .Back, { mut v =>
    vein.navigation(mut v, e, "home", vein.Bar { title: "Home" }, { _t => .Open }) { mut v =>
        vein.button(mut v, e, "open", "Second page", .Open)
    }
}) { mut v, _level =>
    vein.navigation(mut v, e, "second", vein.Bar { title: "Second", back: true }, { _t => .Back }) { mut v =>
        vein.section(mut v, e, "next", "Second page", "") { mut v =>
            vein.text(mut v, e, "hello", "Hello from the second page.", .Body, .Secondary)
        }
    }
}

// in update
.Open => s.path.push(1)
.Back => { let _ = s.path.pop() }
```

`s.path` holds the pages over the first, newest last: `push` adds one and `pop` takes it off, and `path.at(level)` is the
one at a level above the first. The first closure draws the first page; the second draws the page at each level, each
with a `navigation` (or `screen`) of its own. The bar's back button and a swipe from the left edge send `back`: here
`.Back`. Right to left the swipe comes from the right edge, and the pages move the other way.

## Addresses

One line in `draw` gives an app's pages addresses, so that on the web the address bar, Back, Forward, reload and a
pasted link work:

```blood
vein.addresses(mut v, s.here()) { a => .Go(Place.place(a)) }
```

`here` is the place the person is looking at, and the app's `on` shows the place that `.Go` carries: it picks the tab,
sets that tab's stack, opens the sheet. Do it so that going to where the app already is changes nothing. The places are
an enum that implements `vein.Address`:

```blood
@derive(Eq)
pub enum Place { Recipes, Recipe(u64), Search(str), Lost(vein.Link) }

impl vein.Address for Place {
    fn address(p: Self) -> vein.Link {
        match p {
            .Recipes => vein.link([])
            .Recipe(n) => vein.link(["recipes", "$n"])
            .Search(words) => vein.link(["search"]).query("q", words.clone())
            .Lost(link) => link.clone()
        }
    }
    fn place(a: vein.At) -> Self {
        if a.is("") { return .Recipes }
        if a.is("search") { return .Search(a.query("q") ?? "") }
        if a.under("recipes") is .Some(rest) && rest.number() is .Some(n) { return .Recipe(n) }
        .Lost(a.link())
    }
}
```

- **Writing.** `vein.link(["recipes", name])` takes any words as parts, also "", "/" or "..", and encodes them;
  `.query("q", words)` adds to the query. `title` is what the browser calls the page; the app's name if you leave it.
- **Reading.** `a.is("settings")` is the whole address, `a.is("")` the first page. `a.under("recipes")` is what follows,
  and there `rest.number()` is a number and `rest.word()` any words. `a.query("q")` is from the query.
- **Unknown addresses** are a place of yours: keep `a.link()` in it and the browser goes on showing what was typed, or
  show your first page and the address becomes its own.
- **A link is a stranger's.** Anybody can write one and send it. Take its numbers and words as untrusted, and let what
  it opens only show: never delete, pay or sign somebody in because of an address. One that is too long or not well
  formed matches nothing, so it ends at your unknown place.
- **Going elsewhere.** A new place gets an entry of its own when the person did something just before. When they did
  not (a session that ran out), when only the query changed, or when the app shows another place than the one asked for
  (not signed in), it takes the old entry's place, so Back never bounces. Going back inside the app goes back in the
  browser too, and a page still in a `navigation_stack` is found as it was left.
- **Back and what is open.** While a sheet, a menu or anything with a Dismiss button is up, or `v.on_back` is declared,
  the browser's Back takes that step and the address stays. A sheet with an address of its own is closed the same way.
- **A reload** shows the address's place. The site's own address, opened anew, shows the app as it was left.
- **The server** has to answer every path with the page. `vein dev` and `vein serve` do, Cloudflare Pages does by
  itself, and `vein build web` writes `_redirects` for Netlify. For GitHub Pages say `"github_pages": true` in app.json:
  it writes `404.html`, which works, with that status. In a subfolder of a site, say `"web_base": "/app/"`.
- **Sharing.** `s.here().address().on("example.com")` is the whole link, for `share.link` or the clipboard.
- **Testing.** `p.open_address(app, "/recipes/5")`, `p.address()`, `p.browser_back(app)`, `p.history()` and, for a
  phone, `p.open_link(app, url, ["example.com"], ["myapp"])`;
  `testing.round_trips(places, { a => Place.place(a) })` is "" when every place comes back from its address, and else the
  first address that does not. The Gallery's own are in `gallery/addresses.blood`.
- **Phones** open them too, with nothing more to write: a link to a site in "domains", or with a scheme in "links"
  (`app.json`), whether it started the app or found it running ([from app.json to a check that it works](links.md)).
  A link that reaches you another way, such as in a scanned code, is read with `vein.At.read("/recipes/5")`, or a whole
  one with `vein.At.from_url(url, ["example.com"], ["myapp"])`, which is `.None` for another site or scheme.

## A bar of your own over the tabs

`bottom_accessory` floats a bar over the foot of the screen, for something that goes on while the person does other
things: what is playing, a timer, an order on its way. It springs up while `shown`, leaves the way it came, is out of
the way while the keyboard is up, and sinks with the tab bar as a page covers it. The bar is the tab bar's own surface
with whatever you draw on it, and `content` brings its own padding and its own taps.

The page's soft fade at the foot begins at it and is whole from its middle down, so nothing of the page can be read
between it and the tabs. It is `Theme.edge` as the tab bar has it (`Theme.only(.TabBar, ..)`).

This one shows what is under way, with its steps counted and a clock that runs by itself:

```blood
pub enum Cooking { Tab(u64), OpenRecipe }

pub struct Kitchen { tab: u64, cooking: bool, dish: str, ready: f64, step: u64 }

pub fn screen(mut v: ui.View<Cooking>, e: vein.Env, s: Kitchen) {
    vein.tab_view(mut v, e, "tabs", [vein.Tab { words: "Cook", symbol: "flame" }], s.tab, { i => .Tab(i) }) { mut v =>
        vein.bottom_accessory(mut v, e.above_tabs(), "cooking", s.cooking, { mut v => under_way(mut v, e, "Simmering", s.dish.clone(), "", .Some(.Down(s.ready)), s.step, 6, .OpenRecipe) }) { mut v, move e => page(mut v, e, s) }
    }
}

pub fn under_way<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, label: str, title: str, figure: str, clock: Option<ui.Ticking>, done: u64, of: u64, move open: Msg) {
    let count = e.fill("{done} of {of} done", [("done", e.whole(done.to_f64())), ("of", e.whole(of.to_f64()))])
    let said = if figure == "" { "$label, $title, $count" } else { "$label, $title, $figure, $count" }
    let r = e.theme.shape.bar
    let round = v.style(ui.Style { corners: e.corners(r), radius: r, pad: ui.Insets.zero() })
    vein.pressable(mut v, e, "open", said, ui.Box { w: .Fill, pad: ui.Insets.xy(18.0, e.theme.space.item), style: round }, move open) { mut v, _down =>
        v.col("in", ui.Box { w: .Fill, gap: e.space(.Near) }) { mut v =>
            v.decorative()
            v.row("top", ui.Box { w: .Fill, align: .Center, gap: e.space(.Item) }) { mut v =>
                v.col("words", ui.Box { w: .Fill, gap: e.space(.Lines) }) { mut v =>
                    bar_line(mut v, e, "label", label.clone(), e.theme.text.caption, ui.FACE_REGULAR, .Secondary)
                    bar_line(mut v, e, "title", title.clone(), e.theme.text.subheadline, ui.FACE_SEMIBOLD, .Primary)
                }
                v.col("figures", ui.Box { w: .Hug, gap: e.space(.Lines), align: .End }) { mut v =>
                    // Its digits roll as they change.
                    if figure != "" { vein.span(mut v, e, "figure", figure.clone(), .Headline, .Tint); v.transition(e.theme.text_motion.numbers) }
                    if clock is .Some(at) { vein.ticking(mut v, e, "clock", at, .Footnote, .Secondary) }
                }
            }
            vein.progress_parts(mut v, e, "steps", "", done.to_f64().to_f32() / of.to_f64().to_f32(), of, true)
        }
    }
}

// One line of words on the bar, cut short with "…" where the room ends.
priv fn bar_line<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, size: f32, weight: u8, ink: vein.Ink) {
    let st = v.style(ui.Style { font: e.type_at(e.pt(size), weight, .Left), color: .Some(e.color(ink)), pad: ui.Insets.zero() })
    v.text_box(key, words, .Fill, .Fixed(e.pt(size) * 1.3), st)
}
```

Give your pages the `Env` that `bottom_accessory` hands you. It keeps the end of a page clear of the bar, also through a
page's own `above_tabs()`. Without tabs, pass your plain `e`. For a menu on a held finger, put `vein.context_menu` round
what you draw. For a bar of its own colors, hand `bottom_accessory` an `Env` with them and give your pages your own with
only its `look.safe`.

## Rows

A row of a list is `vein.row`. In a `section` it is a row of the card. Say what it shows and what a tap sends; leave out
the rest.

```blood
vein.section(mut v, e, "network", "Network", "") { mut v =>
    vein.row(mut v, e, "wifi", vein.Row { title: "Wi-Fi", value: "Home", tap: .Some(.Wifi), ends: .Arrow })
    vein.row(mut v, e, "version", vein.Row { title: "Version", value: "2.4" })
}
```

- `title` is all that has to be said. `caption` is a quieter line under it, `detail` a line of small things (`.Words`,
  `.Symbol`, `.Mark` for a colored letter and its value, `.Code` for a command on a line of its own), `picture` a
  `.Symbol`, `.Image` or `.Letters`, and `value` what stands at the end. Where the value does not fit beside the words,
  it stands under them.
- Without a `tap` the row is not pressed. `ends` says how it ends: `.Arrow` to another screen, `.Menu` for a list to
  choose from, `.Open(open)` for rows under it, `.Button` after a button of your own.
- `actions` are swiped to, held for a menu, or chosen with a screen reader.
- A screen reader hears a pressed row as one button, with its title, caption, details and value.

`row_with` draws something of your own at the end: a switch, a badge, a button. It stays a thing of its own to a
finger, a screen reader and the keyboard.

```blood
vein.row_with(mut v, e, "sound", vein.Row { title: "Sound effects", picture: .Symbol("speaker.wave.2") }) { mut v =>
    vein.toggle(mut v, e, "on", "Sound effects", s.sound, { on => .Sound(on) }, true)
}
```

For content of your own, `cell` is the place of a row: the room around it, the line above it, the press, the arrow and
the actions. It reads the words in it, unless you give it `said`, and a button inside still works by itself.

```blood
vein.cell(mut v, e, "trend", vein.Cell { tap: .Some(.Trend), hint: "Opens the trend", ends: .Arrow }) { mut v =>
    vein.span(mut v, e, "name", "Weight", .Body, .Primary)
    vein.spacer(mut v)
    vein.span(mut v, e, "value", "82 kg", .Body, .Secondary)
}
```

**Rows that open.** A row with `ends: .Open(open)` and an `unfold` under it. A `section` inside the `unfold` sets its
rows a step in, in the same card.

```blood
vein.row(mut v, e, "advanced", vein.Row { title: "Advanced", tap: .Some(.Advanced), ends: .Open(s.advanced) })
vein.unfold(mut v, e, "advanced.inside", s.advanced) { mut v =>
    vein.section(mut v, e, "rows", "", "") { mut v =>
        vein.row(mut v, e, "model", vein.Row { title: "Model", value: "Small" })
    }
}
```

**A heading with a button** is `heading_with`: what you draw in its block stands at the heading's end, as "See all",
"Edit" or two buttons. Where the two do not fit side by side, at large text or on a narrow screen, the end goes under
the heading, and the card still stands close under both.

```blood
vein.heading_with(mut v, e, "agent", "Control with an agent") { mut v =>
    vein.button(mut v, e, "install", "Install", .Install, vein.ButtonSpec { style: .Bordered, size: .Small })
}
vein.section(mut v, e, "rows", "", "") { mut v => agent_rows(mut v, e) }
```

**A heading that opens** what is under it is a `cell` with a heading in it.

```blood
vein.cell(mut v, e, "more", vein.Cell { tap: .Some(.More), ends: .Open(s.more) }) { mut v =>
    vein.heading(mut v, e, "words", "More")
}
vein.unfold(mut v, e, "more.inside", s.more) { mut v =>
    vein.section(mut v, e, "rows", "", "") { mut v => more_rows(mut v, e) }
}
```

## Cards and what stands on a page

Each of these fills the width it is given and fits a phone 320 points wide with large text. The Gallery's **Components**
page shows them all, on a stage you can drag narrower.

```blood
vein.card(mut v, e, "plan", vein.CardSpec { title: "This week", symbol: "calendar" }) { mut v =>
    vein.text(mut v, e, "about", "Three runs and a long ride.", .Body, .Secondary)
    vein.foot(mut v) { mut v => vein.button(mut v, e, "go", "Start", .Start, vein.ButtonSpec { style: .Prominent }) }
}
```

- `card_head(e, spec) { actions }`, first in a card with `CardSpec {}`, is a head with actions at its end. `card_link` is a card that is one button: give it the words a screen
  reader says.
- A `board.grid` with `bare` cards takes these as they are.

```blood
let today = [vein.Stat { name: "Steps", value: e.whole(8240.0), change: "+12%", news: .Good }, vein.Stat { name: "Sleep", value: "7.4", unit: "h" }]
vein.tiles(mut v, e, "today", today.len(), 150.0) { mut v, i => vein.stat(mut v, e, "stat", today[i]) { mut _v, _wide => () } }
```

- A `stat` is one number on a card's ground. It rolls to a new value, and a screen reader reads it with its name. What
  its block draws goes under it, such as a [chart](#charts) as wide as it is told. `stat_link` is a button.
- `tiles` is any blocks in as many columns as fit where they are, never narrower than the points you give.

```blood
let folds: Vec<vein.Fold> = [vein.Fold { title: "Delivery", detail: "Tomorrow" }, vein.Fold { title: "Payment" }]
vein.accordion(mut v, e, "order", folds, s.open, { i => .Open(i) }) { mut v, i =>
    vein.text(mut v, e, "inside", if i == 0 { "To your door." } else { "Card ending 4242." }, .Body, .Secondary)
}
```

One head is open at a time. It sends the head to open, or `.None` for the one that was open. For heads that open on
their own, use [rows that open](#rows).

```blood
vein.unfold(mut v, e, "answers", s.replying) { mut v =>
    vein.button(mut v, e, "yes", "Yes", .Answer)
}
```

`unfold` is the opening alone, under a head of your own: the answers under a message, the rest of a long text. It is as
high as it is open, what follows moves with it, and nothing of it is there while it is shut. rows that
open and `accordion` are made of it.

```blood
vein.callout(mut v, e, "trial", "Your trial ends on Friday.", vein.CalloutSpec { kind: .Warning }) { mut v =>
    vein.button(mut v, e, "keep", "Keep it", .Keep, vein.ButtonSpec { style: .Bordered, size: .Small })
}
```

The kinds are `.Note`, `.Good`, `.Warning` and `.Error`. A screen reader says the kind of a warning and of an error, and
says an error as soon as it appears. `close` gives it a cross.

```blood
vein.description_list(mut v, e, "order", [vein.Entry { name: "Order", value: "#4821" }, vein.Entry { name: "Paid with", value: "Card ending 4242" }])
```

Names and values stand side by side from 440 points of width, and each value under its name below that.
A line with something at its end, such as a `copy_button`, is a row: `row_with`.

`content_unavailable_with` is the empty state with something to do about it, and `small: true` for one inside a card.
On a page, an empty state that is not `small` stands in the middle of what is left under what is over it, with all that
is declared after it, so a button stays under its words. `v.middles_rest()` does the same for the box of your own that
was just closed, and what follows it in its column.

## Choosing, waiting and finding the way

The Gallery's **Components** page shows each of these too.

```blood
vein.combobox(mut v, e, "city", vein.ComboSpec { label: "City", hint: "Type a city" }, s.city, ["Lisbon", "London", "Porto"], { move t => .City(t) })
// in `on`:  .City(t) => s.city.follow(t)
```

A `combobox` suggests from your list as you type and takes other words too. Its state is a `Combobox` you keep:
`s.city.text` is what the box says. The list floats at the field, with words that begin with what you typed first. A
press picks a suggestion, and so do the arrow keys and Return. A press outside, Escape and the chevron put it away.

```blood
s.toasts.add(vein.Notice { words: "Note deleted", undo: .Some(id) })   // in `on`, where it is removed
vein.toasts(mut v, e, "toasts", s.toasts, { move t => .Toasts(t) })    // once, anywhere in `draw`
// in `on`:  .Toasts(t) => if s.toasts.follow(t) is .Some(id) { s.restore(id) }
```

`toasts` shows one `Notice` at a time and the next as it leaves. One with a number in `undo` offers Undo, and
`Toasts.follow` hands the number back when it is chosen. For a single message with a state of your own, use `toast`.

A toast stands above the bar of a `tab_view` and a `bottom_accessory`, wherever it is declared, and glides down as they
leave for a page that wants the whole screen, or as a sheet, a cover or a dialog at the foot lies over them. For
something of your own that floats at the foot beside those bars, `vein.over_foot(v, e)` is the height to keep clear.

```blood
vein.section(mut v, e, "coming", "", "") { mut v => for i in 0..3 { vein.skeleton_row(mut v, e, "coming $i") } }
vein.skeleton_card(mut v, e, "plan")
```

`skeleton_row` and `skeleton_card` have the shape of a row and of a card that are on their way. `skeleton` is lines of
text, and `placeholder` one bar of any size.

```blood
vein.breadcrumb(mut v, e, "path", ["Library", "Recipes", "Soups"], s.path, { move t => .Path(t) })
// in `on`:  .Path(t) => if s.path.follow(t, s.system.pressed) is .Some(i) { s.up_to(i) }
vein.pagination(mut v, e, "pages", s.page, 20, { i => .Page(i) })
```

A `breadcrumb` that does not fit shows as many steps from the end as do, and "…" opens a menu of the others. Where
not even two fit, it is one button up a step and the name of where you are.
`pagination` counts pages from 0. It shows their numbers where there is room, and "Page 3 of 20" between two arrows
where there is not.

```blood
vein.avatar_group(mut v, e, "team", [vein.Member { name: "Ann Lee" }, vein.Member { name: "Bo Cruz" }])
```

`avatar_group` overlaps round pictures, four of them unless you say otherwise, then how many more there are.

```blood
let others: Vec<vein.Action> = [vein.Action { words: "Save as…" }, vein.Action { words: "Save a copy" }]
vein.split_button(mut v, e, "save", "Save", .Save, s.save, others, { move t => .SaveMenu(t) }, vein.ButtonSpec { style: .Prominent })
// in `on`:  .SaveMenu(t) => if s.save.follow(t, s.system.pressed) is .Some(i) { s.save_as(i) }
```

A `split_button` does the usual thing on a press of its words, and its arrow opens the others as a menu.
`SplitButton.follow` hands back which of them was chosen. `ButtonSpec.bare` makes any button show its symbol alone,
with the words for a screen reader.

```blood
vein.panes(mut v, e, "editor", vein.PanesSpec { start: 240.0 }, s.editor, { t => .Editor(t) }, { mut v, e => files(mut v, e) }, { mut v, e => text(mut v, e) })
// in `on`:  .Editor(t) => s.editor.follow(t)
```

`panes` puts two things side by side with a divider a person drags. The arrow keys move it too, and a double click or
Return puts it back where it started. Right to left the first one stands at the right. For a divider of your own, see
[A divider](behaviour.md#a-divider). `s.editor.size` is how wide the first one was left: save it to bring it back. Where
there is no room for `min` and `other` side by side, one lies over the other. `PanesSpec.below` puts the second one under the first instead, and
`start`, `min` and `other` are then heights.

```blood
vein.tree(mut v, e, "files", s.items, s.files, { t => .Files(t) })
// in `on`:  .Files(t) => if s.files.follow(t, s.items) is .Some(id) { s.open_file(id) }
```

A `tree` takes its lines as a list of `TreeItem`, each folder followed by what it holds, one deeper. A press opens
and closes a folder, and the arrow keys work as in Finder. `follow` hands back the id of a file that was pressed;
`s.files.chosen` is the line the arrows are on, `set_open` opens a folder for you, and `opened_tree` is a tree
that starts with folders open. It is a `list`, so only what
is near the screen is drawn, and it is as tall as its lines: put it in a `scroll`, `navigation`, `sheet` or `form`.

```blood
vein.editable_tree(mut v, e, "files", s.items, s.files, { move t => .Files(t) })
// in `on`:  .Files(t) => if s.files.edit(t, mut s.items) is .Some(news) { s.keep(news) }
```

An `editable_tree` is one a person changes. Holding a line and carrying it puts it into a folder; holding and letting
go, a click with the other button or F2 writes its name in place, Return keeps it and Escape does not. With the
keyboard `opt` and the arrows left and right move the chosen line into the folder above or out of its own, and a screen
reader has "Rename", "Move to …" and "Move out" on it. `Tree.edit` renames and moves the lines in your list itself,
and says what was done. `TreeSpec` leaves either out.

```blood
vein.pager(mut v, e, "tips", 4, s.tip, vein.Pages { height: 160.0, peek: 24.0 }, { i => .Tip(i) }) { mut v, i => tip(mut v, e, i) }
// in `on`:  .Tip(i) => s.tip = i
```

A `pager` shows one page at a time, turned by a finger, two fingers on a trackpad, a wheel that goes sideways, the
arrow keys or the arrows a mouse gets at its sides; a finger or a wheel going up or down scrolls the page it is on. A
screen reader comes to each page in turn, and the pages follow. `peek` lets the next one show at the side, which says
there is more.
`arrows: false` leaves the mouse's arrows out, and `said` is what a screen reader says for the page shown, in place of
"Page 2 of 4": the week strip is a pager of weeks. Only the pages in sight are drawn, so there may be thousands.
`carousel` is the same without your app knowing the page, and without the arrows and keys. For marks of your own under
pages of your own, see [One page of several](behaviour.md#one-page-of-several).

## Cards carried between columns

```blood
board.columns(mut v, e, "plan", s.columns, s.plan, { t => .Plan(t) }, { id => title(id) }, { mut v, e, id => card(mut v, e, id) })
// in `on`:  .Plan(t) => if s.plan.follow(t, mut s.columns) is .Some(id) { s.open_card(id) }
```

`board.columns` is columns of cards: what is to do, what is being done, what is done. It comes with `vein add board`.
Your app keeps the columns, each a `board.Column` with the ids of its cards, and one `board.Board`. Hold a card to lift
it and put it down in any column:
`follow` moves it in your list, and hands back the id of a card that was only pressed. `opt` and the arrow keys move
the card the keyboard is on, and a screen reader has "Move up", "Move down" and "Move to Doing" on each. Where not
every column has `board.Spec.column` of room, one fills the screen, the next peeks in, and a card held at the side turns
to it. Only the cards near the screen are made, as in `vein.list`, so there may be thousands: draw a card from your
state, and do not count on one far down being drawn. Right to left the first column is at the right, and the next one
comes from the left.

## Cards a person lays out

Give the page a board stands on `e.wide_page()`, so that a large window leaves its cards room: see
[how wide a page is](#how-wide-a-page-is).

`board.grid` is a page of cards in an order of the person's own: a home screen, a dashboard. Hold a card until it lifts
and drag it; the others make room, and the page scrolls when the card is held near its top or bottom. While
`arranging`, every card stands free on the page with a key that takes it away, and what is on it takes no touch and
stays as readable as before.

How it moves, without `draw` running for any of it:

- The page starts to stand free from where the finger or the Arrange button is, nearest cards first, with a light that
  passes over them. At rest the light passes again every few seconds.
- A card in the hand rises to the finger, deeper in shadow, and leans as it is pulled along. The others make room, the
  nearest first, and the place it would land in shows as a well with a frame's corners.
- Let go, it flies on as fast as the hand was. A hard throw leans past the edge of the page a little and comes back.
  The phone knocks as it lands, and the cards beside it give a little.
- Of the cards that change rows, those with farthest to go pass over the others, lifted a little.
- A card taken away by its key goes as itself, shrinking and fading, to `tray`; `.Remove` comes once it has gone. One
  that is added comes from the tray.
- With Reduce Motion everything is where it belongs at once.

```blood
pub enum Msg { Cards(board.Event) }

pub fn home(mut v: ui.View<Msg>, e: vein.Env, order: Vec<u64>, half: bool, arranging: bool) {
    let cards: Vec<board.Card> = [board.Card { id, wide: id == 0 && !half, label: card_name(id), resizes: id == 0 } for id in order]
    board.grid(mut v, e, "home", board.Grid { cards, arranging }, { x => .Cards(x) }) { mut v, at =>
        vein.text(mut v, e, "name", card_name(at.id), .Headline, .Primary)
    }
}

pub fn card_name(id: u64) -> str { match id { 0 => "Energy", 1 => "Protein", _ => "Water" } }

pub fn moved(mut order: Vec<u64>, mut half: bool, x: board.Event) {
    match x {
        .Move(from, to) => vein.move_item(mut order, from, to)
        .Remove(i) => { try { let _ = order.remove(i)? } catch { NotFound {} => () } }
        .Resize(i) => if order[i] == 0 { half = !half }
    }
}
```

- Your app keeps the order, as cards with an `id` of their own, and whether it is arranged. Offer a way back for the
  cards that were taken away.
- A `wide` card takes two columns where the others take one. A phone has two columns; a wider window has as many of
  `theme.size.card_min` points as fit, so more cards stand side by side. See [columns, rows and spans](#columns-rows-and-spans).
- A card is as tall as what is on it, and a row as tall as its tallest. In a grid of two columns, such as a phone's, a
  lone card at the end of a row stretches across, except while the page is arranged. In a wider grid it keeps its width:
  give it `wide` or `across` where it should be wider.
- A card that `resizes` has a handle on its corner while the page is arranged. Pull it out to grow, in to shrink: past
  a short way the others make room for the other size and the phone ticks, and letting go there asks for it. A tap does
  the same, and so does a screen reader. You get `.Resize`, once: give the card its other size, `wide` or what is on
  it. It ticks when it gets there. `grows` says which way the corner is pulled where `wide` does not tell, as for a half
  card that only gets taller. While arranged, such a card is at least 76 points tall. Offer the same in its
  `context_menu`.
- `tray` is where cards that are taken away go, such as a row of those that are off: give it that box's `v.scope_id()`.
  Without one, or while that box is not on the page, a card shrinks and fades where it stands.
- The key tells you twice: `.Move(i, i)` as it is tapped, which changes nothing, and `.Remove(i)` once the card is out
  of sight. With Reduce Motion, and in a test without `p.animations()`, `.Remove(i)` comes with the tap, alone. A card
  you keep in `cards` comes back. One your app takes out by itself, from a menu of the card, say, is
  just gone, and the others close up.
- With `bare`, your body draws the whole card, ground and padding, `at.w` wide and as tall as it likes: for photos and
  coloured cards. Round it with `e.theme.shape.card`, which the shadows and frames follow.
- With the keyboard on a card, Option and an arrow move it.
- The look is the theme's: `colors.card` and `tint`, `shape.card`, `shadows.float`, `size.card_mark` and `card_mark_w`
  for the corners, and `parts.card_frame` and `parts.card_place` to draw a card's ground and its landing place with a
  painter of your own.
- Holding a card lifts it, also when the page is not `arranging`. On a card with a `context_menu` of its own the hold
  shows the menu, and a finger that goes on takes the card along ([lists](lists.md#a-menu-where-it-is-held)).
- A card that was let go is caught again by a finger that moves on it while it still flies, with no hold.
- `label` is what VoiceOver calls the card. It offers "Move up" and "Move down" on every card, and says which place
  that is.

### Parts of your own

Your body draws what is on a card. It can draw the rest of the grid too: name a `board.Part` in `Grid.own`, and the body
is asked for that part as well, with `at.part` saying which. The grid keeps what every part does: where it is, how it
moves, what a finger and a screen reader can do with it.

| Part | What it is | Its box |
| --- | --- | --- |
| `.Card` | what is on the card, always yours | the card, inside its padding |
| `.Under` | what the card lies on, with its shadows | the card |
| `.Over` | what shines over it: the edge of a lifted card, the light that passes, the frame of a pulled corner | the card |
| `.Place` | where the card in the hand would land | that place |
| `.Remove` | the key that takes a card away | 44 points at its top corner, where the words end |
| `.Resize` | the handle on its corner | 44 points at its bottom corner there |

`at` also says how the card is, with the names of `vein.bare.State`: `lifted`, `pressed`, `focused`, `disabled`,
`settling` (let go and not there yet), `editing` (the page is arranged), `armed` (its handle is pulled far enough),
`wide`, `mirrored` (right to left: the key is at the card's left and the handle at its bottom left), and its size `w`
and `h`. What changes while a finger moves would cost a `draw` at each step, so it comes as numbers that `View.follow`
shows: `lift`, `free` and `leaving` from 0 to 1, `passing` above 0 while it goes over others, and `pull_x` and `pull_y`
in points.

`board.grid_look(mut v, e, at)` draws Vein's look of a part from the same `at`. It is what the grid itself calls, so
keep it where you want Vein's and draw on top.

```blood
pub fn plain_home(mut v: ui.View<Msg>, e: vein.Env, order: Vec<u64>) {
    let cards: Vec<board.Card> = [board.Card { id, label: card_name(id) } for id in order]
    let own: Vec<board.Part> = [.Place, .Over]
    board.grid(mut v, e, "plain", board.Grid { cards, arranging: true, own }, { x => .Cards(x) }) { mut v, at =>
        match at.part {
            .Card => vein.text(mut v, e, "name", card_name(at.id), .Headline, .Primary),
            // Nothing shines over these cards, and a word says where the card would go.
            .Place => vein.text(mut v, e, "here", "Here", .Caption, .Secondary),
            _ => board.grid_look(mut v, e, at),
        }
    }
}
```

### Columns, rows and spans

`Grid.layout` says where the cards go, and `Card.across` and `Card.down` how much of it each takes. Left out, it is the
page above.

```blood
pub fn dashboard(mut v: ui.View<Msg>, e: vein.Env, order: Vec<u64>, arranging: bool) {
    let cards: Vec<board.Card> = [board.Card { id, label: card_name(id), across: if id == 0 { 2 } else { 1 }, down: if id == 0 { 2 } else { 1 } } for id in order]
    let layout = board.Layout { columns: .Count(4), gap: .Some(8.0), row: .Square }
    board.grid(mut v, e, "dash", board.Grid { cards, arranging, layout }, { x => .Cards(x) }) { mut v, at =>
        vein.text(mut v, e, "name", card_name(at.id), .Caption, .Secondary)
    }
}
```

- `columns` is `.Auto` (as above), `.Count(4)`, or `.Least(150.0)`: as many as fit of at least that many points.
- `row` is `.Content` (a row is as tall as the tallest card in it), `.Fixed(96.0)` or `.Square`. In `.Content` rows a
  card of two rows is as tall as both with the gap between them, and makes them taller only when what is on it needs it.
- A card wider than the grid is as wide as the grid. With `wide` and `across` both said, the larger counts.
- Cards are placed in the order of `cards`, which is also the order of a screen reader, of the keys and of `.Move`. A
  small card later in the order fills a hole that an earlier, wider one left; `fill: false` keeps every card after the
  one before it.
- `stretch: false` leaves a lone card as wide as it is in two columns too. `gap` is `theme.size.card_gap` when left out.
- `short: .Center` puts a row that its cards do not fill in the middle, `.End` at the end, such as three shortcuts to a
  row with the last two centred. It holds on an arranged page and while a card is carried: the cards glide as a row
  fills. A row that a card of several rows stands in or reaches into stays at the start.
- Right to left, the first column is the one at the right.
- A card that `resizes` grows a column, or a row where it is already wider than one and the rows have a height of
  their own, while it is pulled. What it becomes is what your app makes of `.Resize`.

### How it feels

`vein.Feel` is how a thing that is carried feels in the hand: how far it lifts, how much it leans, what takes it up,
the springs, the phone's knocks, whether an arranged page wobbles and how far a free card stands inside its place. It
is one value in the theme, `Theme.feel`, so change it for every page there and for one with `Env.with`:

```blood
pub fn icons(mut v: ui.View<Msg>, e: vein.Env, order: Vec<u64>, arranging: bool) {
    let home = e.with { t => t.feel.wobble = 2.4 }
    let cards: Vec<board.Card> = [board.Card { id, label: card_name(id) } for id in order]
    board.grid(mut v, home, "home", board.Grid { cards, arranging, layout: board.Layout { columns: .Count(4) } }, { x => .Cards(x) }) { mut v, at =>
        vein.text(mut v, home, "name", card_name(at.id), .Caption, .Primary)
    }
}
```

`take: .Touch` carries a card of an arranged page as soon as a finger moves on it, so the page is scrolled beside the
cards. The wobble rests with Reduce Motion, and large cards sway less. The light that passes over an arranged page is
part of the look: `Theme.card_light` is the seconds between two, 0 for none. `vein.reorder` takes the lift, the
springs and the knocks from the same value, and `board.columns` the lift and the knock.

### With no look at all

`board.bare.grid` is the grid with nothing of Vein's drawn: your body is asked for every part and draws each or leaves
it empty. Lifting, carrying, scrolling at the edges, dropping, leaving, the keys and the screen reader come with it,
and so do `layout` and the feel. `board.grid` is this with `board.grid_look` on what `own` does not name.

`board.held(mut v, "home")` says which card is in the hand of the grid with that key, and where it would go, for what
the page shows meanwhile. Ask in the box the grid is in.

The Gallery's "Grids" page has the same grid as a page of cards, as a home screen, as a dashboard and as bare boxes,
and two shelves of the app's own with things carried between them.

## Blocks for carrying things of your own

What `board` is made of, for cards or pages of your own that a person drags. `vein.page_pan` turns pages under a finger
or a sideways wheel:
give it a `slide` for where you are and the page to rest at, and it says how far apart the pages lie, how wide the window
is and which page a swipe turned to; pass `mirrored: v.rtl()` where you lay your pages from the right. `vein.page_dots` draws the dots under them. `vein.edge_speed` says how fast to scroll
for a held thing near the head or the foot of what scrolls. `vein.move_buttons` are the "Move up" and "Move down" that only
a screen reader finds. For a list of rows, `vein.reorder` does all of this for you. A carry of your own holds a finger
with `v.pan(.Lift, .Some(x), .Some(y))`, shows it with `View.follow`, so that no `draw` runs while it moves, and takes
its lift, springs and knocks from `e.theme.feel`; `View.wave` sways what waits to be put somewhere.

## A flow of questions

`choices` is the answers to a question, one card each, to pick one of or, with `many`, several. `steps` is the flow they
usually stand in: the way back and how far one is, the question, and "Continue" at the foot.

```blood
pub enum Msg { Step(vein.StepEvent), Goal(u64), Day(u64) }

pub struct Plan { at: u64 = 0, goal: Vec<u64> = [], days: Vec<u64> = [] }

pub fn ask(mut v: ui.View<Msg>, e: vein.Env, s: Plan) {
    let titles = ["What are you after?", "Which days do you train?"]
    let ready = s.at != 0 || s.goal.len() > 0
    let flow = vein.Steps { at: s.at, of: 2, title: titles[s.at].clone(), skip: if s.at == 1 { "Skip" } else { "" }, ready }
    vein.steps(mut v, e, "ask", flow, { x => .Step(x) }) { mut v, at =>
        if at == 0 {
            let options: Vec<vein.Choice> = [vein.Choice { title: "Lose weight" }, vein.Choice { title: "Build muscle", detail: "With enough protein" }]
            vein.choices(mut v, e, "goal", vein.Choices { options, picked: s.goal.clone() }, { i => .Goal(i) })
        } else {
            let options: Vec<vein.Choice> = [vein.Choice { title: "Monday" }, vein.Choice { title: "Friday" }]
            vein.choices(mut v, e, "days", vein.Choices { options, picked: s.days.clone(), many: true }, { i => .Day(i) })
        }
    }
}
```

The app holds what is picked and which page is up. `send` of `choices` says which card was pressed: put it in `picked`,
or with `many` take it out again if it is there. `vein` never goes on from a pick by itself. A `Choice` can have a
`symbol` before its words and can be `disabled`.

`steps` says `.Next`, `.Back` or `.Skip`, and the app moves `at`, so it can pass over a question that does not apply or
close the flow at either end. `of` counts the questions on this path. The button is off until `ready`, waits while
`busy`, and says "Continue" unless `next` says otherwise. The body is given the number of the page it draws, which for
a moment is the one on its way out: draw from that number, not from `s.at`.

With `low` the answers stand at the foot of the page on a phone, by the thumb; a wider window keeps them under the question. Where a pick is all there is to do, say `button:
false` and move `at` on the pick, a moment later so that its mark is seen. Do it for a pick of what is already chosen
too: someone who came back has no button to press. The button's room stays, so the answers do not jump between pages.

It fills what it is in. For a first run over a whole app, put it in a `cover` at the root, beside the tabs:

- Back is also Android's Back and a swipe from the left edge, from the right one right to left. Return is "Continue".
- Up and down move the keyboard from card to card, space presses one.
- A screen reader hears "Step 2 of 5" and the question when the page changes, and the cards as radio buttons or
  checkboxes.
- Pages slide forward and back, and only fade for someone who asked for less motion.

A card of your own that is one of a set, or one of several to tick, says which after its button with
`v.describe_choice(on)` or `v.describe_choice(on, true)`. `v.arrow_keys()` in the column that holds them gives them the
up and down keys.

One that opens to show more says whether it is open with `v.describe_open(open)`; `vein`'s own rows and cells already
do.

## Fields

A field in a `section` is a row of it. One that stands alone has a box, a ring while it is written in, and what
`FieldOptions` puts around it:

```blood
vein.field(mut v, e, "weight", vein.FieldOptions { label: "Weight", hint: "0", unit: "kg", holds: .Decimal, wrong: s.wrong }, s.weight) { move x => .Weight(move x) }
```

`symbol` stands before the words and `note` under the box. `wrong` takes the note's place and turns the box red once
the person has left the field, or sent its form.

```blood
vein.code_field(mut v, e, "code", s.code, { move x => .Code(x) })
// in `on`:  .Code(x) => { s.code = x.clone(); if s.code.len() == 6 { s.check() } }
```

A `code_field` is for the code a message or an authenticator gives: one field that looks like boxes, `places` of them
from 4 to 8. A paste fills them all, spaces and dashes left out, and a phone offers the code from the message above its
keys. Give `CodeSpec.wrong` words and the boxes turn red and shake once; with reduced motion they only turn red.

## Forms

A sign-in, as an app writes it:

```blood
vein.section(mut v, e, "signin", "", "") { mut v =>
    vein.field(mut v, e, "email", vein.FieldOptions { hint: "Email", holds: .Email, wrong: email_fault(s.email) }, s.email) { move x => .Email(move x) }
    vein.field(mut v, e, "password", vein.FieldOptions { hint: "Password", holds: .Password }, s.password) { move x => .Password(move x) }
    vein.button(mut v, e, "go", "Sign in", .SignIn, vein.ButtonSpec { sends: .Go })
    if s.refused != "" { vein.text(mut v, e, "refused", s.refused, .Footnote, .Secondary) }
}
```

There is no form to declare. A button that `sends` (`.Go`, `.Send` or `.Done`) takes the fields that come before it on
its screen, sheet or dialog, back to the button that sends before it. Fields with no such button after them go to the
last one before. `p.problems` in a test reports a button that no field leads to, since Return would never press it.
A sheet whose bar's button sends says so with `vein.SheetBar { done: "Save", sends: true }`.

- **Return** and the key in its place say "next" and go on to the next field. On the last field they say what the button
  `sends` and press it. A `text_editor` or a `growing_field` after the last field keeps Return for its new lines. While
  the button is `disabled` or loading, Return does nothing and the keyboard stays, so one send is one message.
- **`holds`** says what a field is for: `.Name`, `.GivenName`, `.FamilyName`, `.Email`, `.Username`, `.Password`,
  `.NewPassword`, `.Code`, `.Phone`, `.Street`, `.Street2`, `.City`, `.Region`, `.PostalCode`, `.Country`, `.CardName`,
  `.CardNumber`, `.CardExpiry`, `.CardCode`, `.Number`, `.Decimal`, `.Url` or `.Search`. It picks the keyboard, the
  capital letters and the spelling help, and tells the phone and the browser what to fill in: a saved sign-in, a strong
  password for a new one, the code from a message, an address, a card.
- **Passwords** (`.Password`, `.NewPassword`, `.CardCode`) show as dots, with an eye to show them.
- **A fault** is your own words from your own data: `wrong` is "" while the value can be sent. It is shown beside the
  field when the person leaves it after typing, or sends; it goes while they correct it. Sending with a fault sends
  nothing: the first field at fault gets the keyboard, is scrolled into view and a screen reader says why. What a server refused belongs in the
  section's text or a line of its own, never in `wrong`: nothing the person types could clear it, and they would be
  stuck.
- **No tool reads them back**: what a password, a card's number or code, or a one-time code holds is dots in `vein do
  see`, `state`, `requests` and `why`, and in a test's steps.
- **A test** types with `p.write`, presses Return with `p.enter`, and fills a field as the phone does with
  `p.autofill(mut app, "Email", "a@b.se")`.

**Saving a password.** A phone offers to keep it once the form that was sent has left the screen, so that one your
server refused is never kept: when signing in succeeds, show something else where the form was. A browser is asked as
the button that `sends` is pressed, so it may offer a password your server then refuses.

iPhone and Android offer the passwords of your site in the app when app.json names it under `"domains"` and the site
says so too ([links](links.md#3-put-the-two-files-on-the-site)). Safari's own fill-in has not been tried.

### A list at the caret

A list that opens where the words are being typed, such as names after "@" or commands after "/", asks the field three
things. Each works on a `text_field` and on the phone's own editor for many lines, by the key the field was declared
under:

```blood
vein.growing_field(mut v, e, "note", "Write a note", s.note, 5, { move words => .Note(move words) })
if s.picked is .Some(at) { v.place_caret("note", at) }
if v.caret("note") is .Some(c) {
    let found = names_at(s.note, c.at)
    if found.len() > 0 {
        v.claim_keys("note", { k => .Listed(k) })
        name_list(mut v, e, found, c.rect)
    }
}
```

- `caret` answers where the next letter goes, as a `ui.Caret`: `at`, in bytes of the words, and `rect`, the caret's line
  on the screen, held inside the field's box when the line is scrolled out of it. It is `.None` while the field has no
  keyboard or words are selected. A field nobody asks about says nothing, and its caret moves without drawing your app.
- `claim_keys` sends you Up, Down, Return, Tab and Escape as a `ui.ListKey` (`.Up`, `.Down`, `.Accept` for Return and
  Tab, `.Dismiss`) instead of the field, while every draw calls it. None are taken while an input method is composing.
- `place_caret` puts the caret after you changed the words, at once with them. It moves when the call first appears or
  its `at` changes, so it can stand while your state says so.

A list of rows that the arrows move through need not keep anything in your app. `list_at_caret` takes the same keys, and
the engine keeps which row is highlighted and whether Escape closed the list:

```blood
if v.list_at_caret("note", from, found.len(), { i => .Note(completed(i)) }) is .Some(on) {
    v.announce(found[on].clone())
    name_list(mut v, e, found, on)
}
```

`from` is where what the list completes begins, such as the "@": a new one opens the list again at its first row, and so
does a draw without the call. Up and Down go round at the ends, Return and Tab send `accept` of the highlighted row, and
Escape closes this list and nothing behind it. A screen reader hears the highlighted row if you `announce` it, as above.
Your list may lie over the field: while it is open, a phone's editor that would be on top goes under your drawing, where
it still shows with its caret.
For names after a sign, `chat.mention_field` does all of this.

## Markdown

`vein.markdown` reads a text as Markdown and draws it in the app's look: headings, lists, quotes, tables that scroll
inside their own width, code in color with a key to copy it, pictures, footnotes and alerts.

```blood
pub enum Page { Pressed(vein.MarkdownEvent) }

pub fn page(mut v: ui.View<Page>, e: vein.Env, doc: markdown.Document, copied: vein.Copied) {
    vein.markdown_of(mut v, e, "doc", doc, { move x => .Pressed(move x) }, vein.MarkdownSpec { copied: copied.clone() })
}

pub fn pressed(event: vein.MarkdownEvent, mut copied: vein.Copied, mut cmds: ui.Cmds<Page>) {
    match event {
        .Open(to) => { let _ = web.open(mut cmds, to) }
        .Copy { words, key } => { clipboard.copy(mut cmds, words); copied.mark(key) }
        .Tick { .. } | .Selected(_) => {}
    }
}
```

Keep the `markdown.Document` in your app and `append` to it as a reply streams in: only its last block is read again.
Set `streaming` meanwhile, so that half written marks do not show; inside a `scroll` only what is near the screen is
then built, however long the reply, and all of it once it ends. `lazy` keeps it so, for long texts that have ended. `markdown_with` hands your closure a copy of every block first (`{ mut v, move block => … }`), so a fenced
` ```chart ` can be your chart.

Only `http`, `https`, `mailto` and your `schemes` are links; the rest are words, and HTML shows as text.

A wide table wraps its columns of words first and only then scrolls sideways, fading at the edge as long lines of code
do. On a card or a bubble, give `ground` its colour, so the fade matches.

The package `markdown` is the parser alone, without anything to draw. A `Document` also keeps the page's `rows`, one
for each thing a long list builds, and `append` redoes only those of the blocks it reads again:

```blood
pub fn read() {
    let d = markdown.parse("A **bold** [link](https://blood-lang.org)")
    dbg(markdown.to_html(d))
    for block in d.blocks { dbg(markdown.words_of(block.spans)) }
    dbg(markdown.safe_link("javascript:alert(1)", []))
    let ticked = markdown.tick("- [ ] eat", 3, true)
    dbg(ticked)
    // The colors of one line of code, and what carries on to the next.
    let (words, carried) = markdown.highlight("let x = 1 // one", markdown.language("rust"), .Nothing)
    for w in words { dbg(w.from) }
    // What a block at the end of a text still being written will read as.
    if markdown.healed(d, d.blocks[0]) is .Some(spans) { let _ = dbg(spans.len()) }
}
```

## Writing Markdown

`vein.markdown_editor` edits Markdown as plain text: the marks stay, dimmed, and the words they mark look as they will.

```blood
pub enum Page { Note(vein.MarkdownSaid) }

pub fn page(mut v: ui.View<Page>, e: vein.Env, note: vein.MarkdownDraft) {
    vein.markdown_editor(mut v, e, "note", "Write", note, { move said => .Note(move said) })
}

pub fn said(move what: vein.MarkdownSaid, mut note: vein.MarkdownDraft) {
    note.take(move what)
}
```

Keep the draft and hand it what the editor says (`s.note.take(said)`); `words` is the value. Return goes on with a list, a task
or a quote and ends it on an empty item, Tab indents, an address pasted onto words makes them a link, and a row of
buttons stands under the words. `vein.MarkdownEditorSpec { preview: true }` writes plainly and shows the result beside, on
a window wide enough, where a box ticked is ticked in the words.

The editor is the system's own, so spelling, dictation, input methods, selection and undo are what they are anywhere.
Only the looks are added. An older browser without `contenteditable="plaintext-only"` shows a plain text box: the words
have no looks, and the buttons and Command+B do nothing.

### An editor with looks of your own

`vein.styled_editor` is the block under it: you say how stretches of the words look, as runs of bytes. Code in color is
one use.

```blood
pub enum Field { Said(vein.EditorSaid) }

fn todo(e: vein.Env, words: str, from: u64, to: u64) -> Vec<ui.TextRun> {
    let at: Option<u64> = try { .Some(words[from..to].find("TODO")?) } catch { std.NotFound { .. } => .None }
    if at is .Some(i) { [ui.TextRun { from: from + i, to: from + i + 4, face: .Bold, ink: .Some(e.color(.Orange)) }] }
    else { [] }
}

pub fn field(mut v: ui.View<Field>, e: vein.Env, words: str) {
    vein.styled_editor(mut v, e, "code", "Code", words, { text, from, to => todo(e, text, from, to) }, { move said => .Said(move said) })
}
```

Your function is asked only for the paragraphs that changed. It hears `.Text` with all the words, `.Key` for Tab,
Shift+Tab and Command or Ctrl with B, I and K, and `.Entered` after a Return or a paste over a selection. `v.selected(key)` says what is selected, `v.caret(key)` where the caret
is, and `v.claim_keys` takes the arrows and Return for a list at the caret. To change the words from the app, give the
editor a `ui.TextEdit` in `vein.EditorSpec { edit }`: it types it itself, so undo takes it back. `vein.markdown_edit`
makes such edits for Markdown, so a button of yours can stand anywhere:

```blood
pub fn bold(words: str, from: u64, to: u64) -> ui.TextEdit { vein.markdown_edit(words, from, to, .Bold) }

pub fn looks(e: vein.Env, words: str) -> Vec<ui.TextRun> { vein.markdown_styles(e, words, 0, words.len()) }
```

Under `vein.styled_editor` are `v.style_editor` and `v.edit_editor`, for an editor you place with `native.view` yourself.

## Any color

`color_picker` offers a few colors in a row of a settings page. `color_panel` offers all of them.

```blood
vein.color_panel(mut v, e, "ink", s.ink, { move t => .Ink(t) }, vein.ColorSpec { opacity: true })
// in `on`:  .Ink(t) => s.ink.follow(t)
```

A square of shades, a strip of hues under it, one for how see-through where `opacity` is set, the code of the color to
read or write, and the `swatches` you give it with their `names`. A finger or a mouse goes where it is put, up and down
the square too, without the page scrolling. The arrow keys and a screen reader move each in steps. Keep one
`vein.ColorPanel { rgb: 0x3b82f6 }` in your state and read `rgb` and `alpha` from it. `vein.parse_hex("#38f")` and
`vein.hex_code(rgb)` read and write the code. There is no eyedropper.

## Files dragged in

```blood
vein.drop_area(mut v, e, "photos", { move t => .Photos(t) }, vein.DropSpec { kinds: ["public.image"], hint: "PNG or JPEG" })
// in `on`:
//   .Photos(t) => match move t {
//       .Press => files.pick(mut cmds, ["public.image"], true)
//       .Got(d) => s.photos = d.files
//   }
```

`vein.drop_area` is a box that takes what is dragged onto it and, pressed, asks for the same by the picker, so a phone
has it too. While something is held over it, it says whether it will take it. It is made of `View.on_drop`, which gives
any part of a screen the same: a button, a chat, a whole page.

```blood
let lit = v.on_drop(["public.item", "public.url"], { move got => .Added(move got) })
```

Say it for the node declared last, or as the first call inside a container. It takes up to six kinds, named as
`files.pick` names them: MIME types such as `"image/*"`, or Apple's names for the common ones. `"text/plain"` is also
dragged words and `"public.url"` a link; a link from a page is a link and not words too. With a kind nobody knows it
takes nothing, and `vein dev` says which. `lit` is 1 while something it takes is held over it and -1 while something nothing there
takes is, for `v.follow`. Of nested targets the innermost that takes it wins, and only what it takes reaches it. Under
an open sheet or dialog nothing behind takes a drop. Before the drop only the kinds of what is held can be known.

`ui.Dropped` has `files`, `words` and `link`, and `x`, `y`, where they were let go, in the target's box `rect`. Each file is a copy under `tmp:` with its own name last, ready for
`files.read`; large ones are copied without holding up the screen, and the message comes when all of them are there.
Folders are not taken. It works in browsers, on an iPhone, an iPad, a Mac and Android. A real drag is tried in Chromium (`scripts/test/web-drop.mjs`), not yet in Safari or Firefox, with a finger on an iPad, or in Android's split screen. On a phone there is mostly
nothing to drag from (Android wants two apps side by side), so a press is the sure way there. In a test, `p.drop(mut app, "Choose files", ["photo.jpg"])` lets a file go on what has those words, and
`p.hold_over` holds it there.

## Lifting and letting go

```blood
let farm = vein.Lift { kind: "app.building", value: "farm", name: "Farm", aside: true }
vein.liftable(mut v, e, "farm", farm) { mut v, move _s => vein.text(mut v, e, "farm", "Farm", .Body, .Primary) }
// where it may be let go:
let _ = v.on_drop(["app.building"], { move got => .Built(move got) })
```

`vein.liftable` lets what you draw be picked up and let go elsewhere in the app: a building out of a sheet onto a map,
a shape out of a palette onto a canvas, a file out of a drawer into a list. What takes it is a drop target, the same
`View.on_drop` that takes files from outside, with a kind of yours that begins `"app."`. Its message has the thing's
`value` in `ui.Dropped.words`, its `kind`, and `x`, `y`, the point where it was let go, as a click's place is, with the
target's own box in `rect`; on a box that is zoomed or scrolled, ask what zooms it (`ui.Zoom.point`). A file from
outside has `x`, `y` too.

A finger holds the thing and then drags it; a mouse drags it at once. With `at_once: true` it lifts as soon as a finger
drags it, across only where it stands in a list or a sheet, so that up and down still scroll. With `aside: true` the
sheet or panel it came out of gets out of the way as the finger leaves it, and comes back afterwards; your `open` is
untouched. Without it the panel stays, and only what is outside it can take. Let go on nothing that takes it, it flies
home and nothing is sent. Escape, Back, a second finger or the system taking the touch call it off. Near the top or
foot of an upright list, the list scrolls on; a map and a list that goes sideways do not.

While it is over a target, the target may ask what it is and where, to draw it there, and may say no:

```blood
if v.held_over() is .Some(h) {
    if h.x < h.rect.x + h.rect.w / 2.0 { v.refuse_drop() }
}
```

`draw` runs as the finger moves only over a target that asks; over any other, not at all. A refusal holds for where the
finger is let go, also with no draw between the last move and letting go.

With the keyboard, Return on the thing picks it up (Shift+F10 or Control-Return if it has controls of its own), Tab goes
over the targets and Return puts it down; a screen reader has "Pick up" and then "Put here" on each target. Those put it
at the target's middle: where the point matters, give another way to say it. `vein.bare.liftable` is the same with
nothing of Vein's look on it. In a test, hold it and move it:
`p.touch(mut app, "Farm")`, `p.rest(mut app, 0.5)`, `p.move_to(mut app, x, y)`, `p.lift(mut app)`.

## Naming people

`chat.mention_field` is a field that grows, where "@" offers names:

```blood
chat.mention_field(mut v, e, "note", chat.MentionField { words: s.note.clone(), names: s.names.clone(), hint: "Write a note" }) { move words => .Note(move words) }
```

Each `chat.Mention` has a `name`, and may have a `detail` under it and a `picture` or `symbol` before it. Typing "@" and
some letters offers up to five names at the caret, those that start with what is typed first. A tap, Return or Tab
writes "@Ada Lovelace " into the words; Up and Down move through the list, and Escape closes it. A screen reader hears
the highlighted name and how many there are. `sign: "#"` uses another sign, and the composer takes `names` too.
On a card or another tone than the screen's own, say which in `behind`, as for `growing_field`.

The words stay plain text. `chat.mentioned(s.note, names)` says which of the names they name, as places in `names`: a
name counts where the sign starts a word, so not in an email address, written as it is in the list, and the longer of two
that fit.

## Tiles, and anything full screen

Two blocks that go together. `vein.state_tile` is a square that your closure draws, with what has become of its thing
over it: a ring while it is `.Going`, a key to try again when it `.Failed`, and a cross when it can be removed.
`vein.viewer` shows one of several things over the whole window: a swipe goes to the next, two fingers look closer, and a
pull down leaves. Neither knows about pictures or uploading: your closures draw, and your app says how far each got.

A `scroll_row` takes the height you give it, and what is in it is touched and shown in a band at least 44 points high
about that. So give a row of chips their own height, `e.pt(e.theme.size.chip_h)`: it then stands as far from a search
field over it as anything else on the page does, and a finger still has its 44 points.

A strip of photos being sent is a row of tiles and a viewer after it:

```blood
pub struct Photo { pub path: str = "", pub state: vein.TileState = .Done }

pub enum Strip { Tile(u64, vein.TileEvent), Look(Option<u64>) }

pub fn strip(mut v: ui.View<Strip>, e: vein.Env, shots: Vec<Photo>, open: Option<u64>) {
    vein.scroll_row(mut v, e, "tray", 92.0, 8.0) { mut v =>
        for i in 0..shots.len() {
            v.col_ix(i, ui.Box {}) { mut v =>
                let what = vein.StateTile { words: "Photo ${i + 1}", state: shots[i].state, removable: true, from: "photo:${shots[i].path}" }
                vein.state_tile(mut v, e, "tile", what, { x => .Tile(i, x) }) { mut v, side =>
                    vein.picture(mut v, e, "p", shots[i].path.clone(), "", side, side, vein.PictureSpec {})
                }
            }
        }
    }
    let shapes: Vec<ui.Size> = []
    let paths: Vec<str> = []
    let from: Vec<str> = []
    for p in shots {
        shapes.push(v.picture_shape(p.path) ?? ui.Size { w: 0.0, h: 0.0 })
        paths.push(p.path.clone())
        from.push("photo:${p.path}")
    }
    let what = vein.Viewer { open, count: shots.len(), from, shapes }
    vein.viewer(mut v, e, "look", what, { at => .Look(at) }) { mut v, i, w, h => v.picture("p", ui.Size { w, h }, paths[i].clone(), .Contain) }
}
```

A tile's `.Open` is where your app sets `open`. It opens out of the tile and goes back into it when `from` names the
places: the tile marks itself with that name, and anything else can with `v.shared`. So draw the viewer after what it
opens out of. `shapes` frames each in its own width and height, and one of 0 by 0, or none, is the whole window, for
a chart or a page. `v.picture_shape(source)` is a loaded picture's size in pixels; only iOS says it so far, so give the
shape yourself where you know it, and draw pictures with `.Contain`.

`v.arrived()` answers how many of the files behind the pictures and doors shown so far are here, and how many there are: a
loading picture draws its bar from it, and gives way when the two are equal. In a test both are 0.

## A chat

`vein add chat` adds the `chat` package: messages in bubbles, the line they are written on, and names that "@" offers.

`chat.bubble` is one message. It is as wide as what is in it and leaves room at one side: `mine` stands at the end on a
wash of the accent, another's at the start. `from` is who said it, which a screen reader says first.

```blood
pub fn said(mut v: ui.View<Talking>, e: vein.Env, lines: Vec<str>) {
    for i in 0..lines.len() {
        chat.bubble(mut v, e, "m$i", if i % 2 == 0 { "Ann" } else { "You" }, i % 2 == 1) { mut v => vein.text(mut v, e, "words", lines[i].clone(), .Body, .Primary) }
    }
}
```

`chat.composer` is the box a chat is written in: a key to add something, a field that grows to `lines` lines, a
microphone, and a key that sends or stops. What it does now is one value, `now`: `.Writing`, `.Answering` with the
message that stops the reply, or `.Recording` with how loud it is and what takes or throws away what was said. While it
records, the field is a pulse line, which `chat.heard_line` draws on its own for a recorder of yours. Send comes in beside the microphone once there are words, or when `ready` says there
is something else to send. While a reply comes and there is nothing to send, stop stands there instead. Held, the
microphone records until it is let go. What the block draws stands above the box.
`chat.working` says what is being worked on, with a button for the steps when you give it `open`. Put both at the foot of
the screen, with `e.look.safe` to the left, the right and under them: on a phone on its side a camera or Android's
buttons stand there.

```blood
pub enum Talking { Draft(str), Send, Plus, Talk, Done, Cancel, Stop, Steps, Unmention }

pub fn chat_foot(mut v: ui.View<Talking>, e: vein.Env, draft: str, answering: bool, recording: bool, loud: f32) {
    chat.working(mut v, e, "tools", "Looking at your week", answering, .Some(.Steps))
    let now: chat.Composing<Talking> = if recording { .Recording { heard: loud, done: .Done, cancel: .Cancel } } else if answering { .Answering { stop: .Stop } } else { .Writing }
    chat.composer(mut v, e, "box", chat.Composer { words: draft.clone(), hint: "Reply", send: .Send, now, plus: .Some(.Plus), talk: .Some(.Talk) }, { move words => .Draft(move words) }) { mut v =>
        vein.chip(mut v, e, "about", "About Porridge", true, .Unmention)
    }
}
```

## A box to write in

`chat.entry_box` is the field of a `chat.composer` with its places left to you, for a comment, a note or a search with keys of
its own. `above` stands over the box, `before` and `after` at its two ends, and `middle`, when it draws something, takes
the field's place: a recording, a sound's line, what a scanner reads. `middle` is told how wide it may be, and a place
that draws nothing takes no room. `typed` gets the whole new text, `lines` says how tall the field grows, and `names` is
whom "@" offers, as in a `chat.mention_field`.

`vein.hold_button` is the key to put at an end. A press sends `msg`; held, it sends `starts`, and on letting go `ends`.
Without a `msg`, one press sends `starts` and the next `ends`, for whoever cannot hold, and a screen reader says whether
it is on. The key remembers that itself, so if something else can end what it started, give it a `msg` and let your app
decide. Disabled while it is held, it lets go and sends `ends`. A `loud` one stands on the accent, and with `signs` its symbol changes in place. An `icon_button` is enough for a
key that is only pressed.

A place that holds boxes with boxes of their own, such as a row of two keys, draws them in a function of yours that the
block calls: Blood takes no block within a block here.

```blood
pub enum Noting { Note(str), Keep, Listen, Done }

pub fn note_box(mut v: ui.View<Noting>, e: vein.Env, words: str, listening: bool) {
    let written = words.trim() != ""
    chat.entry_box(mut v, e, "note", chat.EntryBox { words: words.clone(), hint: "Note" }, { move w => .Note(move w) },
        { mut _v => },
        { mut _v => },
        { mut v, _wide => if listening { vein.text(mut v, e, "listens", "Listening.", .Body, .Secondary) } },
        { mut v => note_key(mut v, e, written, listening) })
}

priv fn note_key(mut v: ui.View<Noting>, e: vein.Env, written: bool, listening: bool) {
    let words = if written { "Keep" } else { "Talk" }
    let sign = if written { "arrow.up" } else if listening { "checkmark" } else { "mic" }
    let press: Option<Noting> = if written { .Some(.Keep) } else { .None }
    let starts: Option<Noting> = if written { .None } else { .Some(.Listen) }
    vein.hold_button(mut v, e, "go", words, press, vein.HoldSpec { sign: sign, loud: written || listening, starts: starts, ends: .Some(.Done), signs: ["mic", "arrow.up", "checkmark"] })
}
```

## Columns

`vein.split_view` shows a list and what was chosen in it side by side, as a mail app does, and as screens that push where
there is no room for both. Keep `mail: vein.Split<u64> = vein.Split {}` in your app, and in `on` pass what it sends:
`.Mail(t) => s.mail.follow(t)`.

```blood
vein.split_view(mut v, e, "mail", s.mail, vein.SplitSpec {}, { t => .Mail(t) }) { mut v, move e, column =>
    if column == 0 { inbox(mut v, e, s) } else { letter(mut v, e, s.mail.shown(column)) }
}
```

- `vein.SplitSpec { columns: 3 }` has one more in the middle, such as folders, letters and the letter.
- `s.mail.show(1, id)` chooses, and `e.chosen(s.mail.chosen(1) == .Some(id))` lights the chosen row.
- Give each column its own `vein.navigation` or `vein.screen`: the back button comes by itself where one is needed.
- The edges between columns can be dragged. The arrow keys and a screen reader move them too: Tab comes to an edge
  after the column it ends, a screen reader says "Divider, 300 of 540", and Return puts the width back.

## Settings windows

A window with a sidebar of places, a panel for the page, and cards of settings, as a Mac app has. The Gallery's
**Settings window** is one made of these.

| For | `vein` |
|---|---|
| The window | `sidebar_view`, `Sidebar` |
| Settings | `section`, `heading`, `heading_with`, `row`, `row_with`, `cell` ([rows](#rows)) |
| Finding one | `find_field`, `Find`, `found` |
| Keys | `key_hint`, `keycap`, `chord_words` |
| Small things | `copy_button`, `tooltip` |

### A sidebar

Keep where it stands in your app, `side: vein.Sidebar = vein.Sidebar {}`, and in `on` pass what it sends to it:
`.Side(t) => s.side.follow(t)`.

```blood
let places: Vec<vein.SidebarItem> = [vein.SidebarItem { words: "General", symbol: "gearshape", keys: "cmd+1" }, vein.SidebarItem { words: "Output", symbol: "textformat", keys: "cmd+2" }]
vein.sidebar_view(mut v, e, "side", places, s.side, vein.SidebarSpec { footer: true }, { t => .Side(t) }) { mut v, move part =>
    match part {
        .Top => vein.find_field(mut v, e, "find", "Search settings", s.find.words, s.asked) { move x => .Find(x) }
        .Foot => vein.text(mut v, e, "version", "Version 1.0", .Caption, .Secondary)
        .Page(0) => general(mut v, e, s)
        .Page(_) => vein.text(mut v, e, "none", "Nothing here yet", .Body, .Secondary)
        _ => {}
    }
}
```

- The body is asked for each part by name: `.Top` and `.Foot` of the sidebar, `.Bar` and `.Actions` of the page's
  header (after the title and at its end), and `.Page(i)`.
- A click or an item's `keys` chooses a place, and the gray ground glides to it. cmd+B closes and opens the sidebar.
  Drag its edge to make it wider, or far past `min` to close it. The arrow keys and a screen reader move the edge
  too: Tab comes to it after the places, a screen reader says "Divider, 220 of 360", and Return puts the width back.
- `s.side.width` is what a drag or a key left, counted as `SidebarSpec.width` is, before larger text grows it; 0 is as
  the spec has it. `follow` keeps it: save it with your app's settings to have it come back. One outside `min..max` is
  drawn inside them, and the drawer of a narrow window keeps `spec.width`.
- A window narrower than `narrow` has the sidebar as a drawer, pulled from the left edge by a finger and thrown back.
  Right to left it stands at the right and comes from there.
- On a Mac with a hidden title bar it leaves room for the window's three buttons. `buttons: .Some(size)` sets the room
  yourself.

### Rows of settings

Rows go in a `section`, which is their card: see [rows](#rows). A control at the end of a row is what `row_with` draws.

```blood
fn general(mut v: ui.View<Msg>, e: vein.Env, s: App) {
    vein.section(mut v, e, "keys", "", "") { mut v =>
        vein.row_with(mut v, e, "shortcut", vein.Row { title: "Dictation shortcut", picture: .Symbol("keyboard") }) { mut v => vein.key_hint(mut v, e, "caps", "opt") }
        vein.row_with(mut v, e, "sound", vein.Row { title: "Sound", caption: "A click when it starts", picture: .Symbol("speaker.wave.2") }) { mut v =>
            vein.toggle(mut v, e, "on", "Sound", s.sound, { on => .Sound(on) }, true)
        }
        vein.row(mut v, e, "model", vein.Row { title: "Speech model", picture: .Symbol("waveform"), value: "Small", tap: .Some(.Model), ends: .Arrow })
        vein.row_with(mut v, e, "latest", vein.Row { title: "Summarize my last meeting", detail: [.Code("quill meetings show latest")] }) { mut v =>
            vein.tooltip(mut v, e, "tip", "Copy for your agent", vein.TipSpec { side: .Before }) { mut v =>
                vein.copy_button(mut v, e, "copy", "Copy the command", s.copied.at("latest"), .Copy)
            }
        }
    }
}
```

### Finding a setting

Keep a `find: vein.Find` in your app. While `find.words` is not empty, show the rows whose words match
(`vein.found(title, words)`). Choosing one calls `find.jump(key)`, and the row that has
`flash: s.find.flash(key)` in its `Row` or `Cell` is shaded for a moment. `asked` goes up each time you want the field to
take the keyboard; cmd+K does that by itself.

### Keys, copying and tooltips

- `key_hint(mut v, e, "caps", "cmd+k")` draws one keycap for each key, and each goes down while you hold its key.
  `s.system.follow` keeps the keys held, so there is nothing to wire up. `chord_words("cmd+k")` is "⌘K" for your own
  words. Android has no key releases yet: a cap goes down for a moment and comes back.
- For keycaps of your own: `chord("cmd+k")` reads a shortcut as Vein writes it, `chord_signs` gives its signs one by
  one, and `hint_down` which of them are down.
- `copy_button` shows a check mark for two seconds, and with `CopySpec { words: true }` the word "Copied". It does not copy
  by itself:
  in `on`, copy with the [clipboard](device.md) and `s.copied.mark(key)` on a `copied: vein.Copied`.
- A `tooltip` comes when the mouse rests on its control, at once if another was just up, and goes when it is pressed. The
  keyboard reaching the control shows it too, and so does a finger held on it. It is drawn over everything, so a card or
  a list that clips does not cut it, and it takes no tap: what it lies over does.

## Command palette and shortcuts

Say what your app can do once, as a list of `vein.Command`. The palette shows the list, and each command's `keys` work
from anywhere in the app. Cmd+K (Ctrl+K off Apple's devices) opens the palette.

```blood
pub enum Msg { Palette(vein.PaletteTap<Msg>), New, PickProject, MoveTo(u64) }

pub struct App {
    system: vein.System = vein.System {}
    palette: vein.Palette<Msg> = vein.Palette<Msg> {}
}

fn commands() -> Vec<vein.Command<Msg>> {
    [
        vein.Command<Msg> { words: "New note", send: .New, symbol: "square.and.pencil", keys: "cmd+n", group: "Actions" },
        vein.Command<Msg> { words: "Move to…", send: .PickProject, symbol: "case", keys: "cmd+shift+m", group: "Actions" }
    ]
}

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) {
        let e = s.system.env(vein.Theme {})
        // Your page, and then, anywhere in `draw`:
        vein.palette(mut v, e, "palette", s.palette, commands(), { move t => .Palette(t) })
    }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) {
        match msg {
            .Palette(t) => s.palette.follow(t, mut cmds)
            // A further list in the same palette.
            .PickProject => s.palette.into("Move to", "Which project?", [
                vein.Command<Msg> { words: "Home", send: .MoveTo(0) }, vein.Command<Msg> { words: "Work", send: .MoveTo(1) }
            ])
            .New => {}
            .MoveTo(_) => {}
        }
    }
    fn system_event(mut s: Self, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent) { s.system.follow(mut w, ev) }
}
```

- What is typed is found by its letters in order, the best first. The arrows and Return choose, Escape or a tap outside
  closes. Backspace in the empty field of a further list goes back, and so does a tap on the list's name.
- `s.palette.things` is what is searched besides the commands: notes, files, people. It shows once something is typed,
  50 at most. `s.palette.typed` is what is in the field, and while `s.palette.busy` the line under it runs: for an app
  that fetches what it finds.
- On a phone it is the whole screen, the field on the keyboard. Open it from a button by sending `.Palette(.Open)`.
- **The same list as a menu.** `vein.command_menu(mut v, e, "more", s.more, commands()) { move picked => .More(move picked) }`
  opens them at a button; `.More(picked) => { s.more = .None; picked.run(mut cmds) }` closes it and sends the chosen
  command's message. A `disabled` command is grey there and in the palette (`vein.Action` has `disabled` too).
- For the keys and no palette, call `vein.commands(mut v, commands())`. An alert or sheet holds the keys back.
- A Mac and an iPad list the same commands in the menu bar: a menu for each `group`, in your words, before Window, and
  those without a group at the start of File. A disabled one is gray. Edit, Window and the other standard menus are the
  system's own, in its language. When the system already uses a shortcut, the line is there without it.
- In a browser your app takes a shortcut of the browser's only while it has that one bound.
- A menu's choices take `keys` too: `vein.Action { words: "Delete", keys: "cmd+backspace" }`. With a mouse the menu
  shows them, and they work with the menu open or closed, for as long as it is declared in `draw`. So give them to a
  menu whose choices mean one thing wherever you are, not to the menu of one row among many.
- While one types, arrows and backspace with a modifier stay with the text, whatever is bound to them.
- `vein.palette` takes cmd+K. An app whose search field shows cmd+K should give the field another `shortcut`.
- `vein check` says when two commands in one list have the same keys, or when keys never reach the app, as cmd+Q.
  A browser keeps cmd+N, cmd+T and cmd+W for itself whatever an app says.

The Gallery's **Overlays** tab has one. `pkg/testing/palette_doc_tests.blood` builds the example above.

## A component of your own

A component is a function: it takes the view, the `Env`, what it shows, and a `body` for what the caller puts in it.

```blood
/// A row of a section that is one button, with whatever the caller draws in it.
fn open_row<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, move msg: Msg, body: |mut ui.View<Msg>| -> ()) {
    vein.cell(mut v, e, key, vein.Cell {}) { mut v =>
        vein.pressable(mut v, e, "open", words, ui.Box {}, msg.clone()) { mut v, _down => body(mut v) }
    }
}

// In `draw`:
open_row(mut v, e, "trip", "Open the trip", .Open(trip.id)) { mut v => vein.text(mut v, e, "name", trip.name, .Body, .Primary) }
```

Two rules make it compile. [blood-bugs.md](design/blood-bugs.md) says what goes wrong without them.

1. **A block copies what it keeps.** A block may run more than once, so write `msg.clone()` inside it, and give your
   function `<Msg: std.Clone>`.
2. **A generic `Msg` is bound `std.Clone + std.Storable`**, as every app's is: without `Storable` the compiler counts
   what a callback returns as borrowed, and `vein.alert`, the pickers and `vein.markdown` ask for it.

`pkg/testing/component_tests.blood` builds this example, and a group around it, three parts deep.

## Tables

```blood
vein.table(mut v, e, "invoices", spec(), s.table, s.invoices) { move t => .Table(move t) }
```

The rows are your data, through three functions (`vein.TableRows`): how many there are, what each is known by, and what it
has in a column. Only the rows on screen are built, so 100,000 are as quick as ten.

```blood
impl vein.TableRows for Invoices {
    fn row_count(rows: Self) -> u64 { rows.all.len() }
    fn row_key(rows: Self, row: u64) -> u64 { rows.all[row].number }
    fn row_cell(rows: Self, row: u64, col: u64) -> vein.TableCell {
        if col == 0 { .Words(rows.all[row].client.clone()) } else { .Number(rows.all[row].amount) }
    }
}

fn spec() -> vein.TableSpec {
    vein.TableSpec {
        columns: [
            vein.Column { head: "Client", rank: 1 },
            vein.Column { head: "Amount", number: true, places: 2, sum: true, rank: 2 }
        ],
        select: .Many
    }
}
```

`s.table` is a `vein.Table`: the sorting, the choice and the keyboard's row. Hand it each tap, and act on what comes back:

```blood
.Table(t) => {
    if s.table.follow(t, spec(), s.invoices) is .Some(did) {
        match did {
            .Open(row) => s.open(row),
            _ => (),
        }
    }
}
```

`.Open` comes from enter, from a finger's tap on a row, and from a click where nothing can be chosen (`select: .None`).

- **Call `s.table.changed(spec(), s.invoices)` when your rows are there and when they change**: in `on`, right after you
  put rows in or change one, and once for rows your app starts with (in `App.load`, or the first time `system_event`
  runs). From then on the sums and the sorted order are kept until you call it again: the table cannot see that a row
  of yours changed. Without the call a summed column asks `row_cell` for every row at every draw.
- **Cells.** `.Words`, `.Number` (right, digits under each other, `places` and `unit`) and `.Value`, shown as written and
  sorted by the number. For cells of your own, mark the column `own: true` and use `vein.table_with`;
  `vein.status(mut v, e, "state", "Late", .Red)` is a state as a dot and its word.
- **Sorting.** A press on a head, and again for the other way. With shift, by several.
- **Choosing.** `select: .One`: a press chooses the row. `.Many`: boxes, a range with shift, and the foot adds up the chosen
  rows. A click chooses; under a finger only the box does, and a tap on the row opens it.
- **Narrow.** `narrow: .Scroll` keeps the first column and moves the others sideways. `.Rows` shows a list, where each
  column's `rank` says its place: 1 the title, 2 the value beside it, 3 and 4 the line under them. It also becomes a list
  where the first column would not fit beside the others, as on a small phone with large text.
- **Columns.** Hold a head, or click it with the right button, to sort, pin it at the start, move, hide or resize it. A
  mouse also drags a column's edge. After "Resize" the head says "Done" beside a handle to drag; "Done", or a press on
  a row or another head, leaves it (and does nothing more). What the person did is in `s.table.arranged`, `hidden`, `pinned` and `widths`: keep
  those to open the table as it was left.
- **Editing in place.** `edits: true` on a column: a finger taps a cell, a mouse clicks it again in the chosen row, and it
  becomes a field. Return, "Done" at its head or a press anywhere else (a row, a button, a tab) keeps what was typed;
  escape drops it. Scrolled out of sight, the field waits with what is in it.
  `did` is then `.Edit(row, col, cell)`, a `.Number` for a number column: put it in your data and call `changed`. The
  list form has no editing: open the row.
- **Row menus.** `actions`, the same `vein.Action` list as elsewhere: hold a row, or press the button at its end under a
  mouse. `did` is then `.Act(action, row)`.
- **Keys.** Arrows (with shift to choose), space, enter, shift+enter for the menu, escape, cmd+a, cmd+c. Left and right
  (Home and End for the first and last column) pick a cell in the row: it is outlined, enter types in it if its column
  `edits`, and escape goes back to the row. Copying gives your app the text (`.Copy`), for `clipboard.copy`.
- **Waiting and failing.** `loading`, `failed` (with a button to try again: `.Retry`) and `empty`.
- **Height.** It takes the height there is, or `h` points.

The Gallery's **Lists** tab has one with 100,000 invoices.

## Charts

```blood
chart.plot(mut v, e, "weight", chart.Plot { marks: [.Line { values: s.weights.clone(), fill: true, end: true }] })
```

Charts are a package of their own: `vein add chart`. Each chart is drawn with the same four things: the view, the look,
a key, and one struct of what it shows. Two calls are not charts and take what they need instead:
`chart.sparkline(values, 60.0, 26.0)` makes the struct of a small line with nothing round it, for a row, and
`chart.under_finger` says which of some places a finger is nearest. `chart.plot` draws everything that stands over
steps: say what to draw as `marks`, each with a value for every step.

```blood
chart.plot(mut v, e, "weight", chart.Plot {
    words: "Weight",
    marks: [
        .Dots { values: s.weighed.clone() },
        .Line { values: s.trend.clone(), fill: true, end: true },
        .Rule { value: s.goal, words: "Goal ${s.goal} lb" },
    ],
    at: s.days.clone(), names: s.day_names.clone(), dates: s.dates.clone(), window: 90.0,
})
```

| Mark | Draws |
| --- | --- |
| `.Line` | A smooth line; `fill` shades under it, `end` lights its last value. A long one is averaged |
| `.Band` | The stretch between two values: a likely range |
| `.Dots` | What a line was drawn from, while no more than 62 are in view. With `near`, one farther than that beyond the line does not stretch the scale; one past the scale stands at its edge as a ring |
| `.Bars` | Solid bars standing on 0, under it for a value below. Several stand side by side, or on each other with `stacked`; `name` puts each under the chart |
| `.Ranges` | A bar from `low` to `high` at each step, round at both ends; with a `.Line` over them for the average |
| `.Points` | A point at each value: against `at`, or bubbles by `sizes`. `groups` and `kinds` shade and name them, `trend` draws the line that fits |
| `.Candles` | A candle for each step from `open`, `high`, `low` and `close`: hollow where it closed higher, solid where lower |
| `.Rule` | A dashed line: a plan or an average. With `words`, a goal: far from a line's values it is a chip in the corner |

A step with no value, such as a day with nothing recorded, is `std.f32.NAN`: it has no bar and no dot, a line goes
from the value before it to the one after, a screen reader passes it by and the scale is made without it. A 0 is a
value, and is read as one. A line with one value is a dot with no ground under it, and a chart of one step writes only
the date at that step.

`at` places the steps (days, so that a gap stays a gap), `names` says what each is called, `window` shows that much and
lets the rest scroll back, `columns` with `today` is a week, and `axes: false` leaves only the marks. A finger reads one
step: `chart.plot_with(…) { mut v, move at => … }` hands it to what stands over the chart, so that one number on the page
shows the latest value and then the one being read, and `tells` sets a slide of yours to it. Take `plot_with` for what
stands right over the chart, which is drawn with the step being read; take `tells` where the step is shown elsewhere,
such as in another card: what stands above the chart then shows it one draw late. `scrolled` sets a slide of yours to
the first step in view while history rests further back than its newest, and to -1 otherwise, for words about that
stretch; another `window` comes back to the newest. A screen reader reads the chart step
by step from `names`; a step with no name is read with where it stands, "120, 1 of 30". A change of `marks` moves there
from what was drawn.

Every chart that is read, pies, radars and heat maps too and what `chart.under_finger` is around, is read the same
way by a mouse over it, and by the keys: Tab reaches it, Left and Right go a step, Home and End to the first and the
last, and Escape lets go. A screen reader finds a chart with `words` as a value and swipes up and down through its
steps, and says each one it or the arrows come to; around `under_finger`, where the words are yours, give it `words`
and say each step with `v.announce`. For a drawing of your own that is read so, see
[A drawing read along](behaviour.md#a-drawing-read-along).

A line with `shape: .Steps` is level across each step and goes straight to the next: a price, a plan.

```blood
chart.plot(mut v, e, "warmth", chart.Plot { names: s.days.clone(), marks: [
    .Ranges { low: s.coldest.clone(), high: s.warmest.clone(), name: "Range" },
    .Line { values: s.average.clone(), name: "Average" },
] })
```

A second axis is a line that is `aside`: it is read on a scale of its own, whose numbers are on the left, and the
legend points to them. Name both lines.

```blood
chart.plot(mut v, e, "both", chart.Plot { names: s.days.clone(), marks: [
    .Line { values: s.weight.clone(), name: "Weight" },
    .Line { values: s.steps.clone(), name: "Steps", aside: true },
] })
```

`lying: true` lays the bars down, a row for each step with its name and number: for names too long to stand under a bar.

Parts of a whole are a donut, or a pie with `hole: 0.0`. Each part's name, number and share stand beside the round, or
under it where there is no room, and the donut's middle says the part a finger is on:

```blood
chart.pie(mut v, e, "macros", chart.Pie { parts: [chart.Part { words: "Protein", value: 140.0 }, chart.Part { words: "Fat", value: 70.0 }] })
```

How much, by day or by row and column, is a heat map: a calendar from `first`, its first day counted from 1970, or a
grid of `rows` and `columns`:

```blood
chart.heat(mut v, e, "year", chart.Heat { words: "Steps", values: s.steps.clone(), first: .Some(s.first_day) })
```

A `tells` slide of yours is set to the cell a finger is on.

Bars and parts of one ink are told apart by their shade, so they read without colour.

A reading on a dial is a gauge:

```blood
chart.gauge(mut v, e, "water", chart.Gauge { words: "water", shown: "72%", value: 0.72 })
```

How much there is against a goal or a limit is a meter: a scale of fine strokes as wide as its box, with a needle at
the value and a mark at the goal. It sweeps out when it appears and travels to each new value without running `draw`:

```blood
vein.meter(mut v, e, "kcal", 1285.0, vein.MeterSpec { goal: 2545.0, words: "1,285 of 2,545 calories" })
```

A few things set against each other on several counts are a radar: a shape for each `chart.Series` over `axes` from the
middle. A finger reads one axis. What is left at each stage of a way is a funnel, each stage with its number and what
part of the first it is:

```blood
chart.radar(mut v, e, "phones", chart.Radar { axes: ["Speed", "Camera", "Battery"], top: 10.0, series: [chart.Series { name: "This one", values: [8.0, 9.0, 6.0] }] })
chart.funnel(mut v, e, "checkout", chart.Funnel { parts: [chart.Part { words: "Saw the offer", value: 4200.0 }, chart.Part { words: "Paid", value: 640.0 }] })
```

## Pieces of your own

- **Anything that can be pressed**: `vein.pressable` is a button around your own content, as tall as the content unless
  its box says otherwise. Buttons inside it work by themselves, and `body` gets how far it is pressed, from 0 to 1.
  A screen reader hears the words you give it, then what is written inside that they do not already say. To draw the
  ground and the states yourself too, take [the press without a look](behaviour.md#a-press).

```blood
let card = ui.Box { pad: ui.Insets.all(16.0), style: v.style(ui.Style { bg: .Some(e.of(e.theme.colors.card)), corners: .Squircle, radius: 20.0 }) }
vein.pressable(mut v, e, "run", "Open the run", card, .Open) { mut v, down =>
    vein.span(mut v, e, "name", "Morning run", .Headline, .Primary)
}
```

- **What the components do** is there for yours: `vein.aloud` says words to a screen reader alone, `vein.figures` sets
  a number whose digits roll, and `vein.in_section` tells whether it stands as a row of a section.
- **Colors of your own** go wherever an `Ink` does. Name them, and let each theme say how they look:
  `const PROTEIN: vein.Ink = .Own(0)` and `vein.Colors { own: [vein.tone(0xe0245eu32, 0xff5c8au32); 8] }`. `.Of(tone)` is
  one that no theme changes.
- **More from a control**: `vein.field` (a name apart from the hint, a keyboard, another height and size),
  `vein.StepSpec` (steps of 5) and `chart.plot` with marks ([Charts](#charts)).

## Themes

`vein.Theme {}` is Vein's look ([styling.md](styling.md)). Change any part of it:

```blood
let theme = vein.Theme {
    colors: vein.Colors { tint: vein.tone(0x7c3aedu32, 0xa78bfau32) }   // light mode, dark mode
    text: vein.Type { design: .Rounded }
    shape: vein.Shape { card: 14.0, control: 10.0, outline: 1.0 }
    space: vein.Space { density: 0.9 }
}
```

On an iPad, a Mac or in a browser, a page keeps to a column in the middle: see [how wide a page
is](#how-wide-a-page-is).

[Styling and animation](styling.md) says how to change one kind of component or one place, draw a knob or a track your
own way, and hook into the animations. `pkg/vein/foundation/theme.blood` and `pkg/vein/tokens/` list every field.

Bars, sheets and menus are solid panels, and a page that scrolls goes under a bar with a hairline.

- `vein.pane(mut v, e, key, box, .Bar, radius) { mut v, move e => ... }` puts your own content on a panel like theirs, with
  its color and shadow. Declare it after what it covers. A `button` of style `.Floating` is such a panel too.
- For your own fonts, list the files under `"fonts"` in `app.json` and use `design: vein.family("Name")`. See
  [fonts and icons](fonts-and-icons.md), which is also about icons on each platform.

## Room, and what fits in it

`v.room()` is the size of the container you are in; `v.room_in("key")` of one inside it. Use it for whatever has to
fit inside something. `v.width()` and `v.height()` are the page's, so inside a card they are too large by the card's
margins, and words cut to them are cut wrong.

`v.width()` is how wide what you stand in is. In a sheet, a popover or the panel of a `vein.bare.layer` it is that
panel. On the page of a `form` or a `navigation` it is the page's column with a phone's gap at each side, so
`v.width() - 2.0 * e.theme.space.margin` is as wide as a card there in every window: what you lay out on a phone
stands inside the page on a tablet and a desk too. A page of a `split_view` or a `sidebar_view` is as wide as its
column there, and above and under a sidebar's places it is the sidebar's width.

`v.height()` is the window's, and in a layer how high the panel is, or can be when what is in it decides. `v.window()`
is the window wherever you ask: use it where you mean the window, such as to choose between two layouts, to build a rect
for a `menu`, or to compare with `View.where_is`. `v.full_width()` is from side to side of the window or the panel, past
the page's column, for what runs on to those sides.

```blood
v.col("card", ui.Box { w: .Fill, pad: ui.Insets.all(16.0) }) { mut v =>
    let wide = v.room().w - 32.0
    vein.rich(mut v, e, "left", [vein.Run { words: s.words.clone(), color: e.color(.Primary) }], 17.0, wide, 3.0)
}
```

A box with `h: .Hug` is as high as what is in it, so ask it rather than adding up heights: a card that must know the
height of its rows gives them a `key` and asks `v.room_in("rows").h`. Before the first layout the answer is the screen,
or the guess you pass (`v.room(ui.Size { w: 320.0, h: 40.0 })`); the frame is laid out again before it is shown, so a
wrong guess is never seen. Ask a box whose width comes from outside it (`.Fill` or `.Fixed`): one that is as wide as
what you put in it cannot tell you how wide that may be.

Often there is nothing to measure. Three containers choose by their own size:

```blood
// The first child that fits with its words unbroken, else the last.
v.first_that_fits("head", ui.Box { w: .Fill }) { mut v =>
    v.row("wide", ui.Box { gap: 8.0, align: .Center }) { mut v => title(mut v, e); actions(mut v, e) }
    v.col("tall", ui.Box { gap: 8.0 }) { mut v => title(mut v, e); actions(mut v, e) }
}

// As many rows as fit the height, and a line for the rest.
v.col("today", ui.Box { w: .Fill, h: .Fixed(200.0) }) { mut v =>
    v.fit_rows("meals", ui.Box { w: .Fill, h: .Fill }) { mut v => for i in 0..s.meals.len() { meal(mut v, e, s, i) } }
    let more = v.left_out("meals")
    if more > 0 { vein.text(mut v, e, "more", "and $more more", .Footnote, .Secondary) }
}

// A row that goes on to the next line.
v.wrap_row("tags", ui.Box { w: .Fill, gap: 8.0 }) { mut v => for i in 0..s.tags.len() { tag(mut v, e, s, i) } }
```

What a box leaves out is not painted, cannot be touched or tabbed to, and is not read out.

- `first_that_fits` asks each child how wide and high it would like to be: words on one line, fixed sizes as given. Put
  the roomiest first. The last is shown when none fits, so make it one that always does.
- `fit_rows` needs a height from outside: `.Fill`, `.Fixed` or `max_h`. `left_out` is the answer for this same frame,
  also when the line it draws takes room that pushes one more row out.
- In a `wrap_row`, `gap` is between children and between lines, `align` places a child within its line, `justify` places
  the line, and a `.Fill` child takes what is left of its line.

What `vein` opens over the page (a menu, a held menu, a popover, a tooltip, suggestions, an alert or a dialog, the
palette, a toast, the keys of a selection) keeps itself in the window: clear of the status bar and the home indicator,
above the keyboard, in half of a split screen, on a phone lying down and at any text size. One that would be higher
scrolls, and words too long for their line in a menu, an alert or a phone's palette take another. There is nothing to
do in your app.

### How wide a page is

In a large window a `form` or a `navigation` page keeps to a column in the middle, its header with it. A page has one
of two columns:

| The page holds | You write | At most |
| --- | --- | --- |
| Rows, forms and words | nothing | `theme.space.widest`, 640 points: a row's value stays near its name |
| A table, charts, or a board or grid of cards | `e.wide_page()` for the page | `theme.space.wide`, 1200 points, or `widest` if that is larger |

```blood
vein.navigation(mut v, e.wide_page(), "sales", vein.Bar { title: "Sales" }, { _t => .Bar }) { mut v => s.figures(mut v, e) }
```

A `split_view` and a `sidebar_view` take the window, and each of their pages has a column of its own. Set `widest`
large to have every page fill its room. Sections are never put side by side by themselves, since a form has an order:
`vein.tiles` and `vein.aside` do that where you want it.

A `picture` or a `zoomable` that asks for more than `widest`, as with `v.width()` in a large window, takes the room it
stands in.

## Motion and drags

Everything that changes moves there, on springs that take over from where they are when you interrupt them. You write
nothing for it. With Reduce Motion on, values jump instead.

| Component | Under a finger |
|---|---|
| `toggle` | Drag the knob, or tap |
| `slider` | Follows from where you grab it and goes to where you tap, stretches a little past its ends with a knock, ticks at each step |
| `stepper` | Hold to repeat, faster after a while, until its limit; with no words, the minus and plus alone |
| `picker`, `tab_view`, `color_picker`, `rating` | Slide along the choices |
| `menu` | Slide over the rows and let go, also with the finger that opened it (`on_hold` opens one) |
| `context_menu` | Hold, then tap a line |
| `date_picker` | The month turns with the finger |
| `week_strip` | The week turns with the finger |
| `sheet` | Pull up to grow, down to close |
| `list`, `swipe_row`, `reorder`, `pager`, `wheel` | Swipe, lift and drop, page, spin |
| `chart` | Slide along to read values; with a `window`, drag back through history, press and hold to read |
| `under_finger` | The value under a finger sliding sideways, to hand a chart as its `mark` and say under it |

`vein.growing_field` is a chat's box: no fill behind the words, as high as they need up to a count of lines, which
`vein.growing_lines(mut v, e, text, width, most)` works out and `vein.growing_height(e, lines)` turns into points.

`vein.rich` is one paragraph of runs that differ, wrapped to a width: bold, italic, code, colors, `underline` and
`struck`. A screen reader reads it as one text. As in Apple's own text, the second of two lines is not left with one
short word alone: a word is taken down to it.

```blood
let ink = e.color(.Primary)
vein.rich(mut v, e, "left", [vein.Run { words: "You have ", color: ink }, vein.Run { words: "560 kcal", color: ink, face: ui.FACE_BOLD }, vein.Run { words: " left.", color: ink }], 17.0, v.room().w, 3.0)
```

`vein.rich_line` keeps the runs on one line and ends it in "…" where they are longer than the width: a name in a row.
`run.marking(typed, color)` cuts a run into the parts that show what was typed to find it, as a search's results do;
capitals and accents do not count.

```blood
let name = vein.Run { words: food.name, color: e.color(.Primary), face: ui.FACE_SEMIBOLD }
vein.rich_line(mut v, e, "name", name.marking(query, e.color(.Tint)), 17.0, v.room().w)
```

Rows in a `section` slide to their new places when others come or go. The page follows the keyboard as it moves.

An open `menu` or `popover` stays with the control it opened from: when the keyboard goes and a bar at the foot comes
down, so does it. `v.anchored(key, rect)` gives the same to a panel of your own: pass it the control's place as it was
touched in every draw while the panel is open, get its place now, and call `v.unanchor(key)` once it is closed.

Draw `alert`, `confirmation_dialog`, `menu` and `popover` in every draw and pass whether they are open. Inside an `if`
they cannot animate away.

`vein.prompt` is an alert with a line to write in, such as a name for what is being kept:
`vein.prompt(mut v, e, "name", s.naming, "Save as a meal", "", s.name, actions, { x => .Name(move x) }, { i => .Named(i) }, vein.FieldOptions { hint: "Meal name" })`.
A last `vein.FieldOptions` gives the line its hint, or a number keyboard. The line has the
keyboard as soon as the alert is up.

A sheet with `kept: true` in its bar is left only by its buttons: a tap outside does nothing and a pull springs back, as
with SwiftUI's `interactiveDismissDisabled`. For what would be lost, such as something not yet saved.

An alert's two buttons are laid out as [buttons side by side](#buttons-side-by-side) are, the one that cancels on the
left, or at the bottom when they are stacked. More than two are always stacked. Its title is in the headings
design, or in `Type.alert_design`: `vein.Type { headings: .Serif, alert_design: .Some(.System) }`.

## Arrive and strike

Two movements answer something the person did. Both run without `draw`, and with Reduce Motion both are left out.

`vein.arrive` brings what is new up into its place, once: a line just added, a page just chosen. Say it inside the box
that arrives. `vein.strike` gives a row a faint wash of the accent, with a bright line as its front edge, as it is done: a
set, a task, something off a shopping list. Say it after the row, in the same column, done or not, under a key of its
own. It sets out from the leading side; where the row's box stands at the end, say so, and what was pressed is seen
to cause it: `vein.strike(mut v, e, "struck", set.done, from: .Trailing)`. The wash covers a row 44 points tall; give
the height of a taller one as `tall:`.

```blood
for item in s.list {
    v.col_ix(item.id, ui.Box {}) { mut v =>
        vein.arrive(mut v, e, vein.Arrival { new: item.id == s.just_added })
        vein.check(mut v, e, "item", item.name.clone(), item.done, { on => .Done(item.id, on) })
        vein.strike(mut v, e, "struck", item.done)
    }
}
```

- What `arrive` is said of can be touched and read from the first frame. What comes at one moment is numbered with
  `order`, and comes one after another. `waits` holds it back, as under a launch screen. What takes the place of
  something else, such as the page of a tab, starts with some of it showing (`shows: 0.35`), so that nothing blinks.
- A box is new when it was not on the screen in the draw before. A row of a long list that draws only what is on screen
  is new again each time it is scrolled back to: there, `new` is true of what was just added and nothing else.
- `strike` takes no height, and what it lays over the row takes no touch. A row that was done before it was first shown stays still, and unticking shows nothing.
- A knock under the finger is yours to give, with the `haptics` plugin.

## Buttons side by side

Put buttons that belong together in `vein.buttons`. They sit side by side, and when their words do not fit like that,
in another language or at a large text size, they stand one over the other, each as wide as the row. Write the one that
goes ahead last: it is at the right end, or on top.

```blood
vein.buttons(mut v, e, "ask") { mut v =>
    vein.button(mut v, e, "later", "Not now", .Later, vein.ButtonSpec { style: .Bordered, fill: true })
    vein.button(mut v, e, "go", "Allow notifications", .Allow, vein.ButtonSpec { style: .Prominent, fill: true })
}
```

`fill: true` shares the row equally. A label longer than the whole row ends in an ellipsis, and `p.accessible` in a
test says so. A row of your own does the same as this with `ui.Box { stacks: true }`.

## Gestures of your own

A component can follow a finger without a field in your app's state:

```blood
let at = v.slide("at", 0.0)
v.col("card", ui.Box {}) { mut v =>
    v.shift(at.x, 0.0)
    if v.pan(.Sideways) is .Some(ev) {
        if ev.kind is .End { v.slide_to(at, 0.0, motion.SETTLE) } else { v.slide_hold(at, ev.dx, ev.vx) }
    }
}
```

`slide` remembers where the card is, `pan` hears the finger, and letting go springs it back at the speed it had. More
for the same job: `zoom` scales, `feel` ticks or knocks, `pan(.Repeat)` reports every frame while a finger rests, and
`keeps_focus` lets a button leave the keyboard open. `v.takes_focus()` after a text field gives it the keyboard when it
first appears, as a sheet with one thing to type does. `v.adjusts(less, more)` makes the button before it a value that
VoiceOver and the arrow keys take up and down, as a slider's is.

A screen reader has no swipe, drag or hold of its own to give you. `v.spoken_action` offers the same thing by name, with
nothing drawn: an action of the box it is declared in. VoiceOver says "Actions available" on what is in that box and
offers it in the rotor, TalkBack in its menu. No browser lets a screen reader have such actions, so on the web it is a
button that follows the thing and is described by it. `vein.swipe_row`, a list's rows, `vein.cell`, `vein.context_menu`,
`board` and a toast that stays declare their own.

The Tab key does not stop at it, as there would be nothing to see, so give somebody with only a keyboard a way of their
own: a press, a shortcut (`v.key`), or a part above that opens its actions by key.

```blood
v.stack("photo", ui.Box {}) { mut v =>
    v.spoken_action("Like", .Like)
    v.text_box("words", "A photo", .Fill, .Hug, ui.StyleId.none())
    if v.pan(.Hold) is .Some(ev) && ev.kind is .Start { v.answer(.Like) }
}
```

In a test, `p.act(mut app, "A photo", "Like")` does what a screen reader does there.

`pkg/ui/ext/gesture.blood` explains the rest, and `pkg/vein/lists/swipe.blood` is built with it.

A mouse or a pen over a box, and the keys while it has the keyboard, are read the same way, with no message of your
app's: `v.hover()` returns where the pointer is (a finger never hovers), `v.take_keys()` makes the box a stop of the Tab
key and returns Left, Right, Home, End and Escape, and `v.has_keys()` says whether it has the keyboard. Inside what
`zoom_by_fingers` zooms, a pointer at rest is told again when that has moved under it. `v.hover` takes
`View.follow` slides or `v.quiet_within` where `draw` should not run at every move. `pkg/ui/ext/hover.blood` has the rest.

Two fingers pinch and turn with `pan(.Pinch)`. `scale` is how many times as far apart they are as when it began, `turn`
how many degrees clockwise they have turned, and `dx`, `dy` how far their middle went:

```blood
let size = v.slide("size", 1.0)
let from = v.slide("from", 1.0)
v.col("photo", ui.Box {}) { mut v =>
    v.zoom(size.x)
    if v.pan(.Pinch) is .Some(ev) {
        let to = from.x * ev.scale
        if ev.kind is .Start {
            v.slide_set(from, size.x)
        } else if ev.kind is .End | .Cancel {
            v.slide_to(size, std.num.min<f32>(std.num.max<f32>(to, 1.0), 4.0), motion.SETTLE)
        } else {
            v.slide_hold(size, to, 0.0)
        }
    }
    body(mut v)
}
```

It comes when a second finger does, unless the first already scrolls a list or drags a control. In a test,
`p.pinch(mut app, "Photo", 2.0, 90.0)` does it, the last number being the degrees turned. On iPad, a Mac and the web,
two fingers on a trackpad do it too, as does Ctrl or Command with the wheel, on Android as well. Where nothing can be
pinched, it is a wheel, or the browser zooms its page as usual. In an app that is one large picture, such as a map or a
game, a pinch over a button would then blow up the buttons with the page: `"page_zoom": false` in app.json gives such a
pinch, and Command or Ctrl with + and -, to what is in the middle of the page instead.
What `zoom_by_fingers` zooms is also zoomed by a mouse's wheel and worked with the keys and a screen reader
([behaviour.md](behaviour.md#with-a-mouse-keys-or-a-screen-reader)).

### Taps on anything, and a frame drawn over things

A map, a board, a picture being edited or a chart has things on it that are no controls. `v.tap()` says where the
container was tapped or clicked, when it was no drag, no control in it took it and nothing covers it. A button smaller
than 44 points also takes a finger or a click a little beside it, as far as 44 by 44 about its middle, and what lies
there then hears nothing of it: not `v.tap()`, not `v.tap_over()`, and not the double tap of something zoomed that the
button is no part of. A tap is told
once; `clicks` is 2 for the second of a double tap. `v.pan(.Frame)` draws a frame to take several things with: the
mouse's left button draws at once, a finger holds still and then draws, and a finger that moves at once still scrolls or
moves what is under it. Let go without moving, a finger's hold is a long press: a frame of no size. Over a map, where
moving comes first, say `.ShiftFrame` instead: the mouse's plain drag then moves what is zoomed there and draws with
Shift held, a finger does as before, and your block hears the same.

What a finger did is told by its own times, also when a frame took long and it is only heard later: down and up within 0.42
seconds is a tap. It is on what the finger came down on, even if a draw moved that or covered it before the finger left. A
hold that a late frame gave too soon ends with `.Cancel`, so take back there what `.Start` began.

```blood
v.col("board", ui.Box { w: .Fill, h: .Fixed(420.0) }) { mut v =>
    // No zoom on a double tap, the last `false`: two taps are the app's.
    let z = v.zoom_by_fingers(3.0, false, 0.4, s.wide, s.high, .None, .Box, false)
    let across = v.live("across", 0.0, motion.SETTLE)
    let down = v.live("down", 0.0, motion.SETTLE)
    if v.pan(.Frame, .Some(across), .Some(down)) is .Some(e) {
        // The box follows the two slides, so `draw` need not hear of the moves.
        v.quiet_within(ui.Rect { x: -100000.0, y: -100000.0, w: 200000.0, h: 200000.0 })
        let corner = z.point(e.rect, e.x - e.dx, e.y - e.dy)
        v.answer(.Framed(e.kind, corner, z.point(e.rect, e.x, e.y), e.mods.shift))
    }
    if v.tap(.All) is .Some(t) {
        v.answer(if t.button == .Right || t.clicks == 2u32 { .Send(z.point(t.rect, t.x, t.y)) } else { .Pick(z.point(t.rect, t.x, t.y)) })
    }
    body(mut v, z)
}
```

`z.point` gives the point of what is zoomed under a point of the screen. `moves_x` and `moves_y` are set to the
size of the frame from its first corner, below zero to the left and up, in the same points; a box at that corner
follows them with `wider` and `taller`, as `gallery/board.blood` does. Near an edge of what `zoom_by_fingers` moves, it
moves on by itself and the first corner stays at its place on it. A mouse's right and middle button drag what is zoomed,
and its wheel zooms it. A drag with Command (Control on others) stays a `.Frame`'s, with `mods.cmd`; it moves what is
zoomed past what lies on it, and under a `.ShiftFrame`. A second finger ends the frame with `.Cancel` and pinches.

A box whose only control is for the keys and a screen reader, as the track of a slider, asks with `v.tap_over()`:
it hears a finger or the left button there too, and the control is not pressed by it, from beside either.

`v.tap(.All)` hears the right and the middle button too, and over that container the right button no
longer shows what a hold shows. `mods` in a tap and in a pan's event are the keys held, where there is a keyboard. In a
test see [testing.md](testing.md).

A picture or anything else to look at closely needs none of that. `vein.zoomable` pinches about the fingers' middle,
drags with a glide once it is zoomed in, zooms in and out again on a double tap, and springs back from too large or too
small, without running `draw` while it moves. Not zoomed in, a finger on it scrolls the page. A control inside it is
pressed by each tap of a double tap, which zooms all the same.

```blood
vein.zoomable(mut v, e, "plan", vein.Zoomable { h: 300.0, turns: true }) { mut v =>
    vein.picture(mut v, e, "picture", "asset:plan.jpg", "The floor plan", v.room().w, 300.0, vein.PictureSpec {})
}
```

### A map larger than the screen

A game's map, a relief or a chart with a million points is too much to lay out as boxes. `View.door` is a box that
shaders of your own, or a package's, paint on the graphics chip: the camera moves what is in it without `draw` running,
it is clipped, faded and covered like any box, and a tap says where in its world it was.

```blood
let camera = v.zoom_by_fingers(3.0, false, 0.4, wide, high)
let answer = v.door("world", ui.Box.fill(), ui.Door { draws: [move draw], camera: .Some(camera), wide, high, taps: true })
if answer.tap is .Some(tap) { v.answer(.Tapped(tap.x, tap.y)) }
```

`tap.mods` are the keys held, as in any tap. For a mouse that moves the ground from its edges, as in a strategy game,
see [behaviour.md](behaviour.md#with-a-mouse-keys-or-a-screen-reader).

The camera's `at` opens it on a point of the world, and `bounds: .Diamond` keeps the middle of the screen on a
diamond of land. A `tilt` of so many degrees sees the world as ground from above and to one side, which two fingers
then turn all the way round; a box over a place of it, such as a name, asks `v.pin(camera, x, y)` and goes along
([door.md](design/door.md#ground-seen-at-a-tilt) has a sample):

```blood
let camera = v.zoom_by_fingers(4.0, true, 0.5, wide, high, .None, .Box, true, .Some(50.0))
v.col("town", ui.Box { w: .Fixed(96.0), h: .Fixed(24.0) }) { mut v =>
    v.pin(camera, town.x, town.y, 0.0, 0.5, 1.0)
    vein.span(mut v, e, "name", town.name, .Caption, .Primary)
}
```

For shapes in three dimensions, such as real meshes, `ui.Door { depth: true }` gives
the door a depth buffer of its own. A screen reader hears nothing of what a door paints, so say what matters in words
beside it. A shape too large to make in code can be a file of `assets/` (`ui.Kept.asset`). A shader of your own is
Blood too, in a folder called `shader`: `vein shaders` turns it into what every screen takes. A record is the struct its `vs`
takes, packed as the fields stand, and a vertex of the shape is the one it calls `shape`. [door.md](design/door.md) has the parts. For sprites and textured ground there is a package,
[life](https://github.com/jersco/life).

### Without drawing the screen again

`slide` and `spring` hand `draw` a number, so `draw` runs in every frame while it moves. To move, grow, fade or recolor
a box, give `draw` only the target: `v.live` is the number, and `v.follow` says how the box looks at two or three of its
values. The screen is then only painted until the number has arrived, and touches and VoiceOver go along. With one
stop or more than three nothing would follow, so a test fails on it and says so.

```blood
let up = v.live("up", if s.open { 1.0 } else { 0.0 }, motion.SETTLE, 0.0)
v.col("panel", ui.Box {}) { mut v =>
    v.follow(up, [ui.Stop { at: 0.0, y: 300.0, opacity: 0.0 }, ui.Stop { at: 1.0 }])
    body(mut v)
}
```

`follow_last` binds a button, canvas or text. A new target on the way keeps the speed, and with Reduce Motion the box is
there at once. `draw` does not run while the number moves, so never place or paint anything by `up.x`, and keep
declaring what should be seen on its way out, and ask `v.draw_when_there(up)` to hear once that it has arrived, so
that what is shut can be left out. A number you send back each time it arrives, to go to and fro for as long as it is
there, asks with `v.draw_when_there(at, true)`, and then moves only while what follows it can be seen. Neighbours stay where they are: for a size that moves them, use `spring`.

`v.trail("lag", hand, motion.SETTLE)` is a number that goes after one a finger moves, and stays the farther behind
the faster the finger is. Follow `hand` on one box and the trail on a box inside it with opposite turns, and a card
leans as it is pulled along, still without `draw`. With Reduce Motion it is wherever `hand` is.

With Reduce Motion, and in a test without `p.animations()`, a live number is at its target at once. `v.snaps()` says
so, for what tells your app something only once a movement has been seen.

A finger can take such a number with `v.drag`. It moves with the finger, gives like a rubber band past the first and
last rest, and flies to a rest with the finger's speed. `draw` runs only to hear that it began, came nearer to another
rest (a moment for `v.feel`) or was let go:

```blood
let at = v.live("at", if s.open { 1.0 } else { 0.0 }, motion.SETTLE)
v.col("panel", ui.Box {}) { mut v =>
    v.follow(at, [ui.Stop { at: 0.0, y: 300.0 }, ui.Stop { at: 1.0 }])
    // 300 points up make 1.0.
    if v.drag(at, .Vertical, -300.0, [0.0, 1.0], motion.SETTLE) is .Some(.LetGo { rest }) && rest == 0.0 { v.answer(.Close) }
    body(mut v)
}
```

What `draw` says stays the target: a rest your app does not agree with is left again.

For a list, a dial or a strip of your own, which stops anywhere between two ends, there is `v.glides`. The number is the
finger's, not the app's: `v.glider` gives it its first value and keeps it from then on. Let go, it runs out as a flicked
list does, and `draw` never runs for any of it:

```blood
let at = v.glider("at", 0.0)
v.col("window", ui.Box { w: .Fill, h: .Fixed(44.0) }) { mut v =>
    // A point to the left makes one more, from 0 to 600.
    v.glides(at, .Sideways, -1.0, 0.0, 600.0)
    v.row("strip", ui.Box {}) { mut v =>
        v.follow(at, [ui.Stop { at: 0.0 }, ui.Stop { at: 600.0, x: -600.0 }])
        body(mut v)
    }
}
```

## A track of your own, and things to carry

`vein` has one slider, and it moves lists' rows and boards' cards itself. A track with two thumbs, or things you carry
from one place to another, you write yourself, in about thirty lines from public parts. Both recipes work with a finger
and a mouse, and both have a way without dragging. `pkg/testing/recipe_tests.blood` runs them.

A range between two thumbs:

```blood
/// Two thumbs on one line, for a range from 0 to `most`.
pub fn price_range<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, low: u64, high: u64, most: u64, send: |u64, u64| -> Msg) {
    v.stack("range", ui.Box { w: .Fill, h: .Fixed(44.0) }) { mut v =>
        // How far a thumb can go: the room less its own width.
        let span = std.num.max<f32>(v.room().w - 44.0, 1.0)
        let at = span / most.to_f32()
        // A finger or a mouse takes the nearer thumb. A page still scrolls up and down under it.
        if v.pan(.Sideways) is .Some(ev) {
            let n = (ui.clamp01((ev.x - ev.rect.x - 22.0) / span) * most.to_f32() + 0.5).to_u64()
            v.answer(if n < low || (n <= high && n - low < high - n) { send(n, high) } else { send(low, n) })
        }
        // A tap on the line beside the thumbs brings the nearer one. A thumb has its own button, which takes it.
        if v.tap() is .Some(t) {
            let n = (ui.clamp01((t.x - t.rect.x - 22.0) / span) * most.to_f32() + 0.5).to_u64()
            if n != low && n != high {
                v.answer(if n < low || (n <= high && n - low < high - n) { send(n, high) } else { send(low, n) })
                v.feel(.Tick)
            }
        }
        v.col("line", ui.Box { w: .Fill, pad: ui.Insets.xy(22.0, 20.0) }) { mut v =>
            vein.shape(mut v, "all", .Fill, .Fixed(4.0), e.color(.Tertiary), .Capsule, 2.0)
        }
        v.col("chosen", ui.Box {}) { mut v =>
            v.shift(22.0 + low.to_f32() * at, 20.0)
            vein.shape(mut v, "part", .Fixed((high - low).to_f32() * at), .Fixed(4.0), e.color(.Tint), .Capsule, 2.0)
        }
        // The arrow keys and a screen reader move a thumb by one, and no further than the other.
        let same = send(low, high)
        thumb(mut v, e, "Lowest", low, low.to_f32() * at, same.clone(), send(if low > 0 { low - 1 } else { 0 }, high), send(std.num.min<u64>(low + 1, high), high))
        thumb(mut v, e, "Highest", high, high.to_f32() * at, same, send(low, if high > low { high - 1 } else { low }), send(low, std.num.min<u64>(high + 1, most)))
    }
}

fn thumb<Msg>(mut v: ui.View<Msg>, e: vein.Env, words: str, value: u64, x: f32, move press: Msg, move less: Msg, move more: Msg) {
    v.stack(words, ui.Box { w: .Fixed(44.0), h: .Fixed(44.0) }) { mut v =>
        v.shift(x, 0.0)
        v.col("dot", ui.Box { pad: ui.Insets.all(10.0) }) { mut v => vein.shape(mut v, "in", .Fixed(24.0), .Fixed(24.0), e.color(.Primary), .Circle, 12.0) }
        // Its words are for a screen reader, and it shows nothing of its own but the keyboard's ring, round the dot.
        let round = v.style(ui.Style { corners: .Circle, ..e.unseen() })
        v.button_box("hit", words, .Fill, .Fill, round, move press)
        v.describe(0u8, "$value")
        v.adjusts(move less, move more)
    }
}
```

`price_range(mut v, e, s.low, s.high, 100, { low, high => .Price(low, high) })` puts it on the page. `v.adjusts` is what
lets the arrow keys and a screen reader move a thumb. A pan is a finger that moves, so a tap is asked for on its own,
with `v.tap()`. For a track
that stands up, pan with `.Vertical` and measure along `ev.y`; a finger on it then does not scroll the page.

Things carried between boxes, with the box under the finger lit:

```blood
/// Things in boxes. Drag one into another box, or press it to send it to the next one.
pub fn sorting<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, boxes: [str], things: [str], inside: Vec<u64>, over: Option<u64>, lit: |Option<u64>| -> Msg, moved: |u64, u64| -> Msg) {
    v.col("boxes", ui.Box { w: .Fill, gap: 8.0 }) { mut v =>
        let places: Vec<ui.Id> = [v.scope_id().child(boxes[b]) for b in 0..boxes.len()]
        for b in 0..boxes.len() {
            let ground = if over == .Some(b) { e.color(.Tint).with_alpha(0.25) } else { e.color(.Tertiary).with_alpha(0.12) }
            let plate = v.style(ui.Style { bg: .Some(ground), radius: 12.0, corners: .Rounded })
            v.wrap_row(boxes[b], ui.Box { w: .Fill, gap: 8.0, align: .Center, pad: ui.Insets.all(12.0), style: plate }) { mut v =>
                vein.span(mut v, e, "title", boxes[b], .Headline, .Primary)
                for n in 0..things.len() {
                    if inside[n] != b { continue }
                    v.stack(things[n], ui.Box { w: .Hug }) { mut v =>
                        // The thing goes where the finger goes, over what is around it.
                        let x = v.slide("x", 0.0)
                        let y = v.slide("y", 0.0)
                        v.shift(x.x, y.x)
                        if v.pan(.Any) is .Some(ev) {
                            let to: Option<u64> = .None
                            for i in 0..places.len() { if v.where_is(places[i], ui.Rect.zero()).contains(ev.x, ev.y) { to = .Some(i) } }
                            if ev.kind is .End | .Cancel {
                                v.slide_to(x, 0.0, motion.SETTLE)
                                v.slide_to(y, 0.0, motion.SETTLE)
                                if ev.kind is .End && to is .Some(i) { v.answer(moved(n, i)) } else { v.answer(lit(.None)) }
                            } else {
                                v.slide_hold(x, ev.dx, ev.vx)
                                v.slide_hold(y, ev.dy, ev.vy)
                                v.answer(lit(to))
                            }
                        }
                        // A screen reader is offered every other box as an action of this one.
                        for i in 0..boxes.len() { if i != b { v.spoken_action("Move ${things[n]} to ${boxes[i]}", moved(n, i)) } }
                        v.col("above", ui.Box { w: .Hug, style: v.style(ui.Style { overlay: x.x != 0.0 || y.x != 0.0 }) }) { mut v =>
                            vein.chip(mut v, e, "chip", things[n], false, moved(n, (b + 1) % boxes.len()))
                        }
                    }
                }
            }
        }
    }
}
```

The app keeps which box each thing is in, and which box is lit: `lit` sets that, and `moved` puts a thing in a box and
puts the light out. A press on a thing sends it to the next box, which is the keyboard's way; a screen reader is offered
every box by name. For rows that are reordered in one list, or cards in columns, use `board.columns` or a list instead.

## Text that stops

`vein.text` and `v.text_box` take `lines`, the most lines the words may take. Where there is more, the last line ends in
"…" at a word; a word so long that this would leave half the line empty is cut inside. 0, the default, is as many as it
needs. A screen reader still has all of it.

```blood
vein.text(mut v, e, "about", s.about.clone(), .Body, .Primary, if s.open { 0 } else { 3 })
if v.cut_off("about") || s.open { vein.button(mut v, e, "more", if s.open { "Less" } else { "More" }, .More) }
```

`v.cut_off(key)` says whether the text `key`, or a text in the box `key`, was cut. The screen is laid out first, so a new
text answers in the draw after, which Vein runs by itself. Opened, nothing is cut, so ask your own state too. `lines`
limits how high the text grows: a height you give it yourself is kept, and it shows what fits in that. A limited text
changes without moving.

## Text that moves

Components move their own numbers and words when they change. The digits that changed in the value of a `row`, a
badge, a stepper's number, a `reading`, a dial, a gauge or the now bar's figure roll, up when the number grows and down
when it falls. A screen's title and a button's words fade into the new ones. A theme turns this off or picks another way:

```blood
vein.Theme { text_motion: vein.TextMotion { numbers: .Fade, words: .None } }
```

For text of your own, say it after the text:

```blood
v.text_box("total", "${s.steps} steps", .Hug, .Hug, big)
v.transition(.Number)

v.text_box("state", s.state.clone(), .Hug, .Hug, small)
v.transition(.Swap)
```

| Way | What happens |
|---|---|
| `.Number` | Only the digits that changed move, one after another from the right |
| `.Fade` | The old words fade out as the new fade in |
| `.Swap` | The old words leave upward and the new come from below |
| `.Push` | The new words push the old ones to the side |

A number that rolls has digits of one width, as with `ui.Font.tabular`, so that it stays where it is. So do the clocks
of `vein.ticking`.

A number whose digits do not say which way it went, such as a countdown written as a time, takes its value too:
`v.transition(.Number, seconds_left)`.

Nothing moves the first time a text is drawn, and a text is known by its key. So a list that is sorted, with rows keyed
by what they show, moves no digits. A row keyed by its place (`row_ix`) would roll to the number that took its place.
Typed text and `ui.ticking` text do not move. A number that changes many times a second, under a finger on a slider, is
right at once. A change of size or weight glides.

`fade_in` is for words that are added, such as an answer that streams in. Only the new ones come in, by word, line or
letter, and a text that only wraps anew plays nothing. Declare the answer while it is still empty to have its first
words come in too:

```blood
v.text_box("answer", s.answer.clone(), .Fill, .Hug, body)
v.fade_in(.Words)
```

`letters` is your own motion for each letter, as stops: where a letter is `at` seconds after it starts, and `each`, on
the first stop, how long after one letter the next starts. The last stop is where it stays:

```blood
v.text_box("title", "Well done", .Hug, .Hug, big)
v.letters([ui.Letter { at: 0.0, dy: 8.0, alpha: 0.0, each: 0.02 }, ui.Letter { at: 0.3 }])
```

An icon that becomes another cross-fades into it by itself. `symbol` makes one bounce each time a number changes, or
pulse while something goes on:

```blood
v.system_symbol("bell", "bell", 24.0, 17.0, ui.FACE_REGULAR, .StyleInk)
v.symbol(.Bounce(s.added))
v.system_symbol("mic", "mic", 24.0, 17.0, ui.FACE_REGULAR, .StyleInk)
v.symbol(.Pulse)
```

What goes on for ever moves only while it can be seen: a pulsing icon, a skeleton, the pulse line of a wait. Scrolled
away, under a cover or behind a sheet's dimming it holds still and asks the screen for nothing, so there is no need to
stop it yourself.

`draw` runs once for each change, and the painter moves the letters. With Reduce Motion on, everything is a plain fade
and nothing bounces or pulses. A screen reader hears the new words once. A paragraph that Vein cannot cut into the same
lines as the screen does, such as one with a word longer than a line, changes without moving. Letters that join, as in
Arabic, and emoji are never cut apart: they come in by word.

## What changes out of sight

A screen reader says nothing by itself when something appears or changes away from where it stands.
`v.announce("Saved")` tells it: call it in every draw while the news stands, after what it is about, and it is said
when it first appears or changes. `v.announce(words, true)` is for a failure, which does not wait its turn in a browser.
`toast` announces its words, a page says when a pull to refresh has finished, and a `list` row moved with VoiceOver
says its new place, as "3 of 8". A test counts what was said with `p.heard("Saved")`.

## Drawing and scripted movement

`v.canvas` draws shapes of your own. A `Path` is an outline of lines and curves, `map` bends one, and `fill` colors it:

```blood
let drop = ui.canvas.Path.at(50.0, 0.0).curve(90.0, 50.0, 90.0, 100.0, 50.0, 100.0).curve(10.0, 100.0, 10.0, 50.0, 50.0, 0.0)
v.canvas("drop", ui.Size { w: 100.0, h: 100.0 }) { mut g, _t => g.fill(drop, ink) }
```

`cut` takes a hole out of a path: `Path.oval(50.0, 50.0, 80.0, 80.0).cut(Path.oval(50.0, 50.0, 40.0, 40.0))` is a ring. The
hole may reach over the edge and takes a bite out of it.

One canvas holds 128 triangles and 256 strokes, and a filled curve takes about 20 to 40 triangles. `g.missed()` says how
many did not fit, and a test's `p.accessible` fails on it. Draw those in a second canvas on top.

A spring is for something on its way somewhere. A character that breathes, a level that dances or a mark that turns into
another moves by the clock. Give it a box, and a painter that `App.paint` is asked for again and again without `draw`
(`moving:`, in times a second):

```blood
v.col("dot", ui.Box { w: .Fixed(16.0), h: .Fixed(16.0) }) { mut v =>
    v.painted(ui.Painted { painter: DOT, tint: e.color(.Tint), moving: 60 })
}
```

```blood
fn paint(_s: Self, mut g: ui.canvas.Ctx, p: ui.Painted) -> bool {
    if p.painter != DOT { return false }
    g.circle(ui.canvas.Pt.new(8.0, 8.0), 6.0 + std.f32.sin(p.t * 4.0), p.tint)
    true
}
```

`p.t` is the seconds since the box appeared. When `p.index` changes it is also told `p.was`, `p.since` and `p.held`, to
ease from the one to the other, and the rest of what it draws it reads from the app. It is painted only while it can be
seen, stands at `t` 0 under Reduce Motion and in Low Power Mode, and no more once it calls `g.rest()`. A stroke that only
slides, fades, swells or spins needs no painter: give it a `ui.canvas.Drift`.

Where the movement changes what is laid out, work it out in `draw`: `v.since("wave")` is the seconds since a draw first
asked for that name. The screen is drawn at every refresh for as long as you ask, so stop when it is over, and do not ask
when `system.look.calm` says that someone wants less motion. Timers and both clocks keep going when `vein dev` swaps your
code in.

## Calendar and week strip

`date_picker` is a month of days, `week_strip` seven days in a row. Both mark today by themselves, write month and
weekday names and start the week as the owner of the phone does, and turn under a finger without drawing again.

```blood
vein.date_picker(mut v, e, "due", s.date, s.month) { d => .Due(d) }
vein.week_strip(mut v, e, "week", s.date) { d => .Day(d) }
```

The strip keeps no state of its own: a turn sends the same weekday of the week it came to. It has the month over it and,
away from today, a key back; `head: false` leaves both out.

What a day says beside its number is a `vein.DayMark`: `share` is how much of what it aimed for the day got (1 is done,
0 is only planned), `words` what a screen reader says for it. One `mark` for all the days says how they are drawn:
`.Line` a short bar, `.Strokes` five upright strokes for an amount, `.Ring` a dial round the number.

```blood
let marks: Vec<vein.DayMark> = [vein.DayMark { day: s.date, share: 0.6, words: "900 calories" }]
vein.week_strip(mut v, e, "week", s.date, { d => .Day(d) }, vein.WeekSpec { marks, mark: .Ring, last: .Some(e.today()) })
```

`first` and `last` bound what can be picked: days outside are dim, and neither goes past their weeks or months. A
calendar's `from` makes a run of days from there to the chosen one:

```blood
vein.date_picker(mut v, e, "stay", s.leaves, s.month, { d => .Stay(d) }, vein.DateSpec { from: s.arrives })
```

`date_range` is that calendar for a whole run: the first press says where it starts, the next where it ends.

```blood
vein.date_range(mut v, e, "weeks", s.weeks, { t => .Weeks(t) }, vein.RangeSpec { spans: true })
// in `on`:  .Weeks(t) => if s.weeks.follow(t) { s.load(s.weeks.from, s.weeks.to) }
```

`spans` offers "Last 7 days", "Last 30 days", "This month" and "Last month" above the calendar. `follow` is true when
both ends stand, and the app keeps one `vein.DateRange` in its state.

```blood
vein.time_field(mut v, e, "starts", "Starts", s.minutes, s.starts, { move t => .Starts(t) })
// in `on`:  .Starts(t) => if s.starts.follow(t) is .Some(m) { s.minutes = m }
```

A `time_field` takes minutes after midnight. Under a finger it is a wheel. With a mouse it is a field: type "14:30",
"930" or "2:30pm", or step with the arrow keys, a minute at a time and an hour with shift. It writes the time as the
owner of the device does. `vein.parse_time("2:30pm")` reads a typed time the same way, as minutes after midnight, or
`.None` for words that are not one.

## Numbers and dates

Write them with the `Env`, and they come out as the owner of the phone writes them: the signs, the grouping, the order
of a date, the 24-hour clock and the day a week begins with. The words are in the app's language: see
[other languages](translations.md).

```blood
let e = s.system.env(vein.Theme {})
e.whole(12540.0)                  // "12,540", or "12.540", "12 540", "12,540"
e.decimal(1234.5, 2)              // "1,234.50"
e.percent(0.25)                   // "25%"
e.short(12540.0)                  // "12.5K": tell a screen reader `e.whole`
e.amount(82.5, 1, "kg")           // "82.5 kg", with a space that does not break
e.date(s.day, .Medium)            // "Dec 24, 2026"; .Short .Long .DayMonth .Month .WeekdayDay
e.day(s.day, .Medium)             // "Today", "Yesterday", "Tomorrow", else the date
e.today()                         // the day it is where the phone is, to mark in a calendar
e.date_of(s.moment)               // the day of a moment, as `cmds.now()` gives one, where the phone is
e.clock(s.moment)                 // "2:05 PM" or "14:05"
e.first_weekday()                 // 0 Sunday to 6 Saturday
e.month_name(12, false)           // "December"
e.weekday_name(4, true)           // "Thu"
```

A field for numbers gets what the person typed, with their decimal comma where they write one. Read it with the same
`Env`, never with `std.num.parse_f64`:

```blood
let typed: Option<f64> = e.parse_decimal(s.weight)     // "82,5" in Germany is 82.5
```

There is nothing for money: a currency has its own places and its own side of the number, so do not glue a sign to
`decimal`.

A test phone is American. `p.locale(testing.germany())` makes it another: see `pkg/testing/locales.blood`.

## Clocks and time

A countdown, a stopwatch and "3 min ago" are `vein.ticking`. The words change by themselves, without your app being
asked to draw. They move only while they can be seen, and one timer serves every clock on the screen.

```blood
struct Rest { sent: f64, ends: f64, over: bool }
enum Msg { Start, Over }

fn draw(s: Rest, mut v: ui.View<Msg>, e: vein.Env) {
    vein.ticking(mut v, e, "left", .Down(s.ends), .LargeTitle, .Primary)    // 1:30, then 1:29, down to 0:00
    vein.ticking(mut v, e, "sent", .Ago(s.sent), .Footnote, .Secondary)     // now, then 3 min ago
    vein.button(mut v, e, "go", "Rest", .Start)
}

fn on(mut s: Rest, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Start => { s.sent = cmds.now(); s.ends = cmds.now() + 90.0; s.over = false; cmds.at(s.ends, .Over) }
        .Over => if cmds.now() >= s.ends { s.over = true }
    }
}
```

- A moment is a number of seconds since 1970. `cmds.now()` is the moment of the event you are handling.
- Keep moments, not counts. A count that goes up each time a timer fires falls behind as soon as the app is in the
  background; `cmds.now() - started` never does.
- `cmds.at(moment, msg)` sends a message when the clock gets there, and at once on return if the app was away then.
  `cmds.after(duration, msg)` is for short waits, such as holding back a search until the typing pauses.
  A message that changes nothing the screen shows, a timer that only looks after sounds say, calls `cmds.unseen()` and costs no draw.
- The words keep room for the longest they are likely to be, so nothing beside them moves when 9:59 becomes 10:00.

In a test the clock is the test phone's: `p.wait(mut app, 90.0)` is over at once, `p.away(mut app, 600.0)` is ten
minutes in a pocket, and `p.set_time(mut app, t)` is the person changing the phone's time.

## Speed

`vein.table` with 100,000 rows of three columns, one of them summed. A release build in the test harness on a Mac: layout
and the app's own work, without the graphics.

| | Time |
|---|---|
| Open, the column added up | 5 ms |
| One step of scrolling | under 0.5 ms |
| Sort by a number, and draw | 13 ms |
| Sort by words, and draw | 15 ms |

Sums and the sorted order are kept: a frame adds and sorts nothing. Call `changed` when your rows are there and when
they change, or the columns are added up again in every frame.

`vein measure gallery` lets a scripted finger use a Release build for about 50 seconds. On the iPhone 17 Pro **simulator**
on a Mac, in milliseconds a frame:

| | App, middle | App, 95% under | Longest | Graphics, middle |
|---|---|---|---|---|
| Flick through 100,000 rows | 0.7 | 2.4 | 3.5 | 0.3 |
| Swipe back and open again | 2.3 | 4.1 | 7.0 | 0.3 |
| Scroll a page of controls | 1.7 | 3.2 | 6.6 | 0.3 |
| Pull a sheet up and down | 0.6 | 2.2 | 7.9 | 0.2 |
| Slide along the tab bar | 1.9 | 2.7 | 8.8 | 0.4 |

A 120 Hz screen gives 8.3 ms. The first frame after launch takes 16
to 18 ms.

So there is room for 120 frames a second, and the app asks the screen for that. **It has not been seen on a 120 Hz screen
yet**: the simulator shows 60, and a phone may be slower than a Mac. Waiting for the screen to hand back a buffer is not
included.

It measures on your iPhone if one is connected. There it also prints how long every picture stayed on the screen. For your
own app, write a `measure.json`: `vein help measure` says how.

To watch the app while you use it yourself, start a Release build with `-BLOOD_TIMES 1` (Xcode: Edit Scheme, Arguments) and read the log. It also
counts missed refreshes. With `-BLOOD_TIMES 2` it names every frame over 4 ms.

## Not there yet

- Pinch by two fingers on a trackpad in an Android app, and turning with them on iPad or a Mac.
- VoiceOver reaches swipe actions and moving rows in `list` and `swipe_row`, not in `reorder`.
