# `ui`: the engine

An app says what is on the screen; the engine works out where everything is, how it gets there, and what a touch means.
It knows no component and no color of ours: those are in [`pkg/vein`](../vein). It grew out of Blood's own `ui` package.

A frame goes through four phases:

1. **Build.** `App.draw` calls `View` functions, and each writes a box, a text or a container into the frame.
2. **Layout.** Sizes from the inside out, then places from the outside in, one axis after the other.
3. **Commit.** What moved gets a spring from where it is to where it belongs. Nothing starts over from rest.
4. **Paint.** The springs are read at the time the frame is shown, and the result is a few flat arrays for the GPU.

When only springs move, phase 4 alone runs.

## Whose is what

Everything **outside `ext/`** is a file Blood's `ui` has, at the same place, some of them with changes of ours in them.
Everything **inside `ext/`** is ours alone, in folders of the same names. So a new release of Blood is merged outside
`ext/`, and nowhere else. A file of ours goes in `ext/`; what has to change in one of theirs is a call of a line or two
into a file there. [`docs/design/engine-layer.md`](../../docs/design/engine-layer.md) lists what we added, where each
part hooks into theirs, and what would make it unnecessary. [`BASE`](BASE) names the release we are merged with.

## Where things are

| | Blood's | ours, in `ext/` |
| --- | --- | --- |
| rectangles, colors, `Id`; what `App.on` can ask for | `ui.blood`, `app.blood` | |
| everything `draw` can say | `view.blood` | `view_told`, `said`, `room` |
| one frame from start to end, and one event | `step.blood` | `work` (what a frame did), `post`, `deadline` |
| the frame's arrays and the phases | `slab/`: `slab`, `layout`, `motion`, `memo` | `slab/`: `fit`, `row`, `squeeze`, `shrink`, `spread`, `grid`, `roots`, `posed` |
| what is under a finger, who owns a touch | `routing/`, `authority/` | `marks`, `share`, `routing/turned` |
| what a finger or a mouse means | | `touch/`, `gesture`, `tap`, `hover`, `drag`, `lift`, `frame` |
| what comes over the screen: order, leaving, focus, Escape | | `layer`, `layer_aside`, `menu_bar` |
| the keyboard | | `arrows`, `tabbing`, `held_keys`, `actions`, `follows`, `gpu/ring` |
| long lists: only the rows near the screen exist | `slab/fenwick` | `list`, `lazy`, `list_anchor`, `wall` |
| the springs | `motion/` | `follow`, `slide`, `drift`, `moving`, `zoom`, `turn`, `pose`, `slab/follow`, `motion/places` |
| editing text, and how wide it is | `field/`, `slab/field`, `text/` | `form`, `caret`, `styled`, `input`, `one_key` |
| how text is set and moves | | `text_motion`, `text_reveal`, `symbol_motion`, `slab/font`, `text/` |
| drawing of your own, shapes, pictures by name | `canvas.blood` | `painted`, `path`, `pictures`, `door`, `door_engine` |
| what a screen reader is told | `a11y.blood` | `a11y_told`, `a11y_speak`, `a11y_take`, `a11y_order`, `a11y_role`, `spoken`, `named`, `watch` |
| the arrays the hosts give the GPU | `gpu/`, `render_plan/` | `gpu/turned` |
| the frame's room to grow, the functions a host must have | `window/`, `host/` | |
| what a hot reload keeps | `handoff/` | `ios/session`, `told` (literals changed since the build) |
| what a platform brings | | `drop`, `native_view`, `address_bar`, `kinds`, `locale`, `plurals`, `words`, `translate` |

The hosts, each the part of an app its platform calls:

| | |
| --- | --- |
| `ext/ios/` | iPhone, iPad and Mac: `BloodViewController.m`. `surface.blood` is the engine's side, for every host |
| `mac/` | Blood's painter for Apple devices, with Metal, and its shaders; what we add to it is in `ext/mac/` |
| `ext/web/` | `host.js`, and the painter with WebGL 2 |
| `ext/android/` | `BloodView.kt`, and in `host/` the painters with Vulkan and OpenGL ES, their shaders made from the web's. Blood's swapchain is in `android/host/` |

`vein test` has no host: `ext/host/stand_ins.c` only lets it link.
