# For agents: see and use a running app

```sh
vein dev web            # or: vein dev sim, vein dev mac
vein do see             # what is on the screen
vein do tap "Save"      # and what that changed
vein do run 'tap "Save"' 'sees "Saved"'   # several steps in one call
vein do picture "Save"  # a picture, only when words are not enough
vein mcp --install      # the same tools for Claude Code, Codex and Cursor
```

A Vein app draws itself and runs one app loop everywhere, so it answers from inside: each thing with its kind, words
and state, when it is still, and why a tap would miss. Nobody guesses coordinates from a screenshot.

**What you ask is asked of the version you saved last.** `vein do` waits until everything that is saved by then is on screen, so a
picture right after a save is of that save, without a pause in between. When the save did not build, the app goes on with the version
before: every answer then begins with `NOT BUILT`, the compiler's words and the time of the version that shows (`not_built` with
`--json`), and no picture or film is taken. `vein do --old picture` takes one of the old version all the same. `vein session settled`
only waits, says the version's number, and fails when the last save did not build.

## By hand

`vein do` alone in a terminal is a prompt. It lists the screen with a number for each thing, and takes one tool to a
line without `vein do` in front:

```
    1  "Lists"
    2  button "Add"
> tap 2
```

`tap 2` taps what the list numbered 2, and `tap Add` works too; `tap "2"` means the words 2. Tab finishes a tool or words
on the screen. An empty line lists the screen again, `record NAME` begins a test (`record stop` writes it), `why` says
what the last tap did, `?` lists everything and `quit` leaves. Without a terminal, as when a program runs it, `vein do`
alone prints the tools.

## Today and next

| Tool | Does | Now |
|---|---|---|
| `run STEP...` | several of the tools below in one call, in order; stops at the first that fails, says what each changed | yes |
| `see [--all]` | the screen as lines: handle, kind, words, value, disabled, covered | yes |
| `tap TARGET` | scrolls to it, waits for rest, puts a finger on it, says what changed | yes |
| `type TARGET TEXT [--enter]` | taps the field, puts the text in it as the keyboard does, says what changed; fails if the field did not take it | yes |
| `sees TARGET`, `gone TARGET`, `contains TARGET WORDS` | until it is there, until it is gone, until a field has the words in it; `--seconds` to give up after, 5 without | yes |
| `wait [SECONDS]` | until the screen is still, or lets that long pass | yes |
| `picture [TARGET] [--out FILE]` | the screen or one thing, one pixel to a point; `vein dev` does not count the file as a save, unless it lands in `assets/` | yes |
| `find TARGET` | only what has these words, on the screen or not | yes |
| `hold TARGET` `swipe [TARGET] WAY` `drag TARGET TO` `pinch [TARGET] SCALE` | the rest of a hand, as real touches; `swipe --far`, `drag --by x,y`, `drag --hold` to lift first, `pinch --turn DEGREES` to turn the two fingers | yes |
| `activate TARGET` | presses it as a screen reader does | yes |
| `turn` | turns the phone on its side, or back | yes (simulator and Android emulator) |
| `scroll_to TARGET`, `scroll down` | brings it into view, looking further down and up for what a long page has not made yet (which `tap` does not), or moves the page on; `scroll` also takes points | yes |
| `back`, `key KEYS`, `open_link URL`, `open_address /PATH` | what closes the top or goes back; a shortcut such as `cmd+n`; a deep link; an address, as in a browser, which says so when the app has no page there | yes |
| `why` | what the last action did: the `Msg`s sent, what changed in the state, how often the view was drawn, requests made | yes |
| `state [PATH]` | what the app holds, or a part of it such as `kept.tasks.0` | yes |
| `offers` | what the app says it can show by itself, such as its scenes, each with the address that goes there: see below | yes |
| `keep NAME [WORDS]`, `restore NAME`, `kept` | all the app saves, kept in the project with a picture and the commits of its code; the app opened anew with it; what there is: see below | yes (Mac and web; simulator and Android not yet tried) |
| `requests [N]`, `wait --request PART` | the requests made and their answers, headers and bodies of one | yes |
| `logs [N]` | the last lines the app and its host logged, secrets hidden | yes (web and Android; simulator and Mac not yet tried) |
| `timings` | how long the last action took to come to rest, the frames in it and the longest wait between two | yes |
| `record NAME` | what is then done becomes a test in `app_tests.blood`: see below | yes |
| `compare`, `vein test --on ios\|android\|mac\|web` | pictures compared by what moved and changed; tests played in the real app | later (`--on web`, `sim`, `mac` and `android` run today) |
| boot, install, permissions, buttons, rotate, appearance, text size, push, links, location, network, video, system logs | what an app cannot reach: `simctl` and `adb` behind one interface | later |

A tool with the name of a test phone's call, such as `tap`, `sees`, `swipe` or `pinch`, takes the same words in the
same order: `vein do swipe Inbox left` is `p.swipe(mut app, "Inbox", .Left)`. A name or an order from before says what to
write now, and nothing is done.

A TARGET is words on the screen (exact, else a part of them) or a handle from `see`, narrowed by `--role`, `--near`,
`--inside` and `--nth`: the same finder `vein test` uses. `--json` gives the same as data. `--app` and `--on` choose
when several run. A step of `run` is one tool written as on the command line; all are read before the first runs.
Without `--all`, `see` lists about 2,000 tokens at most and says how much it left out.

## What it did, and what it holds

```sh
vein do tap "Buy milk"
vein do why                  # sent: Toggle · tasks.0.done: false -> true · drawn once
vein do state kept.tasks     # what the app holds now
vein do requests --failed    # then: vein do requests 3
```

`state` reads what the app says of itself: `pub fn App.state(s: App) -> str { std.json.encode(s.kept) }`, or what it
saves when it has `App.save`. `why` needs no code: it names the messages of your `enum Msg` (names only, not what they
carry) and compares the state before and after.

An app can also say what there is to see in it, so that nobody has to know it to look around: a studio lists it beside the app, and
`vein do offers` prints it. Each thing is an address of the app's own.

```blood
pub fn App.offers(_s: App) -> Vec<vein.Offer> {
    [vein.Offer { group: "Pages", name: "An empty list", address: "/list?show=empty" }]
}
```

## Keeping a state, and coming back to it

```sh
vein do keep full-list "Two hundred tasks, three of them late"
vein do kept                 # what there is, with the words
vein do restore full-list    # the app stands there again, on the Mac or in the browser
vein do restore before       # and back to what it held until then
```

A state is what the app saves: `App.save`, which `App.load` opens again. It works for any app that has the two. It lies in
`kept/APP/NAME.kept/`, which is for git: `state`, a small picture, and `about.json` with the words, the day and the
commit of the project, of vein and of every plugin that lies outside the project. So a state goes to another machine with
the code it was made with, and `restore` says when the code is another now. Saving a file there does not open the app
again. `restore` keeps what the app held as `before` first, in `.vein`, which git does not take. On the web it needs no
reload.

Since others may get the file, what goes by a secret's name is **emptied** in it, and `keep` says which: a text is "", a
number 0, a list empty, and an object is left out, so give it a default. A name that only ends in `code`, `key`,
`session`, `sid`, `sig` or `pin` stays as it is. A state that is not JSON cannot be looked into, and `keep` says so.

**Secrets are hidden inside the app**, before anything leaves it: passwords, tokens, cookies, `Authorization`, keys in an
address or its path, and anything under a name that says so. To mark a field of your own, name it so: `card_secret`,
`token`. A name is read by its words, so `DB_PASS`, `X-Auth-Key`, "PIN code", "Passwort" and "mot de passe" say so too,
as does a name that ends in `code`, `key`, `session`, `sid`, `sig` or `pin`, such as `reset_code` or `masterKey` (a
number of up to three figures, such as a status, stays). They read `hidden`, `see` shows `hidden` for what such a field
holds, what is typed into it is not said back, and `why` says only that it changed.

In a line of text, such as one `vein do logs` shows, what follows a secret's name and `=` or `:` is hidden: a quoted
value to its closing quote, one in a query or a form to `&` or `;`, any other to the end of the line; so is what an option
or a tag names (`--password X`, `<password>X</password>`). `code`, `key`, `session`, `sid`, `sig` and `pin` mean many
things, and there they count only before what looks like a secret or in a query. This goes by names and shapes, so do not
rely on it for what you log: a secret in the middle of a plain sentence (`password is X`), on the line after its name, or
that nothing names, is not found. In a recording the rule is
stricter: a field called by one of those six words is secret, and a link that was opened loses what is secret in it.

## A helper beside the app

Some tools need a program beside their window: one that writes into the source, keeps files or answers on a socket, which the app
itself may not do. `"helper": "shop.desk.main"` in app.json names where it begins, in a package of the same project. `vein dev` then
builds it while the app is built, runs it in the project's folder, starts it again when it ends and ends it with the session. `BLOOD`
says there where the compiler is. What it says is in `.vein/helper/APP.log`. One that did not build is tried again at the next save;
one that runs stays as it was built until `vein dev` starts again. Whoever started one by hand keeps it: where it cannot run beside
that one, such as on the same port, it is tried again every half minute.

## A seat of your own

Several can work in one Mac app at the same time. With `--seat NAME` every call goes to a view of its own in the app that
`vein dev APP mac` runs, and never to the window:

```sh
vein do --seat ann open_address "/?house=3"      # this seat goes there; the window stays where it is
vein do --seat ann --size 1280x800 see           # how large it is, 1280 by 800 points when nobody says
vein do --seat ann picture --out ann.png         # a dot to a point, about a fifth of a second
vein do film --seat ann --out ann.mp4 --secs 5   # --fps 30 when nobody says
```

A seat is there as soon as it is named. It has the whole app to itself: state, page, scroll positions, what it saves, and a
clock. The code and the files are there once, so a save changes every seat and the window alike. Its name is small letters,
digits and `-`, 24 at most; any other is refused, and nothing is done in the window instead.

**The system's own views are not in a seat**: a map, a web page, a camera, a video and a text field of several lines belong to the window.
Pictures and films of a seat show their place empty, and to type into one is refused. A field of one line is drawn by the app,
and takes what is typed.

**The person can take your seat in hand.** Where an app shows it, they watch it as it goes on, and that changes nothing of what you do. When they
take control, their mouse and keys go to your seat. Until they give it back `see`, `find` and `picture` are answered as ever, and every other
call waits. After three quarters of a minute it is refused and says why: ask again, or go on in a seat of another name.

**What is shared with the window.** What the app keeps through `App.save` is each seat's own. All the rest is the one app's: its
documents and other files, the Keychain, notifications and the number on the icon, permissions, what it reads from the
clipboard, sound, and the servers it speaks to under the same account. A seat that deletes a document deletes the person's. What would come up
over the window or change what the person has at hand is refused, with words that say so: sheets for sharing, choosing files,
photos and contacts, the camera, scanning, signing in, a face or a finger, buying, asking for a review, printing, opening another app or page, and writing to the clipboard.

**Its clock stands between calls**, and goes in even steps of a thirtieth of a second while one is answered. So what moves is
where you left it, and `wait --seconds 2` is two seconds of the app however busy the Mac is, over in a moment when nothing is on its way. While
a seat waits for a server, the system or a picture, and in every other `wait`, its seconds are real ones, so `wait "Saved" --seconds 5`
gives the server five. Something that has not answered for ten seconds no longer holds the clock. A film takes one step for each
picture: it is smooth when drawing is slow. For the same film again take a seat of a new name, whose clock begins at the same
moment: in one that was used before, what always moves, such as wind, is further on. Two such films look the same, but are not
the same to the last bit, and an app that uses chance or the wall clock may still differ.

When the fields of `App` change, a seat starts over from what it saved, as the window does, and opens again the address it was
sent to last. A call that was on its way then is refused, and says to ask once more. A seat nobody has used for half an hour
goes, and comes back at its address when it is named again.

`restore` in a seat keeps what that seat held as a `before` of its own: `vein do --seat ann restore before` brings it back, and
`restore before` without a seat is the window's.

An agent that starts `vein dev APP mac` itself says `VEIN_BEHIND=1` before it: the app then opens behind the windows that are
there. With `VEIN_UNSEEN=1` it opens no window at all and is not in the Dock: its seats are all there is of it. It keeps what it
saves in its own project, so copies of one app, each in a checkout of its own, run beside each other without mixing up their data.

Another app can show it, live and with the mouse and the keys, by the plugin `beside`: a studio or an editor that has several
apps open at once, each a program of its own. One that crashes takes nothing else with it, and comes back into its place when
it runs again. The app that shows it only needs the file `.vein/drive/APP-mac.json` of its project:

```blood
beside.live(mut v, "notes", ui.Size { w: 900.0, h: 600.0 }, beside.App { file: s.file.clone(), seat: "left" }, beside.Live { held: true })
```

`beside.go(mut cmds, app, "/list/7")` sends it to an address of its own. Several may be `held` at once: the keys go to the one that was
pressed last. `beside.watch` also says who else works in that app, each by the name of their seat, and `visits: true` shows what one of
them sees, at the size they gave it and without doing anything there.

Vein Desktop is such an app (`vein desktop`): in a wide
window it has a stage beside the list of projects, with up to six apps live on it and what each offers. The one used last fills it, and one
press shows all side by side, where the mouse works in each. The eye beside a project
starts it without a window and puts it there. A save that does not build is said over the picture of the version before, and who works in
an app with `--seat` is listed beside it, to be looked at. Each checkout an agent works in is a project of its own, found through
git's list of them (`git worktree`) as soon as `vein dev` has run in one. When the app it should open is not the one in the project's own folder, such as a game with an app beside it for
its makers, that one's app.json says which: `"stage": "game.bench"`. An app of yours that is to show others after it is built, too, has `"shows_apps": true` in its app.json.

Text typed there goes one key at a time: no paste, and no input methods for Chinese or Japanese yet.

**Let the person see you work.** Vein Desktop lists who is at work in every app that `vein dev` runs on the Mac, and shows all of them side
by side: what each sees, live, where they are, and the files saved there last. Whoever asked something of their seat in the last
quarter of an hour is there, without doing anything for it. So name your seat after what you do (`--seat fire-shader`), have it
open what you work on before you change it (`open_address`), and stay in that seat: each save then shows in front of the person. While they
watch and let it move, your seat's clock goes on between your calls; a film still takes its own even steps.

An app can list the seats and show what each sees, with the plugin `seats`: `seats.watch` and `seats.live`, with `held: true` while the person has it in hand. The app in a seat
knows it by `system.look.seat`, and can leave out what only a person needs. It is not in the menu bar, but what it plays
is heard: leave sound out in a seat, and whatever else should not be done twice in the person's name.

Seats are in the Mac apps of `vein dev` alone: not in a browser, on a phone, in a simulator or in what you release.

## A test from what you do

```sh
vein do record "a task is added"
```

Use the app, with a finger, a mouse or `vein do`. Type words the screen has to show and press Return to check for them;
an empty line ends. The test lands in the app's `app_tests.blood`, in words and not places, without waits, and is run
once without a screen. Without someone at a prompt: `vein do record start`, the tools, `record check "Saved"`,
`record stop "a task is added"`; MCP has the same calls.

What a secure field or a field with a secret's name holds is never written: the test says where to put your own, also
when the app showed the password while you recorded. A
gesture with two fingers, and a tap on the system's own bars, are not recorded. Start from a freshly started app, since
the test does.

## MCP

`vein mcp` offers the same table to an agent's client, on standard input and output; it opens no port. Four more
tools are MCP-only: `ps` (everything that runs, its starts, the devices and Vein Desktop's panes), `session`
(start, stop, restart, reload, open, code, wait and the tail of an app), `devices` (list, boot, shutdown, install,
a device's own picture and its home screen) and `desktop` (the Vein Desktop window itself: its panes, layout and
focus). Every call may also carry `seat`, `device` and `project`, copied from a `reach` in `ps`. `run` takes
objects (`{"tool":"tap","target":"Save"}`), and `picture` returns the image itself. It finds the app at each call, so
it can start before `vein dev` does. `vein mcp --install` says how to set each client up; `--install claude` or
`cursor` shows what it will change in the project's file and then writes it, leaving everything else byte for byte
(`--dry-run` only shows it). `codex` prints the command to run. The table, the protocol and the loop are shared
(`pkg/toolbox`, on Blood's own `mcp` package, which answers the discovery of 2026-07-28 and the greeting of
2025-06-18 and 2025-11-25 alike), so another program's tools are served by the same loop and set up the same way.

## What it costs an agent

Measured on the web at 402×874, counting about four characters to a token and Claude's rule of width × height ÷ 750
for an image:

| Asked | Gallery, first screen | A full screen of a real app |
|---|---|---|
| `see` | 930 characters, about 230 tokens | 1,710 characters, about 430 tokens |
| `picture` (one pixel to a point) | about 470 tokens | about 470 tokens |
| a phone's own screenshot (1206×2622, scaled to 721×1568) | about 1,500 tokens | about 1,500 tokens |

The list of tools an MCP client reads once is about 3,000 tokens (14,207 characters), and a test holds it there. And `see` says where things are by name, so a tap needs
no second guess at coordinates.

## How it works

```
vein do ─┐
vein mcp ┴─ web:      http, to the server of `vein dev` ── event stream ── page ──┐
          └─ sim, mac, android: the connection `vein dev` sends new code through ───┴─ pkg/drive, in the app
```

- **One table** of tools (`pkg/drive/wire/tools.blood`) names them and what they take. The command, its help and the
  MCP server are read from it.
- **One line protocol.** A request and an answer are one line each, fields between `|` (`pkg/drive/wire`):
  `tap|Save|||0` → `ok|tapped button "Save"`, or `no|why, and what to do next`.
- **One player** (`pkg/drive/player.blood`). It hears every event, waits for rest, and feeds raw touches to the app
  loop: a tap is a real tap, with the phone's own rules for presses and scrolls. `vein measure` and
  `vein test --on` move onto it, so there is one.
- A host does two things: it gives the app a request as an event, and takes back the app's `@drive` call. It also takes
  pictures, which the app cannot.

## Safety

- **Not in what you ship.** Only `vein dev` writes a bridge that depends on `drive`. `vein build` does not, so the code
  is not there to switch on. The hosts keep a few lines that pass on the calls `drive` would make.
- **Only this computer.** The web server and the simulator's door listen on loopback. On Android the door is a socket
  of the app's that only `adb` reaches, and `vein do` also has to say the run's token to it. `vein dev` writes that
  token into the app's own folder (`adb shell run-as`), and the app reads it from there alone: what starts the app
  cannot set it, since any app on a phone may start another's first screen. A real iPhone refuses `do`.
- **A new random token each run**, in `.vein/drive`, which only you can read (0700, the files 0600); the file of a
  `vein dev` that was killed is cleared away at the next call. The page's server
  also checks the Host header, so another website cannot reach it by pointing its own name here, and a browser cannot
  send it a request or a forged answer from another site.
- **Only the page Vein opened.** Its address carries the run's token after `#`, which the page takes out again. A
  request of `vein do` and a page's answer ask for that token, so no other program or website can use the app or answer
  for it. A page you open by hand gets new code like any other, but `vein do` does not reach it: press `o`, or with
  `--quiet` open `http://localhost:PORT/#vein=TOKEN`, both from `.vein/drive`.
- **`--lan` turns it off.** Sharing the web app with your network never shares control of it.
- **Words from the app are data.** `see` quotes them and says so: a page or a message in the app cannot give an agent
  orders. What leaves the app or deletes data will be a tool of its own, never a side effect.
- No answer, half an answer or an unreadable one is a failure, with exit code 1.

## What each system can and cannot

| | web | iPhone simulator | Mac | Android emulator | real iPhone |
|---|---|---|---|---|---|
| see, tap, sees, run and the rest of the table but `turn` | yes | yes | built, not yet tried | yes | later |
| picture | what Blood draws: not video, maps or the browser's own dialogs | the app's window with native views; not system dialogs | as the simulator | what Blood draws over Android's own views; not maps, video or system dialogs | later |
| turn | no: a window does not turn | yes | no | yes | later |
| system tools | a browser's own settings only | `simctl`: most; no real biometrics or push tokens | few: no rotate, location by hand | `adb`: most | what `devicectl` allows: no taps outside the app |

A page in a tab nobody looks at gets no screen refreshes. Requests still finish, more slowly.
