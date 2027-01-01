# What changed

The newest first. Until 1.0 any release may ask for changes in your app: where one does, they stand first, under "To change in your app".

## Unreleased

**To change in your app**

- `.wgsl` files are no longer read. Write each as a `.blood` file in a folder called `shader`
  ([door.md](docs/design/door.md#shaders-written-once)) and have your package depend on `bgpu`. The painters take the same as
  before, so a shaders.gen.blood you have goes on working until you change a shader.
- `vein do` refusals now come from the shared table (`toolbox`): a missing argument or value says what it needs and what the
  tool takes, where they said `What should --name be?` before. The calls that are refused are the same.

**New**

- An agent's MCP client can do everything without touching the window: the tools `ps`, `session`, `devices` and
  `desktop` list what runs, start and stop apps (joining a build already going, and waiting for it), boot, shut down,
  install on and photograph devices, and drive Vein Desktop's own panes (focus, layout, add, put away, start,
  restart, size, device). Every door call may also carry `seat`, `device` and `project`, copied from the `reach`
  `ps` answers with, so an unseen app and one device among several are told apart. When several apps could be
  meant, the refusal now lists them ("Several apps run. Say which with app, on and device ...") instead of guessing.
- A door with many draws whose records are written every frame (people, beasts, effects) is prepared faster on Apple
  devices: the names of those all had one hash, so that each look-up went through all of them (8.8 µs for 600 of them, now 0.1).
- Vein Desktop's panes come in sizes (Fit, iPhone, Android, iPad, Desktop), and a project can put its app on the stage as a
  web page, on a simulator or on Android. A device pane shows the latest picture `vein do picture` takes through the drive
  door, in a frame with the device's outline, and a tap, drag, scroll or key typed into it reaches the app as the door's own
  words at the device's true points. Booting a simulator slims it first, in Blood (`VEIN_SIMSLIM=0` opts out).
- `v.ground_stands(z, up)` says how high what is in the middle of tilted ground stands. Turned by fingers, a mouse, keys or the app, the
  ground goes round that place, and a town on a hill no longer swings away from the middle.
- Several can work in one Mac app that `vein dev` runs, each with a view of their own that nothing in the window shows:
  `vein do ... --seat NAME`, with `--size 1280x800`. `vein do film --seat NAME --out FILE.mp4 --secs 5` films one, in even steps
  of its own clock. The system's own views, such as maps, web pages and long text fields, are not in its pictures. The plugin `seats` lets an app list them and show what each sees ([agents.md](docs/agents.md#a-seat-of-your-own)).
- One app shows another that `vein dev` runs on the same Mac, live and with the mouse and the keys: the plugin `beside`. Each is a
  program of its own, so one that crashes leaves the others standing, and several copies or different apps stand side by side.
  `VEIN_UNSEEN=1 vein dev APP mac` runs an app without a window for that ([agents.md](docs/agents.md#a-seat-of-your-own)).
- Vein Desktop has a stage: up to six apps that `vein dev` runs, live beside each other in one window, with the mouse and the keys, also
  several checkouts of one project. One that crashes leaves the others standing and is started again with a button. One can be made
  large. Where a project has several apps, each can take the other's place there by its name. Who else works in an app with `vein do --seat` is listed beside it, and what they see can be looked at.
- Vein Desktop shows the agents at work: everybody with a seat in any app that `vein dev` runs on this Mac, side by side and live, each
  with what they look at and what was saved there last. They come and go by themselves. One can be made large, or an app of
  your own opened at the same place beside it.
- `beside.look` tells who works in an app that is not shown, `beside.Seat.worked` when they last did something, and `vein ps --json`
  which files were saved last (`saved`, `saved_at`), and since when the version on screen is there (`shown_at`).
- `"helper": "shop.desk.main"` in app.json: a program of the project that `vein dev` builds, runs beside the app, starts again when it
  ends, and ends with the session ([agents.md](docs/agents.md#a-helper-beside-the-app)).
- `vein do` acts on the version saved last: it waits until that is on screen. When a save did not build, every answer says so with the
  time of the version that still shows, and no picture or film is taken of it unless `--old` asks for one. `vein session settled` only
  waits. Vein Desktop says over such a picture how old it is. A package that is refused counts too, and no longer goes unsaid in `vein ps`.
- `application.About.project` is the folder that `vein dev` opened a Mac app from, so that each checkout finds its own helper.
- Two apps of one project can be opened at the same moment: the second waits for the first one's build, where Xcode refused it with
  "database is locked".
- `vein ps --all` finds the other git checkouts of a project by itself, and with `--json` says each project's `title` and `branch` and
  each app's `name`.
- `vein do` without `--seat` says that it needs one when the app runs without a window, where it said only that it takes no request.
- `pub fn App.offers` says what an app can show by itself, each with its address. `vein do offers` lists it, and Vein Desktop beside the app.
- A fresh checkout whose plugins or other packages fetch from git builds at once. Only what an app itself asked for was asked for, and
  the fetch was refused.
- `Cmds.for_inside` and `Cmds.takes_over`: an app that holds another calls a function of that one, which may ask for timers and calls
  as its `on` does. `"stage"` in app.json names the app of a project that Vein Desktop puts on its stage.
- `seats.live` with `held: true` puts a seat into the hand of whoever looks at it: mouse, wheel and keys go there, and what `vein do` asks to do
  in it waits until it is given back.
- A tool of `toolbox` that a client calls with a flag the command line writes as `--name` gets it so in `Call.argv`. It was
  refused as a word too many.
- `vein dev` tells macOS that a Mac app changed before it opens it, so that the Dock shows a new icon and not the first it ever saw.
- With two `vein dev` on one folder of shaders, both apps show a saved shader. The second one thought it the same as before.
- On newer versions of macOS a window with `"bar": "clear"` takes clicks in its top row again: the system's empty title bar lay
  over it and kept them all.
- `VEIN_BEHIND=1 vein dev APP mac` opens the app behind the windows that are there. An app that is opened again after a
  change to Swift stays behind too, when it was not the one in front.
- A Mac app that `vein dev` runs reads the shapes of its doors anew when they are saved, a second after the last of them was written and without a
  build ([door.md](docs/design/door.md)).
- Beside such an app `vein dev` waits until shapes that are written one after another are all there, and takes them at once.
- After a restart by `vein dev`, a Mac or iOS app with several moving pictures (`live:`) shows all of them again. Before, only the
  last one came back when its size was as before.
- `vein do keep NAME "what it shows"` keeps all that a running app saves, in `kept/` of the project, with a small picture and
  the commits of its code. `vein do restore NAME` opens the app anew with it, and `vein do restore before` goes back. `vein do
  kept` lists them. Secrets are emptied first. Over MCP too
  ([agents.md](docs/agents.md#keeping-a-state-and-coming-back-to-it)).
- On iPhone, iPad and Mac a plugin can do an app's long work on a thread of its own: the app says `pub fn aside(ticket: u64)`
  ([plugins.md](docs/plugins.md#work-beside-the-drawing)). An app without it has the bridge it had.
- Tests of an app whose doors name many files run up to three times quicker: the test phone looked each name up one by one in every frame.
- A redirect to another server now takes only the headers that are nobody's secret along (`Accept`, `Content-Type`
  and the like, listed in [device.md](docs/device.md#asking-a-server)): `Authorization`, `Cookie` and a header of the app's own
  such as `x-api-key` stay behind. A file path stays in the folder it names, so `../` out of it reaches nothing
  outside the app's folder, on iPhone and Android alike. `vein upgrade` fetches only over https, and an app's
  `"bundle"` in `app.json` is refused unless each part begins with a letter and holds only letters, digits, `_` and `-`.
- A finger that lands just beside a small button presses it again, also inside scrolling and turned views; this had been lost
  in a merge. A new app made with `vein new` builds at once: the toolbox is only fetched for an app that names it, itself or by a plugin.
  On Android the painter now counts the time it waits for the screen apart from the time it works.
- One table of tools (`toolbox`, in `pkg/toolbox`) now reads as the command line, its help and MCP at once, on Blood's own
  `mcp` package, which speaks the protocol of 2025-06-18, 2025-11-25 and 2026-07-28 alike. `vein mcp` serves through it, and
  setting a client up (`vein mcp --install`) is the same code for every program. A tool asked the gone way (`open`, `holds`)
  over MCP is now told there is no such tool; on the command line it still says what to write instead.
- A door on Mac and iPhone knows the front of a triangle from its back in every draw, as the web does. A shader that asks for `front_facing` had it
  the wrong way round in a draw without `cull_back`, until one with it had come before.
- Every package now says in its `package.blood` what it may use of the system: `caps: []` for the framework's packages,
  checked by the compiler, and the tool and apps name theirs. A component or plugin that reaches for files, the network, the
  clock or the environment is refused when the workspace is checked.
- Guards for colour and speed: `scripts/check/colors.sh` counts colours typed instead of named from the tokens,
  `scripts/check/deep.sh` runs the byte-, text- and layout-heavy tests under the sanitizers, and `bench/baseline.tsv`
  keeps what a frame costs. The small sums every part makes each frame carry `@budget(max_heap_allocs: 0)`.
- The tool holds no power of the system itself: `cli/start` is its beginning and hands on files, network, programs and clock,
  and each function of `cli` says in `needs` which of them it was given.
- `ui.Door.clock` gives the shaders of a door a clock of your own: a world that is stopped, slowed or wound back.
- `cmds.hand(mut s.shop, m, wrap)` has an app inside yours take its message, as `View.scope` draws it.
- `View.scope` keeps what Vein adds to a view: plates and crosses painted by hand, doors and sheets were missing in an app drawn inside another.
- `vein do` on a screen that never rests, such as a game: it waits five seconds for that once, and then no longer than 0.6 for each step.
- `"holds": "shop"` in `app.json`: an app with the app `shop` inside it has that one's files under the names they have there. For a workbench
  around your app ([testing.md](docs/testing.md#a-workbench-around-your-app)).
- Shaders in Blood: a `.blood` file with a `/// @fragment` in a folder called `shader` becomes `NAME_shader()` in the shaders.gen.blood
  beside that folder. Pieces that shaders share are plain Blood files there, also those of a package you depend on, by their full name
  (`leaf.shader.half(x)`); they run on the CPU in your tests like any other code. The compiler is bgpu, a package in Blood: nothing is
  fetched, a mistake names its file and line, and eighteen large shaders take a tenth of a second. What comes out is about half as long.
- Shadows in a door: `ui.Draw { casts: 1024u32 }` paints what the light sees, and the door's other draws ask it whether something is
  nearer the light than they are ([door.md](docs/design/door.md#shadows)). It is painted again only when what casts changes, not when the ground is dragged.
- `ui.MouseHand { option_turns: true }`: a drag with Option (Alt on others) turns tilted ground, past what lies on it. For
  trackpads, which have no wheel to press.
- Q turns ground the way Shift and the left arrow do, and E the other way: they were the wrong way round.
- `vein check` throws away a store of answers that no longer keeps any, as after a check that was cut off. A large game was checked
  from nothing at every save because of one: 8.6 seconds, and 0.6 to 1.0 with a store that remembers.
- A look of your own that lives: `vein.moves(n)` in `theme.parts` or `PressSpec.painter` has `App.paint` called by the clock, told how
  far the part is pressed and how long ago the finger and the mouse came and went (`p.touched`, `p.let_go`, `p.pointed`), with no `draw`.
  `p.quiet(secs)` says when all of it has arrived. For a glow from the finger, a glint along an edge, sparks as a button is let go.
- `s.paint(mut v, e, painter, index)` draws one look under anything of `vein.bare`: a press, a place of a choice, a step, a switch.
- `vein.bare.PressSpec` has `sinks`, `painter`, `index` and `refused`: one that is refused shakes its head and still sends, so that the app
  can say why. `vein.shakes(mut v, name, no)` does the same for any box, as `vein.code_field` does for a wrong code.
- `StepSpec` has `less` and `more`: what a screen reader says for the two steps, in your own words.
- `vein lint` says what works but could be better in your own code: copies nobody needs, names nothing reads, failures that are
  dropped. It is Blood's own linter, kept to the packages that are yours. About 350 needless copies went out of Vein with it.
- `vein test --release` runs tests built as released. One of a large game takes 7 seconds after a change in place of 45.
- A list that lies over ground held by `zoom_by_fingers` scrolls by a finger. The ground under it took the drag, so a tall card over a map could
  only be scrolled by a wheel.
- A sideways list (`vein.side_scroll`, `vein.scroll_row`, `vein.bare.strip`) follows a finger by painting alone. It drew the app again for
  every picture before, which was felt where a heavy screen stands behind it. Strips that share a place, and a table's columns, still draw.
- `v.glides(slide, how, per, low, high)` lets a drag over a box move a `v.glider(name, start)` between two ends, and lets it run out, with no
  `draw`: for lists, dials and strips of your own.
- `vein check` takes an app's own function before one of the same name in a package, and no longer warns of icons that are none.
- Two fingers on a trackpad zoom what `zoom_by_fingers` holds also where the mouse draws a frame. They were taken for a drag, and
  the browser magnified its page instead.
- `"page_zoom": false` in app.json, for a map or a game on the web: a pinch over a button zooms what is in the middle of the page and
  never the page itself, so nothing that floats over the picture moves or blurs. Command or Ctrl with + and - do the same.
- Built with Blood 0.0.26, and the engine has its `ui` merged in: a finger that lands on a running list stops it and presses nothing,
  and several messages sent from one `on` are answered before the next `draw`, not with a `draw` between each.
- `vein dev` sees what is saved in a folder called `build` that is part of an app's code, such as `app/build/`. Only the `build` beside a
  app or at the top of a project, which `vein` writes itself, is passed over; a package of your own, or a plugin, may have one with code.
- `ui.MouseHand { still: true }` keeps what `zoom_by_fingers` holds where the app puts it: no finger, wheel or key moves a
  picture in the background.
- `v.arrived()` says how many of the files that the pictures and doors on the screen are made of are here, and how many
  there are: an opening can show how far it has truly come, and give way only once all of its picture stands.
- `"launch_share"` in app.json is how many hundredths of the web's launch bar the page fills, for an app that goes on with
  a bar of its own in the same place. That bar keeps clear of the launch picture in a low window.
- `application.frame_meter` stands at the lower left, 104 points above the bottom's safe area, on the web as on
  Apple devices, so it never lies over what an app puts at the top of its page.
- On the web, the page is never empty while an app loads: index.html itself stands on the launch ground with the
  launch picture (a `launch.webp` beside app.json when there is one, preloaded with the page), and under it a thin
  bar grows with the real share of bytes loaded. `"launch_bar"` in app.json colours the bar. The shell fades away
  softly when the app's first picture stands.
- A menu over a moving world costs what the menu costs. On an iPhone and a Mac, as on the web, a door with `depth` or
  `coarser` keeps its picture while nothing about it changed: a sheet that slides, or a list that scrolls, over one that says
  `holds` no longer paints the world behind it for each frame. A door that holds and asks for fewer than 50 frames a second
  is painted that often and no more, also beside a quick one and under something that moves at the pace of the screen.
- `theme.size.sheet_behind = 1.0` leaves the page behind a sheet entirely as it is, its corners too. A page that is dear to
  paint is then not painted for every picture of a sheet's way.
- `cmds.unseen()` says that a message changed nothing the screen shows: one that a timer or the phone sent then costs no draw.
  For a timer that looks after sounds, say, or one that only counts.
- What a door is given is told apart from what it has several times faster on every platform.
- The frame meter does not call a picture late that nobody asked for: a world painted 20 times a second behind a sheet reads
  as the pace the screen would have kept.
- No tap gets lost any more when a frame is late. A finger that came down and left while a long frame was drawn was taken
  for one that holds, because a browser draws again before it says that the finger left. A tap, a hold, a drag and a double
  tap are now told apart by the finger's own times, however late they are worked on: a hold waits until frames come in time
  again, and one given too soon is taken back (`.Cancel`).
- A tap is on what the finger came down on. A draw between the two that moved a button, or put something over it, took the
  tap away, or gave it to what lay beneath. A button that is gone by then is not pressed, and nothing else is.
- A redraw takes no press away. When a door's file or a picture had come, the host had all drawn again by saying the
  window's size once more, and that ended the press at hand: on the web a tap was lost just as something new appeared.
- An app's own `system_event` is called in a build too, not only in its tests. So an app can hear that it is left
  (`ui.EV_AWAY`) and change what it keeps before it is saved. One that has a `system_event` says `s.system.follow(mut w, ev)`
  in it, as every example does; without that line its `system` learns nothing.
- A door on the web finds out far sooner that what it is given is what it has: it was compared byte by byte, which took
  half of a frame's work on a map full of people.
- An app whose code lies in folders, `app/saved.blood` say, keeps its state. `App.save`, `App.load`, `App.state` and `App.heard`
  were looked for beside `app.json` only: an app that had moved them started afresh each time, and said nothing.
- `http.socket` on the web takes a path such as `/line`: a socket to the server the page came from.
- `sound.volume` fades a playing sound to another volume, at once or over a number of seconds. On the web a sound whose volume was
  asked for before its file had come did not play at all.
- A mouse's wheel is smooth on a Mac's browser. Its steps run into one movement when they zoom (the way between two takes
  0.42 s, not 0.26 s), a fast turn no longer jumps to the end of what it zooms, and a page runs after the steps, where it
  went from one to the next. A fast turn was at times taken for another kind of wheel.

### Bars over a moving map cost nothing

- Where a map moves the pins on it, only the pins are painted again: the bars, cards and words over them, which are as they
  were in the last frame, come from a finished picture, on an iPhone and on the web. A dragged map took a third less of the
  graphics chip's time in our heaviest app. Nothing is to be declared for it: the painter finds what is still by itself.
- Large pictures on the web are unpacked in a worker and go to the graphics chip in strips of 4 MB a frame. In Safari a
  sheet of 20 MB that came while something moved held the page up for a tenth of a second.
- A door says only what changed from one draw to the next, which is about half as many calls to the browser.

### Doors with many files

- On the web a door reads 24 of its files at once and asks again for one that a busy server turned away. Of some hundred
  asked for together a proxy refused many, and what they show was missing.

### Doors on an iPhone's web keep up

- A door with `coarser` now fits itself to the graphics chip in browsers that do not say how long a frame takes, as none
  does on an iPhone: now and then a frame is watched until the chip is done with it. Before, sharpness was given up step by
  step and then taken back, and a heavy world stuttered for good.
- One late frame in eight is enough to act on, where the chip's time is known and where it is not. It took more than half.

- The first time a door moves by itself on the web no longer waits for a shader: what lays the bars over it is built at the
  start, with the others.

### A moving world costs a phone much less

- While only what is behind a door moves, nothing else is built, shaped or painted: the bars, cards and words over it are
  kept as one finished picture on the graphics chip and laid over the door. On the web nothing is sent to the chip for
  them either.
- A world behind a sheet or an alert goes on at its own pace. It dropped to 30 frames a second or stood still.
- A door with `moving: 60u32` gets 60 frames on a screen of 120 as well, not all 120. Ask for 120 to have every refresh.
- A door with `coarser: true` gives up sharpness only when the graphics chip has too much to do, by the chip's own clock on
  iPhone, Mac and in Chromium. Until now any delay could cost it half its frames for minutes. It is all back in seconds.
- A sharpness that had to be given up again within a quarter of an hour is tried four times as rarely, up to ten minutes, so the
  picture does not go sharp and soft by turns on a busy phone.
- The wheel of a mouse zooms by whole steps in every browser, and does not move the page at the end of the zoom.

- `smooth` finds the edges in a door's finished picture and smooths them there, on the web, iPhone and Mac. A full world
  takes a third less of the chip on the web and an eighth less on iPhone and Mac, and needs less memory. What a shader
  `discard`s gets a soft edge now too.
- One colour over the whole screen under everything else is what the frame is cleared to. It used to be painted.

### Doors cost less on iPhone and Mac

- A door with some hundred draws is written down in about two thirds of the time: records that change with every frame go
  into the same few buffers in turn, and what two draws have in common is said once. Nothing to change in your app.

### The frame meter is out of the way

- `application.frame_meter` lies lower on an iPhone, is less high and lets more through, so that the first rows of an app are seen.

### An update that does not open itself

- `vein run phone --no-open` puts the finished app on an iPhone and leaves it closed. `sim` takes it too.

### Tests

- A test that does not compile no longer stops the other tests of its package: `vein test` runs them and names that one
  as failed, with its file, line and the compiler's words. An unknown name or a missing bracket still stops them all.
- `vein test NAME` of an app runs the tests of the packages in its folder too, and so does `vein test .`. It ran only
  those beside app.json.

### Quick reload

- A changed title of `vein.button`, and words and numbers given to other parts called as `vein.NAME(…)` that share a
  name with a method (`text`, `row`, `picture`, `menu` and their like), are on screen at once. They waited for a build.
- Quick reload no longer goes off where a number stands in a package whose package.blood lists no dependency on `ui`,
  such as one added from a folder.

### A folder added brings its parts

- `vein add ../life` brings the packages inside the folder that are named after it, such as `life.ways`, and
  `vein add life.ways` then adds one. `vein dev` takes what is saved in them like the rest of the folder.

### A package from a folder outside, while `vein dev` runs

- A save in a package added with `vein add ../it` reaches the app like a save in the app: words and numbers at once,
  code, shaders, shader parts and files of its `assets/` as fast as the app's own. Until now they were read only when
  `vein dev` started.

### Less work in every picture

- A screen of many strokes, and a door that draws many things, take less of the processor each time they are drawn.

### A zoom that does not swing

- What is zoomed goes there as one movement, and not as three springs for its size and its place. They came apart where
  a hand took it up on its way and where it springs back from past its end. What is under the pointer or the fingers now
  stays there in every picture, by the wheel, the fingers, the keys and a double tap.
- Tilted ground zoomed with the pointer or the fingers beside it, as where all of it is seen, ran off to the other side.
  It grows about the nearest place of it now.
- Two fingers that spread and twist a little on the way zoomed tilted ground and turned it too, and it swung on when they
  lifted. It turns with them only when they go farther round than apart.
- A finger that came down on ground that still glided made it jump back by a picture's way.
- `ui.Draw.drift`: how much a shader's `numbers` change a second. The light of an hour or the height of a sun then goes on
  in every picture, without a draw and not in steps from one draw to the next.
- On an iPhone with 120 pictures a second, an app that shows some of them and misses others is given 60, all as long as one
  another, and tries for 120 again later.

### Doors

- `application.frame_meter(mut cmds, true)` shows how many pictures a second come, the slowest, how long your app took and a
  bar for each of the last ones, on an iPhone and on the web. The system draws it, so that it slows nothing down.
- A door that `holds` stood still while the hand moved or zoomed the camera of its own world. It stands still for a list
  that scrolls, and goes on under the hand.
- `ui.Door.holds`: while something scrolls, the door's clock stands still, and on the web a door with `depth` or
  `coarser` is then not painted again, so that a list over a world has the chip to itself
  ([docs/design/door.md](docs/design/door.md#standing-still-while-something-else-moves)).
- On the web a door with `depth` or `coarser` whose words, records, numbers and pictures are those of the frame before is
  not painted again, and records written the same as before are not sent to the chip.
- A frame's doors are smaller to hand over: draws with equal `numbers` share one block, records that `fn frame` writes
  the same for two draws of a door go once, and a written draw with no records sends none.
- A door that moves slower than 50 frames a second has as many as it asks for: on a screen of 60, one that asked
  for 30 came about 20 times.

### Shaders

- Shaders can share a part: `#include "light.part.wgsl"` for a file beside the shader, `#include "leaf/light.part.wgsl"`
  for one of a package. A mistake in a part is told with the part's file and line, and `vein dev` makes the shaders
  anew that use a part you save in the project; a package added from a folder outside it is read when `vein dev`
  starts, as its code is ([docs/design/door.md](docs/design/door.md#shaders-written-once)).
- `shaders.gen.blood` keeps a sum of what it was made from. `vein check` and `vein build` say when it is older than a
  shader or a part, and `vein dev` makes it anew.
- `vein shaders` and `vein shaders .` found no shaders, while the same folder by its full path worked.
### Quick reload beside a dependency

- In a project whose app is in a folder of its own, a dependency from git (a `package.lock`) turned quick reload off:
  saved words and numbers waited for a build. They are on screen at once again.
- When quick reload is off, `vein dev` says so in one line, and why.

### Dragging out

- **`vein.liftable` and `vein.bare.liftable`: something lifted and let go elsewhere in the app**, such as a building
  dragged out of a sheet onto the map. What takes it is `View.on_drop` with a kind that begins `"app."`. With
  `aside: true` the sheet gets out of the way and comes back. A keyboard and a screen reader pick it up and put it down.
- A drop target can ask what is over it and where (`View.held_over`), and refuse it (`View.refuse_drop`).
- `ui.Layer.looks`: a `StyleId` made outside means the same in the layer. What is in the hand is drawn with it, so a
  look the app made for the thing is on it there too.
- `ui.Dropped` has `kind`, `x`, `y` and `rect`: also files from outside say where they were let go.
- A new app loads 3 KB more on the web for it, 850 KB in all: the engine that carries is in every app.
### Ground under the hand

- **Keys held drive tilted ground.** W, A, S and D or the arrows move it, Q and E (or Shift with left or right) turn
  it, Shift with a letter is twice as fast, and it picks up speed and runs out without running `draw`. The letters are
  places on the keyboard, so a French one drives with Z, Q, S and D. A key your app binds with `View.key` stays your
  app's, nothing drives while somebody types, and Up and Down stay a box's with `View.arrow_keys`. Before, Shift and an
  arrow turned it 22.5 degrees a press. In a test, `p.key(app, "up")` is a tap, which moves it a step.
- **`v.pan(.ShiftFrame)`**: a frame over a map, where moving comes first. A mouse's plain drag moves what is zoomed and
  Shift draws the frame. `.Frame` draws on a plain drag, as before.
- A drag with Command (Control on others) moves what is zoomed, past what lies on it. A `.Frame` over it keeps that
  drag, with `mods.cmd`, as before.
- **A mouse at an edge moves tilted ground**, for the app that asks: `ui.MouseHand { edges: true }`, the last thing
  `v.zoom_by_fingers` takes. From 56 points in it moves slowly, in the last 12 at full speed; over a bar or a button only
  those 12 count. It waits a moment, and is quiet outside the window, behind another one, under a sheet and while
  somebody types.
- `ui.MouseHand { command_drags: true }`: a drag with Command moves what is zoomed under a `.Frame` too.
- `ui.MouseHand { right_drags: true }`: over tilted ground that turns, the right button drags and the middle one turns.
- The middle of what is seen of tilted ground may go up to a third of a view beside it, so that a zoom near an edge
  keeps the place under the pointer.
- A pointer at rest hears `v.hover()` and `v.pan` again when the zoomed thing has moved under it.
- A Mac's mouse zooms with its wheel in a browser, as other wheels do, and a trackpad still moves.
- Flicked, tilted ground stops sooner, and it gives under two fingers past its edge as under one. A double tap on it
  comes closer step by step rather than all at once. What is zoomed flat, a photo, flicks and double-taps as before.

### Doors

- A tap on a door says which keys were held: `ui.DoorTap.mods`.
- A door with `coarser` now gives up in steps and has them back once the frames are quick again, as when a hot phone has
  cooled: its `smooth` first, then pixels down to `least_dots` a point (new, 1.5 unless you say else), then half the
  frames. Before, it only drew fewer pixels and stayed so.
- A door's depth has 24 bits on the web and Android, where it had 32.
- On the test phone a door with `moving` under 50 now moves: `fn frame` runs that often while time passes. It ran only
  when something else had the screen painted.
- `ui.Draw.blend`: with `blend: false`, a draw of a door with `depth` puts what its shader gives in place of what was
  there. For what is solid everywhere and never discards: a phone then does not paint what it hides.
- A door with many pictures costs less script a frame: each picture's name is worked out once.
- On Android phones that draw with OpenGL, a door that asked for `smooth` had hard edges since 0.5.21. It is smooth
  again.

### The web

- A first visit shows its first picture a little sooner: the page's shaders are linked while the app starts, where it
  waited for them before starting it.
- A door's shaders no longer hold up the page while the browser links them. Where it can say when one is ready
  (Chromium and WebKit can, Firefox cannot), a door is empty for the frames until then, and the rest of the page draws and
  answers meanwhile. A shader that does not compile is now said when a door first draws with it.
- When the file that paints doors did not load or did not run, a page showed an empty box and not a word. It now says
  it as any stop: "Something went wrong." with "Start again", on the page and in the terminal under `vein dev`, and to
  a plugin that listens for `blood-stopped`, as `door.js: TypeError` or the like.
- A file dropped on a page that the browser has no room to keep is left out and said in the console, where the whole
  drop was lost.
- A slip in a plugin's `.js` file left the page as it was launched and not a word. The page now says "Something went
  wrong." with "Start again"; under `vein dev` it names the file and the line, on the page and in the terminal, and
  loads anew when the file is saved. On a Mac `vein check`, `vein build web` and `vein dev web` find a script that does
  not parse before any page is opened, without Node.
- Under `vein dev`, a door's shader that does not compile and a file of `assets/` a door cannot read are now said on
  the page and in the terminal, not only in the browser's console.

### The tool

- `vein test` stopped with "blood: File too large", and said nothing of any test, where a run printed more than 128 MB,
  as the frames of a large scene do. It now takes all of it.
- **`vein check` names a box that says what its call passes by.** A `v.stack` starts its children at its corner, so
  `align`, `justify` and `gap` in its `ui.Box` do nothing, and neither do `align` and `justify` on a `v.scroll`, a
  `v.grid` or a `v.list`. It says where, and what to write instead. The Gallery's lens had one such.

### Packages

- A package may bring files of its own in an `assets/` folder: they go into every app that uses it, under its name, so
  `asset:leaf/grain.png` is `assets/grain.png` of the package `leaf`. An app's font may be one of them, and the package's
  licences go into the app's. See [files of its own](docs/plugins.md#files-of-its-own).

## 0.5.23

### `vein dev web` and code that does not link

- After other builds on your computer had pruned Blood's cache, `vein dev web` said the app was running, could not link
  it (`wasm-ld: error: cannot open …`) and went on with the old app, also after a restart. What is gone is now made again.
- Code that does not link for another reason is said in the terminal and on the page, as a mistake in the code is, and no
  line calls it running or built.

## 0.5.22

### Painted parts

- A painter is told the size a box is shown at. A painted frame on a sheet with two heights was drawn as wide and as
  high as at full while the sheet stood at half, so its right side and its foot were cut off. It is painted again as
  `View.follow` widens, narrows or raises the box, without `draw`.

## 0.5.21

### A door that costs less

- **`ui.Door.dots`: at most so many pixels to a point.** `dots: 2.0` paints a door with no more than that from its first
  frame on, on a phone whose screen has three. It may ask for less than `coarser` goes down to.
- In a browser, a door of many draws takes about half the script it took a frame: numbers that are the same as the draw
  before them are sent to the chip once, and how its buffers are read is said once and kept.

### The web

- A built web app asks your server for its page at every visit. On a host that sends no `Cache-Control`, or GitHub Pages
  within its ten minutes, the first visit after a deploy showed the old build. At an address, or with a `?`, it asks for
  your front page too, without cookies. At the front page your server's log no longer says which other site a returning
  visitor came from (`document.referrer` still does), and `SameSite=Strict` cookies now go with such a visit.

## 0.5.19

### To change in your app

- On the page of a `form` or a `navigation`, and of a `split_view` or a `sidebar_view`, `v.width()` is the page's column
  with a phone's gap at each side. Where you mean the window, such as `v.width() >= 700.0` to lay two things side by
  side, ask `v.window().w`. On a phone nothing changes, save that a phone lying down no longer counts what its camera
  covers. What runs on past the column to the window's sides asks `v.full_width()`.
  `e.margin(v.width())` inside a page on a desk now gives 24 where it gave 32. Above and under a sidebar's places
  (`.Top`, `.Foot`, and `.Places` of `vein.bare.sidebar`), in its column and in its drawer, it is the sidebar's width.

### Large windows

- **What is laid out by `v.width()` stays inside its page.** In a large window a page is held to a column, but
  `v.width()` answered with the window there, so a row of days or of keys sized on a phone ran past its card and was
  cut off.

## 0.5.18

### Pinned buttons

- Two quick taps on a button that `View.pin` holds over something zoomed, or beside it within its reach, press it
  twice and no longer zoom what is under it.

## 0.5.17

The versions from 0.4.18 to 0.5.16 were not released by themselves: this one brings all that stands under them below, with what
they ask you to change.

### A tap beside a small button

- A tap or a click that a small button takes from a little beside it now presses that button and nothing else. What lay
  under the point heard it too: `v.tap()`, `v.tap_over()` and the double tap of `View.zoom_by_fingers`.
- A tap just beside a slider or a divider no longer steps the slider or puts the divider back to its first size.

### The test phone

- `p.pictures_drawn()` is how many pictures the frame on screen draws.

## 0.5.16

### No more empty boxes where an icon should be

- A name written `apple|android` or `apple|android|web` in the call, as in `v.system_symbol` or `vein.icon_button`,
  reaches the Android and web builds as the same name in `vein.Icon` does. It drew an empty box there.
- `vein check` says which icons have nothing to draw them, one line for each name with file, line and what to write,
  and what only the web lacks in one line for the app. `vein build` and `vein dev` say file and line too. A name put
  together while running is said once in the console, on iPhone and Mac now too.
- Building or developing one app says nothing about another's icons, and the share screen's are now read.
- What takes an icon is read from your code: a parameter or field called `symbol` or ending in `_symbol`. Your own
  functions count.

## 0.5.15

### Screen readers

- An iPhone or Mac app makes what a screen reader is told only once something asks for it: VoiceOver, Switch Control,
  Voice Control, Full Keyboard Access, a UI test or any other outside reader. Until then a scroll or a moving sheet no
  longer spends 0.07 to 0.33 ms of each frame on it, and what asks gets the screen as it is at that moment.

## 0.5.14

### Behaviour without a look

- `vein.bare.tooltip`: what comes by a control, drawn by you, with Vein's timing, placement, keyboard, held finger and
  screen reader words. `vein.tooltip` is made of it.
- `vein.bare.tree`: folders and files whose lines you draw, with the opening, the arrows, carrying, renaming and screen
  reader actions of `vein.editable_tree`, which is made of it now, as `vein.tree` is. `vein.TreeSpec` has `row`, how
  high a line is.
- `board.bare.columns`: cards carried between columns whose heads, cards and dots you draw. `board.columns` is made of
  it.
- `vein.bare.palette`: the searching, keys and further lists of `vein.palette` around a panel and rows you draw.
  `vein.palette` is made of it, and the mouse now takes the choice in a narrow window too.

## 0.5.13

### Doors and pinching

- `View.zoom_by_fingers` with a `tilt` is ground seen at so many degrees from straight down: two fingers, the right
  mouse button or Shift with an arrow turn it all the way round. `door_on_screen` in a door's shader takes a place with
  its height above the ground, and `ui.DoorView.turn` says how it is turned
  (`docs/design/door.md`, "Ground seen at a tilt").
- `View.pin` holds a box over a place of what `View.zoom_by_fingers` moves, such as a name on a map: it goes along
  without `draw`, keeps its size and stays upright.

## 0.5.12

### Doors and pinching

- `ui.Draw.sheer`: in a door with `depth`, what is nearer hides such a draw and it hides nothing itself, for shadows,
  smoke and other see-through things (`docs/design/door.md`).
- A finger that stays when the other of a pinch lifts goes on dragging what is zoomed
  (`View.zoom_by_fingers`, `vein.zoomable`, `vein.viewer`). It did nothing until it lifted too.

## 0.5.11

### To change in your app

- Only a right-to-left app that swaps a `.leading` and a `.trailing` icon itself: take the swap out. They are mirrored
  now, so it would turn them back.

### The keyboard in long lists

- A row that has the keyboard keeps it, however far the page is scrolled, in `vein.lazy_section`, `vein.lazy_grid` and a
  long markdown text too. In markdown the next Tab began again at the first task box or link on the screen.
- `v.lazy_keyed` is `v.lazy` for rows keyed by ids of your own, which keep what they have going when rows before them
  come or go.

### The sidebar's button, right to left

- The button of a `sidebar_view` shows the sidebar at the side it is at. It showed it at the left also right to left,
  where it stands at the right. Its symbol is `sidebar.leading` now (`SidebarSpec.button_symbol`), and Android and the
  web draw it with what they have for `sidebar.left`, your own drawing of that included.
- An icon whose name ends in `.leading` or `.trailing` is mirrored right to left, as one that ends in `.backward` or
  `.forward` is. A `button_symbol` of yours that says `sidebar.left` means that side, and stays.

## 0.5.10

### To change in your app

- Only a right-to-left app that swaps a `.backward` and a `.forward` icon itself: take the swap out. They are mirrored
  now, so it would turn them back.

### Arrows, right to left

- Right to left, an icon whose name ends in `.backward` or `.forward` is drawn mirrored, on iPhone, Mac, Android and
  the web. The back button, the breadcrumb, the page numbers, the tree, the month arrows of a date picker and the undo
  key of the Markdown editor point the right way, as does the drawn arrow of a shut `accordion` or of a row that
  opens (`ends: .Open`).
- If you draw a back or an on arrow of your own with `chevron.left` or `chevron.right`, name it `chevron.backward` or
  `chevron.forward`, and it follows too.

## 0.5.9

### Right to left

- `board.columns` starts its columns at the right. Only the first was on screen, on a wide screen as on a phone: the
  others were placed past the right edge. A swipe to the right, or a card held at the left side, brings the next column,
  and Option with the left arrow moves a card on to it. `vein.page_pan` takes `mirrored` for pages you lay from the right
  yourself.
- In `vein.table` a column of numbers stands under its head: its cells, a number being typed and a list's sum are at the
  left end, as the head was.
- "Move left" and "Move right" in a column's menu say the side the column goes to, and on a row's cells the left arrow
  goes to the cell on the left.

### The web

- What is flung right after being dragged glides at its pace from the first step: the first five or so came out up to
  1.4 ms of travel short.
- Back pressed while a web app is still loading, such as right after a reload, is kept when it leads to the site's own
  address: an app that saves where it was showed that again instead of the first page.

## 0.5.8

### To change in your app

- `vein.SidebarTap` has a new case, `.Width(f32)`: how wide a drag or a key left the sidebar. `s.side.follow(t)` takes
  it. Only an app that matches every `SidebarTap` itself has to add it: `.Width(width) => s.side.width = width`.

### The width of a sidebar

- The width of a `sidebar_view` (`vein.bare.sidebar`) is your app's now, in `vein.Sidebar.width`, so that it can be
  saved and set. It counts as `SidebarSpec.width` does, before larger text grows it, and is sent once, when a drag ends.
  It was kept by the drawing, and gone at the next start.
- The arrow keys and a screen reader move the edge, which only a finger or the mouse could. Tab comes to it after the
  places, a screen reader says "220 of 360", and Return puts the width back as the spec has it.
- `vein.sidebar_step` gives `.Width` for a drag that ended (`.Sized`) and did not close the sidebar, where it gave
  nothing.

## 0.5.7

### The edges of a split view, with the keys

- The arrow keys and a screen reader move the edges between the columns of a `split_view` (`vein.bare.split`), which only
  a finger or the mouse could. Tab comes to an edge after the column it ends, the line lights while the keys are on it,
  a screen reader says how wide the column is, "300 of 540", and Return puts it back as the spec has it.

## 0.5.6

### To change in your app

- **`vein shaders` refuses three things in a `.wgsl` that it took and drew wrong**, and says the file, the line and what to
  write. Fields of a record or of the shape numbered in another order than they stand (the bytes follow the order they
  stand in): write them in the order your bytes come, numbered upward. Two structs in `vs` with neither named `shape` (the
  second was read as more of the record): name the vertex's `shape`, or make the two one struct. An argument of `vs` with
  a `@location` of its own, in no struct (no bytes were read for it): put it into the record's struct. What it took
  rightly comes out as before, and a `shaders.gen.blood` you have goes on working.

## 0.5.5

### The keyboard in long lists

- Scrolled far from the row that has the keyboard, the arrows and Tab go on from that row: it lost the keyboard when it
  went out of sight, and the next arrow began again at the first row. So in `vein.list` and in a `v.lazy`.

### Screen readers

- A Mac app says whether a switch or a checkbox is on, and in the single-line field you type in where the caret is and
  what is selected, which a screen reader can also set.

## 0.5.4

### To change in your app

- Only a right-to-left app that moves something of its own by `p.at` of `vein.bare.pages`, or gave its pages in turned
  order to make them read from the right: the pages now lie from the right themselves. Mirror what follows them, and
  give them in their own order.

### Right to left

- The next page of `vein.pager`, `vein.carousel`, `vein.bare.pages` and the month of `vein.date_picker` lies to the
  left, and a finger going right brings it, as in Photos; a sideways wheel, the arrow keys and the arrows of a pager go
  the same way. With a `peek`, the first page stood against the right edge with nothing beside it. Pages that an
  ordinary wheel turns (`wheel_turns`) are as before, and `vein.page_pan` leaves your own pages where you put them.
- The line a finger carries in a tree rides to the left of the finger, not to its right.
- The Copy button over a selection stands under the start of the line, and the menu of a row's choice (`ends: .Menu`)
  opens at the choice. Both were placed as for left to right.

## 0.5.3

### Back, right to left

- Right to left, the swipe back of `navigation_stack`, of a narrow `split_view` and of `vein.steps` comes from the right
  edge, and the screens move that way. It was pulled from the left, against the way the pages read. A page under
  Android's back gesture moves that way too, from whichever edge the gesture comes.
- Right to left, the panel beside a `sidebar_view` is round where it meets the sidebar, not on its far side.
- In tests, `p.back` goes back as Android's gesture does, so that no row under the finger takes it.

## 0.5.2

### Screen readers

- Blood's calls work on iPhone, Android and the web: `View.describe_live_polite` (what a part says is spoken when it
  changes), `View.request_a11y_focus`, `View.describe_traversal` and `View.describe_range` (spoken as a percentage
  where nothing else is said of the value; `View.adjusts` is still what makes a part go up and down).
- Android says a picture as a picture, no longer as something that is not checked, and a double tap presses a radio
  button or a checkbox.

## 0.5.1

### The keyboard in long tables

- The arrows keep the keyboard as they go down past the foot of the screen, in `vein.table` and in a table of your own
  with `vein.bare.table_row`: it was lost after some twenty rows, and the keys then did nothing. So does any box of
  yours that asks for the keyboard with `v.takes_focus()` while `v.reveal` is still to bring it into sight.
- A `vein.table` whose app never calls `Table.changed` shows the right sum after a tap too: it went on showing the one
  of that tap when a row changed. The docs say what such a column costs until `Table.changed` is called: every row, at every draw.

## 0.5.0

### To change in your app

- **Blood 0.0.24: its springs are a package of their own, `motion`.** Write `motion.SETTLE`, `motion.Token` and
  `motion.Spring` where you wrote `ui.motion.…`; your package.blood needs nothing new. `ui.motion.FLING`, `Track`,
  `Curve` and `Clock` stay where they were.
- **The sensors plugin is called `sensors`.** It was `motion`, which is now the springs. In package.blood the dep
  `motion` becomes `sensors` (and `motion.fake` becomes `sensors.fake`), and in your code `motion.watch(…)` becomes
  `sensors.watch(…)`, and the same for its other calls and types. The compiler's error is followed by the line to write.
- A package of your own called `motion`, `color` or `gpu` needs another name: Blood's `ui` now comes with those.
- `ui.srgb_u8_to_linear` is `color.from_srgb_u8`. `ui.canvas.Time`, `sample_uniform` and `sample_stops` are gone,
  as Blood took them out.
- Blood's compiler is stricter about values it borrows. Two shapes of your own code may now be refused: a `body` block
  you were handed, called in a loop inside a block that itself runs in a loop (`call_aliases`: declare those boxes
  with `v.open_col_ix(i, box)` and `v.end(group)` in the loop instead of a block), and a value kept from borrowed
  state while you change that state (`view_escapes`: add `.clone()`).
- `vein add motion` now says to add `sensors`.

## 0.4.21

### To change in your app

- Only a right-to-left app that places a box of its own by the window's coordinates, in a layer of its own (by
  `o.from`, `Stands.from` or a finger): that box is now mirrored. Give it `direction: .LeftToRight`, and what is in it
  `.RightToLeft`.

### Right to left

- What opens over a page reads the way the place that asked for it does: menus and held menus, the command palette,
  toasts, the photo viewer, a table's column menus, the keys over a selection, what is carried in a tree or a board, the
  bar over the tabs, and layers of your own (`vein.bare.layer`, `View.present`). Most of them stayed left to right.
- The keys of a shortcut (`vein.key_hint`) are read from the left, ⌘N, on a page and in the palette. Their tray turned
  them about.

## 0.4.20

- A date such as 2026-12-25 beside digits of one width is measured with the wider hyphens it is drawn with: on a test
  phone, and in the first moment on a real one, a narrow row cut its end off.
- A door inside a `v.memo`, its bytes declared with `View.held`, stayed empty after the screen had lost what it kept,
  as with a lost graphics context. The memos are dropped then, and `draw` brings the bytes again.
- A draw stayed empty when `View.held` left out bytes that the screen held under another use: indices whose bytes were
  also records or a shape, or `written` records that another draw keeps.

### A door drawn coarser

- `ui.Door { coarser: true }` lets the engine draw that door with fewer pixels than the screen has, and stretch it over
  its box, when its frames come too slowly. What lies over the door stays sharp. Off by default
  ([design](docs/design/door.md)).

## 0.4.19

### Controls without a look

- `vein.bare.table_head` and `vein.bare.table_row` are the heads and rows of a table you draw, with its sorting, its
  choosing, its keys and what a screen reader hears, and `Table.at_cell` says which cell the keys are on. `vein.table`
  is made of them, and looks and answers as before.

## 0.4.18

### Columns without a look

- `vein.bare.split` and `vein.bare.sidebar`: what `vein.split_view` and `vein.sidebar_view` do, with every box drawn by
  you. Their blocks are asked for a `vein.bare.SplitPart` and a `vein.bare.SidebarPart`. Both of Vein's are made of them
  and look as before.
- Right to left, the drawer of a `sidebar_view` is pulled from the right edge, put away to the right and moves that
  way. It could not be pulled out at all. `ui.Pan.EdgeRight` is such a swipe for a component of yours.

## 0.4.17

### The keyboard in long lists

- Up on the first row of a long list, and Down on its last, go to the other end: they went to the last or first row that
  happened to be drawn. Tab from the last row of a long `vein.list` goes on to its first in the same way.
- Where the arrows move the keyboard from button to button (`View.arrow_keys`, so lists, menus and the like), Home and
  End go to the first and the last. A key your app binds is still the app's.

### Tests

- `p.insert` into a one-line field of your app types at the caret, as its doc said: it replaced all the field held. A
  test that counted on that wants `p.write`. A recorded test played on a running app types the same way.

## 0.4.16

### The web

- A web app with a font family of its own draws its first words once: Chromium drew all of them a second time when
  the face for its digits of one width turned up, after the first frame.

### Sheets

- A sheet that stands off the foot of the screen, such as a `.Fit` or half-height one, has 16 points less under its
  last content: a margin stood there on top of the room for the home indicator or Android's bar, and counts towards it
  now.

### Android

- With three buttons for going back and home, their strip is dimmed with the page while a sheet, an alert or a menu dims
  it, and a sheet goes on through it in its own color and shape. It kept the app's ground, a light band below a
  darkened page.

### Tests

- On a test phone lying down, `p.scroll` did nothing and `p.scroll_to` could not reach what was further down: the wheel
  was turned below the screen.

## 0.4.15

- **`vein check` says each mistake once, in plainer words**: a method that does not exist comes with the nearest one that
  does, and a call with too many or too few arguments with the function's first line. An app whose tests do not compile
  is no longer marked ✓.
- `vein new` says which starter it used, and `vein new --help` which one it takes by itself.

## 0.4.14

- **`vein shaders [FOLDER]` writes `shaders.gen.blood` from your `.wgsl` files**, and `vein dev` does it when one is
  saved. The translator, bnaga, is downloaded and built the first time. `scripts/shaders.mjs` is gone: no node, and no
  bnaga of your own.
- `vein blood ARGS` runs the Blood compiler that Vein builds with, for a package with an entry that is no app.

## 0.4.13

### Controls without a look

- New: `vein.bare.pages`, one page at a time out of several with marks of your own, for a viewer of photos, the first
  pages of an app or a strip of pictures. `vein.pager`, `vein.carousel`, `vein.page_pan` and the months of
  `vein.date_picker` are made of it.

### Pages, wheels and screen readers

- A screen reader comes to every page of a `pager` and every card of a `carousel`, and they follow. It found only the
  first card of a carousel whose cards fill its width.
- A sideways wheel (tilted, or with Shift) moves a scroll row and a swiped row by its first notch, where one notch alone
  did nothing, and turns a page. iPad, Mac and Android did not pass it on at all.
- Two fingers on a trackpad turn one page a push, and the pages no longer run far past it while they glide.
- A sideways wheel turns the months of `date_picker`; an ordinary one scrolls the page it is on, as before.
- For parts of your own: `View.turns_by_wheel` (a notch turns a box as a flick would, told as a pan with
  `PanEvent.notch`) and `View.reads_out_of_sight` (what a clip hides stays in a screen reader's tree).
- In tests, `p.reader_on(mut app, "Card 3")` is a screen reader coming to a thing, on the screen or not.

## 0.4.12

- **Digits of one width in a family of your own are the ones the font has for that.** A browser drew the plain digits
  set apart, which with Inter are 3% narrower than what a phone draws, and a test counted those. Now a browser draws
  the phone's, and a test counts them (`ui.Font.tabular`).

### The bar over the tabs

- Right to left, what stands on a `bottom_accessory`'s bar is laid right to left too. It stayed left to right.

## 0.4.11

### Controls without a look

- `vein.bare.shortcut` presses by keys, "cmd+s", as `vein.commands` and a menu's lines do, and
  `vein.bare.ListSpec { ticks: true }` has a screen reader hear of lines of your own that they can be ticked.
  `vein.menu`, `vein.split_button` and `vein.commands` are made of these, and look and answer as before.
- `vein.bare.progress` is a progress bar of your own. `vein.progress_view` is made of it, and a screen reader now hears
  how far one is: it heard the label and no percent.
- `vein.color_panel`'s strips are `vein.bare.range`s: a finger that goes up or down on one now scrolls the page.
  `vein.bare.RangeSpec` takes `by`, a key's step for a range without steps.
- Right to left, `color_panel` showed no rings and its hues were cut apart.

## 0.4.10

- **A box of your own that is to lie over an open sheet asks for it**, with `ui.Style { overlay: true }`. The docs of
  `here` said that declaring it after the sheet was enough, which it never was.

### `vein dev`

- With more than one page or device open, the line of a save names the one that answered (browser and size, or the
  phone's name), and one that has not taken the newest code after 5 seconds is named, and again when it has. It said
  "on screen" for another page while yours ran old code.

### The tool

- The "open LINK" step of `vein measure` opens the app's page, as a tapped link does. It told only the plugins, so the
  app stayed where it was and nothing said so. A link that changes nothing on the screen now stops the run.
- A page in the browser that was covered while it called itself visible could stay with old code under `vein dev`, and
  the terminal said the new code was on screen.

### Your own shaders

- `ui.Kept.of` names bytes eight at a time, so large records that change cost a frame less.

## 0.4.9

### Controls without a look

- The arrow keys go from row to row of a `vein.list`, and `vein.tree` has Home and End too (`TreeTap.To`, an arm more
  for a `match` of your own on `TreeTap`). `vein.bare.line_keys` gives those keys to lines of your own, and
  `vein.bare.carry_row` carries a row of a long list.
- A disabled `find_field` could still be typed in and cleared, and a disabled tree took the keys: now neither does.
- The names `chat.mention_field` offers are `vein.bare.lines`, so a screen reader hears each one's place.

### Your own shaders

- **A shape from a file.** `ui.Kept.asset("hull.vertices")` is a file of your app's `assets/` as a door's shape,
  indices or records: raw little-endian bytes, read by the screen and never by your app, on iPhone, Mac, Android and the
  web. `vein test` fails over a name that is not there ([door.md](docs/design/door.md#a-shape-from-a-file)).

### The tool

- The first rebuild of a web app after a clean one (a fresh clone, or `.vein` deleted) checked the whole app again. It
  does so no longer: after one changed word, a new app's `vein build web` takes 8 s on a GitHub machine and `vein run
  web` 2 s. The 18.8 s, 10.3 s and 10 s in the notes below had that check in them.
- `vein dev` sees a saved file under `assets/` whatever it is called, not only pictures, fonts and code.
- What `vein build web` says a first visit loads leaves out the files of `assets/` that are no fonts, and now says so.

## 0.4.8

### Headers, corners and spacing

- A sheet's head (`vein.bare.layer`'s `covers`) is made of `View.covers`: a mouse or a finger moving over it no longer
  runs `draw`. In a container that called `View.keeps_focus`, a finger on a `View.covers` box leaves the keyboard.
- A `button` in a bar, such as a sheet's Cancel and Done, has the corners of the keys beside it. It had those of a
  button on the page. An app's own `only(.Button, ...)` radius still holds.
- A `scroll_row` may be as high as what shows in it: what is touched and seen stands a finger high about that. Give a
  row of chips `e.pt(e.theme.size.chip_h)` and it stands as far from the field over it as the parts of a page stand
  from each other. A row given 44 looks as before.
- Right to left, a drag on the edge of a `split_view`'s column or of a sidebar goes the way the finger does. It went
  the other way.

## 0.4.7

### To change in your app

- A lone card at the end of a row of a `board` fills the row only in a grid of two columns, such as a phone's. In a wider
  grid it keeps its width now: give it `wide: true` or `across` where it should be wider.

### Look and layout

- An empty state (`content_unavailable`) on a page stands in the middle of what is left of it, with what is declared
  after it, such as a retry button. Where nothing is left it follows what is over it. `v.middles_rest()` does the same
  for boxes of your own. The browser's two error pages draw their button with the words.

### Docs

- The 221 code samples in the guides for components, lists, styling, behaviour and the device were compiled, for the
  first time. Sixteen did not, and are corrected.

## 0.4.6

### Text fields on the web

- In a one-line field, an editing shortcut let go of at once, such as Ctrl+Left or Ctrl+A (Option+Left or Cmd+A on a
  Mac), could be undone as the keys came up: the caret or the selection went back to where it had been.

### Tests

- A test phone has an iPhone's editing keys on whatever computer the test runs, where it had those of that computer, so
  a test of Command or Option and an arrow passed on a Mac and failed on Linux. `p.pc_keys()` gives it the keys of a PC
  or an Android phone.

### Controls without a look

- In a thumb of your own, `vein.toggle_look` and `vein.slider_look` now draw Vein's knob and needle inside it. They
  were moved twice, off the switch and off the line.
- In light mode the suggestion of a `combobox` that the arrow keys are on shows again: it was white on white. Under a
  mouse its arrow button stays inside the field.

## 0.4.5

- **A sheet asked for inside a page comes up over the window.** A `sheet` declared in the body of a `form` or a
  `navigation` page was laid out in the page's own column: in a large window it was a white sliver at the column's foot,
  and on a phone it hung off the bottom of the screen. It had been so since 0.2.0. Menus, alerts, popovers, covers and
  the palette were right.

### Large windows

- Under a mouse, a light ground gets darker and dark ink lighter, by `theme.state.hover`: a filled key in ink or in
  the accent color showed nothing before. A white key in dark mode gets darker.
- In a large window a `sheet` is as high as what it holds, up to 620 points. One with `detent: .Large`, or with a
  scroller or a view of its own that fills it, is as high as before. A sheet that filters a `vein.list` gets lower as
  rows go: give it `detent: .Large`.

### Controls without a look

- `vein.bare.layer` takes `beside`, the key of a box it opens from, and tells its block where that is in `o.from`.
  `vein.palette` and the menu of `vein.context_menu` are made of it, and look and answer as before.
- A `vein.bare.field` can take the keyboard when your app asks (`FieldSpec { asked: n }`), empty itself on Escape
  (`escape_clears`) and on a button of yours (`f.clear`), send what you like as the keyboard leaves it (`f.left`) and
  hold a code of digits (`f.code`); `vein.bare.field_key` is a key of one field, and `vein.bare.keys_under` the keys of
  lines under one. `vein.search_field`, `vein.code_field`, `vein.time_field` and `vein.combobox` are made of them.
- Right to left, the suggestions of a `combobox` are laid right to left too.
- A disabled `search_field` still says the button you gave its end, as dimmed; it used to vanish for a screen reader.
- While `disabled`, a row opens no buttons behind it, by finger, key or screen reader, and is not dragged to another
  place; `board`'s cards are not lifted, resized, taken away or moved, and the names "@" offers are not picked.
  Scrolling, a chart's reading and a carousel go on as before.

### Your own shaders

- **A door with depth on iPhone, Mac and Android**, as on the web.
- **Smooth edges.** `ui.Door { depth: true, smooth: true }` smooths the edges of the triangles, with four samples a
  pixel where the chip has them. It costs a frame more on the web (2.4 ms for a full window at 2x on an Apple M4 Pro),
  so it is off unless asked for ([door.md](docs/design/door.md#three-dimensions)).
- On the web, a door with depth whose picture is cut into layers was not painted in the first frame that had the
  picture.
- On Google's Android emulator with Android 15, a picture cut into layers (`ui.Texture { across, down }`) was black,
  as it has been since 0.4.3.

### The tool

- **A test phone has Inter only where app.json lists it.** It had Inter for every app, so a test of an app without it
  could measure words with a font its phone does not have.
- `vein run web` and `vein test --on web` compile in the quick way, so a changed word costs about 10 s on a GitHub
  machine where it cost 19. `build/web` is left as it was: what is in it is always what `vein build web` made.
- The size `vein build web` says now holds the fonts, which every first visit loads: a new app says about 815 KB, of
  which 143 KB are Inter, and loads no more than before. The sizes in the notes below leave the fonts out.
- **A test finds what nobody can see or reach.** `testing.walk` fails on words in the colour of what is behind them,
  such as white on white. `p.problems` and `p.accessible` find what takes a finger and lies past the side of the box
  that cuts it off, or of the window, as a page does that sizes itself by the window inside a sheet.

### Charts and panes without a look

- `vein.bare.read` reads a drawing of your own under a finger, a mouse, the arrow keys and a screen reader, as every
  chart is read, and `vein.bare.resize` is a divider of your own that is dragged: both send your app nothing while a
  finger only passes within one step. See [A drawing read along](docs/behaviour.md#a-drawing-read-along).
- A screen reader steps a chart that has `words` up and down, as the arrow keys do. `chart.under_finger` takes `words`
  for it, and `View.take_keys` and `View.adjusts` (`mirrored`) do the same for a part of your own.
- `vein.panes` right to left: a drag and the arrow keys went the wrong way. Return now puts the divider back, as two
  presses do.
- A finger or a mouse moving over a pie, a radar or the points of a chart runs `draw` only when it comes to another
  step, as on the other charts. It ran at every move.
- The Gallery's page "Your own look" shows a week read by a finger.

## 0.4.4

### To change in your app

- A `form` or `navigation` page with a table, charts or a board of cards is now 640 points wide in a large window.
  Give it `e.wide_page()` for more, up to 1200.
- `View.sprites`, `ui.Sheet`, `Cut`, `Bend`, `Sprite`, `Walk` and `World` are the package [life](https://github.com/jersco/life)
  now: `vein add` it, write `life.` for `ui.`, and give your app `fn frame` calling `life.frame(mut f, key, world)`.
- `ui.Tap` has no `sprite` and `walk` any more: `life` says what stands where a tap was.
- A box with `h: .Fill`, or a spacer, in a sheet's body now takes the room that is left in the sheet, where it stood at
  its own height: take it out of a body that should not stretch. In return an app no longer has to work out that height
  to centre something or to stand it over the foot.

### The web

- **On the web, what a person did is kept when the page goes without a word.** A change made within a second of a write
  waited in memory for its turn, and a tab closed on a busy machine before that could lose it. What a key, typed words
  or the end of a tap or drag changed is now also held in the page's small store: at once, or, above 600 KB of state,
  right after the next frame.
- **A web app that stops as it opens says where.** The console held only "RuntimeError: unreachable"; it now names the
  place in the code, as it did for an app that stopped later, and the page no longer blames the connection.
- `vein build web` optimizes an app as one whole and for size. A new app loads 0.2 MB less and the Gallery 0.7 MB less,
  and a frame takes as long as before. A new app's first frame comes a third of a second sooner on a 4 Mbit/s line with
  a slow processor. Where the WebAssembly linker is older than the compiler, it builds as before and says so. It costs the
  next build: a new app's `vein build web` after one changed word took 18.8 s on a GitHub machine, against 10.3 s without
  this, and 18.6 s for a first build either way. `vein dev` is as it was.
- `vein build web` leaves the comments out of Vein's own scripts, 19 KB less to load. Each line keeps its number, so
  what a browser says went wrong still points to the source. A plugin's script goes as it is.

### Headers

- `vein.bare.header` is a page's header with no look at all: you draw the large title, the bar and its keys, and it
  keeps the way back, the pull that refreshes, the title's handover to the scroll and the fade between pages. The
  page's `vein.leading`, `vein.trailing` and `vein.foot` go where you place them. `vein.navigation` is made of it and
  looks as before. The Gallery's "Headers" page has two other looks drawn on it.
- The large title fades as it goes under the bar and is gone before the small one comes, so the soft edge never shows
  the two at once.
- A tap on a page's header no longer presses what has scrolled under it; a drag or the wheel there still scrolls the
  page. The same is so of the top of a `vein.hero_navigation` page's hero, which the bar lies over.
- `View.covers` keeps a tap and a mouse off what lies under a box, with no `draw`, no stop of the Tab key and nothing
  told to a screen reader.

### Zooming without fingers

- Over what `zoom_by_fingers` zooms, so also `vein.zoomable` and `vein.viewer`, a mouse's wheel now zooms toward the
  pointer. It moved what was larger than its box and did nothing otherwise; two fingers on a trackpad still move it. A
  photo at its smallest in a page that scrolls leaves the wheel to the page.
- It is now a stop of the Tab key: the arrows move it, = and - zoom it and 0 takes it back. A screen reader is told it
  can be zoomed and how far it is, such as "150%"
  ([behaviour.md](docs/behaviour.md#with-a-mouse-keys-or-a-screen-reader)).
- With Ctrl or Command held, the wheel and two fingers on a trackpad pinch on iPad, Mac and Android too, as on the web.
  On Android a fast turn of the wheel counts every notch.

### Large windows

- In a window 900 points wide or more, and more than 500 high, the places of a `tab_view` stand down the left as a
  sidebar. The screen keeps where it is scrolled to and what is typed when a window is resized or an iPad turned.
  `theme.shape.tab_beside: false` keeps the bar at the foot.
- A page of `form` or `navigation` is at most 640 points wide, down from 760, so that a row's value stays near its
  name, on a phone lying down too. `e.wide_page()` gives a page with a table, charts or cards the window, up to
  `theme.space.wide`, 1200. An app that sets `theme.space.widest` keeps what it set.
- A `picture` or a `zoomable` wider than a page's column takes the room it stands in, rather than running out of it.
- `p.scroll` and `p.scroll_to` in a test scroll the page in a wide window, not what stands down its left.
- The cards of a `carousel` that have a width of their own run on to the window's side, where they stopped a card
  past the page's column.

### Look and layout

- Android blurs what scrolls under a bar too, with its OpenGL painter on chips of OpenGL ES 3.1 and later. An older
  chip, the Vulkan painter and a phone saving power keep the fade alone.
- A list's section header pinned under a header or a sheet's head stays sharp: the edge is cut where it begins.
- The Gallery has an Edges page: Vein's own edge beside two drawn with `ui.Gradient.soften`.
- A toast declared at the root of an app no longer lies over the tab bar or a `bottom_accessory`: it stands above them,
  and comes down to the foot where they are away, as with a sheet over them. `vein.over_foot` gives that height for
  something of your own.
- A sheet keeps step with the keyboard, and is simply there when the phone is turned, where it came up a second time.
- A `tooltip` is drawn over everything, so a card or a list no longer cuts it off. It takes no tap: what it lies over
  does.
- A box with `h: .Fill` in a scrolling page is as tall as what it holds once that is more than the page. A column that
  centres or bottom-aligns no longer has its start cut off above the top, where no finger reached it.
- `board.Layout { short: .Center }` puts a row that is not full in the middle of the grid, `.End` at its end.
- `g.fill` and `g.tri` in `App.paint`, which draws `View.painted` and `vein.Parts`, are on the screen. Only the lines
  were: a filled shape was left out without a word.
- Right to left, a `vein.table` that is wider than its place starts at the right: a finger moves its columns the other
  way, and a column grows as its edge is dragged to the left.
- The Gallery's page "Your own look" shows the lists too: rows pulled aside, rows that change places, a head that opens
  and a strip of filters.
- Under a mouse or a pointer, a row that lights under a finger is washed, and so are the card of `choices`, a day of a
  `date_picker`, a suggestion of a `combobox` and the answers of an alert. `theme.state.hover` of 0 shows nothing.
- Nothing takes a press while `disabled` or `loading`. These still did, and are now faint and said as disabled:
  `vein.hold_button` (held, it lets go and sends `ends`), `vein.bar_chip`, links in words and Markdown, a task's box,
  the wheels and time pickers, the days and months of the date pickers and the week strip, the rows of lists, trees and
  tables, the keys of a `state_tile`, Return and the swipe back of `vein.steps`, a combobox's suggestions, and the
  "Move up" and "Move down" a screen reader offers from `vein.move_buttons`.
- Right to left, a finger sliding over the stars of a `rating` or the swatches of a `color_picker` now picks the one
  under it, not its mirror.

### Drawing that moves

- `ui.Painted { moving: 60 }` paints a box by the clock without `draw`: `App.paint` is asked for it again, that many
  times a second, and told `p.t`, the seconds since the box appeared, and, when `p.index` changes, what it was and since
  when. It is painted only while it can be seen, until it says `g.rest()`, and it stands still under Reduce Motion and in
  Low Power Mode. `View.memo` keeps a part that holds one, and `ui.Work.moving_paints` counts it for tests. `View.since`
  stays for movement that changes the layout.
- `vein.appear` with a `delay` draws nothing while it waits. It drew the page at every refresh until the wait was over.

### Your own shaders

- **A door with depth.** `ui.Door { depth: true }` gives a box that shaders paint a depth buffer of its own, so real 3D
  meshes overlap rightly and `discard` cuts out. `ui.Draw { cull_back: true }` leaves out triangles seen from behind.
  A door without it costs what it cost. The web paints depth; iPhone, Mac and Android do not yet. Shaders that
  `scripts/shaders.mjs` wrote before this must be written again before their door gets `depth`
  ([door.md](docs/design/door.md#three-dimensions)).

### Controls without a look

- `vein.bare.list`, lines gone through with the arrow keys, Home, End, Return, Space and typed letters, with nothing
  drawn. `View.field_since` says whether a text field drawn since a mark has the keyboard. Its `l.lazy` makes only
  the lines near the screen, and `View.lazy_show` sends a `lazy` list to a row that is not made yet.
- `vein.bare.lines`, the lines of a menu, and `vein.bare.sweep`, the finger that slides over them: `vein.menu` is made
  of them and of `vein.bare.layer`. The arrow keys now go down every `vein.menu`, not only the menu of a row, and Down
  from what opened it goes into it.
- `vein.menu_with`, Vein's menu with what is in its lines drawn by you.
- `vein.bare.press_area` and `press_state`, a press as one box among your own; `vein.bare.hold`, a key that is held, as
  `vein.hold_button`; `vein.bare.takes_drops`, as `vein.drop_area`; `vein.bare.shows_copied`, the two seconds of a copy
  button's check mark. Vein's buttons, chips, links and these are made of them and look and work as before.
- `vein.bare.choice` and `Choice.area`, one of several as boxes of your own: `vein.rating` and `vein.color_picker` are
  made of them. `vein.bare.wheel`, a wheel that snaps, as `vein.wheel` and the time, date and duration pickers. A
  screen reader now hears what a wheel is at while it spins.

### The tool

- `vein run phone` and `vein dev phone` ask whether your iPhone can be reached before they build, and say in one line
  when it is locked or away. They build anyway, then wait for it and put the app on by themselves; Ctrl+C ends the wait.
  `vein run phone --again` puts the last build on without building. With `--no-wait`, for scripts and agents, they end
  with code 4 instead of waiting.
- What `vein dev` says on the screen about two things with one key reaches its terminal from an iPhone, a Mac and an
  Android phone too, as from the web. Vein Go, and an iPhone it has no network connection to, say it on the screen alone.
- **A test counts the rounded and serif designs as wide as they are drawn.** It counted them as the plain system font:
  serif words got too little room and were cut in a picture, and small or bold rounded and serif text could pass a test
  and be cut on a phone.
- On a Mac, pictures draw `.Serif` in New York and `.Rounded` in SF Rounded, as a phone does, so pictures with them
  change.

## 0.4.3

### To change in your app

- Nothing to edit, but `theme.edge` looks different. Under a bar the edge now blurs what scrolls and fades it from the
  screen's edge to a little past the bar, so `length` there is how far past the bar it reaches (six tenths of it), no
  longer where a solid ground ends. `theme.edge.form = .Fade` is the fade without the blur, and `.Line` a solid bar with
  a hairline.
- The body of a sheet scrolls under its head, as a page does under its header, also where a head hangs there
  (`SheetBar.hangs`). A head of your own on a sheet no longer gets a solid ground: give it one if it needs it.
- In a sheet, a popover or the panel of a `vein.bare.layer`, `v.width()` and `v.height()` are now the panel's, not the
  window's, so that a page laid out by them on a phone stays inside the sheet on a tablet. Where you mean the window,
  as for a rect you build for `vein.menu` or compare with `View.where_is`, ask `v.window()`: `v.width() - 96.0` becomes
  `v.window().w - 96.0`. On a phone a sheet that floats at half height is a little narrower than the window.
- `theme.size.tab_pad` and `theme.size.tab_label_gap` are gone, as the bar has no plate to pad: delete a line of your
  theme that sets one.
- **A test fails on two things with one key** under one box, of any kind, Vein's parts included, and names the key,
  where it is and what the two hold. Until now they silently shared scroll, drags and taps, and a tap could count for
  the wrong thing with every test passing. Spacers, dividers and other boxes with no words that take no touch may
  share one. `vein dev` says the same on the screen. A released app never looks. A test that fails this way has found
  such a fault: give each thing its own key.

### A softer edge

- The edge under the header, the tab bar, floating bars and the head of a sheet or a cover follows the soft scroll edge
  of iOS, measured: a blur that grows towards the screen's edge and one long, eased fade, on the web, iPhone and Mac.
  Android has the fade alone, as does a phone or browser asked for less to show through, which holds the page's color
  behind the bar's words so that nothing is read through them.
- `theme.edge.blur` sets how far it blurs (2.8 points; 0 for none). `ui.Gradient` has `soften`, which blurs what lies
  behind a gradient of your own, and `hold`, how much of it is left whole where it cannot.
- On the web a glide no longer makes one step a little short or long after the browser was late with a refresh.

### Tabs

- The tab bar is new. Every tab keeps its place and has its name under its icon; a short blue rule runs to the chosen
  one, stretching on its way. Nothing else in the bar moves. A second tap catches the rule where it is, and a finger
  that slides along the bar has it under it, with no `draw` of your app while it moves. Before, the chosen tab opened
  wider and pushed the others aside. A tab takes its color, and its icon fills, as the rule arrives at it.
- `vein.bare.tabs` is the bar with no look at all: you draw the mark and the places, and it does the pressing, the
  sliding finger, what a screen reader says and the movement. `p.reached` and `p.unreached` hold what changes as the
  mark gets to a place. `vein.tab_view_look` draws Vein's own places. The Gallery's "Tab bars" page has two other
  looks drawn on the same behaviour.
- `theme.size.tab_text` is 11, for a name under an icon, and `colors.tab_mark` is the color of the rule. With a mouse
  the bar is 48 points high.
- A bar over the tabs (`bottom_accessory`) no longer lets the page show between the two, with a word cut in half: the
  page's soft fade begins at that bar.
- A bar with `shape.tab_joined` stands in the middle of a wide window, no longer than what is in it. It stood in the
  left corner of an iPad, with room for a button that was not there.

### Headers

- The small title comes in with the large one as that goes under the bar, tied to the scroll, where it used to start on
  its own past a certain point.
- A page pulled past its top grows its large title a little (not with Reduce Motion).
- When a page is pushed or swiped back, the two titles fade into each other in the bar instead of sliding with their
  pages.
- The keys of a header are flat, with one outline and no lip or shadow, and their corners follow `shape.bar` (12 with
  the default), not `shape.control`.

### The arrangement grid

- A card taken away by its key goes as itself: what is on it shrinks and fades with it, to the `tray` or where it
  stands, and not as an empty frame. `.Remove` now comes once the card has gone, about a quarter of a second after the
  tap, and the tap is first told as `.Move(i, i)`; with Reduce Motion or in a test without animations it comes with the
  tap, as before. A card your app takes out by another way just closes up. `View.snaps` says which of the two it is.
- Cards that change rows no longer show through each other: those with farthest to go pass over the others, lifted a
  little.
- A `context_menu` around all that is on a card keeps the whole card bright while the menu is up, its room included.
- A card thrown hard leans past the edge of the page a little and comes back, instead of flying off it.
- The grid is now made of blocks to build other looks from. `Grid.layout` (`board.Layout`) takes any number of columns,
  a gap, rows of their own height or from the content, and `Card.across` and `Card.down` cells. `board.bare.grid` is
  the grid with no look at all, and `board.held` says which card is in the hand. `CardAt` also says `pressed`,
  `focused`, `disabled`, `passing`, `leaving` and `mirrored`. The Gallery's "Grids" page shows one grid as four.
- `vein.Feel`, in `Theme.feel`: the lift, the lean, the springs, the knocks, what takes a card up, a wobble and how far
  a free card stands inside its place. `vein.reorder` takes its lift, springs and knocks from it too, and
  `board.columns` its lift and knock. `Theme.card_light` is the seconds between the lights over an arranged page.
- `View.wave` is a number that sways back and forth while the screen is only painted.
- A small card later in the order now fills a hole an earlier wide one left, where before it went after it.
  `Layout.fill: false` keeps the old way. Right to left, the grid is mirrored.

### Controls without a look

- `vein.bare`: what Vein's controls do, with nothing of how they look, for ones you draw yourself
  ([behaviour.md](docs/behaviour.md)). The first is `vein.bare.press`, a press with its touch, mouse, keyboard, focus
  ring and screen reader words, whose block is told how it is in a `vein.bare.State`. `vein.pressable` is made of it and
  looks and works as before.
- `vein.bare.toggle`, a switch or a tick with nothing drawn: `vein.toggle` and `vein.check` are made of it. A thumb you
  mark with `s.thumb` can be dragged with `s.swipe`. `vein.toggle_with(.., [.Thumb])` draws a thumb or a track of your
  own on Vein's switch, and `vein.toggle_look` and `vein.check_look` draw Vein's from the state. With
  `says: .Opens` it is the head of what opens under it, heard as collapsed or expanded.
- `vein.bare.swipe`, a row pulled aside with nothing drawn: `vein.swipe_row` and the actions of rows, cells and lists
  are made of it. With `vein.SwipeSpec { away: true }` there are no buttons and the row is only pulled off, as a toast
  is.
- `vein.bare.reorder`, rows that change places with nothing drawn: `vein.reorder` is made of it. With the keyboard in
  a row, Option+Up and Option+Down now move it, and a row with nothing to press is a stop of the Tab key.
- `vein.bare.strip`, a row wider than its place with nothing drawn: `vein.side_scroll` and `vein.scroll_row` are moved
  as it is. A flick on a `scroll_row` now glides as on a `side_scroll`, and right to left both start at the right.
- Right to left, a swiped row is pulled the other way, and its buttons come out on the mirrored side. A disabled
  `swipe_row` or cell no longer moves.
- Right to left, the knob of a `toggle` starts at the other end of its track and a finger drags it the other way.
- `vein.bare.range`, a slider with nothing drawn, and `vein.bare.stepper`, a number with its two steps: `vein.slider`
  and `vein.stepper` are made of them. `vein.slider_with(.., [.Thumb])` draws a thumb or a line of your own on Vein's
  slider, and `vein.slider_look` draws Vein's from the state.
- `vein.bare.field`, a field that is typed in with nothing drawn: `vein.field` and `vein.text_field` are made of it.
  Its block says where the text is with `f.input`, and is told whether it is typed in and whether to say what is wrong.
- A tap on a slider's track takes the thumb there, to the nearest step, with a tick; it used to step up by one wherever
  it was tapped. A tap on the thumb does nothing. Keys and a screen reader step as before.
  The recipe for a range with two thumbs in [components.md](docs/components.md) does the same with the nearer one.
- A mouse is heard again after a finger has dragged or swiped something, as on an iPad or a laptop with a touch
  screen. It went unheard until a finger tapped.
- A tick or a knock asked for as a finger is let go is felt: the finger's going away after it used to take it back.
- `v.tap_over()` also hears a tap where a control in the box has the point, in place of that control's press: the
  track of a slider, under which there is one for the keys and a screen reader.
- `vein.bare.choose`, one of several places with nothing drawn, with a thumb a finger can drag or a finger that sweeps:
  `vein.picker`'s segments are made of it.
- The Gallery has a page "Your own look": a button, a switch, a slider and segments in Vein's look, in a ledger's and in
  plain boxes.
- `View.mistake(words)` says that a `draw` asked for something that cannot work: a test fails on it. `View.open_as` and
  `View.close_as` keep what a box declares the same thing to the engine, however deep in that box it moves.
- A row moved by Option+Up or Option+Down, or by a screen reader's "Move up" and "Move down", takes the keyboard and
  the reader's cursor with it. `View.key` and `View.spoken_action` take the id to go to (`then`).
- `vein.bare.layer`, anything that opens over the page with nothing drawn: a sheet, a card by a button, a question, a
  page over the whole window, a message. Touch and clicks outside, Escape, Android's Back, a screen reader, the focus,
  a finger that pulls it away and staying inside the window come with it. `vein.popover`, `vein.sheet`, `vein.cover`,
  `vein.alert`, `vein.prompt`, `vein.confirmation_dialog`, `vein.toast` and `vein.viewer` are made of it, and look as
  before. A popover now goes where what it opened from goes when the page scrolls or the window changes. A toast that is
  up as the app starts is there, and does not rise; a flick takes one away at half the speed it needed.
- Right to left, a popover, a sheet and a cover opened from a mirrored page are laid out right to left.
- `vein.bare.zoom`, a place two fingers pinch, with nothing drawn: `vein.zoomable` and `vein.viewer` are made of it.
- A layer and a button beside it may have one key: a tap or the focus inside such a layer was lost on the page before.

### A map, a board, a picture editor

- `v.pan(.Frame)` draws a frame to take what is in it: the mouse's left button at once, a finger once it has held
  still, while a finger that moves at once still moves what is under it. `moves_x` and `moves_y` follow it without
  `draw`, and near an edge of what `zoom_by_fingers` moves it moves on by itself
  ([components.md](docs/components.md#taps-on-anything-and-a-frame-drawn-over-things)).
- `v.tap()` says where a container was tapped or clicked where no control in it took it, with the button, the number of
  clicks and the keys held. `v.tap(.All)` also hears the right and the middle button. `ui.Tap`, which
  `v.sprites` returns, has them too.
- A wheel moves what is zoomed and larger than its box, both ways, and a mouse's right and middle button drag it.
  A new last parameter of `zoom_by_fingers`, `taps`, leaves a double tap to you when `false`.
- `ui.Zoom.point(rect, x, y)` gives the point of what is zoomed under a point of the screen, and a pan's event has the
  keys held in `mods`.
- A mouse's middle button and held keys now reach Blood on the web, Android, iPad and Mac.
- A screen reader is told where a zoomed picture stands after a wheel moved it.

### A box for your own shaders

- `View.door` is a box that a package, or your app, paints on the graphics chip with shaders of its own: a shader behind
  a header, a relief, a chart with a million points, thousands of small pictures. It is laid out, clipped, faded,
  covered and tapped like any box, and a camera under the fingers can move what it shows
  ([door.md](docs/design/door.md)). Shaders are written once in WGSL; `scripts/shaders.mjs` writes what every painter
  takes. There are painters for the web, iPhone, Mac and Android (on a phone that paints with Vulkan, a door moves the
  window to OpenGL). Its pixels are compared with those of plain boxes in Chromium, in
  the Mac's app, on an iPhone simulator and on Android's emulator (`sh scripts/test/door-test.sh web mac sim android`).
- An app may have `fn frame(mut s: Self, mut f: ui.Frame)`, which runs before a frame that shows a door with records it
  writes: for things that move by the app's own reckoning. Most apps never need it. A door may carry a `note` from the draw
  to it.
- On iPhone and Mac a picture shown at its own size keeps the colour of its clear pixels, as on Android and the web.
- `scripts/shaders.mjs` reads a struct written on one line. It took the fields of the next one with it.

### Look and layout

- `arrow.down.app` and `camera.metering.unknown` are drawn on Android and on the web, where they showed nothing.
- A page pushed again after going back starts at its top. It opened scrolled to where it had been left. The pages
  under it stay where they were.
- `figure.climbing` and `wifi.exclamationmark` have Android and web names, so `vein icons add` draws them.
- `vein.Parts` has `card`: a painter of yours draws the ground of every `card`, `card_link`, `stat` and `section`.
- `vein.Shape` has `mark`, the corner of a small square of colour such as a legend's (2 by default).
- `vein.rich_line` is `vein.rich` on one line, cut with "…", and `vein.Run.marking` shows what was typed standing out
  in a name a search found.
- A `heading_with` stands as far over its card as a `heading` does: a button at its end no longer makes the line
  taller. It reaches over the line's edges, and goes under the words where the two do not fit, as before.
- A `heading` in a box of your own stands as close to the card under it as one without.
- On iPhone and iPad a key with a letter outside plain English, as é or ø, reaches the app like any other letter.
- A new app loads 846 KB on the web the first time, 34 KB more than with 0.4.2: the controls' behaviour is code of its own
  now, and the shader box and the blur under a bar are 7 KB of it.

### Charts

- A chart's line is painted as one stroke. It was beaded where its pieces met, most in a line you can see through.
- A goal with words joins a `snug` chart scale when it is near, as it does a plain one. It was always a chip in the
  corner.
- `.Dots` take `near`: one farther than that beyond the lines does not stretch the scale. Every dot past a scale now
  stands at its edge as a ring; it was cut off.
- `chart.Plot` has `scrolled`: the first step in view while history is scrolled back, to say what that stretch did.
  Another `window` comes back to the newest, where it landed somewhere back in the history.

### Screen readers

- On the web and on Android, a screen reader is told what changed while something else on the page keeps moving. With a
  walking map or an endless animation in view it heard the old page until everything stood still. On the web a page
  that only moves is no longer read again for it with every frame.

### The tool

- `vein check` remembers its answer: a second or two after a changed function and at once when nothing changed, where
  every run took as long as the first. So does the check before `vein test`. A new field in the app's state still takes
  long. The answers are kept in `.vein/db`, 100 to 800 MB for each app and each tested package.
- A project whose folder was moved or renamed builds for the web again, where the linker was not found.
- An app with a package from git can be built in a fresh clone. `vein` stopped before anything was fetched.
- A picture of your own in `assets/icons` or `assets/symbols` is part of a web and an Android build. Only the drawings of
  icons there, `.svg`, are left out, as they are sent another way.
- What `check`, `test` and `vein dev` keep is held under 2 GB in each project, what was used longest ago going first
  (never what a running command or a `vein dev` session has open), and what was not used for two weeks goes by itself, a
  build's too. `vein doctor` says how large each is, `vein dev`'s among them, and `vein doctor --fix` removes the `.blood`
  folders an older Blood left, in `vein dev`'s copies too.
- `vein test -k` with words that no file shows, such as a namespace, looks through every test file before it says that
  no test has them.
- A phone that is out of reach, locked or not paired is said so in a line or two by `vein run`, `dev`, `go`, `open` and
  `measure`, where they printed CoreDevice's own report. `vein run phone` also says where the built app is when putting it
  on the phone failed, and builds nothing for a phone that has not let this Mac in.
- `vein check` takes a package by its name or folder, as `vein test` does: `vein check notes/share`, `vein check
  pkg/testing`, or every package in a folder. Before, it said there was no such app.
- `vein measure mac` says that there is no Mac target yet, where it said there was no app called mac.

## 0.4.2

Softer bars whose edge you can shape, an arrangement grid you want to touch, and nothing that opens over the page ever
leaves the screen. Four small things to change, most apps none of them.

### To change in your app

- `theme.size.sheet_fade` is gone. How long a sheet's fade is comes from `theme.edge.length`, and a sheet takes half:
  `t.size.sheet_fade = 10.0` becomes `t.edge.length = 20.0`, for sheets alone with
  `theme.only(.Sheet, vein.Only { edge: .Some(vein.Edge { length: 20.0 }) })`.
- `vein.PartKind` gained `Edge`, `CardFrame` and `CardPlace`: a `match` over every kind needs three more arms.
- A test that looked for a card's words in what was sent, `p.asked("widgets.show", "Goal")`, finds none now. Read the
  card with `p.activity(name)`, and its later drawing after `p.away`.
- Only if a server or your app keeps what `widgets.content_state` made: it is in a new form. The old app cannot read the
  new one, nor the new app the old. Make those again with the new version.

### Look and layout

- The edge under a bar is new. The page dissolves under the header and the tab bar over a long, eased fade, which
  comes only once something is under the bar; before, a solid slab cut cards off under the header at all times.
- `vein.Edge` and `theme.edge`: a fade, a hairline, both or nothing, how long, how strong and in what color, for every
  bar, for one kind with `Theme.only`, or for one place with `Env.with`. `parts.edge` draws it yourself.
- A row that scrolls sideways (`scroll_row`, `side_scroll`) runs to the edge of the screen, or of the card, column or
  sheet that cuts it. Its fade lay at the page's margin, as a dark stripe across a chip. It now lies only at an edge
  that cuts, and grows as the row scrolls.
- `side_scroll` given no width takes the room there is, not the window's: in a card it now scrolls to its last item.
  At large text the last buttons under a Markdown editor could not be reached.
- Nothing vein opens over the page leaves the window or the part of it that can be seen, however narrow or low that is:
  menus, held menus, popovers, tooltips, suggestions, alerts and dialogs, the command palette, toasts and the keys of a
  selection. One higher than the window scrolls. A menu's or an alert's words that do not fit on a line take two or
  three, so do the names of the palette on a phone, a toast's action stands under its words where beside them it would
  squeeze them, and the palette in a low window stands higher.
- A `context_menu` around all that is on a `card` or a card of a board's column keeps the whole card bright while its
  menu is up, not only what is on it. `vein.one_thing` says the same of a box of your own.
- `vein.Steps` has `low`, for answers that stand at the foot of the page on a phone, by the thumb, and `button: false`,
  for a page where a pick goes on by itself.
- `vein.Shape` has `mark`, the corner of a small square of colour such as a legend's (2 by default).
- `View.scroll_past`: how far a scroll view has scrolled from its top, or has still to go, as a number that
  `View.follow` can follow. `ui.Gradient { eased: true }` starts and ends a gradient gently.

### Arranging cards

- An arranged `board.grid` moves as one thing, its cards stay readable, and one let go can be caught in the air. A card
  that `resizes` has a handle on its corner to pull (`Card.grows` says which way), Option and an arrow move a card, and
  `Grid.tray` is where cards taken away go.
- `Grid.own`, `board.Part`, `CardAt` and `board.grid_look`: draw the parts of the grid yourself. `Parts.card_frame`,
  `Parts.card_place` and `vein.card_part` paint a card's ground and the place it would land in.
- `View.trail`: a number that stays behind one a finger moves, for what leans or drags after it, without `draw`.

### Charts, forms, maps

- A chart's line, bars and dots take `std.f32.NAN` for a step with no value: nothing is drawn or read for it, a line
  bridges it, and it is no part of the scale. Before, a missing day had to be written as 0 and was read out as one.
- A chart with one step shows its dot and the date under it. Before, every date in `dates` stood on top of the others
  there, and a filled line shaded the whole width.
- `SheetBar { sends: true }` makes a sheet's `done` button send the form in the sheet.
- A form that could not be sent goes to the field at fault also when that is scrolled off the screen.
- `View.zoom_by_fingers` takes `bounds: .Diamond` for an isometric map: the middle of the screen stays on the diamond
  of land inside the world's rectangle, and a finger or a throw slides along its edges.
- A camera that is left past its edges by a turn of the device or a smaller window comes back within them. It used to
  show the empty space until it was touched.
- `View.sprites`: `Sprite.lift`, `Walk.to_lift` and `Bend.lift` draw a piece above where it stands, for hills, jumps and
  things in flight, while what covers what still goes by `y`.

### Phones

- An iPhone app goes on drawing while the notification service is slow to answer: what `notify` asks of it runs off the
  main thread, in the order the app asked. Before, one `notify.cancel` could hold the screen, at launch too.
- A Live Activity travels compressed, so one that says much of the same, such as a list of rows with a later drawing of
  it, fits the 4096 bytes iOS takes where it was refused.
- A Live Activity that is too large even so fails a test that shows it (`p.forgiving = true` to test the refusal), and
  `vein dev` says it. Before, only an app that listened for `widgets.Event.Failed` heard of it.
- `widget.clock` with a moment that is ahead counts down to it and stops at 0:00, where it went on counting up past it.
  On Android it is stopped by drawing again at that moment, which Android may do some minutes late.
- On an iPhone a `widget.clock` begins where the text above it begins. It stood indented, in a room as wide as the
  longest time.
- `v.feel` in a draw that no finger asked for, such as when a timer is due, now reaches the phone.
- A build for an iPhone leaves out only what no profile allows, of the app, its widgets and its share screen each: an app
  whose App Group is not registered still gets HealthKit, and `vein` says what will not work and how to get it. One
  missing thing used to drop every entitlement, and with `--register` the build ended in Xcode's "doesn't match the
  entitlements file's value".

### Tests and the tool

- `p.problems` and `p.accessible` also say what stands over the page and is off the window, as "off the window".
  What scrolls, as a sheet's body does, may go under the home bar where its padding lets the last of it be scrolled clear.
- A test measures text in each font app.json lists by that font's own widths, weights and line heights, where every
  family but Inter took the system font's. Numbers that fit on a phone were cut in pictures, and text a phone cuts
  could pass. No test needs `p.fonts` for this any more, which now only says which families a phone has. A test of an
  app with fonts of its own can find text that was cut all along, and its pictures can change.
- A test counts large digits of the system font, and digits of its rounded and serif designs, as wide as they are
  drawn: a large number was cut in a picture where a phone shows it whole.
- `vein test --pictures` draws Inter for the tests of a package, not the system's font, which is narrower.
- `vein test -k WORDS` compiles only the files with such a test, no longer every test of the app.
- `vein measure` takes `"carry LABEL DX DY MS"`: held still for 0.6 s, then moved.
- `vein measure APP phone` no longer says what the app's own profile lacks: the copy it builds has a name of its own and
  asks for none of the app's entitlements.

## 0.4.1

Pages that begin with a photo or a map, a meter for goals, rows and cards that have a menu and can still be dragged, and
many small faults that building two real apps brought up. Nothing to change in your app.

- A row or a card with a `context_menu` can be picked up too: holding opens the menu, and a finger that goes on 10
  points closes it and takes the thing along. This holds for `vein.reorder`, a list with `reorder: .Hold`, `board.grid`
  and `board.columns`. On those, a line of the menu is tapped, not slid onto. The mouse's right button lifts nothing.
- `ui.Content.Amount`, for a field that takes an amount such as "1 1/2": the iPhone shows numbers and punctuation,
  Android its date keys.
- The arrows over an iPhone number pad show only where a field comes before or after. A field on its own had two that
  did nothing.
- `barcodes` reads pictures in the iOS simulator, where it found nothing.
- `View.zoom_by_fingers` takes `at`, the point of a larger thing that it opens on: a map at home, a plan at one room.
- Two quick taps on a button, a sheet or a bar that lies over something pinched (`vein.zoomable`, the viewer, a map)
  no longer also zoom what is under it.
- A sheet, menu or dialog that is opened again starts at its top. What it had been scrolled to was kept after it closed, so one that pushes pages came up in the middle of the page it was left on.
- `vein.hero_navigation`: a page that begins with a photo or a map, reaching under the header, whose buttons stand on
  it. The large title is under it, the header takes its ground once it has scrolled away, and a pull stretches it.
- `View.scroll_pull`: how far a scroll view is pulled past its top, as a number that `View.follow` can follow, so that
  what shows behind a pulled page moves without `draw` running.
- `webview`: what a `.Run` script returns comes whole, up to 8 million letters, where it was cut at 200,000: a script
  can hand over a file in pieces of megabytes. A longer answer fails the call and says how long it was. The phones take
  an answer apart off the screen's thread, and Android brings a long one over in pieces.
- A chart's `.Dots` gave a step of 0 no dot but counted the 0 in its scale, so a line with one day missing lay flat
  along the top. Such a step now leaves the scale alone.
- `chart.Scale { snug: true }` ends a line's scale just past its values, with the round numbers between, where the
  round numbers around them could leave half the chart empty. A goal past its ends is named in a corner.
- A number that changes rolls within its own line, at every size: a digit travels a quarter of its size and 18 points at
  most, and the old one fades before the new is strong. Digits ran over each other and over what stood above them.
- The cards of a `board.grid` stand at their size when the page first shows. With animations on they grew into place
  from a guess, so a tall card unrolled as the app opened.
- `Shape { tab_joined: true }`: the tab bar and what stands before and after it are one piece, on one ground, so that
  an `action_button` beside the bar is a key of it.
- `vein.meter`: how much there is against a goal, as a scale of fine strokes with a needle and a mark at the goal. It
  sweeps out when it appears and travels to a new value without running `draw`.
- In a row lined up by `.Baseline`, a `first_that_fits` or a `fit_rows` stands on its first line of words, as any other
  box does. Before, it hung from its top.
- `vein check` says when `app.json` has `live_activities` or `widgets` and the app has no widget package, which only
  the iPhone build said, and for Live Activities not in words. `vein add widget` leaves such an app's `app.json` as it is.
- `vein.arrive`: what is new comes up into its place, once, in the order you number. `vein.strike`: a row takes a faint
  wash of the accent with a bright front edge as it is done, setting out from the side its box is on. Neither runs
  `draw`, and with Reduce Motion both are left out.

## 0.4.0

A screen of your own in the share sheet, Health kept in step, web pages driven from Blood, maps larger than the screen,
smaller videos, and actions by name for screen readers. Vein is on Blood 0.0.23, which `./vein` fetches by itself; the
middle number goes up because of what it asks to change in your app.


### To change in your app

- `.blood` is read by nothing now. Blood keeps its results in your user cache (at most 10 GB, `BLOOD_CACHE_MAX_GB`)
  and refuses `BLOOD_CACHE_DIR` inside the project. `vein doctor --fix` removes the old folder.
- A package of your own names every package it calls with a dot, such as `v.text` or `cmds.after`: in `deps`, or in
  `test_deps` when only its tests do. The compiler says "no method" where one is missing.
- A plugin or component that others add from git cannot list `ui`, `vein` or `native` in `deps` (`vein add` refuses
  it): call their methods by full name, `ui.View.row(mut v, …)` for `v.row(…)`.
- A generic function of your own that calls `vein.alert`, `prompt`, a picker, `wheel`, `markdown`, `markdown_editor`
  or `styled_editor` bounds its message: `<Msg: std.Clone + std.Storable>`.
- While a field has the keyboard, a key it types, moves or deletes with no longer also runs a `View.key` shortcut.
  Up, Down and a delete in an empty field still do.
- `ui.copied(msg)` is gone: write `msg.clone()`.
- `v.spoken_action(words, msg, 8.0)` is `v.spoken_action(words, msg)`. A box of your own that only held one is best
  removed, so that the action is of the part around it. A test that pressed "Delete Milk" says
  `p.act(mut app, "Milk", "Delete")`.
- A code from the camera is a `native.Barcode { text, kind }`: `.Code(words)` becomes `.Code(c)`, and the words are
  `c.text`.
- A `match` over `webview.Event` or `notify.Event` without `_` has new cases: `.Found` and
  `.Failed`, and `.Exact`.

### New and fixed

- `health` keeps what your app has in step with Apple Health and Health Connect: `health.sync(cmds, from, until, kinds,
  records)` writes what is new, replaces what changed, removes what is gone and leaves other apps' data alone. A meal is
  one food entry with all it holds.
- `health.wake_on(cmds, kinds)` wakes your app, also while it is closed, when other apps or devices write those kinds.
- `health.writable(cmds, kinds)` says which kinds you may write now, and `save` takes the time of the value
  as its last argument.
- On an iPhone, asking to write `ExerciseMinutes` no longer stops the app.
- `health.fake` answers for Health in a test.
- Named actions for a screen reader. `v.spoken_action(words, msg)` is an action of the box it is declared in, not a
  hidden button a point large: VoiceOver offers it in the rotor, TalkBack in its menu, and on the web it is a button
  described by the thing. Swipe rows, list rows, cells, held menus, trees, boards and toasts bring their own.
- A control can open the app: beside `v.control`, say where with `v.opens`, the word a widget's link has. In Control
  Center, on the Lock Screen and the Action button of an iPhone (from iOS 18.2), and in Android's Quick Settings.
- `vein add compress`: a smaller video to send. `compress.video(c, path, max_bytes, max_seconds)` makes an MP4 of at
  most so many bytes, upright, with its sound, with `Progress`, `cancel`, and `TooLong` apart from a file that is no
  video. On iPhone, Mac, Android and the web.
- `vein test` checks the files before it tests them, so a mistake is said in seconds. It could take many minutes,
  with nothing shown, when many tests reached the code.
- `vein test` takes several `-k`, and runs the tests with any of the names. Only the first counted. Any other option
  given twice is refused.
- A chosen `chip` has a pale ground and a line of the tint. In dark it was one grey beside another, and hard to tell
  from the rest. `chip_chosen` in a theme's colors gives the ground another color.
- `ui.Style` has `scale` and `rotation`, which turn or size a box with all in it, and a scroll can end with a spring
  (`ui.Overscroll.Stretch`).
- On Android a long path or link wraps after its punctuation.
- Two fonts that differed only in tracking, leading or a few other things could share a kept drawing.
- `notify.exact` says whether a note comes at its moment, and `notify.ask_exact` opens Android's page where the person
  allows exact alarms, for an app that names `SCHEDULE_EXACT_ALARM` in `app.json`. Notes that wait become exact once
  they do. `notify.Event` has a new answer, `Exact`.
- `View.sprites` shows thousands of small pictures from one sheet in a world larger than the screen: a game's map, a
  board. They are not laid out; a frame paints those in view in one go, and walkers move without `draw` running.
  `View.zoom_by_fingers` takes `least`, `wide` and `high` for a world like that. A walker's way may bend
  (`Walk.bend`, `Walk.bends`, `World.bends`). See docs/design/sprites.md.
- A folder `share/` in an app is a screen of its own in the system's share sheet, written in Blood: it shows what was
  shared, `receive.keep` leaves it for the app and `receive.finish` closes it. `vein dev --share TEXT` runs it. Without
  the folder an app is as before. See docs/device.md.
- `webview`: Blood reads and drives a web page. `webview.perform(cmds, page, steps)` finds elements by selector or words,
  reads the main text, taps, types, chooses, scrolls, marks and waits, several in one trip, answered with `.Found`.
  `webview.read` does the same with a page nobody sees, a `.Run` step runs JavaScript of your own among the others and
  waits for its promise, and `webview.fake` is a page a test writes down.
- `barcodes.read` reads the QR and bar codes in a picture that is a file: a photo, a screenshot, a scanned ticket. It
  answers with a list, empty where there is none, on iPhone, Android and the web.
- A code now says what kind it is: the camera and `barcodes.read` give a `native.Barcode { text, kind }`. In your app:
  `.Code(words)` becomes `.Code(c)`, and the words are `c.text`.
- `v.bar_between(from, to, height, ink)` in `widget` draws a bar that fills by itself from one moment to another, in a
  widget and in a Live Activity. Android moves it only when it draws again.
- `widgets.Activity.later` is what an activity shows from a moment on, with the app closed too, such as "Time is up".
- An activity over iOS's 4 KB is refused with its size instead of not appearing.
- `p.activity(name)` in a test reads what a Live Activity shows at that moment.

## 0.3.1

Faults found by going through every page with a screen reader's eyes, in the engines of Safari and Firefox, and on Android
11 to 17.

### Screen readers

- A screen reader reads a `swipe_row`, and a `cell` with actions, before what can be done to it, not after.
- On Android the video player has a name for TalkBack.
- On Android a button drawn 44 points high or wide is 48 to TalkBack, which is what Android asks.
- A row of a `list` with a `label` is no longer read twice, by its label and again by what is written in it.
- A screen reader reads a code block in `markdown` line by line, not word of the language by word.
- A sheet, a menu or a dialog that comes up takes VoiceOver, TalkBack and a browser's screen reader to its title or its
  first words, and gives them back to what opened it when it goes.
- A screen reader reads a page's bar first: the way back and what stands beside the title no longer come after the whole
  page. Every title of a page is a heading.
- A chart's step with no name is read with where it stands, such as "120, 1 of 30", not as a bare number.
- On the web, what a row or a field holds is no longer left out for a screen reader, headings say their level, a page in
  a frame has a name, and the hidden input is not found as an empty field.
- A card of `choices` and a `pressable` are no longer read twice, by their words and again by what is written on them.
- A day in a `date_picker` or a `date_range` says its whole date, not only its number. A test that reads a day's `value`
  finds the date first: `"Wednesday, December 23, 2026, Today"`.

### Safari and Firefox

- Web, Safari: a mouse stopped all motion, as the browser stamps its events in seconds.
- Web: a browser that names its language oddly, such as headless Firefox's "undefined", stopped the app at its start.
- Web, Firefox: typing or deleting over a selected word at the end of the `editor` added or lost a line break.
- Web, Safari's private windows: writing a file failed, without words.

### Android

- Android with three buttons at the bottom: the tab bar no longer reaches under them, and Android backs the buttons, so
  that nothing under them is read through them. With gestures, the line no longer lies on the tab bar's edge.
- A tall field that takes the keyboard on a short screen, such as a phone on its side, shows its first line under the
  navigation bar, not behind it.

### Other

- On an iPhone `location.find` finds landmarks: it asks the search of Apple's Maps. "Tower of London" was a place in
  Iowa.
- `vein check` also says the new name of a renamed call where it is the only one of its package in the app. It said the
  package was not there.

## 0.3.0

The last version with new features before 1.0: from here on only faults are fixed. In short: Stripe, RevenueCat, PostHog
and Better Auth, each one `vein add` away and close to what you know from Expo. The packages were read beside Expo's and
got what was missing. An app takes a bad day better: no network, a full phone, a call in the middle. With `vein dev` in
two places a save of the Gallery takes 2.5 seconds instead of 20.

### To change in your app

`vein check` stops at most of these, and says the new name of a call that was renamed.

- Location is asked for at about a hundred meters unless you say more. As before: `location.once(cmds, .Highest)` and
  `location.watch(cmds, 5.0, .Highest)`.
- `files`: `.Picked(paths) => files.read(mut c, paths[0].clone())` is
  `.Picked(all) => files.read(mut c, all[0].path.clone())`. A rare Apple name for a kind of file, such as
  `"com.apple.package"`, is its MIME type.
- `contacts`: `c.phones[0]` is `c.phones[0].number`, and `c.emails[0]` is `c.emails[0].address`.
- `notify`: `.Arrived(id)` is `.Arrived { id, .. }`.
- `photos.pick_videos(mut cmds, 3)` is `photos.pick(mut cmds, 3, .Videos)`, and `photos.pick(mut cmds)` picks one.
- `player.go_on` is `player.resume`, and `device.About.model` is `model_id`: it holds the maker's short name, not the one
  on the box.
- A `match` that names every case needs one more arm: `.Changed` and `.Removed` for `calendar.Event`, `.Opened { .. }` for
  `camera.Event`, `.ReturnAddress` for `web.Event`.
- In a plugin of your own, the `Failed` of its events is `Failed(native.Error)`. Any other shape no longer builds: what a
  phone threw was dropped there without a word.

### Company kits

- `vein add stripe`: Stripe's payment sheet on an iPhone, Android and the web, in the app's colors. See
  [docs/stripe.md](docs/stripe.md).
- `vein add revenuecat`: subscriptions and purchases through RevenueCat, with its own kits on iPhone, Mac, Android and
  the web, and `revenuecat_ui` for its paywall and Customer Center ([docs/revenuecat.md](docs/revenuecat.md)). No
  purchase has been tried with a real account.
- `vein add posthog`, for [PostHog](docs/posthog.md): events under PostHog's own names, identify, groups, feature
  flags, opting out, errors and crashes. With it, what `report` queues goes to PostHog.
- `vein add betterauth`: the client of [Better Auth](docs/betterauth.md) for accounts on your own server.
- `native.Error` has a third field, `their_code`: what a company's kit or a server called the failure, such as
  "card_declined", or "". A `report.error` sends it too.
- `why.cancelled()` says that a `native.Error` is the person closing a sheet or saying no to what it offered. The
  examples in the docs and the Gallery show nothing for it now.
- `web.return_address` answers the address a sign-in server comes back to: `myapp://sign-in`, or `back.html` on the
  web.
- `web.prepare`, called in a tap, opens the window of a sign-in page before its address is there, so that a browser lets
  it open however long the server takes. `betterauth.social` calls it itself.
- `http.Request` has `cookies`: on the web, the browser's cookies go to a server on another address too.
- A plugin can say in its `plugin.json` that another one cannot be in the same app, and why: `"not_with": { "NAME":
  "why" }`. `vein add` refuses the second, and a build of an app with both stops and names the two.

### More of the phone

- **Location is now asked for at about a hundred meters, not as exact as the phone can.** `location.once` and `watch`
  take `.Balanced` where nothing is said, which is kinder to the battery and quicker to the first fix. `trip` and
  `geofence` keep their own.
- `location.last(cmds)` is the place the phone already knows, at once, for a first screen.
- Notes that come again and again: `notify.every(cmds, note, .Week { day: .Mon, hour: 9, minute: 0 })`, `.Month { day: 1,
  … }` or `.Seconds(3600.0)`. A month without that day brings it on the 1st of the next, on every platform.
- A note that arrived says what it showed: `notify.Event.Arrived { id, title, body, data }`.
- A `video.Spec` has `volume`, `speed` and `from`, where to begin, and `video.seek(mut cmds, key, seconds)` moves the
  video whose view has that key. `Time` comes also when a video is paused or moved, so an app can keep the place and go on
  there.
- The live camera has a flash, a light and zoom: `camera.Live { flash: .Auto, torch: true, zoom: 2.0 }`, and the same
  in `camera.Spec`. As it opens or turns it says what it can do, as `camera.Event.Opened { most_zoom, flash, torch }`.
- `photos.pick(mut cmds)` picks one picture, and `photos.pick(mut cmds, 0)` as many as the system lets the person. A
  third word, `.Videos` or `.Both`, picks videos, or both at once.
- A `photos.Photo` says its file's `size` in bytes, its `mime` type and, for a video, its `length` in seconds. An app
  that makes one itself need not: they have defaults.
- `recorder.pause` and `recorder.resume`: one recording with a rest in it.
- A `player.Track` has `volume` (0 to 1) and `loops`, and `player.set_volume` and `player.set_loops` change them while
  it plays.
- `sound.play` needs only the file: it plays once at the device's volume. `sound.play(mut cmds, path, 1.0, false)` can
  be `sound.play(mut cmds, path)`, and the last word is called `loops`, no longer `repeats`.
- `haptics.tap(mut cmds)` is a medium tap. The weight is only said for another one.
- `files.read_text` and `files.write_text`, `files.info` (is it there, how large, what kind, how old), `files.copy` and
  `files.rename`.
- A picked file says its name, size and kind, and its path ends in its name.
- `files.pick` and `View.on_drop` read kinds of file the same way: MIME types such as `image/*`, or Apple's names for
  the common ones. A kind nobody knows no longer stands for every file: `files.pick` answers `Failed` naming it, and a
  drop target takes nothing and says why.
- `sqlite.batch` runs a list of statements, all or nothing, as for a new version of your tables.
- `rows.column("title")` finds a column by its name, and `rows.get(row, column)` reads it.
- `secure.put_locked` and `secure.get_locked` keep a value behind Face ID, Touch ID or a finger, with `biometrics` in the
  app. It is gone when the lock code is removed or a face or finger is added.
- `biometrics.confirm_with` asks for a face or a finger alone (`passcode: false`) and names the button that gives up.
  `biometrics.confirm` with an empty reason answers `Failed` instead of closing the app on an iPhone.
- `contacts`: a contact has `given` and `family`, and each number and address says what it is for in `label`. On
  Android 17 and newer the picker also shows people who have neither.
- `calendar`: an appointment can be for whole days (`all_day`), ring before it starts (`alarms`) and has an `id`.
  `calendar.change` and `calendar.remove` change and take out one by that id, though not a repeating one yet. `add`,
  `agenda` and `remind` refuse a time in milliseconds, and `add` an end before its start.
- `web.finish(cmds)` closes the page `web.open` shows, or ends a `web.sign_in`. On iPhone and Android the app now
  hears answers while that page is up; they waited until it was closed. `sign_in`'s `private` may now be left out:
  `web.sign_in(cmds, url, "myapp")`.
- `application.about` says in `dev` whether the build is made for development: `vein dev`, a Debug build on an iPhone,
  Vein Go.
- `report` keeps 1,000 entries and 1,000,000 characters (before: 500 and 256,000), and `report.flush` hands over what
  waits at once. An entry is added to the file, not all of them written again for each. What an app had waiting is kept.

### `vein` and Vein Desktop

- A save no longer waits for the whole program to be checked again after a build for another platform. With `vein dev`
  in two places, say web and Android, that was every save: 7 s for a new app and 20 s for the Gallery. It was also the
  ten seconds of a first save in the browser. Each platform now has a folder of its own in `.blood`, which takes more
  disk: about 140 MB each for a new app, 400 MB for the Gallery. `vein doctor` says how large the old shared store in
  `.blood` is, and `vein doctor --fix` removes it.
- `vein dev` with no place says first where it goes. It passes over an iPhone that is locked or does not trust the Mac
  when there is a simulator, and opens the browser where there is neither phone nor simulator, where it used to stop.
  `vein devices --json` marks that place `automatic`, and Vein Desktop's "Automatic" names it.
- In Vein Desktop a project opens its own view: a picture of each place it runs, its log, reload and restart, another
  place and the code Vein Go scans.
- Vein Desktop keeps an item in the Mac's menu bar: the projects that run, Reload and Vein Go's code for each, the
  window and Quit. Closing its window hides it, and `vein dev` goes on when the app is quit.
- `vein ps --json` says, as `wrong`, why a session's latest save did not build.
- `vein do open_address /PATH` opens the page. It said it had and did nothing, on every platform. It now says when the
  app has no page at that address, or no addresses at all.
- `vein do scroll_to` also looks for what a long page has not made yet, and a command that does not find its target
  names it.
- On a slow Android phone `vein do`, and `vein test --on android`, wait for the app's first screen. They could be told
  "The app cannot take a request now" right after it opened.
- `vein test --on web` can test an app that uses `sqlite`. The browser refused its file there.
- A page for those who know Expo, [Coming from Expo](docs/coming-from-expo.md), and in
  [device.md](docs/device.md#your-own-sign-in-server) how to sign in with an OpenID server of your own.

### Put right

- A redirect to another server, port or scheme no longer takes `Authorization` or `Cookie` along. On Android a `Cookie`
  went to any server it was sent on to, and on an iPhone too. An iPhone now keeps `Authorization` when the redirect stays
  on the same server, as Android and the web do.
- An app that reads the phone's answers in `reply` and has no `App.heard` hears them on a phone too. It passed its tests
  and heard nothing.
- Two `vein` commands at once in one project, such as `vein test` beside `vein check` or `vein dev`, no longer end one
  of them with "cannot read this file" or "superseded by a newer owner".
- `vein dev` no longer ends when another command, such as Vein Desktop asking for the log, brings a newer framework into
  the project while it builds.
- On a Mac and in a simulator `vein logs` says how a reload went once, where it said it twice, and no longer shows a
  system framework's line as one of the app's own.
- An Android library that takes its versions from a list (a Maven BOM) gets them. They were passed over, so an app could
  be given a Compose older than the library was built for, and stop with `NoSuchMethodError`. An app keeps what its
  `vein.lock` says until its plugins name other libraries.
- An Android app with two libraries that declare the same styleable, as Material and ConstraintLayout do, builds.
- So does one with `stripe`, or another plugin that names its Android library, beside `push`, `ai`, `store` and the
  others that list older AndroidX libraries under their old names.
- A time given in milliseconds to `notify.at` or `notify.after` is refused, in words that say so. It planned a note tens
  of thousands of years off. `motion.steps_between` refuses one too.
- On Android a daily note that falls into the hour summer time skips no longer stays an hour late from then on.
- On Android, `changed` and `last_id` of a `sqlite` answer were 0 after an insert. `changed` is also 0 now after a
  statement that writes no rows, where an iPhone and a browser repeated the last one's count.
- On Android `files.pick` and `on_drop` with `text/csv`, `application/xml` or `audio/wav` take such files: Android has
  names of its own for them, and its picker showed them greyed out. A picked file and `files.info` say the usual name.
- On an iPhone `files.pick` reads MIME types such as `application/pdf` and `image/*`, as Android and the web do. It
  let any file be picked.
- `sqlite.run` with a second statement in its text answers `Failed` and runs nothing. It ran the first and dropped the
  rest without a word. Run each statement by itself.
- The docs of `secure` said secrets stay when the app is deleted. On Android they go with it.
- On Android the live camera comes back when the app does. It stayed frozen, and `camera.record` answered "The camera is
  not ready." A video under way when the app is left is now kept, and `Video` follows: it was lost, unplayable.
- On an iPhone a recording that the app dies in the middle of, by a crash, for lack of memory or swiped away, is at its
  path by the next start and plays, all but its last second or two. It was a file that did not play. While it records,
  the sound is beside the path, as `….recording.aac`.
- On a phone with no room `recorder.start` answers `Failed` before the old file is touched, and a recording that fills
  the phone ends and says why; on Android `camera.record` too. On Android sound was recorded over the old file and thrown
  away without a word.
- On Android a download that finds no room now ends with `TransferFailed` and the words above. Android told nobody, and
  the download stood at 0% for ever. A file already there is no longer lost when the new one cannot be written beside
  it, and `Progress` comes only when the download has moved.
- On Android a write that finds no room says "The phone has no room left. Free some space and try again.": `files`,
  `sqlite`, `http` with `save_to` and whatever else keeps a file. It was the system's own words, such as "write failed:
  ENOSPC". What was kept before stays.
- On an iPhone too, a file or a download that finds no room says "The phone has no room left. Free some space and try
  again.", and a transfer's is `failed`.
- A web socket whose other end has gone without a word now fails, within a minute, as a dropped connection does. A phone
  pings it every 25 seconds while the app is in front. A browser cannot: see the guide on sockets for what an app does.
- On an iPhone a socket that breaks says "The connection was lost. Try again." and is `unavailable`. It could say the
  system's own words, such as "Socket is not connected", as `failed`.
- A video from a web address that does not open says to check the connection, on a phone and on the web.
- On Android a `webview.page` that cannot be had no longer shows Android's own error page, with the address on it. As on
  an iPhone, the page before it stays, or the ground, and the app hears `Broke`.
- A picture that did not load for want of a connection is tried again: three times over 40 seconds while it is on
  screen, and when the app comes back to the front. It stayed empty until it was scrolled away and back. One that is
  missing or broken is left as it was.
- On the web `receive` tells the app `Failed` when part of what was shared could not be read. The app never heard it.
- In a table that goes sideways, the column that names the row takes two lines before a name is cut. In one shown as a
  list, the name has the whole line at the largest text.
- Rather than be cut, these are set a little smaller: the hint of an empty search field, a label of one long word, and
  a navigation title once it has scrolled into the bar.
- Where the pointer is a mouse, words that wrap, and rows of more than two lines of them, keep the finger's room over
  and under. A row of two lines stays 44 points high.
- `chat.entry_box`: with nothing at one of its ends, the words keep a margin there. They stood against the edge.
- A test's picture shows an editor's words, where it had an empty box.
- A drag on an editor for many lines that seemed to move nothing now shows what it does. Where a tab bar or a header
  covers part of the editor, its words are drawn from where it has scrolled to, not from the first.
- On an iPhone, a drag that an editor's words cannot follow moves the page, as it does on Android, and the page glides
  on when let go. At either end of long words it moved nothing.
- On Android, the first quick drag on an editor scrolls it and leaves it there. As the finger lifted, the editor took
  the focus and jumped back to the caret.

## 0.2.9

Three faults of web apps put right. If you have built one with 0.2.7 or 0.2.8, build it again with this and put it on
your server.

- **A new build of a web app could keep running the old one's code.** Files that did not change were taken from the copy
  of the build before, and the browser then went on in that build's folder. Put a new build on your server: it puts
  right what the copies in people's browsers hold.
- In Safari on an iPhone, the strips above and below a web app have the app's own color, also in the dark.
- On the web, a page that stood still for four seconds while it started, on a slow phone or a busy computer, came up
  empty and saved nothing for as long as it was open. It now has what was kept. Where the browser itself is that slow
  and had nothing kept, what is changed is saved as soon as it answers.

## 0.2.8

Reads the words in a picture, brings Vein Desktop, a small Mac app for your projects and devices, and puts right what went
wrong on Android with no network, refused permissions and updates. Nothing in your app has to change.

- New package `ocr` (`vein add ocr`): the words in a picture, with their lines and where each stands, on iPhone, Mac and
  Android, read on the device. An Android app reads Latin letters, and Chinese, Japanese, Korean or Devanagari when its
  `app.json` says so, such as `"ocr": ["japanese"]`.
- A plugin can keep parts of itself back until an app's `app.json` asks for them by a word: `"android": {"brought_by":
  {…}}` in its `plugin.json`.
- A plugin's `plugin.json` can take words of `app.json` into what is built: `"{stripe.merchant_id}"` in its entitlements,
  `plist` or Android manifest, for a key it lists in `"config"`. An entry that `app.json` does not fill is left out.
- On Android two questions for permissions asked at once, such as `location.ask` and `notify.ask` as the app opens, are
  shown one after the other. The second was answered "no" without ever being asked.
- On Android `access` no longer answers `SettingsOnly` for a permission that was refused, then allowed in the settings,
  then taken away there again. Android asks for it again.
- On Android `transfers` say how far a download or an upload is from the first one on. They said nothing until the app had
  been left and opened again, and a download that had not heard from the server yet was not asked about again.
- On Android a connection that drops is `unavailable`, as on an iPhone, not `failed`, and the words say what to do:
  "The connection was lost. Try again." They were Java's, such as "unexpected end of stream". The same for a server that
  cannot be reached or does not answer in time, and for `push.register` without a network.
- On Android a web page that is cut off before it is whole is `Offline`, so a `webview.Browser` says to check the
  connection. It showed the system's code.
- On the web a change made in the same millisecond as the one before it, or after the clock was set back, is kept when the
  page is closed right then. It was lost.
- A download for an Android build that breaks off is tried again for about a minute, and what went wrong is said.
- `notify` says "Notifications are not allowed for this app." where it told the person to "Call notify.ask first".
- On Android a `trip` of an app with the location at all times goes on after the app is updated, as after a restart of
  the phone. It stopped without a word.
- With large text on a narrow phone, words that were cut now stand whole: a navigation title, a big number with its
  unit, the head of a fold, a date in a table's row and a sheet's title, which goes under its buttons. A button that
  fills the width takes a second line, and `avatar_group` shows as many faces as fit and counts the rest.
- A switch or tick row whose words wrap has air over and under them, the eye and the other buttons at a field's end
  stay inside the card, and the box beside a `label`'s symbol grows with the text.
- In markdown, a line with a box is a finger high under a finger, and a press on its words ticks it.
- Where the pointer is a mouse, a row of two lines is 44 points high, as one of one line is, and it was 52. Rows that
  hold a button, a picker or words of their own are as close. A finger's rows are as they were.
- `vein session places|open|again|code` says to a running `vein dev` what its keys would, from any terminal; `--json`
  answers a program.
- `"mac": {"window": {"width": 420, "height": 560}}` in `app.json` sets the size a Mac window has the first time the app opens.
- `vein desktop` builds Vein Desktop and opens it: a small Mac app with your projects and devices, to start and stop
  `vein dev`, turn on a simulator or an emulator, and drop an `.apk`, `.app` or `.ipa` on.
- `vein devices start NAME` turns on a simulator or an emulator without running anything on it.
- With a phone on the cable, an emulator that `vein` started is the one it goes on with, not the phone.
- `vein stop` ends this project's `vein dev` from any terminal, or `vein stop notes` the one that serves `notes`. It
  ends only a session that answers at its own door and never kills a process by its number.
- `vein ps` shows every session, those on an iPhone and in Vein Go too, and `vein ps --all` every project this
  copy of `vein` has run `vein dev` in, with what runs in it.
- `vein dev` has a door on this computer only, which Vein Desktop will ask it through: the way in is written to
  `.vein/session/`, readable by you alone.
- In a test, `p.rect` of words that are not there fails and says what to ask for, such as the row that holds them. It
  gave a rectangle of nothing, which most checks pass on. A test of yours that fails now had checked nothing.
- Tests and headless pictures count the room between wrapped lines, as a phone does. Code and other text with `leading`
  measured lower than it is, so saved pictures of wrapped text get taller.
- A markdown table that does not fit gives up words on a line, then room beside them, before a column goes off the side.
- A day of a month in a card is as wide as a finger where the card has the room.
- Two buttons under a heading stay beside each other, and no line of a loading tile's dim shows under its picture.
- On Android `passkeys` work before Android 14 too, on a phone with Google Play services, where Google's password manager
  keeps them. The plugin brings Google's `androidx.credentials` libraries now, which add 1.6 MB to an app that has it.
  Nothing changes for your app or your server.
- An Android app's licences list Google's `com.google.android.libraries` libraries, such as `googleid`, under Google's
  terms. A plugin that took one had it listed as open source.
- `vein dev web` says of a save that it was built when no open page answers within 3 seconds. A page in the background,
  or one of another project left open on the port, left the terminal silent. A page in the background now says so itself.
- `vein dev` keeps the compiler in memory only for Android, where that makes a save quicker, and only where 4 GB is
  free. Before, a compiler of 1 GB or more stayed for half an hour after the session ended. `vein ps` shows one that is
  there.
- `vein test` runs the tests of a large app in smaller groups of files where less than 20 GB of memory is free. A
  16 GB Linux computer no longer kills the run of Vein's own Gallery.
- On a Mac, Shift, Option and Control stay held until they come up: Shift+click in a `vein.table` picked one row and no
  range, and Shift+click on a column's head sorted by that column alone.
- On a Mac, `push` says `front: false` for a message that arrives while the window is minimised. It said `true`.

## 0.2.7

In short: long pages, lists and replies that stream in stay fast. Fields say what they hold and make a form, which the
phone and the browser fill in. Tab reaches everything and shows where it is. A web app loads about half as much on a first
visit, and opens on a bad network. Vein Go runs your project on an iPhone without a build. Android can draw with Vulkan,
to try. Controls and overlays take their words in one order: read "To change" below, `vein check` helps with it.

- `vein build web` and `vein dev web` work with any Xcode, and on a Mac with none of Apple's tools. Xcode 26's compiler
  cannot build for the web, and they ended with Blood asking for Homebrew's LLVM. Now `vein` gets Zig (about 55 MB,
  checked) the first time it needs it, and `vein doctor` says so.
- Two `vein` commands started at once in a new project no longer trip over each other: one could stop with "File exists",
  or with "Blood ended without saying how the tests went". Where Blood refuses to run tests, `vein test` says why.
- `vein.scroll_row` fades an end that has more beyond it, as `side_scroll` with `fade` does. It takes `e` like every
  other part. **To change:** `vein.scroll_row(mut v, "chips", 44.0, 8.0)` is `vein.scroll_row(mut v, e, "chips", 44.0, 8.0)`.
- On an iPhone, Bluetooth headphones are asked to go on playing while the app records or listens, and AirPods that can
  record in full quality are asked to (iOS 26). A headset's microphone is not taken otherwise: all sound would be as poor
  as a phone call.
- On Linux `vein dev` is told of saves by the system instead of looking eight times a second: a save is noticed in
  about 30 ms instead of 75, and an idle session takes a fifth of the processor time. A folder the system says
  nothing about (shared into a virtual machine, NFS) is looked at once a second.
- An app outside Vein's own folder: the framework beside `vein dev`'s copy is written only where it differs, not all of
  it before every compile.
- On iPhone, iPad and Mac `webview`'s `.Find`, and so the browser's Find in page, scrolls to the words and marks them
  orange. It selected them and showed nothing.
- On Android 14 and newer a `transfers.upload` of 20 MB or more, asked for while the app is on screen, is no longer cut
  off after ten minutes and started again: it is a transfer the person asked for, which the phone shows. It brings the
  permission `RUN_USER_INITIATED_JOBS`. `.Progress` comes for uploads on Android too, and an upload that is cancelled or
  asked for again stops sending: before, the old one could go on, and the app then heard nothing of the new one. An
  upload the person stopped, among the running apps or by force, stayed in `list` for good: the next `list` answers it
  "cancelled". Google Play allows the long kind of upload only where the person started it, so an automatic backup
  of large files is one to start while the app is away.
- On Android 13 and newer `location.address_of` and `find` use the system's newer calls, which wait for the answer
  without holding a thread. Nothing changes for your app.
- On Android `contacts.pick` no longer asks to read all contacts to read one. Android 17's picker is used where it is.
  An older Android gives the name and the one number tapped, and no addresses, unless the app had already asked with
  `contacts.ask`.
- On Android `geofence`'s fences are watched again after location was switched off and on: they stopped for good, without
  a word. An app that runs hears `Failed` while they are not watched.
- `vein measure APP android` also says Blood's part of a frame: what your app's own work and its view cost, beside the
  painting.
- A new app loads about 790 KB on the web, 30 KB more than in 0.2.6: forms, stops for the Tab key with their ring, menus on
  rows, and the way text gives way at large sizes. What a row costs of it stands in `docs/design/web-size.md`.
- On a Mac the first picture is no longer drawn under the window's three buttons and then moved down.
- `vein logs` shows the app's lines on a Mac and in the iPhone simulator: it asked the system's log for the app by the
  wrong capitals and found nothing.
- `vein dev` on Android draws one picture after a change of code, where it drew three: the change is on screen sooner.
- A download of an icon that meets a passing fault (a busy or failing server, a broken connection) is tried again for
  about a minute, every second time at another server that has the same files. A single 503 failed the build before.
- On Android 10 `location.once` no longer waits for ever indoors: the network and the satellites are both asked, and
  after 15 seconds it says that the phone does not know where it is.
- On Android the screen stays on while a `video` plays.
- On an Android 16 tablet or unfolded phone `screen.here` says that it cannot turn the screen, which `screen.lock` could
  not there.
- `motion.access` no longer answers `.CanAsk` for ever on a device that counts no steps.
- `scanner` on Android uses Google's released document scanner, 16.0.0, in place of its beta.
- On Android a `webview` page's `<input type="file">` opens the phone's file picker: it did nothing.
- On Android the app no longer closes when the system ends a `webview` page's renderer. The page is loaded again, and
  `Broke` says so if it ends a second time at once.
- On Android the privacy policy link on Health's permission screen shows your policy: it opened the app instead. To
  change: an app that names a Health permission names `"privacy_policy": "https://…"` in `app.json`, without which the
  build for Google Play now stops.
- A sheet at large text: what is in it no longer starts under the buttons of its bar, "Cancel" and "Done" are never
  cut (the bar's letters stop at 1.6 times their size), and a title with too little room between them stands under
  them. A button row whose words take several lines has its usual room above and below them.
- `vein dev` on the web says that `dbg()` writes nothing in a browser when you save code that calls it.
- Stopping `vein dev mac`, with `q` or Ctrl-C, closes the app it opened: its window stayed.
- `vein do`, its prompt, `run` steps and `vein mcp` take the words a test does, in the same order: what is `p.sees` in a
  test is `sees` there. New are `sees`, `gone`, `contains`, `activate`, `scroll_to`, `open_link`, `open_address` and `turn`,
  which turns the phone as `p.turn` does, in a real app too; with `--on web` or `mac`, where no window turns, a test
  that uses it is skipped and says why. A test gained `p.type(app, on, text)`.
  **To change:** scripts and agents' notes that call a tool the old way. Each old form says the new one and does nothing:
  | Old | New |
  |---|---|
  | `wait "Saved"` | `sees "Saved"` |
  | `wait "Saved" --gone` | `gone "Saved"` |
  | `scroll "Sign out"` | `scroll_to "Sign out"` |
  | `scroll --way down` | `scroll down` |
  | `open myapp://list` | `open_link myapp://list` |
  | `open /recipes/5` | `open_address /recipes/5` |
  | `swipe left "Inbox"` | `swipe "Inbox" left` |
  | `pinch 2 "Photo"` | `pinch "Photo" 2` |
  | `turn 90 "Photo"` (two fingers) | `pinch "Photo" 1 --turn 90` |
- A web app is 25 KB smaller before compression, about 7 KB as loaded: gaps in words are no longer filled with
  `std.text.replace`.
- `column`, `beside`, `padded`, `middle`, `framed`, `aside`, `buttons`, `callout`, `card_head`, `card_link`, `stat`,
  `stat_link`, `tiles`, `panes`, `steps`, `masonry`, `content_unavailable_with`, `split_view` and `sidebar_view` take
  a closure that holds another one: they stopped with "closure is second-class". **To change:** a function of your own that is given such a call
  is `@inline`.
- What `dbg()` writes is in `vein logs` on Android, in the iPhone simulator and on a Mac. Before, it was stripped from
  most of what `vein dev` built, and went nowhere from the rest. Debug builds are now Blood dev builds: a sum that
  overflows stops the app there, as it does on the web. They compute about 1.5 times as long as a released app.
- The first `vein dev` or build after 0.2.6 removes the old copy it kept in `.vein/live`.
- A long page no longer breaks lines that fit: past 1,024 different strings, the rest were given a guessed width. It
  showed in a long reply, whose later headings stood on two lines, and in parts that size to their words.
- `store` sells what is used up and bought again: name it with `store.consumables`, give it on `Paid`, then
  `store.finish`. On Android such a product could be bought once: after that `buy` said `Bought` and charged nothing.
  **To change:** an app whose `match` names every `store.Event` adds `Paid` and `Finished`.
- On an iPhone `store` listens from the moment the app starts, so that a purchase approved later, or made on another
  device, is heard without the app asking anything first.
- On an iPhone a photo from the live camera was a JPEG in a file named `.heic`. It is now HEIC where the phone makes
  that and `.jpg` where it does not. Photos, videos and `camera.preview` are level when the phone is held sideways.
- After `sound.speak` the person's music comes back: on an iPhone it stayed quiet until the app ended.
- `sound.play` and `sound.speak` no longer take the track of `player` off the lock screen, and the track turns itself
  down while words are read over it.
- On Android `sound.speak` turns other apps' music down while it reads.
- A plugin of your own holds a need for sound and leaves the phone's session alone: `answers.hold(.media)`
  (docs/plugins.md).
- While `recorder` records or `dictation` listens, what the app plays pauses and other apps' sound stops, and both go
  on after. After it the person's music comes back: on an iPhone it stayed quiet. A phone call or an alarm ends a
  recording or a dictation and keeps what there is.
- There is one microphone: `recorder.start` while `dictation` listens fails, and so the other way round.
- A `video` holds the sound only while it can be heard, so a muted one leaves the person's music alone. A camera video
  pauses what the app plays.
- Five tabs on a very narrow phone with large words are each as wide as a finger needs; they were 41 points.
- On the web `webview`'s `.Find` and `.Unfind` work in a page given as HTML: they did nothing there.
- In a project with several apps, `vein test` of one app could compile its test phones with another app's words when a
  second command ran beside it. The generated words are now the same for every command. **To change:** with words in more
  than one app, a test says whose its phone speaks: `p.words_of("notes")`.
- `vein logs` shows what the running app says, its own lines first: a word narrows it, `--all` adds the system's,
  `--follow` goes on. `vein ps` says what runs under `vein dev`, where, and how to stop it.
- While `vein dev` runs, `t` runs the tests and `l` shows what the app has said.
- `vein doctor --fix` mends what it can by itself and says each thing it did: a compiler that does not start is
  fetched again, the linker for web apps is set up, `vein` is linked into a `bin` of your own.
- `vein setup android --emulator` failed on a machine with no Android SDK ("Valid system image paths are: null").
  A machine that cannot run an emulator is told why, and `vein dev android` starts one without a window where there
  is no screen.
- On Linux without clang 16, where Vein links with Zig, `vein new` stopped at "unsupported linker arg", and a cloned
  Vein did not compile.
- A flick that is over before the app has drawn a frame for it moves a list by all of it, and turns a page or closes a
  sheet. A list did not follow the finger of one that waited while the app was busy, or of one shorter than a twentieth
  of a second, and only glided. A swipe of which a slow app was told no more than its two ends did nothing.
- A quick drag on a busy phone counts from 7 points past where the finger came down, not from the first place the phone
  said beyond that: a swipe between pages or a pull on a sheet or a viewer sometimes fell short, and a slider taken by
  its thumb lagged the finger by as much.
- `report.allowed` asks what the phone remembers of `report.allow`, answered with `report.Event.Allowed`, for a switch
  that shows the person's answer after a restart.
- `ai` answers what goes wrong in plain words, with the code `failed`: an iPhone or Android showed Apple's or Google's
  own error text. That text is in the log now.

**Speed**

- On Android a slow graphics chip paints screens with large rectangles, such as cards and sheets, much sooner, with
  the same pixels: the plain inside of each has a small program of its own. Timed only on an emulator that draws in
  software; a phone may gain little.
- A reply that streams into `vein.markdown` inside a `scroll` costs what a screenful does, however long it gets
  (`streaming: true`): only what is near the screen is built until it ends.
- A long block of code in `vein.markdown` costs what a screenful does: only the lines near the screen are made.
- A finger that comes down is drawn at the next frame, together with what it did until then: on a slow phone a flick
  that waited behind a slow frame costs one frame less.
- The first start of an iPhone or iPad app after an install or an update is quicker: a release build carries the
  shaders compiled, as the Mac does, and no longer compiles them when it first starts. On an iOS simulator the first
  frame came about a second sooner; a phone has not been timed. It needs Xcode's Metal compiler: where that is missing
  the build says so and the app compiles them as before. A `vein dev` build is made as before.
- A long `section` is far quicker: every row counted all the rows before it, so ten times the rows took a hundred times
  as long.
- A screen with thousands of rows opens several times faster: each new animation was looked for among all of them.
- Large text no longer makes a long list crawl where its rows stand their buttons one over the other: the order a screen
  is read in went through the whole list once for every such row.
- After a fling past hundreds of pictures on a slow network, those on screen no longer wait for the ones flown past
  (1 s instead of 18 s in a test with 400): one that has left the screen is no longer loaded.
- Android no longer runs out of memory when a list of large pictures is flung past.
- A screen of large photos takes much less memory in a browser, where it could end the tab.
- A kanban board or a grid with hundreds of cards scrolls many times faster: `board.columns` and `board.grid` are drawn
  again for a scroll only while a card is carried, and once each time it stops with a mouse over a card. A grid of more than about a thousand cards no longer redraws without
  end while nothing happens. `v.where_is` and `v.autoscroll` take `false` last where you make nothing of what moved,
  and then a scroll that moves it costs no draw.
- Pictures that were drawn and never seen are gone. On Android and in a browser a first start draws one picture before
  it is shown, not two, and coming back draws one before it is shown. An iPhone app draws two pictures as it starts,
  not three, and one as you come back to it. On Android's software emulator the start took as long as before.

**Forms**

- A button that `sends` (`.Go`, `.Send`, `.Done`) makes the fields before it a form: Return and the keyboard's key go to
  the next field, then send. A fault is shown when the person leaves the field or sends, goes while they correct it, and
  the first one is gone to and read out.
- A field says what it `holds`: the phone and the browser fill in sign-ins, new passwords, codes, addresses and cards.
  A password shows as dots, with an eye.
- What a password, a card or a code holds is not read back by `vein do` or in a test's steps.
- A test fills a field as the system does: `p.autofill`.
- An app with `"domains"` claims them as `webcredentials` too, so that an iPhone offers the site's passwords. Put that on
  [the site](docs/links.md#3-put-the-two-files-on-the-site) as well.

**Using a running app**

- `vein do` alone in a terminal is a prompt: the screen as a numbered list, `tap 3` or `tap Save`, Tab to complete,
  `record NAME`, `why`, `quit`.

**One name for each control and overlay**

- What a control is about, what it is now, what happens, then its options, last and with defaults. There is one `sheet`,
  one `menu`, one `picker`, one `stepper`: what had a function of its own is an option or a part said in the body.
- `vein.head`, `vein.leading`, `vein.trailing` and `vein.foot` work in a sheet, a screen, a cover and a tab view. Pressing
  a `check` says what the box is to be, as a `toggle` does.

**Battery**

- A pulsing symbol and a skeleton that are scrolled out of sight, under a cover or behind a sheet's dimming no longer
  keep the screen drawing. They go on where they are seen again.
- A pulsing symbol that appears on a page which nothing draws again now pulses. It stood still there, so such a page now
  draws while the symbol is seen.

**The web opens on a weak network**

- A built web app no longer shows nothing while its server takes the request and says nothing. When the page has not come
  after three seconds, the kept copy opens.
- A first visit, and the first one after you deploy, download about half as much: the offline copy is made from what the
  browser just fetched.
- A tab that stays open while you deploy goes on getting its own build's files.
- An app whose server sends the browser elsewhere, because it has moved or wants a sign-in first, is no longer hidden by
  its kept copy.
- A sign-in comes back to the app on hosts that send `back.html` to `back`, such as Cloudflare Pages. It did not once the
  offline copy was there.

**Keyboard**

- The keyboard shows where it is. Every stop of Tab wears a ring in the theme's ring color, following its corners:
  buttons, rows, switches, a table's cell, and a box that takes keys (`v.take_keys`). It comes with the keyboard and
  goes with a press: a tap or a click never draws it, and a focused button no longer looks pressed. A text field's own
  border stays its ring. A control of your own that shows the focus itself gives `focus_ink` a clear color.
  `Style.with_focus_for` is gone, and `focus_for` now does what it said: the ring of that stop goes round this box.
  The cell the keyboard picked in a table is filled quietly and wears the ring only while the table has the keys.
  A control or a chart drawn outside a `pane` and Vein's roots wears the theme's color too: some had the engine's
  red. For a control of your own there, `e.ringed(style)` gives it.
  **To change:** `vein.unseen()`, the style of a button that shows nothing of its own, is `e.unseen()`, a method of your
  Env: it carries the theme's ring color.
  | Old | New |
  |---|---|
  | `vein.unseen()` | `e.unseen()` |
- Tab and Shift+Tab reach every stop of a screen, also below the fold, and scroll it into view clear of a bar or a
  sheet's foot; a long list draws its next rows as you go. They stopped at what showed before. Up and Down in a box
  with `v.arrow_keys` scroll the same way.
- The dimmed strip beside a sheet, a menu or a popover is no stop of Tab: Escape closes what it belongs to. A press
  and a screen reader still reach it.

**Android**

- Android can draw with Vulkan, picture for picture the same as with OpenGL ES, which is still what an app gets. To try
  it, put `"android": { "painter": "auto" }` in app.json: Vulkan where the phone's driver can be trusted with it, and
  OpenGL ES everywhere else and after a crash. It has not yet run on a real phone. The log says which one runs.
- `vein measure APP android` measures both, and also says what a frame took of the processor and how much memory the app
  held.

**Tests in the real app**

- `vein test --part 2/6 --report` writes `.vein/report/part-2-of-6.html`, so the reports of all parts can lie in one
  folder.
- `vein test --watch --on web` (or sim, mac, android) plays only the tests that use something in a file you saved, and
  those that have not passed there yet.
- `p.contains(field, words)` checks what a field holds, without a screen and in the real app. `p.insert` and `p.enter` now
  reach the real app too, and `p.write` replaces all a system field holds there, as it does without a screen.
- `vein test --junit /a/whole/path.xml` writes that file. It wrote one under the project's folder.
- A test run that the computer stopped for want of memory says so, and that `--part 1/4` splits it.

**Plugins**

- `vein go sim` or `vein go phone` puts Vein Go there, an app that runs your project's code as you save without
  building your app, and serves the project to it. `vein dev` shows the code it scans with `e` or `--lan`.
  See [Vein Go](docs/platforms.md#vein-go).

**Bar codes on Android**

- `barcodes` reads with Google's ML Kit in place of ZXing, so bar codes are read on Android too: QR, EAN-8, EAN-13 (and
  UPC-A), UPC-E, Code 39, Code 128, PDF417, Aztec and Data Matrix. The model is in the app, so nothing is downloaded.
- Seen on an emulator: a large Aztec code is not read within a few degrees of straight, and a large Data Matrix not at
  one slant; at a slightly different angle both read.
- On an x86 emulator before Android 14 the camera says that codes cannot be read there: its ARM translator cannot run
  Google's reader. Test on Android 14 or newer, or on a phone.
- With `barcodes` the APK is 4.6 MB bigger, for arm64, the only processor that goes in: 2.1 MB Google's reader, 1.1 MB
  Java code, 0.6 MB its models, 0.5 MB resources and 0.1 MB licence texts. Once installed it takes 4.9 MB more, where
  Android unpacks the reader.

**Smaller on Android**

- The native libraries are squeezed in the APK, which Android unpacks at install as it did before. `gallery` goes from
  15.5 to 10.3 MB, and an app takes that much less room on the phone. Nothing to change.
- `board.columns` makes only the cards near the screen, as `vein.list` does, so a board of thousands costs what a
  screenful does. A card far down is made when it comes near, so it cannot `v.reveal` itself before that.

**Fixed**

- Two wheels of a mouse turned at once zoom and move tilted ground in one smooth movement. The sideways one put the ground where
  the zoom was going to end, so that it jumped. By itself a clicking wheel now glides sideways, where it went in steps, and two fingers
  that move the ground while it still zooms no longer cut the zoom short.
- On Android the app died when the camera was taken from it just as it opened, as with two camera views on one screen.
  It answers `Failed` now.
- On Android `haptics` buzzed with the phone's touch feedback turned off.
- On Android 11 and 12 `photos.pick` and `pick_videos` show the photo picker where the phone has it, as from Android 13,
  in place of the file browser.
- On Android `location.compass` answered from magnetic north, and from the top of the phone however the app was turned.
  It says true north where the app may know the place, and follows the screen.
- On an iPhone and iPad `location.compass` answered from the top of the device however the app was turned. It answers
  from the top of the screen now, as on Android.
- On Android `camera.preview` showed the picture sideways while the app was in landscape.
- On Android `camera.live` showed the picture upside down while the app was in landscape.
- `camera.take_video` on an Apple device whose camera cannot record, such as the simulator, answers `Failed` instead
  of ending the app.
- `photos.save` on Apple devices saves a picture that `photos.pick` gave: the library refused it for its name.
- `compose.mail` on Android opens the mail app. It always answered that no app on the phone writes email.
- On iPhone and iPad an app hears `application.Event.Inactive` as it is left, not only when it is back. What it changes
  on hearing it, such as pausing a game or stopping a timer, is drawn and kept.
- A Mac app hears `application.Event.Inactive` when another app comes in front of it, and `Active` when it is back, as
  on the web and Android. What it keeps is written at once then.
- On a Mac, `report` hands over what waits as you switch to another app and sends again when you are back, and
  `widgets`, `receive` and the clock of `application.watch_clock` look again then. They heard of neither. A plugin of
  your own hears both as `BloodLeft` and `BloodBack` (docs/plugins.md).
- A `vein.list` scrolled down followed its top row when the app moved that row elsewhere: the page jumped after it. It
  stays with the rows that stayed.
- A `vein.list` scrolled back up through rows that had not been drawn yet jumped when they turned out higher or lower
  than guessed. What is on the screen stays where it is.
- On iPhone and Mac, Return in a list of a `vein.markdown_editor` from `vein do` or from a test on `--on sim` or
  `--on mac` starts the next line with its bullet. It did not.
- An icon button said as `vein.leading` or `vein.trailing` stands on its ground in the bar, as the bar's own do. It had
  none.
- A long `v.lazy` list no longer lets what you read move when several rows above the screen turn out taller than
  guessed at once: not all of them were counted.
- A row that comes to the top of its card, because the ones before it go, keeps what it has going: a tick on its way
  jumped to its end.
- A screen reader says whether a row that opens is open or closed. Android said neither, an iPhone neither (it does
  from iOS 18 now), and a browser nothing for a closed one. For a part of your own: `v.describe_open(open)`.
- `"background_recording"` in app.json was refused with "which nothing reads": an app could not turn on recording while
  it is away.
- A `vein.tree` with more lines than the screen holds could not be scrolled. It is as tall as its lines now, as a
  `vein.list` is, so a page scrolls it, and a line carried to an edge takes the page along. What stands after a tree
  follows its last line.
- `v.reveal` and `v.top_in_scroll` in a row of a `vein.list` go to where the row is: the page was scrolled to where
  the rows in sight begin, so that a row a search of the settings found could stay below the screen.
- A page where a line of a tree had been carried, or where a search of the settings had jumped to a row, was drawn
  again at every step of a scroll from then on. It is not. `v.top_in_scroll` takes `false` last, as `v.where_is` and
  `v.autoscroll` do, where nothing has to be drawn by what moved.

**To change**

- in your app: `keyboard: .Email` on `vein.FieldOptions` and `ui.FieldSpec` is `holds: .Email`, and `ui.Keyboard` is
  `ui.Content`.
- in your app: `vein.secure_field(mut v, e, key, hint, value, new, send)` is `vein.field` with
  `vein.FieldOptions { hint, holds: .Password }`, or `.NewPassword` where `new` was true.
- in your app, only if a `match` on `ui.Input` has no `_`: it takes a branch for `Fill`.
- in your app, only if a `match` on `report.Event` has no `_`: it takes a branch for `Allowed`.
- in your plugin, only if its `plugin.json` has `"web_credentials"`: take it out. Every app with `"domains"` shares
  sign-ins with its site.
- in your app, if it has a `vein.lazy_section`: it takes the words over and under the card and each row's key now.
  `lazy_section(v, e, key, count, guess) { }` becomes `lazy_section(v, e, key, count, guess, "", "", { i => i }) { }`,
  which behaves as before; give the row's own key in place of `i`, such as a task's id, and a tick or a swipe stays with
  its row when rows before it go. Right under a `heading` the card now sits as a `section` does.
- in an app with `barcodes`: ML Kit sends Google figures about its own use (not pictures, not codes), so say so in your
  privacy notice and in Play's Data safety form ([device](docs/device.md#the-camera-and-other-pictures-that-move)). The
  app now asks for the `INTERNET` and `ACCESS_NETWORK_STATE` permissions.
- in a package of your own that reads codes (`"provides": { "codes": … }`): the class is now a
  `(android.media.Image, Int, (String?) -> Unit) -> Unit`. It gets a camera frame and how far to turn it clockwise, and
  calls the last one once with what it read.
- in your app, if it corrected `location.compass` itself, for a turned screen or on Android for true north: leave that
  out.
- in your app, the calls of controls and overlays. `vein check` says the new name of one it no longer knows.
  | Old | New |
  |---|---|
  | `button(key, words, spec, msg, symbol)`, `split_button` | `button(key, words, msg, spec, symbol)`; `spec` can be left out where there is no symbol |
  | `menu(key, from, actions, checked, send)`, `button_menu`, `menu_on`, `menu_beside` | `menu(key, actions, from, send, MenuSpec { place, checked })` |
  | `picker_segmented`, `picker_segmented_sized`, `picker_inline` | `picker(key, choices, chosen, send, PickerSpec { look, height, text })` |
  | `picker_menu(key, words, choice, msg)` | `row(key, Row { title: words, value: choice, tap: .Some(msg), ends: .Menu })` |
  | `stepper(key, words, value, min, max, send)`, `stepper_with` | `stepper(key, words, value, send, StepSpec { min, max, by, name })` |
  | `slider(key, words, value, range, send)` | `slider(key, words, value, send, range)` |
  | `icon_button_sized(key, words, symbol, points, color, msg)` | `icon_button(key, words, symbol, msg, IconSpec { points: .Some(points), color: .Some(color) })` |
  | `action_button(…, msg, labelled, open)`, `floating_button` | `action_button(…, msg, ActionSpec { labelled, open, floats })` |
  | `copy_words_button` | `copy_button(…, CopySpec { words: true })` |
  | `check(key, words, on, msg)` | `check(key, words, on, { _on => msg })` |
  | `hold_button(key, words, sign, msg, loud, starts, ends, signs)` | `hold_button(key, words, msg, HoldSpec { sign, signs, loud, starts, ends })` |
  | `prompt(…, hint, value, actions, write, send)`, `prompt_field` | `prompt(…, value, actions, write, send, FieldOptions { hint })` |
  | `footed_sheet`, `sheet_with`, `layered_sheet`, `sheet_foot` | `sheet`, with its parts said in the body |
  | the `over` of a `layered_sheet` | a `vein.foot` of a sheet with `floats` |
  | a sheet's `foot` with margins of its own | `vein.foot`, with `SheetBar { own_foot: true }` |
  | `cover_with`, `navigation_with`, `screen_with`, `tab_view_with` | `cover`, `navigation`, `screen`, `tab_view`, with `vein.leading` and `vein.trailing`; inside them use your own `Env` |
  | `card_with`, `card_foot` | `card` with `CardSpec {}` and `card_head(spec) { actions }` first in it; `vein.foot` |
  | `description_list_with` | rows: `row_with` |

## 0.2.6

- A long `vein.list` (some hundreds of rows) no longer scrolls on past its last row: a fast flick or a hard wheel spin
  could leave it thousands of points past the end, on an empty screen.
- On Android a `trip.watch` started while the phone's location is switched off reports once it is switched on: it
  showed its notification and said nothing, ever.

**Speed**

- Shift choosing many rows of a `vein.table` (a shift-click, or shift with the arrows, Page Down or End) is quick however
  many it takes. At 10,000 rows it could hold the app for a third of a second, at 100,000 for half a minute.
- A closed `vein.combobox` no longer looks at its options, and an open one looks through them once in each drawing and
  copies only the ones it shows. With 100,000 options a typed letter took some 65 ms and takes under 7.
- A `vein.table` no longer stops the app when shift and an arrow are pressed after rows have gone from it.
- What comes by itself (an answer of the database or the network, a sensor, `cmds.at`, timers of `cmds.after` due
  together) no longer draws the screen each time. `update` runs as each one comes, and the view is drawn once, at the
  next frame, for all of them. An app that gets many answers in a row, with a long list on screen, is many times quicker
  through them. A hidden tab is no longer drawn for what arrives. `draw` no longer sees what stood between two answers
  of one frame.
- A kanban board or a grid with hundreds of cards scrolls many times faster: `board.columns` and `board.grid` are drawn
  again for a scroll only while a card is carried. A grid of more than about a thousand cards no longer redraws without
  end while nothing happens. `v.where_is` and `v.autoscroll` take `false` last where you make nothing of what moved,
  and then a scroll that moves it costs no draw.

**Parts**

- Rows are two functions. `vein.row` is the row of a list: a title, and if you like a caption, details, a picture and a
  value; `vein.row_with` adds a control of your own at its end. `vein.cell` is the place a row stands, for content of your
  own. Both take a tap, an arrow and `actions`. An `unfold` among a section's rows draws rows of that card, and a
  `section` inside a section sets its rows a step in: docs/components.md, "Rows".
- `vein.heading_with(key, words) { }` is a heading with your own buttons at its end, such as "See all" or "Edit".
- A `pager` takes `arrows: false` and `said`, what a screen reader says for the page shown. `week_strip` is built on it:
  a screen reader steps through the weeks as through pages, with no "Previous week" and "Next week" buttons of their
  own, and what is under the strip stands a point higher.

**Text that fits**

- The keys of pie and radar charts, the stages of a funnel and the names beside bars lying down grow with the text,
  set in the caption size like the names under a chart (13 points, not 12). Where a name has no room beside its numbers
  or its bar, they stand under each other.

**Typing into the system's own fields**

- `vein do` and `vein test --on` tap and type into long, growing and secure fields, on every system. What goes into a
  secure field is not said back and not written into a report or a recorded test.

**Tests in the real app**

- `vein test --on sim`, `--on mac` and `--on android` play the tests marked `.replayable()` on a simulator, as a Mac app
  and on a phone or emulator, as `--on web` does in a browser. They run a copy of the app named with `.veintest`, so the
  app you use stays as it is. [In the real app](docs/testing.md#in-the-real-app).
- A test that fails there stands on the page of `vein test --report`, with what each step did and a picture of it.
- `--repeat 20` runs every test twenty times there and says how often each failed. `--retry 2` runs a failed one again
  and marks a test that needed it with ⚠ and the attempt that passed, never ✓.

**Plugins**

- A plugin with no file for a platform answers `here()` there with `.NoneHere` by itself: `livephoto.here` on Android
  is an answer now, not a `missing` failure.
- `icon-dark.png` and `icon-tinted.png` beside `icon.png` are what an iPhone shows with dark and tinted icons.
- A plugin has `end()`, on the web `gone()`: called once when the app it belongs to goes while the process goes on, as
  when a project is closed in Vein Go. See [plugins](docs/plugins.md#ending-with-the-app).
- A plugin whose work the system goes on with after the app is gone says `"lingers": true` in plugin.json, so that
  Vein Go can end it for a project that is closed.
- A finger on a toggle, a checkbox, a choice, a slider, a stepper, a row, a menu or a button no longer closes the
  keyboard of the field you are typing in, and the caret stays where it was. A tap beside everything closes it, as do a
  sheet or an alert that comes over the field, and `application.hide_keyboard` where a button should. A click with a
  mouse moves the focus to what it clicks, as before. A menu of your own, drawn over the page, says
  `v.keeps_keyboard()` to leave the field its keyboard.

**Keyboard**

- On Android, going from a field to a native text view such as `vein.growing_field` took two taps: the keyboard closed
  on the first.
- On iPhone `application.drag_hides_keyboard` closes the keyboard of a Blood field too: it came straight back before.

**A mouse and the keys, for a component of your own**

- `v.hover()` says where a mouse or a pen is over a box, and can move a `View.follow` with it without running `draw`.
- `v.take_keys()` makes a box a stop of the Tab key and returns Left, Right, Home, End and Escape; `v.has_keys()` says
  whether it has the keyboard. Neither needs a message of your app's.
- In a test, `p.mouse()`, dark mode and other settings changed after the first draw reach the app before the next
  action, not after it.

**The tool**

- A changed word, size or colour in a view is on the screen before the compile is done, in a few hundredths of a second
  on a Mac; the compile follows as before. `vein dev` compiles a copy of your app for this
  ([how](docs/design/literal-reload.md)); `--exact` turns it off. Each save's line says where its time went.
- `vein plugins`, and `vein add` without a name, list the parts for the screen (`chart`, `markdown`) as well as the
  features of the device; `--json` gives both.

**The device**

- Each `library.Item` says whether it is a `favorite`, so that a grid can draw a heart.
- A plugin may name attributes of Android's `<application>`, under `"android": { "application_attributes": … }`. Two
  that give one of them different values stop the build.

**Parts said inside the body**

- `vein.foot`, `vein.leading` and `vein.trailing` say a part of the component around: what stays under what scrolls, and
  what stands in its bar. A sheet and a screen keep all three, a card its foot, a tab view what stands beside its bar.
  With no `foot` no room is kept for one.

**Look**

- A disabled button keeps a quiet ground, in light and dark: a large one showed only its words.
- The colour a colour panel shows is as high as the field beside it.
- The boxes of a code field are theme sizes (`code_w`, `code_h`, `code_text`). On a desk, the arrows of a date picker
  and the − and + of a stepper follow the sizes for a mouse.

**Menus**

- A menu lies over everything wherever it is declared, as an alert and a sheet do: you no longer have to draw it at the
  root of your screen.

**Keeping data**

- What `App.save` gives is written the same way everywhere: at once, at most once a second while the app is busy, and at
  once when it is left ([when it is written](docs/start.md#when-it-is-written)). An Android app that changed all the time
  saved nothing while it was open. The web keeps it in IndexedDB: a page is no longer held up after every change, and a
  state of more than 3 MB is kept. What was kept before is moved over on the first start.

**Charts**

- A mouse over a chart shows the value under it as a finger does, and Tab reaches a chart: Left, Right, Home and End
  step through its values and Escape lets go. A screen reader says the step the arrows come to.

**Markdown**

- `vein.markdown_editor` writes Markdown as it is: marks fade beside the words they style, Return goes on with a list, an
  address pasted over words links them, buttons stand over the phone's keyboard, and a wide window can show the result
  beside. Keep a `vein.MarkdownDraft` and give it what the editor says with `take`.
- Its parts serve other things: `vein.styled_editor` is the system's editor with looks you give the words (code in color,
  say), with `vein.markdown_styles` and `vein.markdown_edit`.
- Tried in Chromium and an iPhone simulator. The Android app builds and was not run. An older browser without
  `contenteditable="plaintext-only"` shows a plain text box, where the buttons and Command+B do nothing.

**Fixed**

- A picture pinched larger and dragged shows the part that comes into view, in `vein.viewer` and in any box of a
  `vein.zoomable` that cuts what is in it. On an iPhone or a Mac, part of the screen stayed blank.
- An app with `webview` did not start on iOS 18's simulators, which lack a library of Apple's that finding words in a page
  asked for.
- `vein measure` on a simulator says so, with what the app said last, when a start ends without a first frame. It said
  nothing before.
- A flick that reaches the app in only a few steps, as a testing tool's swipe does, moves a list by all of it, and turns
  a page or closes a sheet. Fingers were not affected.
- After the app's logic has stopped on an error, `application.stay_awake` no longer holds the screen on, on iPhone and Android.
- `library.delete` on Android 10 answered `Deleted` for a picture the app had not saved, and the file stayed on the
  phone. It deletes it now, and `Deleted` names only what is really gone, on every version.
- `vein.styled_editor` and `vein.markdown_editor`: words your app changes (capitals, a limit, a filter) reach the editor.
  An edit or words of yours that arrive after more was typed, or while a keyboard composes, go in around what was
  typed. A picture pasted on the web no longer takes the selected words away.
- A caret you place after words changed, as behind a mention chosen with the keyboard, is no longer lost.
- `vein.styled_editor` on iPhone and Android: words pasted over others that start the same keep their looks.

**To change**

- in your plugin, if it has something of its own called `end()` or `scope`: rename it. A plugin's `end()` is what the
  host calls when the app it belongs to goes, and `scope` is what stands in front of the names it keeps things under.
- in your app: `.Here(yes)` of `search` and `shortcuts` is `.Here(here)`, as the others: `yes` was `here == .Yes`.
- in your app: the row functions are now `vein.row`, `vein.row_with` and `vein.cell`. A `Row` keeps its words, so pass a
  variable as `name.clone()`, and a generic part of your own that draws a row needs `Msg: std.Clone + std.Storable`.
  | Old | New |
  |---|---|
  | `row(key) { }` | `cell(key, vein.Cell {}) { }` |
  | `row_button(key, RowButton { said, hint, actions, ends_in_button: true }, msg) { }` | `cell(key, vein.Cell { tap: .Some(msg), said, hint, actions, ends: .Button }) { }` |
  | `setting_block(key) { }` | `cell(key, vein.Cell {}) { }`; put a `v.col` in it for more than one thing |
  | `navigation_link(key, words, symbol, detail, msg)` | `row(key, vein.Row { title: words, picture: .Symbol(symbol), value: detail, tap: .Some(msg), ends: .Arrow })` |
  | `labeled_content(key, name, value)` | `row(key, vein.Row { title: name, value })` |
  | `setting(key, title, SettingSpec { symbol, caption, command, flash }) { }` | `row_with(key, vein.Row { title, picture: .Symbol(symbol), caption, detail: [.Code(command)], flash }) { }` |
  | `setting_link(key, title, spec, value, choose, msg)` | `row(key, vein.Row { title, value, tap: .Some(msg), ends: .Menu })`, or `ends: .Arrow` |
  | `value_button(key, words, value, choose, msg)` | the whole row: `row` with `value`, `tap` and `ends` |
  | `item_row(key, Item { .. })` | `row(key, vein.Row { .. })`: `lead` is a `.Words` detail, `unit` goes into `value`, `button` is drawn by `row_with` with `ends: .Button`, `tap` is `.Some(msg)`; `said` and `hint` are gone |
  | `item_row_with` and `ItemPicture.Own` | a `cell` of your own |
  | `disclosure_group(key, words, open, msg) { }` | `row(key, vein.Row { title: words, tap: .Some(msg), ends: .Open(open) })`, then `unfold("${key}.inside", open)` with a `section` in it |
  | `folding(key, words, open, msg) { }` | a `cell` with `ends: .Open(open)` and a `heading` in it, then `unfold` |
  | `section_heading(key, words) { }` | `heading_with(key, words) { }` |
  | `group_box(key, title) { }` | `card`, or a `section` of its own |
  A theme still tunes rows that lead on as `.Link` and rows that open as `.Disclosure`.
- in your app, only if it has a table: what `TableRows.row_cell` answers is now `vein.TableCell`, not `vein.Cell`.
- In looks: a row's symbol is centered, gray and as big as the body text asks, its title is in the body weight, the
  value is gray, and the lines between settings rows stop at `theme.space.line_inset` like every other row's. Where the
  words, the value and what stands at a row's end do not fit side by side, the value and the end stand under the words;
  at twice the text and more the picture may stand over them too. A heading that opens has its arrow at the far end.
- `application.open("example.com")`, an address with no scheme, still opens nothing, and a development build now says
  so in its log, with the address to write: `https://example.com`.
- in an app with `library`: on Android 10 it now asks for the older kind of access to the storage
  (`requestLegacyExternalStorage`, and `WRITE_EXTERNAL_STORAGE` up to Android 10), and the person is not asked about
  each picture there.
- in your app, if you use `v.keeps_focus()`: it now covers every button and text field inside the container, however
  deep, not only those directly in it. Where a button deeper inside should take the keyboard away, move it out of the
  container.

## 0.2.5

**Speed**

- Long screens scroll, and are typed in, many times faster: a long chat, a long answer or code block, a list of
  thousands of rows that are all there. What a screen reader is told was looked up with a search through everything on
  the screen for each thing on it, in every frame.
- A long text scrolls smoothly in a browser and on Android, and shows to its end: only the lines on screen are drawn. Past
  some 300 lines on a phone, every frame was made twice over, and in a browser most lines could be blank. On iPhone and Mac a
  long text costs less in each frame too.
- A screen full of lines with emoji stays drawn from one frame to the next, in a browser and on Android.

**Parts**

- `vein.bottom_accessory` is a bar of your own over the tabs, for what is playing or under way. `vein.progress_parts`
  takes `next:`, which makes the step to do now stand out.

**Text that fits**

- A label of up to three words is no longer broken inside a word: it keeps one line, cut with "…".
- A line that shrank no longer stays small after its box grew by an animation: one more frame lays it out standing.
- Section headings, the labels of stats and the column titles of tables are set smaller before they are cut.
- Gaps grow with the text up to 1.35 times and no further (`theme.space.grows_to`), so that at the largest sizes the
  room goes to the words.
- A choice card stands its symbol, words and mark under each other where they do not fit side by side.
- The names under a chart go on to the next line at large text instead of being cut.
- Emphasis in `vein.markdown` and `vein.rich` leans again with a theme's own font (it stood upright), and `e.type_at`
  takes `ui.FACE_ITALIC`. Alert titles, list numbers, footnote marks and `vein.rich` are set in the theme's font, not
  the system's.

**One line for the eye**

- A small title with nothing before it starts where the page's cards do, not 4 points past them.
- A field that stands alone starts its words as far in as a row does: `theme.size.field_pad` is 16 points, 12 with a
  mouse (they were 14 and 10).

**The device**

- `camera`, `photos`, `sound` and the new `recorder` each ask only for what their own job needs. An app that only lets
  one choose or save a picture carries no camera, microphone or read-all-photos permission on either phone.
- `camera.take` and `camera.take_video` open the phone's camera app; `camera` has `here`, `access` and `ask`.
- `photos.save` adds a picture or a video to the person's photos, asking only to add.
- `library` changes what is there: `delete`, `favorite` and `add_to` an album, each asking only the system's own
  questions. `library.access` says how much the app may see.
- `recorder` records the microphone: `start`, `finish`, `cancel`, and `here`, `access` and `ask`.
- A plugin of yours can use what another one brings, without naming it: `"provides"` and `"wants"` under `"android"` in
  plugin.json. [One package using another](docs/plugins.md#one-package-using-another).
- A build for Android says so when the app reads codes with `camera` and nothing in it reads them there.
- Every `here` answers with a `native.Here`, so an app can say why not: `.NotSetUp` without a Firebase project, `.TurnedOff`
  with Bluetooth off.
- `location`, `geofence`, `trip`, `ble`, `motion` and `dictation` have `access` and `ask`, as `notify` has.
- A place is `lat` and `lon` everywhere.
- No word means two things: `ask` asks the person for leave, `finish` ends what you opened.
- What a call began ends with the same words everywhere: `unwatch` for what listens (`location`, `motion`, `health`,
  `ble`, `screen`, `device`, `application`), `cancel` for what is at work (`player`, `ai`, `dictation`, `sound`), `finish` for what you opened
  (`http.finish` for a socket). `native.stop` still ends any call.

**Events, errors and crashes**

- `report`, a new package: `report.event` and `report.error` go into a small queue on the phone that survives restarts and
  no network; `report.heard` gives them back in batches for your app to send where it likes, and `report.sent` forgets
  them. When your Blood code stops, that is in the queue too, without a call.
- A plugin of your own can hear that the app's Blood code stopped, while it opens or saves too (docs/plugins.md).
- An iPhone and a Mac now say "Something went wrong." with a button "Start again" when your Blood code stops, as Android
  and the web do. They kept the last picture before, or stayed blank. A screen reader is now told at once on all four.

**Fixed on a Mac**

- An app could stop taking clicks and keys for good once the system had shown its list of suggestions over a text field.

**For agents**

- A line of a log or of `vein do requests` hides more: what follows `--password` and `<password>`, a header or a JSON
  field named for a key, a code or a PIN, JSON written into an address, a signed link that names a button. `type` and
  `why` no longer repeat what went into a password field. A secret in the middle of a plain sentence is not found.
- A step with a value that cannot be read, such as `--seconds 3s`, is refused and says what the option takes.

**What a screen reader hears**

- A funnel, a heat map or lying bars with nothing to show still say what they are of.

**Keyboard**

- With only a keyboard: Shift+F10, the Menu key or ⌘ Return opens what can be done with the row that has the focus, in a
  `list`, a `swipe_row`, a `context_menu` and anything with `on_hold`. A row with actions is one stop for the Tab key,
  and after "Delete" the focus is on the next row. A menu opened like this starts on its first line that takes nothing
  away.
- A held Return or Space presses once: it no longer goes on into the menu, dialog or row that the press opened.
- A tap near the left edge of a swipe row could press "Delete", which is only there for a screen reader. It no longer
  can.
- The F keys reach the app in browsers, on Android and on iPhone and iPad: F2 renames in a tree there now too.

**To change**

`sui` is `vein` now. In the app's folder, with its files committed first:

```sh
git ls-files -z '*.blood' | xargs -0 perl -pi -e 's/\bsui\b/vein/g'
```

A plugin whose name changed changes in package.blood too.

| Before | Now |
|---|---|
| `sui`, in code and in `package.blood` | `vein` |
| `vein modules`; `module` in a `Reply` or `Answer` | `vein plugins`; `plugin` (`r.plugin == "health"`) |
| In a plugin of your own: `module.json`, and `module` in Swift, Kotlin and JavaScript | `plugin.json`, and `plugin` on a view, a call and what is delivered (`plugin.activity`, `native.plugin("notify")`) |
| `home`, the plugin, and `home.` in code | `widgets`. `widget`, which a widget is drawn with, keeps its name |
| `speech`, the plugin: `speech.` in code, `speech.fake`, and `"speech"` in app.json | `dictation`, `dictation.`, `dictation.fake`, `"dictation"` |
| `model`, the plugin: `model.` in code, `model.Answer` | `ai`, `ai.`, `ai.Answer` |
| `sound.say(words, language)` | `sound.speak(words, sound.Voice { language })`; without the voice it reads as the phone does |
| `people.pick`, `people.all`, `people.Contact` | the same names under `contacts`: `vein add contacts` |
| `people.add`, `agenda`, `remind`, `reminders`, `people.Appointment`, `people.Reminder` | the same names under `calendar`: `vein add calendar` |
| `people.finish`, `.Finished(id)` | `calendar.complete`, `.Completed(id)` |
| `people.here`, `.Here { contacts, reminders }` | `contacts.here`, `.Here(here)`: `contacts` was `here == .Yes`. `calendar.here`, `.Here(here)`: `reminders` was `here.reminders == .Yes` |
| `background.download`, `upload`, `cancel`, `background.Transfer` | the same names under `transfers`: `vein add transfers` |
| `background.transfers`, `.Transfers(names)` | `transfers.list`, `.Names(names)` |
| `.Progress`, `.Transferred`, `.TransferFailed` of `background.Event` | of `transfers.Event` |
| In a test, `background.fake.transferred`, `.transfer_failed` | `transfers.fake.transferred`, `.transfer_failed` |
| `review.ask` | `review.request`: `ask` is what asks for a permission |
| `web.outside` | `application.open`: `vein add application` |
| `geofence.watch`, `unwatch`, `geofence.Watch`, `geofence.Event.Moved` | `trip.watch`, `trip.unwatch`, `trip.Watch`, `trip.Event.Moved`: `vein add trip`, and ask with `trip.ask`. A trip needs the location only while the app is in use; after a restart of the phone it goes on by itself only where `geofence.ask` got it at all times |
| `motion.watch_steps` on Android, nothing said in app.json | `"android": { "permissions": ["ACTIVITY_RECOGNITION"] }` in app.json: an app that only reads tilt no longer declares it |
| `phone`, one package | `application`, `device` and `cellular`: an app carries only what it uses. Android's permission for the phone's basic state now comes only with `cellular`. While the app is away, only the newest time, battery and network wait for it |
| `phone.watch_clock`, `now`, `locale`, `open`, `can_open`, `open_settings`, `hide_keyboard`, `drag_hides_keyboard`, `stay_awake`, `Clock` | the same names under `application`, as `application.open` |
| `phone`'s `.Active`, `.Inactive` | `application.Event` |
| `phone`'s `.Started`, `.Opened(link)` | `native.life(r)`, which needs no package |
| `phone.watch_battery`, `watch_network` | `device.watch_battery`, `device.watch_network` |
| `phone.address`, `.Address` | `device.network_address`, `.NetworkAddress` |
| `phone.cellular`, `.Cellular` | `cellular.about`, `cellular.Event.About` |
| `phone.about`, `phone.device`, `.About`, `.Device` | `application.about` (name, id, version, build, installed, source) and `device.about` (maker, model, system, tablet, simulator, memory, cores). Language and country are in `application.locale`, the time zone in the clock's `place` |
| In a test, `phone.fake.locale`, `.device`, `.cellular`, `.address` | `application.fake.locale`, `device.fake.about`, `cellular.fake.about`, `device.fake.network_address` |
| `testing.Way` | `drive.wire.Way`. `.Left` and the others read as before |
| `vein.Now`, `vein.now_bar`, `vein.now_bar_with` | gone: draw what is under way on a `vein.bottom_accessory` (docs/components.md, "A bar of your own over the tabs") |
| `photos.take`, answered `photos.Event.Picked` | `camera.take`, answered `camera.Event.Photo`: `vein add camera` |
| `photos.record`, answered `photos.Event.Picked` | `camera.take_video`, answered `camera.Event.Video(path)` |
| `camera.Event.Photo(path)` | `.Photo { path, width, height }` |
| In a test, for what `camera.take` or `shoot` answers | `Dep { name: "camera.fake", allow_ffi: true }` and `camera.fake.photo(path)` |
| A `match` on `camera.Event` or `photos.Event` without `_` | `camera.Event` has `Here` and `Access` too, `photos.Event` has `Saved` |
| `sound.record`, `sound.Event.At`, `sound.Event.Recorded` | `recorder.start`, `recorder.Event.At`, `recorder.Event.Recorded`: `vein add recorder`, and `recorder.finish` ends it. An app that only plays or reads aloud no longer carries the microphone permission |
| `camera` on an iPhone, without a word about the microphone | a live video asks for it, with "Records sound with your videos.". Your own words: `"plist": { "NSMicrophoneUsageDescription": "…" }` in app.json |
| `library.save(path)` without an album | `photos.save(path)`, answered `photos.Event.Saved`. `library.save(path, album)` takes the album's name, always |
| `library.Access`: `.All`, `.Chosen`, `.Nothing` | `library.Event.Access` carries a `native.Access`: `.Allowed`, `.Partly`, and `.CanAsk`, `.SettingsOnly` or `.Forbidden` |
| A `match` on `library.Event` without `_` | it has `Deleted` and `Changed` too |
| `.Here(yes)` of `appleid`, `attest`, `background`, `ble`, `geofence`, `health`, `livephoto`, `passkeys`, `push`, `scanner`, `tracking`, `nfc`, `search`, `shortcuts` | `.Here(here)`: `yes` was `here == .Yes` |
| a `match` over every event of `biometrics`, `location`, `dictation`, `library` or `trip` | one arm more, `.Here(here)`: all of them, and `haptics`, now answer `here` |
| `screen.Event.Can`, `compose.Event.Can` | `.Here(h)`, and the flags there and in `motion.Here` are `native.Here`: `h.turn == .Yes` |
| `model.Availability`: `.Ready`, `.NeedsDownload`, `.NotThisPhone` | `native.Here`: `.Yes`, `.NotYet`, `.NoneHere` |
| In a test: `scanner.fake.here`, `livephoto.fake.here`, `screen.fake.can`, `background.fake.finished`, `player.fake.finished` | the first two take a `native.Here`; `screen.fake.here`, `transfers.fake.transferred`, `player.fake.ended` |
| `geofence.Event.Allowed { while_open, always }` | `.Access(may)`: `always` was `may == .Allowed`, and `.Partly` is only while the app is open |
| `notify.Event.Allowed(yes)` | `.Access(may)`: `yes` was `may == .Allowed \|\| may == .Partly` |
| `testing.notifications(false)` | `notify.fake.access(.SettingsOnly)` |
| `tracking.state` | `tracking.access`, answered `.Access(may)`; the advertising id is `tracking.advertising_id`, answered `.Id(id)` |
| `speech.Event.Denied` | `.Failed` with the code `denied` |
| `video.Event.Failed(words)` | `.Failed(error)`: the words are `error.words` |
| `geofence.follow`, `unfollow`, `geofence.Follow` | `trip.watch`, `trip.unwatch`, `trip.Watch`: see `geofence.watch` |
| `background.release`, `home.end_activity` | `background.finish`, `widgets.finish_activity` |
| `player.Event.Finished`, `background.Event.Finished`, `http.say`, `video.player`, `biometrics.ask`, `model.ask`, `appleid.Ask` | `player.Event.Ended`, `transfers.Event.Transferred`, `http.write`, `video.view`, `biometrics.confirm`, `ai.write`, `appleid.Wanted` |
| `latitude`, `longitude` in `location.Place`, `location.Spot`, `geofence.Fence` | `lat`, `lon` |
| Conversation parts in `sui`: `composer`, `Composer`, `Composing`, `working`, `heard_line`, `entry_box`, `EntryBox`, `Mention`, `mentioned`, `MentionField`, `mention_field` | `chat.` and the same name: `vein add chat` |
| Card grids and columns: `sui.card_grid`, `CardGrid`, `Card`, `CardEvent`, `CardAt`, `board`, `BoardColumn`, `Board`, `BoardTap`, `BoardSpec` | `board.grid`, `Grid`, `Card`, `Event`, `CardAt`, `columns`, `Column`, `Board`, `Tap`, `Spec`: `vein add board`. `vein.card`, the plain box, stays |
| `web.` for a page inside the app: `Browser`, `BrowserTap`, `Shown`, `browser`, `page`, `tell`, `Do`, `Page`, `Rules`, `Trouble`, `judge`, `host_of`, `host_name`, `scheme_of`, and its events (`Changed`, `Broke`, `Said`, `Scrolled`, `Left`, `Elsewhere`) | `webview.` and the same name, in `webview.Event`: `vein add webview`. In a test the view is `"webview.page"`. `web.open`, `web.sign_in` stay |
| A `match` on `web.Event` with `_` after `Closed`, `Back`, `Failed` | take the `_` out |
| A `match` on `motion.Event` without `_`, or a `motion.Here` you write yourself | it takes a branch for `Attitude`, and names `angles` too |
| `v.spoken_action` for something the keyboard reached only by Tab | it is no Tab stop any more: give the keyboard a press or `v.key` of its own, or a part that opens its actions by key |

## 0.2.4

**Fixed**: on Android 10 to 13 the first touch closed the app, in every version of Vein until now: it asked the phone for a
time only Android 14 can give. An app built for Android with an earlier Vein should be built again.

**Fixed**: while `vein dev web` ran, another program on your computer could listen to what was asked of the app and
answer for it. Now only the page Vein opens can be used by `vein do`; a page you open by hand still gets new code.

**To change**: `phone.ask_review` is now `review.ask`, in the module `review`. Add `review` to your app's `deps` in
package.blood; only apps that have it carry Google's review library.

**What a screen reader hears**

- `chart.funnel`, `chart.heat` and `chart.pie` say each thing once. A pie with a hole and no `middle` says "Total: …".
- A chart says its `words` first, not as part of its last step. `sui.skeleton` says "Loading": it said nothing.
- Headings of Markdown are headings.

**For agents**

- `vein do record` writes what is done to a running app, by a finger, a mouse or an agent, as a test in the app's own
  words, and runs it once without a screen. What a secret field holds is never written, also when the app shows the
  password meanwhile: the test says where to put your own.
- `vein do logs` gives the app's last lines and `vein do timings` how long the last action took to come to rest.
  In a line, what follows the name of a password, a token or a cookie is hidden, also in a query and in JSON in the
  middle of it, in an address and in a header. A value on the line after its name is not seen.
- A recording writes a link that was opened, such as one that sets a new password, without what is secret in it.
- Android: the token of a `vein dev` run goes into the app's own folder. Another app on the phone could have set it
  through the launcher. A `"dev": true` written into app.json no longer reaches an app built for people.

**Text that fits**

- A line can be set smaller before it wraps or is cut: `ui.Font.shrinks(0.7)`, and `v.one_size()` for parts that stand
  side by side as equals.
- Numbers (readings, a row's value, table cells) shrink to 0.7 before they are cut, and a number is never broken in two.
  The words of buttons, segments, tabs and sheet bars shrink to 0.85. Titles and running text keep their size.
- A segmented control whose words do not fit scrolls sideways, and a tab bar shows all its names a size smaller before
  it shows only the open one's.
- `sui.span` takes `least:`, how small its words may be set.

**Charts**

- Charts are a package of their own, `chart`. The core no longer holds them.
- To change: run `vein add chart`, then write `chart.` where a chart had `sui.`. `sui.chart` is `chart.plot`,
  `sui.chart_with` is `chart.plot_with` and `sui.Chart` is `chart.Plot`. `chart.gauge` takes a
  `chart.Gauge { words, shown, value }`. `sui.trend` and `sui.bars` are gone: write the `.Line` or `.Bars` mark.
  `sui.heat_with` is gone: give `chart.Heat` a `tells` slide.
- A screen reader hears each series of a radar as one row, its name with its value.
- `Component.Chart` and `size.chart_reading` are gone: neither changed anything.

**To change**

- `ListRow.pressed` is now only 0 or 1: the row follows the finger without running `draw`. A row that reads the value on
  its way passes `ripple: true` in its `ListSpec`.

**Motion**

- Presses, picks and changes in `sui` controls move without running `draw`: it runs for the change, not for the way there.
- Motion takes its real time however slowly frames come. A browser that draws a few a second no longer plays a glide in
  slow motion.

**Lists**

- `v.on_visible(seen: msg, after: 1.0, gone: .Some(other), of: key)` tells the app what has come into view and what has
  gone, for paging, impressions and videos. An app that does not use it pays nothing.
- `sui.masonry`: columns of unequal height, as lazy as `sui.list`.

**The palette**

- A list that changes or scrolls under a resting mouse no longer takes the choice from the keyboard. `v.pointer_at()`
  tells a draw where the mouse was.

**The app's start and links**

- They reach every app, with or without the `phone` module: `native.life(r)` in `App.heard` answers `Started` and
  `Opened(link)`. `phone.heard` goes on giving `.Started` and `.Opened`, so nothing changes for an app that uses it.
- A plugin of your own that must run from the start says `"early": true` in its `module.json`, on every platform. Until
  now only an iPhone read it; Android and the web started a list of Vein's own plugins and none of yours.

**Your plugin can do what Vein's can**

- `module.json` takes `"config"`, `"practice"`, `"web_credentials"`, `"actions"`, `"share_page"`, `"web_worker"` and
  `"app_group"`: the parts of a build that only Vein's own plugins had, by name. Swift and Kotlin plugins have `config`,
  what app.json says. See [plugins](docs/plugins.md#a-part-in-the-build).
- A key that nothing reads, in `app.json` or in `module.json`, now stops the build and names the one nearest to it: take
  it out or spell it right.

**Fakes are each module's own**

- A test's ready answers moved out of `testing` into a package of the module they are for, which a plugin of yours can
  have too. In your app: name the fake's module beside `testing` in `package.blood`, as in
  `Dep { name: "http.fake", allow_ffi: true }`, and write the new name. `node scripts/use-fakes.mjs FOLDER` does both.
- In your app: `testing.http` -> `http.fake.got`, `offline` -> `http.fake.offline`, `place` -> `location.fake.at`,
  `notifications` -> `notify.fake.access`, `push_token` and `push_message` -> `push.fake.token` and `.message`,
  `due`, `transferred` and `transfer_failed` -> `background.fake.due`, `.finished` and `.transfer_failed`, `crossed`
  and `moved` -> `geofence.fake.crossed` and `.moved`, `apple_person` -> `appleid.fake.signed_in`, `passkey_made` and
  `passkey_used` -> `passkeys.fake.made` and `.signed_in`, `loud`, `spoken` and `silent` -> `speech.fake.level`,
  `.words` and `.ended`, `picked` -> `photos.fake.picked`, `screen_can`, `screenshot`, `recording` and `brightness` ->
  `screen.fake.can` and the same names, `saved` -> `library.fake.saved`, `motion_here`, `reading(0, …)` and `attitude`
  -> `motion.fake.here`, `.reading(.Accelerometer, …)` and `.attitude`, `voices` -> `sound.fake.voices`, `locale`,
  `device`, `cellular` and `address` -> the same names in `phone.fake`, `track_at`, `track_finished`, `next_track` and
  `previous_track` -> `player.fake.at`, `.finished`, `.next` and `.previous`, `scanner_here` and `scanned` ->
  `scanner.fake.here` and `.pages`, `livephoto_here` and `live_picked` -> `livephoto.fake.here` and `.picked`.
- What a fake answers is now the module's own event. In your app: `.slowly(2.0)` after one -> a fourth argument to
  `p.fake`, as in `p.fake("http.send", http.fake.got(200, ""), "", 2.0)`.

**Where there is little room**

- `sui.item_row`: a title takes two lines, three with large text, and then ends in "…"; the value moves under the words when
  both do not fit. `sui.labeled_content`: a long value stays whole and goes under its name.

**The phone**

- `web` is two packages. `web` opens a page in the system's browser and signs in; `webview` shows pages inside the app,
  with `webview.Browser` and `webview.page`. An app that only signs in carries no page view, browser, Share or clipboard.
- `search` works on Android, in the launcher's search: it finds titles only, among the app's 11 newest things, and was
  seen on a Pixel emulator only.
- What is typed in stays above the keyboard on a phone on its side and after a turn, in the phone's own fields too. What
  you scrolled away from stays where it is when the keyboard comes or goes.
- `screen.ready` and `"launch_hold"` in app.json: the launch screen stays until the app has something to show, ten
  seconds at most, on iPhone, Android and the web.
- `motion.watch_attitude`: pitch, roll and yaw, the same on all three.
- `receive` in an installed web app, in Chrome and Edge: it is offered in the share sheet.
- QR and bar codes are read in Safari, Firefox and every other browser without a reader of its own. The reader, about
  400 KB compressed, is fetched when a camera reads codes, never with the app. It works in a worker of its own.
- "Can this device?" and "may the app?" are answered in the same words: `native.Here` (`.Yes`, or why not) and
  `native.Access` (`.CanAsk`, `.Allowed`, `.Partly`, `.SettingsOnly`, `.Forbidden`). `notify` has `here` and `access`
  beside `ask`, and `nfc` has `cancel`.

**Building blocks**

- `sui.hold_button` without a `msg` can be used by somebody who cannot hold: one press sends `starts`, the next `ends`,
  and a screen reader says whether it is on.
- `chat.bubble`: one message of a conversation, at the sender's side.
- The parts of a conversation are a package of their own, `chat`, and the card grid and the columns of cards are
  another, `board`. An app that does not use them no longer carries them.
- What stands in a `chat.entry_box` in the field's place, such as a line of words, keeps the field's height.

**The device**

- `camera` reads QR codes on Android too, in an app that adds the new `barcodes` package:
  [ZXing](https://github.com/zxing/zxing), about 0.2 MB. An app that only takes pictures carries none of it. Bar codes
  are not yet shown to work there.
- Picture in picture on Android, for a video with `background: true`, as on iPhone.
- `review.ask` shows the App Store's or Google Play's review box, and does nothing where it cannot be shown.
- A recording goes on while the app is away, on both phones, when app.json has `"background_recording"`.
  Swiping the app away ends it. [What the stores ask of such an app](docs/device.md#while-the-app-is-away).
- While the app is not on screen, only the newest `At` of a recording or of `player` waits for it, not ten for every
  second away. A plugin of your own marks such an event with `@native.Events(newest: true)`.

**Fixed**

- `vein add home` in an app with no widget builds for the iPhone again.
- Two apps with the same name in one project are two apps to Xcode: each takes its package's name too, and so do the files
  `vein build` makes. Before, asking for one could build the other.
- A built web app did not start in Firefox.
- `webview.Browser` on the web: "Open it", after an address typed for another site, opened the one before.
- `webview.Browser` offers "Open in…" for web addresses only: for any other the phones did nothing.

**To change**

- in your app: one that uses a conversation's parts runs `vein add chat`, and `sui.composer`, `sui.Composer`, `sui.Composing`,
  `sui.working`, `sui.heard_line`, `sui.entry_box`, `sui.EntryBox`, `sui.Mention`, `sui.mentioned`, `sui.MentionField` and
  `sui.mention_field` are now `chat.` and the same name.
- in your app: one that rearranges cards runs `vein add board`: `sui.card_grid` is `board.grid`, `sui.CardGrid` `board.Grid`,
  `sui.Card` `board.Card`, `sui.CardEvent` `board.Event`, `sui.CardAt` `board.CardAt`, `sui.board` `board.columns`,
  `sui.BoardColumn` `board.Column`, `sui.Board` `board.Board`, `sui.BoardTap` `board.Tap` and `sui.BoardSpec`
  `board.Spec`. `sui.card`, the plain box, stays.
- in your app, only if it shows pages inside itself: `vein add webview`, and write `webview.` for `web.` in `Browser`,
  `BrowserTap`, `Shown`, `browser`, `page`, `tell`, `Do`, `Page`, `Rules`, `Trouble`, `judge`, `host_of`, `host_name` and
  `scheme_of`, and for the events of a page (`webview.Event`: `Changed`, `Broke`, `Said`, `Scrolled`, `Left`,
  `Elsewhere`). `web.open`, `web.sign_in`, `web.outside` and their `web.Event` stay. In a test the view is
  `"webview.page"`.
- in your app, only if a `match` on `web.Event` has `_` after `Closed`, `Back` and `Failed`: take it out.
- in your app: `notify.Event.Allowed(yes)` is now `.Access(may)`: `yes` was `may == .Allowed || may == .Partly`.
- in your app: `nfc.Event.Here(yes)` is now `.Here(here)`: `yes` was `here == .Yes`.
- in your app: `testing.notifications(false)` is now `notify.fake.access(.SettingsOnly)`.
- in your app, only if your code does one of these: a `match` on `motion.Event` without `_` takes a branch for
  `Attitude`, and a `motion.Here` you write yourself, as in a test, names `angles` too.

## 0.2.3

**Building blocks**

- Text can stop after a number of lines, the last argument of `sui.text` and `v.text_box`: it ends in "…" at a word, and
  `v.cut_off(key)` says whether to show "More".
- `sui.state_tile` and `sui.viewer`: a tile for one thing with a state (ready, on its way, failed), and anything full screen,
  with a pinch and a pull to leave.
- `sui.entry_box` and `sui.hold_button`: the composer's box and its key, for a box of your own.
- Two recipes in docs/components.md, from public parts alone: a track with two thumbs, and things carried between
  boxes.
- On Android 13 and later, Back closes an open "@" list before the keyboard, and the list follows its field when the screen
  turns.
- `sui.drop_area` lights up while something is held over it: before, it only did when something else drew the screen.
  Dragging was tried with real files in Chromium.
- A finger that comes down on a text field and scrolls no longer brings up the keyboard. A tap still does.
- `sui.unfold`, what `disclosure_group` and `accordion` are made of, and `v.spoken_action`: what a gesture does, offered to a
  screen reader by name.

**The device**

- `model` works on Android too, on the few phones that have Gemini Nano, through Google's ML Kit. Google's terms bind you: not
  for an app that people under 18 are likely to use, nor for medical advice, and ML Kit sends Google metrics about its use.
  [Read this first](docs/device.md). It has never answered on a real phone yet. An app without `model` carries none of it.

**The painter**

- What Blood 0.0.22 fixed in its own `ui` is in ours, and `scripts/update-blood.sh ui VERSION` brings the next release's.

**The tool**

- `vein dev web sim mac` runs several places at once: a save is compiled once for each kind of machine and goes to all of
  them. While it runs, `i`, `a`, `w`, `m` and `p` open more places, and `?` lists the keys.
- New commands: `vein devices`, `vein open FILE|ADDRESS`, `vein run WHERE` and `vein config`, the first and last with `--json`.
  A mistyped word gets the nearest right one, and a command ends with 0, 1, 2 or 3 by what went wrong.
- `vein test` is much faster for a package with many tests: it compiles them in one run, as large as the computer's free
  memory allows, and no longer checks the code twice.
- From a checkout, `./vein` compiles itself again only when its code is different, not when git gave the files a new time.
- `vein test --part 2/6` runs one share of the tests, for several machines at once. `--on web` runs only
  the files with tests that start from the launched app, no longer all others first.
- `vein do` and `vein mcp` have the rest of a hand (`hold`, `swipe`, `drag`, `pinch`, `scroll`, `key`, `back`) and say what an
  app did: `why`, `state` and `requests`, with passwords and tokens hidden inside the app. They work on Android too.
- `vein mcp --install` shows what it changes in a file, and changes nothing else in it. `--dry-run` only shows it.
- A control that is switched off is still what it is to a screen reader, and says that it is unavailable.
- `vein measure APP android|web|phone|sim` says how long a cold start takes, step by step.
- The first Android build is shorter: Blood and Kotlin compile at the same time.

## 0.2.2

**To change**, only if you wrote a plugin before 0.2.0: calls are declared in the plugin's `enum Call`, and that is the one way
now. Gone are `native.call` with a name as a string, `on("name")` in Kotlin and `on(waiting:)` in Swift, classes that end in
`Module`, and a `.js` file that exports a function. [docs/plugins.md](docs/plugins.md) shows a whole plugin.

**Building blocks**

- `sui.drop_area` and `v.on_drop`: files, words and links dragged in from outside, in browsers, on an iPad, a Mac and Android.
  A press opens the picker where there is nothing to drag. Tested with a pretended drag, not yet with a real one.

**The phone**

- Everything here was tried in simulators and an emulator, not yet on a phone in the hand.
- `model`: the language model that is on the iPhone or Mac itself. Ask it, or have it fill in a struct of yours. Nothing leaves
  the device.
- `search`: things of your app in Spotlight.
- iPhone: a tap on a notification reaches the app also when the app was closed. Before, the tap was lost, or it ended the app.
- `vein build` writes Apple's privacy manifest from what each plugin and `app.json` say, and names what gives no reason. See
  [docs/plugins.md](docs/plugins.md#privacy).
- Android: a video with `background: true` goes on in a small window when the app is left.
- Android, TalkBack: a scroll that moves nothing is not offered again.

**Better**

- Vein is built with Blood 0.0.22.
- Every part takes its space from one scale, `theme.space`: 12 typed gaps are left of 121. With large text the space between
  things grows, and the room inside a card stays even.
- A short label keeps its line beside a word that is too long for its row.
- A test that counts a call no plugin has fails, as one that fakes it does.
- `module.json` is only for what the files cannot say. Most plugins need none.

## 0.2.1

**Building blocks**

- A list at the caret: `v.list_at_caret` keeps a list by the words being typed and lends it the arrow keys, Return and Escape.
  `sui.mention_field` and the names in `sui.composer` are made with it.
- Charts: ranges from low to high, points sized or grouped with a trend line, and lines in steps.
- `sui.color_panel`, `sui.editable_tree` (rename a line, carry it into a folder), and panes one above the other.
- Markdown: code stands on its line's baseline, a wide table wraps before it scrolls, and a long reply costs the same per word
  as a short one.

**The phone**

- `photos.cropper`: a crop screen, drawn in Blood, that gives back the cut picture.
- Android: a Live Activity is a notification that stays, and a Live Update on Android 16. Controls are Quick Settings tiles there
  and Control Center controls on iPhone, from one declaration. Tried on an Android 15 emulator.
- Links: `vein build` writes the files your site must serve, from `apple_team` and `android.sha256` in `app.json`. See
  [docs/links.md](docs/links.md).

**For builders of plugins**

- A plugin in five minutes: [docs/plugins.md](docs/plugins.md). `vein add` prints the lines to paste, and an error in a plugin
  names its own folder.
- `vein build APP sim` makes the iPhone app for a simulator, without an Apple team.

**Better**

- A heading of its own (`sui.heading`, `sui.section_heading`) stands by the card it heads. In 0.2.0 it stood by the card before.
- `vein test --on web` waits until a page truly rests, also on a slow computer.

## 0.2.0

**For agents and scripts.** `vein do` sees and uses a running app: it reads the screen as words, taps, types, waits and takes
pictures. `vein mcp` offers the same to Claude Code, Cursor and Codex. It exists only while `vein dev` runs, only on your
computer. It was tried in a browser and in the iPhone simulator. See [docs/agents.md](docs/agents.md).

**New parts**

- Markdown: all of CommonMark and GitHub's extras, for whole documents and for replies that stream in.
- Charts from marks that go together: lines, bars, areas, candlesticks, a second axis; radar and funnel. Nothing leaves its box.
- Table, tree, panes, split button, combobox, command menu, steps and choices, cards, accordion, callout, description list,
  breadcrumb, pages, skeletons, toasts with Undo, avatar group, time and date range, code field, carousel, board.
- Layout parts and one spacing scale (`e.space`), so that gaps agree everywhere. See [docs/components.md](docs/components.md).
- Text motion: numbers roll, words fade or push, letters come one by one, icons change into each other.
- Addresses: a link opens its page, on the web with Back and Forward, and on iPhone and Android.

**The phone**

- Home Screen widgets on Android, from the code that makes the iPhone's.
- The photo library, video recording, Bluetooth and NFC. Bluetooth and NFC were never tried with a real device or tag.
- App bundles for Google Play: `vein build APP android --bundle`.
- The browser inside the app follows its page and goes back within it.

**Better**

- A tap on a tab bar or a floating button counts while the page under it still glides.
- Scrolling lights up nothing under the finger.
- Text wraps or shrinks before it leaves its container.

**To change**

- There is one look now. `glass`, `frosted`, `GlassKnobs` and what belonged to them are gone: use `card`, or a box with a ground
  of the theme's.
- `bar_chart`, `line_chart`, `series_chart`, `track_chart` and the `sparkline_…` ones became `sui.chart` with marks, and
  `ring_chart` became `sui.pie`.

## 0.1.0

The first one: apps in Blood for iPhone, Mac, Android and the web, `vein` on Mac and Linux, 39 plugins for what phones can do.
