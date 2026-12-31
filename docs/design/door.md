# The door: a box that a package paints on the graphics chip

A package that wants sprites, a relief, a shader behind a header or a chart with a million points writes shaders and
says what to draw. Vein lays the box out and treats it like any other; the painters run the shaders. Vein knows nothing
of what is drawn.

Doors are painted by the web, Metal (iPhone and Mac) and Android's OpenGL. Android's Vulkan paints none: a window
there that meets its first door goes on with OpenGL, from then until it closes.

## Where it has been seen

The pixel test below, on 26 and 27 December 2026:

- **Web:** all rows, in Chromium, and once on a screen of three pixels a point, where a door is drawn coarser.
- **Mac:** all rows, in the app, on Apple Silicon. Its window had one pixel a point, so no door was coarser in it.
- **iPhone:** all rows, on a simulator, not on a phone.
- **Android:** on Google's emulators, not on a phone: with Android 11 the ten oldest rows, with Android 15 all of them.
  The test's picture there is smaller than the screen, so the smooth row was looked at in pictures of the screen itself,
  also after the app had gone away and back and been turned. The emulator with Android 15 writes nothing
  into a layer with `glCopyTexSubImage3D` and says no error, so the painter cuts a picture into layers by way of a pixel
  buffer. No emulator keeps samples in tiles: the way a phone takes for smooth edges has been run with the same painter
  over ANGLE on a Mac.

The test phone runs no shader: a test reads what a window would be given, and passes while nothing is painted. A door's
`fn frame` runs there as it would on a device, also for a slow one (`moving` under 50) while the test lets time pass. After
changing a painter or `vein shaders`, run `sh scripts/test/door-test.sh web mac sim android`, or those of them you have.
It opens a small app on each, whose left half a door paints and whose right half plain boxes paint, and compares the two
by their pixels: records, a shape, the shader's numbers, pictures under any alpha and in layers, what `fn frame` writes,
round corners, fading, turning, what lies over what, depth, see-through draws, culling, smooth edges and a picture in layers under depth.
Its last row makes the app's frames slow, so that a door with `coarser` is drawn coarser. With the web named it also
runs `scripts/test/door/web.mjs`, which hands the web painter frames of its own: the very first frame of a door with depth
whose picture is in layers, and coarser doors at three pixels a point. `OUT=FOLDER` keeps the pictures.

## The calls

```blood
let draw = ui.Draw { shader: gallery.header_shader(), numbers: [0.11, 0.21, 0.55, 1.0, 0.17, 0.55, 0.62, 1.0] }
let _ = v.door("colours", ui.Box.fill(), ui.Door { draws: [move draw], moving: 30u32 })
```

- `ui.Shader` is a program for one record drawn many times, in every painter's language. `vein shaders` writes it from a
  shader in Blood; see below.
- `ui.Draw` is one thing a shader draws: once for each record of `records` (none: once), with `corners` vertices or
  with a shape (`vertices`, `indices`), the pictures `textures` and the shader's own `numbers`. A texture's bytes arrive as
  they are in the file, not multiplied by their alpha, so alpha may hold something else than opacity (at most 4096
  pixels a side, 8 bits a channel, sRGB).
- `ui.Kept.of(bytes)` are bytes the screen keeps: hashed when made, sent once, and again when the screen has lost them.
  What no door of the draw names any more is forgotten. A package that holds on to them in the app's state, such as
  the pieces of a large surface, declares them as `v.held(kept)`: that copies the bytes only while the screen lacks
  them, so a `draw` that changes nothing in them costs their names.
- `ui.Kept.asset("hull.vertices")` is a file of the app's `assets/` folder in the same places: see below.
- `ui.Door` is the draws and how the box behaves: a `camera` (`View.zoom_by_fingers`) with the size of its world, how
  many frames a second it is `moving`, whether `draw` is to `follow` what is in view, whether it `taps`. A tap comes
  with `mods`, the keys held.
- `View.door(key, box, door)` answers what is in view (with `follow`; of ground that is turned, the box round all that
  shows, and `turn`) and the point of the world that was tapped.

What a shader is given, and how it declares a record, a shape, its own values and its pictures, is under
[Shaders written once](#shaders-written-once).

## A shape from a file

A model of some size does not belong in the code. Put its bytes in `assets/` and name them:

```blood
let hull = ui.Draw { shader: hull_shader(), vertices: ui.Kept.asset("hull.vertices"), indices: ui.Kept.asset("hull.indices") }
```

The file is the buffer, with nothing before, between or after: a shape is one corner after another, `shader.shape` bytes
each, every field where the `shape_field` lines of the shader's code put it; records likewise, `shader.record` bytes
each; indices are three `u16` a triangle. All numbers are little-endian. So 65,536 corners is the most a draw with
indices can reach, and a larger model is several draws. To write one, for corners of a `vec3f` place and a `unorm8x4`
colour:

```js
// node make-hull.mjs
import { writeFileSync } from 'node:fs'

const corners = [[0, 0, 0, 0xff0000ff], [1, 0, 0, 0xff00ff00], [0, 1, 0, 0xffff0000]]
const bytes = new DataView(new ArrayBuffer(corners.length * 16))
corners.forEach(([x, y, z, colour], i) => {
    [x, y, z].forEach((n, k) => bytes.setFloat32(i * 16 + k * 4, n, true))
    bytes.setUint32(i * 16 + 12, colour, true)
})
writeFileSync('assets/hull.vertices', bytes)
writeFileSync('assets/hull.indices', new Uint16Array([0, 1, 2]))
```

- The app never has the bytes: they go from the file to the graphics chip, and how many corners and instances there are
  is counted from the file's size. So `Kept.len` is 0 for a file, and the records of a `written` draw cannot be one.
- On iPhone, Mac and Android the file is read in the frame that first names it, so that no frame shows the door without
  it. On the web it is fetched: for that moment the box shows everything else of the door, then paints again. The app is
  not told.
- A name with no file in `assets/` fails `vein test` of the app. A file that does not fit (not a whole number of corners
  or records, an odd number of index bytes, an index past the last corner) is not drawn, and the log says why once.
- `vein dev` takes a file you save like a picture you save: it builds the app again. On a Mac a file called `.vertices`,
  `.indices`, `.v` or `.i` is read anew by the running app instead, a second after the last one was written, and its state stays. One that is deleted takes a build. What
  your code made of the old file, such as its height, is your code's to make again.

## Three dimensions

```blood
let ship = ui.Draw { shader: hull_shader(), vertices: ui.Kept.of(corners), indices: ui.Kept.of(triangles), records: ui.Kept.of(places), cull_back: true }
let _ = v.door("harbour", ui.Box.fill(), ui.Door { draws: [move ship], depth: true })
```

- A door with `depth` has a depth buffer of its own. All its draws share it. It is clear when the door begins, so no
  other door and nothing of the page is in it. It holds 24 bits on the web and Android, and a 32-bit float on iPhone and
  Mac, whose chips have no 24-bit depth.
- The shader's own `@bgpu.builtin(position)` is used as it is: `z / w` is 0 at the nearest and 1 at the farthest, as Metal
  has it, and what lies outside is not drawn. A pixel is painted where it is no farther than what is there.
  `bgpu.door_place` gives 0: `bgpu.with_z(bgpu.door_place(door, p), depth)`. For perspective, give the four numbers
  yourself: `bgpu.v4(x * w, y * w, z * w, w)` of its `x` and `y`.
- A pixel that `fs` leaves with `bgpu.cut()` writes no depth: that is how a cut-out is made.
- A see-through pixel writes depth like any other. Draw what is solid first, then what is see-through from the farthest
  to the nearest. Or give that draw `sheer: true`: what is nearer still hides it, and it writes no depth, so it hides
  nothing and need not be in order: a shadow, smoke, a ring on the floor under a thing.
- A draw blends into what is there. `blend: false` puts what `fs` gives in its place, alpha and all. It pays only for a
  draw that is solid everywhere, covers something, and whose `fs` never discards: a phone's chip then does not paint what
  such a draw hides. Without `depth` it says nothing.
- `ui.Draw.cull_back` leaves out triangles seen from behind. A triangle's front is where its corners go round
  anticlockwise in clip space with y up, as WebGPU has it by default, which is also how it looks on screen; every painter
  takes the same. It works with and without `depth`.
- `smooth: true` beside `depth` smooths edges: of the finished picture, as it is laid into the frame, wherever neighbours
  differ (FXAA). So what `fs` `discard`s gets a soft edge as well, and it costs a few looks at the picture for each
  pixel. Four samples a pixel, as it was until 0.5.23, cost a full world a third of its frame on the web and an eighth on
  an iPhone's painter; Android still takes them. Without `smooth`, and without
  `depth`, no edge is smoothed: a shader that wants a soft one makes it, as `door_cover` does for round corners.
- The box is like any other: ordered, clipped, faded, turned and covered. A faded door fades each pixel as it paints it,
  as without depth.

The GLSL that `vein shaders` writes puts `z` into OpenGL's range, -1 to 1. Shaders written by an older one must be
written again before their door gets `depth`.

A door without `depth` is painted straight into the window: no attachment is made and no pass is added, unless it is
drawn coarser (below). With it, the painter first draws
the door into a layer as large as the screen, with a depth buffer of that size, and then lays the layer where the door
stands. Doors with depth that do not meet, and are alike in `smooth`, share a layer. All of it is let go with the first
frame that shows no door with depth. The layer is as large as the screen however small the door is, so that
`@builtin(position)` in `fs` says the same with depth and without.

What a pixel of the screen is held for, in bytes, with one layer:

| Painter | `depth` | `depth` and `smooth` |
| --- | --- | --- |
| Web | 8 | 36 |
| iPhone and Mac | 4 (the depth is kept in the chip's tiles) | 4 (so are the samples) |
| Android, a phone | 8 | 4, where the chip keeps samples in its tiles |
| Android, the emulator | 8 | 36 |

What a frame costs, measured on an Apple M4 Pro with one door over a window of 2880 by 1800 pixels:

- **Web** (Chromium with no window, ANGLE on Metal): a door with `depth` costs 0.55 ms more than one without.

And of a world of 80 draws on a screen of 390 by 844 points, two pixels to a point, drawn back to back so that the chip
keeps its clock up: `smooth` adds less than can be measured, on the web and with the iPhone's painter. Four samples a
pixel added 2.6 ms to 4.7 on the web, and 0.2 to 1.5 with the iPhone's painter.

## Shadows

A draw with `casts` is not seen. Ahead of the others, all of a door's go into its cast picture, which is `casts` pixels a side
and holds one thing: how near the nearest is. The door's other draws read it. Seen from the light, a place lies in shadow
where something is nearer than it.

```blood
let box = light_box(sun, camera)
let shades = ui.Draw { shader: hull_cast_shader(), vertices: hull.copied(), records: ships.copied(), numbers: box.clone(), casts: 1024u32 }
let seen = ui.Draw { shader: hull_shader(), vertices: hull, records: ships, numbers: box }
let _ = v.door("harbour", ui.Box.fill(), ui.Door { draws: [move shades, move seen], depth: true })
```

- The `vs` of a draw that casts puts its corners where the light sees them: -1 to 1 across the picture, with y up, and 0 to 1
  from near to far. Its `fs` paints nothing, and may `bgpu.cut()` what is not there of a leaf. Nothing is left out from behind,
  whatever `cull_back` says.
- Those who read it take `@bgpu.group(0) @bgpu.binding(11) cast: bgpu.DepthTex2D` and `@bgpu.group(0) @bgpu.binding(12)
  nearest: bgpu.DepthSampler`, in `vs` or `fs`. `bgpu.sample_depth_compare_level(cast, nearest, uv, near, 0.0)` is 1 where nothing is
  nearer than `near`, 0 where something is, and between the two along an edge. `uv` is `xy * 0.5 + 0.5` of what the casting shader
  gave, with every painter. Such a shader has seven pictures of its own at most, not eight.
- In a door in which nothing casts, everything is lit: one shader serves both.
- What casts is given no camera (`door` holds the picture's side and nothing else): where the light looks from is in its `numbers`. So the
  picture is painted again only when a draw that casts has other records, numbers or shapes, and a world that is dragged
  pays for its shadows once. Move the box in whole pixels of the picture, or the shadows' edges crawl.
- It holds 16 bits a pixel, two bytes: 1024 a side are 2 MB. What is painted into it is put a little farther than it is, more on a slope, so that
  what faces the light does not lie in its own shadow. A small step along the normal in the shader that reads does the rest.

## Ground seen at a tilt

A floor plan with walls that stand up, a map with a relief: `View.zoom_by_fingers` with a `tilt` is ground `wide` by
`high`, seen at so many degrees from straight down (to 75). One finger drags it, two pinch it and turn it all the way
round, and `View.pin` holds a box over a place of it.

```blood
v.stack("plan", ui.Box.fill()) { mut v =>
    let camera = v.zoom_by_fingers(4.0, true, 0.5, 800.0, 600.0, .None, .Box, true, .Some(50.0))
    let draw = ui.Draw { shader: app.wall_shader(), corners: 6u32, records: ui.Kept.of(s.walls.view_of()) }
    let answer = v.door("walls", ui.Box.fill(), ui.Door { draws: [move draw], camera: .Some(camera), wide: 800.0, high: 600.0, depth: true, taps: true })
    if answer.tap is .Some(t) { v.answer(.Tapped(t.x, t.y)) }
    v.stack("names", ui.Box.fill()) { mut v =>
        for i in 0..s.rooms.len() {
            v.col_ix(i, ui.Box { w: .Fixed(96.0), h: .Fixed(20.0) }) { mut v =>
                v.pin(camera, s.rooms[i].x, s.rooms[i].y, 40.0, 0.5, 1.0)
                vein.span(mut v, e, "name", s.rooms[i].name, .Caption, .Primary)
            }
        }
    }
}
```

The shader gives `bgpu.door_on_screen` a place as `x` and `y` on the ground and `z` up from it:

```blood
/// A wall 40 high, from one place of the ground to another: two triangles.
namespace plan.shader.wall

@derive(Copy)
pub struct Wall {
    @bgpu.location(0) pub a: simd<f32, 2>
    @bgpu.location(1) pub b: simd<f32, 2>
}

@derive(Copy)
pub struct Varying {
    @bgpu.builtin(position) pub position: simd<f32, 4> = bgpu.v4s(0.0)
    @bgpu.location(0) pub at: simd<f32, 2> = bgpu.v2s(0.0)
}

/// @vertex
pub fn vs(w: Wall, @bgpu.builtin(vertex_index) i: u32, @bgpu.group(0) @bgpu.binding(0) door: bgpu.Door) -> Varying {
    let along = bgpu.select_f32(0.0, 1.0, i == 1 || i == 4 || i == 5)
    let high = bgpu.select_f32(0.0, 40.0, i == 2 || i == 3 || i == 5)
    let p = bgpu.mix2(w.a, w.b, along)
    // How near the eye it is, for `depth`: down the screen along the ground, and up from it.
    let down = bgpu.zw(door.orbit)
    let lean = bgpu.length2(down)
    let toward = bgpu.dot2(down, p - bgpu.v2(400.0, 300.0)) / lean
    let near = toward * (1.0 - lean * lean).max(0.0).sqrt() + high * lean
    let out = Varying {}
    out.at = bgpu.door_on_screen(door, bgpu.v3p(p, high))
    out.position = bgpu.with_z(bgpu.door_place(door, out.at), (0.5 - near / 2000.0).clamp(0.0, 1.0))
    out
}

/// @fragment
pub fn fs(v: Varying, @bgpu.group(0) @bgpu.binding(0) door: bgpu.Door) -> simd<f32, 4> {
    bgpu.v4(0.3, 0.3, 0.3, 1.0) * bgpu.door_cover(door, v.at)
}
```

- `x` and `y` stay the ground's own: a tap, `Zoom.point` and `View.pin` say the same place however it is turned.
- The eye looks from one way only and there is no perspective: what is farther is not smaller, and no place is ever
  behind the eye.
- Without a `tilt` `z` counts for nothing, so one shader serves a plan seen from above and from the side.
- What has to know how the ground is turned, such as light from one side, reads `door.orbit`: `orbit.xy` makes a way
  along the ground the way to the right on screen, `orbit.zw` the way down it.
- A pinned box is placed as the screen is painted, without `draw`. It is cut where the zoomed box ends. It does not hide
  behind what a door draws: it lies over the door, like any box after it.

## Frames that are the door's alone

Where nothing on the screen changes but what a door shows, the frame is not made anew. The door gets its clock and what
`fn frame` wrote, and the last frame is shown again (`pkg/ui/ext/mac/again.inc`, `repeat` in `pkg/ui/ext/web/render.js`).
What lies over the last door is painted once, into a picture as large as the screen (4 bytes a pixel), and laid over it in
one go. Where a softening box or a hole lies over the door, which change what is under them, all is painted as before.
Android paints all of it each time.

## Drawn coarser

```blood
let _ = v.door("world", ui.Box.fill(), ui.Door { draws: [move draw], moving: 60u32, coarser: true })
```

A chip cannot always run an `fs` for every pixel of a dense screen in time, and a phone that gets hot runs it slower
still. `coarser: true` says that this door may then give something up, and have it back later. It is off by default. What
and when, the engine finds from the times of its frames (`pkg/ui/ext/door_pace.blood`), and a device that keeps up is
shown all that was asked for. What is given up, each on top of those before:

1. `smooth`: its edges are no longer smoothed.
2. Pixels: at most 2 to a point, then 1.5, 1.25 and 1, stretched over the box. Never below `least_dots`, 1.5 unless you
   say else.
3. Frames: what moves at 50 a second or more asks for 30.

A step that would change nothing is passed over: a screen of one pixel a point has only `smooth` and the frames to give.
Everything else on the screen, what lies over the door included, stays as sharp and as quick as it was.

- Only frames that follow one that asked for them are timed: a door that stands still is never made coarser.
- The frames are judged every 45 of them, or every two seconds. They are slow when one in eight or more came 21 ms or more
  after the one before (40 ms at 30 a second, or where the person saves power).
- On an iPhone, a Mac and in a browser that tells it (Chromium), the chip's own time for a frame is known, and decides:
  frames that come late while it takes under 11 ms are not the doors' doing, and nothing is given up for them. Else the
  step that brings it to 12.5 ms is gone to at once, and one is taken back after 2 s when it would still fit. What follows
  is for where it is not known.
- Slow: one step down. Where three steps made no frame a tenth quicker, it was not the doors, but work in `draw` or
  `fn frame`, say: all three are taken back, and nothing is tried for 30 s, then 60, up to four minutes.
- Quick for 10 s: one step back. If that one has to be given up again within a minute, the next wait is twice as long, up
  to 160 s, so that it does not go to and fro.
- While the system says that the device is hot (iOS from "serious", Android from "severe"), nothing is taken back. A
  browser says nothing of this, and there the times of the frames are all there is.
- A window that changes its size starts afresh, and so does the next time such a door is shown after none was.
- A door that was drawn coarser stays so when it comes to rest.
- `dots: 2.0` has it painted with at most two pixels to a point from the first frame on, `coarser` or not, and `coarser`
  goes on from there. It may ask for less than `least_dots`: clouds do with one.
- In the shader `door.scale` is the pixels in a point that are being painted, and `@builtin(position)` counts in them.

A coarser door is painted into a layer, as one with depth is, and laid into its place with linear sampling. The layer
costs 4 bytes a pixel of its own and is held only while a door is coarser or has depth. In the apps it is as large as the
screen; in a browser as large as the finest layer has been since the canvas changed its size, so that a step makes no new
buffers. What the stretching costs in time, and what a slow door wins by it, is in
[bench/results.md](../../bench/results.md): on a graphics chip about half the time at 0.67 of the pixels across, on a
browser that draws in software much less. No phone has been measured.

## Standing still while something else moves

On the web, iPhone and Mac a layer of doors (those with `depth`, or `coarser`) keeps the picture it was painted with, and is not painted
again while the frame says the same of its doors, their words, records and numbers, and no shader, bytes or picture has
come since. One painted while a draw still waited for its shader, a file or a picture is painted again.

- `holds: true` makes that so for a door whose shader reads `door.time`: while something scrolls, anywhere on the
  screen, and for 160 ms after, the door's clock stands still. A list over a moving world then costs what the list costs.
  The clock then goes on from the moment it is, so what moves by it takes a small step: say it of what drifts, not of
  what must keep time.
- A camera that moves is no scrolling: a hand that moves or zooms the world of the door sees it go on.
- `clock: .Some(secs)` gives a door a clock of your own instead, said anew in each draw: a world that is stopped, slowed or wound back,
  with all that its shaders do by `door.time`. `Frame.time` stays the engine's.
- `fn frame` is run all the same, and its `time` stands too only when every door with `written` records says `holds`.
  Records written the same as before are not sent again, on any painter.
- Doors that hold and ask for fewer than 50 frames a second (`moving`) have a clock that goes on only that often. A sheet
  that comes up, or a list, over such a world moves at the pace of the screen and paints the world 20 times a second:
  a game that opens a menu asks for less while it is open.
- A frame in which every layer kept its picture says nothing of the chip's time to what decides how fine doors are drawn.
- The painter of Android holds the clock and paints all the same.

## Like any box

Ordered by its place in the tree, among pictures. Clipped, faded, turned and covered like them: what lies on top takes
the finger. A tap goes to the frontmost door under a camera that takes taps. One limit: a rounded corner of something
that stands outside a turned subtree cuts a door square.

## Moving without `draw`

- **The camera** is numbers the engine animates; it reads them each frame.
- **Time** is in the shader. A door that moves by it says how many frames a second it wants and gets none while it is
  out of view. Where motion is reduced or power saved, time stands still.
- **What goes on evenly** and slowly is in the draw: `drift` says how much each of the first `numbers` changes a second,
  and every frame has them as far on as the draw is ago, for six seconds at most. The next draw says the numbers anew:
  the light of a sun that sinks then has no steps.
- **What only the app knows** (what physics throws about, walkers): `fn frame(mut s: Self, mut f: ui.Frame)` of
  `ui.App`. It does nothing unless written, and most apps never need it. It runs before each frame that shows a door
  with a `written` draw, not while there is none on screen. `f.named(key)` gives the doors, `f.write(door, draw,
  records)` shows those records instead of the declared ones, `f.rest(door)` asks for no more frames. A door with a
  `written` draw in an app without `frame` is a mistake a test reports, so nobody searches for why nothing moves.
- **What a draw made up as it went** and `frame` has to know, such as who walks where: the door's `note`. It is needed
  only where the app's state does not hold it. A package finds its own doors by their notes (`f.len()`, `f.note(i)`).

Vein has kept bytes, records, `frame` and `write`, and no walk, order or view culling of records: those are one
package's way of using `frame`.

The painters get one new host call, `door` (`pkg/ui/host/abi.blood`): a shader, kept bytes (or that they are
forgotten), and where the frame's doors stand. It answers how often the screen has lost everything.

## Shaders written once

In Blood, with the words of [bgpu](https://github.com/jersco/bgpu), a package of the same people. An app or package with
shaders depends on it:

```blood
deps: ["ui", { name: "bgpu", source: .Git { url: "https://github.com/jersco/bgpu.git", rev: "…" } }]
```

A folder called `shader` holds them. Each file there with a `/// @vertex` and a `/// @fragment` is a shader, and
`vein shaders [FOLDER]` turns it into a function `NAME_shader() -> ui.Shader` in the `shaders.gen.blood` beside that folder,
with GLSL ES 3.00 (web and Android) and Metal in it. Commit that file: only whoever changes a shader needs the
compiler, which is part of `vein`. The function's namespace is the one the `.blood` files beside the folder say, else
`--namespace NAME`. A mistake names the file, the line and what is wrong. As it is Blood like any other, `vein check` reads
it too, and a test can call what is in it.

What `vs` and `fs` take, each by an attribute:

| Argument | What it is |
| --- | --- |
| `@bgpu.group(0) @bgpu.binding(0) door: bgpu.Door` | the screen and the box, below |
| `binding(1) edge: bgpu.Sampler`, `binding(2) round: bgpu.Sampler` | for pictures: one that is cut at its edges, one that repeats |
| `binding(3) numbers: YOURS` | your own struct of values, `ui.Draw.numbers` |
| `binding(4)` and on, `bgpu.Tex2D` or `bgpu.Tex2DArray` | the pictures, in the order of `ui.Draw.textures` |
| `@bgpu.builtin(vertex_index) i: u32` | in `vs`: which corner |
| a struct of fields with `@bgpu.location(n)` | in `vs`: one record; the one called `shape` is a vertex of the shape |

`bgpu.Door` has:

| Field | What it is |
| --- | --- |
| `view`, `scale` | the screen in points, and the pixels in a point |
| `time` | seconds, within the hour; 0 where motion is reduced or power saved |
| `origin`, `zoom` | where the world's 0, 0 is on screen, and points of the screen to one of the world |
| `box_rect`, `opacity` | `x`, `y`, `w`, `h` of the box in points |
| `clip`, `radii` | what cuts it (a width under 0 cuts nothing), and its corners from the top left round to the bottom left |
| `turn`, `orbit` | how the box is turned; how ground is turned and tilted |

`bgpu.door_on_screen(door, place)` is where a place of the world (`x` and `y` on the ground, `z` up from it) is on screen,
`bgpu.door_place(door, point)` where a point of the screen goes for `@bgpu.builtin(position)`, and
`bgpu.door_cover(door, point)` how much of the pixel there shows. A colour leaves `fs` multiplied by its own alpha, and by
that cover.

The bytes of a record and of a vertex are packed as the fields stand, so write the fields in the order your bytes come
and number them upward. A field is `f32`, `u32` or `i32`, or a `simd` of them; `@bgpu.packed(unorm8)` before it says that it comes
smaller: `uint8`, `sint8`, `uint16`, `sint16`, `unorm8`, `snorm8`, `unorm16`, `snorm16`, `float16`. `vein shaders` refuses fields numbered in
another order, two structs with neither called `shape`, and an `@bgpu.location` argument of `vs` outside a struct: each would
compile and draw the wrong thing.

The other files of the folder are pieces that shaders share, named in full: `leaf.shader.half(x)` for one in the `shader`
folder of the package `leaf`, which this folder's package depends on. A shader has a namespace of its own under the folder's,
`leaf.shader.wall`, so two of them may each have a `helper`.

`shaders.gen.blood` keeps a sum of each file it was made from, the pieces too. When one of them is not as it was, for
example after `vein update` brought a package's new piece, `vein check` and `vein build` say `shaders are older than
leaf/shader/light.blood: run vein shaders`, and `vein dev` makes them anew by itself.

`vein dev` does the same when one is saved, a piece for each shader that uses it. The line of a save says how long the
translation took; with a mistake in it, the app shows that and keeps the shaders it had.

A package brings its shaders as Blood strings, not as files in `plugin.json`: nothing changes in the builds, there is
no asset to load, and `vein dev` swaps them like any other code. The price is that a painter compiles them as it first
meets them (a browser that can say when it is done is not waited for: what a shader draws is left out until then), and
that every binary carries the strings of the other painters (a few KB a shader).

## What it costs an app without a door

No host call and no work per frame beyond a look at an empty list. The web painter's part is a file of its own
(`web/door.js`), loaded only by a page that has a door.
