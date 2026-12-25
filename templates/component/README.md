# My Component

A component for [Vein](https://github.com/jersco/vein) apps: a count beside some words, to press.

## Use it

```sh
vein add github.com/YOU/vein-mycomponent
```

```blood
// Add to your app's Msg: Open

// In App.update:
.Open => {}

// In App.screen, inside a section:
mycomponent.badge(mut v, e, "unread", "Unread", 3, .Open)
```

## Work on it

```sh
vein dev      # runs example/, and changes it as you save
vein test
vein check
```

## Publish it

Fill in LICENSE, push this folder to `github.com/YOU/vein-mycomponent`, give the repository the topic `vein-plugin` so
that people find it, and tag a version: `git tag v0.1.0 && git push --tags`.
