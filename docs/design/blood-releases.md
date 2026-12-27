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
