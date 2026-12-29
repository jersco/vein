# Vein

Apps for iPhone, Android, Mac and the web, written in Blood. **Goal:** the app changes on the phone as the file is saved, and feels better than what people write by hand.

## Read first

- [CONTRIBUTING.md](CONTRIBUTING.md): what a change needs, and which checks run.
- [docs/components.md](docs/components.md) and [docs/behaviour.md](docs/behaviour.md) before a new component: it may be a few lines of what there is.
- [pkg/ui/README.md](pkg/ui/README.md) before touching the engine: what is Blood's and what is ours.
- To use a running app: [docs/agents.md](docs/agents.md).

## Work

```sh
./vein dev web gallery                             # everything there is, in a browser
./vein check gallery && ./vein lint                # mistakes, and what could be better: no warning may be left
blood test --release testing.pick_tests            # the tests of one part, in seconds
sh scripts/check/file-size.sh && node scripts/check/docs.mjs
```

Never run `blood test testing` as a whole for one change: it takes many minutes. Name the file.

## What must stay true

- **Generic only.** Nothing of one app, no word of one trade. What an app needs and others would not is a recipe.
- **Behaviour without a look, then the look.** `pkg/vein/bare` holds how a thing answers a finger, a key and VoiceOver. `pkg/vein` draws it.
- **Every platform.** A component works by touch, mouse, keyboard and screen reader, right to left and in large type.
- **A finger moves a picture without a `draw`.** Use `v.glides`, a glider or a door; draw when something begins or ends.
- **The engine extends Blood's `ui`.** Our files stand apart in `pkg/ui/ext`. What Blood comes to do itself goes from ours.
- **Docs change with the code:** the page in `docs/`, its sample in `docs/samples/`, and a line in CHANGELOG.md under "Unreleased".
- Measure before making anything faster (`vein measure`), and say the number.
