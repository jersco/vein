# A changed word, before the compile

A word or a size changed in a view takes about a second to reach the screen, nearly all of it the compiler. So
`vein dev` sends such a change to the running app first, and compiles afterwards as it does for every save.

## How it works

- `vein dev` compiles a copy of the project, in `.vein/live/<app>`. There `"Today"` in code that draws reads
  `ui.View.said(v, 1, "Today")`, and `12.0` reads `ui.View.num(v, 2, 12.0)`. Both answer with what was told, else with
  the literal. They are called in full since a package that lists no dependency on `ui` cannot write `v.num(…)`. No
  line moves. `num` is generic, so `12.0` keeps the type it had. What you wrote is never touched. The real numbers are
  long: each is made of the function the literal stands in and its place there, so that one literal more or less changes
  the code of that function alone.
- On a save it compares the pieces of each file with those the running code was built from. When only rewritten literals
  differ, their numbers and new values go to the app (`ui.EV_TELL`), which draws again with its state as it is. Any
  other difference, a line split or joined among them, waits for the compiler.
- The compile follows, and what it brings wins: new code starts with nothing told. So a wrong guess lasts a compile at
  most. A literal changed back, or changed again while the compiler runs, is told again.
- A save that only changes literals while the compiler runs is told at once, and that compile goes on. Any other save
  stops it and starts it again, but not a third time in a row, so saving often never holds it off.
- What is told is counted from the code the app says it runs. An app that did not take new code is told nothing until it
  has taken some.

## Which files

Those of the app and of the packages beside it, and of packages added from a folder outside the project: the copy
holds these in `.vein/plugins`, where a save in their folder lands first. A package from git is compiled as it is.

## Which literals

A string, a number with a point, or a whole number for a `u8` (colours), when it is the whole argument of a call or the
whole value of a struct's field, in a function that takes a `ui.View`. What the call or the struct takes is read from the
declarations in `ui`, `vein` and the app:

- A string only under a name for words people read: `text`, `title`, `label`, `hint`, `message` and their like. Never
  `key`, `id`, `name`, or anything something is looked up by.
- Not in a pattern of a `match`, a `const`, a field's default, a function that does not draw, a closure that the signature
  of its function gives no view (a canvas's), a string with `$` in it or over two lines, or a number with a type written on it. Bools and enum words are compiled like any other
  change.
- When two declarations of one name disagree, neither is rewritten.

## Where it is, and what it may not do

`cli/live/` reads Blood: it is the only part of the tool that does, and it is a second reader beside the compiler. It has
one way in, `reader.change(before, now)`, which answers with the values to send or with "compile", so that it can be
thrown away the day Blood offers its parser. Any doubt means compile. Its tests make thousands of small random edits to
every Blood file of the framework, the Gallery and the templates, and check for each save that is told that what would be
compiled differs from the code on screen only in the values told.

A build for people has none of this, and a test holds it there: the app loop does not know the event, and only the
bridge that `vein dev` writes hears it. What is left is an empty list in each view, which nothing fills.

## When the copy is not the code

If the copy does not compile, the project is compiled as written and its mistakes are shown, at the lines and columns you
wrote. So a mistake is compiled twice before it shows: on the Gallery in a browser after 1.2 s, against 0.55 s with
`--exact` (a four-core Linux machine). A mended save takes what any save does. If the project compiles where the copy did
not, the rewriting was at fault: `vein dev` says in one line that quick reload is off and why, keeps the whole of what the
compiler said in `.vein/live-fault.txt`, and goes on without a copy. `vein dev --exact` never makes one.
`vein build`, `vein test` and release builds never see it.

A stop while the app runs (`index out of bounds`) names the right file and line; on a line with a rewritten literal its
column can be off.

## The terminal

One line for each save, with where the time went: how long until the save was seen, how long the compiler took, and how
long the rest was.

```
app.blood  on screen in 39 ms (seen 15, sent 24)
app.blood  on screen in 1087 ms (seen 18, compiled 968, sent 101): state kept
```

The second is a change that had to be compiled. After a line of the first kind the compile is silent, unless it cost the
app its state or failed.

## Cost

On a Mac, a changed literal is on the screen 22 to 42 ms after the save, against 1.1 to 1.5 s for a change that is
compiled (the Notes template). In a browser it is 50 to 140 ms against 3 to 3.5 s (headless Chrome on a four-core
Linux machine): the server hears its pages while it compiles. On an Android emulator
(x86_64 with no graphics chip, on a shared Linux server) it is 110 to 200 ms against 3 to 4 s, of which sending the code
takes 0.4 s, and a mistake shows after 1.6 s; an app that was closed and opened again by hand gets what was saved
meanwhile and keeps its state. The Gallery's cold build with every literal wrapped took 7% longer and its code grew 1.6%
(measured on the proof). The copy takes about 50 MB in `.vein/live/<app>`, and shares the compiler's memory files with the
project where the disk can.

`node scripts/check/literals.mjs` also checks that the copy of every app in this repository compiles and passes that app's
tests.

## Not yet

- A phone without a direct connection gets the change with the compiled code.
- Theme colours, `words/*.json` and pictures could be sent the same way.
