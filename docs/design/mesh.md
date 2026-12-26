# Meshes: a textured surface under a moving camera

A relief map, a floor plan, a filled chart, the ground of a game: one surface made of triangles, far too many to draw
anew in each `draw`, that the fingers move and zoom. `View.mesh` keeps it, and after that only the camera changes.

```blood
// In your state: two rooms of a flat, on a floor of boards and one of tiles from one picture, side by side.
let flat = ui.Mesh.new(800.0, 600.0)
flat.textures = ui.Textures { source: "asset:floors.png", side: 512u32, across: 2u32 }
flat.paints.push(ui.Paint { texture: 0u32 })  // boards
flat.paints.push(ui.Paint { texture: 1u32 })  // tiles

// Beside your app's functions: a corner, and a room painted by `paint`, one copy of the texture every 200 points.
fn at(x: f32, y: f32) -> ui.Point {
    ui.Point { x, y, u: x / 200.0, v: y / 200.0, color: ui.Color { r: 1.0, g: 1.0, b: 1.0, a: 1.0 } }
}
fn room(paint: u32, x: f32, y: f32, w: f32, h: f32) -> ui.Patch {
    ui.Patch { paint, points: [at(x, y), at(x + w, y), at(x, y + h), at(x + w, y + h)], triangles: [0u16, 1u16, 2u16, 2u16, 1u16, 3u16] }
}

// Where you make your state:
flat.put(0u32, [room(0u32, 40.0, 40.0, 420.0, 520.0), room(1u32, 460.0, 40.0, 300.0, 520.0)])

// In draw:
v.stack("plan", ui.Box.fill()) { mut v =>
    let camera = v.zoom_by_fingers(1.0, false, 0.5, 800.0, 600.0)
    let _ = v.mesh("floor", ui.Box.fill(), s.flat, camera)
}
```

## What there is

- **A point** has a place in the world's points, a place in its texture counted in copies of it (`u: 2.5` is half way
  through the third), and a color that multiplies the texture: opacity in `color.a`, and red, green and blue up to **2**,
  so a slope toward the light can be brighter than the texture. Colors and textures are multiplied as the numbers the
  screen shows (sRGB), and `light` acts as it does on sprites, so a mesh and the sprites on it take dusk alike.
- **A patch** is triangles over some points, painted by one of the mesh's paints.
- **A piece** (`Mesh.put`) is the patches of one part of the world: what is left out when it is out of view, and what
  is sent again when it changes. Pieces are painted in the order of their numbers, the patches of one in the order
  given, triangles in theirs: what comes later covers what came before. There is no depth test.
- **A paint** is how its patches look: which texture, a tint, a drift, and whether the layer has an edge of its own.

### A layer's edge

With `soft` and `ragged` 0, `color.a` is opacity, and triangles look like triangles. Otherwise `color.a` says how far
the layer **covers** at each corner, and the layer is there where that, plus `Paint.cover`, is over a half:

```
a = smoothstep(-w, w, color.a + cover - 0.5 + (texel.a - 0.5) * ragged)     w = max(soft, the change over a pixel)
```

So the edge is a curve through the middles of the triangles, smooth at any zoom, and with `ragged` over 0 it follows
the texture's own alpha: grass ends in blades, gravel in stones. That alpha never shows through; it only says which
parts come first. Raising `cover` grows the layer without a point being sent again: snow that creeps down a slope, a
chart that fills.

A plan or a chart can use the same rule: two rooms whose floors meet in a soft seam, or a heat map whose bands have
crisp edges at any zoom.

### Who holds what

- The app keeps the `ui.Mesh`. It holds each piece packed, 16 bytes a point, so the points it was made from need not be
  kept.
- A draw copies only the pieces the screen does not have yet. `present` sends them (`WindowHost.mesh`) and they count
  as held from then on. A piece taken away, or a mesh no longer shown, is forgotten by the screen.
- A screen that loses everything it held (a browser's lost WebGL context, an Android surface made anew) says so in the
  answer to the next call; every piece is then drawn and sent again. So the screen never needs to keep a copy.

### Too large to keep

A mesh of a whole land is more than a phone should make or hold. `View.mesh` gives a `ui.MeshView`, what of the
mesh's world its box showed and how large, and runs `draw` again each time that has moved a quarter of the view or
grown by a quarter. Send it on as a message, and there make the pieces near it, with coarser triangles the smaller it
is, and `remove` those left far behind.

```blood
if v.mesh("ground", ui.Box.fill(), s.ground, camera) is .Some(view) && s.lacks(view) { v.answer(.Look(view)) }
```

`lacks` is yours: the answer changes the state and `draw` runs again, so ask only while something is missing.

## What it costs

- One `draw` copies the list of pieces (44 bytes each) and the changed ones.
- One frame takes the pieces in view, one instance of 64 bytes each, and one draw call each. The paints go once a frame.
- A still mesh asks for no frame. A drifting paint asks for 30 a second while the mesh is in view, and none where
  motion is reduced or the system saves power.
- Every point of the screen is painted once for each patch over it: layers cost pixels.

## Limits

- 16 paints to a mesh, 65,536 points to a piece, piece numbers under 16,777,216.
- A mesh takes no finger; a tap falls to what is under it. Put `View.sprites` over it for things to tap.
- One picture holds all the textures, so they are all `side` pixels square, and `side` a power of two.
- Android's Vulkan painter draws no meshes: a window that is sent one is painted by the OpenGL painter from then on.
