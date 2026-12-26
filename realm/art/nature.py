"""What the land grows and holds: trees of many kinds, bushes, rocks, ore, reeds."""
import numpy as np

import props as R
from mesh import Model, rng, unit, v, UP

PI = np.pi


def _branch(m, a, b, r0, r1, mat='bark'):
    m.capsule(mat, a, b, r0, r1, sides=7)


def _puff(m, c, rx, ry, mat, seed, n, size, core='core_leaf'):
    """A round mass of leaves: a dark heart, and sprays facing out all round it, lit as one ball."""
    g = rng(seed, 41)
    c = np.asarray(c, np.float64)
    if core:
        m.ball(core, c, rx * 0.55, ry * 0.55, rx * 0.55, sides=8, rings=6, lumpy=0.25, seed=seed)
    for i in range(n):
        t = g.uniform(0, 2 * PI)
        u = g.uniform(-0.75, 1.0)
        d = v(np.cos(t) * np.sqrt(1 - u * u), u, np.sin(t) * np.sqrt(1 - u * u))
        p = c + d * v(rx, ry, rx) * g.uniform(0.62, 1.0)
        face = unit(d * 0.6 + v(0.35, 0.55, 0.35) + g.uniform(-0.4, 0.4, 3))
        s = size * g.uniform(0.75, 1.25)
        m.card(mat, p, s, s, face, spin=g.uniform(0, 2 * PI), shade=unit(d + v(0, 0.35, 0)))


def broadleaf(seed, mat='leaves_oak', tall=1.0, wide=1.0, trunk='bark'):
    m = Model()
    g = rng(seed, 42)
    h = 0.62 * tall
    lean = v(g.uniform(-0.05, 0.05), 0, g.uniform(-0.05, 0.05))
    top = v(0, h, 0) + lean
    _branch(m, v(0, -0.02, 0), top * 0.55, 0.075, 0.052, trunk)
    _branch(m, top * 0.55, top, 0.052, 0.038, trunk)
    for i in range(4):
        a = i * PI / 2 + g.uniform(-0.4, 0.4)
        _branch(m, v(0, 0.02, 0), v(np.cos(a) * 0.13, -0.01, np.sin(a) * 0.13), 0.035, 0.008, trunk)
    heads = [(top + v(0, 0.36 * tall, 0), 0.34 * wide, 0.32 * tall, 58)]
    for i in range(int(g.integers(4, 6))):
        a = i * 2 * PI / 5 + g.uniform(-0.4, 0.4)
        r = g.uniform(0.24, 0.34) * wide
        p = top + v(np.cos(a) * r, g.uniform(0.04, 0.32) * tall, np.sin(a) * r)
        _branch(m, top * g.uniform(0.62, 0.95), p, 0.026, 0.008, trunk)
        heads.append((p, g.uniform(0.19, 0.25) * wide, g.uniform(0.17, 0.22) * tall, 34))
    heads.append((top + v(g.uniform(-0.08, 0.08), 0.64 * tall, g.uniform(-0.08, 0.08)), 0.2 * wide, 0.19 * tall, 30))
    for k, (p, rx, ry, n) in enumerate(heads):
        _puff(m, p, rx, ry, mat, seed * 13 + k, n, 0.2)
    return m


def fir(seed, tall=1.0, mat='needles'):
    """Whorls of drooping boughs round a straight stem."""
    m = Model()
    g = rng(seed, 43)
    height = 1.45 * tall
    _branch(m, v(0, -0.02, 0), v(0, height * 0.9, 0), 0.055, 0.01)
    layers = int(9 * tall) + 1
    for i in range(layers):
        t = i / (layers - 1)
        y = 0.22 + t * (height - 0.3)
        r = 0.40 * (1 - t * 0.82) * g.uniform(0.9, 1.1)
        count = 7 if t < 0.7 else 5
        turn = g.uniform(0, 2 * PI)
        for k in range(count):
            a = turn + k * 2 * PI / count + g.uniform(-0.2, 0.2)
            out = v(np.cos(a), 0, np.sin(a))
            side = v(-np.sin(a), 0, np.cos(a))
            root = v(0, y + 0.08 * (1 - t), 0)
            tip = out * r + v(0, y - 0.07, 0)
            w = r * 0.62
            mid = (root + tip) / 2 + v(0, 0.045, 0)
            shade = unit(out + v(0, 1.1, 0))
            for s in (-1, 1):
                pts = [root, mid + side * s * w / 2, tip, mid]
                uv = [(0.5, 0.5), (0.5 + s * 0.42, 0.72), (0.5 + s * 0.08, 0.99), (0.5, 0.74)]
                m.add(mat, np.array(pts), np.tile(shade, (4, 1)), np.array(uv), [(0, 1, 2), (0, 2, 3)])
        m.card(mat, (0, y + 0.02, 0), r * 1.5, r * 1.5, (0, 1, 0), spin=g.uniform(0, 6), shade=(0.2, 1, 0.3))
        m.cone('core_leaf', (0, y - 0.04, 0), r * 0.5, 0.2, 8)
    for a in (0.0, PI / 2):
        m.card(mat, (0, height - 0.02, 0), 0.17, 0.22, (np.cos(a), 0.3, np.sin(a)), shade=(0.2, 1, 0.3))
    return m


def birch(seed, tall=1.0):
    m = Model()
    g = rng(seed, 44)
    top = v(g.uniform(-0.07, 0.07), 1.12 * tall, g.uniform(-0.07, 0.07))
    _branch(m, v(0, -0.02, 0), top * 0.6, 0.04, 0.028, 'bark_birch')
    _branch(m, top * 0.6, top, 0.028, 0.012, 'bark_birch')
    for i in range(7):
        t = i / 6
        a = i * 2.4 + g.uniform(-0.3, 0.3)
        r = 0.19 * (1 - 0.5 * abs(t - 0.4))
        p = v(np.cos(a) * r, 0.62 * tall + t * 0.7 * tall, np.sin(a) * r) + top * t * 0.3 * v(1, 0, 1)
        _branch(m, top * (0.45 + t * 0.45), p, 0.012, 0.004, 'bark_birch')
        _puff(m, p, 0.15, 0.17, 'leaves_birch', seed * 17 + i, 17, 0.14, core=None)
    _puff(m, top + v(0, 0.14, 0), 0.13, 0.18, 'leaves_birch', seed * 17 + 9, 18, 0.13, core=None)
    return m


def poplar(seed):
    m = Model()
    g = rng(seed, 45)
    _branch(m, v(0, -0.02, 0), v(0, 0.5, 0), 0.052, 0.03)
    for i in range(6):
        t = i / 5
        r = 0.2 * np.sin(PI * (0.18 + 0.72 * t))
        _puff(m, v(g.uniform(-0.03, 0.03), 0.38 + t * 1.12, g.uniform(-0.03, 0.03)), r, 0.2, 'leaves_deep',
              seed * 19 + i, 26, 0.15)
    return m


def dead_tree(seed):
    m = Model()
    g = rng(seed, 46)
    _branch(m, v(0, -0.02, 0), v(0.02, 0.6, 0.01), 0.06, 0.032)
    for i in range(6):
        a = g.uniform(0, 2 * PI)
        y = g.uniform(0.3, 0.7)
        tip = v(np.cos(a) * g.uniform(0.15, 0.32), y + g.uniform(0.15, 0.4), np.sin(a) * g.uniform(0.15, 0.32))
        _branch(m, v(0, y, 0), tip, 0.022, 0.005)
    return m


def stump(seed):
    m = Model()
    m.lathe('logs', v(0, 0, 0), [(0.085, -0.01), (0.062, 0.05), (0.058, 0.11)], 10, False)
    m.lathe('endgrain', v(0, 0.11, 0), [(0.058, 0), (0.0, 0)], 10, False)
    for i in range(4):
        a = i * PI / 2 + seed
        _branch(m, v(0, 0.02, 0), v(np.cos(a) * 0.12, -0.01, np.sin(a) * 0.12), 0.028, 0.008)
    return m


def bush(seed, mat='leaves_deep', r=0.16):
    m = Model()
    g = rng(seed, 47)
    for i in range(3):
        p = v(g.uniform(-r, r) * 0.7, r * g.uniform(0.35, 0.7), g.uniform(-r, r) * 0.7)
        _puff(m, p, r * g.uniform(0.6, 0.9), r * 0.6, mat, seed * 23 + i, 22, r * 0.9)
    return m


# every tree the land can show, in this order
def tree(n):
    kinds = [lambda: broadleaf(11), lambda: fir(12), lambda: birch(13), lambda: broadleaf(14, 'leaves_deep', 1.14, 0.94),
             lambda: fir(15, 1.2), lambda: poplar(16), lambda: broadleaf(17, 'leaves_oak', 0.82, 1.1),
             lambda: fir(18, 0.8), lambda: broadleaf(19, 'leaves_deep', 0.9, 1.06), lambda: birch(20, 0.84)]
    return kinds[n % len(kinds)]()


TREES = 10


def stone_deposit(seed):
    m = Model()
    g = rng(seed, 48)
    for i, (x, z, r) in enumerate([(0.0, -0.04, 0.24), (-0.24, 0.12, 0.15), (0.2, 0.16, 0.17), (0.24, -0.2, 0.12), (-0.14, -0.24, 0.13)]):
        x, z = x + g.uniform(-0.05, 0.05), z + g.uniform(-0.05, 0.05)
        m.rock('rock_pale' if i % 3 else 'rock', v(x, r * 0.45, z), r, r * g.uniform(0.7, 1.05), r * 0.9, seed * 7 + i, 0.24)
    R.stones(m, (0, 0, 0), 10, 0.4, 0.035, seed)
    for i in range(8):
        R.tuft(m, v(g.uniform(-0.42, 0.42), 0, g.uniform(-0.42, 0.42)), g.uniform(0.07, 0.12), seed * 60 + i)
    return m


def gold_deposit(seed):
    m = Model()
    g = rng(seed, 49)
    for i, (x, z, r) in enumerate([(0.0, -0.05, 0.22), (-0.22, 0.13, 0.14), (0.2, 0.15, 0.15), (0.22, -0.2, 0.1)]):
        x, z = x + g.uniform(-0.05, 0.05), z + g.uniform(-0.05, 0.05)
        m.rock('rock_brown', v(x, r * 0.45, z), r, r * g.uniform(0.75, 1.0), r, seed * 7 + i, 0.22)
        for k in range(8):
            t, u = g.uniform(0, 2 * PI), g.uniform(0.25, 1.0)
            d = v(np.cos(t) * np.sqrt(1 - u * u), u, np.sin(t) * np.sqrt(1 - u * u))
            m.rock('gold', v(x, r * 0.45, z) + d * r * 0.98, 0.034, 0.04, 0.034, seed * 70 + i * 10 + k, 0.35, 2)
    for k in range(12):
        m.rock('gold', v(g.uniform(-0.38, 0.38), 0.014, g.uniform(-0.3, 0.38)), 0.024, 0.02, 0.024, seed * 90 + k, 0.35, 2)
    return m


def rocks(seed, n=3):
    """Grey outcrops for stony ground, and boulders by the water."""
    m = Model()
    g = rng(seed, 50)
    for i in range(n):
        r = g.uniform(0.07, 0.2)
        x, z = g.uniform(-0.3, 0.3), g.uniform(-0.3, 0.3)
        m.rock(('rock', 'rock_brown')[i % 2], v(x, r * 0.3, z), r * 1.2, r * 0.8, r, seed * 11 + i, 0.3)
    for i in range(6):
        R.tuft(m, v(g.uniform(-0.4, 0.4), 0, g.uniform(-0.4, 0.4)), g.uniform(0.06, 0.11), seed * 80 + i)
    return m


def crag(seed):
    """A cliff of broken rock, for the hills."""
    m = Model()
    g = rng(seed, 51)
    for i, (x, z, r, h) in enumerate([(-0.05, -0.1, 0.34, 0.5), (0.24, 0.06, 0.2, 0.3), (-0.3, 0.14, 0.18, 0.24), (0.1, 0.26, 0.13, 0.13)]):
        m.rock('rock' if i % 2 == 0 else 'rock_brown', v(x, h * 0.34, z), r, h * 0.68, r * 0.85, seed * 13 + i, 0.26, 3)
        m.ball('core_leaf', v(x - 0.03, h * 0.9, z - 0.03), r * 0.5, r * 0.14, r * 0.45, sides=9, rings=4, lumpy=0.3, seed=i)
    R.stones(m, (0.1, 0, 0.3), 6, 0.2, 0.04, seed)
    return m


def reeds(seed):
    m = Model()
    g = rng(seed, 52)
    for i in range(7):
        R.tuft(m, v(g.uniform(-0.3, 0.3), 0, g.uniform(-0.3, 0.3)), g.uniform(0.14, 0.22), seed * 90 + i, 'reed')
    return m


def meadow(seed):
    """A few tufts, pebbles and flowers to break up the grass."""
    m = Model()
    g = rng(seed, 53)
    at = v(g.uniform(-0.1, 0.1), 0, g.uniform(-0.1, 0.1))
    for i in range(int(g.integers(4, 8))):
        R.tuft(m, at + v(g.uniform(-0.2, 0.2), 0, g.uniform(-0.2, 0.2)), g.uniform(0.05, 0.1), seed * 100 + i)
    if seed % 3 == 0:
        for i in range(9):
            p = at + v(g.uniform(-0.2, 0.2), g.uniform(0.02, 0.045), g.uniform(-0.2, 0.2))
            m.ball(('plaster_white', 'gilt', 'own')[seed % 2], p, 0.011, sides=6, rings=4)
    if seed % 3 == 1:
        R.stones(m, at, 3, 0.18, 0.025, seed)
    return m
