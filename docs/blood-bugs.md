# Compiler problems we work around

Blood 0.0.19. To be reported upstream.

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

So nothing an app passes around holds a function: not `sui.Env`, `ui.View` or `System`. A theme names painters by number
(`sui.Parts`) and keeps what differs for a kind as data (`Theme.only`). `gallery/style_tests.blood` has a test that uses
an `Env` after such a loop.

## A body passed on by a function that is not `@inline`

`[access] unsupported construct: malformed`, only when a test or a build is compiled and not in `vein check`. It names the
function that draws the page, not the one at fault: a function without `@inline` that takes a `body` and calls it in two
places, one of them inside another `body`. A `section` in what it is given is enough.

Call `body` in one place. Where two kinds of box can be around it, open the box in a function of its own that returns the
`ui.Group`, call `body`, and close it with `v.end` (`open_page` in `pkg/sui/containers/header.blood`).
