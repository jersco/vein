# Using Blood's `ui` as it is

For the owner. What it would take to depend on their `ui` as a package, with no copy of ours, and what would then move
out of it. Nothing here has been offered to Blood's makers, and whether anything is, is your choice. None of the shapes
below has been tried. Read against Blood 0.0.24.

## Where we stand

Our additions are 44,200 lines in `pkg/ui/ext/` (22,400 of them the Android, iPhone, web and Mac hosts) and 2,367 lines
inside 51 of their files. [engine-layer.md](engine-layer.md) lists both.

Their types keep their fields private. So a package of ours can do only what their public functions allow, and each
line of ours inside their files marks a place where there is no such function yet.

## The hooks

In the order of what they unlock. "Moves out" names what could then live in a package of ours.

### 1. Our own data on a node

The one most of the others need. Today our additions are fields of their `Decl`, `Shown`, `View`, `Scene` and spring
book, and each has to be carried by hand through memo, probes, retained frames and exits.

A shape that costs an app without it nothing: a second type parameter, `Scene<Msg, X: ui.Extra = ui.NoExtra>`, where
`X` holds columns of its own by node, and the engine calls `X.clear()`, `X.copy(from, to)` and `X.commit()` where it
does the same for its own.

Moves out: most of our lines in `slab/slab` (135), `view` (212), `slab/memo`, `slab/memo_layout`, `slab/rev` and
`motion/book` (68), and part of `step` (234).

### 2. Events they do not know, and calls of our own

`ui.Input.Other { kind: u32, id: ui.Id, bytes: [u8] }` handed to `X.input(mut w, kind, bytes, mut cmds)`; `Cmds` that
takes a call a host drains; `X.frame(mut w, now_ns)` before a frame and `X.wake_ns()` for when it next wants one.

Moves out: what hosts of a phone or a browser send and ask (`post`, `native_view`, `address_bar`, `drop`, timers at a
time of day, `words`, `locale`, forms), the added parts of their `App` trait (`frame`, `reply`, `system_event`), `app`
(28) and much of `step`.

### 3. Keys and focus

A say before theirs: `X.key(mut w, key, mods) -> Handled` and `X.next_focus(w, back) -> Option<ui.Id>`, with one more
key for the system's way back.

Moves out: `arrows`, `tabbing`, `held_keys`, `actions`, `follows`, and the key lines in `step`.

### 4. A transform and an opacity on a subtree

`View.transform(ui.Affine)` and `View.fade(f32)`, used by paint, clips, hit tests and screen reader boxes alike.
This is a feature they may want for themselves more than a hook.

Moves out: `zoom`, `turn`, `pose`, `slab/posed`, `routing/turned`, `gpu/turned`, and our lines in `routing/projection`
(58), `routing/routes` (42), `window/surface` (27), `authority/` and most of `gpu/encode` (117).

### 5. Paint from outside

The shape we have is the one to offer: a box names a painter (`View.painted`), and after layout the app is called with
it, `App.paint(g, painted) -> bool`.

Moves out: `painted`, `painter_note`, `path`, `canvas_ctx`, and the painter's way through `step`, `view` and `canvas`.

### 6. Numbers that move without `draw`

Their `View.spring` gives `draw` a number. Offer on top of it: aim, hold and let go of a spring from a package, and a
box whose place, size, fade or color follows one in the engine.

Moves out, with hooks 1 and 2: `follow`, `drift`, `moving`, `slab/follow`, `slab/ticking`, `gesture`, `drag`, `lift`.

### 7. Text

A weight wider than 8 bits in `Font`, and a few fields on a text run (fade, how many letters show, space between
letters and lines) that a painter may set.

Moves out: `text/`, `slab/font`, `text_motion`, `text_reveal`, and our lines in `host/text`, `text/measure_cache` and
`gpu/paint_text`.

### 8. Layout

The hardest to make a hook of, since it is inside how their rows and grids are measured (`slab/layout`, 104). It is
better offered as features, one at a time: a row that wraps or stacks when narrow, the first of several that fits,
text that shrinks, what is left of a column.

Moves out: `slab/fit`, `row`, `squeeze`, `shrink`, `spread`, `grid`, `rest`.

### 9. A host of our own

Our iPhone, Android and web hosts would be the C sources of a package of ours, which works only if what a host and
`ui` tell each other (`ui_host_abi`: the inputs, roles and flags) is a public agreement that they version.

## What they already have

- **A box opened by one call and closed by a later one** (`View.open_row`, `View.end`) is public. Ours would still ask
  for two small functions: whether a probe wants the box's body, and keeping a message until later.
- **Screen readers:** beside headings and switches, 0.0.24 added radio buttons, pictures, ranges, live regions, reading
  order and focus. What is left of `a11y_*` is small: actions by name, and news told once. Our hosts have yet to act
  on their new calls, which is work of ours and needs nothing from them.

## What would stay a problem

- **We draw differently on purpose:** blending in Oklab with dithering, squircle corners, softer shadows. It is in the
  shaders of each host. With hooks 9 and 7 our phone and web hosts keep it; on the Mac we would use their host and
  lose it, or ask for a setting.
- **What we took out comes back** as weight in every build, unless their package can leave it out: glass, frost,
  handoff and the rest.
- **One rule differs:** `on_click` and `describe` after a box's block act on the node declared last in ours. 68 call
  sites would have to change first ([building-on-blood.md](building-on-blood.md)).

## If only a few were offered

1 and 2 open the way for most of the rest. 4 and the features of 8 are things their own apps would use. 5 is already
in the shape we would offer. Until then the line is held as it is: additions in `ext/`, and their files a call or two
from them.
