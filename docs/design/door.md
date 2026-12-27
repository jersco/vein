# The door: a box that a package paints on the graphics chip

A package that wants sprites, a relief, a shader behind a header or a chart with a million points writes shaders and
says what to draw. Vein lays the box out and treats it like any other; the painters run the shaders. Vein knows nothing
of what is drawn.

Doors are painted by the web, Metal (iPhone and Mac) and Android's OpenGL. Android's Vulkan paints none: a window
there that meets its first door goes on with OpenGL, from then until it closes.

## Where it has been seen

The pixel test below holds, all ten rows of it, on 26 December 2026:

- **Web:** in Chromium.
- **iPhone:** on a simulator, not on a phone.
- **Mac:** in the app, on Apple Silicon.
- **Android:** on Google's emulator with Android 11, not on a phone. The emulator refuses to copy a picture into layers,
  so there the painter takes them by way of the memory; a phone takes the copy.

The test phone runs no shader: a test reads what a window would be given, and passes while nothing is painted. After
changing a painter or `shaders.mjs`, run `sh scripts/test/door-test.sh web mac sim android`, or those of them you have.
It opens a small app on each, whose left half a door paints and whose right half plain boxes paint, and compares the two
by their pixels: records, a shape, the shader's numbers, pictures under any alpha and in layers, what `fn frame` writes,
round corners, fading, turning, what lies over what, and depth and culling. `OUT=FOLDER` keeps the pictures.

## The calls

```blood
let draw = ui.Draw { shader: gallery.header_shader(), numbers: [0.11, 0.21, 0.55, 1.0, 0.17, 0.55, 0.62, 1.0] }
let _ = v.door("colours", ui.Box.fill(), ui.Door { draws: [move draw], moving: 30u32 })
```

- `ui.Shader` is a program for one record drawn many times, in every painter's language. `node scripts/shaders.mjs
  FOLDER` writes it from a WGSL file; see below.
- `ui.Draw` is one thing a shader draws: once for each record of `records` (none: once), with `corners` vertices or
  with a shape (`vertices`, `indices`), the pictures `textures` and the shader's own `numbers`. A texture's bytes arrive as
  they are in the file, not multiplied by their alpha, so alpha may hold something else than opacity (at most 4096
  pixels a side, 8 bits a channel, sRGB).
- `ui.Kept.of(bytes)` are bytes the screen keeps: hashed when made, sent once, and again when the screen has lost them.
  What no door of the draw names any more is forgotten. A package that holds on to them in the app's state, such as
  the pieces of a large surface, declares them as `v.held(kept)`: that copies the bytes only while the screen lacks
  them, so a `draw` that changes nothing in them costs their names.
- `ui.Door` is the draws and how the box behaves: a `camera` (`View.zoom_by_fingers`) with the size of its world, how
  many frames a second it is `moving`, whether `draw` is to `follow` what is in view, whether it `taps`.
- `View.door(key, box, door)` answers what is in view (with `follow`) and the point of the world that was tapped.

`pkg/ui/door.wgsl` stands in front of every shader. It says what a shader is given (the screen, the scale, the time,
where the camera has the world, the box, what cuts it, its turn, its opacity), with `door_place(point)` and
`door_cover(point)`, and how a file declares a record, a shape, its own values and its pictures.

## Three dimensions

```blood
let ship = ui.Draw { shader: hull_shader(), vertices: ui.Kept.of(corners), indices: ui.Kept.of(triangles), records: ui.Kept.of(places), cull_back: true }
let _ = v.door("harbour", ui.Box.fill(), ui.Door { draws: [move ship], depth: true })
```

- A door with `depth` has a depth buffer of its own. All its draws share it. It is clear when the door begins, so no
  other door and nothing of the page is in it.
- The shader's own `@builtin(position)` is used as it is: `z / w` is 0 at the nearest and 1 at the farthest, as WGSL and
  Metal have it, and what lies outside is not drawn. A pixel is painted where it is no farther than what is there.
  `door_place` gives 0: `var at = door_place(p); at.z = depth;`. For perspective, give the four numbers yourself:
  `vec4(door_place(p).xy * w, z * w, w)`.
- A pixel that `fs` leaves with `discard` writes no depth: that is how a cut-out is made.
- A see-through pixel writes depth like any other. Draw what is solid first, then what is see-through from the farthest
  to the nearest.
- `ui.Draw.cull_back` leaves out triangles seen from behind: a triangle faces the viewer when its corners go round
  anticlockwise on screen. It works with and without `depth`.
- No painter smooths the edges of triangles, with depth or without: a shader that wants a soft edge makes it, as
  `door_cover` does for round corners.
- The box is like any other: ordered, clipped, faded, turned and covered. A faded door fades each pixel as it paints it,
  as without depth.

The GLSL that `scripts/shaders.mjs` writes puts `z` into OpenGL's range, -1 to 1. Shaders written by an older one must be
written again before their door gets `depth`.

A door without `depth` is painted as before: no attachment is made and no pass is added. With it, the painter first draws
the door into a layer as large as the screen, with a depth buffer of that size, and then lays the layer where the door
stands. Doors with depth that do not meet share a layer. A layer and the depth buffer are 4 bytes a pixel each, and are
let go with the first frame that shows no door with depth. The web paints depth; Metal and Android do not yet.

## Like any box

Ordered by its place in the tree, among pictures. Clipped, faded, turned and covered like them: what lies on top takes
the finger. A tap goes to the frontmost door under a camera that takes taps. One limit: a rounded corner of something
that stands outside a turned subtree cuts a door square.

## Moving without `draw`

- **The camera** is numbers the engine animates; it reads them each frame.
- **Time** is in the shader. A door that moves by it says how many frames a second it wants and gets none while it is
  out of view. Where motion is reduced or power saved, time stands still.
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

WGSL, translated by `bnaga` (the shader compiler of bgpu, MIT, all Blood) with `node scripts/shaders.mjs FOLDER`, which
writes `shaders.gen.blood` beside the files: GLSL ES 3.00 (web and Android) and Metal. Only
whoever changes a shader needs bnaga; an app does not.

A package brings its shaders as Blood strings, not as files in `plugin.json`: nothing changes in the builds, there is no
asset to load, and `vein dev` swaps them like any other code. The price is that a painter compiles them as it first
meets them, and that every binary carries the strings of the other painters (a few KB a shader).

## What it costs an app without a door

No host call and no work per frame beyond a look at an empty list. The web painter's part is a file of its own
(`web/door.js`), loaded only by a page that has a door.
