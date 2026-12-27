# My Plugin

A plugin for [Vein](https://github.com/jersco/vein) apps. Say here what it does.

## Use it

```sh
vein add github.com/YOU/vein-myplugin
```

```blood
// Add to your app's Msg: Greet, Myplugin(myplugin.Event)

// In App.update. Read what it tells here: `.Myplugin(.Greeted(words)) => …`
.Greet => { let _ = native.send(mut cmds, myplugin.Call.Greet { name: "you" }) }
.Myplugin(_) => {}

// In App.heard, before .None:
if myplugin.heard(mut r) is .Some(e) { return .Some(.Myplugin(e)) }

// In App.screen, inside a section. Your button sends .Greet, and under it is the plugin's own.
vein.button(mut v, e, "greet", "Greet", .Greet)
native.show(mut v, "myplugin", myplugin.View.Button { label: "Hello" }, .Fill, .Fixed(48.0), 10.0) { e => .Some(.Myplugin(e)) }
```

## Work on it

```sh
vein dev      # runs example/, and builds it again as you save
vein test     # no phone needed: the phone's answers are faked
vein check
```

## Publish it

Fill in LICENSE, push this folder to `github.com/YOU/vein-myplugin`, give the repository the topic `vein-plugin` so that
people find it, and tag a version: `git tag v0.1.0 && git push --tags`.

Files in an `assets/` folder here go into every app that uses this, used or not: say here how much they are.
