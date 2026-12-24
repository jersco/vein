# Components

Names follow SwiftUI. All of them are drawn by Blood, follow your theme, dark mode and text size, and none needs another
library. To see them, run the Gallery.

| For | `sui` |
|---|---|
| Screens | `navigation_stack` and `Path` (push, swipe back), `navigation` and `screen` ([a page's header](#headers-tabs-and-the-button-between-them)), `navigation_link`, `tab_view`, `sidebar_view` ([settings windows](#settings-windows)) |
| Groups | `section`, `form`, `disclosure_group`, `group_box`, `row`, `spacer`, `divider` |
| Long lists | `list` ([lists.md](lists.md)), `lazy_section`, `lazy_grid`. 100,000 rows are fine |
| Buttons | `button`, `buttons` ([side by side](#buttons-side-by-side)), `button_row`, `icon_button`, `action_button`, `floating_button`, `chip` |
| Choices | `toggle`, `check`, `slider`, `stepper`, `rating`, `picker_segmented`, `picker_menu`, `picker_inline`, `color_picker` |
| Dates and times | `date_picker` and `week_strip` ([calendars](#calendar-and-week-strip)), `date_wheel`, `time_picker`, `duration_picker`, `wheel` for anything else |
| Typing | `text_field`, `field` (a label, a note, a unit), `text_editor`, `growing_field`, `secure_field`, `search_field` |
| A chat | `composer`, `working` ([below](#a-chat)) |
| Over the screen | `sheet` (drag it), `alert`, `confirmation_dialog`, `menu`, `context_menu`, `popover`, `cover`, `toast` |
| Under a finger | `swipe_row`, `reorder`, `pager`, `carousel`, `scroll_row` |
| Showing | `text`, `span`, `reading` (a number that matters: large, rolling to a new value), `label`, `labeled_content`, `badge`, `image` ([icons](fonts-and-icons.md#icons)), `picture`, `avatar`, `content_unavailable`, `linked_text` (a sentence with links in it) |
| Charts | `line_chart`, `bar_chart`, `track_chart`, `sparkline`, `ring_chart` |
| Waiting | `progress_view`, `progress_parts` (steps that can be counted), `activity`, `gauge`, `skeleton`, `placeholder` |
| Under way | `now_bar`: a workout, a timer, an order, over the tabs ([below](#what-is-under-way)) |
| Looks | `glass`, `glass_group`, `shape` |

`maps.map`, `video.player`, `web.page` and `camera.preview` go in a screen the same way. `camera.live` is drawn by Blood, so it can also be animated. See [device.md](device.md).

```blood
sui.section(mut v, e, "wifi", "Network", "") { mut v =>
    sui.toggle(mut v, e, "on", "Wi-Fi", s.wifi) { on => .Wifi(on) }
}
```

- There are no bindings. A control shows the value you pass and sends a message; `on` saves the new value.
- `e` is a `sui.Env`: your theme, dark mode, text size and safe area. Keep a `system: sui.System` in your app, which is
  kept up to date for you, and start `draw` with `let e = s.system.env(theme)`, as the gallery does.
- Inside a `section`, a control becomes a full-width row. Use `row` to put several in one row.
  In a loop, a plain `v.col_ix(i, ui.Box {})` around each keeps them rows. A column with a gap, padding, a size or a
  style is a layout of your own: what is in it is drawn as it is.
- A `sheet` opens half high with `Detent.Medium`, fills the screen with `.Large`, and is as high as what is in it with `.Fit`.
- A `cover` takes the whole window, under the bar of a sheet, until it is left there. Its body fills the window and is
  told what to keep clear of: `v.col("page", ui.Box { h: .Fill, pad: clear })`. `kept` leaves only your own buttons.
- Draw sheets, alerts and menus last, in a full-screen `stack`. A menu opens over `s.system.pressed`,
  the control just tapped, so save that when you open it. `menu_beside` leaves the control in sight, for a menu
  opened with `on_hold`. For what can be done with a row or a picture, `context_menu` keeps its own state: see
  [lists](lists.md).
  A menu opens under its button, or above it where there is more room, and is as wide as its longest line.
  `Action { divider: true, ... }` draws a line above a choice, and `header: "Exercises"` titles the part it starts.
- A `SheetBar` can put a sheet aside with a symbol (`cancel_symbol: "chevron.down"`), and have a filled confirm
  (`prominent: true`) that is faint and dead until it can be used (`disabled: true`).
- A `.Medium` sheet is glass where the theme has it. `solid: true` hides what is behind it.
- A body that opens with a large title of its own gives the bar `collapses: 44.0`: the bar shows `title` only once
  the body has scrolled that far.
- **Open at a row**: `v.reveal()`, called first in the row's body, scrolls the scroll view around it so the row is in
  the middle, once: a long list of choices opens at the chosen one. It does so again when the page or sheet is opened
  again, or when the `turn` you give it changes. `align: ui.ScrollAlign.Nearest` moves only as far as it must.
- A sheet over a sheet: give the one on top `stacked: true`, and the one under it `covered: true` while it is there.
  The top one stands a little lower with no grabber, and the one under draws back and darkens behind it.
- **A head over the page**: `layered_sheet` puts `head` above a page that scrolls under it, a box over its foot and
  menus in `over`. With `hangs: 98.0`, the points the head is high, it hangs over the page instead: the page starts
  below it and passes under it and the grabber. A list in such a page gives the same height plus 10.5 as `pin_top`, so
  that `scroll_to` lands below the head. A screen reader still comes to the head first. For another part that is
  declared late only to be drawn on top, `v.reads_first()`, called first in its box, does the same.
- **Open as the app starts**: a sheet, a cover or any other overlay that is open in the first draw is there at once and
  does not come up, so a welcome screen shows nothing of the app under it.
- **A ground of its own**: a cover stands on `theme.colors.background`. Give it an `Env` with another one, such as black
  for photos: `let dark = e` and `dark.theme.colors.background = …`.
- **A chat in a sheet**: the `foot` of a `layered_sheet` is a `sui.sheet_foot` with a `sui.composer` in it. What scrolls
  fades out above the box, however far it grows, and `sui.sheet_foot_h(mut v, key, guess)` says how tall it turned out
  where the page has to know. What floats over the end of the chat, such as a key back to the newest message, goes in
  `over`: `sui.icon_button(mut v, e.in_bar(), …)` stands on a ground of its own there.
- **A title of your own in a sheet**, such as a running clock that opens a menu: `sui.headed_sheet`. Here the bar's
  middle is any view, and its foot stays under the scrolling body.

```blood
sui.headed_sheet(mut v, e, "run", s.open, sui.SheetBar { cancel: "Minimize", cancel_symbol: "chevron.down", done: "Finish", prominent: true },
    { t => .Sheet(t) }, { mut v, move e, _k => sui.icon_button(mut v, e, "more", "More", "ellipsis", .More) },
    { mut v => sui.span(mut v, e, "clock", "12:04", .Title2, .Primary) }, { mut _v => () })
```
- **Buttons of your own in a sheet's bar**: `sui.tooled_sheet` is a `headed_sheet` that also takes `tools`, drawn at
  the far end before the confirm. `sui.bar_group(mut v, e, "tools", 2) { mut v, move e => ... }` gives two or more of
  them one capsule of glass, each a `sui.bar_item(mut v, e, "share", "Share", "square.and.arrow.up", .Share)`.
- A field's `keyboard: .Decimal` (or `.Number`, `.Email`, `.Url`, `.Phone`) picks the keyboard on iPhone, Android
  and in a phone's browser. It doesn't limit what can be typed: check the text yourself.
- A component of your own is a function that takes a `body` and draws it inside `sui`'s parts:
  [A component of your own](#a-component-of-your-own).

A closure that keeps what it is given says so: `sui.text_field(mut v, e, "name", "Name", s.name) { move x => .Name(x) }`.

## Headers, tabs and the button between them

A page's header is a title and whatever you put at its two ends. The large title scrolls with the page, and as it goes
under the bar the small one comes up in it.

```blood
sui.screen_with(mut v, e, "today", sui.Bar { title: "Today", subtitle: "Friday" },
    { mut v, move e => sui.icon_button(mut v, e, "me", "Profile", "person", .Profile) }, { mut v, move e =>
        sui.bar_chip(mut v, e, "streak", "6 days in a row", .Streak) { mut v, move e =>
            sui.image(mut v, e, "flame", "flame", 18.0, .Orange)
            sui.span(mut v, e, "days", "6", .Headline, .Primary)
        }
        sui.bar_group(mut v, e, "tools", 2) { mut v, move e =>
            sui.bar_item(mut v, e, "calendar", "Calendar", "calendar", .Calendar)
            sui.bar_item(mut v, e, "more", "More", "ellipsis", .Menu(true))
        }
    }) { mut v => ... }
```

| In the bar | |
|---|---|
| `icon_button` | One button |
| `bar_group` and `bar_item` | Several in one, for things that belong together |
| `bar_chip` | A button around anything you draw |
| `button`, small | A word, such as "Edit" |

- `screen` is a page with only a title, `screen_with` has parts of your own, and `navigation` and `navigation_with` add
  what `Bar` does by itself: `back`, `action`, and `refresh` for a page that is pulled down.
- `large: false` keeps the title small, and `scrolls: false` gives the body the room under the bar, for a map or a chat.

`tab_view` floats the tabs over the page. The chosen one opens to show its name; where all the names fit, all show. A
finger can also slide along the bar. `tab_view_with` takes parts of your own beside it, such as the one thing the app is
for:

```blood
let tabs = [sui.Tab { words: "Today", symbol: "sun.max" }, sui.Tab { words: "Beds", symbol: "leaf", badge: "2" }]
sui.tab_view_with(mut v, e, "tabs", tabs, s.tab, { i => .Tab(i) }, { _v, move _e => () },
    { mut v, move e => sui.action_button(mut v, e, "add", "Add", "plus", .Menu(!s.menu), false, s.menu) }) { mut v =>
    s.page(mut v, e.above_tabs())
}
```

Where the stack of pages stands decides what a pushed page does with the bar. All three follow the finger that swipes
back, and your app says nothing about the movement:

| You write | The bar |
| --- | --- |
| The `tab_view` in the root of a `navigation_stack` | goes with the root: every page comes in over it |
| A `navigation_stack` inside a tab | stays, also over the pages |
| The same, and a page drawn with `e.over_tabs()` | sinks, with the `now_bar`, as that page comes in, and rises on the way back |

The last word of `action_button` says whether what it opens is open: the plus is a cross meanwhile. Without tabs,
`floating_button` puts the same button in the corner.

Android's Back gesture and VoiceOver's two-finger scrub press the way out of what is on the screen. The headers, sheets,
menus and dialogs here mark their own. A back or close button that you draw says so itself, just before it, and is found
by that whatever its words are and in whatever language:

```blood
v.way_out(.Back)
sui.icon_button(mut v, e, "back", "Back", "chevron.backward", .Leave)
```

`.Back` leaves a page. `.Dismiss` closes what lies on top, and comes first.

## What is under way

`now_bar` floats a bar over the foot of the screen for something that goes on while the person does other things. It
springs up when there is something to show, is out of the way while the keyboard is up, and a tap on it sends your
message. `now_bar_with` adds a menu for a held finger.

```blood
pub fn screen(mut v: ui.View<Msg>, e: sui.Env, s: App) {
    sui.tab_view(mut v, e, "tabs", tabs(), s.tab, { i => .Tab(i) }) { mut v =>
        let now: Option<sui.Now> = if s.cooking { .Some(sui.Now { label: "Simmering", title: s.dish.clone(), clock: .Some(.Down(s.ready)), parts: 6, done: s.step }) } else { .None }
        sui.now_bar(mut v, e.above_tabs(), "now", now, .OpenRecipe) { mut v, move e => page(mut v, e, s) }
    }
}
```

Give your pages the `Env` that `now_bar` hands you. It keeps the end of a page clear of the bar, also through a page's
own `above_tabs()`. Without tabs, pass your plain `e`.

`Now` is plain words and numbers: `label` over `title`, `figure` at the end, a `clock` that counts by itself and
`done` of `parts` as strokes. The bar is as the tab bar looks. For a bar of its own colors, hand `now_bar` an `Env`
with them and give your pages your own with only its `look.safe`.

## Fields

A field in a `section` is a row of it. One that stands alone has a box, a ring while it is written in, and what
`FieldOptions` puts around it:

```blood
sui.field(mut v, e, "weight", sui.FieldOptions { label: "Weight", hint: "0", unit: "kg", keyboard: .Decimal, wrong: s.wrong }, s.weight) { move x => .Weight(move x) }
```

`symbol` stands before the words, `note` under the box, and `wrong` takes the note's place and turns the box red.

## A chat

`sui.composer` is the box a chat is written in: a key to add something, a field that grows to `lines` lines, a
microphone, and a key that sends or stops. What it does now is one value, `now`: `.Writing`, `.Answering` with the
message that stops the reply, or `.Recording` with how loud it is and what takes or throws away what was said. While it
records, the field is a pulse line, which `heard_line` draws on its own for a recorder of yours. Send comes in beside the microphone once there are words, or when `ready` says there
is something else to send. While a reply comes and there is nothing to send, stop stands there instead. Held, the
microphone records until it is let go. What the block draws stands above the box.
`sui.working` says what is being worked on, with a button for the steps when you give it `open`. Put both at the foot of
the screen.

```blood
pub enum Talking { Draft(str), Send, Plus, Talk, Done, Cancel, Stop, Steps, Unmention }

pub fn chat_foot(mut v: ui.View<Talking>, e: sui.Env, draft: str, answering: bool, recording: bool, loud: f32) {
    let inside = e
    sui.working(mut v, e, "tools", "Looking at your week", answering, .Some(.Steps))
    let now: sui.Composing<Talking> = if recording { .Recording { heard: loud, done: .Done, cancel: .Cancel } } else if answering { .Answering { stop: .Stop } } else { .Writing }
    sui.composer(mut v, e, "box", sui.Composer { words: draft.clone(), hint: "Reply", send: .Send, now, plus: .Some(.Plus), talk: .Some(.Talk) }, { move words => .Draft(move words) }) { mut v =>
        sui.chip(mut v, inside, "about", "About Porridge", true, .Unmention)
    }
}
```

## Settings windows

A window with a sidebar of places, a panel for the page, and cards of settings, as a Mac app has. The Gallery's
**Settings window** is one made of these.

| For | `sui` |
|---|---|
| The window | `sidebar_view`, `Sidebar` |
| Settings | `setting`, `setting_link`, `setting_block`, `value_button`, `section_heading`, `heading`, `folding` |
| Finding one | `find_field`, `Find`, `found` |
| Keys | `key_hint`, `keycap`, `chord_words` |
| Small things | `copy_button`, `copy_words_button`, `tooltip` |

### A sidebar

Keep where it stands in your app, `side: sui.Sidebar = sui.Sidebar {}`, and in `on` pass what it sends to it:
`.Side(t) => s.side.follow(t)`.

```blood
let places = [sui.SidebarItem { words: "General", symbol: "gearshape", keys: "cmd+1" }, sui.SidebarItem { words: "Output", symbol: "textformat", keys: "cmd+2" }]
sui.sidebar_view(mut v, e, "side", places, s.side, sui.SidebarSpec { footer: true }, { t => .Side(t) }) { mut v, move part =>
    match part {
        .Top => sui.find_field(mut v, e, "find", "Search settings", s.find.words, s.asked) { move x => .Find(x) }
        .Foot => sui.text(mut v, e, "version", "Version 1.0", .Caption, .Secondary)
        .Page(0) => general(mut v, e, s)
        .Page(_) => sui.text(mut v, e, "none", "Nothing here yet", .Body, .Secondary)
        _ => {}
    }
}
```

- The body is asked for each part by name: `.Top` and `.Foot` of the sidebar, `.Bar` and `.Actions` of the page's
  header (after the title and at its end), and `.Page(i)`.
- A click or an item's `keys` chooses a place, and the gray ground glides to it. cmd+B closes and opens the sidebar.
  Drag its edge to make it wider, or far past `min` to close it.
- A window narrower than `narrow` has the sidebar as a drawer, pulled from the left edge by a finger and thrown back.
- On a Mac with a hidden title bar it leaves room for the window's three buttons. `buttons: .Some(size)` sets the room
  yourself.

### Rows of settings

Rows go in a `section`, which is their card. `setting` takes any control at its end, `setting_link` is a row that is
pressed as a whole, and `value_button` is a value with an arrow for a menu. `setting_block` is a row you fill yourself.

```blood
fn general(mut v: ui.View<Msg>, e: sui.Env, s: App) {
    sui.section(mut v, e, "keys", "", "") { mut v =>
        sui.setting(mut v, e, "shortcut", "Dictation shortcut", sui.SettingSpec { symbol: "keyboard" }) { mut v => sui.key_hint(mut v, e, "caps", "opt") }
        sui.setting(mut v, e, "sound", "Sound", sui.SettingSpec { symbol: "speaker.wave.2", caption: "A click when it starts" }) { mut v =>
            sui.toggle(mut v, e, "on", "Sound", s.sound, { on => .Sound(on) }, true)
        }
        sui.setting_link(mut v, e, "model", "Speech model", sui.SettingSpec { symbol: "waveform" }, "Small", false, .Model)
    }
    sui.section_heading(mut v, e, "agent", "Control with an agent") { mut v => sui.button(mut v, e, "install", "Install", .Bordered, .Install) }
    sui.folding(mut v, e, "more", "More", s.more, .More) { mut v =>
        sui.section(mut v, e, "rows", "", "") { mut v =>
            sui.setting(mut v, e, "latest", "Summarize my last meeting", sui.SettingSpec { command: "quill meetings show latest" }) { mut v =>
                sui.tooltip(mut v, e, "tip", "Copy for your agent", sui.TipSpec { side: .Before }) { mut v =>
                    sui.copy_button(mut v, e, "copy", "Copy the command", s.copied.at("latest"), .Copy)
                }
            }
        }
    }
}
```

`caption` is a gray line under the title, and `command` one in the code's font. `folding` is a heading that opens and
closes what is under it, and what follows moves along.

### Finding a setting

Keep a `find: sui.Find` in your app. While `find.words` is not empty, show the rows whose words match
(`sui.found(title, words)`). Choosing one calls `find.jump(key)`, and the row that has
`flash: s.find.flash(key)` in its `SettingSpec` is shaded for a moment. `asked` goes up each time you want the field to
take the keyboard; cmd+K does that by itself.

### Keys, copying and tooltips

- `key_hint(mut v, e, "caps", "cmd+k")` draws one keycap for each key, and each goes down while you hold its key.
  `s.system.follow` keeps the keys held, so there is nothing to wire up. `chord_words("cmd+k")` is "⌘K" for your own
  words. Android has no key releases yet: a cap goes down for a moment and comes back.
- `copy_button` shows a check mark for two seconds, and `copy_words_button` the word "Copied". Neither copies by itself:
  in `on`, copy with the [clipboard](device.md) and `s.copied.mark(key)` on a `copied: sui.Copied`.
- A `tooltip` comes when the mouse rests on its control, at once if another was just up, and goes when it is pressed. A
  finger that holds the control shows it too. It does not come with keyboard focus, and it is drawn where its control is:
  give it the `side` that has room in a card or list that clips.

## Command palette and shortcuts

Say what your app can do once, as a list of `sui.Command`. The palette shows the list, and each command's `keys` work
from anywhere in the app. Cmd+K (Ctrl+K off Apple's devices) opens the palette.

```blood
pub enum Msg { Palette(sui.PaletteTap<Msg>), New, PickProject, MoveTo(u64) }

pub struct App {
    system: sui.System = sui.System {}
    palette: sui.Palette<Msg> = sui.Palette<Msg> {}
}

fn commands() -> Vec<sui.Command<Msg>> {
    [
        sui.Command<Msg> { name: "New note", send: .New, symbol: "square.and.pencil", keys: "cmd+n", group: "Actions" },
        sui.Command<Msg> { name: "Move to…", send: .PickProject, symbol: "case", keys: "cmd+shift+m", group: "Actions" }
    ]
}

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) {
        let e = s.system.env(sui.Theme {})
        // Your page, and then, anywhere in `draw`:
        sui.palette(mut v, e, "palette", s.palette, commands(), { move t => .Palette(t) })
    }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) {
        match msg {
            .Palette(t) => s.palette.follow(t, mut cmds)
            // A further list in the same palette.
            .PickProject => s.palette.into("Move to", "Which project?", [
                sui.Command<Msg> { name: "Home", send: .MoveTo(0) }, sui.Command<Msg> { name: "Work", send: .MoveTo(1) }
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
- For the keys and no palette, call `sui.commands(mut v, commands())`. An alert or sheet holds the keys back.
- In a browser your app takes a shortcut of the browser's only while it has that one bound.
- `sui.palette` takes cmd+K. An app whose search field shows cmd+K should give the field another `shortcut`.
- `vein check` says when two commands in one list have the same keys, or when keys never reach the app, as cmd+Q.
  A browser keeps cmd+N, cmd+T and cmd+W for itself whatever an app says.

The Gallery's **Overlays** tab has one. `pkg/testing/palette_doc_tests.blood` builds the example above.

## A component of your own

A component is a function: it takes the view, the `Env`, what it shows, and a `body` for what the caller puts in it.

```blood
/// A row of a section that is one button, with whatever the caller draws in it.
fn open_row<Msg: std.Clone>(mut v: ui.View<Msg>, e: sui.Env, key: str, words: str, move msg: Msg, body: |mut ui.View<Msg>| -> ()) {
    // The row is given `e`, so what presses inside it gets a copy of its own.
    let inside = e
    sui.row(mut v, e, key) { mut v =>
        sui.pressable(mut v, inside, "open", words, ui.Box {}, msg.clone()) { mut v, _down => body(mut v) }
    }
}

// In `draw`:
open_row(mut v, e, "trip", "Open the trip", .Open(trip.id)) { mut v => sui.text(mut v, e, "name", trip.name, .Body, .Primary) }
```

Three rules make it compile. [blood-bugs.md](blood-bugs.md) says what goes wrong without them.

1. **What you give a part, do not give again to a part inside it.** If the outer part gets `e` or `key`, an inner
   part that takes a block gets a copy (`let inside = e`, `key.clone()`) or a key of its own (`"open"`). One copy for
   each level: a group of rows of pressables needs `e`, `second` and `third`. Parts without a block, such as
   `sui.text`, can have `e` again.
2. **A block copies what it keeps.** A block may run more than once, so write `msg.clone()` inside it, and give your
   function `<Msg: std.Clone>`.
3. **Call `body` in one place.** A component that needs one of two boxes around `body` opens the box in a function of
   its own that returns the `ui.Group`, calls `body`, and closes it with `v.end`.

`pkg/testing/component_tests.blood` builds this example, and a group around it, three parts deep.

## Pieces of your own

- **Anything that can be pressed**: `sui.pressable` is a button around your own content, as tall as the content unless
  its box says otherwise. Buttons inside it work by themselves, and `body` gets how far it is pressed, from 0 to 1.

```blood
let card = ui.Box { pad: ui.Insets.all(16.0), style: v.style(ui.Style { bg: .Some(e.of(e.theme.colors.card)), corners: .Squircle, radius: 20.0 }) }
sui.pressable(mut v, e, "run", "Open the run", card, .Open) { mut v, down =>
    sui.span(mut v, e, "name", "Morning run", .Headline, .Primary)
}
```

- **Colors of your own** go wherever an `Ink` does. Name them, and let each theme say how they look:
  `const PROTEIN: sui.Ink = .Own(0)` and `sui.Colors { own: [sui.tone(0xe0245eu32, 0xff5c8au32); 8] }`. `.Of(tone)` is
  one that no theme changes.
- **More from a control**: `sui.field` (a name apart from the hint, a keyboard, another height and size),
  `sui.stepper_with` (steps of 5), `sui.sparkline_with` (curve, shade, fade, dot with a ring, a dashed goal line and its `goal_words`, `goal_clear` to put them where the line is not, a scale of your own), `sui.sparkline_at` (values placed by day), `sui.line_chart_at` (the same with a scale, dots and dates under it) and `sui.series_chart`. A chart’s `goal`
  is a dashed line across it, taken into its scale.

## Themes

`sui.Theme {}` is Vein's look ([styling.md](styling.md)). Change any part of it:

```blood
let theme = sui.Theme {
    colors: sui.Colors { tint: sui.tone(0x7c3aedu32, 0xa78bfau32) }   // light mode, dark mode
    text: sui.Type { design: .Rounded }
    shape: sui.Shape { card: 14.0, control: 10.0, outline: 1.0 }
    space: sui.Space { density: 0.9 }
    glass: sui.Glass { on: true, lens: ui.Lens { blur: 8.0, depth: 30.0 } }
}
```

On an iPad, a Mac or in a browser, `space: sui.Space { widest: 760.0 }` is as wide as cards get.

[Styling and animation](styling.md) says how to change one kind of component or one place, draw a knob or a track your
own way, and hook into the animations. `pkg/sui/theme.blood` and `pkg/sui/tokens/` list every field.

Bars, sheets and menus are solid panels. `glass: sui.Glass { on: true }` makes them Liquid Glass.

- `sui.glass(mut v, e, key, box, .Bar, radius) { mut v, move e => ... }` puts your own content on glass. `.Panel` blurs
  more, and `.Clear` suits photos. Declare it after what it covers. `button` has `.Glass` and `.GlassProminent` styles.
- As in iOS 27, glass follows the system's mode. `sui.Glass { adapts: true }` brings back iOS 26, where bars, glass buttons,
  `toast` and your own `.Bar` panes turn light or dark with what is behind them. What you draw on them follows if you use
  the `e` they hand you.
- A page that scrolls goes under a bar with a hairline. `sui.Glass { edges: .Soft }` lets it dissolve and blur instead, and `.None`
  leaves it as it is.
- `held` is the lens that a slider, toggle, segmented picker or tab bar turns to under a finger. It has its own numbers in
  `ui.Lens`; `zoom` other than 0 is what makes it one.
- `sui.glass_group(mut v, e, key, box, gap) { mut v, move e => ... }` melts glass together where two pieces come within
  `gap` points of each other, like SwiftUI's `GlassEffectContainer`. A piece that fades in grows out of its neighbor. Use
  the `e` it hands you. Pieces turn light or dark together, are clipped as the first one is, and lie under everything else
  in the group.
- For your own fonts, list the files under `"fonts"` in `app.json` and use `design: sui.family("Name")`. See
  [fonts and icons](fonts-and-icons.md), which is also about icons on each platform.

## Motion and drags

Everything that changes moves there, on springs that take over from where they are when you interrupt them. You write
nothing for it. With Reduce Motion on, values jump instead.

| Component | Under a finger |
|---|---|
| `toggle` | Drag the knob, or tap |
| `slider` | Follows from where you grab it, stretches a little past its ends with a knock, ticks at each step |
| `stepper` | Hold to repeat, faster after a while, until its limit; with no words, the minus and plus alone |
| `picker_segmented`, `tab_view`, `color_picker`, `rating` | Slide along the choices |
| `menu` | Slide over the rows and let go, also with the finger that opened it (`on_hold` opens one) |
| `context_menu` | Hold, then tap a line |
| `date_picker` | The month turns with the finger |
| `week_strip` | The week turns with the finger |
| `sheet` | Pull up to grow, down to close |
| `list`, `swipe_row`, `reorder`, `pager`, `wheel` | Swipe, lift and drop, page, spin |
| `line_chart`, `bar_chart` | Slide along to read values |
| `track_chart` | Smooth lines over a few labelled steps, one marked as today; a line may stop early |
| `under_finger` | The value under a finger sliding sideways, to hand a chart as its `mark` (`track_chart`, `Spark`) and say under it |

`sui.growing_field` is a chat's box: no fill behind the words, as high as they need up to a count of lines, which
`sui.growing_lines(mut v, e, text, width, most)` works out and `sui.growing_height(e, lines)` turns into points.

`sui.rich` is one paragraph of runs that differ, wrapped to a width: bold, italic, code, colors, `underline` and
`struck`. A screen reader reads it as one text. As in Apple's own text, the second of two lines is not left with one
short word alone: a word is taken down to it.

```blood
let ink = e.color(.Primary)
sui.rich(mut v, e, "left", [sui.Run { words: "You have ", color: ink }, sui.Run { words: "560 kcal", color: ink, face: ui.FACE_BOLD }, sui.Run { words: " left.", color: ink }], 17.0, v.width() - 32.0, 3.0)
```

Rows in a `section` slide to their new places when others come or go. The page follows the keyboard as it moves.

An open `menu` stays with the control it opened from: when the keyboard goes and a bar at the foot comes down, so
does the menu. `v.anchored(key, rect)` gives the same to a panel of your own: pass it the control's place as it was
touched in every draw while the panel is open, get its place now, and call `v.unanchor(key)` once it is closed.

Draw `alert`, `confirmation_dialog`, `menu` and `popover` in every draw and pass whether they are open. Inside an `if`
they cannot animate away.

`sui.prompt` is an alert with a line to write in, such as a name for what is being kept:
`sui.prompt(mut v, e, "name", s.naming, "Save as a meal", "", "Meal name", s.name, actions, { x => .Name(move x) }) { i => .Named(i) }`.
`sui.prompt_field` takes `sui.FieldOptions` in place of the hint, for a line that asks for a number. The line has the
keyboard as soon as the alert is up.

A sheet with `kept: true` in its bar is left only by its buttons: a tap outside does nothing and a pull springs back, as
with SwiftUI's `interactiveDismissDisabled`. For what would be lost, such as something not yet saved.

An alert's two buttons are laid out as [buttons side by side](#buttons-side-by-side) are, the one that cancels on the
left, or at the bottom when they are stacked. More than two are always stacked. Its title is in the headings
design, or in `Type.alert_design`: `sui.Type { headings: .Serif, alert_design: .Some(.System) }`.

## Buttons side by side

Put buttons that belong together in `sui.buttons`. They sit side by side, and when their words do not fit like that,
in another language or at a large text size, they stand one over the other, each as wide as the row. Write the one that
goes ahead last: it is at the right end, or on top.

```blood
sui.buttons(mut v, e, "ask") { mut v =>
    sui.button(mut v, e, "later", "Not now", sui.ButtonSpec { style: .Bordered, fill: true }, .Later)
    sui.button(mut v, e, "go", "Allow notifications", sui.ButtonSpec { style: .Prominent, fill: true }, .Allow)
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
        if ev.kind is .End { v.slide_to(at, 0.0, ui.motion.SETTLE) } else { v.slide_hold(at, ev.dx, ev.vx) }
    }
}
```

`slide` remembers where the card is, `pan` hears the finger, and letting go springs it back at the speed it had. More
for the same job: `zoom` scales, `feel` ticks or knocks, `pan(.Repeat)` reports every frame while a finger rests, and
`keeps_focus` lets a button leave the keyboard open. `v.takes_focus()` after a text field gives it the keyboard when it
first appears, as a sheet with one thing to type does. `v.adjusts(less, more)` makes the button before it a value that
VoiceOver and the arrow keys take up and down, as a slider's is.

`v.width()` is the width of the screen. What a view inside a card has to itself is
`v.room(ui.Size { w: v.width(), h: 0.0 })`: the size of the container you are in, or the guess you give it until that was
laid out once.
`pkg/ui/gesture.blood` explains the rest, and `pkg/sui/swipe.blood` is built with it.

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
            v.slide_to(size, std.num.min<f32>(std.num.max<f32>(to, 1.0), 4.0), ui.motion.SETTLE)
        } else {
            v.slide_hold(size, to, 0.0)
        }
    }
    body(mut v)
}
```

It comes when a second finger does, unless the first already scrolls a list or drags a control. In a test,
`p.pinch(mut app, "Photo", 2.0, 90.0)` does it, the last number being the degrees turned. On iPad, a Mac and the web,
two fingers on a trackpad do it too, as does Ctrl and the wheel on the web. Where nothing can be pinched, the browser zooms its page as usual.

A picture or anything else to look at closely needs none of that. `sui.zoomable` pinches about the fingers' middle,
drags with a glide once it is zoomed in, zooms in and out again on a double tap, and springs back from too large or too
small, without running `draw` while it moves. Not zoomed in, a finger on it scrolls the page. A control inside it is
pressed by each tap of a double tap.

```blood
sui.zoomable(mut v, e, "plan", sui.Zoomable { h: 300.0, turns: true }) { mut v =>
    sui.picture(mut v, e, "picture", "asset:plan.jpg", "The floor plan", v.width(), 300.0, sui.PictureSpec {})
}
```

### Without drawing the screen again

`slide` and `spring` hand `draw` a number, so `draw` runs in every frame while it moves. To move, grow, fade or recolor
a box, give `draw` only the target: `v.live` is the number, and `v.follow` says how the box looks at two or three of its
values. The screen is then only painted until the number has arrived, and touches and VoiceOver go along.

```blood
let up = v.live("up", if s.open { 1.0 } else { 0.0 }, ui.motion.SETTLE, 0.0)
v.col("panel", ui.Box {}) { mut v =>
    v.follow(up, [ui.Stop { at: 0.0, y: 300.0, opacity: 0.0 }, ui.Stop { at: 1.0 }])
    body(mut v)
}
```

`follow_last` binds a button, canvas or text. A new target on the way keeps the speed, and with Reduce Motion the box is
there at once. `draw` does not run while the number moves, so never place or paint anything by `up.x`, and keep
declaring what should be seen on its way out, and ask `v.draw_when_there(up)` to hear once that it has arrived, so
that what is shut can be left out. Neighbours stay where they are: for a size that moves them, use `spring`.

A finger can take such a number with `v.drag`. It moves with the finger, gives like a rubber band past the first and
last rest, and flies to a rest with the finger's speed. `draw` runs only to hear that it began, came nearer to another
rest (a moment for `v.feel`) or was let go:

```blood
let at = v.live("at", if s.open { 1.0 } else { 0.0 }, ui.motion.SETTLE)
v.col("panel", ui.Box {}) { mut v =>
    v.follow(at, [ui.Stop { at: 0.0, y: 300.0 }, ui.Stop { at: 1.0 }])
    // 300 points up make 1.0.
    if v.drag(at, .Vertical, -300.0, [0.0, 1.0], ui.motion.SETTLE) is .Some(.LetGo { rest }) && rest == 0.0 { v.answer(.Close) }
    body(mut v)
}
```

What `draw` says stays the target: a rest your app does not agree with is left again.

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

A spring is for something on its way somewhere. For a scene that plays, or a character that breathes, work it out from
the clock: `v.since("wave")` is the seconds since a draw first asked for that name. The screen is drawn at every refresh for
as long as you ask, so stop when it is over, and do not ask when `system.look.calm` says that someone wants less motion.
Timers and the clock keep going when `vein dev` swaps your code in.

## Calendar and week strip

`date_picker` is a month of days, `week_strip` seven days in a row. Both mark today by themselves, write month and
weekday names and start the week as the owner of the phone does, and turn under a finger without drawing again.

```blood
sui.date_picker(mut v, e, "due", s.date, s.month) { d => .Due(d) }
sui.week_strip(mut v, e, "week", s.date) { d => .Day(d) }
```

The strip keeps no state of its own: a turn sends the same weekday of the week it came to. It has the month over it and,
away from today, a key back; `head: false` leaves both out.

What a day says beside its number is a `sui.DayMark`: `share` is how much of what it aimed for the day got (1 is done,
0 is only planned), `words` what a screen reader says for it. One `mark` for all the days says how they are drawn:
`.Line` a short bar, `.Strokes` five upright strokes for an amount, `.Ring` a dial round the number.

```blood
let marks: Vec<sui.DayMark> = [sui.DayMark { day: s.date, share: 0.6, words: "900 calories" }]
sui.week_strip(mut v, e, "week", s.date, { d => .Day(d) }, sui.WeekSpec { marks, mark: .Ring, last: .Some(e.today()) })
```

`first` and `last` bound what can be picked: days outside are dim, and neither goes past their weeks or months. A
calendar's `from` makes a run of days from there to the chosen one:

```blood
sui.date_picker(mut v, e, "stay", s.leaves, s.month, { d => .Stay(d) }, sui.DateSpec { from: s.arrives })
```

## Numbers and dates

Write them with the `Env`, and they come out as the owner of the phone writes them: the signs, the grouping, the order
of a date, the 24-hour clock and the day a week begins with. The words are in the app's language: see
[other languages](translations.md).

```blood
let e = s.system.env(sui.Theme {})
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

A countdown, a stopwatch and "3 min ago" are `sui.ticking`. The words change by themselves, without your app being
asked to draw. They move only while they can be seen, and one timer serves every clock on the screen.

```blood
struct Rest { sent: f64, ends: f64, over: bool }
enum Msg { Start, Over }

fn draw(s: Rest, mut v: ui.View<Msg>, e: sui.Env) {
    sui.ticking(mut v, e, "left", .Down(s.ends), .LargeTitle, .Primary)    // 1:30, then 1:29, down to 0:00
    sui.ticking(mut v, e, "sent", .Ago(s.sent), .Footnote, .Secondary)     // now, then 3 min ago
    sui.button(mut v, e, "go", "Rest", sui.ButtonSpec {}, .Start)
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
- The words keep room for the longest they are likely to be, so nothing beside them moves when 9:59 becomes 10:00.

In a test the clock is the test phone's: `p.wait(mut app, 90.0)` is over at once, `p.away(mut app, 600.0)` is ten
minutes in a pocket, and `p.set_time(mut app, t)` is the person changing the phone's time.

## Speed

`vein measure gallery` lets a scripted finger use a Release build for about 50 seconds. On the iPhone 17 Pro **simulator**
on a Mac, in milliseconds a frame:

| | App, middle | App, 95% under | Longest | Graphics, middle |
|---|---|---|---|---|
| Flick through 100,000 rows | 0.7 | 2.4 | 3.5 | 0.3 |
| Swipe back and open again | 2.3 | 4.1 | 7.0 | 0.3 |
| Scroll a page of controls | 1.7 | 3.2 | 6.6 | 0.3 |
| Pull a sheet up and down | 0.6 | 2.2 | 7.9 | 0.2 |
| Slide along the tab bar | 1.9 | 2.7 | 8.8 | 0.4 |
| Scroll a page full of glass | 1.4 | 2.9 | 3.7 | 0.3 |
| Drag glass that melts | 1.6 | 2.6 | 13.4 | 0.4 |
| The same page without glass | 1.1 | 1.9 | 2.7 | 0.1 |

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
