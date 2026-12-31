# Working on Vein

[How Vein is built](docs/design/architecture.md) says which parts there are, what each may know about, and the rules they keep.
Read it first: most of a review is about those rules.

```
git clone https://github.com/jersco/vein && cd vein
./vein dev gallery        every component, on your phone, a simulator or in a browser with `web`
./vein check gallery      finds mistakes in seconds
./vein test gallery       taps through all of it without a screen
./vein test               everything: the packages, the Gallery, the starters and the tool
```

Before you send a change:

- Change how a component is called, or add or take an `@inline`? `./vein build gallery web` too: `vein check` passes
  some things that do not build. A change that can be seen is also compared with `./vein test gallery --pictures`.
- Add a test that fails without it. [Testing](docs/testing.md) shows how to tap, type and read what is there.
- Change what a tap, typing, a view or the player in `pkg/drive` does? `./vein test gallery --on web` plays the
  Gallery's `replayable()` tests in a real browser. `./vein test` does not, so run both.
- Change what a page does in the browser? `./vein build gallery web && node scripts/test/web-touch.mjs` drags it with a finger.
  GitHub runs the browser tests in Chromium, Safari's engine and Firefox. Here, `VEIN_BROWSER=webkit` or `firefox` does
  (`npx playwright install webkit firefox`).
- Change how codes are read, or `index.html`? `node scripts/test/web-test.mjs`.
- Change the web app's service worker, or what a web build writes? `node scripts/test/web-open.mjs` opens a built app on a
  server that hangs, fails and changes under it.
- Change `files`, `sqlite` or `secure`, or how a host keeps things? `sh scripts/test/storage/run.sh web` asks for all of it in
  a real app; `sim`, `android` and `mac` do the same there, and all four have to answer alike.
- Change a shader? Do it in `pkg/ui/mac/shaders.metal.inc` and in `pkg/ui/ext/web/shaders.js`, then run
  `sh pkg/ui/mac/build-metallib.sh` and `node pkg/ui/ext/android/make-shaders.mjs`.
- Change Kotlin? `./vein build gallery android && sh scripts/check/android-lint.sh`. A call newer than Android 10 that does not
  ask for the version first builds fine and closes the app on an older phone; this fails on one. The checks also use the
  Gallery on an Android 11 emulator, with `scripts/test/android-walk.sh` (which walks a phone of your own too), and fail when it
  dies.
- Write it down. A public function has a `///` comment that says what it does, and a page of `docs/` that shows when to use
  it. `node scripts/check/docs.mjs` finds what is missing, and names in the docs that are no longer in the code.
  `node scripts/check/api.mjs` writes the reference in `docs/api` from the comments. When you change a sample in
  `components.md`, `behaviour.md`, `styling.md`, `lists.md` or `device.md`, change the same lines in `docs/samples/`,
  where the samples are compiled; `node scripts/check/docs.mjs` names the first line that differs. `./vein check` without a name
  compiles them all; `./vein check samples` only those that `docs/samples/app.blood` calls.
- `sh scripts/check/spacing.sh`: a component takes its gaps and paddings from the scale (`e.space(.Near)`), and the files
  that still type numbers only get fewer.
- `sh scripts/check/colors.sh`: a component names its colours from the tokens (`e.color(...)`, `e.of(...)`) and never
  types one; the files that still do are listed with how many each may have, and that number only goes down.
- `node scripts/check/engine-line.mjs`: what is ours in the engine stands in `pkg/ui/ext/`, and the lines of ours inside
  Blood's own files only get fewer ([the line](docs/design/engine-layer.md)).
- `sh scripts/check/caps.sh`: every package names in `caps` what it may use of the system, and a package of `pkg/` uses none
  (`caps: []`): a component or plugin reaches the phone through `native`, not by reading files or the network itself.
- `sh scripts/check/deep.sh`: the tests of the packages that work with raw bytes, text and layout (`ui`, `gpu`, `markdown`,
  `color`, `chart`, `tool.live`, `drive` and its parts) again under the address and undefined-behaviour sanitizers, with
  memory poisoned and no cache; one package may be named, and with none the C++ painter test runs with `DEEP=1` too.
- `blood bench bench --compare bench/baseline.tsv`: what a frame costs is kept in `bench/` (laying out a long text, one
  scroll step of a long list, building and diffing a screen, encoding its paint, parsing Markdown, springs in flight).
  Compare on one machine; `--save bench/baseline.tsv` after a change you mean to keep.
- `sh scripts/check/file-size.sh`: a file has at most 800 lines, and the ones that were longer only get shorter.
- `node scripts/check/overlays.mjs`: a part of `vein` that opens a layer over the page is opened at the smallest sizes by
  `pkg/testing/inside_tests.blood`. What opens there stays in the window by `pkg/vein/overlays/room.blood`.
- `node scripts/check/behaviours.mjs`: behaviour is written once, in `vein.bare`. A public part that draws has a line in the
  table of docs/design/bare.md that says which behaviour it is made of, or that it needs none, and a part that says it has
  one does not press, listen or speak by itself.
- `node scripts/check/words.mjs`: a package of `pkg/plugins` uses the words every one does for whether the device can, may
  the app, what went wrong, how to end it and where it is (docs/design/packages.md). None sets the phone's audio
  session or asks for audio focus itself (docs/design/audio.md).
- `sh scripts/test/audio-test.sh`: the one owner of the app's sound asks for what it should, on every Mac and wherever
  there is Kotlin.
- `node scripts/check/package-names.mjs`: no host, tool or test phone names a package of `pkg/plugins`. What one needs, it
  says in its `plugin.json`, as anybody's plugin does.
- Look at it in light and dark, with a finger and with a mouse.

## Every change is reviewed for its structure

Besides the tests, somebody who did not write it reads each change before it is merged and asks:

- Is it in the right package, by the rules in [packages.md](docs/design/packages.md)? Does it add a permission, a library or
  a name in a host that not every user of the package needs?
- Does the same knowledge exist already? Then the change uses it, and does not write it a second time.
- Could the change make something disappear, such as a flag, a special case or a layer that only passes things on?
- Is a word standing in for a type? A choice between known things is an `enum`, matched in one place.
- Is it as small as it can be for its caller: few calls, few arguments, no order to remember?
- Is it finished: docs, changelog, tests beside it, on iPhone, Android and the web, or a line that says where not?

A "no" is fixed before the merge, not written on a list.

GitHub runs all of this for every pull request: the tests on Linux, the Gallery in a browser, and builds for Android,
iPhone and Mac. It starts the Gallery on the oldest iPhone simulator it has, which finds a library that only newer
ones have (`sh scripts/test/start-test.sh` does the same on your Mac). The web and Android builds can be downloaded from the run. The tests are shared over
several machines (`vein test --part 2/6` is one share), and one job, "Checked", says whether everything passed.

With `VEIN_DOWNLOADS=FOLDER`, `./vein` keeps the compilers it downloads there for the next checkout, and checks their
checksums each time. `vein test` compiles as many tests at once as the computer's free memory allows; if a test run is
stopped for want of memory, `VEIN_TEST_MEMORY=4000` tells it to use no more than 4000 MB would allow.

## A new Blood

`scripts/release/update-blood.sh VERSION` moves the pin; [what to do with each release](docs/design/blood-releases.md) says the rest.

## Releasing

1. Say what changed in `CHANGELOG.md` (the release page shows that part), change `VERSION` in `cli/project.blood`, and let
   that commit become `main`.
2. `git tag v0.2.0 && git push origin v0.2.0`

The checks of a commit pack the tool for a Mac and for both kinds of Linux, all on Linux, install each and make an app with it.
A release waits for "Ready to release": all compiles, the tests on Linux, the web build in a browser, an Android build and
the installs on Linux. The long checks (phones, other browsers, all that needs a Mac) end in "Checked" after it: what they find is
mended in the next release. `.github/workflows/release.yml` takes those same files, so it builds nothing and waits for no Mac, and makes the release that
`install.sh` reads. After that it installs it once more from the web, on Linux. To try all of it on your own computer: `sh scripts/release/package.sh out && sh scripts/release/install-test.sh out`.

The npm packages hold the same files. The workflow sends them once the repository's variable `NPM` is `true` and npm trusts
`release.yml` for each of the four packages. The first time, somebody signed in to npm runs `sh scripts/release/publish-npm.sh` with
the folder of a release's files.
