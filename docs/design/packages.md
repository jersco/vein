# Which packages there are, and why

The plan for Vein's packages up to 0.3.0. Decided on 24 December 2026 after a review of all of them. The goal is a clean
start: few packages that make sense to somebody who never saw Vein, and first what most apps need.

## When something is a package of its own

1. **It is one thing an app wants**, and its name says which. If the sentence that explains it needs "and", it is two.
2. **Adding it asks for nothing the app does not use.** No permission, no line in a store's questions, no library and no
   system framework comes along for a call that only some apps make. Such a call moves to a package of its own.
3. **It hides something hard.** A package whose calls only pass on one system call each is not worth its name; it joins
   the one it belongs to.
4. **Nobody knows it by name.** The hosts, the tool and the test phone never name one of our packages. What a package
   needs, such as an early start, a key in `app.json` or a service worker, it says in its manifest. Whatever ours can do,
   a stranger's can.
5. **It comes with everything of its own**: its tests, its fake for the test phone, its page in the Gallery, its part of
   the docs.
6. **A special part is a recipe, not a package**: something made of public blocks goes into the docs as code to copy.

## The same words everywhere

| Question or act | In every package |
|---|---|
| Can this device do it at all? | `here()`, answered by `Here(native.Here)`: yes, or why not |
| May the app do it? Without asking the person | `access()`, answered by `Access(native.Access)` |
| Ask the person | `ask()`, answered by the same `Access` |
| It went wrong | `Failed(native.Error)` with one of its codes, never a bare text |
| End something the app started, and keep what it made | `finish` |
| End it and throw it away | `cancel` |
| End something that only listens | `unwatch` for each `watch` |
| A place on Earth | `lat` and `lon` |

`native.Here` and `native.Access` are there once, in `pkg/native`. A package adds an answer of its own only for something
no other package has. `node scripts/check/words.mjs` checks what each package declares against this table.

## Device packages: what changes

| Today | Becomes | Why |
|---|---|---|
| `phone` | `application` (away and back, version, clock, languages, open a link or the settings, keyboard, stay awake), `device` (model, battery, network) and `cellular` (the mobile network, which needs a permission of its own). The start and opened links are `native.life` | the name is wrong on a Mac and the web; every app paid for reading the phone's state |
| `phone.ask_review` | `review`, on Android too | brings Google's library along |
| `sound` | `sound` (play, speak) and `recorder` | an app with a click sound asked for the microphone |
| `photos` | `photos` (choose, change, save; no permission to read) | an app that lets you choose a picture asked for the camera and the microphone |
| `photos.take`, `photos.record` | `camera.take`, `camera.take_video` | that is where the camera's permission is |
| `library` | keeps albums, reading and changing; adding without looking is `photos.save` | saving a picture asked to read all of them |
| `livephoto` | stays a package of its own | one phone only, with its own view and its own picker |
| `people` | `contacts` and `calendar` (with reminders) | two things, two permissions |
| `background` | `background` (schedule, finish) and `transfers` (download, upload) | an app that only downloads carried background modes and task ids |
| `web` | `web` (open a page over the app, sign in) and `webview` (a page inside the app) | nearly every app signs in, few hold a browser |
| `secure.Dice` | the core | random numbers and ids are not a secret store |
| `search`, `shortcuts` | stay two, and one owner shares out Android's common limit | each knew the other's prefix |
| `home` | `widgets`, beside `widget`, which a widget is drawn with | Expo and Apple say widgets; "Home" is Apple's smart home |
| `geofence.watch` | `trip`, a package of its own | a run or delivery app declares no location in the background for its store to review |
| `speech` | `dictation` | Expo's `speech` reads aloud, which is `sound.speak`; this one writes down what is said |
| `review.ask` | `review.request` | `ask` asks for a permission everywhere else |
| `model` | `ai` | "model" is what every app calls its own data, and Expo's and Apple's word for this is AI |

All others stay as they are, with the common words above.

## Components: what the core is, and what is added

An app gets the core. The rest is one `vein add` away, and each has a name of its own in code (`chart.pie`).

| Package | What is in it |
|---|---|
| core | **foundation** (text, pictures, pressing, motion, theme, layout), **rows** (rows, sections, settings), **controls** (buttons, fields, switches, sliders, choices, dates), **overlays** (sheet, alert, menu, popover, toast, cover), **lists** (list, swipe, reorder, refresh, grid), **shell** (pages, headers, tab bar, sidebar, split) |
| `chart` | all charts |
| `table` | the table |
| `markdown` | reading Markdown into blocks and spans, whole or as it streams in; code colors and HTML from it |
| `chat` | bubbles, the entry line, mentions |
| `board` | boards and grids of cards that are rearranged |

Each says in its package file how it is added, as `vein add chart`, and `vein plugins` lists those that do.

Drawing and editing Markdown stay in the core, as `vein.markdown` and `vein.markdown_editor`, and `markdown` draws
nothing. Moving them into the package was weighed and turned down: eight insides of `vein` (word wrapping, card grounds
and the like) would have become public for that one caller, and the parser would have lost having no dependencies, all
for a different prefix.

Within the core: one way to make a row, a heading, a sheet and a menu that a newcomer sees first; others are options of
it. Arguments stand in one order: what it is about, what it is now, what happens, then a struct of options. A control that
is off takes no message, and that is written once. Not built: a layer of "behavior" without looks. Only our own parts would
use it. Each part keeps its pure `step` beside it instead.

## What most apps need and Vein lacks

In this order, before anything rarer:

1. **Errors and events** in one place an app can send to any service.

## Not before 1.0

Asked by few apps, and each a promise to keep: watching a folder, the age range, any Android action, airplane mode, how far
a folding phone is open, storeless updates, Stripe's own kit. A plugin can add each without us.

Dropped on 24 December 2026: signed-in requests, versioned saved data and a starter with an account. An app does these its own
way, on `http` and `secure`.
