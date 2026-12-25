# Compiler problems we work around

Last tried on Blood 0.0.22, where all of these are still there. To be reported upstream.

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

## A body passed on by a function that is not `@inline`

`[access] unsupported construct: malformed`, only when a test or a build is compiled and not in `vein check`. It names the
function that draws the page, not the one at fault: a function without `@inline` that takes a `body` and calls it in two
places, one of them inside another `body`. A `section` in what it is given is enough.

Call `body` in one place. Where two kinds of box can be around it, open the box in a function of its own that returns the
`ui.Group`, call `body`, and close it with `v.end` (`open_page` in `pkg/vein/containers/header.blood`).

## A part's argument used again by a part inside its block

`[access] rejected call_aliases: this call's arguments alias one another`, at the outer call. It happens when a
function hands a value to a part that takes a block, and that block hands the same value to another part that takes a
block:

```blood
fn open_row(mut v: ui.View<Msg>, e: vein.Env, body: |mut ui.View<Msg>| -> ()) {
    vein.cell(mut v, e, "row", vein.Cell {}) { mut v =>
        vein.pressable(mut v, e, "open", "Open", ui.Box {}, .Open) { mut v, _down => body(mut v) }  // `e` again
    }
}
```

Give the inner part a second name, `let inside = e` above the row and `inside` here. `Env` is copied, so it costs
nothing. The same for a key or words: `key.clone()`, or a literal. `@inline` does not change it. It is why
`vein` once seemed closed to components of an app's own; [components.md](components.md#a-component-of-your-own) has the
way to write one.

## A block cannot give away what it captured

`[check] rejected loop_move_capture: cannot move an outer local inside a loop block`, or, where the callee says `move`,
`unsupported closure: a closure is second-class`, which names neither the value nor the reason.

```blood
fn open(mut v: ui.View<Msg>, e: vein.Env, move msg: Msg) {
    vein.cell(mut v, e, "row", vein.Cell {}) { mut v => vein.button(mut v, e, "go", "Go", vein.ButtonSpec {}, msg) }  // gives `msg` away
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

## A copy of a generic message counts as borrowed

A clone of a generic value read out of a slice or a struct, handed straight to the view, is still counted as borrowed
from where it was read. A block called afterwards is then refused, with an error about something else.

```blood
priv fn first<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, msgs: [Msg]) { if msgs.len() > 0 { v.answer(msgs[0].clone()) } }

@inline
pub fn wrap<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, body: |mut ui.View<Msg>| -> ()) {
    let mine: Vec<Msg> = []
    first(mut v, mine.view_of())
    body(mut v)
}
```

`[access] rejected cannot_mutate_immutable_borrow: cannot mutate read parameter v`, at `body(mut v)`, or
`view_escapes: borrowed view`.

Way round: take the copy out of a list of its own.

```blood
priv fn copied<Msg: std.Clone + std.Storable>(msg: Msg) -> Option<Msg> {
    let one: Vec<Option<Msg>> = [.Some(msg.clone())]
    std.mem.take(mut one[0])
}
```

## Unoptimised WebAssembly stops as it loads

`memory access out of bounds`, in a browser, from a dev build for `wasm32-unknown-unknown` without `--opt`. A test, a
release build and a native build are fine. `cli/page.blood` compiles the page with `--opt 1`.
