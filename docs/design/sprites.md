# Sprites: thousands of pictures under a moving camera

A game's map, a board, a seating plan: thousands of small pictures that the fingers move and zoom. As boxes they are too
many to lay out, and drawn anew by `draw` each frame they are too slow. `View.sprites` takes them all at once, and after
that the engine moves, sorts and paints them itself.

```blood
v.stack("map", ui.Box.fill()) { mut v =>
    let camera = v.zoom_by_fingers(2.5, false, 0.35, s.world.wide, s.world.high)
    let sheet = ui.Sheet { source: "asset:sheet.png", wide: 2048u32, high: 742u32, px: 0.375 }
    if v.sprites("world", ui.Box.fill(), sheet, s.world, camera, light) is .Some(tap) { v.answer(.Tapped(tap)) }
}
```

## What there is

- **A sheet** is one picture with all the pieces in it. A **cut** names a piece by its pixels, and the point of the piece
  that stands where the sprite is put (a tree's foot). Pieces need two clear pixels between them, or one bleeds into the
  next when scaled.
- **A sprite** is a cut at a place in the world, with a tint. A flat one lies on the ground and is under all that stands;
  the others are painted from the top of the world down, so that what is nearer covers what is farther.
- **A lift** draws a sprite that far above where it stands, for a hill under it or a jump: `y` still says what covers
  what, and a finger finds it where it is seen. A walk goes from `sprite.lift` to `to_lift`, by the `lift` of its bends.
- **A walk** is a sprite on its way: from where it stands to another point, flipping through cuts. The engine moves it by
  its own clock, so `draw` does not run for it. With `back` it goes to and fro until the next `draw` says otherwise. A way
  that bends names its `bends` in `World.bends`, each with the cuts for the leg that begins there, so a person walks
  round a lake facing where they go. Finding the way is the app's work.
- **The camera** is `View.zoom_by_fingers` of the container: `least` under 1 zooms out, `wide` and `high` give the
  world's size, and one finger then moves it at every scale, as far as its edges, with a throw. `at` names a point of
  the world to open on; nearer an edge than half a screen, it opens as close to it as the edges allow.
- **A world that is a diamond**, the land of an isometric map in its rectangle, takes `bounds: .Diamond`: the middle of
  the screen stays on the diamond that touches the middle of each side, so no finger or throw ends in an empty corner.
  Pushed past a slanted edge the camera slides along it, and a throw keeps the part of its speed that runs along it.
- **A tap**, a finger's or the left button's, gives the point of the world and the frontmost sprite or walk there. What lies over the world, a button or a
  sheet with a background, keeps its own taps.
- **`light`** multiplies everything that does not glow: dusk and night without a second set of pictures. A glowing
  sprite, such as a lit window, stays as it is.

## What it costs

- One `draw`: the sprites are copied once, and sorted only when they are not in order already. Give them back to front
  and nothing is sorted.
- One frame: the engine takes only what is in view (a search by `y`, then each on its row), moves the walkers, which stay
  nearly in order from one frame to the next, and writes an instance of 64 bytes for each sprite. All of them are one
  draw call, as they share the picture. Nothing is allocated.
- A still world, and one whose walkers are all off screen, asks for no frame.

## What it does not do

- One sheet to a world. Two `View.sprites` on top of each other take two.
- No layout, no words, no focus and nothing for a screen reader: say elsewhere what matters in the world.
- Walks are straight legs at one pace: no curves, no speeding up, and no message when one arrives.
- Pictures are sampled linearly without mipmaps: far zoomed out, fine detail shimmers. Draw pieces for the size they are
  most seen at.
- The mouse wheel and keys do not move the camera on a Mac or the web: a drag does. Pinching needs a trackpad.

## How it works

`pkg/ui/sprites.blood`. `View.sprites` makes a box and an image for it in the frame's description, and keeps the sprites
beside it. The picture of the sheet is loaded as `View.picture` loads one, at its own size. Before painting, the camera's
numbers are read from the springs and walkers are put where they are; while encoding the frame, the one image becomes one
instance for each sprite in view. No host knows about sprites: they are the image instances every host draws already.
