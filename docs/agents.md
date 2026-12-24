# For agents: see and use a running app

```sh
vein dev web            # or: vein dev sim, vein dev mac
vein do see             # what is on the screen
vein do tap "Save"      # and what that changed
vein do picture "Save"  # a picture, only when words are not enough
```

A Vein app draws itself and runs one app loop everywhere, so it answers from inside: each thing with its kind, words
and state, when it is still, and why a tap would miss. Nobody guesses coordinates from a screenshot.

## Today and next

| Tool | Does | Now |
|---|---|---|
| `see [--all]` | the screen as lines: handle, kind, words, value, disabled, covered | yes |
| `tap TARGET` | scrolls to it, waits for rest, puts a finger on it, says what changed | yes |
| `wait [TARGET] [--gone]` | until it is there, gone, or the screen is still | yes |
| `picture [TARGET] [--out FILE]` | the screen or one thing, one pixel to a point | yes |
| `find` `hold` `type` `swipe` `drag` `pinch` `turn` `scroll` `key` `back` `open` | the rest of a hand | next |
| `state` `why` `logs` `requests` `timings` | the app's values; what a tap hit, which `Msg` it sent, what was drawn and how long it took | next |
| `run` `record` `compare`, `vein test --on ios\|android\|mac\|web` | many steps; a test written from what was done; pictures compared by what moved and changed | later |
| boot, install, permissions, buttons, rotate, appearance, text size, push, links, location, network, video, system logs | what an app cannot reach: `simctl` and `adb` behind one interface | later |

A TARGET is words on the screen (exact, else a part of them) or a handle from `see`, narrowed by `--role`, `--near`,
`--inside` and `--nth`: the same finder `vein test` uses. `--json` gives the same as data. `--app` and `--on` choose
when several run. An MCP server over the same table of tools, for Claude Code, Codex and Cursor, comes next.

## How it works

```
vein do ── web:       http, to the server of `vein dev` ── event stream ── page ──┐
        └─ sim, mac:  the connection `vein dev` sends new code through ────────────┴─ pkg/drive, in the app
```

- **One table** of tools (`pkg/drive/wire/tools.blood`) names them and what they take. The command, its help, and later
  MCP and these docs are read from it.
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
- **Only this computer.** The web server and the simulator's door listen on loopback. The Android and real-iPhone
  doors are not open yet; a real iPhone's refuses `do`.
- **A new random token each run**, in `.vein/drive`, which only you can read (0700, the files 0600). The page's server
  also checks the Host header, so another website cannot reach it by pointing its own name here, and a browser cannot
  send it a request or a forged answer from another site.
- **`--lan` turns it off.** Sharing the web app with your network never shares control of it.
- **Words from the app are data.** `see` quotes them and says so: a page or a message in the app cannot give an agent
  orders. What leaves the app or deletes data will be a tool of its own, never a side effect.
- No answer, half an answer or an unreadable one is a failure, with exit code 1.

## What each system can and cannot

| | web | iPhone simulator | Mac | Android emulator | real iPhone |
|---|---|---|---|---|---|
| see, tap, wait | yes | built, not yet tried | built, not yet tried | next | later |
| picture | what Blood draws: not video, maps or the browser's own dialogs | the app's window with native views; not system dialogs | as the simulator | next | later |
| system tools | a browser's own settings only | `simctl`: most; no real biometrics or push tokens | few: no rotate, location by hand | `adb`: most | what `devicectl` allows: no taps outside the app |

A page in a tab nobody looks at gets no screen refreshes. Requests still finish, more slowly.
