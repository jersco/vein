# The art

Every picture on the map is a small function in `realm_art.film`, a film for
[bloodshot](https://github.com/anomalyco/bloodshot) (MIT), rendered at the game's angle. `make.py` renders them,
cuts each out with its shadow, and writes `../assets/sheet.png` and `../sheet.blood`, the table of where each is.

The film is not named `.blood`, as `vein` would take it for part of the app. bloodshot builds with a newer Blood than
Vein does, which its own script fetches into its folder:

    git clone https://github.com/anomalyco/bloodshot && cp realm_art.film bloodshot/src/examples/flagship/realm_art.blood
    (cd bloodshot && ./scripts/bloodshot setup && ./scripts/bloodshot build realm_art)
    python3 make.py bloodshot/target/realm_art work ../assets/sheet.png ../sheet.blood

`make.py` needs numpy and Pillow. The render takes seconds.

- **Cut out:** bloodshot's matte says how much of each pixel is the thing; its shadow is how much darker the ground is
  than bare ground. Both go into the alpha.
- **Player colours:** roof ridges, banners and coats are painted as their own matte group and saved again as a pale
  layer, `name.own`, which the game tints.
- **Night:** the light is a tint the game multiplies in. Only windows are rendered twice, and drawn over, lit. The
  warm pool under them and the drifting mist are soft blobs `make.py` draws itself.
- **Ground:** each tile is cut to its own shape, past its edges, and is whole at the seam with the tiles drawn before
  it: two soft edges there would show as a thin line.
- **Edges:** where one ground meets another, pieces of the higher one reach into the lower (sand into water, then
  stony ground, wood's floor and grass, each into those before it). They are not rendered: `make.py` cuts them out of
  the ground pictures along a wavy edge. The foam along a shore, the mist at the edge of what is known and the veil on
  what is barely seen are drawn there too.
- **People:** each pose from eight sides (four for tools), and again for the hair alone, which the game tints. The table
  lists them in one order, so that the game finds a run of them by counting.
- **War:** soldiers hold their spear or bow in the pose; a rider's and a charging horse, carts, the wall's sides,
  corners and gates, the fallen, arrows and dust are pieces like any other.

The pieces of the placing board (`../assets/board.png`) are drawn by `board.py`, apart from the film:
`python3 board.py ../assets/board.png` (Pillow).
