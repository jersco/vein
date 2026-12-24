# Taking a new release of Blood
Vein pins one compiler. Blood releases often and breaks freely before 1.0, so take each one while the step is small. First
read its notes and `UPGRADE.md`: `https://github.com/anomalyco/blood/releases`.

## 1. Change the pin

```
scripts/update-blood.sh 0.0.23
./vein check
```

The script takes the release's checksums, and `vein` checks what it downloads against them. Fix what the compiler now
refuses, and note each kind of change and how often it came up: the next person meets the same.

## 2. Try it

- `./vein test`, and `./vein test gallery --pictures`.
- `./vein build gallery web`, `iphone` and `android`, and open each. The browser is the strictest about what the compiler
  makes.
- `./vein dev gallery` on a simulator: change a line while it runs, and see that what you had typed is still there. Hot
  reload moves the runtime's state by hand. `pkg/ui/ios/BloodState.c` lists the runtime's globals with their sizes. One
  that a release drops ends `./vein build gallery sim` with "Undefined symbols" (0.0.21 did so on Apple's systems), and
  one it adds or grows breaks reload without an error.

## 3. Take back what we no longer need

Try each case in [blood-bugs.md](blood-bugs.md) with the new compiler, and with the old one to see that your case still
shows the bug there. Where it is fixed, remove the workaround if the code gets simpler, and take the entry out. The
`--opt 1` in `cli/page.blood` is one of them: build a web page without it and open it.

## 4. Look at their `ui`

`pkg/ui` and `pkg/abi` began as Blood's own, and they keep fixing theirs:

```
git log v<old>..v<new> -- pkg/ui pkg/abi
```

Bring over a fix with a test of ours that fails without it, and keep the credit the README gives. Read their files as you
would anything from outside: run none of their scripts.
