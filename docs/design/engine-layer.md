# What we add to Blood's engine

`pkg/ui` is Blood's `ui` with our additions. The line between the two is a folder:

- **Outside `pkg/ui/ext/`** every file is one Blood's `ui` has, at the same place. Some are untouched, the others have
  changes of ours in them.
- **Inside `pkg/ui/ext/`** everything is ours alone, in folders of the same names (`ext/slab/`, `ext/ios/`, `ext/web/`).
  The namespaces did not change: an app and the rest of the engine name things as before.

`pkg/motion`, `pkg/color` and `pkg/gpu` are packages their `ui` uses. We carry them as they are: nothing of ours goes in.

A new addition goes in `ext/`. Where one of their files has to do something for it, it says so in a call of a line or
two. When Blood does what a part of ours does, that part goes.

What Blood's `ui` would need for us to use it without a copy is in [blood-hooks.md](blood-hooks.md).

## How the line is held

`node scripts/check/engine-line.mjs` counts the lines of ours inside each of their files: those that are not in the file
as the release named in `pkg/ui/BASE` has it. `scripts/check/engine-lines.txt` says how many each file may have and why
they are there. A file with more fails, and so does a new file outside `ext/`, or one in `ext/` with the path of one of
theirs.

- To see them: `node scripts/check/engine-line.mjs --list pkg/ui/step.blood`.
- After taking some out: `--update` lowers the numbers. It never raises one.
- When a change needs more: first try to put it into `ext/` behind one call. If it has to stand in their file, raise the
  number by hand and see that the reason beside it still holds.

It runs without the network: `scripts/check/engine-base.txt` records their files as three bytes a line. A merge writes
that record again (`update-blood.sh ui VERSION`). It only holds the files we have, so after copying one more of theirs
in, run `--record CLONE TAG` with a clone of Blood.

A line counts when it is new or changed, not when one of theirs is gone: what we left out costs a merge little, since a
change of theirs to it is dropped.

## The additions

Blood 0.0.24 took no file out. Its screen reader calls are now the ones for radio buttons, pictures, live regions,
ranges, reading order and focus, and our hosts act on them. Ours that remain say more: `View.announce` has urgent news
in words of its own, `View.adjusts` takes a screen reader's steps to the app, where their ranges are numbers alone, and
there is no call of theirs for a checkbox.

"Hooks into" names their files that call into the part; a part with none only uses what is theirs. "Goes when" is what
Blood would have to bring for it to be taken out.

| Addition | Files in `ext/` | Hooks into | Why Blood's own does not do | Goes when |
| --- | --- | --- | --- | --- |
| Long lists and walls that need nothing from the app | `lazy`, `list`, `list_anchor`, `wall` | `step`, `view`, `slab/layout`, `host/text` | `View.list` asks the app for the window and the row heights, and keeps the rows edge to edge. Ours measures, remembers the place, anchors it when data changes, moves rows that are reordered, and has columns of unequal height | their list measures its own rows, keeps its place and animates reordering |
| Raw touches and what they mean | `touch/`, `tap`, `hover`, `marks`, `share`, `input`, `motion/fling` | `step`, `view`, `routing/`, `motion/book`, `window/core` | their hosts each decide what a tap, a drag and a fling are. Ours decide nothing, so all platforms feel alike and one set of tests covers them | they take raw touches and hold the rules in Blood |
| Gestures a component keeps to itself | `gesture`, `turns`, `drag`, `lift`, `frame`, `slide` | `step`, `view`, `routing/`, `motion/book` | `View.on_drag` sends the app a message per move, and `draw` runs for each | a drag can move a value without `draw` |
| Movement without `draw` | `follow`, `drift`, `moving`, `slab/follow`, `slab/ticking`, `motion/places`, `deadline` | `step`, `slab/`, `motion/book`, `routing/projection`, `gpu/encode`, `window/shell` | `Style.transition` eases one box from a style to the next; what follows a finger, a scroll or the clock goes through `View.spring`, which gives `draw` the value, so `draw` runs every frame | a box's place, size, fade and color can follow a spring in the engine |
| Zoom, turn and pose | `zoom`, `zoom_hand`, `turn`, `pose`, `slab/posed`, `routing/turned`, `gpu/turned` | `gpu/encode`, `routing/`, `window/`, `a11y`, `slab/`, `step` | theirs has `Style.scale` and `rotation` for the paint of one box. Touches, clips and screen reader boxes of a whole subtree do not follow | a subtree has a transform that paint, hit tests and accessibility share |
| What comes over the screen | `layer`, `layer_aside`, `said`, `room`, `slab/roots`, `menu_bar` | `step`, `view`, `a11y`, `routing/`, `slab/layout`, `motion/book` | their `kit` overlays are boxes with `overlay: true`, each with its own leaving, focus and Escape, and nothing is dragged away with a finger | the engine has one life for a layer: order, entering, leaving, focus, dismiss by gesture |
| Keyboard and focus | `arrows`, `tabbing`, `held_keys`, `actions`, `follows`, `gpu/ring`, `one_key` | `step`, `view`, `routing/`, `gpu/encode`, `slab/` | theirs tabs through what is drawn and keeps one ring style; a held Return presses again, and nothing says that two boxes share a key | their Tab reaches what is scrolled out, arrows move within a group and a held key presses once |
| Forms and editors | `form`, `caret`, `styled` | `step`, `view`, `a11y`, `routing/`, `slab/memo` | their fields have no sending, checking or secret values as one thing; their `View.editor` is for a shared document, not for looks over plain words in the phone's editor | their field knows a form, and their editor is the system's with styled runs |
| Layout that nothing falls out of | `slab/fit`, `slab/row`, `slab/squeeze`, `slab/shrink`, `slab/spread`, `slab/grid`, `by_call` | `slab/layout`, `slab/memo_layout`, `slab/slab`, `step`, `a11y`, `canvas`, `routing/projection` | theirs has no row that stacks or wraps when narrow, no first-that-fits, and lets what does not fit hang out | their rows and grids do the same without being asked |
| What is left of a column, shared over and under a box | `slab/rest`, with `View.middles_rest` in `marks` | `slab/layout` | theirs has `justify` for all of a box's children; an empty state with a button under it needs the middle from one child on, in a column it does not declare | a child can say where the rest of its column stands |
| Fonts and how text is set | `slab/font`, `text/letters`, `text/inter`, `text/settle` | `host/text`, `gpu/`, `slab/layout`, `view`, `inspect/tape`, `text/measure_cache` | their weights are 8 bits, they have no last line rule, and tests measure text without a host differently | their `Font` carries our weights and they keep short last words together |
| Text and icons that move | `text_motion`, `text_reveal`, `symbol_motion` | `gpu/encode`, `host/text`, `motion/book`, `slab/`, `step` | theirs sets the new words at once | their runs carry a fade, a count and a place per letter |
| Drawing of your own | `painted`, `painter_note`, `path`, `canvas_ctx`, `pictures`, `kinds` | `step`, `view`, `routing/projection`, `motion/book` | their `canvas` runs inside `draw` and fills triangles and quads. Ours paints a box after layout, fills any outline and shows pictures by name | a painter can be called after layout, and `View.image` takes a name |
| A box for the graphics chip | `door`, `door_engine`, `door.wgsl`, `gpu/ring` | `gpu/encode`, `gpu/abi`, `slab/`, `step`, `a11y`, `view`, `host/abi`, `routing/projection` | theirs gives a package no shaders of its own | they have such a door |
| Screen reader extras | `a11y_told`, `a11y_speak`, `a11y_take`, `a11y_order`, `a11y_role`, `view_told`, `spoken`, `named`, `watch` | `a11y`, `view`, `gpu/encode`, `slab/`, `step` | theirs has no reading order, no news that is told once, no actions by name, the cursor does not move into what comes up, and what a clip hides is gone from the tree unless it is a list | their `describe` family covers these |
| Hot reload | `ios/session`, `ios/BloodReload`, `ios/BloodState`, `told` | `a11y`, `motion/book`, `view`, `gpu/`, `host/text` | theirs keeps state through their `run`; ours keeps it when the library is swapped under a running app, and shows a changed word before the build | their hot reload works for a library in an app |
| Languages and places | `words`, `translate`, `locale`, `plurals` | `step`, `slab/layout`, `view`, `app`, `motion/book` | theirs has none of it | they have it |
| What a platform brings | `drop`, `native_view`, `address_bar`, `post`, `work` | `step`, `view`, `a11y`, `routing/` | theirs has windows, not phones and browsers: no drops from other apps, native views, address bar, or a count of a frame's work | they have it |
| Hosts | `ios/`, `android/`, `web/`, `mac/`'s additions, `host/stand_ins.c`, `ios/surface`, `ios/picture`, `ios/audit`, `ios/faults`, `ios/testing` | `mac/metal_mac.m`, `mac/shaders_msl.h`, `android/host/vulkan_memory.h` | theirs are for Mac, Linux and Windows windows | they have an iPhone, Android and web host |

## What a screen reader costs on iPhone and Mac

Blood builds its tree at every change. The host (`pkg/ui/ext/ios/BloodElement.inc`) makes the system's elements of it, and
sends its notices, only from the first time something asks the view for them, so no reader has to be recognized and
nothing has to be switched on for Voice Control, Full Keyboard Access or a UI test. After that first question it goes on
for as long as the app runs. The keyboard is held by an empty view inside the surface (`BloodEar`): UIKit tells
accessibility who has the keyboard, and of a view of elements it asks for the first, which on a Mac was such a question
at every start.

Main-thread time per frame on elements and notices, the Gallery with no reader, 27 December 2026, measured with timing
put into a build that was thrown away. The iPhone is a simulator, where something still listened to the notices during
the Table and the sheet. Blood's own tree is not in these numbers.

| | Mac, before | Mac, after | iPhone, before | iPhone, after |
|---|---|---|---|---|
| Scrolling 100,000 rows | 0.24–0.26 ms | 0.007 ms | 0.07–0.12 ms | under 0.008 ms |
| Scrolling the Table | 0.28–0.33 ms | 0.009 ms | 0.23–0.24 ms | 0.006 ms |
| A sheet that moves (on a Mac: opens and goes) | 0.10–0.11 ms | 0.006 ms | 0.19 ms | 0.004 ms |
