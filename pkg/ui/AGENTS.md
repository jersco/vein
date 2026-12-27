# Working on the engine

Read [README.md](README.md) for the phases and where things are, and [`GLOSSARY.md`](../../GLOSSARY.md) for the words.

- **Whose file.** A new file goes in `ext/`. A file outside it is Blood's: change as little of it as a call into `ext/`
  needs, and do not split or reformat it. [`docs/design/engine-layer.md`](../../docs/design/engine-layer.md) says why.
- **Tests.** Most of the engine's tests are in `pkg/testing/*_tests.blood` and `gallery/*_tests.blood`, as they go through
  a test phone: `vein test` runs them all, `vein test gallery -k "name"` some. `vein check` also compiles what nothing calls.
- **Nothing on the heap in a warm frame.** `@budget(max_heap_allocs: 0)` makes the compiler hold a function to it. Keep it.
- **Never restart a spring.** Aim it somewhere else from the place and speed it has now.
- **Text that moves** is laid out where it comes to rest and shifted by what is left. Laid out anew each frame, it steps by
  whole pixels.
- **Shaders exist twice,** in `mac/shaders.metal.inc` and `web/shaders.js`. Change both, then run
  `sh pkg/ui/mac/build-metallib.sh` and `node pkg/ui/ext/android/make-shaders.mjs`, which needs the NDK's `glslc` for
  Android's Vulkan backend.
- **What the hosts and Blood share** is in `ui_host_abi.h`, `ui_types.h` and `ui_host_abi_gen.h`, derived from `host/abi.blood`
  and `gpu/abi.blood`. `host/headers_tests.blood` fails, and says which line, when a file is not the newest.
- **No dead code.** `.toolchain/blood-*/blood lint --dead pkg/ui` lists what nothing reaches.
- **`draw` never runs just to animate.** Move with `View.live` and `View.follow` (`follow.blood`, placed at commit by
  `slab/follow.blood`); a finger takes such a number with `View.drag` (`drag.blood`). `v.spring` is only for what needs
  the value in `draw`, and its comment says why. `Scene.work()` counts what each frame did.
