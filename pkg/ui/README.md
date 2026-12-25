# `ui`: the engine

An app says what is on the screen; the engine works out where everything is, how it gets there, and what a touch means.
It knows no component and no color of ours: those are in [`pkg/vein`](../vein). It grew out of Blood's own `ui` package.

A frame goes through four phases:

1. **Build.** `App.draw` calls `View` functions, and each writes a box, a text or a container into the frame.
2. **Layout.** Sizes from the inside out, then places from the outside in, one axis after the other.
3. **Commit.** What moved gets a spring from where it is to where it belongs. Nothing starts over from rest.
4. **Paint.** The springs are read at the time the frame is shown, and the result is a few flat arrays for the GPU.

When only springs move, phase 4 alone runs.

## Where things are

| | |
| --- | --- |
| `ui.blood`, `app.blood` | rectangles, colors, `Id`; what `App.on` can ask for (`Cmds`) |
| `view.blood` | everything `draw` can say |
| `step.blood` | one frame from start to end, and one event |
| `slab/` | the frame's arrays and the phases: `slab`, `layout`, `motion`, `memo` (parts drawn again only when they change) |
| `routing/`, `authority/` | what is under a finger, who owns a touch, and that a tap reaches what was on the screen when it began |
| `layer.blood` | what comes over the screen (`View.present`): order, leaving, focus, what a touch outside and Escape do |
| `touch/` | what a finger or a mouse means: tap or drag, hold, momentum. Every host sends it raw touches |
| `gesture.blood` | pans, holds and values that a component moves by itself |
| `list.blood`, `lazy.blood`, `slab/fenwick.blood` | long lists: only the rows near the screen exist |
| `motion/` | the springs |
| `field/`, `slab/field.blood`, `text/` | editing text, and how wide it is |
| `canvas.blood`, `path.blood`, `painted.blood`, `pictures.blood` | drawing of your own, shapes, pictures by name |
| `a11y.blood` | what a screen reader is told |
| `a11y_told.blood`, `view_told.blood` | what components mark for it, announcements and places |
| `gpu/`, `render_plan/` | the arrays the hosts give the GPU, and when a picture's memory is free again |
| `window/`, `host/` | the frame's room to grow, and the functions a host must have |
| `handoff/`, `ios/session.blood` | what a hot reload keeps |

The hosts, each the part of an app its platform calls:

| | |
| --- | --- |
| `ios/` | iPhone, iPad and Mac: `BloodViewController.m`. `surface.blood` is the engine's side, for every host |
| `mac/` | the painter for all Apple devices, with Metal, and its shaders |
| `web/` | `host.js`, and the painter with WebGL 2 |
| `android/` | `BloodView.kt`, and in `host/` the painters with Vulkan and OpenGL ES, their shaders made from the web's |

`vein test` has no host: `host/stand_ins.c` only lets it link.
