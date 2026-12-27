# What blurs under a bar

`Gradient.soften` is one kind of quad. Each painter that blurs stops before it, copies what lies under its box at half
size, blurs that at three widths in smaller copies, and lays the result back with the gradient on it: soften.inc (Metal),
soften.js (web) and gl.cpp (Android, with soften.js's shaders). A frame without such a quad does none of this, and a
painter that does not blur draws the gradient with its `hold`.

Android's Vulkan painter does not. Its frame is one render pass that clears, draws and presents the window's image. A
blur needs that pass cut in two (a second one that loads), window images that may be read, which lie turned on a turned
screen, and targets and pipelines of its own. OpenGL ES is what apps get.

## Not built: keeping the blur while nothing under it moves

Every frame blurs anew, also when only something elsewhere moved. To be built if a phone says the blur costs more than
about 1 ms of GPU in a frame at 120 Hz:

1. Kept strips are found by the box's place and size, not by size alone.
2. Hashed each frame, in the painter: every instance painted before the softening quad that touches its box.
3. A number in that hash goes up on any picture upload, video or camera frame, and when the letters' atlas starts over.
4. Never kept over a door, whose pixels come from a shader of the app's.
5. Same hash: no passes, and the frame is not cut in two; only the kept strip is laid.
