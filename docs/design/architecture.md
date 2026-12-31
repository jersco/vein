# How Vein is built

Vein follows the structure of [Rune](https://github.com/anomalyco/rune), Anomaly's UI framework (MIT), and its look.
This page says which parts there are, what each may know about, and the rules that keep it fast and simple. Parts marked
*planned* are not there yet.

## Layers

Each layer knows only the ones above it in this list.

| Layer | Where | What it is | What it never does |
|---|---|---|---|
| Engine | `pkg/ui` | layout, text, input, springs, painting, screen readers | know a component, or a color of ours |
| Hosts | `pkg/ui/ext/ios`, `mac`, `ext/web`, `ext/android` | open the screen, pass on touches and keys, show frames | decide how something looks or behaves |
| App loop | `pkg/app_loop` | what one event does, from start to end | know which host, or which app, it runs for |
| Tokens | `pkg/vein/tokens`; `foundation/theme.blood` puts them together | colors, type, corners, spacing, shadows, springs. One look, as data | hold a function that draws |
| Components | `pkg/vein`, in folders; the larger ones become packages ([packages.md](packages.md)) | what a part does and how it looks: what an app uses. A part with phases has one pure `step` beside it | keep hidden state machines of their own |
| Device | `pkg/plugins` | camera, health, push, files … each with one small Blood API | draw |
| Tools | `cli`, `pkg/testing` | build, reload, test, film, measure | ship in an app |

Someone who wants another design changes the tokens, or writes their own components on the engine, which has the hard part:
drags, keyboard, focus and VoiceOver. Which packages there are, and when something becomes one, is in
[packages.md](packages.md).

The words are in [GLOSSARY.md](../../GLOSSARY.md).

## One of each

Where the same knowledge was written several times, it goes into one part with a small interface. The app loop and Touch
are there, and so is the overlay (`View.present`, `pkg/ui/ext/layer.blood`), which the alert, the dialog, the sheet, the
popover and the cover use; the menu still keeps its own. The others are *planned*, in this order:

| Part | Its interface | What it hides |
|---|---|---|
| App loop | an event in; a frame and requests out | the order of settings, touch, answers, messages, drawing and saving. The hosts and the test phone both call it, so a test runs what ships |
| Touch | raw touches in; press, scroll, drag, hold, fling and pinch out | the distance before a drag, the time of a hold, speed at release, momentum, stopping a moving list, a mouse against a finger, a press that waits while somebody types or over a text field, when a second finger counts |
| Overlay | open or not, where it hangs, how it may be dismissed | staying while it leaves, focus, blocking what is under it, screen readers. Sheet, alert, dialog and menu only draw |
| Plugin | its calls and events, once, in Blood | how they are packed and carried. The typed Swift, Kotlin and JavaScript side is made from it, for our plugins and anybody's alike: [plugins.md](../plugins.md) |
| Host contract | event kinds, flags and roles, once in Blood | the same numbers in each host's language, which are made from it |

A host says where a finger or a mouse is and when, every sample the system gives, and does what the answer asks:
keyboard, haptics, another frame. Only what is the system's own manner stays in a host, such as Android's back gesture and
native views. `pkg/ui/ext/touch/traces` keeps fingers as a real host saw them, and its tests replay them.

Two things vary at each of these seams today: a real host and the test phone, or several overlays. Without a second one there is
no seam.

## Rules

1. **An app's `draw` never runs just to animate.** It says where things should be. The engine moves them there, in the paint
   step, and runs `draw` again only when the app's data, the size of the window or what is in a list changes. What a finger
   drags is bound to the finger the same way: `v.live`, `v.follow` and `v.drag`. One finger can be shared, each taking
   it by where it stands: a sheet goes to full and then its page scrolls, and the page scrolls to its top and then the
   sheet comes down, without lifting (`View.drag` with `shares`, and so can a header that folds over a list; a list in a
   list does the same by itself). Strokes drawn in a canvas can follow a
   number too: a `Drift.Near` stroke grows as the number comes near its place, a `Drift.Ride` one goes where it is (see
   `ui.canvas.Drift`). Sheets, buttons, the switch, the tab bar, the slider, the progress line and pushed pages do. (*Partly.* A `v.spring` or `v.slide` read in `draw` still runs all of `draw` in every frame while it
   moves, as menus, swiped rows and painted parts do.)
2. **Every movement can be interrupted.** A new target starts from where the thing is and how fast it goes. Nothing jumps.
3. **What stands still stands still.** While something else moves, no word or edge shifts by even a quarter of a pixel.
4. **An idle app draws nothing.**
5. **A behavior with phases is one `enum` and one pure `step`.** The state holds only what is valid in that phase, and `step`
   returns what should happen instead of doing it. No groups of booleans that together mean something. A timer or an answer
   carries the number of the attempt it belongs to, so a late one changes nothing.
6. **Slow work never sits on the drawing thread**, and a newer request replaces an older one (search, pictures).
7. **One look, as data.** A component reads tokens and never writes a color, a font size or a corner itself. An app changes the
   look by changing tokens.
8. **Files stay under 800 lines** without tests, folders are named after what they can do, and a part has its tests beside it, not in the test phone's package or the Gallery.
9. **Smoothness is tested.** Each component has a scripted scene that is filmed at 120 frames a second (`p.roll`,
   `p.cut`: see testing.md). The check fails on a jump, on something still that moved, on a late start or on a `draw` that ran
   without need.
10. **Each package says what it may use of the system.** `caps` in its `package.blood` is checked by the compiler: a package
   of `pkg/` has `caps: []` and reaches the phone through `native`, so a component that reads a file or the network does not
   build. An app, the tool and a test say which ones they need.

## One frame

1. The host hands over touches, keys and the time the frame will be shown.
2. Behaviors step; the app gets its messages.
3. If the app's data, a size or a list window changed: `draw`, then layout at the target.
4. Springs, drags and scrolling move on to the frame's time. Nothing is laid out again for it unless a size itself moves.
5. Painting makes one list of boxes, words and pictures, and the graphics chip draws it.

Steps 4 and 5 alone are a normal frame of an animation.

**What the app did not get from a hand does not draw a frame of its own.** An answer of a plugin, an event of a call
that goes on answering (a sensor, a socket) and a moment of `cmds.at` run `update` as they come, in order, and what
`update` asks for goes out at once (`ui.post`). The view is drawn once, at the next frame, for all that came until
then: a thousand answers of a database cost one `draw`, not a thousand. Timers of `cmds.after` that are due at the same
refresh run one after another too, and that refresh draws once. A screen that gets no refreshes, such as a tab that is
hidden, is not drawn however much arrives, and once when it is back. So:

- `draw` does not see the app between two of them. What came and went in between was never on the screen, and starts no
  movement: a spring goes from where it is to the last value `draw` reads.
- An update that asks for the focus, `cmds.animate` or a change of what can be pressed has its view drawn at once, so
  that it finds what the update just made. When two updates before one frame both ask for the focus, or both animate
  the same thing, the later one wins. The calls, timers and haptics of both go out.
- A touch or a key finds the app's last view: it is drawn first where no frame came yet. A row that is gone cannot be
  pressed.
- In a browser one answer can follow another without the page getting a turn. After 50 ms of that with a frame asked
  for, Vein lets the frame happen before it hands out the next.

## Android draws with Vulkan or OpenGL ES

What is drawn is decided once, in C++ with no graphics chip in it (`pkg/ui/ext/android/host/painter.cpp`, `text.cpp`): the
order of bands, the sheets of letters, how a line settles, what is clipped or hidden. Each frame is composed into arrays
of instances and a list of draws. Below that a `Gpu` uploads and draws the list, and there are two: `gl.cpp` with OpenGL
ES, and `vulkan_draw.cpp` with Vulkan, whose device and swapchain are `vulkan_android.c`, cut from Blood's. The shaders are
the web's, made into GLSL and SPIR-V by `node pkg/ui/ext/android/make-shaders.mjs`.

`choose.cpp` picks once per start. OpenGL ES, unless app.json says `"android": { "painter": "auto" }`: then Vulkan,
where the driver is not on the list in `trust.cpp` and no earlier start of this build died with it. While Vulkan has not
yet proved something here, its first frame and the first camera or video picture in one, a note in the app's code cache
says so on disk; a process that dies meanwhile leaves it. A backend that cannot go on is replaced, under the same window,
by OpenGL ES. Android hands camera and video frames to an OpenGL texture: for Vulkan a GL context with no window draws
each into a hardware buffer that Vulkan reads, so that no pixel passes through the processor.

`scripts/test/android-backends.sh` draws the Gallery's frames with both on Linux, with Vulkan's validation layers listening,
and fails where a channel differs by more than 2 of 255.

## Turned things

`v.turn` (`rotationEffect`) turns a container and all in it at paint time; layout knows nothing of it. A turned row keeps its
box and clips in its own, unturned coordinates, and the frame holds a short table of turns (`ui.engine.Turned`: the turn,
and the upright clip that cuts it from outside). Hit tests take a touch back through the turn. The painters do the same
without a bigger instance: a quad, word or picture names a clip entry as always, an entry that is marked turned says how,
the vertex shader turns the corners and the fragment shader turns the pixel back before it computes a shape
(`pkg/ui/ext/gpu/turned.blood`, `pkg/ui/ext/mac/turn.metal.inc`, `pkg/ui/ext/web/turn.js`). No layer is drawn and turned.
What is not turned takes the same path as before. A turn that should run without `draw` is the `turn` of
`View.follow`'s stops: `commit` sets the angle from the live number while painting.

Not turned: a map, camera or video is turned by the system, about
its middle; what clips it inside the turned thing does not cut it, and in a browser touches on it follow its upright box.
