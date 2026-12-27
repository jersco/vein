# Compiler problems we work around

Last tried on Blood 0.0.23, where all of these are still there. To be reported upstream.

## A value with a function in it is lost after a loop

`[lower] unsupported ownership: BIR ownership rule UseUninit`, for any value that has a function type anywhere inside it
(in an `Option`, an enum, a `Vec`, a `Box` or a generic type), when it is a parameter, or a copy of one, and is used
after a loop that has a callback keeping a local. Reading a field that is not a function is enough.

```blood
@derive(Copy) pub struct Env { pub f: Option<fn(u64) -> u64> = .None, pub n: u64 = 1 }
pub enum M { A(u64), B }
fn take(mut out: Vec<M>, e: Env) { out.push(.B) }
fn field(mut out: Vec<M>, send: |u64| -> M) { out.push(send(1)) }
fn a(mut out: Vec<M>, e: Env) {
    for i in 0..2u64 { field(mut out) { x => M.A(x + i) } }
    take(mut out, e)
}
```

It compiles without the function field, without the loop, or when the callback keeps nothing.

The callback does not have to be in the loop. A body that is only called under a condition is enough, and `ui` calls a
container's body that way, so a component meets this:

```blood
@inline fn maybe(go: bool, mut out: Vec<M>, body: |mut Vec<M>| -> ()) { if go { body(mut out) } }
fn a(mut out: Vec<M>, go: bool, send: |u64| -> M) {
    maybe(go, mut out) { mut o =>
        let n = o.len()
        field(mut o) { x => send(x + n) }
    }
    for i in 0..3u64 { out.push(send(i)) }
}
```

It compiles when `maybe` always calls `body`. In a component: a row or column with such a callback, then a loop that
uses `send`. Move the row into a function of its own, as `code_row` in `pkg/vein/controls/color_panel.blood` does.
`vein check` does not see it; a test or a build does.

So nothing an app passes around holds a function: not `vein.Env`, `ui.View` or `System`. A theme names painters by number
(`vein.Parts`) and keeps what differs for a kind as data (`Theme.only`). `gallery/style_tests.blood` has a test that uses
an `Env` after such a loop.

## A block cannot give away what it captured

`[check] rejected loop_move_capture: cannot move an outer local inside a loop block`, or, where the callee says `move`,
`unsupported closure: a closure is second-class`, which names neither the value nor the reason.

```blood
fn open(mut v: ui.View<Msg>, e: vein.Env, move msg: Msg) {
    vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.button(mut v, e, "go", "Go", msg) }  // gives `msg` away
}
```

A block may run more than once, so it cannot give the value away. Write `msg.clone()`, with `<Msg: std.Clone>` on a
generic function. The same goes for a `String` or a `Vec` put into a list inside a loop.

## Private names are shared by a namespace

`[load] rejected duplicate_definition`: two files of one namespace cannot each have a private function, constant or
type of one name.

```blood
// one.blood                          // two.blood
namespace a.one                       namespace a.one
priv fn mark() -> u64 { 1 }           priv fn mark() -> u64 { 2 }
```

Name private things for their file's subject: `toast_mark`, `row_mark`.

## A generic message counts as borrowed

`[access] rejected view_escapes: borrowed view`, naming a local that only a callback holds, in a function that is
generic over the message and hands the view what a callback returns:

```blood
struct Bag<M> { held: Vec<M> }
fn Bag.keep<M>(mut b: Bag<M>, move m: M) { b.held.push(m) }
fn asking<M: std.Clone>(mut b: Bag<M>, write: |move str| -> M) { b.keep(write("y")) }
fn alert<M: std.Clone>(mut b: Bag<M>, send: |u64| -> M) {
    let unsent = send(0u64)
    asking(mut b, { move _x => unsent.clone() })
}
```

An unbounded `M` may hold a borrow, so what a callback returns may too. Bound it: `M: std.Clone + std.Storable`. Every
`Msg` of an app is already both, so the bound costs a caller nothing; a generic function of one's own that calls one of
these needs it too.

## Unoptimised WebAssembly stops as it loads

`memory access out of bounds`, in a browser, from a dev build for `wasm32-unknown-unknown` without `--opt` (0.0.22).
On 0.0.23 a small app's page loads, and the Gallery's crashes the browser's tab instead. A test, a release build and a
native build are fine. `cli/page.blood` compiles the page with `--opt 1`, with which the Gallery's loads.

## `blood test` takes far longer than the check to say that code is wrong

When a definition is refused and many tests reach it through functions that call each other, `blood test` says nothing
for minutes (`vein test` once ran 40 minutes on four type errors), and `blood check` lists them in seconds. 200 such
functions and 200 tests: 19 s against 1 s without the mistake, on 0.0.22 and 0.0.23. `blood test --list` is as slow.
`cli/testing.blood` runs the check first, and asks for the list after it.

## What a pruned cache took stays gone while the output is there

`~/.cache/blood/objs` is one cache for every project on a computer, and Blood prunes it. A link step of one's own that
keeps the list of objects, as `vein dev web`'s does, is then left with names of files that are not there: `blood build`
does not write the list again while the source is as it was and the list is there, so what is gone is not made either,
after a restart too (0.0.24). Without the list, the next build makes both. `vein dev web` therefore looks at every name
before it links, and removes the list when one is gone (`Page.link`, `cli/page.blood`). For Blood: an output that names
files of the cache is not up to date without them, or the prune leaves them.
