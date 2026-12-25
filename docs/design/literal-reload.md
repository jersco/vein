# Changing a literal without compiling: the proof

A word or a size changed in a view takes about a second to reach the screen, nearly all of it the compiler. This is
whether `vein dev` can send such a change to the running app first, and compile afterwards as it does today.

**It can. Save to the app's answer: 11 ms on the simulator, 13 ms on the Mac** (medians of 12 saves; the pixels follow
at the next screen refresh).

## How the proof works

- `vein dev` compiles a copy of the app in which `"Today"` in a function that takes `ui.View` reads
  `v.said(1, "Today")`, and `12.0` reads `v.num(2, 12.0)`. A line stays a line. `said` answers with what was told, else
  with the literal. No types are needed: `num` is generic, so `12.0` is still the `f32` it was.
- On a save the tokens are compared with the last ones. When only wrapped literals differ, their numbers and new values
  go to the app, which draws again with its state. Anything else goes today's way.

## Measured

| | |
|---|---|
| Save to seen | 5 to 6 ms |
| Comparing tokens (Python, 95 lines) | 6 ms |
| Send, draw again, answer | 1 to 2 ms |
| Cold build of the Gallery, all 1,819 literals wrapped, 3 each by turns | 6.0 s as written, 6.4 s wrapped (+7%, CPU +9%) |
| Code in the library | +1.6% |

## What it covers

Of the last 50 commits that touched `gallery/`, 29 changed a view file. **None was wholly literals; 2 of 199 changed
places were** (6 with every literal and integers). Three of four changed places add or remove code. A commit holds many
saves, so this says little about the loop it is for: saving again and again to get a label or a gap right. History
cannot tell how often a save is that.

So it makes one kind of edit about a hundred times faster and leaves every other as it is.

## To build it for real

1. **Struct fields count too.** `vein.Bar { title: "Today" }` is where most titles are, and most sizes are in `ui.Box`.
   Call arguments alone would miss them.
2. **Keys must stay.** The proof guessed which argument is a key and was wrong for `vein.section`. The tool has to read
   the signatures and leave every parameter named `key`.
3. **Forget what was told when new code arrives**, or old words override the new ones.
4. **Kept-back parts** of a view (memoized) must be drawn again when a value is told.
5. **No allocation per frame.** The proof copies each string on each draw.
6. **A mistake's column** moves on a wrapped line, and has to be moved back. Lines are right already.
7. Release builds and `vein test` compile what was written, never the copy.

Android and the web need only their way of sending: the lookup is plain Blood. Theme colours, `words/*.json` and
pictures can go the same way, as data.

The proof is not in the framework: it was a changed copy, a Python watcher and the door `vein do` uses.
