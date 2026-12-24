# Working on Vein

[How Vein is built](docs/architecture.md) says which parts there are, what each may know about, and the rules they keep.
Read it first: most of a review is about those rules.

```
git clone https://github.com/jersco/vein && cd vein
./vein dev gallery        every component, on your phone, a simulator or in a browser with `web`
./vein check gallery      finds mistakes in seconds
./vein test gallery       taps through all of it without a screen
./vein test               everything: the packages, the Gallery, the starters and the tool
```

Before you send a change:

- Add a test that fails without it. [Testing](docs/testing.md) shows how to tap, type and read what is there.
- Change what a page does in the browser? `./vein build gallery web && node scripts/web-touch.mjs` drags it with a finger.
- Change a shader? Do it in `pkg/ui/mac/shaders.metal.inc` and in `pkg/ui/web/shaders.js`, then run
  `sh pkg/ui/mac/build-metallib.sh` and `node pkg/ui/android/make-shaders.mjs`.
- `sh scripts/file-size.sh`: a file has at most 800 lines, and the ones that were longer only get shorter.
- Look at it in light and dark, with a finger and with a mouse.

GitHub runs all of this for every pull request: the tests on Linux, the Gallery in a browser, and builds for Android,
iPhone and Mac. The web and Android builds can be downloaded from the run.
