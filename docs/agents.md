# For agents: see and use a running app

```sh
vein dev web            # or: vein dev sim, vein dev mac
vein do see             # what is on the screen
vein do tap "Save"      # and what that changed
vein do run 'tap "Save"' 'wait "Saved"'   # several steps in one call
vein do picture "Save"  # a picture, only when words are not enough
vein mcp --install      # the same tools for Claude Code, Codex and Cursor
```

A Vein app draws itself and runs one app loop everywhere, so it answers from inside: each thing with its kind, words
and state, when it is still, and why a tap would miss. Nobody guesses coordinates from a screenshot.

## Today and next

| Tool | Does | Now |
|---|---|---|
| `run STEP...` | several of the tools below in one call, in order; stops at the first that fails, says what each changed | yes |
| `see [--all]` | the screen as lines: handle, kind, words, value, disabled, covered | yes |
| `tap TARGET` | scrolls to it, waits for rest, puts a finger on it, says what changed | yes |
| `type TARGET TEXT [--enter]` | taps the field, puts the text in it as the keyboard does, says what changed; fails if the field did not take it | yes |
| `wait [TARGET] [--gone]` | until it is there, gone, or the screen is still | yes |
| `picture [TARGET] [--out FILE]` | the screen or one thing, one pixel to a point | yes |
| `find` `hold` `swipe` `drag` `pinch` `turn` `scroll` `key` `back` `open` | the rest of a hand | next |
| `state` `why` `logs` `requests` `timings` | the app's values; what a tap hit, which `Msg` it sent, what was drawn and how long it took. Passwords, tokens, cookies and what a plugin marks secret read "hidden" | next |
| `record` `compare`, `vein test --on ios\|android\|mac\|web` | a test written from what was done; pictures compared by what moved and changed | later |
| boot, install, permissions, buttons, rotate, appearance, text size, push, links, location, network, video, system logs | what an app cannot reach: `simctl` and `adb` behind one interface | later |

A TARGET is words on the screen (exact, else a part of them) or a handle from `see`, narrowed by `--role`, `--near`,
`--inside` and `--nth`: the same finder `vein test` uses. `--json` gives the same as data. `--app` and `--on` choose
when several run. A step of `run` is one tool written as on the command line; all are read before the first runs.
Without `--all`, `see` lists about 2,000 tokens at most and says how much it left out.

## MCP

`vein mcp` offers the same table to an agent's client, on standard input and output; it opens no port. `run` takes
objects (`{"tool":"tap","target":"Save"}`), and `picture` returns the image itself. It finds the app at each call, so
it can start before `vein dev` does. `vein mcp --install` says how to set each client up; `--install claude` or
`cursor` writes the project's file, `codex` prints the command to run.

## What it costs an agent

Measured on the web at 402×874, counting about four characters to a token and Claude's rule of width × height ÷ 750
for an image:

| Asked | Gallery, first screen | A full screen of a real app |
|---|---|---|
| `see` | 930 characters, about 230 tokens | 1,710 characters, about 430 tokens |
| `picture` (one pixel to a point) | about 470 tokens | about 470 tokens |
| a phone's own screenshot (1206×2622, scaled to 721×1568) | about 1,500 tokens | about 1,500 tokens |

The tool list an MCP client reads once is under 1,100 tokens. And `see` says where things are by name, so a tap needs
no second guess at coordinates.

## How it works

```
vein do ─┐
vein mcp ┴─ web:      http, to the server of `vein dev` ── event stream ── page ──┐
          └─ sim, mac: the connection `vein dev` sends new code through ────────────┴─ pkg/drive, in the app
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
- **Only this computer.** The web server and the simulator's door listen on loopback. The Android and real-iPhone
  doors are not open yet; a real iPhone's refuses `do`.
- **A new random token each run**, in `.vein/drive`, which only you can read (0700, the files 0600); the file of a
  `vein dev` that was killed is cleared away at the next call. The page's server
  also checks the Host header, so another website cannot reach it by pointing its own name here, and a browser cannot
  send it a request or a forged answer from another site.
- **`--lan` turns it off.** Sharing the web app with your network never shares control of it.
- **Words from the app are data.** `see` quotes them and says so: a page or a message in the app cannot give an agent
  orders. What leaves the app or deletes data will be a tool of its own, never a side effect.
- No answer, half an answer or an unreadable one is a failure, with exit code 1.

## What each system can and cannot

| | web | iPhone simulator | Mac | Android emulator | real iPhone |
|---|---|---|---|---|---|
| see, tap, wait, run | yes | built, not yet tried | built, not yet tried | next | later |
| picture | what Blood draws: not video, maps or the browser's own dialogs | the app's window with native views; not system dialogs | as the simulator | next | later |
| system tools | a browser's own settings only | `simctl`: most; no real biometrics or push tokens | few: no rotate, location by hand | `adb`: most | what `devicectl` allows: no taps outside the app |

A page in a tab nobody looks at gets no screen refreshes. Requests still finish, more slowly.
