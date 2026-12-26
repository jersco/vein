"""The ground, painted: grass, dry grass, trodden dirt, mud, sand and water laid softly into one another. A painting is
periodic over `period` tiles, so that pieces of it meet without a seam wherever they are cut."""
import numpy as np
from PIL import Image, ImageDraw

import noise

GRASS = [(92, 108, 42), (116, 126, 46), (140, 140, 54)]
DRY = (160, 144, 82)
LITTER = (86, 80, 46)
DIRT = (146, 114, 76)
TRODDEN = (172, 142, 98)
MUD = (102, 80, 56)
SAND = (172, 148, 102)
WET = (146, 124, 90)
SHALLOW = (104, 140, 124)
DEEP = (46, 80, 94)
FOAM = (216, 222, 210)


class Canvas:
    """Pixels over the world from `x0`, `z0`, `wide` by `deep` tiles, `px` pixels to a tile. Rows go toward +z."""

    def __init__(self, x0, z0, wide, deep, px, period=16.0, seed=1):
        self.x0, self.z0, self.wide, self.deep, self.px = x0, z0, wide, deep, px
        self.w, self.h = int(round(wide * px)), int(round(deep * px))
        self.period, self.seed = float(period), seed
        self.x = (x0 + (np.arange(self.w, dtype=np.float32) + 0.5) / px).astype(np.float32)
        self.z = (z0 + (np.arange(self.h, dtype=np.float32) + 0.5) / px).astype(np.float32)
        self.gx, self.gz = np.meshgrid(self.x, self.z)

    def noise(self, per_tile, seed, octaves=4, gain=0.55):
        """fbm with about `per_tile` blobs to a tile."""
        freq = max(1, int(round(per_tile * self.period)))
        return noise.fbm(self.gx / self.period, self.gz / self.period, freq, self.seed * 1000 + seed, octaves, gain)

    def window(self, lo_x, lo_z, hi_x, hi_z):
        i0, i1 = np.searchsorted(self.x, [lo_x, hi_x])
        j0, j1 = np.searchsorted(self.z, [lo_z, hi_z])
        return slice(int(j0), int(j1)), slice(int(i0), int(i1))

    def near_line(self, points, reach):
        """Distance in tiles to a line through `points`, `reach` where farther."""
        d = np.full((self.h, self.w), reach, np.float32)
        for (ax, az), (bx, bz) in zip(points, points[1:]):
            s = self.window(min(ax, bx) - reach, min(az, bz) - reach, max(ax, bx) + reach, max(az, bz) + reach)
            px, pz = self.gx[s] - ax, self.gz[s] - az
            ex, ez = bx - ax, bz - az
            t = np.clip((px * ex + pz * ez) / max(ex * ex + ez * ez, 1e-6), 0, 1)
            d[s] = np.minimum(d[s], np.hypot(px - ex * t, pz - ez * t))
        return d

    def near_box(self, boxes, reach):
        """Distance in tiles to any of the boxes (cx, cz, wide, deep), `reach` where farther."""
        d = np.full((self.h, self.w), reach, np.float32)
        for cx, cz, wx, wz in boxes:
            s = self.window(cx - wx / 2 - reach, cz - wz / 2 - reach, cx + wx / 2 + reach, cz + wz / 2 + reach)
            qx = np.maximum(np.abs(self.gx[s] - cx) - wx / 2, 0)
            qz = np.maximum(np.abs(self.gz[s] - cz) - wz / 2, 0)
            d[s] = np.minimum(d[s], np.hypot(qx, qz))
        return d

    def pixel(self, x, z):
        return (x - self.x0) * self.px, (z - self.z0) * self.px


def _blend(base, colour, mask):
    base += (np.array(colour, np.float32) / 255 - base) * mask[..., None]


def _strokes(c, img, mask, count, length, colours, seed, upright=True):
    """Little brush strokes scattered where `mask` says: blades of grass, chips, pebbles."""
    g = np.random.default_rng([seed, c.w, c.h])
    xs = g.integers(0, c.w, count)
    ys = g.integers(0, c.h, count)
    keep = g.random(count) < mask[ys, xs]
    draw = ImageDraw.Draw(img, 'RGBA')
    for x, y in zip(xs[keep].tolist(), ys[keep].tolist()):
        col = colours[int(g.integers(len(colours)))]
        lean = g.uniform(-0.6, 0.6)
        n = length * g.uniform(0.6, 1.4) * c.px / 72
        if upright:
            draw.line([(x, y), (x + lean * n, y - n)], fill=col, width=max(1, int(c.px / 50)))
        else:
            draw.ellipse([x - n, y - n * 0.6, x + n, y + n * 0.6], fill=col)


def paint(c, paths=(), aprons=(), mud=(), litter=(), water=None):
    """`paths` are (points, half width), `aprons` and `mud` boxes, `litter` discs (x, z, r) under trees, `water` an
    array of the distance in tiles into the water (less than 0 on land). Gives the picture and its height 0..1."""
    big, mid, small, fine = c.noise(0.22, 1), c.noise(0.7, 2), c.noise(2.4, 3), c.noise(8, 4, 3)
    out = noise.mix(noise.colour(GRASS[0], big.shape), np.array(GRASS[1], np.float32) / 255, noise.ramp(big, 0.36, 0.56))
    out = noise.mix(out, np.array(GRASS[2], np.float32) / 255, noise.ramp(mid, 0.5, 0.68))
    dry = noise.ramp(c.noise(0.35, 5) * 0.75 + small * 0.25, 0.54, 0.7)
    _blend(out, DRY, dry * 0.85)
    out *= (1 + (small - 0.5) * 0.22 + (fine - 0.5) * 0.26)[..., None]
    height = 0.5 + (fine - 0.5) * 0.5

    ragged = (small - 0.5) * 0.45 + (fine - 0.5) * 0.18 + (mid - 0.5) * 0.35
    shade = np.zeros_like(big)
    for x, z, r in litter:
        s = c.window(x - r - 0.5, z - r - 0.5, x + r + 0.5, z + r + 0.5)
        d = np.hypot(c.gx[s] - x, c.gz[s] - z) + ragged[s] * 0.7
        shade[s] = np.maximum(shade[s], 1 - noise.ramp(d, r * 0.45, r))
    _blend(out, LITTER, shade * 0.82)

    trod = np.zeros_like(big)
    worn = np.zeros_like(big)
    for points, half in paths:
        d = c.near_line(points, half + 1.0) + ragged * 0.7
        trod = np.maximum(trod, 1 - noise.ramp(d, half * 0.55, half + 0.3))
        worn = np.maximum(worn, 1 - noise.ramp(d, 0.0, half * 0.75))
    if aprons:
        d = c.near_box(aprons, 1.6) + ragged * 1.5
        trod = np.maximum(trod, (1 - noise.ramp(d, 0.1, 0.85)) * 0.94)
    dirt = noise.mix(noise.colour(DIRT, big.shape), np.array(TRODDEN, np.float32) / 255,
                     np.clip(worn * noise.ramp(mid, 0.3, 0.7) + noise.ramp(small, 0.55, 0.75) * 0.4, 0, 1))
    dirt *= (1 + (fine - 0.5) * 0.3 + (small - 0.5) * 0.14)[..., None]
    out += (dirt - out) * trod[..., None]
    height = height * (1 - trod * 0.6) + 0.3 * trod
    wet = np.zeros_like(big)
    if mud:
        d = c.near_box(mud, 1.2) + ragged * 1.4
        wet = (1 - noise.ramp(d, 0.0, 0.6)) * noise.ramp(mid + small * 0.3, 0.45, 0.75)
        _blend(out, MUD, wet * 0.85)

    img = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))
    area = c.wide * c.deep
    grassy = np.clip(1 - trod * 1.3 - shade * 0.6, 0, 1)
    _strokes(c, img, grassy, int(area * 190), 7.0,
             [(150, 162, 70, 150), (64, 84, 34, 150), (116, 136, 54, 170), (178, 168, 92, 110)], c.seed + 1)
    _strokes(c, img, grassy * noise.ramp(c.noise(0.5, 6), 0.6, 0.75), int(area * 40), 1.6,
             [(236, 232, 214, 230), (232, 196, 70, 230), (190, 110, 90, 210)], c.seed + 2, upright=False)
    _strokes(c, img, trod, int(area * 70), 2.2,
             [(196, 176, 138, 200), (108, 86, 60, 200), (150, 134, 108, 220)], c.seed + 3, upright=False)
    _strokes(c, img, shade, int(area * 80), 3.0, [(128, 98, 52, 180), (60, 62, 30, 180)], c.seed + 4, upright=False)
    out = np.asarray(img, np.float32) / 255

    if water is not None:
        sd = water + (mid - 0.5) * 0.55 + (small - 0.5) * 0.18
        beach = noise.ramp(sd, -1.05, -0.55)
        sand = noise.mix(noise.colour(SAND, big.shape), np.array(WET, np.float32) / 255, noise.ramp(sd, -0.3, -0.04))
        sand *= (1 + (fine - 0.5) * 0.22)[..., None]
        out += (sand - out) * beach[..., None]
        sea = noise.mix(noise.colour(SHALLOW, big.shape), np.array(DEEP, np.float32) / 255, noise.ramp(sd, 0.25, 2.4))
        ripple = noise.value(c.gx / c.period + small * 0.02, c.gz / c.period * 1.0, int(c.period * 1.1), int(c.period * 4),
                             c.seed + 40)
        sea *= (1 + (ripple - 0.5) * 0.18 + (mid - 0.5) * 0.12)[..., None]
        glint = noise.ramp(ripple * 0.7 + fine * 0.3, 0.72, 0.82) * noise.ramp(sd, 0.1, 0.8)
        _blend(sea, (150, 184, 188), glint * 0.35)
        # the sand shows through where it is shallow
        _blend(sea, WET, (1 - noise.ramp(sd, 0.0, 0.7)) * 0.7)
        sunk = noise.ramp(sd, -0.03, 0.04)
        out += (sea - out) * sunk[..., None]
        foam = np.exp(-((sd - 0.02) / 0.07) ** 2) * (0.55 + 0.45 * noise.ramp(small, 0.35, 0.65))
        foam += np.exp(-((sd - 0.34) / 0.05) ** 2) * noise.ramp(c.noise(1.6, 8), 0.52, 0.68) * 0.6
        _blend(out, FOAM, np.clip(foam, 0, 1))
        height = height * (1 - sunk) + 0.5 * sunk
    return np.clip(out, 0, 1), np.clip(height, 0, 1)
