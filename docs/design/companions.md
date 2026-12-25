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

### The door, for the phone and for the other windows

Two listeners, one session.

**The computer's door**: loopback, a port and a random token each run, written to `.vein/session-<app>.json` (0600). The
terminal, `vein do`, `vein mcp` and Vein Desktop use it. One line asks, `token` first and then the words as
`pkg/drive/wire` packs them (`cmd|arg|…`); one line answers, `ok|…` or `no|why, and what to do`. `logs|follow` and
`watch` answer with a line for every thing that happens, until the caller hangs up. The file is written first and then
put in place. A line without the token gets no answer, and one that looks like HTTP closes at once: a web page can
send bytes to a port of this computer.

**The phone's door**: opened only when asked (`e` or `p`, `vein go`, `--lan`), on the network, and closed with the
session. The phone connects; the computer never reaches out. The code is `veingo://HOST:PORT?k=KEY&n=NAME&h=HOST2`: KEY is
16 random bytes, one per project and computer, kept in `.vein/phone.key` (0600) so that Go finds a remembered computer
again; delete the file, or `vein dev --new-key`, and every phone is forgotten. HOST and each `h` are private addresses
(10/8, 172.16/12, 192.168/16, 100.64/10, 169.254/16, 127/8, fc00::/7, fe80::/10) and Go takes no others: any web page can
write such a link, so a link never connects without asking. While the door is open, and only then, the session announces
itself as `_vein._tcp` with its name and the first 8 bytes of SHA-256(KEY), never the key; everybody on the network can
read the project's name there. An emulator, a simulator and a cabled Android reach it on 127.0.0.1 (`adb reverse`).

The words and bytes are `pkg/drive/wire/door.blood`, used by both ends:

- Greeting: phone `vein-go 1 PN MAC` with MAC = HMAC(KEY, "vein-go 1 phone PN"), computer `vein-go 1 SN MAC` with
  MAC = HMAC(KEY, "vein-go 1 answer PN SN"). PN and SN are 16 random bytes as 32 hex digits. A frame's key is
  HMAC(KEY, "vein-go 1 session PN SN"), so a recording of an old talk opens nothing. No right greeting, no answer at all.
- A frame is a line `N KIND LENGTH MAC`, then LENGTH bytes. MAC is HMAC-SHA-256 over `FROM N KIND LENGTH\n` and the bytes,
  FROM being `p` (phone) or `s` (computer), compared in constant time. N is 1 for the first frame each way and one more
  every time. A wrong line, number or MAC ends the talk.
- Before a greeting is right: at most 128 bytes, within 5 seconds, at most 8 callers waiting, and none of them holds up
  another or a save. A frame's line is at most 128 bytes and LENGTH is checked before anything is read: `code` and `file`
  64 MB, `answer` 8 MB, the rest 1 MB.
- Phone to computer: `hello` (name, system, Go's Vein version, target, the native modules it carries, on an iPhone the
  team Go was signed with), `want` (files it lacks), `ran` (the number now on screen, or what went wrong), `again`
  (reload or restart, from the menu), `log`, `answer` (of a `do`, with its number).
- Computer to phone: `welcome` (name, bundle, title, version, and every file needed with its SHA-256 and size) or `no`
  (with the missing modules by name), `file` (path, then bytes: a path that leaves Go's folder is refused), `code`
  (number, then the library as hot reload builds it), `txt` (compiler words), `do`, `menu`, `bye`.
- Signed, not secret: somebody on the same network can read what goes by. Go and the QR code say so.

## 2. Vein Go, on a phone

An app in `apps/go`, written in Vein, with every plugin of ours compiled in. It finds sessions on the network, scans the
QR code or remembers the last ones, and runs the project.

- **How.** Hot reload already loads new native code into a running app, on a real iPhone too. Go loads a whole project the
  same way, but begins afresh: no state is handed over. A library once loaded is never unloaded, and the same build (by
  its sha256) is loaded once; going back to the launcher closes the project and keeps the library.
- **iPhone.** iOS runs only code signed by the same team as the app, and Apple's guideline 2.5.2 forbids an app of the
  store to download code. So Go is not in the App Store: `vein go phone` builds it once with your own certificate, and from
  then on every project of yours opens in a second or two without Xcode building it. It needs a Mac, as every iPhone build
  does.
- **Android.** `vein go android` installs the APK of the release. Nothing is built, and it works from Linux, without a cable
  once it is on the phone. It is not in Google Play, which forbids an app to download `.so` files.
- **What comes over the wire:** the Blood code (screens, look, words), assets, fonts, symbols, and the parts of `app.json`
  read while the app runs.
- **What it cannot run** it says at once, by name: a project made with another version of Vein; with its own Swift, Kotlin or
  C++, or a plugin of another maker that has native code; a library or an Android permission that Go does not have.
  `vein dev phone` is the way for those.
- **What runs but differs,** said as a warning: permission texts, icon, name, orientation, background modes and links are
  Go's; no widgets or actions; what is tied to the bundle id (push, store purchases, Sign in with Apple, passkeys, attest)
  does not work.
- **Safety.** What comes over the network becomes code. The QR code carries the address and a key of 128 bits; every message
  is signed with it, both ways, with a number that only goes up. An unknown sender gets no answer. Go asks before it opens
  a computer it has not seen. Each project has its own folder of files and its own keychain names, so through Vein's
  modules it cannot read another's. That is a tidy separation and not a wall: a project is native code inside Go's process,
  with all of Go's rights, and one written to do harm could read whatever Go can. So Go opens only computers you trust, and
  says so. Permissions are the phone's own and shared by all projects: the launcher says that too.
- **The menu**, in Go and in every app of `vein dev`: reload, start afresh, the log, frames per second, large text, light and
  dark, point at a thing to see what it is, back to Go. By a shake, by three fingers held, or `d`. Not in what you ship.

### Tried before building it

Throwaway patches of the two hosts, December 2026; a 1.5 MB project loaded ten times into another app and left again.

| Where | A new copy each time | The same library again | Time to show it |
|---|---|---|---|
| iPhone simulator (arm64) | 28 → 30 MB, no crash | flat at 26–30 MB | 8–43 ms |
| Android emulator (arm64 translated on x86_64) | 13 MB more each load | flat at 93–96 MB | 0.5–0.8 s on a loaded machine |

`dlclose` returns success on the emulator and frees nothing. So a save costs memory until Go is closed, as hot reload does
today, and going between two projects costs none. What the host must reset for each project: the `Native` object and its
modules (plugins have nothing that ends them, and need it), saved handles, the text cache and the screen reader's tree.
Not tried: a Mac app, and a real iPhone or Android phone.

**Size** with every plugin, release, against a blank app: the Android APK is 4.6 MB (2.1 MB); the iPhone app, unsigned, is
5.8 MB and 1.9 MB zipped (2.3 MB and 1.0 MB). The iPhone one is without `home`, which does not build without a widget.

**From the scan to the screen,** not yet measured on a phone. A small project on the simulator shows in under 45 ms once the
library is there; the Gallery's development library (9.5 MB, 4.2 MB zipped) took 5.8 s to send and show on the emulator, and
1.2 s when already there. Before that the computer builds it: 8–9 s for one changed word in the Gallery.

**Android, from Google's pages:** an app should load only code in its APK, and Android 10 forbids running (`execve`) a file
it wrote; loading a library with `dlopen` still works at target 36. From target 37, a library loaded by Java's `System.load`
must be read-only, so Go marks the file read-only before writing into it; and reaching the local network needs a permission
(`ACCESS_LOCAL_NETWORK`). From 2026 to 2027 an APK from a developer Google has not verified installs only through a longer
flow; `adb` is not affected.
([14](https://developer.android.com/about/versions/14/behavior-changes-14),
[17](https://developer.android.com/about/versions/17/behavior-changes-17),
[loading code](https://developer.android.com/privacy-and-security/risks/dynamic-code-loading),
[verification](https://developer.android.com/developer-verification),
[Play](https://support.google.com/googleplay/android-developer/answer/9888379))

The other way, Go with the web build in the App Store, is weighed in [go-store.md](go-store.md).

### What is built

`apps/go` is an ordinary Vein app with one plugin of its own, `apps/go/host`.

- **The launcher** scans the code (with the `camera` plugin), takes a typed address, or opens a `veingo://` link, keeps
  the computers you said yes to, and forgets one. Before the first connection it asks "Trust this computer?", with the
  computer's name, six digits to compare and what a yes allows. Nothing is connected to before the yes.
- **The talk** is `drive.wire`'s door, read in Blood (`link.blood`, `session.blood`). A frame's signature and number are
  checked before anything looks at its body; a file also has to have the size and SHA-256 the computer listed. A wrong
  key, a changed byte, a frame sent again, one recorded from an earlier talk, one that is too long and a connection lost
  half way each have a test.
- **On the iPhone** the project's library runs with plugins, files and secrets of its own, while Go's code goes on unseen
  and hears the computer. The menu over a project is a button that can be dragged to any edge, a shake or three fingers
  held: reload, start again, what went wrong, and back.

Not built yet: the computer's side (`cli/phone.blood`), `vein go`, the list of computers near by, `tell` for changed
words, a project's own fonts and symbols, and Go on Android.

### Who Go trusts

What comes over the network becomes code, so this is the whole of it.

**Whom.** A computer is whoever holds its key: 16 random bytes that the computer makes, one for each project, and shows
inside the QR code and in the address under it. A "computer" in Go's list is one such key. There is no key exchange over
the network. The camera, or the person's typing, is the only way
the key reaches the phone. So **the QR code is a secret**: whoever photographs it, or sees it in a shared screen, can
stand in for the computer to the phone that trusts it, and for the phone to the computer. Go connects only to private
network addresses, so a link cannot send it out to the internet.

**The yes.** The first time, Go asks "Trust this computer?" and shows six digits made from the key, which the computer
shows too. They are there for a code or a link that did not come from your own screen: a sticker, a message. They are
not proof against somebody who has seen your screen: six digits can be matched by trying, and whoever saw the screen
may have the key itself.

**Each talk.** Both sides draw a nonce. The phone's first line is signed with the key, and the computer answers with a
signature over both nonces, so neither a stranger nor a recording gets an answer. Every frame after that is signed with
a key made from the two nonces and carries a number that goes up by one. An altered, repeated, reordered or old frame,
and one from another talk, ends the talk before its body is read. **Signed, not secret:** anybody on the same network
can read a project's code and files on their way.

**How long.** Until the computer is forgotten. There is no date on it.

**Taking it back.** "Forget" on the phone deletes the key from the Keychain, and the computer's projects with what they
wrote and kept secret. A computer makes a new key when `.vein/phone.key` is deleted (or `vein dev --new-key`), and every
phone has to be asked again. The computer's side of this is not built yet.

**What a yes gives away.** A project is native code inside Go's own process, so **it can do whatever Go can**. The
question says so. Projects get folders, state and `secure` names of their own, which keeps one out of another's way by
accident. It is not a wall: native code can open any file of Go's, read any item of its Keychain (the keys of the other
trusted computers too), and go on running after "Back to Vein Go" until Go is closed. What the phone allowed Go (camera,
location, and so on) every project has without being asked again. Only trust a computer whose code you would install.

**What Go keeps, and where.** A computer's key: the Keychain. Its name, its addresses and a fingerprint of the key: Go's
saved state. A project's code and files: a folder per computer and bundle. Go only dials out; it listens to nobody.

**Outside Go.** The code that loads a library is compiled only into an app whose plugin says `"guest": true`. A project
built with `vein build` has none of it.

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
