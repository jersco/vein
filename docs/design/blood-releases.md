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
merged with.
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
- `node scripts/check/reload-state.mjs`. Hot reload moves the runtime's state by name and size, as `pkg/ui/ios/BloodState.c`
  lists it. This names what a release added, dropped or grew. A name gone ends a Debug build with "Undefined symbols";
  the others break reload without an error.
- `./vein dev gallery` on a simulator and an emulator: save three times. What you had typed is still there.

## 4. Take back what we no longer need

Try each case in [blood-bugs.md](blood-bugs.md) with both compilers; the old one shows that your case is right. Fixed:
remove the workaround if the code gets simpler, and the entry. The `--opt 1` in `cli/page.blood` is one.
