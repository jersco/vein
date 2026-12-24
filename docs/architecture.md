# How Vein is built

Vein follows the structure of [Rune](https://github.com/anomalyco/rune), Anomaly's UI framework (MIT), and its look.
This page says which parts there are, what each may know about, and the rules that keep it fast and simple. Parts marked
*planned* are not there yet.

## Layers

Each layer knows only the ones above it in this list.

| Layer | Where | What it is | What it never does |
|---|---|---|---|
| Engine | `pkg/ui` | layout, text, input, springs, painting, screen readers | know a component, or a color of ours |
| Hosts | `pkg/ui/ios`, `mac`, `web`, `android` | open the screen, pass on touches and keys, show frames | decide how something looks or behaves |
| Behavior | `pkg/sui/behavior` (*planned*) | what a sheet, a menu, a slider or a list **does**: states, keys, drags, what a screen reader is told | draw, or name a color, a size or a font |
| Tokens | `pkg/sui/tokens` (*planned*; today `theme.blood`, `themes.blood`) | colors, type, corners, spacing, shadows, springs. One look, as data | hold a function that draws |
| Components | `pkg/sui/{controls,containers,overlays,shell,charts}` (*planned*; today flat) | behavior and tokens put together: what an app uses | keep hidden state machines of their own |
| Device | `pkg/modules` | camera, health, push, files … each with one small Blood API | draw |
| Tools | `cli`, `pkg/testing` | build, reload, test, film, measure | ship in an app |

Someone who wants another design writes their own components on the behavior layer. They get the hard part, such as drags,
keyboard, focus and VoiceOver, without undoing our look.

## Rules

1. **An app's `draw` never runs just to animate.** It says where things should be. The engine moves them there, in the paint
   step, and runs `draw` again only when the app's data, the size of the window or what is in a list changes. What a finger
   drags is bound to the finger the same way. (*Planned.* Today a `v.spring` or `v.slide` read in `draw` runs all of `draw` in
   every frame while it moves.)
2. **Every movement can be interrupted.** A new target starts from where the thing is and how fast it goes. Nothing jumps.
3. **What stands still stands still.** While something else moves, no word or edge shifts by even a quarter of a pixel.
4. **An idle app draws nothing.**
5. **A behavior with phases is one `enum` and one pure `step`.** The state holds only what is valid in that phase, and `step`
   returns what should happen instead of doing it. No groups of booleans that together mean something. A timer or an answer
   carries the number of the attempt it belongs to, so a late one changes nothing.
6. **Slow work never sits on the drawing thread**, and a newer request replaces an older one (search, pictures).
7. **One look, as data.** A component reads tokens and never writes a color, a font size or a corner itself. An app changes the
   look by changing tokens.
8. **Files stay under 800 lines** without tests, folders are named after what they can do, and a component has its tests beside it.
9. **Smoothness is tested.** Each component has a scripted scene that is filmed at 120 frames a second. The check fails on a
   jump, a jitter, a late start or a `draw` that ran without need.

## One frame

1. The host hands over touches, keys and the time the frame will be shown.
2. Behaviors step; the app gets its messages.
3. If the app's data, a size or a list window changed: `draw`, then layout at the target.
4. Springs, drags and scrolling move on to the frame's time. Nothing is laid out again for it unless a size itself moves.
5. Painting makes one list of boxes, words and pictures, and the graphics chip draws it.

Steps 4 and 5 alone are a normal frame of an animation.
