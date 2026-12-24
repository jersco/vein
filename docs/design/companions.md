# A phone app, a desktop app, and one way to test

Decided December 2026, after reading Expo's own pages on Expo Go, Orbit, development builds, its CLI and its MCP server,
and those of Maestro and Playwright. This is a plan: nothing here works until the documents outside `design/` say so.

## What the others have, and what we take

| | What it is | What we do |
|---|---|---|
| Expo Go | One app from the store that runs a project's JavaScript. No native code of your own. On an iPhone you now make your own copy through TestFlight, and it opens a project only with the same account on both sides | **Vein Go**: runs the project's real native code. No account |
| Development build | Your app with a launcher and a menu | Every app of `vein dev` gets the menu. Go is the launcher |
| Orbit | In the Mac's menu bar: starts simulators, installs builds, opens updates | **Vein Desktop**: that, and the running app itself: what is on it, its log, its tests |
| `expo start` | Keys for each place, a QR code, several devices at once | `vein dev` for many places at once |
| Maestro, Playwright | Record, run again, wait by themselves, reports with every step | The tests we have, written by hand or recorded, on every platform |

## 1. One session, many places

Today `vein dev` serves one place. It becomes one **session** for a project: it builds for each place that is open, sends
each save to all of them, and keeps one log. The terminal, `vein do`, `vein mcp`, Vein Go and Vein Desktop are all windows
onto it, through one door: loopback only, a random token each run, one line for a request and one for an answer
(`pkg/drive/wire` has the start of it). Nothing of a session is kept in a second place.

Keys in the terminal: `i` `a` `w` `m` `p` open the simulator, Android, the web, the Mac and the phone, and with Shift ask
which one; `r` builds again, `R` starts the app afresh; `d` its menu; `e` the QR code; `t` runs the tests; `l` the log;
`o` the editor; `s` Vein Desktop; `?` all of them; `q` quits. Without a terminal it asks nothing and prints plain lines.

New commands: `vein devices` (what can run an app, `--json`), `vein open FILE|ADDRESS --on PLACE` (an `.apk`, an `.app`, a
link into the app), `vein logs [--follow] [--json]`, `vein ps`, `vein run PLACE` (the finished app, not the one with hot
reload), `vein go PLACE`, `vein desktop`, `vein doctor --fix`, `vein config --json`. Every command that lists has `--json`,
never asks when there is no terminal, and ends with a code that says how it went. A wrong word gets the nearest right one.

## 2. Vein Go, on a phone

An app in `apps/go`, written in Vein, with every plugin of ours compiled in. It finds sessions on the network, scans the
QR code or remembers the last ones, and runs the project.

- **How.** Hot reload already loads new native code into a running app, on a real iPhone too. Go loads a whole project the
  same way, but begins afresh: no state is handed over. Going back to the launcher lets it go.
- **iPhone.** iOS runs only code signed by the same team as the app, and Apple's guideline 2.5.2 forbids an app of the
  store to download code. So Go is not in the App Store: `vein go phone` builds it once with your own certificate, and from
  then on every project of yours opens in a second or two without Xcode building it. It needs a Mac, as every iPhone build
  does.
- **Android.** `vein go android` installs the APK of the release. Nothing is built, and it works from Linux, without a cable
  once it is on the phone.
- **What it cannot run** it says at once, by name: a project with native code that Go does not have, or made with another
  version of Vein. `vein dev phone` is the way for those.
- **Safety.** What comes over the network becomes code. The QR code carries the address and a key of 128 bits; every message
  is signed with it, both ways, with a number that only goes up. An unknown sender gets no answer. Go asks before it opens
  a computer it has not seen. Each project has its own folder of files and its own keychain names, and cannot read
  another's. Permissions are the phone's own and shared by all projects: the launcher says so.
- **The menu**, in Go and in every app of `vein dev`: reload, start afresh, the log, frames per second, large text, light and
  dark, point at a thing to see what it is, back to Go. By a shake, by three fingers held, or `d`. Not in what you ship.

## 3. Vein Desktop

An app in `apps/desktop`, written in Vein: the same code is the Mac app and a page in the browser, so Linux has it too.
`vein desktop` opens it. It holds no logic of its own: whatever it can do, the command line can.

- **Projects**, and the places each can run in; start a simulator, an emulator or a phone and open the project there.
- **The running app**: its screen live, what is on it as a tree, point at a thing to see its words, size, room and why a tap
  would miss; the log and requests beside it.
- **Record**: use the app and watch the test being written; say what has to be true by pointing at it.
- **Tests**: run and watch them, go through a failed one step by step with the screen before and after, compare pictures and
  accept them.
- **Files dropped on it** (`.apk`, `.app`) are installed where you say.

A small window first. The menu bar later: it needs AppKit, which our Mac host does not carry.

## 4. One way to test

A test is Blood, as now: `p.tap("Save")`, `p.see("Saved")`. No second language in YAML. What changes is where it can run and
who can write it.

- **The same hand.** A step of `vein do`, a line of a test and a tool of `vein mcp` are one thing with one name and one way to
  find its target. What an agent did can be kept as a test, and what a test says can be typed at the prompt.
- **`vein do record NAME`** writes down what is done to the running app, by a finger, a mouse or an agent, as a test in the
  app's own test file: steps by words, not by places on the screen, waits left out because rest is waited for. `--check`
  words become `p.see`. It then runs the test once without a screen and says when that does not pass.
- **`vein test --on sim|android|mac|web|phone`** plays it in the real app, through the player that `vein do` uses. Without
  `--on` it takes milliseconds, and most tests stay there. Where the two differ, the report says so: that is a finding.
- **A failure** leaves a folder: each step with what was on the screen before and after, pictures, the log, requests and times.
  `vein test --report` makes one page of it that needs no server, and Vein Desktop opens the same folder.
- **Flakiness.** No sleeping and no silent second try. `--repeat 20` says how often a test fails; `--retry` exists for a CI,
  and a test that needed it is named in the report.
- **For people.** `vein do` alone opens a prompt: the screen as a numbered list that keeps itself current, `tap 3` or
  `tap Save`, Tab completes what is on the screen, `record` starts. `vein test --watch` runs what a save touches.

## What each part must show

- **Session**: three places at once from one `vein dev`, and the time from a save to each screen, against one place now.
- **Go**: from the scan to the project on the screen, on an emulator and a simulator, then on the owner's phone when the
  owner is there. The tests of the signing: a wrong key, an old number, a changed byte.
- **Desktop**: made with Vein's own parts and nothing private; what was missing goes into Vein.
- **Tests**: one recorded test passing without a screen, on web, simulator and Android, and one made to fail with its report.

Order: the session first, since the others are windows onto it. Recording and `--on` go beside it, in `pkg/drive`.
