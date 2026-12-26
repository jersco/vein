"""The pieces that lie flat or float, painted without the renderer: ground tiles and how one reaches into the next,
yards and paths, mist, the light round a window, arrows and dust.

A picture here is (rgb, alpha) with the point that stands on the map at (ax, ay); tiles are `TILE` pixels wide."""
import numpy as np

import ground
import noise

# The sheet must stay within 4096 pixels a side: phones and the web shrink a larger picture.
TILE = 116
HW, HH = TILE // 2, TILE // 4
FRAME = 384
AX, AY = 192, 192
# Painted pixels to a tile before they are laid on the diamond.
FINE = 128
# What the app paints behind the map: the pieces that fade into it are the same colour.
MIST = (105, 120, 140)


def diamond():
    """Where the pixels of a frame lie on the tile at its anchor: `u` toward +tx and `v` toward +ty, -0.5 to 0.5."""
    y, x = np.mgrid[0:FRAME, 0:FRAME].astype(np.float32)
    dx, dy = (x + 0.5 - AX) / HW, (y + 0.5 - AY) / HH
    return (dx + dy) / 2, (dy - dx) / 2


def over(d):
    """1 where `d` is positive, softened over a pixel."""
    return np.clip(d / 0.015 + 0.5, 0, 1)


def ground_mask(u, v, back=0.52):
    """A tile's own shape, past its edges on every side. The tiles toward +tx and +ty are drawn after it and cover
    what reaches under them; on the other two sides it is whole at the seam."""
    return over(0.533 - u) * over(0.533 - v) * over(u + back) * over(v + back)


def ways(u, v):
    """For each of the eight neighbours, how far each pixel is from it (the four sides +tx, +ty, -tx, -ty, then the
    corners between), with the reach of its wave."""
    wave = lambda t: 0.24 - 0.06 * np.cos(2 * np.pi * t + np.pi) + 0.035 * np.sin(6 * np.pi * t)
    out = [(0.5 - u, wave(v)), (0.5 - v, wave(u)), (u + 0.5, wave(-v)), (v + 0.5, wave(-u))]
    for cu, cv in ((0.5, 0.5), (-0.5, 0.5), (-0.5, -0.5), (0.5, -0.5)):
        out.append((np.hypot(u - cu, v - cv), np.float32(0.19)))
    return out


def sample(img, x, z, x0, z0, px):
    """Bilinear look into a painting that begins at x0, z0 with `px` pixels to a tile."""
    fx = np.clip((x - x0) * px - 0.5, 0, img.shape[1] - 1.001)
    fz = np.clip((z - z0) * px - 0.5, 0, img.shape[0] - 1.001)
    ix, iz = fx.astype(np.int64), fz.astype(np.int64)
    tx, tz = (fx - ix)[..., None], (fz - iz)[..., None]
    a = img[iz, ix] * (1 - tx) + img[iz, ix + 1] * tx
    b = img[iz + 1, ix] * (1 - tx) + img[iz + 1, ix + 1] * tx
    return a * (1 - tz) + b * tz


def paintings():
    """One painting to each kind of ground, (picture, x0, z0): periodic over its `period` tiles."""
    out = {}
    for kind, period, seed in (('grass', 8, 3), ('sand', 4, 5), ('wood', 4, 7), ('hills', 4, 9), ('water', 4, 11)):
        c = ground.Canvas(-1, -1, period + 2, period + 2, FINE, period=period, seed=seed)
        g = np.random.default_rng(seed)
        litter, paths, water, mud = [], [], None, []
        if kind == 'wood':
            litter = [(x + dx * period, z + dz * period, 0.9) for x, z in g.uniform(0, period, (period * period, 2))
                      for dx in (-1, 0, 1) for dz in (-1, 0, 1)]
        if kind == 'water':
            water = np.full((c.h, c.w), 3.0, np.float32)
        if kind == 'sand':
            water = np.full((c.h, c.w), -0.62, np.float32)
        if kind == 'hills':
            paths = [([(x + dx * period, z + dz * period), (x + dx * period + a, z + dz * period + b)], 0.16)
                     for (x, z), (a, b) in zip(g.uniform(0, period, (14, 2)), g.uniform(-0.7, 0.7, (14, 2)))
                     for dx in (-1, 0, 1) for dz in (-1, 0, 1)]
        rgb, _ = ground.paint(c, paths, (), mud, litter, water)
        out[kind] = (rgb.astype(np.float32), period)
    return out


def tiles(made):
    """name -> (rgb, alpha) of every ground picture, in the colours of the painting (the light is laid on after)."""
    u, v = diamond()
    mask = ground_mask(u, v)
    out = {}
    for kind, (img, period) in made.items():
        for n in range(period * period):
            i, j = n % period, n // period
            rgb = sample(img, i + 0.5 + u, j + 0.5 + v, -1, -1, FINE)
            out['%s.%d' % (kind, n)] = (rgb, mask)
    return out


def banks(made):
    """A tile's ground reaching into the next: sand into water, the stony, the wooded and the grassy into what is below."""
    u, v = diamond()
    out = {}
    for kind, land in (('shore', 'sand'), ('meadow', 'grass'), ('litter', 'wood'), ('scree', 'hills')):
        img, _ = made[land]
        rgb = sample(img, 2.5 + u, 2.5 + v, -1, -1, FINE)
        ragged = noise.fbm(u * 0.5 + 0.5, v * 0.5 + 0.5, 11, 40 + len(kind), 3) - 0.5
        for i, (far, wide) in enumerate(ways(u, v)):
            soft = np.clip((wide + ragged * 0.22 - far) / 0.09 + 0.5, 0, 1)
            out['%s.%d' % (kind, i)] = (rgb, soft * ground_mask(u, v, 0.54))
    return out


def _flat(colour):
    return np.ones((FRAME, FRAME, 3), np.float32) * (np.array(colour, np.float32) / 255)


def foam():
    """What water has along a shore: it pales into the shallows, with a white line where it meets the sand."""
    u, v = diamond()
    ragged = noise.fbm(u * 0.5 + 0.5, v * 0.5 + 0.5, 13, 61, 3) - 0.5
    out = {}
    for i, (far, wide) in enumerate(ways(u, v)):
        far = far + ragged * 0.12
        line = over(wide + 0.05 - far) * 0.85 * np.clip(0.75 + ragged * 2, 0, 1)
        shallow = np.clip(1 - (far - wide) / 0.75, 0, 1) ** 2 * 0.72
        a = line + shallow * (1 - line)
        c = (_flat((214, 222, 210)) * (line / np.maximum(a, 1e-4))[..., None]
             + _flat((108, 146, 130)) * (shallow * (1 - line) / np.maximum(a, 1e-4))[..., None])
        out['foam.%d' % i] = (c, a * ground_mask(u, v))
    return out


def fog():
    """Where what is known ends: mist reaching in from the unknown neighbour, and a veil for the tiles barely seen."""
    u, v = diamond()
    out = {}
    for i, (far, _) in enumerate(ways(u, v)):
        t = np.clip(1 - far / 0.62, 0, 1)
        out['fog.%d' % i] = (_flat(MIST), t * t * (3 - 2 * t) * ground_mask(u, v, 0.54))
    out['veil'] = (_flat(MIST), ground_mask(u, v) * 0.34)
    return out


def yards():
    """The trodden earth round a building of 1 to 4 tiles a side, and a road to each set of neighbours (bit 1 toward
    +tx, 2 +ty, 4 -tx, 8 -ty)."""
    out = {}
    for cells in (1, 2, 3, 4):
        half = cells / 2 + 0.6
        c = ground.Canvas(-half, -half, half * 2, half * 2, FINE, period=8, seed=21 + cells)
        rgb, _ = ground.paint(c, aprons=[(0, 0, cells - 0.9, cells - 0.9)])
        d = c.near_box([(0, 0, cells - 0.9, cells - 0.9)], 1.6) + (c.noise(2.4, 3) - 0.5) * 1.1 + (c.noise(8, 4) - 0.5) * 0.5
        out['yard.%d' % cells] = (rgb, (1 - noise.ramp(d, 0.1, 0.75)) * 0.95, half)
    ends = ((0.5, 0), (0, 0.5), (-0.5, 0), (0, -0.5))
    for mask in range(16):
        c = ground.Canvas(-1, -1, 2, 2, FINE, period=8, seed=31)
        lines = [([(0, 0), (ex * 1.15, ez * 1.15)], 0.17) for k, (ex, ez) in enumerate(ends) if mask >> k & 1]
        lines = lines or [([(0, 0), (0.001, 0)], 0.17)]
        rgb, _ = ground.paint(c, lines)
        d = np.full((c.h, c.w), 2.0, np.float32)
        for points, _ in lines:
            d = np.minimum(d, c.near_line(points, 1.0))
        d = d + (c.noise(3, 9) - 0.5) * 0.24 + (c.noise(9, 10) - 0.5) * 0.12
        keep = np.clip((0.56 - np.maximum(np.abs(c.gx), np.abs(c.gz))) / 0.05, 0, 1)
        out['path.%d' % mask] = (rgb, (1 - noise.ramp(d, 0.09, 0.27)) * 0.92 * keep, 1.0)
    return out


def laid(name, rgb, alpha, half):
    """A square painting of the ground round a point, laid flat as the map sees it: (rgb, alpha, ax, ay)."""
    wide = int(half * 2 * TILE) + 4
    high = wide // 2 + 4
    y, x = np.mgrid[0:high, 0:wide].astype(np.float32)
    ax, ay = wide // 2, high // 2
    dx, dy = (x + 0.5 - ax) / HW, (y + 0.5 - ay) / HH
    u, v = (dx + dy) / 2, (dy - dx) / 2
    inside = ((np.abs(u) < half) & (np.abs(v) < half)).astype(np.float32)
    a = sample(alpha[..., None], u, v, -half, -half, FINE)[..., 0] * inside
    return name, sample(rgb, u, v, -half, -half, FINE), a, ax, ay


def air():
    """The warm light round a lit window, drifting mist, dust, smoke and arrows: soft, and drawn by hand."""
    y, x = np.mgrid[0:FRAME, 0:FRAME].astype(np.float32)
    k = TILE / 128
    dx, dy = (x - AX) / k, (y - AY) * 2 / k
    r = np.hypot(dx, dy) / 120
    out = {'pool': (_flat((255, 179, 92)), np.clip(1 - r * r, 0, 1) ** 2 * 0.8)}
    grain = np.random.default_rng(7)
    for i in range(2):
        soft = np.zeros_like(r)
        for _ in range(9):
            cx, cy = grain.uniform(-90, 90), grain.uniform(-50, 50)
            soft += np.exp(-(((dx - cx) / 52) ** 2 + ((dy - cy) / 52) ** 2))
        a = np.clip(soft * 0.55, 0, 0.92) * np.clip((1 - np.hypot(dx / 180, dy / 130)) * 2.5, 0, 1)
        out['mist.%d' % i] = (_flat((143, 161, 186)), a)
    puff = np.zeros_like(r)
    for _ in range(14):
        cx, cy = grain.uniform(-44, 44), grain.uniform(-18, 18)
        puff += np.exp(-(((dx - cx) / 24) ** 2 + ((dy - cy * 2) / 30) ** 2))
    out['dust'] = (_flat((196, 176, 142)), np.clip(puff * 0.35, 0, 0.75) * np.clip((1 - np.hypot(dx / 90, dy / 90)) * 2.5, 0, 1))
    lumps = noise.fbm(x / FRAME, y / FRAME, 14, 91, 4)
    for i in range(4):
        # smoke as it rises: a small dark ball that swells, pales and thins
        t = i / 3
        rad = (13 + 30 * t) * k
        px, py = x - AX, y - AY
        d = np.hypot(px, py) / rad + (noise.fbm(x / FRAME + i * 0.13, y / FRAME, 18, 92 + i, 3) - 0.5) * 1.1
        a = np.clip((1.05 - d) * 2.2, 0, 1) * (0.78 - 0.5 * t)
        shade = np.clip(0.5 - (px - py) / (rad * 3), 0, 1)
        grey = 0.24 + 0.34 * t + 0.2 * (1 - shade) + (lumps - 0.5) * 0.3
        out['smoke.%d' % i] = (np.dstack([grey * 1.02, grey, grey * 0.96]).astype(np.float32), a)
    for i in range(4):
        # An arrow in flight: down-right, down-left, up-left, up-right.
        ux, uy = ((0.894, 0.447), (-0.894, 0.447), (-0.894, -0.447), (0.894, -0.447))[i]
        fx, fy = (x - AX) / k, (y - AY) / k
        along, off = fx * ux + fy * uy, np.abs(fy * ux - fx * uy)
        shaft = np.clip(1.6 - off, 0, 1) * np.clip(20 - np.abs(along), 0, 1)
        head = np.clip(4.5 - off - (along - 14) * 0.5, 0, 1) * ((along > 14) & (along < 23))
        fletch = np.clip(4 - off, 0, 1) * ((along < -13) & (along > -20))
        a = np.maximum(np.maximum(shaft, head), fletch)
        rgb = _flat((86, 62, 40))
        rgb[fletch > 0.3] = np.array((222, 214, 190), np.float32) / 255
        rgb[head > 0.3] = np.array((160, 166, 176), np.float32) / 255
        out['arrow.%d' % i] = (rgb, a)
    return out
