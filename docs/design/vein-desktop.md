# Vein Desktop, first version

A plan, December 2026: nothing here is built. It narrows [section 3 of the companions](companions.md) to a small Mac
app like Expo's Orbit, written in Vein, that holds no logic of its own.

## What Orbit does today

From [its page](https://expo.dev/orbit) and [its repository](https://github.com/expo/orbit) (2.10.3): a menu bar app
that lists and starts simulators and emulators, installs an `.apk`, `.app` or ad hoc `.ipa` that is dropped on it,
installs cloud builds and updates, opens Snack and Expo Go links, pins projects, signs an `.ipa` again with your Apple
ID, pairs devices and starts at login. It is React Native for macOS, Electron on Windows and Linux, and it does its work
by running a CLI of its own that answers in JSON. Its list names neither starting a dev server nor reading an app's log.

## What ours does, and by which command

Desktop runs `vein` with `--json`, as separate arguments and never through a shell, and reads what it prints. It opens no
socket and reads no file of `.vein`. What it cannot ask `vein` for, it cannot do.

| In the app | Today | Missing |
|---|---|---|
| Devices and simulators, on or off | `vein devices --json` | starting one without running anything on it |
| Projects, and what runs | `vein ps --json`, in one project's folder | the list of projects; iPhone sessions, which `ps` does not see |
| Start `vein dev` | run it as a program and show its lines | |
| Stop it | kill the pid that `ps` gives | a `vein stop` |
| Add a place to a running session, reload | keys in the terminal only | the session's door |
| Open a build or a link | `vein open FILE --on PLACE --device NAME` | |
| Open a project on a phone | `vein dev phone`, `vein run phone`, `vein go phone` | |
| Logs | `vein logs --follow --json` | an iPhone's log, which nothing reads yet |
| A picture of the running app | `vein do picture` | a phone in Vein Go, which `vein do` cannot reach |
| Vein Go's link and QR code | printed by `vein dev --lan` | asking a running session for them |

I read "the picture and QR code of Vein Go" as the last two rows.

**The session's door** (made, step 1). [The companions](companions.md) decided it: `vein dev` writes
`.vein/session/<app>-<pid>.json` with a loopback port and a random token, and answers `places`, `open|PLACE|DEVICE`,
`again`, `again|restart`, `code` and `stop`. A key in the terminal and a word at the door call the same function.
`code` answers the link, the six digits and the QR code as rows of `0` and `1`, so that the app draws it with ordinary
parts. `vein ps --json` gives each place's `project`; `--all` reads the projects listed in this copy of vein.

A session that is building hears nothing until the build is done, as with its keys.

## Not in the first version

Watching the running app's tree, recording and tests (the rest of the companions' section 3); the browser version, and
so Linux and Windows; accounts, cloud builds and updates, which Vein has none of; signing an `.ipa` again; pairing;
starting at login; updating itself.

## Where it lives and how it ships

`apps/desktop`, beside `apps/go`, with its own tests and one local plugin. `vein desktop` builds it on your computer from
the same checkout, so app and CLI are never of two versions, and opens it. That needs Xcode. A signed and notarized zip
with each release would not, but it takes a Developer ID, and is for later.

## What Vein lacks for it

| | Generic? | Proposed |
|---|---|---|
| **Running a program** and reading its lines | No phone allows it | a plugin of the app's own, not a public call |
| **A menu bar item** | Yes: many Mac apps want one | a plugin of the app's own at first |
| **A dropped `.app`**: Vein's host takes no folder (`BloodDrop.inc`), so `on_drop` never hears of one | Yes | the app's plugin takes the drop itself |

## Step 0: what was seen

A throwaway Vein Mac app with a plugin of its own, built by `vein build mac` with no Developer ID (hardened runtime, no
sandbox), opened behind other windows with the bare environment of the Finder, on macOS 27. Its code is not kept.

- **Running `vein`: works**, with `posix_spawn`, `version`, `devices --json`, `ps --json` and `doctor`. Catalyst cannot
  say which folder the new program starts in (`posix_spawn_file_actions_addchdir_np` is not there): the app goes to the
  folder itself (`chdir`) just before, and starts one program at a time.
- **The environment is bare** (`PATH=/usr/bin:/bin:/usr/sbin:/sbin`, no `ANDROID_HOME`), and `vein` still found Xcode,
  the simulators and a connected iPhone. Android was not tried: that Mac has no Android tools.
- **A menu bar item: works, with no AppKit bundle.** `NSStatusBar` by name gives an item, it shows, and its click reaches
  Swift. `NSApplication` by name takes the app out of the Dock. So step 5 needs no change to `vein build mac`.
- **A dropped `.app`**: what such a drag holds has `public.file-url`, which gives the place of the app on disk, so the
  plugin need not copy it. Seen with an item made in the app: **no real drag from the Finder was made.**
- A plugin is only made when the app first asks it for something: this one says `"early": true`.

## Step 3: what was made

`apps/desktop`, with the plugin `desk` (running `vein`, and drops), and `vein desktop`, which builds it, writes where this
`vein` is into the app's settings and opens it. The app keeps running what it started when it is quit: `vein dev` writes
to a file and not to the app, and `vein stop` ends it. A `vein` whose `ps` does not know `--all` is told apart as too old.

The window: a project that runs has Vein's pulse line, still and in the signal colour, and says where it runs in a
person's words. Run is quiet until the mouse is over its row; Stop is always there. Where Run goes is one choice beside
the title, "Automatic" first. Simulators and emulators that are off are behind "12 more", with a field to find one where
there are more than eight. It asks `vein` what runs only while it is the app in front or something is starting, and once
when it comes back to the front.

It opens at 420 by 560, from `"mac": {"window"}` in its `app.json`, and `vein session` says to a running `vein dev` what
its keys would.

Where Vein's parts do not fit:

- **A row's picture is grey**, a symbol or letters. The pulse line is drawn in a `vein.cell` of the app's own.
- **A row without a press says nothing of the mouse**, and there is no asking whether a button has the keyboard's ring.
  The project's row listens with `View.hover`.
- **Headless pictures** draw the web's icons, so an SF Symbol without a drawing there is a dashed square.
- **A dropped folder**: the app's plugin takes it, as step 0 saw. No drag from the Finder has been made by hand.

## Steps, each its own branch

Lines are guesses, tests not counted.

| | What | Lines |
|---|---|---|
| 0 | Try the unknowns in a throwaway app: a menu bar item by name, `posix_spawn` from a Vein Mac app, an `.app` dropped on it, `vein` run from the Finder | 100 |
| 1 | CLI: the session's door, `vein stop`, `ps` for every session and, with `--all`, every project `vein` has run | 300 |
| 2 | CLI: `vein devices start NAME` | 80 |
| 3 | The app as a small window: projects, devices, start and stop, the plugin that runs `vein` and takes drops; `vein desktop` | 600 |
| 4 | Logs, the picture, Vein Go's QR code | 300 |
| 5 | The menu bar item, in the app's plugin | 120 |

Step 5 is last because the rest works without it. With no menu bar it is not yet Orbit: if that matters most, it moves to
just after step 0.

## Decided, 25 December 2026

1. The menu bar item starts as a plugin of the app's own, beside the one that runs programs. It becomes a public one when
   a second app wants it: names may not change after 1.0, and one user does not show what they should be.
2. `vein stop`, `vein ps --all` and `vein devices start` it is.
3. The menu bar comes last, but step 0 tries it, since without it this is not what Orbit is. AppKit is loaded in every
   Catalyst app, and Vein already reaches `NSWorkspace` by name: `NSStatusBar` the same way may need no bundle.
