"""The textures of the continuous ground: each a square seen straight from above that repeats over 7 by 7 tiles.

    python3 surface.py [ASSETS]        writes ground.webp, all of them in a square of three by three, into ../assets

Light comes from the left edge. Alpha is not how clear a pixel is: it is which parts of a layer show first where it
fades in, tufts and pebbles before the soil between them, spread evenly from 0 to 255. So a picture must be loaded
without its colour being multiplied by alpha."""
import os
import sys

import numpy as np
from PIL import Image

import ground
import noise

SIZE = 512
X, Y = noise.grid(SIZE)


def rgb(c):
    return np.array(c, np.float32) / 255


def flat(c):
    return noise.colour(c, X.shape)


def fbm(freq, seed, octaves=4, gain=0.55):
    return noise.fbm(X, Y, freq, seed, octaves, gain)


def tones(colours, seed, freq=7):
    """A ground of these colours, drifting from one to the next in patches too small to be told apart again."""
    mean = np.mean([rgb(c) for c in colours], axis=0)
    out = flat(colours[0])
    for i, c in enumerate(colours[1:]):
        out = noise.mix(out, rgb(c), noise.ramp(fbm(freq + i * 2, seed + i), 0.42, 0.64))
    return mean + (out - mean) * 0.65


def strokes(img, height, seed, count, length, colours, lift, lean=(-0.5, 0.5), rise=1.0, wide=1, under=0.84):
    """Short strokes strewn about, wrapping at the edges: blades, twigs. Each casts a darker line to its right, away
    from the light (`under` of what lay there), and lifts the height where it lies."""
    g = np.random.default_rng(seed)
    x, y = g.random(count) * SIZE, g.random(count) * SIZE
    n = length * g.uniform(0.6, 1.4, count)
    a = g.uniform(lean[0], lean[1], count)
    pick = g.integers(0, len(colours), count)
    steps = int(length * 1.5) + 2
    for t in np.linspace(0, 1, steps):
        for dx in range(wide):
            px = np.round(x + np.sin(a) * n * t + dx).astype(np.int64) % SIZE
            py = np.round(y - np.cos(a) * n * t * rise).astype(np.int64) % SIZE
            img[py, (px + 2) % SIZE] *= under
            tip = 0.82 + 0.3 * t
            img[py, px] = np.array([rgb(c) for c in colours], np.float32)[pick] * tip
            height[py, px] = np.maximum(height[py, px], lift * (0.5 + 0.5 * t))


def stones(img, height, seed, count, size, colours, lift=1.0, flatten=0.75, crowd=None):
    """Pebbles, chips, dead leaves: each a small dome, lit on its left, with its shadow to the right."""
    g = np.random.default_rng(seed)
    x, y = g.integers(0, SIZE, count), g.integers(0, SIZE, count)
    if crowd is not None:
        keep = g.random(count) < crowd[y, x]
        x, y = x[keep], y[keep]
    r = size * g.uniform(0.55, 1.5, len(x)) ** 1.6
    cols = np.array([rgb(c) for c in colours], np.float32)[g.integers(0, len(colours), len(x))]
    for i in range(len(x)):
        m = int(r[i] * 2) + 2
        v, u = np.mgrid[-m:m + 1, -m:m + 1].astype(np.float32)
        iy, ix = (v.astype(np.int64) + y[i]) % SIZE, (u.astype(np.int64) + x[i]) % SIZE
        q = np.hypot(u / r[i], v / (r[i] * flatten))
        shadow = np.clip(1.4 - np.hypot((u - r[i] * 0.7) / r[i], (v - r[i] * 0.2) / (r[i] * flatten)), 0, 1)
        img[iy, ix] *= (1 - 0.34 * shadow * (q > 1))[..., None]
        on = np.clip((1.12 - q) * r[i] * 0.8, 0, 1)
        dome = np.sqrt(np.clip(1 - q * q, 0, 1))
        lit = 0.86 + 0.3 * np.clip(-u / r[i] * 0.8 + dome * 0.4, -0.7, 1)
        img[iy, ix] += (cols[i] * lit[..., None] - img[iy, ix]) * on[..., None]
        height[iy, ix] = np.maximum(height[iy, ix], on * lift * (0.6 + 0.4 * dome))


def relief(img, height, strength):
    """Lights the rises from the left: warm where they face the sun, cool where they turn from it."""
    n = noise.normals(height, strength) * 2 - 1
    d = (-n[..., 0] + n[..., 2]) / np.sqrt(2) - 1 / np.sqrt(2)
    sun, shade = np.clip(d, 0, 1)[..., None], np.clip(-d, 0, 1)[..., None]
    return img * (1 + sun * np.array([0.75, 0.66, 0.42], np.float32) - shade * np.array([0.7, 0.62, 0.45], np.float32))


def first(height, seed):
    """Alpha: each pixel's place among all of them by height, so that the values are spread evenly."""
    g = np.random.default_rng(seed)
    order = np.argsort((height + g.random(height.shape) * 0.02).ravel(), kind='stable')
    place = np.empty(order.size, np.float32)
    place[order] = np.arange(order.size, dtype=np.float32)
    return (place / (order.size - 1)).reshape(height.shape)


def grain(img, amount, seed, freq=256):
    return img * (1 + (noise.value(X, Y, freq, freq, seed) - 0.5) * amount)[..., None]


def grass(colours=ground.GRASS, blades=((126, 134, 62), (96, 110, 48), (112, 124, 54), (138, 136, 76)), seed=11, keep=0.84):
    """Calm short turf: fine blades close to the ground's own colour, hardly any relief, so that people and houses
    stand out from it."""
    img = tones(colours, seed)
    img = grain(img, 0.14, seed + 1)
    height = fbm(24, seed + 2) * 0.35
    strokes(img, height, seed + 3, 9000, 4, blades, 0.75, under=0.95)
    strokes(img, height, seed + 4, 1500, 6, blades, 1.0, under=0.93)
    img = img * 0.5 + tones(colours, seed) * 0.5
    # the drifts of tone held back, or the same ones are seen again every seven tiles
    img = img * 0.62 + img.reshape(-1, 3).mean(0) * 0.38
    img = grain(img, 0.1, seed + 5)
    grey = img @ np.array([0.3, 0.6, 0.1], np.float32)
    img = grey[..., None] + (img - grey[..., None]) * keep
    return relief(img * np.array([0.97, 0.99, 1.03], np.float32), height, 0.12), height


def dry_grass():
    return grass([ground.DRY, (168, 152, 96), (148, 136, 86)],
                 ((172, 160, 104), (140, 126, 78), (158, 146, 94), (184, 170, 118)), 21, 1.0)


def wood():
    img = tones([ground.LITTER, (100, 84, 50), (68, 70, 38)], 31, 9)
    img = grain(img, 0.3, 32, 192)
    height = fbm(20, 33) * 0.4
    stones(img, height, 34, 2600, 3.2, [(136, 100, 50), (104, 78, 40), (150, 118, 58), (82, 70, 34), (96, 96, 44)],
           0.7, 0.55)
    strokes(img, height, 35, 420, 14, ((70, 52, 34), (110, 88, 60)), 0.85, (-1.6, 1.6))
    strokes(img, height, 36, 500, 8, ((92, 104, 46), (70, 84, 40)), 0.9)
    return relief(img, height, 0.6), height


def hills():
    img = tones([ground.DIRT, (128, 110, 76), (158, 130, 88)], 41, 8)
    img = grain(img, 0.28, 42)
    height = fbm(16, 43, 5) * 0.6
    patchy = 0.35 + 0.65 * noise.ramp(fbm(9, 44), 0.35, 0.7)
    stones(img, height, 45, 1700, 3.0, [(150, 140, 122), (124, 112, 96), (170, 158, 134), (110, 96, 76)], 1.0, 0.7,
           patchy)
    stones(img, height, 46, 110, 7.5, [(146, 136, 118), (128, 118, 102)], 1.0, 0.7)
    strokes(img, height, 47, 700, 7, ((128, 132, 60), (156, 144, 76)), 0.6)
    return relief(img, height, 0.7), height


def sand():
    img = tones([ground.SAND, (184, 160, 112), (162, 138, 94)], 51, 8)
    img = grain(img, 0.16, 52)
    warp = fbm(6, 53) * 2.2
    ripple = (np.sin((X * 17 + Y * 5 + warp) * 2 * np.pi) * 0.5 + 0.5) * noise.ramp(fbm(5, 54), 0.35, 0.65)
    height = ripple * 0.16 + fbm(32, 55) * 0.18
    stones(img, height, 56, 420, 1.8, [(150, 134, 108), (206, 190, 156), (130, 112, 86)], 0.8)
    return relief(img, height, 0.8), height


def rock():
    """Broken bedrock: slanting slabs and ledges, cracked, with a little moss in the cracks."""
    u = X + (fbm(5, 61, 5) - 0.5) * 0.22
    v = Y + (fbm(5, 62, 5) - 0.5) * 0.22
    f1, f2, which = noise.cells(u % 1, v % 1, 6, 11, 63)
    g1, g2, small = noise.cells((u + v) % 1, v % 1, 17, 21, 64)
    crack = 1 - noise.ramp(f2 - f1, 0.0, 0.1)
    fine = 1 - noise.ramp(g2 - g1, 0.0, 0.09)
    ridges = 1 - np.abs(fbm(11, 65, 5) - 0.5) * 4
    height = which * 0.34 + small * 0.1 + np.clip(ridges, 0, 1) * 0.22 + fbm(20, 66, 5, 0.65) * 0.42 - crack * 0.16 - fine * 0.05
    img = tones([(136, 126, 112), (154, 142, 122), (112, 108, 102)], 67, 6)
    img *= (0.92 + 0.16 * which)[..., None]
    img *= (1 - crack * 0.26 * noise.ramp(fbm(9, 69), 0.3, 0.6))[..., None]
    img = grain(img, 0.3, 70)
    moss = noise.ramp(fbm(12, 68), 0.56, 0.72) * (0.4 + 0.6 * crack)
    img = noise.mix(img, rgb((100, 108, 52)), moss * 0.75)
    return relief(img, height, 1.0), height


def snow():
    height = fbm(7, 71, 5, 0.5) * 0.55 + fbm(48, 72) * 0.1
    img = tones([(228, 232, 236), (236, 236, 232), (218, 226, 236)], 73, 8)
    img = relief(img, height, 0.55)
    g = np.random.default_rng(74)
    img[g.integers(0, SIZE, 900), g.integers(0, SIZE, 900)] = 1.0
    return img, height


def water():
    """Pale, near white: the game colours it."""
    warp = fbm(5, 81) * 1.6 + fbm(11, 82) * 0.5
    a = np.sin((X * 3 + Y * 13 + warp) * 2 * np.pi) * 0.5 + 0.5
    b = np.sin((X * -5 + Y * 9 + fbm(7, 83) * 1.8) * 2 * np.pi) * 0.5 + 0.5
    height = a * 0.3 + b * 0.2 + fbm(24, 84) * 0.25
    img = flat((226, 232, 234)) * (0.95 + 0.09 * fbm(6, 85))[..., None]
    img = relief(img, height, 0.3)
    glint = noise.ramp(a * b, 0.7, 0.95) * noise.ramp(fbm(14, 86), 0.5, 0.68)
    return noise.mix(img, rgb((255, 255, 255)), glint), height


def foam():
    """Soft broken streaks running every way: the game lays them as a thin band along a shore."""
    u = X + (fbm(6, 91, 3) - 0.5) * 0.16
    v = Y + (fbm(6, 92, 3) - 0.5) * 0.16
    streaks = np.zeros_like(X)
    for freq, seed, wide, much in ((7, 93, 2.4, 1.0), (13, 95, 1.8, 0.65)):
        f = noise.fbm(u % 1, v % 1, freq, seed, 2)
        # how far in pixels from where the noise is half, so that a line is as wide where it is flat as where steep
        steep = np.hypot(np.roll(f, -1, 1) - np.roll(f, 1, 1), np.roll(f, -1, 0) - np.roll(f, 1, 0)) / 2
        line = np.exp(-(np.abs(f - 0.5) / np.maximum(steep, 0.0015) / wide) ** 2)
        streaks = np.maximum(streaks, line * much * noise.ramp(fbm(freq + 4, seed + 1, 2), 0.36, 0.56))
    height = streaks * 0.85 + fbm(40, 98) * 0.15
    img = flat((238, 242, 238)) * (0.94 + 0.06 * streaks)[..., None]
    return img, height


# The order in ground.webp, row by row; the engine takes a mesh's textures as one picture, and a phone takes none
# over 4096 pixels a side.
KINDS = {'grass': grass, 'drygrass': dry_grass, 'wood': wood, 'hills': hills, 'sand': sand, 'rock': rock, 'snow': snow,
         'water': water, 'foam': foam}


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, '..', 'assets')
    squares = []
    for n, (name, make) in enumerate(KINDS.items()):
        img, height = make()
        px = np.dstack([np.clip(img, 0, 1), first(height, n)])
        px = (px * 255 + 0.5).astype(np.uint8)
        # steps of four in colour, as the sheet has them: a much smaller file
        px[..., :3] = np.minimum((px[..., :3].astype(np.uint16) + 2) // 4 * 4, 255)
        squares.append(px)
    whole = os.path.join(assets, 'ground.webp')
    rows = [np.concatenate(squares[i:i + 3], 1) for i in (0, 3, 6)]
    # `exact` keeps the colour where alpha is nought: here alpha says what shows first, not what is clear
    Image.fromarray(np.concatenate(rows)).save(whole, 'WEBP', quality=92, method=6, exact=True, alpha_quality=100)
    print('%d textures in %s, %.1f MB' % (len(KINDS), os.path.normpath(whole), os.path.getsize(whole) / 1e6))


if __name__ == '__main__':
    main()
