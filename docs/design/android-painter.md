# Android's two backends

Android gets a Vulkan backend built from Blood's, chosen the way Rune chooses, with our OpenGL ES backend as the fallback.
This page says why it is shaped so; `docs/design/architecture.md` says how it works.

## The seam

About two thirds of the old `render.cpp` was not OpenGL: the text lines, their settling and cutting, clips, the atlas
shelves, the cache of drawings, bands, holes, and what a sheet hides. All of that is one `Painter`. Below it is the only
seam, `Gpu` (`host/gpu.h`), with two backends: it keeps the two sheets of letters and the pictures, and paints a
`Composed` frame, which is arrays of instances, clips and a list of draws. A backend knows no layout, no letters and no
band.

`host.cpp` knows `Painter` and `choose_backend`. `Painter` takes the chooser as a function, so that the test beside it
hands it a backend that records what it is told and needs no graphics chip.

## One source for the shaders

`pkg/ui/ext/web/shaders.js` stays the source. `#ifdef VULKAN` there covers what differs (push constants, the flip, the turned
screen). `node pkg/ui/ext/android/make-shaders.mjs` writes `shaders.h` (GLSL) and `shaders_spv.h` (SPIR-V, made with the
`glslc` of the Android NDK). Both are committed, so that nobody building an app needs `glslc`, and CI fails when either is
older than the source. Instances are read from Blood's memory in the layouts OpenGL uses, so nothing is packed again.
Both backends blend 8-bit sRGB-encoded values, as the web does.

## The plain inside of a large rectangle

`quad`'s shader works out corners, borders, shadows, gradients and clips for every pixel, and a screen of cards and sheets
is mostly pixels that have a fill and nothing else. So `Painter` draws a large enough quad in five pieces: four around the
inside by `quad` as before, and the inside, cut by the scissor, by `inside`, a fragment shader of one line under the same
vertex shader. No pixel changes: `replay` paints every frame of the Gallery both ways with both backends and allows no
difference. It is all of the seam that this takes: a box no draw paints outside, and one more program.

The price is draw calls (8 to 42 a frame on the Gallery's first screen) and the processor time to record them. What is
"large enough", a 32nd of the screen, is a guess from a software GPU; `Painter::inside` says how to choose it on a phone,
and `VEIN_INSIDE=compare vein measure` times it against painting whole (`docs/design/real-phones.md`).

On Android 11's emulator, whose GPU is software (SwiftShader), a dragged frame went from 392 to 120 ms on the Gallery's
first screen with OpenGL ES and from 862 to 221 with Vulkan; Cards from 390 to 136 and from 816 to 246; Mail from 348
to 96 and from 766 to 159. No phone has been timed.

Smaller shaders for more quads were tried and dropped. Median ms a dragged frame took on that emulator, on the OpenGL
renderer before `Painter`, on a faster machine than the numbers above:

| Gallery page | one program | the split | split, and a shader for plain rectangles | that shader alone | an early way out in `quad` |
|---|---|---|---|---|---|
| Controls | 215 | 76 | 72 | 157 | 284 |
| Lists | 207 | 63 | 61 | 148 | 269 |
| Cards | 208 | 85 | 85 | 151 | 268 |
| Mail | 183 | 61 | 58 | 127 | 243 |

The plain-rectangle shader added little to the split and about 200 ms to the first frame after install. An early way out
made things worse: SwiftShader works out both sides of a branch.

## What follows Blood

`vulkan_android.{c,h}` follow Blood v0.0.22, with two later fixes (92848388, 5fdfbe08): loading, the choice of device,
surface and swapchain, turning (`preTransform`), frames and fences, recovery from a lost surface. Their test with its stub
is `replay/vulkan_android_test.c`, cut to the lifecycle. Ours: the device outlives a window, so coming back makes only a
swapchain. Left out: their shaders, quad packing, text engine, image buffer, card layer and activity. Drawing is our own
`vulkan_draw.cpp`, which their file calls.

## Choosing

Once a process, begun on a thread when the view is made:

- What is asked for is `"android": {"painter": …}` in app.json: `"opengl"`, which saying nothing means for now, or
  `"auto"`. The property `debug.vein.painter` (`VEIN_PAINTER=opengl|vulkan|auto|app` on `vein dev`) goes before it, and
  it alone can say `vulkan`, which forces: no note and no list of drivers is read. Nothing that ships can force.
- `opengl`: OpenGL.
- `auto`: OpenGL where an earlier start left a note (below). Otherwise Vulkan when `libvulkan.so` loads, the device is
  1.1 or newer, has the extensions, format and queue, and its driver is not one of those in `trust.cpp`, each with its
  source. Otherwise OpenGL.

**The default is OpenGL until a real phone has shown its numbers, a camera and a video.** Then `DEFAULT_PAINTER` in
`host/choose.h` becomes `"auto"`: one line.

### The note

It means "Vulkan is doing something it has not yet proved here". It is a file in `codeCacheDir` that holds the app's
version and the phone's build fingerprint, and it is on disk (`fsync`) before the thing it is about is begun:

- before there is an instance, and again when a window arrives before any frame; erased when a frame has been drawn;
- before a camera's or a video's buffer is shared with Vulkan; erased when a frame with that picture has been drawn.

Drawn means that the chip is done with it: for that one frame the app waits (`vkDeviceWaitIdle`), and keeps the note if
the wait fails. Where the note cannot be written, as on a full disk, Vulkan is not begun.

It is erased, too, when the app leaves the screen (after the thread that makes the device has ended) and when Vulkan
says no or gives up without crashing. So only a death leaves it, and a process that finds it uses OpenGL until the
version or the build changes.

A failure that is no death, such as low memory, a buffer that cannot be shared or a device lost twice, costs this
process only and writes nothing: `Painter` drops that backend, OpenGL takes the window, the same frame is drawn again,
and Kotlin loads the pictures again, as after a lost context. A lost device is made again once, also when the loss shows
only as the window comes back. Only one of the two ever holds the window.

The thread makes the instance, the device and every pipeline before there is a window. The pipeline cache lies in
`codeCacheDir` with its driver, its shaders and a checksum, and is written once for them. No pipeline is made later.

### Known limits

- A kill from outside during the first frame (a force stop, the system, the power) counts as a crash, and gives OpenGL ES
  until the app or the phone's system is updated.
- A driver that dies later than the first frame, as on a turn or on coming back, is not caught.
- A camera or video picture that is taken and never drawn keeps the note until the app is left.

## Moving pictures

A plugin's `texture()`, `show` and `drop` stay as they were. Under Vulkan the texture lives in a small OpenGL context
without a window, and the same copy as before draws it, on the graphics chip, into an `AHardwareBuffer` that Vulkan reads
(`moving.cpp`). Nothing passes through the processor, the colors are the same, and every producer keeps working (camera,
decoder, canvas). Importing the camera's own buffers would need its YCbCr formats, its turn computed by hand, a pipeline
made while the person looks, and a new plugin call. A device without the import is not given Vulkan; one whose import
fails later goes over to OpenGL as a whole.

Not yet seen on a real phone. The emulator's OpenGL and Vulkan share no memory, so Vulkan forced onto it goes over to
OpenGL when the camera starts, and the camera is shown; with the processor carrying the pixels across, for the trial
only, the camera looked under Vulkan as under OpenGL.

## What the second backend costs an app

The app carries both, on arm64-v8a, the one ABI there is:

| | OpenGL ES alone | both backends |
|---|---|---|
| Gallery.apk, bytes | 9,640,904 | 9,919,432 (+279 KB) |
| libveinhost.so, bytes | 529,064 | 805,392 (+276 KB) |

The same Gallery painted by one or the other, twice, on Android's emulator, which has no graphics chip: a hint and no
more, until a phone has run `vein measure gallery android`.

| | OpenGL ES | Vulkan |
|---|---|---|
| memory after scrolling, MB | 82, 81 | 86, 85 |
| from tap to first frame, ms | 4963, 6313 | 4588, 5808 |

With `"auto"`, a phone whose driver is refused makes a Vulkan instance and a device before it is refused, so it may
start slower than with OpenGL alone: to be measured on one.
