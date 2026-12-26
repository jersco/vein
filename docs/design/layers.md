# Layers: apps, graphics, games

Decided by the owner on 26 December 2026: Vein is for cross-platform apps and what a device can do. Graphics for games,
physics and a game engine are packages of their own, which an app can use inside Vein. Vein never needs them.

```
  a game                                  an app
     |       |        \                         |
     |     life        osmosis                 |
     |   (the engine: sprites, surfaces,       |
     |    camera, light, walkers)              |
     |       |        (physics: what falls, breaks, flies; no graphics, no Vein)
     |       |                                 |
     +----- Vein: components, behaviour, plugins, tool, tests
              |
            Vein's painter, with ONE door for others: a box that a package paints on the graphics chip itself
```

## The rules

1. An arrow goes down only. Nothing in `BloodApp/pkg`, `cli` or `templates` names `life`, a sprite, a world or a game;
   a check in `scripts/check` holds that. The Gallery shows Vein; `life` has a gallery of its own.
2. `life` is to Vein what a stranger's package is: added with `vein add`, using only what is public. What it lacks, any
   stranger lacks, so Vein gets it as a general part or not at all.
3. The door is small and says nothing about games: buffers, textures, shaders, a few draws in a box of the page, clipped,
   ordered, faded and pressed like any other box, kept between frames, given back when the screen lost it. An app may use
   it alone, for a shader behind a header or a chart with a million points.
4. A shader is written once. What each platform wants is made from it when the package is built.
5. What an app without a game would also want stays in Vein: `zoom_by_fingers`, `follow`, `held`, pictures, charts.

6. `osmosis` knows neither `life` nor Vein: bodies go in, places and turns come out. `life` can show what it moves, a game
   puts the two together. It is our own and depends on nothing;
   [bbox3d](https://github.com/Joseluk/bbox3d) (MIT) is what it learns from and measures itself against.
7. Physics shows, rules decide. Who wins a fight or whether a wall holds comes from the game's rules with whole numbers;
   osmosis makes it fall. A phone that shows less of it plays the same game.
8. Both grow by what the game needs, as it is made: an abstraction goes in when the game has used it, not before.

The names are the owner's, and that each is a repository of its own: github.com/jersco/life and github.com/jersco/osmosis
(26 December 2026).

## What moves

| Today | Goes to |
|---|---|
| `View.sprites`, `Sheet`, `Cut`, `Sprite`, `Walk`, `Bend`, `World` (in Vein since 0.3) | `life`; a line under "To change" |
| `View.mesh` (branch t3/mesh, never released) | `life`, without having been in Vein |
| their shaders in the Mac, Android and web painters | `life`; the painters keep only the door |
| the diamond in `ui.Bounds` | `life`, unless a map app wants it |
| gallery/sprites.blood, gallery/relief.blood | the gallery of `life` |
