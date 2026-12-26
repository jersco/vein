# The art

Every picture on the map is modelled, textured and lit by the code in this folder, and drawn by
[bloodshot](https://github.com/anomalyco/bloodshot) (MIT), a path tracer, at the game's angle. Nothing is taken from
another game or from any pack of models or textures: the textures are painted by `textures.py` from noise.

    sh make.sh /tmp/realm-art          # writes ../assets/sheet.webp and ../sheet.blood
    sh make.sh /tmp/realm-art stills   # a sample town, to judge a look by

`realm_art.film` is the renderer and knows nothing of the game: it reads a job (textures, meshes, materials and
where they stand) and draws it. It is not named `.blood`, as `vein` would take it for part of the app. So a changed
picture compiles nothing.

- **What is drawn:** `roster.py` lists every picture and the room it needs. The models: `homes.py` (houses, hall,
  tower, temple), `works.py` (the workshops and fields), `walls.py`, `sites.py` (building sites, rubble, fire),
  `nature.py`, `mountain.py`, `people.py` (people and beasts, posed by their joints), with `parts.py`, `props.py` and
  `mesh.py` under them.
- **The castle** (models only, not in the sheet yet): `castle.py` is the town's hall in three steps, timber hall, stone
  hall and keep, in limestone, red sandstone or basalt. `interior.py` is the rooms inside, cut open for the lens: floor,
  the two far walls, furniture and `places` where people stand, sit or lie. A room is lit by its own hearth and candles,
  which a shot carries as lamps (`job.Shot.lamp`).
- **The look:** `mats.py` holds every material, the two looks and the sun. `ground.py` paints the land.
- **Cut and packed:** `pack.py` has the renderer's matte say how much of each pixel is the thing, takes its shadow as
  how much darker the ground is than bare ground, saves the parts in a player's colour again as a pale layer the game
  tints, lays the flat pieces (`flat.py`) and packs all into one sheet; `table.py` writes where each is.
- **Ages:** every building is drawn three times: wood and thatch, stone and tile, pale stone and slate.
- **The sheet's limit:** 4096 pixels a side, as phones and the web take; `pack.py` stops if it is over. What the rules
  do not have yet (`roster.LATER`) is modelled but left out.
- **The sheet's weight:** it is a WebP of quality 92 (under half the PNG's size, alpha exact), which the Mac, iOS,
  Android and browsers all decode to the full four bytes a pixel in memory. Not done: textures that the graphics chip
  keeps compressed (ASTC on phones) would cut memory by four or more, but need a second file and a fallback.
- **Shadows:** what walks or is low has its shadow in its own picture. Buildings, trees, mountains and walls have it as a
  picture of its own, which the map orders `SHADOW_DROP` down the world as a flat sprite and lifts back by as much
  (`Sprite.lift`): it then comes after the ground of the rows it falls on and under all that stands. Sprites are not
  scaled, so shadows do not lengthen toward evening.
- **Ground** pieces are cut from one painting: the map takes the piece by where the tile is (`tx % 8`, `ty % 8` for
  grass, `% 4` for the rest), and they join without a seam.
- **Mountains:** `peak_cut(n)` for a square of rock 2 (0, 1), 3 (2, 3) or 4 (4, 5) tiles a side, `foothill_cut(n)` for
  a single tile; each with `_snow_cut` to lie over it in winter and `_shadow_cut`. The scree at their feet thins out into the
  ground, so that a piece has no rim; pieces overlap into ranges.
- **Feet:** a building has a little earth and stone against its walls, and paving is ragged at its edge, so that
  neither sits on the ground like a block.
- **The continuous ground's textures:** `python3 surface.py` paints nine textures in a square of three by three into
  `../assets/ground.webp`, each a square that repeats
  over 7 by 7 tiles, lit from its left. Alpha is not clearness: it says which parts show first where a layer fades in.
- **A building's foot** is the middle of its footprint; `<name>_cells()` in the table says how many tiles it covers.
