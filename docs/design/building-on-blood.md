# Building on Blood's packages

`pkg/ui` began as Blood's `ui`. The aim is to depend on theirs, not to keep a copy. This page says what stands in the
way. What we add, and where it stands beside theirs, is in [engine-layer.md](engine-layer.md). Measured against Blood v0.0.22.

## Where our copy differs

In the files that still follow theirs (the ones [`pkg/ui/BASE`](../../pkg/ui/BASE) does not mark as ours), `diff` with
their 0.0.23 counts about 5,800 lines we took out, 1,900 we added and 8,300 changed (both sides). What we took out
conflicts with nothing that needs a person, but no dependency can leave it out.

From 0.0.23 we took the springing scroll end (`Overscroll.Stretch`), `Style.scale`, `rotation` and their anchor, the
breaks after the punctuation of a path or a link on Android, Escape leaving the focus unseen there, a focused field
taking the keys it types before `View.key`, and the Insert key. All but the last two are asked for, so nothing draws
differently until a component does. We did not take their `platform_field` (it needs their Android editor, which we do
not have), their Vulkan turning of cards and encoded sRGB (our painter does both another way), their 64-bit list sums,
or their letter spacing, line height and tabular digits: ours came first and `Font` keeps them.

### One rule we keep different, on purpose

`on_click`, `describe` and their like, called after a box's block, act in theirs on the box. In ours they act on the
node declared last, which is the last thing inside it. Right after a `rect`, `text` or `icon` both act on that node,
and before a box's first child both act on the box. The rule is one function, `last_scoped_node` in `view.blood`.

We do not switch now. A probe in the engine ran over the Gallery, a large app, the templates and the packages' tests, and
at 68 call sites the two rules chose different nodes. 49 are in `vein`, 17 in the app, 2 in tests, none in the Gallery's own
code, and none is an `on_click`. Calls that no test runs are not counted.

| Call | Sites | With their rule |
| --- | --- | --- |
| `decorative` | 44 | Hides the whole box, not only the last thing in it |
| `describe`, `describe_heading`, `announce` | 18 | The words move to another node |
| `name_field` | 4 | **The name is dropped, and nothing says so**: it writes only on a field's own node |
| `zoom_last` | 1 | Zooms something else |
| `on_key` | 1 | The key has another scope |

A switch needs a check first, in two steps, because a call that says nothing about the rule must never change meaning:

1. `vein check` refuses one of these calls unless it directly follows a `rect`, `text`, `icon` or `field`, or stands
   first in a box's block. This reads the code, so it names every place, also those that no test runs. Each is
   rewritten.
2. Later, a call after a block is allowed again, with their meaning.

Code that passed the first step does not change meaning at the second. The check is not built.

Text is broken into lines by their code (`HostText.wrap` in `host/text.blood`). Ours adds three things to it: letter
spacing, points between lines, and the rule that no short word stands alone on a second line. The file follows theirs
again. Their code that splits wrapped runs for a painter came with it and is not used: our hosts break what they draw.

## Hooks that would let us use `ui` as it is

Their packages keep fields private, so each of these needs a public way in. None is tried yet.

1. **Ask `draw` a question.** A public probe: name a node, set a request, run `draw`, read the reply. Pans, native views,
   list news and Dismiss all need it.
2. **Our data on a node.** A table a package owns, carried through memo, probes, retained frames and exits, as their own
   columns are. Clocks, numbers to follow, zooms, turns and what a painter drew.
3. **A transform and an opacity per node** that paint, clips, hit tests and screen reader boxes all use. Turn and zoom.
4. **Paint from outside.** A step before and after a node's own shapes: painters, letters that arrive one by one.
5. **Events they do not know.** What a host sends and `ui` does not handle goes to the package, with `Cmds` it can add to.
6. **Springs a package owns** in the spring book: aim, hold, let go.
7. **Room in a text run** for a fade, line count and letter spacing, and a font face wider than 8 bits for the weight.
8. **A screen reader's extras:** reading order, headings, a value that can be adjusted, announcements.
9. **A box closed by a later call.** `keep_open` (`view.blood`), `end_to`, `draws_inside` and `key_held` (`by_call.blood`): `sidebar_view` and
   `split_view` open boxes in one function and close them in another, so as to call the app's closure from one place.

With 1 to 4, most of what we added could sit in a package of ours. Glass, frost, field layout and handoff, which we took
out, would come back as weight in every build unless they can be left out.

## What we have that they might want

Nothing has been sent. From our history, and missing from v0.0.23 by reading:

- Text that only moved is not set again on the Mac (`mac/glyph_memo.inc`). Setting text in a scrolling screen of 1,570
  glyphs went from 102 to 25 µs a frame on an M-series Mac, measured on our copy before this merge.
- A `Fill` child is not squeezed below its widest word when its row has room to give (`slab/layout.blood`). Theirs keeps
  the even split only when the `Fill` children are equally wide.
- `Decl.find` answers from an index of the ids, filled when a draw ends (`slab/layout.blood`). Theirs searches all
  nodes, and `visible` asks once for each thing a screen reader is told, in every frame.
- Springs and slides are found in a table once there are more than 128 (`motion/places.blood`). Ours searched all of
  them for each new one, so a long screen cost the square of its rows. Not compared with v0.0.22.
- The reading order of rows that stand finds each row's entries by their nodes (`slab/row.blood`). Ours went through the
  whole list for each such row. Not compared with v0.0.22.

## Their other packages beside ours

A finding only. Nothing of theirs was built or run for this: conformance and speed are unmeasured.

| | theirs, without tests | ours | what depending on theirs would change |
|---|---|---|---|
| `md` / `markdown` | 12,200 lines, of which 4,500 entity table and 1,100 terminal output | 3,200 lines, 652/652 CommonMark, streaming with repair | Its events carry source ranges, which an editor needs. It has no footnotes or alerts, and no repair of half-written text. We would keep `doc.blood` and feed it from their events. |
| `syntax` / `markdown/highlight` | 6,700 lines, 11 languages | 200 lines, 17 names for languages | Better colouring, more to download on the web. It lacks Go, Kotlin, Java, YAML, markup and styles. |
| `diff` | 7,400 lines | none | Nothing to replace. Use it the day a component shows a diff. |

`md` is the one worth a measured trial: run both on the CommonMark examples and on a long streamed answer, then decide.
Today it would trade working features for someone else's upkeep.

## What makes a save slow, in their compiler

Measured with 0.0.22 on the Gallery, `--dev` for the simulator with the compiler kept in memory, on a busy Mac (load 10-20),
so these say which is large, not how long exactly:

| One change | Compile | Where it goes |
| --- | --- | --- |
| a comment | 0.5 s | nothing to check; writing out, closing the store and naming symbols take the same for every build |
| a word in a view of the app, 45 lines | 1.1 s | 0.8 s of checking, half of it who owns what (`access`, 48 passes) |
| a number in a component of ours: `button`, `section`, `content_unavailable_with` | 3.5-5 s | 3-3.8 s of checking: `access` runs 490-640 passes for one changed function |

The third is the same for a component with and without a body, so it is not how ours are written. Every new Blood is
measured again.

The compiler's daemon stays only for Android's library build, where a save of the starter took 1.85 s with it and 2.25
without (Linux, five saves, three times), for 1.1 GB or more. It made no difference to the web and 0.1 s on a Mac.
`blood daemon stop` finds a daemon only with the very settings of its build (`HOME`, `PATH`, the Android variables, the
cache and the C compiler), so `vein` looks in `ps` for the one that was given this project's linker, and ends that.

### One store for each target

Blood keeps what it has checked in a store, and a build for another target than the last one there does
not use it: the check starts over, even with no line changed. `--store-branch` does not keep them apart, `--db` does, so
every `vein` build with a `--target` has a store of its own, in `.vein/db` (`own_store`, `cli/stores.blood`). One changed line,
the two targets built in turn (a GitHub machine, EPYC 9V45, Blood 0.0.22):

| | one store | a store each |
| --- | --- | --- |
| new app with 1000 rows | 7.0-7.4 s | 1.4-1.7 s |
| the Gallery | 22.5-23 s | 2.5 s |

Fast, `--opt 2`, release builds and `blood check` in between cost nothing, so the target alone names the folder.

From Blood 0.0.23 the store of a build for the machine itself is in the user's cache (`<cache>/v1/ws/<key>`, a key for
each checkout), and `.blood` is read by nothing. The cache must lie outside the project: `vein` no longer names one of its
own.

### A store for each question

`check` and `test` follow the same rule. `vein check` asks about the app, then its widgets, then its share screen, and
in one store each of these was worked out from nothing, every time. Since 26 December each question has a store
(`ask_kept`, `cli/stores.blood`): `.vein/db/check-NAME`, `.vein/db/test-FOLDER`.

A store can hold answers to several questions: in small made-up workspaces, asking about one package, then another, then
the first again builds on what was there. In this repository it does not, even for two packages of a few lines that
depend on nothing, and taking members out of the workspace found why: with `pkg/ui` among them (and what it depends on),
another question starts from nothing. Every project of vein has `ui`. Which part of `ui` does it is not known: what its
`package.blood` declares (`ffi`, C sources, `test_caps`, dependencies), put on an unused package of a small workspace,
did not.

`blood check gallery.bridge`, a GitHub machine with 4 processors, Blood 0.0.23:

| | |
| --- | --- |
| from nothing, or with one store after the widgets were asked | 17-23 s |
| a store of its own, nothing changed | 0.05 s |
| one function of the app changed, or a private one added | 1.2 s |
| a new field in the app's state | 11 s |

Blood records the answer it works out from nothing and no later one, so each later ask works out again all that changed
since: four changed functions of the Gallery took 3.5 s, and after a new field every ask took 11 s, changed or not. Its
profile (`--self-profile-json`, one line) says whether an answer was `fresh`, `stale` or a `hit`; a store whose stale
answer takes more than half of what the fresh one took, and more than 3 s, is thrown away, and the next ask starts over.

The programs of an app (itself, its widgets, its share screen) are asked about at once, a process each, unless
`BLOOD_THREADS` says how many threads there are: then one after the other.

A store of a large app is 90 to 850 MB and the disk is somebody's: what check, test and `vein dev` keep (the latter in
`.vein/live/APP/.vein/db`) is held under 2 GB, the one used longest ago going first (`tidy_stores`, after a check or a
test). Not one just asked, none of an app with a `vein dev` session, and none a running `blood` names in its `--db`. The
builds' stores are not counted: one of a large app alone is up to 1.7 GB, and without it a build starts from nothing.

A package that appears in the project also makes the next answer start from nothing, so `vein` makes the ones it needs
before it first asks (`make_room`).

Mistakes are said from a remembered answer as from nothing, at the same line and column (a wrong type and an unknown name
in text the app shows, both ways).

### One changed line of an app, taken apart

25 December 2026, `vein dev web`'s build, each time with a text the compiler had not seen (it keeps results by content,
so switching a line back and forth measures less than editing). GitHub, EPYC 9V45, ms; through `vein` it is about
0.25 s more.

| | new app, 1000 rows | the Gallery |
| --- | --- | --- |
| Blood, in all | 1550 | 2570 |
| checking (of which `access`, who owns what) | 510 (270) | 750 (160) |
| the C compiler on the one unit that changed | 405 | 350 |
| writing that unit's code, and what is made of the whole program around it | 280 | 740 |
| writing out the store | 110 | 240 |
| the same build with only a comment changed | 125 | 205 |

On an Apple-silicon Mac that was very busy: 1.1-1.3 s for the new app and 1.5-1.6 s for the Gallery, for the web, the
simulator and the Mac alike. Apple targets give static libraries only, so their arm64 development backend is not used.

The unit that one changed line rebuilds holds about 100 functions, `vein`'s and `ui`'s for the app's own types among
them; the changed one is a quarter of its bytes. So there is nothing to gain by compiling the framework ahead: only that
unit is compiled as it is. Tried, and not worth building:

| | |
| --- | --- |
| compiler kept in memory | nothing on the web; Android's library build 3.2 s for 3.8 (busy Linux), 660 MB |
| `--opt 0` on the web, or `-O0` for the C compiler alone | 0.1-0.2 s of 1.5-2.5, and the browser gets code twice the size or more. Not tried in a browser |
| Zig's clang against another | 1.2 s and 1.0 s on the same unit (busy Linux) |
| a faster linker, or linking only what changed | linking is 0.01-0.2 s |

## Where their compiler stops a closure

One function may expand at most 256 calls that take a block. The message speaks of recursion, though there is none. In
`vein` a section is several such calls, and about 40 of them in one closure are too many. With `five() { }` written
52 times in `main` this stops, and with 51 it passes:

```blood
namespace probe

@inline
fn part(body: || -> ()) { body() }
@inline
fn five(body: || -> ()) { part() { part() { part() { part() { body() } } } } }

pub fn main() {
    five() { }; five() { }; five() { }  // ... 52 in all
}
```

The message: "[access] rejected block_expand: probe.part takes a block and reaches itself; a recursive block-taking
function cannot be expanded".

## Where a browser stopped

On a phone Blood says the file and line of a stop (`trap: bounds_check in app:app.update at app.blood:42`), also in a
release build, in a library and in a function put into its caller. For `wasm32-unknown-unknown` the same place records
numbers: the kind, one for the function and one for the place in it. It records no file and no line, nothing written
beside the module says what the numbers mean, and there are no debug sections. So `report` has the kind alone there.

What was looked at, on 25 December 2026 with a new app (1.9 MB of wasm before `wasm-opt`):

- `--symbols` adds a name section of 125 KB, 62 KB compressed. It names the function a stop ended up in: an index past
  the end in a library is blamed on the app's function it was put into. No lines.
- A table can be made from what the compiler shows: the native IR has each place's number, a native link has its file and
  line, the wasm IR has each function's number. Paired by their order in each function, 4,385 of 4,582 places got one
  `file:line`, and none got two; the lines were not checked against the source. It takes three more compiler runs of
  about 3 s each on top of a 3.5 s web build, a stand-in C compiler, a written `main`, and names private to the compiler.
  A new Blood could break it, or make it name a wrong line. We did not build it.

Asked of Blood: write beside the `.wasm` a table from those two numbers to file and line, the ones it writes for a native
target. Beside it, not into it: every visitor would download them. With that table, the page fetches it after a stop and
sends the same words as a phone.

## `dbg()` in a browser

`std.rt.diag_write`, which `std.dbg` writes with, returns at once on wasm32, so nothing of it reaches the page, and a
package cannot write in its place without an effect on every function that calls it.
