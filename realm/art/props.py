"""The things that lie about a town: barrels, sacks, stacked logs, fences, carts, wells."""
import numpy as np

from mesh import Model, rng, unit, v, UP

PI = np.pi


def barrel(m, at, r=0.07, h=0.17, lid=True):
    at = np.asarray(at, np.float64)
    m.lathe('planks', at, [(r * 0.82, 0), (r, h * 0.28), (r, h * 0.72), (r * 0.82, h)], 12, False)
    m.lathe('endgrain', at, [(r * 0.82, h), (0.0, h)], 12, False)
    for y in (0.16, 0.5, 0.84):
        m.lathe('iron', at + UP * h * y, [(r * 1.015, -0.008), (r * 1.015, 0.008)], 12, True)


def crate(m, at, s=0.13, yaw=0.2, mat='planks_pale'):
    at = np.asarray(at, np.float64)
    m.box(mat, at + UP * s / 2, (s, s, s), yaw=yaw)
    c, sn = np.cos(yaw), np.sin(yaw)
    for dx in (-1, 1):
        for dz in (-1, 1):
            p = at + v(c * dx + sn * dz, 0, -sn * dx + c * dz) * s / 2
            m.beam('timber', p, p + UP * s, 0.022)


def sack(m, at, r=0.065, seed=1):
    at = np.asarray(at, np.float64)
    g = rng(seed, 31)
    m.lathe('sack', at, [(r * 0.8, 0), (r * 1.05, r * 0.5), (r * 0.9, r * 1.4), (r * 0.35, r * 1.85), (r * 0.5, r * 2.2)],
            10, True, lumpy=0.12, seed=seed, yaw=g.uniform(0, 6))


def pot(m, at, r=0.045, mat='tiles'):
    m.lathe(mat, at, [(r * 0.5, 0), (r, r * 0.7), (r * 0.85, r * 1.5), (r * 0.45, r * 1.85), (r * 0.62, r * 2.15)], 10)


def log(m, a, b, r=0.045):
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    d = unit(b - a)
    x = unit(np.cross(d, UP))
    y = np.cross(x, d)
    t = np.linspace(0, 2 * PI, 10)
    ra = [a + (x * np.cos(q) + y * np.sin(q)) * r for q in t]
    rb = [b + (x * np.cos(q) + y * np.sin(q)) * r for q in t]
    length = np.linalg.norm(b - a)
    for i in range(9):
        m.poly('logs', [ra[i], rb[i], rb[i + 1], ra[i + 1]],
               uv=[(i * r * 0.7, 0), (i * r * 0.7, length), ((i + 1) * r * 0.7, length), ((i + 1) * r * 0.7, 0)],
               out=(ra[i] + ra[i + 1]) / 2 - a)
    for centre, ring, out in ((a, ra, -d), (b, rb, d)):
        for i in range(9):
            uv = [(0.5, 0.5)] + [(0.5 + 0.48 * np.cos(t[k]), 0.5 + 0.48 * np.sin(t[k])) for k in (i, i + 1)]
            m.poly('endgrain', [centre, ring[i], ring[i + 1]], uv=uv, out=out)


def log_pile(m, at, length=0.5, rows=3, r=0.045, along=(1, 0, 0), seed=2):
    at = np.asarray(at, np.float64)
    a = unit(np.asarray(along, np.float64))
    side = unit(np.cross(a, UP))
    g = rng(seed, 32)
    for row in range(rows):
        for i in range(rows - row + 1):
            off = side * ((i - (rows - row) / 2) * r * 2.05) + UP * (r + row * r * 1.72)
            shift = g.uniform(-0.04, 0.04)
            log(m, at + off - a * (length / 2 - shift), at + off + a * (length / 2 + shift), r * g.uniform(0.86, 1.08))


def woodstack(m, at, n=5, rows=3, yaw=0.0):
    """Split firewood seen end on."""
    at = np.asarray(at, np.float64)
    a = v(np.sin(yaw), 0, np.cos(yaw))
    side = v(np.cos(yaw), 0, -np.sin(yaw))
    for row in range(rows):
        for i in range(n - row % 2):
            p = at + side * ((i - (n - 1) / 2 + 0.5 * (row % 2)) * 0.055) + UP * (0.028 + row * 0.048)
            log(m, p - a * 0.07, p + a * 0.07, 0.027)


def fence(m, a, b, h=0.16, mat='timber_pale', gap=0.17, seed=3):
    """Posts and two rails."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    g = rng(seed, 33)
    n = max(1, int(round(np.linalg.norm(b - a) / gap)))
    last = None
    for i in range(n + 1):
        p = a + (b - a) * (i / n) + v(g.uniform(-0.006, 0.006), 0, g.uniform(-0.006, 0.006))
        tall = h * g.uniform(0.9, 1.15)
        m.beam(mat, p, p + v(g.uniform(-0.01, 0.01), tall, g.uniform(-0.01, 0.01)), 0.028)
        if last is not None:
            for frac in (0.48, 0.82):
                m.beam(mat, last + UP * h * frac, p + UP * h * (frac + g.uniform(-0.05, 0.05)), 0.014, 0.022)
        last = p


def wheel(m, at, r, axis, mat='timber', spokes=8):
    at, axis = np.asarray(at, np.float64), unit(np.asarray(axis, np.float64))
    a = unit(np.cross(axis, UP))
    b = np.cross(a, axis)
    ring = [at + (a * np.cos(t) + b * np.sin(t)) * r for t in np.linspace(0, 2 * PI, 13)]
    for i in range(12):
        m.beam(mat, ring[i], ring[i + 1], r * 0.17, r * 0.2)
    for i in range(spokes):
        t = 2 * PI * i / spokes
        m.beam(mat, at, at + (a * np.cos(t) + b * np.sin(t)) * r, r * 0.1)
    m.capsule('iron', at - axis * 0.02, at + axis * 0.02, r * 0.16)


def cart(m, at, yaw=0.0, load='sack', scale=1.0):
    q = Model()
    q.box('planks', v(0, 0.13, 0), (0.34, 0.03, 0.22))
    for s in (-1, 1):
        q.box('planks', v(0, 0.17, s * 0.11), (0.34, 0.07, 0.018))
        q.box('planks', v(s * 0.17, 0.165, 0), (0.018, 0.06, 0.2))
        wheel(q, v(0.02, 0.09, s * 0.135), 0.09, (0, 0, 1))
        q.beam('timber', v(-0.17, 0.13, s * 0.08), v(-0.42, 0.09, s * 0.07), 0.022)
    if load == 'sack':
        for i, (x, z) in enumerate([(-0.07, -0.04), (0.06, 0.03), (0.08, -0.05), (-0.02, 0.05)]):
            sack(q, v(x, 0.14, z), 0.05, i)
    elif load == 'logs':
        for i, (y, z) in enumerate([(0.18, -0.06), (0.18, 0.0), (0.18, 0.06), (0.235, -0.03), (0.235, 0.03)]):
            log(q, v(-0.2, y, z), v(0.2, y, z), 0.028)
    elif load == 'stone':
        for i, (x, z) in enumerate([(-0.07, -0.03), (0.06, 0.02), (0.0, 0.05), (0.09, -0.05)]):
            q.box('limestone', v(x, 0.19, z), (0.09, 0.07, 0.08), yaw=i * 0.4, jitter=0.008, seed=i)
    m.merge(q, at, yaw, scale)


def well(m, at, roof='shingles'):
    at = np.asarray(at, np.float64)
    m.lathe('fieldstone', at, [(0.14, 0), (0.14, 0.14), (0.115, 0.15), (0.09, 0.14), (0.09, 0.05)], 12, False)
    m.lathe('void', at + UP * 0.1, [(0.092, 0), (0.0, 0)], 12, False)
    for s in (-1, 1):
        m.beam('timber_dark', at + v(s * 0.125, 0.1, 0), at + v(s * 0.125, 0.4, 0), 0.028)
    m.beam('timber', at + v(-0.13, 0.33, 0), at + v(0.13, 0.33, 0), 0.022)
    from parts import slope
    for s in (-1, 1):
        slope(m, roof, at + v(-0.19, 0.37, s * 0.13), at + v(0.19, 0.37, s * 0.13), at + v(-0.19, 0.48, 0),
              at + v(0.19, 0.48, 0), courses=3, lift=0.012, thick=0.012)
    m.cylinder('planks_dark', at + v(0.03, 0.19, 0), 0.028, 0.045, 8)
    m.beam('leather', at + v(0.03, 0.235, 0), at + v(0.03, 0.33, 0), 0.006)


def haystack(m, at, r=0.19, h=0.3, seed=4):
    at = np.asarray(at, np.float64)
    m.lathe('hay', at, [(r * 0.9, 0), (r, h * 0.25), (r * 0.82, h * 0.6), (r * 0.45, h * 0.88), (0.0, h)], 14, True,
            lumpy=0.09, seed=seed)
    g = rng(seed, 34)
    for i in range(40):
        t, y = g.uniform(0, 2 * PI), g.uniform(0.0, h * 0.7)
        rr = r * (1 - 0.6 * y / h)
        p = at + v(np.cos(t) * rr, y, np.sin(t) * rr)
        m.card('wheat', p + UP * 0.02, 0.07, 0.07, (np.cos(t), 0.5, np.sin(t)), spin=g.uniform(-1, 1))
    m.cylinder('timber', at + UP * (h * 0.9), 0.012, 0.09, 6)


def tuft(m, at, size=0.07, seed=5, mat='tuft'):
    g = rng(seed, 35)
    at = np.asarray(at, np.float64)
    turn = g.uniform(0, PI)
    for i in range(3):
        a = turn + i * PI / 3
        m.card(mat, at + UP * size * 0.42, size, size, (np.cos(a), 0, np.sin(a)), shade=(0.15, 1, 0.3))


def stones(m, at, n=5, spread=0.14, size=0.035, seed=6, mat='rock'):
    g = rng(seed, 36)
    for i in range(n):
        p = np.asarray(at) + v(g.uniform(-spread, spread), 0, g.uniform(-spread, spread))
        r = size * g.uniform(0.5, 1.4)
        m.rock(mat, p + UP * r * 0.35, r, r * 0.75, r, seed * 31 + i, 0.25, 2)


def bench(m, at, yaw=0.0):
    q = Model()
    q.box('planks_pale', v(0, 0.075, 0), (0.24, 0.022, 0.07))
    for s in (-1, 1):
        q.box('timber', v(s * 0.09, 0.035, 0), (0.025, 0.07, 0.06))
    m.merge(q, at, yaw)


def laundry(m, a, b, seed=7):
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    g = rng(seed, 37)
    for p in (a, b):
        m.beam('timber_pale', p, p + UP * 0.28, 0.022)
    m.beam('leather', a + UP * 0.27, b + UP * 0.27, 0.005)
    d = b - a
    n = unit(np.cross(d, UP))
    for i, t in enumerate((0.2, 0.48, 0.75)):
        mat = ('linen', 'own', 'wool')[i]
        p = a + d * t + UP * 0.265
        q = a + d * (t + 0.17) + UP * 0.265
        drop = g.uniform(0.09, 0.14)
        m.poly(mat, [p, q, q - UP * drop + n * 0.015, p - UP * drop - n * 0.01], out=n)
