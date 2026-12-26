"""The town wall, a piece to a tile: a palisade of sharpened logs, later a stone wall with a walk on top; square
towers at the corners and a gatehouse in the middle of each side. `along` is 'x' or 'z', the way the wall runs."""
import numpy as np

import parts as P
import props as R
from mesh import Model, rng, unit, v, UP

PI = np.pi
# How the pieces are numbered, as the game chooses them.
KINDS = ['straight_x', 'straight_z', 'corner', 'gate_x', 'gate_z']


def _stake(m, x, z, h, r, seed, mat='logs'):
    g = rng(seed)
    top = h * g.uniform(0.93, 1.08)
    lean = v(g.uniform(-0.012, 0.012), 0, g.uniform(-0.012, 0.012))
    m.cylinder(mat, (x, -0.02, z), r * g.uniform(0.9, 1.06), top, 7, top=False)
    m.cone('timber_pale', v(x, top - 0.02, z), r * 0.98, 0.09, 7)


def _palisade_run(m, a, b, h=0.6, seed=3):
    """Stakes from x=a to x=b along the x axis, with a plank walk behind (on the -z side)."""
    r = 0.052
    n = max(1, int(round((b - a) / (r * 1.85))))
    step = (b - a) / n
    for i in range(n):
        _stake(m, a + step * (i + 0.5), 0.02, h, step * 0.53, seed * 50 + i)
    for y in (h * 0.3, h * 0.72):
        m.beam('timber_dark', v(a, y, 0.075), v(b, y, 0.075), 0.035, 0.022)
    m.box('planks', v((a + b) / 2, h * 0.62, -0.12), (b - a, 0.03, 0.17))
    for x in np.arange(a + 0.12, b, 0.34):
        m.beam('timber', v(x, 0, -0.18), v(x, h * 0.62, -0.18), 0.036)
        m.beam('timber', v(x, h * 0.28, -0.18), v(x, h * 0.6, -0.04), 0.022)


def _stone_run(m, a, b, h=0.74, thick=0.36, seed=5):
    g = rng(seed)
    mid, long = (a + b) / 2, b - a
    m.box('fieldstone', v(mid, h / 2, 0), (long, h, thick), skip=('-y',), offset=(a * 0.7, 0))
    m.box('fieldstone_dark', v(mid, 0.07, 0), (long, 0.14, thick + 0.07), skip=('-y',), offset=(a * 0.7, 0.3))
    m.box('rock_pale', v(mid, h + 0.012, 0), (long, 0.035, thick + 0.05))
    m.box('cobble', v(mid, h + 0.033, 0), (long, 0.01, thick - 0.12))
    # merlons along both edges, the outer (+z) ones higher
    count = max(1, int(round(long / 0.2)))
    step = long / count
    for i in range(count):
        x = a + step * (i + 0.5)
        for z, high in ((thick / 2 - 0.026, 0.14), (-thick / 2 + 0.026, 0.07)):
            m.box('ashlar', v(x, h + 0.028 + high / 2, z), (step * 0.56, high, 0.085), jitter=0.005,
                  seed=seed * 9 + i + int(z * 100), offset=(g.random(), g.random()), skip=('-y',))
            m.box('rock_pale', v(x, h + 0.036 + high, z), (step * 0.6, 0.02, 0.1))
    for x in np.arange(a + 0.25, b, 0.5):
        m.box('void', v(x, h * 0.55, thick / 2 + 0.002), (0.024, 0.12, 0.006))


def straight(age, seed=3):
    m = Model()
    if age == 1:
        _palisade_run(m, -0.5, 0.5, seed=seed)
    else:
        _stone_run(m, -0.5, 0.5, seed=seed)
    g = rng(seed, 3)
    for i in range(7):
        R.tuft(m, (g.uniform(-0.5, 0.5), 0, g.choice([-1, 1]) * g.uniform(0.22, 0.34)), g.uniform(0.05, 0.08), seed * 7 + i)
    return m


def _wood_tower(m, at, w, h, seed, flag=True):
    """A square watch platform on posts, boarded, under a thatch."""
    x, y, z = at
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam('logs', v(x + sx * w * 0.46, 0, z + sz * w * 0.46), v(x + sx * w * 0.38, h + 0.34, z + sz * w * 0.38), 0.07)
    m.box('planks_dark', v(x, h * 0.42, z), (w * 0.74, h * 0.84, w * 0.74), skip=('-y',), turn=True)
    m.box('planks', v(x, h, z), (w * 1.08, 0.04, w * 1.08))
    for d, wide in ((v(0, 0, 1), (w * 1.08, 0.13, 0.025)), (v(1, 0, 0), (0.025, 0.13, w * 1.08)),
                    (v(0, 0, -1), (w * 1.08, 0.13, 0.025)), (v(-1, 0, 0), (0.025, 0.13, w * 1.08))):
        m.box('planks', v(x, h + 0.085, z) + d * w * 0.53, wide, turn=True)
    P.hip_roof(m, x, z, w * 0.92, w * 0.92, h + 0.34, 0.3, 'thatch', 0.1, seed, ridge='timber')
    for f in P.faces(x, z, w * 0.74, w * 0.74, ('+x', '+z')):
        m.box('void', f.p(0, h * 0.6, 0.006), (0.04, 0.1, 0.01), yaw=f.yaw)


def corner(age, seed=8):
    m = Model()
    if age == 1:
        _wood_tower(m, (0, 0, 0), 0.62, 0.78, seed)
        P.flag(m, v(0, 1.36, 0), 0.34, 0.26, 0.14, phase=1.0)
        return m
    w, h = 0.74, 1.12
    m.box('fieldstone_dark', v(0, 0.09, 0), (w + 0.09, 0.18, w + 0.09), skip=('-y',))
    m.box('fieldstone', v(0, h / 2, 0), (w, h, w), skip=('-y',))
    P.quoins(m, 0, 0, w, w, 0.19, h - 0.02, 'ashlar', seed)
    m.box('rock_pale', v(0, h + 0.02, 0), (w + 0.1, 0.05, w + 0.1))
    m.box('cobble', v(0, h + 0.05, 0), (w - 0.14, 0.012, w - 0.14))
    for f in P.faces(0, 0, w + 0.1, w + 0.1):
        for u in (-w * 0.38, 0.0, w * 0.38):
            m.box('ashlar', f.p(u, h + 0.12, -0.04), (0.13, 0.15, 0.08), yaw=f.yaw, jitter=0.005, seed=int(u * 71) + 90)
            m.box('rock_pale', f.p(u, h + 0.205, -0.04), (0.145, 0.022, 0.095), yaw=f.yaw)
    for f in P.faces(0, 0, w, w, ('+x', '+z')):
        for y in (0.42, 0.82):
            m.box('void', f.p(0, y, 0.008), (0.035, 0.14, 0.012), yaw=f.yaw)
            m.box('rock_pale', f.p(0, y - 0.085, 0.012), (0.075, 0.022, 0.03), yaw=f.yaw)
    P.flag(m, v(0, h + 0.05, 0), 0.62, 0.3, 0.18, phase=2.0)
    return m


def _turned(piece):
    """A piece made along x, turned to run along z with its outer face to +x."""
    m = Model()
    m.merge(piece, (0, 0, 0), PI / 2)
    return m


def gate(age, seed=12):
    """Along x, the way through along z."""
    m = Model()
    if age == 1:
        for s in (-1, 1):
            for x in (0.3, 0.45):
                _stake(m, s * x, 0.02, 0.74, 0.07, seed + int(x * 10) + s)
            m.beam('logs', v(s * 0.24, 0, 0.0), v(s * 0.24, 0.92, 0.0), 0.11)
        m.beam('timber_dark', v(-0.34, 0.66, 0), v(0.34, 0.66, 0), 0.09)
        P.gable_roof(m, 0, 0, 0.62, 0.34, 0.9, 0.2, 'thatch', 'x', 0.1, 0.06, seed, gable='planks', thatch=True)
        m.box('planks', v(0, 0.8, 0), (0.48, 0.2, 0.08), turn=True)
        for s in (-1, 1):
            m.box('planks_dark', v(s * 0.11, 0.3, 0.02), (0.2, 0.56, 0.04), turn=True)
            for y in (0.14, 0.45):
                m.box('iron', v(s * 0.11, y, 0.045), (0.18, 0.02, 0.008))
        P.banner(m, P.Face('+z', 0, 0, 0.6, 0.1), 0.0, 0.9, 0.14, 0.2)
        return m
    h = 1.06
    for s in (-1, 1):
        cx = s * 0.34
        m.box('fieldstone_dark', v(cx, 0.08, 0), (0.36, 0.16, 0.66), skip=('-y',))
        m.box('fieldstone', v(cx, h / 2, 0), (0.31, h, 0.6), skip=('-y',), offset=(s * 0.4, 0))
        P.quoins(m, cx, 0, 0.31, 0.6, 0.17, h - 0.02, 'ashlar', seed + s)
        P.hip_roof(m, cx, 0, 0.34, 0.6, h + 0.05, 0.3, 'tiles', 0.05, seed + s + 3, finial='gilt')
        m.box('rock_pale', v(cx, h + 0.022, 0), (0.37, 0.045, 0.66))
        m.box('void', v(cx, 0.72, 0.308), (0.035, 0.15, 0.01))
    m.box('fieldstone', v(0, 0.86, 0), (0.38, 0.2, 0.42), offset=(0.5, 0.2))
    m.box('void', v(0, 0.38, -0.02), (0.38, 0.76, 0.34))
    for i in range(7):
        a0, a1 = PI * i / 7, PI * (i + 1) / 7
        p = lambda a: v(-np.cos(a) * 0.19, 0.56 + np.sin(a) * 0.17, 0.215)
        m.beam('ashlar', p(a0), p(a1), 0.07, 0.05, up=(0, 0, 1))
        m.poly('planks_dark', [v(0, 0.56, 0.16), p(a0) - v(0, 0.02, 0.055), p(a1) - v(0, 0.02, 0.055)], out=(0, 0, 1))
    m.box('planks_dark', v(0, 0.28, 0.16), (0.36, 0.56, 0.02), turn=True)
    for y in (0.14, 0.42):
        m.box('iron', v(0, y, 0.175), (0.35, 0.022, 0.008))
    for i in range(4):
        x = -0.12 + i * 0.08
        m.box('ashlar', v(x, 1.0, 0.18), (0.05, 0.09, 0.07), jitter=0.004, seed=40 + i)
    for s in (-1, 1):
        P.banner(m, P.Face('+z', s * 0.34, 0, 0.31, 0.6), 0.0, 0.62, 0.15, 0.34)
    P.flag(m, v(0, 0.96, 0), 0.5, 0.24, 0.15, phase=0.5)
    return m


def piece(age, n):
    """Piece `n` of `KINDS`."""
    kind = KINDS[n]
    if kind == 'straight_x':
        return straight(age, 3)
    if kind == 'straight_z':
        return _turned(straight(age, 5))
    if kind == 'corner':
        return corner(age)
    if kind == 'gate_x':
        return gate(age)
    return _turned(gate(age, 17))
