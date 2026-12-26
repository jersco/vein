"""A sample town as one still, drawn as the game's camera sees it, to judge a look by.

    python3 stills.py RENDERER WORK OUT [style ...] [--quick]

It writes OUT/<style>_phone.png (804 by 1748) and OUT/<style>_mac.png (2048 by 1280). The game draws every thing as
its own picture, so shadows that fall from one building onto another are only in this still."""
import os
import sys
import time

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

import ground
import homes
import job
import mats
import mountain
import nature
import noise
import people
import props as R
import walls
import works
from mesh import Model, rng, v, UP

PI = np.pi
BLUE = (84, 130, 190)
RING = 7
# name, the middle of its footprint (x, z), cells wide and deep, what makes it
BUILDINGS = [
    ('hall', (-2.5, -2.5), 4, lambda: homes.hall(2)),
    ('market', (3.0, -4.0), 3, lambda: works.market(2)),
    ('temple', (-4.0, 3.0), 3, lambda: homes.temple(2)),
    ('barracks', (4.0, 2.0), 3, lambda: works.barracks(2)),
    ('house', (1.5, 3.5), 2, lambda: homes.house(2, 0)),
    ('house', (-1.5, 4.5), 2, lambda: homes.house(1, 1)),
    ('house', (-5.5, -0.5), 2, lambda: homes.house(2, 2)),
    ('house', (-4.5, -5.5), 2, lambda: homes.house(2, 1)),
    ('storehouse', (2.5, -1.5), 2, lambda: works.storehouse(2)),
    ('mill', (-0.5, -5.5), 2, lambda: works.mill(2, 0.35)),
    ('stable', (4.0, 5.0), 3, lambda: works.stable(2)),
    ('tower', (6.0, -6.0), 1, lambda: homes.tower(2)),
    ('farm', (-10.0, 3.0), 3, lambda: works.farm(3)),
    ('farm', (-10.0, 7.0), 3, lambda: works.farm(2)),
    ('farm', (4.0, 10.5), 3, lambda: works.farm(0)),
    ('farm', (8.5, 8.8), 3, lambda: works.farm(3)),
    ('lumber', (-12.5, -4.5), 2, lambda: works.lumber(1)),
    ('quarry', (3.0, -12.5), 2, lambda: works.quarry(2)),
    ('mine', (-4.0, -12.0), 2, lambda: works.mine(2)),
    ('shrine', (12.5, -3.0), 3, lambda: works.shrine(2)),
]
PATHS = [
    ([(0, 0.2), (0.2, 3.0), (0, 7.0), (0.4, 9.5), (1.0, 12.5), (-1.0, 16.0)], 0.55),
    ([(0, 0.2), (2.6, 0.2), (7.0, 0.0), (10.0, -0.4), (12.5, -2.0), (17.0, -3.0)], 0.55),
    ([(0, 0.2), (0.2, -3.0), (0.0, -7.0), (-0.5, -9.0), (2.5, -11.0), (4.0, -13.0)], 0.5),
    ([(0, 0.2), (-3.0, 0.4), (-7.0, 0.0), (-9.5, -1.0), (-12.0, -3.6), (-15.0, -5.0)], 0.5),
    ([(-9.5, -1.0), (-10.0, 3.0), (-10.0, 7.0)], 0.25),
    ([(-0.5, -9.0), (-4.0, -10.8)], 0.3),
    ([(1.0, 12.5), (4.0, 12.6), (8.5, 12.4)], 0.25),
    ([(-2.5, -0.2), (0, 0.2), (2.5, -1.0), (3.0, -2.4)], 0.5),
    ([(0, 0.2), (-2.6, 3.0)], 0.3), ([(0.2, 3.0), (1.5, 4.8)], 0.22), ([(0, 2.0), (2.4, 2.2)], 0.3),
    ([(0, 5.6), (-1.5, 5.9)], 0.2), ([(2.0, 6.6), (4.0, 6.7)], 0.3), ([(-3.0, 0.4), (-5.0, 0.9)], 0.22),
]


def _at(r, d):
    """The ground point r to the right and d down the screen from the middle of the town."""
    return (d + r) / np.sqrt(2), (d - r) / np.sqrt(2)


PEAKS = mountain.Range([(*_at(1.0, -21.0), 7.0, 6.2), (*_at(11.0, -15.0), 5.2, 4.2), (*_at(-9.5, -20.0), 5.0, 3.4),
                        (*_at(19.0, -12.0), 4.5, 2.8)])


def sea(x, z):
    """Tiles into the water: a bay at the foot of the screen that runs up its right side."""
    a = (x + z) / np.sqrt(2) - 17.5 - 1.6 * np.sin((x - z) * 0.23) - 0.6 * np.sin((x - z) * 0.61 + 1)
    b = (x - z) / np.sqrt(2) - 14.5 - 1.2 * np.sin((x + z) * 0.3) - np.maximum(-4 - (x + z), 0) * 2
    return np.maximum(a, b)


def taken(x, z, room=0.8):
    for _, (cx, cz), cells, _ in BUILDINGS:
        if abs(x - cx) < cells / 2 + room and abs(z - cz) < cells / 2 + room:
            return True
    for points, half in PATHS:
        for (ax, az), (bx, bz) in zip(points, points[1:]):
            ex, ez = bx - ax, bz - az
            t = np.clip(((x - ax) * ex + (z - az) * ez) / max(ex * ex + ez * ez, 1e-6), 0, 1)
            if np.hypot(x - ax - ex * t, z - az - ez * t) < half + 0.45:
                return True
    return False


def woods(x, z):
    """How thick the forest is at x, z, 0 to 1."""
    d, r = (x + z) / np.sqrt(2), (x - z) / np.sqrt(2)
    far = np.clip((-d - 12.0) / 3.0, 0, 1)
    left = np.clip((-r - 13.0) / 2.5, 0, 1) * np.clip((10 - d) / 4, 0, 1)
    right = np.clip((r - 9.5) / 2.0, 0, 1) * np.clip((-d - 6) / 3, 0, 1)
    return max(far, left, right)


def plant(half=27):
    """Where trees, bushes, rocks and tufts grow: (model key, x, z, yaw, scale)."""
    g = rng(11)
    trees, bits = [], []
    at = np.arange(-half, half, dtype=np.float32) + 0.5
    heights = PEAKS.height(*np.meshgrid(at, at))
    for i in range(-half, half):
        for j in range(-half, half):
            x, z = i + g.uniform(0.1, 0.9), j + g.uniform(0.1, 0.9)
            if sea(x, z) > -1.0:
                if -0.7 < sea(x, z) < 0.15 and g.random() < 0.3:
                    bits.append(('reeds', x, z, g.uniform(0, 6.3), g.uniform(0.8, 1.2)))
                continue
            inside = max(abs(x), abs(z)) < RING + 0.9
            thick = woods(x, z)
            clear = taken(x, z, 0.55) or heights[j + half, i + half] > 1.1
            if not inside and not clear and g.random() < thick * 0.97:
                trees.append((int(g.integers(nature.TREES)), x, z, g.uniform(0, 6.3), g.uniform(0.82, 1.18)))
                if g.random() < thick * 0.55:
                    x2, z2 = x + g.uniform(-0.5, 0.5), z + g.uniform(-0.5, 0.5)
                    if not taken(x2, z2, 0.45) and sea(x2, z2) < -1:
                        trees.append((int(g.integers(nature.TREES)), x2, z2, g.uniform(0, 6.3), g.uniform(0.7, 1.0)))
            elif not inside and not clear and g.random() < 0.05:
                trees.append((int(g.integers(nature.TREES)), x, z, g.uniform(0, 6.3), g.uniform(0.75, 1.05)))
            elif not clear and g.random() < (0.05 if inside else 0.16):
                key = ['bush', 'meadow', 'meadow', 'rocks', 'stump'][int(g.integers(5))]
                if inside and key in ('rocks', 'stump'):
                    key = 'meadow'
                bits.append((key, x, z, g.uniform(0, 6.3), g.uniform(0.75, 1.1)))
            if not taken(x, z, 0.1) and g.random() < (0.22 if thick < 0.5 else 0.05):
                bits.append(('tuft', x, z, g.uniform(0, 6.3), g.uniform(0.7, 1.4)))
    return trees, bits


def models():
    """Every model of the still, made once."""
    out = {('tree', i): nature.tree(i) for i in range(nature.TREES)}
    out['bush'] = nature.bush(3)
    out['meadow'] = nature.meadow(2)
    out['rocks'] = nature.rocks(4)
    out['stump'] = nature.stump(5)
    out['reeds'] = nature.reeds(6)
    out['crag'] = nature.crag(2)
    out['stone'] = nature.stone_deposit(1)
    out['gold'] = nature.gold_deposit(1)
    tuft = Model()
    for k, (dx, dz) in enumerate(((0, 0), (0.11, 0.05), (-0.06, 0.12))):
        R.tuft(tuft, (dx, 0, dz), 0.075 - k * 0.012, 40 + k)
    out['tuft'] = tuft
    for n in range(5):
        out[('wall', n)] = walls.piece(2, n)
    out['mountains'] = PEAKS.model()
    return out


def folk(shot):
    """The people and beasts of the still."""
    g = rng(77)
    cache = {}

    def man(pose, x, z, yaw, step=0, seed=0):
        key = (pose, step, seed % 12)
        if key not in cache:
            cache[key] = people.man(pose, step, seed=seed % 12)
        shot.add(cache[key], (x, 0, z), yaw)

    # walking the roads, each with what they carry
    for i, (pose, x, z, yaw) in enumerate([
            ('walk', 0.3, 1.7, -1.5), ('walk', -0.2, 2.3, 1.4), ('sack', 1.6, 0.3, PI), ('walk', -1.6, 0.2, 0.2),
            ('logs', -8.6, -0.5, -0.2), ('logs', -10.6, -2.2, -0.6), ('walk', 0.5, 9.0, -1.4), ('sack', 0.9, 11.6, 1.5),
            ('walk', 4.6, 0.0, 0.1), ('walk', 0.0, -4.4, 1.5), ('walk', -0.3, -8.4, -1.6), ('idle', 1.1, -2.6, -2.4),
            ('idle', 1.9, -2.9, -0.6), ('walk', 2.4, -1.9 + 2.0, -0.4), ('walk', -3.2, 0.6, -0.1), ('sack', 3.4, -2.1, 2.0),
            ('idle', -2.0, 0.4, -1.2), ('idle', -1.6, 0.7, 2.6), ('walk', 9.0, -0.2, 0.2)]):
        man(pose, x, z, yaw, i % 8, i)
    man('push', 10.4, -1.0, 0.35, 2, 5)
    for i, (x, z) in enumerate([(-10.6, 2.6), (-9.4, 3.6), (-10.2, 7.4), (8.0, 10.0), (9.2, 11.0), (4.4, 11.0)]):
        man('hoe', x, z, g.uniform(0, 6.3), (i * 3) % 8, i)
    for i, (x, z) in enumerate([(-13.6, -3.0), (-13.9, -6.2), (-11.4, -6.6)]):
        man('chop', x, z, g.uniform(0, 6.3), (i * 3 + 3) % 8, i)
    # drill outside the gate, and the guard on it
    for i in range(4):
        for j in range(3):
            man('spear', 9.6 + i * 0.55, 3.2 + j * 0.55, PI, 0, i + j)
    for i in range(4):
        man('shoot', 9.6 + i * 0.6, 5.4, PI, 3, i)
    for x, z in ((-0.75, 7.55), (0.75, 7.55), (7.55, -0.75), (7.55, 0.75)):
        man('spear', x, z, -PI / 2 if z > 7 else 0.0, 0, 3)
    man('ride', 1.4, 13.6, -0.9, 1, 0)
    man('ride', 2.3, 13.2, -0.9, 4, 1)
    for i, (x, z) in enumerate([(-6.0, 9.8), (-5.2, 10.4), (-6.3, 11.0), (-4.6, 9.4), (-5.4, 11.6), (-3.9, 10.8)]):
        m = Model()
        people.sheep(m, (0, 0, 0), 0.0, i % 2 == 0, i)
        shot.add(m, (x, 0, z), g.uniform(0, 6.3))
    for i, (x, z) in enumerate([(-7.8, 12.0), (-6.8, 12.6)]):
        m = Model()
        people.cow(m, (0, 0, 0), 0.0, True, i)
        shot.add(m, (x, 0, z), g.uniform(0, 6.3))


def scene(shot, made):
    for _, (cx, cz), _, make in BUILDINGS:
        shot.add(make(), (cx, 0, cz))
    for i in range(-RING, RING + 1):
        for x, z, along in ((i, -RING, 'x'), (i, RING, 'x'), (-RING, i, 'z'), (RING, i, 'z')):
            if along == 'z' and abs(i) == RING:
                continue
            if abs(x) == RING and abs(z) == RING:
                n = 2
            elif i == 0:
                n = 3 if along == 'x' else 4
            else:
                n = 0 if along == 'x' else 1
            shot.add(made[('wall', n)], (x, 0, z))
    trees, bits = plant()
    for key, x, z, yaw, scale in trees:
        shot.add(made[('tree', key)], (x, max(float(PEAKS.height(x, z)) - 0.08, 0), z), yaw, scale)
    for key, x, z, yaw, scale in bits:
        shot.add(made[key], (x, 0, z), yaw, scale)
    shot.add(made['mountains'], (0, 0, 0))
    for x, z, size in ((5.6, -12.6, 1.3), (-6.0, -12.6, 1.2), (1.0, -13.0, 1.1), (15.6, -9.0, 1.3)):
        shot.add(made['crag'], (x, 0, z), x, size)
    for x, z in ((5.0, -11.4), (5.6, -12.4), (4.8, -10.4)):
        shot.add(made['stone'], (x, 0, z), x)
    for x, z in ((-6.2, -11.4), (-6.6, -10.4)):
        shot.add(made['gold'], (x, 0, z), z)
    folk(shot)


def land(library, style, folder, half=29, px=56):
    """The painted ground of the still and the model that carries it."""
    c = ground.Canvas(-half, -half, half * 2, half * 2, px, period=16.0, seed=3)
    aprons = [(cx, cz, n - 1.05, n - 1.05) for name, (cx, cz), n, _ in BUILDINGS if name not in ('farm', 'shrine')]
    aprons += [(0.0, 0.3, 2.6, 2.2)]
    trees, _ = plant()
    litter = [(x, z, 0.85 * s) for _, x, z, _, s in trees]
    water = sea(c.gx, c.gz)
    mud = [(0.0, 8.0, 1.4, 1.2), (8.0, 0.0, 1.2, 1.4), (-6.0, 11.0, 3.0, 2.6)]
    rgb, height = ground.paint(c, PATHS, aprons, mud, litter, water)
    base = os.path.join(folder, 'ground_%s' % style)
    s = mats.STYLES[style]
    grey = (rgb @ np.array([0.3, 0.6, 0.1], np.float32))[..., None]
    rgb = 0.5 + (grey + (rgb - grey) * s['saturation'] - 0.5) * s['contrast']
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(base + '.png')
    n = noise.normals(height.astype(np.float32), 0.35)
    Image.fromarray((np.clip(n, 0, 1) * 255 + 0.5).astype(np.uint8)).save(base + '_n.png')
    library.made['ground'] = dict(tint=(255, 255, 255), rough=0.95, group=1, through=0.0, glow=0.0, dense=1.0,
                                  bump=mats.STYLES[style]['bump'] * 0.6, albedo=base + '.png', normal=base + '_n.png')
    m = Model()
    m.poly('ground', [(-half, 0, -half), (half, 0, -half), (half, 0, half), (-half, 0, half)],
           uv=[(0, 0), (1, 0), (1, 1), (0, 1)], out=UP)
    return m


def finish(path, style, out):
    a = mats.grade(np.asarray(Image.open(path).convert('RGB'), np.float32) / 255, style)
    im = Image.fromarray((a * 255 + 0.5).astype(np.uint8))
    if style == 'painterly':
        im = im.filter(ImageFilter.UnsharpMask(radius=1.2, percent=55, threshold=2))
    else:
        im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=70, threshold=1))
        im = ImageEnhance.Contrast(im).enhance(1.04)
    im.save(out)


def main():
    args = [a for a in sys.argv[1:] if a != '--quick']
    quick = '--quick' in sys.argv
    renderer, work, out = args[:3]
    styles = args[3:] or [mats.CHOSEN]
    os.makedirs(out, exist_ok=True)
    os.makedirs(work, exist_ok=True)
    views = [('phone', 804, 1748, (402.0, 800.0), 50.0), ('mac', 2048, 1280, (1010.0, 640.0), 66.0)]
    for style in styles:
        t = time.time()
        library = mats.Library(style, os.path.join(work, 'tex'))
        own = dict(library.material('own'), tint=BLUE)
        library.made['own'] = own
        made = models()
        floor = land(library, style, work)
        print('%s: models and ground %.0f s' % (style, time.time() - t), flush=True)
        for view, wide, high, anchor, ppu in views:
            k = 0.5 if quick else 1.0
            shot = job.Shot(int(wide * k), int(high * k), (anchor[0] * k, anchor[1] * k), ppu * k,
                            library.light(), spp=8 if quick else 56, denoise=1)
            shot.add(floor)
            scene(shot, made)
            t = time.time()
            done = job.render(renderer, work, '%s_%s' % (style, view), [shot], library, matte=False)
            name = '%s_%s%s.png' % (style, view, '_quick' if quick else '')
            finish(done + '/frames/f0.png', style, os.path.join(out, name))
            print('%s %s: drawn in %.0f s' % (style, view, time.time() - t), flush=True)


if __name__ == '__main__':
    main()
