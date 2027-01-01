# Sized panes, a web lane, and device panes (simulator + Android)

Landed from the proof of concept on branch `poc/panes-sim-web`. Everything
below is in `apps/desktop/` unless named.

## Different-sized panes

Every pane header has a size menu (next to the app-copy words), modelled on
the "Pick app" menu:

- **Fit** — the current behaviour: the pane fills its cell.
- **iPhone** 390×844, **Android** 412×915, **iPad** 820×1180, **Desktop** 1280×800.

A non-Fit Mac pane is laid out by `beside.live` at the preset size (contained
into its cell when the cell is smaller), centered in the cell with the bars
letterboxed around it. The choice is kept in `KeptPane.size` and restored on
the next launch. Pure helpers in `stage.blood`: `preset_of`, `preset_size`,
`preset_words`, `contain_fit`, `map_contain`.

## Web lane

Add one from a project's view ("Web pane" beside Reload/Restart), or from an
empty stage ("Add a web pane", for the first running app).

- The pane's kind is `web` (`Pane.kind`, kept in `KeptPane.kind`).
- If the app is not running at the web place, the pane starts
  `vein dev <app> web` in its folder (the usual `desk.Start` road).
- A 400 ms poll (only while a web/device pane stands) asks the desk plugin to
  read `<folder>/.vein/drive/<app>-web.json` — the file `drive_open` in
  `cli/do.blood` writes (`port`, `token`) — once a web run is listed.
  `web_url_of` turns that JSON text into `http://localhost:<port>/#vein=<token>`.
- The page is shown with the native `webview` plugin's `.Page` view at the
  pane's preset size, letterboxed like any other pane; WKWebView fills that
  box. The direct `native.show` form is used (not the `webview.page`
  helper) so the page's rules can be restricted to `hosts: ["localhost"]`:
  a link to another host opens in the system's browser instead of wandering
  off inside the pane (`Event.Left` is said in a note). If the page breaks
  (`Event.Broke`), only that pane — matched by origin, since the
  event names no pane — forgets its address, says so, and the poll reads
  the drive file anew: a restarted `vein dev web` listens on a new port
  with a new token. The drive file is also re-read every 6th poll while a
  page stands, so a restart is found even before the old page breaks.
- What the page says of itself (`Event.Changed`: address, title, loading,
  back/forward) is kept on the pane (`web_title`, `web_back`, `web_forward`),
  matched by origin — scheme + host + port (`web_origin`), because a Vein web
  app navigates by pushState path (`/recipes/5`) and the page strips the
  fragment on load, so neither path nor fragment says which page an address
  is. The title stands in the pane header, and Back/Forward/Reload (Stop
  while loading) enable and are told with `webview.tell` — all still working
  after in-app navigation, and a `Broke` at the pane's own origin (new path
  and all) still clears only that pane.
- **Open in browser** (pane header) runs the existing
  `vein session open web --app <app>` in the folder.

## Device panes (iPhone simulator, Android)

Add one from a project's view ("Simulator pane" / "Android pane"), or from an
empty stage. The pane's kind is the place (`sim` / `android`).

- If the app is not running there, the pane starts `vein dev <app> <place>`.
- The picture stands in a frame with the device's outline (`device_fit`):
  a dark bezel round the screen, the screen's corners rounded as the
  device's are (55 points on iPhone, 34 on Android, scaled to the pane),
  the frame standing while the app starts. The bezel is kept inside the
  cell, and taps map through the screen's box exactly as the unframed
  picture's did.
- The 400 ms poll asks the screen first — `vein do see --app <app> --on
  <place> --json` in the folder — and only when its answer changed (or no
  picture stands yet) asks `vein do picture ... --out
  <folder>/.vein/drive/desktop-<app>-<place>.png`, at most two pictures on
  their way at once. A pane whose screen stands still is asked again every
  2nd, 4th, then 8th poll (`poll_stride_of`), and in large mode only the
  pane that has the stage is polled at all. The picture is shown `Contain`
  in the pane's box (the existing desk picture road reads
  `desktop-*.png` from `.vein/drive`).
- Input on the picture maps through `map_contain` (the same letterbox fit
  the picture is drawn with) into the app's points (`gesture_of` says which
  gesture a press was): a tap is `vein do run 'at <x> <y>'` (the `at` tool:
  `TapAt`, negative/absurd coordinates refused), a second click taps twice,
  a press held past 500 ms is a hold (`drag_at <x> <y> <x> <y> --hold`), a
  slower movement is `drag_at <x1> <y1> <x2> <y2>` (held first past 500 ms),
  a fast far one is thrown as `fling_at <x1> <y1> <x2> <y2>` (a drag or flick
  lifted in the letterbox bar lands clamped to the edge it crossed,
  `clamp_contain`, instead of being dropped; a tap there still asks for
  nothing). The wheel scrolls
  (`scroll <pts>`); a pinch is not forwarded — the host takes Cmd+wheel and
  two fingers into the zoom machinery and wheel input carries no modifiers,
  so no pinch reaches the picture (see Known POC gaps; `pinch_step` already
  builds the door's `pinch_at <x> <y> <scale>` words). The picture takes the
  keys: named keys go as `vein do key
  <keys>`, committed text as `vein do insert <text>` at the caret — both
  verified by the player, never raw OS injection. Every one of these asks
  goes through the pane's input queue (`queue_input`/`queued_input`): one
  `vein do` at a time per pane, in the order made, with typed text merged
  into the one insert waiting and wheel turns summed into the one scroll
  waiting, so fast typing ("hello" is one insert, not five racing ones) and
  trackpad scroll floods cannot race each other. Header buttons turn the
  phone (`turn`, then the size is forgotten until the next `see`) and go
  back in the app (`back`). The point-gesture and write/insert tools are
  the door work of VEIN-AUDIT §4.1–§4.3 as implemented: the thrown flick is
  `fling_at` (not `fling`, which the test phone owns), and `insert`'s text
  is its bare `words` argument, used positionally here.
- A device pane ignores its size preset for this mapping. Its true size in
  points comes, best first, from what `see` last said the screen is
  (`see_wide`/`see_high` — true on both platforms, the only source that
  survives rotation), else the loaded picture's shape (a door picture is
  the app's surface in points on both platforms: 402x874 on the Vein lead
  iPhone, 411x914 on its Android emulator at 1080x2400/420dpi — never
  device pixels), else those known devices. The poll only runs while
  `vein` is found and this app is in front, and a failed ask clears its
  flag so the pane retries. A failed picture also forgets the `see` answer
  that asked for it, so the next identical `see` asks again rather than
  resting on a picture that never came, and its reason stands in the header
  even while an older picture stands — a dead app must not look
  frozen-healthy.
- One simulator or emulator per pane: the header's device button cycles
  automatic and each device of the pane's kind (`vein devices --json`),
  kept in `KeptPane.device`, and every `vein do` for the pane then names it
  with `--device <id>` (the VEIN-AUDIT §4.1 door change in `cli/do.blood`),
  so two of a kind never collide. Automatic (no `--device`) still means the
  sole one. Picking a device the app is not running on says so plainly on
  the pane ("No game running on One yet…"), and starts the app there with
  `vein dev <app> <place> --device <id>` when nothing of that folder is
  already starting; adding a pane while its folder is already starting says
  that too, instead of starting silently nothing.

### simslim boot, in Blood

`cli/simslim.blood` (namespace `tool`) is the slim boot implemented in
Blood — the `simslim` binary is never run from Blood code. Its daemon
category lists (16 categories, 180 labels listed, 173 unique — simslim's
managed total; its "always on" daemons
excluded) were taken from `simslim profiles` output (simslim is
MIT-licensed; the lists are data) and are embedded as `SlimProfile` values.
Transitions are argv spawns (`simctl spawn <udid> launchctl
disable|enable|bootout system/<label>`), never a shell, in chunks with a
timeout and retries. `slim_boot(udid)` is upstream's `ensure`, adapted so a
booted simulator is slimmed live and never rebooted out from under its
apps: read the live overrides back (`launchctl print-disabled system`),
disable+bootout what should be off (disable alone never stops a running
job; bootout does, and disable-first means it cannot respawn), enable what
should be on, then read back and verify. A simulator that is off on a
runtime that persists overrides (iOS/tvOS 18.5+, watchOS 11.5+, visionOS
2.5+) gets its transitions merged into the per-UDID offline store
(`/private/var/tmp/com.apple.CoreSimulator.SimDevice.<UDID>/disabled.plist`,
preserving unmanaged entries including explicit `false`s), boots once and
reads back — no extra reboot when it is already slim; if a transition did
not take, it falls back to applying live, shutting down and booting again.
Off on a runtime that cannot persist is a loud refusal before any boot,
and every other failure (unknown UDID, unknown except/keep words, lost
readback) falls back the same way: slimming never fails silently into a
simulator believed slim that is stock. Pure parts, tested in
`cli/simslim_tests.blood`: `slim_desired`/`slim_pick` (category except +
label keep, deduped, a label shared with a non-excepted category staying
enabled), `slim_except_of`/`slim_keep_of` and selection problems, the
offline store's parse/merge, `slim_delta`, `slim_verify_of`, the
persistence gate (`slim_persists`), runtime and device parsing, category
counts (siri 28 including `parsec-fbf`, search 5), and `slim_is_booted`.
`slim_verify`, `slim_off` (the ensure with an empty desired set) and
`slim_measure` (process count, footprint and CPU of the launchd tree) exist
in Blood but have no CLI callers yet — wiring them into the command table
is deferred, not missing from the engine.

In `cli/device.blood`, `Device.boot` (the Simulator path) calls
`slim_boot` by default and no Simulator window is opened — that is the
point of slim. `VEIN_SIMSLIM=0` opts out; `VEIN_SIMSLIM_EXCEPT=siri,icloud`
leaves those categories enabled; any failure falls back to the plain
`simctl boot` and window below it.

### agent-device verbs, in Blood

No agent-device binary is called from Blood code. The same verbs for a
Blood app go through Vein's drive door (`vein do`, in the app's folder):

| agent-device verb | Blood equivalent (`vein do ... --app X --on sim|android`) |
|---|---|
| snapshot / see the screen | `vein do see` (words, handles, kinds) |
| press by reference | `vein do tap <words-or-@handle>` |
| press by coordinates | `vein do run 'at <x> <y>'` (TapAt; what a device pane's tap asks) |
| fill / type | `vein do type <target> <text>`; at the caret, `vein do insert <text>` |
| scroll / swipe | `vein do scroll ...`, `vein do swipe ...` |
| drag / pinch / fling by coordinates | `vein do run 'drag_at <x1> <y1> <x2> <y2>'`, `'pinch_at <x> <y> <scale>'`, `'fling_at <x1> <y1> <x2> <y2>'` (drag/fling are the pane's gestures; pinch_at is at the door, not yet forwarded from a pane) |
| screenshot | `vein do picture --out <file>` (what a device pane polls) |
| wait for text | `vein do sees <words>` |
| back | `vein do back` |
| turn | `vein do run 'turn'` (the pane's Turn button) |

The ceiling, plainly: semantic driving of a non-Blood app — `see`, tap by
words or handle, fill — on Contacts, Settings, SpringBoard or any stranger's
app, on either platform, is **impossible through Vein's door**, which only
reaches an app `vein dev` runs. agent-device does it with a native project
Vein does not have (an AX-bridge guest and/or a packaged XCTest runner on
iOS, a UiAutomation instrumentation helper on Android); building any of
those is a native sub-project, not a verb, and is out of this POC. Until
that project exists, host coordinate operations are the interim ceiling for
non-Blood surfaces — and this POC does not shell to `simslim`/
`agent-device` binaries from Blood code, nor drive the simulator home
screen or system UI. A device pane drives the app `vein dev` runs; it is
not a general simulator remote.

## Tests

`apps/desktop/stage_tests.blood` (and `cli/simslim_tests.blood` for the
slim boot's pure parts):

- preset parsing and sizes (`preset_of`, `preset_size`, `preset_dims`),
- contain-fit mapping (`contain_fit`, `map_contain`, `at_step`),
- the web URL built from drive JSON text (`web_url_of`, `web_file`),
- a kept pane's kind+size round trip (including a pre-kind kept file),
- device sizes and off-centre tap mapping (a device pane ignores its
  preset; quarter/three-quarter points land where they should, letterbox
  bars take no tap; what `see` said wins, rotation included, and a door
  picture's shape is points on both platforms — 411x914, not pixels),
- press classification and step words (`gesture_of`, `drag_step`,
  `hold_step`, `fling_step`, `pinch_step`, `scroll_step`), door key names
  (`door_key`, Shift included on named keys), the device cycle, web origin
  matching (`web_origin`, real path routes), drags released in the bar
  clamped to the edge (`clamp_contain`), input queueing/merging
  (`queued_input`), poll strides and the large-mode visibility gate,
- phone tests: a web pane reads its drive file, gets its URL, keeps what
  its page says (`Changed`), forgets a matching `Broke` only, and reads
  anew; a simulator pane is `see`n, pictured, and a tap in its middle
  becomes `vein do run 'at 201 437'` (402x874, not a preset); one that
  drags, flicks, holds, scrolls, is typed and keyed into, goes
  back, turns and cycles its device with `--device` named on its asks; one
  whose input is asked one at a time in order with wheel turns merged
  behind the ask in flight (the harness can show asks waiting and merged —
  it cannot show process-level racing, which the queue removes by
  construction); one whose failed picture is retried on the next unchanged
  `see` with its reason over the old picture; and picking a device the app
  is not running on, both starting it there by identifier and saying so
  plainly when it is already starting.
- `pkg/drive/wire/wire_tests.blood`: `at` becomes `TapAt`, and negative or
  absurd coordinates are refused.

## Known POC gaps

- The door changes of VEIN-AUDIT §4.1–§4.3 have landed (`cli/do.blood`,
  `pkg/drive`): `drag_at`/`pinch_at`/`swipe_at`/`fling_at`, `write`/`insert`,
  and `--device` addressing are all implemented, and the pane asks for them
  in exactly that syntax — except `pinch_at`, which the pane cannot send
  yet (see the pinch gap below). Whole-screen screenshot and device
  recording (host `simctl io`/`screenrecord` verbs) are not pane features
  yet: no such `vein` host verbs are wired, so a device pane offers no
  recording chrome — the door's own `record` (a test of what was done) is
  the only recording a pane's play can use.
- A device pane's size is exact once `see` has answered; until then it maps
  against this Mac's known devices (402x874 sim, 411x914 Android) or the
  loaded picture's shape — one frame, on a different device. The same app
  running on two devices of one kind from one folder still share one link
  file (`<app>-<place>.json`), so `--device` tells panes apart only where
  `vein dev` itself kept both links; that collision is `vein dev`'s, not
  the pane's.
- A long press is a held drag that goes nowhere (`drag_at x y x y --hold`,
  the door's 500 ms lift-off): holds of a chosen length (seconds) have no
  coordinate door verb yet. Pinch is not forwarded from the pane: `ui`
  routes Cmd+wheel and two-finger pinches to its zoom machinery
  (`EV_PINCH`, for `View.zoom_by_fingers` views) and `Input.Wheel` has no
  modifiers, so `on_input` never sees one — it waits on a pinch input kind
  in `pkg/ui`, outside this portion. Typing goes to the focused field at
  the caret (`insert` — the phone harness's text commits belong to fields, so
  its pane test types character keys, which the pane forwards as `key`);
  `adb shell input text` is never used from a pane
  (`tools/sim-poc/REFERENCE.md` §1.3: it exits 0 while silently dropping
  text — the door's verified type/insert is the only typing here).
- The Blood slim boot's live path is per-label disable+bootout by argv
  spawn (chunked, timed out, retried over passes), verified by readback.
  On a runtime that cannot persist overrides it still slims this boot
  session (upstream's only route there) and says so; the offline-store
  path is what makes an off simulator slim on its one boot.
  `slim_verify`/`slim_off`/`slim_measure` are implemented in Blood with
  pure tests but no CLI callers yet.
- The daemon lists are a snapshot of simslim's profiles (iOS 26.5-era
  measurements); a newer runtime may want a category refreshed.
- `workspace.blood` at the worktree root only registers the POC packages
  so their tests run with the rest, and `tools/sim-poc/` holds the
  read-only probe specs and analysis this POC was built from — neither is
  product. The product in this diff is `apps/desktop/**`,
  `cli/simslim.blood` (+ tests), the `--device` door change in
  `cli/do.blood`, and the point-gesture/write tools in `pkg/drive/wire/`.
