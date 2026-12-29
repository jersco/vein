# Taking a new release of Blood
Vein pins one compiler. Blood releases often and breaks freely before 1.0, so take each one while the step is small. Read its notes and `UPGRADE.md` first: `https://github.com/anomalyco/blood/releases`.

A newer release announces itself: once a day `.github/workflows/blood.yml` looks, and its run is red from then until the
release is taken. The summary of the run says which release and how many places of `ui` would need resolving; its jobs
say what our code, with the `ui` it has now, makes of the new compiler. GitHub stops a schedule in a public repository
after 60 days without a commit: switch it on again under Actions.

## 1. Change the pin
```
scripts/release/update-blood.sh 0.0.23
./vein check
```
`vein` checks what it downloads against them. Fix what the compiler now refuses, and note each kind of change and how
often it came up: the next person meets the same.

## 2. Merge their `ui`

`pkg/ui` and `pkg/abi` began as Blood's own, and they keep fixing theirs. `pkg/ui/BASE` names the release ours were last
merged with. Only what is outside `pkg/ui/ext/` is merged: ours stands in there ([engine-layer.md](engine-layer.md)). The merge also
records what their files now hold, and `node scripts/check/engine-line.mjs` then says where a resolution added lines of
ours to one of them.
```
scripts/release/update-blood.sh ui 0.0.23     # merges, and lists what it left marked for you
scripts/release/update-blood.sh ui-done       # once resolved and green: moves the base
```

Where their fix meets our reformatting, take the fix. What we removed stays removed, and `BASE` lists the files that are
ours now: read what the script reports about both for fixes. Keep the README's credit, and run none of their scripts.
One difference is on purpose: they blend colours in linear light, we blend the numbers as SwiftUI, Core Graphics and
browsers do, so that a colour looks the same as beside it. Keep ours.

## 3. Try it

- `./vein test`, and `./vein test gallery --pictures`.
- `./vein build gallery web`, `iphone` and `android`, and open each. The browser is the strictest about what the compiler
  makes.
- `node scripts/check/reload-state.mjs`. Hot reload moves the runtime's state by name and size, as `pkg/ui/ext/ios/BloodState.c`
  lists it. This names what a release added, dropped or grew. A name gone ends a Debug build with "Undefined symbols";
  the others break reload without an error.
- `./vein dev gallery` on a simulator and an emulator: save three times. What you had typed is still there.

## 4. Take back what we no longer need

Read what they added beside [engine-layer.md](engine-layer.md)'s "Goes when", and take out the additions of ours that a
release makes unnecessary. Then try each case in [blood-bugs.md](blood-bugs.md) with both compilers; the old one shows that your case is right. Fixed:
remove the workaround if the code gets simpler, and the entry. The `--opt 1` in `cli/page.blood` is one.

## What came up
**0.0.26** (with 0.0.25)
- A package names every package it uses, also one whose type only shows in what it hands on: 30 `package.blood` files, and
  the bridge the tool writes names `ui.tokens` and `drive.wire`. The refusal says which name to add.
- `ui.authority` may no longer reach into `ui`, so what is ours of its picking stands in `pkg/ui/authority/turned_picks.blood`.
- A function that hands a mutable `View<Msg>` to a block wants `Msg: std.Storable`: 40 functions of `vein` and `ui`.
- `bar_page` and `navigation_stack` are not `@inline` any more: their callers were refused with a false `call_aliases`
  (anomalyco/blood#10644). Put it back once that is fixed.
- Their `ui` now has one namespace per file, so code moved between files and a plain merge met 145 conflicts. With our files
  split the same way first, 95 smaller ones were left. A file of ours holds one namespace too, for the next time.
- `ui.FieldSelection` is `ui.doc.Selection`, a package of theirs in `pkg/ui/doc` that is carried as it is. `empty()` is `is_empty()`.
- A run of text gives its size in 64ths of a point, not 16ths: `ext/web/render.js`, `ext/android/host/text.cpp`, `metal_mac.m`.
- Several messages sent by one `on` reach it one after another before the next `draw`, which was run between them before.
- Their letter atlas on Apple devices grows when it is full, and letters say where they are in shares of its size. What
  `ext/mac/glyph_memo.inc` had kept then pointed at nothing, and words that did not change went missing. Nothing but a look at a
  running app showed it.
- Left out: line height and letter spacing of their font (ours stand in `ext/slab/font`), blending in linear light, the hint for
  the frame rate, and the fading of a picture that leaves. Our hosts let go of pictures past the window, so another picture
  could stand in its place: `Window.headless` turns it off, as theirs do on the iPhone.

**0.0.24**
- Their `ui` uses packages of theirs, `motion`, `color` and `gpu`. Named as `.Blood` deps they want a package.lock and
  a download from GitHub in every project, so we carry the three in `pkg/`, as `pkg/abi` is carried: update-blood.sh
  and engine-line.mjs follow them. Their `motion` took the name of our sensors plugin, which is now `sensors`.
- The merge wanted a person in 72 places (76 before the engine's layers were thinned); 35 more were code we took out.
- Code of theirs that is new was dropped with what we had taken out where the two sat together: the focus layer's
  tint, a grid row's height, scale anchors, the accessibility marks' numbers and two style fields. The compiler finds
  it, and `vein-ui-removed.txt` has it.
- What they change in code that began as theirs and is ours in `ext/` is in no conflict: read their diff of the file it
  came from. Their `Drift` came back into `canvas.blood` that way, and `Role` grew two cases.
- A merge without a conflict is not a whole merge, and `./vein check` builds no host. Their Android renderer called a
  function that had been dropped with what we had taken out beside it, a grid's new growth came in without the new
  `fit_tracks` that goes with it (ours stands in `ext/slab/grid`), and `Scene.rebase_clock` (`ext/slab/ticking`) never
  got their clock lines. `scripts/release/left-out.mjs` now lists such places.
- Nor is what they change under a function of ours. Their `IdIndex` now uses only the front of a column that was larger
  once; `Places` in `ext/motion` still counted the whole column, so a book of springs that had shrunk and grown again
  went round for ever. A test of ours ran out of time, which is how it showed.
- Not yet acted on by our hosts, so calling them changes nothing: `describe_click_label`, pane titles and, for a
  screen reader, locales. Their other calls for one are acted on by our iPhone, Android and web hosts; a Mac app is
  built with the iPhone's (Mac Catalyst). `Style.group_opacity` and `scroll_fade_top` are untried on every host.
- Their compiler now refuses a borrowed block that is called in a loop inside a block which itself runs in a loop
  (`call_aliases`), and a borrowed block handed straight into an `@inline` helper can make the caller's block a
  `view_escapes`. It shows only where the generic code is used, so `./vein check` finds it and a single app may not.
  `View.lazy_cells` and `State.places` open and close their boxes by hand for this; a block is the way back when the
  compiler takes it again.

**0.0.23**
- A generic message counts as borrowed until it is bounded `std.Storable`: 20 functions.
- A store inside the checkout is refused: `vein`, `cli/` and the scripts lost their `BLOOD_CACHE_DIR`.
- A dot-call on another package's type needs that package in `deps:` or `test_deps:`: 72 `package.blood` files.
  `cli/project.blood` picks an app's plugins from `deps:`, so it must not read `test_deps:`.
- Their `ui` now claims Backspace in an empty field (on macOS Up and Down too), which broke the command palette: ours
  does not. The compiler cannot see such a change; the tests did.
- Fetched packages moved out of the project, and a `package.lock` that holds more than `package.blood` asks for is
  refused: `vein add` from git failed both ways. vein asks `blood pkg info` where they are and links `.vein/pkgs` there.
- A package from git that lists one of vein's in `deps` is refused (it may name only its own repository's), and
  without that its code finds no method of theirs: a published plugin calls them by full name.
- The runtime has one more variable, which `reload-state.mjs` named for `BloodState.c`.
