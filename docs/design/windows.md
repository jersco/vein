# Several windows

A recipe beside the diary: two windows of one app on an iPad, or a second window on a Mac. Not built. This says what
it would take, what every other app would pay, and what to do now.

## What apps do with it

The app that raised this, written in SwiftUI, does two things:

- **iPad:** `UIApplicationSupportsMultipleScenes` is true, so the system can show the app twice. Each window has its own
  tabs and pages; the account and the stores are the same objects, so a change in one shows in the other at once. The
  app never opens a window itself there: the person does, with the system's gestures.
- **Mac:** one main window, a window for each recipe (`openWindow(id:value:)`: the same recipe asked again comes to the
  front), and the Settings window.

## What Vein has today

One app value and one scene, behind one handle (`Session { app, surface }` in `pkg/ui/ext/ios`). Each host has one view: an
iPhone's controller, one Android activity (`singleTask`), one browser tab. One snapshot file holds the state. A plugin
answers one host, and finds "the" window to show something over. `UIApplicationSupportsMultipleScenes` is false.

A web app open in two tabs is already two apps with one saved place: each loads it at its start, and the newest change
wins.

## Two ways

**One app each.** A window is a second copy of the app, with its own value. Little work in the hosts, but two copies of
the data that drift apart, two writers of one snapshot, and no telling which copy a push or a background task is for.
It is what two browser tabs do, and an app cannot share a store through it. Not this.

**One app, several windows.** The app value stays one; each window has its own scene (what is scrolled, focused, moving,
which sheet the engine holds). This is the one worth building, and it needs:

| Where | What |
|---|---|
| The app's side | `draw` is told which window (`v.window()`, "" for the first); `ui.open_window(cmds, "recipe", key)` and `close_window`; the app hears that one closed. Each window's tab and path are the app's own state, kept by that key |
| Loop and engine | A handle holds the app and a list of surfaces; each event names its window. After a message in one window, the others draw again. What `Cmds` asks of the screen (focus, scroll, animation) goes to the window that asked |
| Phone calls | An answer goes back to the window that asked, and what a call presents (the photo picker, a share sheet, sign-in) comes up over that window. About 25 Swift and 9 Kotlin plugin files find the window themselves today |
| iPhone, iPad, Mac | A controller per scene, the global `shown` gone, scene requests to open and close, which window showed what kept with the state, a title and a size on a Mac |
| Android | An activity per window (`FLAG_ACTIVITY_NEW_DOCUMENT`), `Host.view` per activity, the same answer routing |
| Web | No. A second browser window is a second program; sharing the app would need a `SharedWorker` under everything. The app opens its page or a sheet there |
| Test phone and tools | Several screens in one test (`p.window("recipe")`), pictures and `vein do` per window, saved state and hot reload per window |

Perhaps 2,000 to 3,000 lines across these, a rewrite of how each host starts, and a pass over every plugin that
presents something: the largest change to the loop so far. It is a guess from reading, not from trying it.

## What other apps would pay

An app that does not ask for windows (in `app.json`) would keep one scene, one activity and one snapshot, and its code
would not change: `v.window()` is "" and nothing else is new to it. It would still carry the hosts' longer code, a
window number on every event, and the risk of this rewrite to the paths every app uses.

## Recommendation

Do not build it now. For a recipe beside the diary, an iPad and a Mac are wide enough to show both in one window:
`vein.split_view` does that today, with no new ground under anybody's app. Build windows when a second app needs one that
a split cannot stand in for, such as two documents side by side that the person arranges, and then as one app with
several windows, opt-in, iPad and Mac first.
