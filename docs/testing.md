# Testing

A test uses your app the way a person does. It runs without a screen or a simulator, and time passes only when the test
says so. A run takes milliseconds once compiled; the first `vein test` of an app compiles it and takes about half a
minute, and a run after that a few seconds. `vein test` runs every `*_tests.blood` file of the app and of the packages
in its folder, and `vein test notes` those of the app `notes`. A test that does not compile is named as failed, with the
compiler's words, and the others run; an unknown name or a missing bracket still stops them all. A file that ends in
`_slow_tests.blood`, such as a benchmark that a busy computer fails, runs only with `vein test --slow`.

A test runs your app unoptimized, which is the quickest to compile. For an app whose own work is heavy, `--release` is quicker
by far: one test of a strategy game took 7 seconds after a change in place of 45. All that Blood checks is checked all the same,
but what a test prints is left out: a failed one says less, and files that a door names are not looked for. Run that test again
without it.

```blood
namespace tasks.app_tests

priv fn start() -> (testing.Phone<tasks.Msg>, tasks.App) {
    let p = testing.phone<tasks.Msg>()
    let app = tasks.App { system: p.system }
    (p, app)
}

test "a task can be added and checked off" {
    let (p, app) = start()
    assert p.tap(mut app, "New task")
    p.write(mut app, "Buy milk")
    assert p.tap(mut app, "Add")
    assert p.tap(mut app, "Buy milk")
    assert p.equals(app.done_count(), 1u64, "tasks done")
}
```

The phone is 402 by 874 points. `testing.phone_of(375, 667)` makes another, `p.dark()`, `p.text_size(1.35)`, `p.less_motion()` and
`p.turn(mut app)` change it. `p.keyboard(mut app, true)` brings up the keyboard: the page ends at its top, and the field
being typed in scrolls above it, as on a phone. It does not come up by itself: `p.typing()` says that a field has taken it,
such as after a scroll that should have left every field alone.

`p.write` puts words in the field that was tapped last. `p.type(mut app, "Name", "Ada")` is the tap and the writing in one
call, and false when there is no such field, as `vein do type` fails.

The test phone runs the same app loop as a real phone (`pkg/app_loop`), so what happens between a tap and the frame is what
ships. Only the window, the measuring of text and the phone's own functions are the test's.

Text in a font app.json lists under `"fonts"` takes in a test the room it takes on a phone, as text does in Inter, the
font `vein new` gives an app: `vein` reads each .ttf and .otf for how wide its letters are at each weight and how high
its lines are. A button whose words do not fit in a test does not fit on the screen either, and one whose words fit is
not cut in a picture. A test says nothing for this. The test phone has those families and no other, as a phone does:
Inter too only where app.json lists it. What is not exact:

- Kerning, by which a phone draws some pairs of letters closer: a test counts such a line about 1% wider than it is.
- The monospaced design is counted as pictures draw it. SF Mono on an iPhone is about 3% wider.
- The serif design is counted as the wider of what a phone and a picture draw, up to 6% more than a phone takes, since
  pictures draw New York without the spacing Apple gives each size.
- The system font is counted as Apple's. Roboto, which Android draws, is about 7% narrower.
- A variable font's axes other than weight, such as optical size.
- A family with .woff2 files only takes the room of the system font.
- A letter other than Latin, Greek, Cyrillic, punctuation and signs takes the system font's room, as an emoji does.
- A project with several apps has all their families in its tests, and of two with one name the first's files.

`p.fonts(["Space Grotesk", "Inter"])`, before the app is made, gives the test phone these families and no other, in
this order, and `p.fonts([])` none.

`fn system_event` in `impl ui.App` lets the test phone tell your app what a real one does, and `fn reply` brings it
faked answers: `let r = native.Reply.read(id, bytes); s.heard(mut r)`. The templates
have what they need.

## Running them

```
vein test                  every test of the app
vein test -k "water"       only tests with these words in their name
vein test --release        built as released: far quicker for an app that works hard, such as a game
vein test --watch          again after every change, only what the change can affect; see --on below
vein test --junit out.xml  also as JUnit XML, for CI
vein test --report         also a page, .vein/report/index.html
vein test --on web         taps and checks in a real browser; also --on sim, mac and android
vein test --part 2/3       the second of three equal parts, for several machines at once
```

A part's `--report` page is `.vein/report/part-2-of-3.html`, so the pages of all parts, with the folders of what failed,
can be put in one place. Give `--junit` a name per part too.

The tests of a large app run in groups of files, so that one run does not take all of the computer's memory.

A second run only repeats the tests that the change since the last one can affect; the others are counted as
"unchanged". A test that failed always runs again.

Code with a mistake is not tested: the files are checked first, and what is wrong is said at once.

The output of a failed test starts with a `step:` line for each thing the test did. When one of the phone's own checks
fails (`p.tap` found nothing, `p.sees`, `p.equals`, `p.accessible`), the report also shows the screen before each of
the last six actions, with a mark where the finger went, and the screen at the failure. A plain `assert` or a crash has
the lines alone, so prefer `p.equals(got, want, "what")` to `assert got == want`. The pictures need Node and
Playwright, as `--pictures` does.

## Every screen, from any state

Screens that were written against sample data break on a new account with nothing in it. A walk starts the app in a
state you make and goes through it as someone exploring would:

```blood
test "every screen with nothing in it" {
    let w = testing.walk<tasks.App, tasks.Msg>("empty", { system => tasks.App { system: system.clone() } })
    assert w.screens.len() > 0
}

test "every screen with a lot in it" {
    let w = testing.walk<tasks.App, tasks.Msg>("a lot", { system =>
        let many: Vec<tasks.Task> = []
        for i in 0..200u64 { many.push(tasks.Task { id: i, text: "Task $i with rather more words than fit on a line" }) }
        tasks.App { system: system.clone(), kept: tasks.Kept { tasks: many } }
    })
    assert w.screens.len() > 0
}
```

It taps everything that can be tapped, then everything on each new screen it reaches, three taps deep, and scrolls
every screen to its end. A crash anywhere fails the test, and the last `walk:` line of the output says which taps led
there. So do words in the colour of what is behind them, such as a button that is white on white: the walk names them
and the taps that show them. "Empty", "one of each" and "a lot" are three such tests that differ in the state they give the app. With
`vein test --pictures` every screen the walk finds is drawn, named after the walk and the taps.

`w.screens` lists the taps that reach each screen, so a test can also say that a screen is reachable:
`assert w.screens.contains("Settings")`. The last two arguments, `deep` and `most`, set how many taps deep it goes (3)
and how many ways it tries (150). It does not type, drag or swipe.

## Every phone at once

```blood
test "a task can be added on every phone" {
    testing.everywhere<tasks.Msg> { mut p =>
        let app = tasks.App { system: p.system }
        assert p.tap(mut app, "New task")
        p.write(mut app, "Buy milk")
        assert p.tap(mut app, "Add")
        assert p.scroll_to(mut app, "Buy milk")
    }
}
```

The steps run on a phone in light and in dark mode, a small phone, a small phone with large text and a tablet in dark
mode. A failure starts with the name of the one it was on. `testing.looks()` lists them, and
`testing.phone_as<Msg>(testing.Look { name: "narrow", wide: 320 })` makes one of your own. Right to left is not among
them, because `ui` cannot lay out that way yet. `p.safe_area(0, 0)` takes away the status bar and the home indicator,
as in a browser.

## When something is wrong

An action or a check that fails answers `false` and says why in the test's output: what it looked for, what came
closest, and the screen as a tree. The `assert` then names the line. Write one step to a line, and compare values with
`p.equals`, which says both of them:

```blood
test "a failure explains itself" {
    let (p, app) = start()
    p.show(mut app)
    assert p.sees("Nothing yet")
    assert p.equals(app.kept.tasks.len(), 0u64, "tasks at the start")
    assert p.check(!app.dirty, "nothing to save yet")
}
```

`dbg(p.screen())` prints the screen while you write a test.

**Two boxes with one key** fail a test by themselves, with no line that asks for it. Under one box, each key is for one
thing, whether that is a box, a text or one of Vein's parts. What breaks otherwise shows nowhere: the two share their
scroll, drag, motion and focus, and a tap on one counts for the other. The words name the key, the boxes it is in and
what the two hold:

```
Two things have the key "week", in "kitchen": a row with "This week" and a column with "Flour", "Eggs". To the app they
are one, so what one keeps and hears the other does too: give each its own key.
```

Two things that open over the page at once, such as two sheets, need two keys too. Spacers, dividers and other boxes
with no words that take no touch and do not move may share one: they share nothing. A `v.scope` draws no box: what is
drawn in it is compared with what is beside it.

For things made in a loop, number the key by what the thing is: `v.row_at("food", food.id, …)`, or `"food$id"`. A
`vein dev` build looks too, and says it once on the screen and in the terminal. Vein Go, and an iPhone that `vein dev` has
no network connection to, say it on the screen alone. A released app never looks.

## Finding things

A thing is named by what VoiceOver says for it. Where a name is not enough:

| | |
|---|---|
| `testing.containing("milk")` | part of the words, in small or capital letters |
| `testing.button("Add")`, `switch`, `heading`, `role(.TextField)` | by what it is |
| `testing.words("Delete").inside("Tasks")` | within a card, or the section or row with that title |
| `testing.words("Edit").near("Goal")` | the closest one |
| `testing.containing("Item").below("Items")` | the first one under |
| `testing.words("Edit").nth(1)` | the second from the top |

When several things fit, the one in front is meant. `p.sees`, `p.gone`, `p.chosen`, `p.disabled`, `p.value`, `p.rect`
and `p.find_all` look without touching. Use `p.gone` rather than `!p.sees`.

What a screen reader is told without being asked (`v.announce`, a toast) is counted by `p.heard("Saved")`.

## Hands

```blood
test "a hand can do more than tap" {
    let (p, app) = start()
    assert p.tap(mut app, "New task")
    p.write(mut app, "Buy milk")
    p.enter(mut app)
    assert p.drag_by(mut app, "Daily goal", 120.0, 0.0)
    assert p.check(app.kept.goal > 3.0, "the goal slid up")
    assert p.hold(mut app, "Buy milk")
    p.fling(mut app, .Up)
    assert p.scroll_to(mut app, "Buy milk")
}
```

`tap`, `double_tap`, `hold`, `swipe(mut app, on, .Left)`, `swipe_across` (the full width), `fling`, `drag(from, to)`,
`hold_and_drag(from, to)` (to move a row), `drag_by`, `scroll`, `scroll_to`, `write`, `enter`, `key("cmd+n")`,
`more` and `less` (a slider or a wheel by one, as with VoiceOver or the arrow keys: `p.more(mut app, "hour")`),
`activate` (what VoiceOver's double tap does), `act(mut app, "Milk", "Delete")` (what its rotor and TalkBack's menu offer
on a thing: the actions of a swipe row, a list's row, a held menu and `v.spoken_action`) and `back` (Android's gesture,
and the swipe from the edge).

`write` replaces all of a field's words. To type where the caret is, `insert(mut app, "@")`; `caret(mut app, 4)` puts it
after four bytes of the words, as a tap between two letters does.

To stop halfway, put the finger down yourself: `p.touch(mut app, "Row")`, `p.move_by(mut app, -60.0, 0.0)`,
`p.rest(mut app, 0.5)`, then `p.lift(mut app)`, or `p.lose_touch(mut app)` as when a call comes in.

Two fingers are `p.pinch(mut app, "Photo", 2.0)`, or `finger_down`, `second_down` and `both_to` by hand. After
`p.mouse()` the finger is a mouse's: `p.tap_at(mut app, x, y, .Right)` and `p.finger_down(mut app, x, y, .Middle)` use
its other buttons, `p.right_click(mut app, "Row")` one of them by name, `p.wheel(mut app, x, y, dy)` slides two
fingers on its trackpad, or with `1, true` after `dy` turns a notch of its wheel, and `p.holding(ui.Mods { shift: true })` holds keys down until `p.holding()`.

In a field, a test phone has an iPhone's editing keys, which are a Mac's, on whatever computer the test runs:
`p.key(mut app, "opt+left")` goes back a word and `"cmd+left"` to the start of the line. After `p.pc_keys()` they are a
PC's or an Android phone's: `"ctrl+left"` goes back a word, and `"ctrl+a"` selects all.

## Accessibility

```blood
test "everyone can use the first screen, on every phone" {
    testing.everywhere<tasks.Msg> { mut p =>
        let app = tasks.App { system: p.system }
        p.smallest_target(28.0)
        assert p.accessible(mut app)
    }
}
```

`p.accessible(mut app)` looks at the screen as it is and says every one of these:

- something that can be tapped and has no name for VoiceOver,
- a target under 44 points wide or high,
- words that do not fit: they end in "…", are cut away, or a word or a number is broken in two (not what was typed into
  a field, which scrolls),
- something painted outside its card or off the side of the screen, and words that lie on other words,
- something that takes a finger and lies past the side of the box that cuts it off, or of the window, as a page does
  that sizes itself by the window inside a sheet,
- what stands over the page, such as a menu or an alert, and is not wholly in the window clear of the system's bars,
  or is cut by a panel that does not scroll,
- a canvas that leaves shapes out because it is full,
- words that are hard to read: under 3 in contrast with what is behind them.

`p.accessible(mut app, ["Terms of use"])` excuses what has those words. `p.smallest_target(28.0)` and
`p.least_contrast(4.5)` change the limits. Apple asks for 44 points, and its own small buttons, steppers and pickers
are about 34, which `vein`'s are too: 28 is the least it allows. `p.problems(mut app)` gives the list instead of saying it.

It looks at what is on the screen, so scroll and ask again for the rest. What lies on a gradient or a picture
is not judged for contrast. Words are measured as the phone lays them out.

## Nothing out of its place

A page that looks right on your phone can still break a number in two on a smaller one. One call walks it for you:

```blood
test "the log fits every phone" {
    let p = testing.phone<tasks.Msg>()
    let app = tasks.App { system: p.system }
    assert p.fits(mut app)
}
```

`p.fits(mut app)` scrolls the page from top to bottom on screens 320, 375, 402 and 440 points wide, with the usual text
and the larger one, and twice more in long words (`testing.LONG`), and says what is cut off, broken, sticking out of
its card or lying on other words, with the screen it was first seen on. `p.fits(mut app, ["words"])` excuses what has
those words, and `p.misfits(mut app)` gives the list. Give it the hard data: long names, big numbers, years of history.

The layout keeps most of this from happening: a row narrows no child under its widest word while another can give
way, a height in points around text is the least height, a width in points is held to its column, and a card with a
ground cuts off what still sticks out. `bleed: true` in a style lets a box or a canvas paint outside.

## Pictures

`p.pictures_drawn()` is how many pictures the frame on screen draws, for what a screen of many costs: one for each
`v.picture` or `v.image`, but for those a scroll view or a box that cuts has out of sight.

To compare what a whole screen looks like:

```blood
test "what the first screen looks like" {
    testing.everywhere<tasks.Msg> { mut p =>
        let app = tasks.App { system: p.system }
        p.picture(mut app, "tasks")
    }
}
```

`p.picture(mut app, "tasks")` takes the screen as it is, under that name (with `everywhere`, the phone's name is
added). `vein test` only checks that it can be drawn. `vein test --pictures` draws each one and compares it with the
saved one in the package's `pictures` folder:

- a picture that looks the same passes,
- one that changed fails, with a picture in `.vein/pictures` that shows before, after and the changed pixels,
- a new one fails until it is saved.

`vein test --update` saves what the screens look like now. Look at them before you keep them, and keep the folder in
git, so that a change of a screen shows in a review.

The drawing is done by the web build's renderer in a browser without a window, so it needs Node and Playwright
(`npm i -g playwright && npx playwright install chromium`) and says so when they are missing. No simulator is started.
The same computer draws the same pixels each time. Another system has other fonts, so compare on one kind of machine:
the one your CI uses. Icons are the web's drawings, not Apple's, and words are set in the app's fonts, a package's tests
in Vein's Inter. A picture from the app's own `assets` folder is in the picture, fitted as on a phone; one that the app
downloads shows its placeholder. A view of the phone's own is not in the picture: a map or a camera is an empty box. An
editor in a card or a section shows its words.

`p.autofill(mut app, "Email", "a@b.se")` fills a field as the phone does from what it keeps for a person, whether or not
the field has the keyboard.

## In the real app

The phone without a screen is fast because nothing on it is real. `vein test --on web` runs a test against the
built web app in a browser without a window: the same taps, typing and swipes, sent as touches, and the same `p.sees`
and `p.gone`. `p.turn` turns a simulator or an Android phone too. A browser's window and a Mac's do not turn: a test that
turns the phone is skipped there, and says why. `vein do record` writes `p.turn` for a `vein do turn`; a phone turned by
hand while recording is not noticed. A test asks for it where its app is as it is when launched:

```
test "a task can be added" {
    let p = testing.phone<tasks.Msg>()
    let app = tasks.App { system: p.system }
    p.replayable()
    assert p.tap(mut app, "New task")
    p.write(mut app, "Buy milk")
    assert p.tap(mut app, "Add") && p.sees("Buy milk")
}
```

It finds things by what a screen reader hears, waits for them, waits for the page to stop moving, and scrolls to them.
It taps and types into long, growing and secure fields too, which are the system's own views. `p.contains("Write", "- milk")`
checks what such a field, or any field, holds; a secure one is not read.
A failure says what was on the screen and leaves a folder, `.vein/report/on-web/APP/TEST/`: `steps.json`, a picture of
each step, `log.txt` and `requests.txt`, with secrets hidden. `steps.json` holds `test`, `app`, `target` and `steps`, and
each step `step`, `ok`, `said` (what the app answered), `ms`, `before` and `after` (the screen as `vein do see` writes it)
and `picture` (a file beside it, or ""). `vein test --report` shows the same on its page.

`--on sim` plays the same tests on a simulator (`--device NAME` says which) and `--on mac` as a Mac app. Vein builds a
copy of the app for this, named with `.veintest`, empties it before each test and removes what it kept afterwards: the app
you use, and what you typed into it, stay as they are. The screen there is the size it is, and the run says when that is
not the test's. A simulator is set light or dark as the test says, and put back. `p.browser_back` plays on the web only.
On a Mac, what an app keeps in the Keychain or in your Documents stays between tests.
`--repeat 20` runs every test twenty times there and says how often each failed. `--retry 2` runs one that failed up to
two more times, for a CI: the run passes when an attempt does, and the test is marked ⚠ with the attempt it
needed, never ✓, in `--junit` and `--report` too.
`--on android` does the same on a connected phone or an emulator (`--device NAME` takes what `adb devices` calls it).
`--watch --on web` plays every test once. After a save it builds the app again and plays only the tests that use
something in a file you saved, and those that have not passed there yet. A saved `.json` file or a removed file plays
all.

The app starts from nothing, in the browser with no network. So a test that sets up state in code, or fakes what a server
says, cannot be played there. Files without a `p.replayable()` are left out of such a run, so run `vein test` too. Of the checks, only `p.sees` and `p.gone` with words, and `p.holds`, travel: `assert` on your own values
stays on the test phone. `p.open_address` travels too. `p.caret` and `p.select` cannot be done to a running app: a test
that uses them fails there and says so. The browser needs Node and Playwright, like pictures. It is Chromium;
`VEIN_BROWSER=webkit` or `firefox` plays them in Safari's engine or Firefox (`npx playwright install webkit firefox`).

## Time

Animations end at once, until a test asks to see them:

```blood
test "the new task slides in smoothly" {
    let (p, app) = start()
    p.animations()
    assert p.tap(mut app, "New task")
    p.write(mut app, "Buy milk")
    assert p.tap(mut app, "Add")
    assert p.settle(mut app)
    p.wait(mut app, 1.0)
    assert p.check(!p.moving(), "nothing moves on its own")
}
```

`p.wait(mut app, 0.2)` lets 0.2 seconds pass, frame by frame at 120 a second. `p.settle` waits until nothing moves.
`p.wait_for(mut app, "Saved")` and `p.wait_until_gone` wait for what comes later. A tap on something that is still
on its way waits for it, as a person does.

To check how something moves, record it right after what starts it. This one is for the Tabs template:

```blood
namespace tabs.app_tests

test "the sheet comes up smoothly" {
    let p = testing.phone<tabs.Msg>()
    let app = tabs.App { system: p.system }
    p.animations()
    assert p.tap(mut app, "New note")
    let way = p.watch(mut app, "New Note")
    assert p.check(way.smooth(), "no jump and nothing past its end")
}
```

A `testing.Movement` holds where the thing was on every frame: `frames`, `distance()`, `steps()`, `overshoot()`
(how far it went past where it ended) and `smooth(1.0)`.

To check the whole screen, film it. `p.roll` starts, `p.cut` gives the `testing.Film`, and the film says what a person
would see go wrong. Interrupt what moves, at a few points on its way, as a person does:

```blood
p.animations()
p.roll(mut app)
assert p.tap(mut app, "New note")
for _ in 0..6 { p.frame(mut app) }
p.tap_at(mut app, 200.0, 30.0)
assert p.settle(mut app)
let film = p.cut()
assert film.smooth()                 // nothing jumped
assert film.prompt()                 // something moved within 3 frames of the touch
assert film.quiet(10)                // draw ran for the changes, never to move something
assert film.stayed("Notes")          // this never shifted by a quarter of a point
```

The test clock is never late, so a film says nothing about how long a frame takes; `vein measure` on the phone does.

## How long a start takes

`vein measure APP android`, `vein measure APP web` and `vein measure APP phone` (or `sim`), not yet the Mac, say how long it is from a cold
start to the first frame with the app in it: the middle of five, with the steps of the last one. On the web it also says
how much is loaded. On Android it also scrolls the first screen and says what a frame took. **Blood's part of a
frame** is everything the event that drew it did beside painting: hearing the finger, your app's logic, building the view
and laying it out, and measuring words. The two rows under it are the painting. Time it on a real phone: an emulator draws on the processor, where building the shaders at the first
picture takes seconds, and a simulator loads the system's libraries in its own slow way.

## The phone's answers

A call to the device or the network waits until the test answers it. Say the answer before the call, or give it at the
moment you choose. As on a phone, `update` runs as each answer comes and the screen is drawn once for all of them:
`p.answer` and `p.says` leave it drawn, so there is nothing to wait for before you look.

```blood
test "a slow and a failing answer" {
    let (p, app) = start()
    p.fake("http.send", http.fake.offline(), "example.com")
    p.fake("location.once", location.fake.at(59.3, 18.1), "", 2.0)
    p.show(mut app)
    assert p.equals(p.asked("http.send"), 0u64, "calls made")
}
```

A plugin's answers are its own events, so a test can write any of them: `p.fake("health.here", health.Event.Here(.Yes))`.
Where one takes work to write, the plugin has a `fake` package that writes it, such as `http.fake.got(200, "{...}")`,
`location.fake.at(59.3, 18.1)`, `photos.fake.picked(paths)` or `dictation.fake.words("two eggs")`. Tests that use one name it
in the app's `package.blood`, beside `testing`: `Dep { name: "http.fake", allow_ffi: true }`. A plugin brings its fakes the
same way, [but not one added from git](plugins.md#3-test-it-without-a-phone). `testing.failure(plugin, code, words)` is a call that could not be done. A third argument makes a fake fit only
calls with that text in them, and a fourth is how many seconds the answer takes. `p.answer(mut app, "http.send", http.fake.got(500, ""))` answers a call that is
waiting, and `p.asked("http.send")` counts the calls. `p.says(mut app, event)` says something that no
call asked for, and `p.view_says(mut app, "maps.map", event)` speaks for a plugin's view in the screen.

Text editors and password fields are the phone's own views. A test finds them by their hint and types into them, but
cannot see how they look.

## A workbench around your app

An app may hold another one: a second app in the workspace, never shipped, that shows yours with whatever helps you build it beside
it. It has an `App` and a `Msg` of its own, and `"holds"` in its `app.json` names the package of the app inside, whose files then go by
the names they have there (`asset:grain.png`, not `asset:shop/grain.png`):

```json
{ "name": "Shop bench", "bundle": "com.example.shopbench", "holds": "shop", "fonts": ["assets/fonts/Inter.ttf"] }
```

```blood
pub enum Msg { Shop(shop.Msg), Empty }

fn draw(s: Self, mut v: ui.View<Msg>) {
    v.stack("bench", ui.Box.fill()) { mut v =>
        v.scope("shop", |move m: shop.Msg| -> Msg { .Shop(m) }) { mut v => ui.App.draw(s.shop, mut v) }
        // What helps you, over it.
    }
}
fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) {
    match msg {
        .Shop(m) => cmds.hand(mut s.shop, m, |move m: shop.Msg| -> Msg { .Shop(m) })
        .Empty => s.shop = shop.App { system: s.system }
    }
}
```

`paint`, `frame` and `reply` are handed on the same way, and `vein do` works on both. To call a function of the one inside that is no
message of its own, give it commands from `cmds.for_inside()` and have them go out with `cmds.takes_over(...)`.
