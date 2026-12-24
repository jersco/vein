# My Plugin

A plugin for [Vein](https://github.com/jersco/vein) apps. Say here what it does.

## Use it

```sh
vein add github.com/YOU/vein-myplugin
```

```blood
// In update:
.Greet => { let _ = native.send(mut cmds, myplugin.Call.Greet { name: "you" }) }

// In App.heard:
if myplugin.heard(mut r) is .Some(e) { return .Some(.Heard(e)) }

// In a screen:
native.show(mut v, "button", myplugin.View.Button { label: "Hello" }, .Fill, .Fixed(48.0), 10.0) { e => .Some(.Heard(e)) }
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
