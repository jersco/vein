"""The buildings of work and war: barracks, stable, archery range, market, lumber camp, quarry, mine, mill, storehouse,
the shrine and the farm's field."""
import numpy as np

import parts as P
import props as R
import nature as N
from mesh import Model, rng, unit, v, UP

PI = np.pi


def _tufts(m, g, half, seed, n=20, keep=None):
    for i in range(n):
        x, z = g.uniform(-half, half), g.uniform(-half, half)
        if keep is None or keep(x, z):
            R.tuft(m, v(x, 0, z), g.uniform(0.05, 0.09), seed * 70 + i)


def barracks(age):
    """3 by 3."""
    m = Model()
    seed = 500 + age
    g = rng(seed)
    cx, cz, wx, wz = -0.18, -0.55, 2.2, 0.95
    mat = {1: 'planks_dark', 2: 'fieldstone', 3: 'limestone'}[age]
    P.footing(m, cx, cz, wx, wz, 0.13, 'fieldstone_dark' if age < 3 else 'ashlar', seed)
    P.walls(m, cx, cz, wx, wz, 0.05, 0.62, mat)
    front, side = P.Face('+z', cx, cz, wx, wz), P.Face('+x', cx, cz, wx, wz)
    if age == 1:
        P.frame(m, cx, cz, wx, wz, 0.05, 0.62, 'logs', 0.07, 0.44, seed)
    else:
        P.quoins(m, cx, cz, wx, wz, 0.1, 0.62, 'rock_pale', seed)
    P.door(m, front, -0.5, 0.24, 0.38, arch=age > 1)
    for u in (-0.9, 0.0, 0.38, 0.76):
        P.window(m, front, u, 0.24, 0.11, 0.17, 'timber_dark' if age < 3 else 'rock_pale', None)
    P.window(m, side, 0.0, 0.24, 0.12, 0.17, 'timber_dark' if age < 3 else 'rock_pale', None)
    roof = {1: 'shingles', 2: 'tiles_dark', 3: 'slate'}[age]
    P.gable_roof(m, cx, cz, wx, wz, 0.62, 0.52, roof, 'x', 0.12, 0.07, seed + 1,
                 gable={1: 'planks', 2: 'plaster', 3: 'limestone'}[age], ridge='lead' if age == 3 else 'tiles_dark')
    for u in (-0.72, 0.6):
        P.shield(m, front.p(u, 0.52, 0.03), front.n, 0.07)
    # a squat tower at the right end
    tx, tz = cx + wx / 2 + 0.02, cz + 0.02
    if age == 1:
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('logs', v(tx + sx * 0.24, 0, tz + sz * 0.24), v(tx + sx * 0.22, 1.28, tz + sz * 0.22), 0.07)
        m.box('planks', v(tx, 1.0, tz), (0.56, 0.05, 0.56))
        for f in P.faces(tx, tz, 0.54, 0.54):
            m.box('planks', f.p(0, 1.1, -0.02), (0.54, 0.15, 0.03), yaw=f.yaw)
        P.hip_roof(m, tx, tz, 0.54, 0.54, 1.28, 0.34, 'shingles', 0.09, seed, ridge='timber')
        P.flag(m, (tx, 1.6, tz), 0.4, 0.34, 0.2, 0.25, 0.5)
    else:
        P.walls(m, tx, tz, 0.55, 0.55, 0.05, 1.24, mat)
        P.quoins(m, tx, tz, 0.55, 0.55, 0.1, 1.24, 'rock_pale', seed + 2)
        m.box('rock_pale', v(tx, 1.27, tz), (0.66, 0.07, 0.66))
        for f in P.faces(tx, tz, 0.64, 0.64):
            for u in (-0.22, 0.0, 0.22):
                m.box(mat, f.p(u, 1.38, -0.045), (0.11, 0.15, 0.09), yaw=f.yaw)
        P.window(m, P.Face('+z', tx, tz, 0.55, 0.55), 0.0, 0.86, 0.09, 0.18, 'rock_pale', None, cross=False)
        P.window(m, P.Face('+x', tx, tz, 0.55, 0.55), 0.0, 0.86, 0.09, 0.18, 'rock_pale', None, cross=False)
        P.banner(m, P.Face('+x', tx, tz, 0.55, 0.55), 0.0, 0.76, 0.2, 0.46)
        P.flag(m, (tx, 1.3, tz), 0.72, 0.42, 0.25, 0.25, 0.5)
    # the drill yard
    for x, z in ((-0.95, 0.55), (-0.35, 0.82)):
        m.beam('timber', v(x, 0, z), v(x, 0.42, z), 0.04)
        m.beam('timber', v(x - 0.12, 0.31, z + 0.02), v(x + 0.12, 0.33, z - 0.02), 0.028)
        m.lathe('hay', v(x, 0.17, z), [(0.04, 0), (0.07, 0.06), (0.058, 0.16), (0.02, 0.19)], 10, True, lumpy=0.1, seed=3)
        m.ball('sack', v(x, 0.43, z), 0.048, sides=9, rings=6)
    for x0, z0 in ((0.35, 0.28), (0.95, 0.5)):
        m.beam('timber_dark', v(x0 - 0.22, 0.21, z0), v(x0 + 0.22, 0.21, z0), 0.028)
        for s in (-1, 1):
            m.beam('timber_dark', v(x0 + s * 0.2, 0, z0 + 0.03), v(x0 + s * 0.2, 0.23, z0), 0.03)
        for i in range(5):
            x = x0 - 0.16 + i * 0.08
            m.beam('timber_pale', v(x, 0.0, z0 + 0.08), v(x + 0.015, 0.5, z0 - 0.02), 0.014)
            m.cone('steel', (x + 0.015, 0.49, z0 - 0.02), 0.018, 0.09, 6)
    R.barrel(m, (1.3, 0, -0.05))
    R.crate(m, (1.28, 0, 0.14), 0.12)
    P.flag(m, (-1.32, 0, 1.25), 0.82, 0.3, 0.19, 0.2, 1.4)
    R.fence(m, (-1.4, 0, 1.38), (0.1, 0, 1.38), seed=seed)
    R.fence(m, (-1.4, 0, 1.38), (-1.4, 0, 0.2), seed=seed + 1)
    R.fence(m, (0.75, 0, 1.38), (1.4, 0, 1.38), seed=seed + 2)
    _tufts(m, g, 1.45, seed)
    return m


def stable(age):
    """3 by 3."""
    from people import horse
    m = Model()
    seed = 600 + age
    g = rng(seed)
    cx, cz, wx, wz = -0.05, -0.68, 2.35, 0.9
    wall = {1: 'planks', 2: 'fieldstone', 3: 'limestone'}[age]
    roof = {1: 'thatch', 2: 'shingles', 3: 'tiles_dark'}[age]
    P.footing(m, cx, cz - wz * 0.3, wx, wz * 0.4, 0.1, seed=seed)
    P.walls(m, cx, cz - wz * 0.34, wx, wz * 0.3, 0.03, 0.66, wall)
    for s in (-1, 1):
        P.walls(m, cx + s * (wx / 2 - 0.06), cz, 0.12, wz, 0.03, 0.66, wall)
    for i in range(4):
        x = cx - wx / 2 + wx * i / 3
        x = np.clip(x, cx - wx / 2 + 0.06, cx + wx / 2 - 0.06)
        m.beam('timber_dark', v(x, 0, cz + wz / 2 - 0.04), v(x, 0.66, cz + wz / 2 - 0.04), 0.07)
        for s in (-1, 1):
            m.beam('timber', v(x, 0.46, cz + wz / 2 - 0.04), v(x + s * 0.16, 0.64, cz + wz / 2 - 0.04), 0.035)
    m.beam('timber_dark', v(cx - wx / 2, 0.65, cz + wz / 2 - 0.04), v(cx + wx / 2, 0.65, cz + wz / 2 - 0.04), 0.075)
    for i in range(3):
        x = cx - wx / 2 + wx * (i + 0.5) / 3
        m.box('void', v(x, 0.3, cz - wz * 0.17), (0.62, 0.52, 0.02))
        m.box('planks_dark', v(x - 0.32, 0.17, cz + 0.05), (0.03, 0.3, 0.55))
        R.stones(m, (x, 0, cz), 2, 0.2, 0.05, seed + i, 'hay')
    for i, (x, turn) in enumerate(((-0.82, -1.45), (0.74, -1.75))):
        horse(m, v(x, 0, cz + 0.22), turn, 0, ('hide', 'hide_dark')[i])
    P.gable_roof(m, cx, cz, wx, wz, 0.66, 0.5, roof, 'x', 0.14, 0.09, seed + 1,
                 gable='planks' if age < 3 else 'limestone', thatch=age == 1,
                 ridge='thatch_old' if age == 1 else 'tiles_dark')
    P.flag(m, (cx - wx / 2 - 0.02, 1.16, cz), 0.34, 0.32, 0.18, 0.25, 0.9)
    # the paddock, with a horse in it
    for a, b in (((-1.36, 0.18), (-1.36, 1.36)), ((-1.36, 1.36), (0.5, 1.36)), ((0.5, 1.36), (0.5, 0.2)), ((0.5, 0.2), (0.05, 0.2))):
        R.fence(m, (a[0], 0, a[1]), (b[0], 0, b[1]), 0.19, seed=seed + int(a[0] * 7) + 9)
    horse(m, v(-0.55, 0, 0.82), 0.5, 1, 'hide')
    m.box('planks_dark', v(-1.05, 0.06, 0.5), (0.16, 0.1, 0.46))
    m.box('glass', v(-1.05, 0.11, 0.5), (0.12, 0.01, 0.42))
    R.haystack(m, (0.98, 0, 0.35), 0.25, 0.42, seed)
    R.haystack(m, (1.22, 0, 0.72), 0.17, 0.3, seed + 1)
    R.cart(m, (0.92, 0, 1.08), 0.5, 'sack')
    R.barrel(m, (1.34, 0, -0.2), 0.07, 0.16)
    _tufts(m, g, 1.45, seed, 30)
    return m


def archery(age):
    """3 by 3."""
    m = Model()
    seed = 700 + age
    g = rng(seed)
    cx, cz, wx, wz = -0.65, -0.62, 1.2, 0.9
    wall = {1: 'planks', 2: 'plaster', 3: 'limestone'}[age]
    P.footing(m, cx, cz, wx, wz, 0.08, seed=seed)
    P.walls(m, cx, cz, wx, wz, 0.04, 0.56, wall)
    if age < 3:
        P.frame(m, cx, cz, wx, wz, 0.05, 0.56, 'timber_dark', 0.042, 0.3, seed)
    front = P.Face('+z', cx, cz, wx, wz)
    P.door(m, front, -0.2, 0.22, 0.36)
    P.window(m, front, 0.28, 0.2, 0.12, 0.14)
    P.gable_roof(m, cx, cz, wx, wz, 0.56, 0.48, {1: 'thatch', 2: 'tiles', 3: 'slate'}[age], 'x', 0.12, 0.08, seed,
                 gable=wall, thatch=age == 1)
    P.flag(m, (cx + 0.5, 0.9, cz), 0.5, 0.32, 0.2, 0.25, 0.4)
    # butts of straw with painted rings, along the far side
    for i, z in enumerate((-0.82, -0.14, 0.52)):
        x = 1.05
        for s in (-1, 1):
            m.beam('timber', v(x + 0.08, 0, z + s * 0.12), v(x, 0.42, z + s * 0.02), 0.03)
        for r, mat, off in ((0.17, 'hay', 0.0), (0.125, 'linen', 0.006), (0.08, 'own', 0.012), (0.035, 'gilt', 0.018)):
            ring = [v(x - 0.06 - off, 0.3 + np.sin(t) * r, z + np.cos(t) * r) for t in np.linspace(0, 2 * PI, 15)]
            for k in range(14):
                m.poly(mat, [v(x - 0.06 - off, 0.3, z), ring[k], ring[k + 1]], out=(-1, 0, 0))
                if off == 0:
                    m.poly('hay', [ring[k], ring[k] + v(0.07, 0, 0), ring[k + 1] + v(0.07, 0, 0), ring[k + 1]],
                           out=ring[k] - v(x - 0.06, 0.3, z))
    for i in range(3):
        x = 0.0 + i * 0.001
        z = -0.82 + i * 0.67
        m.box('planks_pale', v(-0.05, 0.012, z), (0.22, 0.02, 0.22), yaw=0.2)
        R.barrel(m, (-0.12, 0, z + 0.2), 0.042, 0.11)
        for k in range(4):
            m.beam('timber_pale', v(-0.12 + k * 0.012 - 0.02, 0.1, z + 0.2), v(-0.13 + k * 0.022 - 0.03, 0.27, z + 0.19 + k * 0.008), 0.007)
    for x0 in (-1.05, -0.62):
        m.beam('timber_dark', v(x0 - 0.17, 0.26, 0.05), v(x0 + 0.17, 0.26, 0.05), 0.025)
        for s in (-1, 1):
            m.beam('timber_dark', v(x0 + s * 0.16, 0, 0.05), v(x0 + s * 0.16, 0.29, 0.05), 0.028)
        for i in range(4):
            x = x0 - 0.12 + i * 0.08
            pts = [v(x + np.sin(t) * 0.035, 0.03 + t / PI * 0.34, 0.085) for t in np.linspace(0, PI, 6)]
            for a, b in zip(pts, pts[1:]):
                m.beam('timber', a, b, 0.012)
    R.haystack(m, (-1.08, 0, 0.88), 0.22, 0.36, seed)
    R.woodstack(m, (-0.3, 0, 1.05), 5, 3, PI / 2)
    R.fence(m, (-1.4, 0, 1.38), (1.4, 0, 1.38), seed=seed)
    R.fence(m, (1.4, 0, 1.38), (1.4, 0, -1.3), seed=seed + 1)
    _tufts(m, g, 1.4, seed, 30)
    return m


def _stall(m, at, yaw, goods, stripe, seed):
    q = Model()
    g = rng(seed, 61)
    for x in (-0.28, 0.28):
        q.beam('timber', v(x, 0, -0.2), v(x, 0.58, -0.2), 0.035)
        q.beam('timber', v(x, 0, 0.2), v(x, 0.44, 0.2), 0.035)
    q.box('planks_pale', v(0, 0.2, 0.08), (0.62, 0.035, 0.26))
    q.box('planks', v(0, 0.1, 0.19), (0.6, 0.18, 0.02))
    n = 7
    for i in range(n):
        x0, x1 = -0.34 + i * 0.68 / n, -0.34 + (i + 1) * 0.68 / n
        mat = stripe if i % 2 == 0 else 'linen'
        q.poly(mat, [v(x0, 0.6, -0.24), v(x1, 0.6, -0.24), v(x1, 0.45, 0.28), v(x0, 0.45, 0.28)], out=(0, 1, 0.3))
        q.poly(mat, [v(x0, 0.45, 0.28), v(x1, 0.45, 0.28), v((x0 + x1) / 2, 0.385, 0.29)], out=(0, 0, 1))
    for i in range(14):
        p = v(g.uniform(-0.26, 0.26), 0.235, g.uniform(-0.01, 0.17))
        if goods == 'fruit':
            q.ball(('tiles', 'gilt', 'leaves_tuft' if False else 'copper')[i % 3], p, 0.028, sides=7, rings=5)
        elif goods == 'pots':
            R.pot(q, p - v(0, 0.015, 0), 0.028, ('tiles', 'daub')[i % 2])
        else:
            q.box(('wool', 'own', 'linen', 'leather')[i % 4], p, (0.09, 0.035, 0.05), yaw=g.uniform(-0.4, 0.4))
    m.merge(q, at, yaw)


def market(age):
    """3 by 3."""
    m = Model()
    seed = 800 + age
    g = rng(seed)
    P.paving(m, 0.0, 0.0, 1.36, 1.36, seed, 0.024)
    # the market hall: an open roof on posts
    cx, cz, wx, wz = -0.38, -0.55, 1.45, 0.82
    post = 'timber_dark' if age < 3 else 'limestone'
    for i in range(4):
        x = cx - wx / 2 + wx * i / 3
        for s in (-1, 1):
            m.beam(post, v(x, 0, cz + s * wz / 2), v(x, 0.64, cz + s * wz / 2), 0.07 if age < 3 else 0.09)
            m.box('rock_pale', v(x, 0.04, cz + s * wz / 2), (0.13, 0.08, 0.13))
        if i < 3:
            for s in (-1, 1):
                for k in (0, 1):
                    a = x + k * wx / 3
                    m.beam(post, v(a, 0.45, cz + s * wz / 2), v(a + (0.16 if k == 0 else -0.16), 0.63, cz + s * wz / 2), 0.035)
    m.box(post, v(cx, 0.67, cz), (wx + 0.1, 0.07, wz + 0.1))
    P.hip_roof(m, cx, cz, wx, wz, 0.72, 0.56, {1: 'thatch', 2: 'tiles', 3: 'slate'}[age], 0.14, seed, finial='gilt')
    for i, x in enumerate((-0.65, -0.3, 0.1)):
        R.sack(m, (x, 0.02, cz + 0.05), 0.075, i)
    R.barrel(m, (cx + 0.55, 0.02, cz), 0.09, 0.22)
    R.crate(m, (cx + 0.34, 0.02, cz - 0.15), 0.17, 0.5)
    _stall(m, (0.85, 0.02, -0.5), 0.0, 'fruit', 'own', seed)
    _stall(m, (-0.72, 0.02, 0.45), 0.25, 'pots', 'leather', seed + 1)
    _stall(m, (0.28, 0.02, 0.62), -0.15, 'cloth', 'own', seed + 2)
    R.well(m, (0.95, 0.02, 0.45), 'shingles' if age < 3 else 'slate')
    R.cart(m, (-0.55, 0.02, 1.1), 2.8, 'sack')
    for x, z, k in ((1.2, -0.05, 0), (1.05, -0.02, 1), (-1.22, -0.1, 2), (-1.2, 0.1, 3), (1.15, 1.08, 4), (0.75, 1.18, 5)):
        (R.barrel if k % 2 else R.crate)(m, (x, 0.02, z))
    P.flag(m, (-1.28, 0, -1.26), 1.0, 0.36, 0.22, 0.2, 0.3)
    return m


def lumber(age):
    """2 by 2."""
    m = Model()
    seed = 900 + age
    g = rng(seed)
    cx, cz, wx, wz = -0.36, -0.42, 0.98, 0.72
    for x in (-wx / 2, 0.0, wx / 2):
        for s in (-1, 1):
            m.beam('logs', v(cx + x, 0, cz + s * wz / 2), v(cx + x, 0.46 if s > 0 else 0.56, cz + s * wz / 2), 0.065)
    m.box('planks', v(cx, 0.24, cz - wz / 2), (wx, 0.42, 0.035))
    P.slope(m, {1: 'thatch', 2: 'shingles', 3: 'tiles_dark'}[age], v(cx - wx / 2 - 0.12, 0.44, cz + wz / 2 + 0.14),
            v(cx + wx / 2 + 0.12, 0.44, cz + wz / 2 + 0.14), v(cx - wx / 2 - 0.12, 0.72, cz - wz / 2 - 0.06),
            v(cx + wx / 2 + 0.12, 0.72, cz - wz / 2 - 0.06), seed=seed, lift=0.03, thick=0.035, ragged=0.03 if age == 1 else 0)
    R.log_pile(m, (cx, 0, cz + 0.04), 0.82, 2, 0.052, (1, 0, 0), seed)
    R.log_pile(m, (0.45, 0, -0.5), 0.66, 3, 0.056, (0, 0, 1), seed + 1)
    R.log_pile(m, (-0.52, 0, 0.62), 0.6, 2, 0.05, (1, 0, 0.12), seed + 2)
    for i, (x, z) in enumerate(((0.62, 0.34), (0.24, 0.72), (0.74, 0.74))):
        m.merge(N.stump(i), (x, 0, z))
    # a log on the saw horse, and the axe in the block
    for x in (0.0, 0.3):
        for s in (-1, 1):
            m.beam('timber_pale', v(x + 0.0, 0, 0.3 + s * 0.09), v(x, 0.17, 0.3 - s * 0.045), 0.026)
    R.log(m, v(-0.14, 0.17, 0.3), v(0.46, 0.17, 0.3), 0.05)
    m.beam('timber_pale', v(0.24, 0.1, 0.71), v(0.34, 0.27, 0.68), 0.02)
    m.box('steel', v(0.24, 0.115, 0.71), (0.075, 0.05, 0.022), yaw=0.3)
    R.woodstack(m, (0.78, 0, -0.06), 5, 3, 0.0)
    P.flag(m, (cx - wx / 2, 0.56, cz - wz / 2), 0.34, 0.26, 0.16, 0.25, 0.2)
    for i in range(80):
        m.box('timber_pale', v(g.uniform(-0.1, 0.8), 0.006, g.uniform(0.1, 0.9)), (g.uniform(0.012, 0.035), 0.008, 0.012), yaw=g.uniform(0, 3))
    _tufts(m, g, 0.95, seed, 14)
    return m


def quarry(age):
    """2 by 2."""
    m = Model()
    seed = 1000 + age
    g = rng(seed)
    # the cut face at the back: ledges of stone
    for row, (z, h, n) in enumerate(((-0.72, 0.62, 5), (-0.5, 0.4, 4), (-0.3, 0.2, 3))):
        x = -0.85 + row * 0.12
        for i in range(n):
            w = g.uniform(0.26, 0.38)
            m.box('rock_pale' if (i + row) % 3 else 'rock', v(x + w / 2, h / 2 * g.uniform(0.85, 1.1), z + g.uniform(-0.04, 0.04)),
                  (w * 0.98, h * g.uniform(0.85, 1.1), 0.25), yaw=g.uniform(-0.12, 0.12), jitter=0.035, seed=seed + row * 9 + i)
            x += w
    for i, (x, y, z) in enumerate(((-0.62, 0.08, 0.38), (-0.4, 0.08, 0.4), (-0.51, 0.23, 0.39), (-0.66, 0.08, 0.6),
                                   (0.05, 0.08, 0.66), (0.28, 0.08, 0.62))):
        m.box('limestone', v(x, y, z), (0.2, 0.15, 0.17), yaw=g.uniform(-0.15, 0.15), jitter=0.01, seed=seed + 40 + i,
              offset=(g.random(), g.random()))
    for i, (x, z) in enumerate(((0.62, -0.28), (-0.82, -0.05), (0.7, 0.62))):
        m.rock('rock_pale', v(x, 0.05, z), 0.15, 0.12, 0.14, seed + 60 + i)
    R.stones(m, (0.1, 0, 0.1), 40, 0.7, 0.028, seed, 'rock_pale')
    # the crane: a mast, a jib, stays, and a block on its rope
    foot = v(0.3, 0, -0.1)
    for s in (-1, 1):
        m.beam('timber_dark', foot + v(s * 0.22, 0, s * 0.12), foot + v(0, 0.62, 0), 0.045)
    m.beam('timber_dark', foot + v(-0.1, 0, -0.22), foot + v(0, 0.62, 0), 0.045)
    m.beam('timber', foot, foot + v(0, 1.3, 0), 0.06)
    tip = foot + v(0.36, 1.12, 0.36)
    m.beam('timber', foot + v(-0.14, 1.04, -0.14), tip, 0.045)
    m.beam('leather', foot + v(0, 1.3, 0), tip, 0.01)
    m.beam('leather', foot + v(0, 1.3, 0), foot + v(-0.14, 1.04, -0.14), 0.01)
    m.beam('leather', tip, tip - v(0, 0.66, 0), 0.01)
    m.box('limestone', tip - v(0, 0.74, 0), (0.19, 0.15, 0.17), yaw=0.3, jitter=0.008, seed=5)
    R.wheel(m, foot + v(0.02, 0.26, 0.16), 0.19, (0, 0, 1), 'timber_pale', 8)
    P.flag(m, foot + v(0, 1.3, 0), 0.24, 0.24, 0.14, -0.8, 0.2)
    R.cart(m, (0.55, 0, 0.3), -0.5, 'stone')
    R.barrel(m, (-0.84, 0, 0.28), 0.06, 0.15)
    _tufts(m, g, 0.95, seed, 16, lambda x, z: abs(x) > 0.5 or z > 0.7)
    return m


def mine(age):
    """2 by 2."""
    m = Model()
    seed = 1100 + age
    g = rng(seed)
    for i, (x, y, z, r, h) in enumerate(((-0.2, 0.2, -0.52, 0.5, 0.55), (0.38, 0.16, -0.42, 0.34, 0.4), (-0.66, 0.12, -0.2, 0.26, 0.3),
                                         (0.1, 0.5, -0.62, 0.32, 0.3), (0.68, 0.08, -0.1, 0.2, 0.2))):
        m.rock('rock_brown' if i % 2 == 0 else 'rock', v(x, y, z), r, h, r * 0.82, seed + i, 0.24, 3)
    # the adit: timbers round a dark mouth
    ax, az = -0.08, -0.08
    m.box('void', v(ax, 0.2, az - 0.04), (0.34, 0.4, 0.1))
    for s in (-1, 1):
        m.beam('logs', v(ax + s * 0.2, 0, az + 0.03), v(ax + s * 0.18, 0.44, az + 0.02), 0.075)
    m.beam('logs', v(ax - 0.27, 0.46, az + 0.03), v(ax + 0.27, 0.46, az + 0.03), 0.085)
    P.slope(m, 'shingles', v(ax - 0.3, 0.48, az + 0.2), v(ax + 0.3, 0.48, az + 0.2), v(ax - 0.3, 0.64, az - 0.08),
            v(ax + 0.3, 0.64, az - 0.08), courses=3, lift=0.015, thick=0.018)
    for s in (-1, 1):
        m.beam('iron', v(ax + s * 0.08, 0.014, az), v(ax + s * 0.08 + 0.26, 0.014, az + 0.82), 0.018)
    for i in range(7):
        t = i / 6
        m.beam('timber_dark', v(ax - 0.13 + 0.26 * t, 0.006, az + 0.82 * t), v(ax + 0.13 + 0.26 * t, 0.006, az + 0.82 * t - 0.03), 0.03, 0.012)
    cx, cz = ax + 0.17, az + 0.54
    m.box('planks_dark', v(cx, 0.13, cz), (0.2, 0.13, 0.24), yaw=0.3)
    for s in (-1, 1):
        for k in (-1, 1):
            R.wheel(m, v(cx + s * 0.11, 0.06, cz + k * 0.08 + s * -0.03), 0.045, (1, 0, -0.3), 'iron', 4)
    for i in range(16):
        m.rock('gold' if i % 2 else 'rock_brown', v(cx + g.uniform(-0.07, 0.07), 0.2 + g.uniform(0, 0.03), cz + g.uniform(-0.08, 0.08)),
               0.03, 0.028, 0.03, seed + 30 + i, 0.3, 2)
    for i in range(34):
        r = g.uniform(0, 0.19)
        t = g.uniform(0, 2 * PI)
        m.rock('gold' if i % 3 else 'rock_brown', v(0.6 + np.cos(t) * r, 0.12 * (1 - r / 0.2), 0.45 + np.sin(t) * r), 0.038, 0.032, 0.038, seed + 80 + i, 0.3, 2)
    R.cart(m, (-0.6, 0, 0.52), 0.4, 'sack')
    R.barrel(m, (-0.78, 0, 0.16), 0.065, 0.16)
    P.flag(m, (-0.55, 0.3, -0.32), 0.62, 0.28, 0.17, 0.25, 1.1)
    _tufts(m, g, 0.95, seed, 16, lambda x, z: z > 0.0)
    return m


def mill(age, turn=0.0):
    """2 by 2: a windmill."""
    m = Model()
    seed = 1200 + age
    g = rng(seed)
    cz = -0.15
    wall = {1: 'planks', 2: 'plaster_white', 3: 'limestone'}[age]
    m.lathe('fieldstone', v(0, 0, cz), [(0.56, 0), (0.5, 0.34), (0.47, 0.36)], 12, False)
    m.lathe(wall, v(0, 0, cz), [(0.46, 0.34), (0.34, 1.34)], 8, False, PI / 8)
    if age == 1:
        for i in range(8):
            a = PI / 8 + i * PI / 4
            m.beam('timber_dark', v(np.cos(a) * 0.465, 0.34, cz + np.sin(a) * 0.465), v(np.cos(a) * 0.345, 1.34, cz + np.sin(a) * 0.345), 0.035)
    m.lathe('timber_dark', v(0, 1.33, cz), [(0.36, 0), (0.38, 0.07)], 8, False, PI / 8)
    m.lathe({1: 'thatch', 2: 'shingles', 3: 'slate'}[age], v(0, 1.39, cz), [(0.45, 0), (0.3, 0.22), (0.0, 0.58)], 10, False, PI / 10)
    P.flag(m, v(0, 1.95, cz), 0.26, 0.24, 0.15)
    # door and windows on the two faces seen
    for yaw, y, h in ((PI / 2, 0.02, 0.3),):
        f = P.Face('+z', 0, cz, 0.6, 0.98)
        P.door(m, f, 0.0, 0.2, 0.3, step='rock_pale')
    for a, y, r in ((PI * 0.25, 0.72, 0.41), (PI * 0.5, 1.02, 0.37), (0.0, 0.62, 0.42)):
        n = v(np.cos(a), 0, np.sin(a))
        p = v(0, y, cz) + n * r
        m.box('void', p, (0.04, 0.12, 0.09), yaw=-a)
        m.box('window', p + n * 0.015, (0.02, 0.09, 0.06), yaw=-a)
        m.box('timber_dark', p - v(0, 0.07, 0) + n * 0.022, (0.04, 0.02, 0.13), yaw=-a)
    # the sails, on an axle toward the eye
    n = unit(v(0.45, 0, 1.0))
    a = unit(np.cross(UP, n))
    hub = v(0, 1.36, cz) + n * 0.5
    m.capsule('timber_dark', v(0, 1.36, cz) + n * 0.28, hub + n * 0.03, 0.045)
    for k in range(4):
        t = turn + PI / 4 + k * PI / 2
        d = a * np.cos(t) + UP * np.sin(t)
        s = a * -np.sin(t) + UP * np.cos(t)
        m.beam('timber_pale', hub, hub + d * 0.86, 0.032, up=n)
        for i in range(6):
            r = 0.2 + i * 0.128
            m.beam('timber', hub + d * r + n * 0.01, hub + d * r + s * 0.19 + n * 0.01, 0.012, up=n)
        m.beam('timber', hub + d * 0.2 + s * 0.19, hub + d * 0.85 + s * 0.19, 0.014, up=n)
        m.poly('canvas', [hub + d * 0.22 + s * 0.02, hub + d * 0.82 + s * 0.02, hub + d * 0.82 + s * 0.18, hub + d * 0.22 + s * 0.18], out=n)
    for i, (x, z) in enumerate(((0.62, 0.3), (0.74, 0.14), (0.56, 0.48), (-0.6, 0.42))):
        R.sack(m, (x, 0, z), 0.07, i)
    R.barrel(m, (-0.74, 0, 0.22))
    R.cart(m, (0.3, 0, 0.72), 0.2, 'sack')
    R.fence(m, (-0.92, 0, -0.4), (-0.92, 0, 0.9), seed=seed)
    R.fence(m, (-0.92, 0, 0.9), (-0.3, 0, 0.9), seed=seed + 1)
    _tufts(m, g, 0.95, seed, 20)
    return m


def storehouse(age):
    """2 by 2."""
    m = Model()
    seed = 1300 + age
    g = rng(seed)
    cx, cz, wx, wz = -0.14, -0.28, 1.12, 0.92
    wall = {1: 'planks', 2: 'planks_pale', 3: 'limestone'}[age]
    base = 0.14 if age < 3 else 0.05
    if age < 3:
        for x in (-wx / 2 + 0.06, 0, wx / 2 - 0.06):
            for z in (-wz / 2 + 0.06, wz / 2 - 0.06):
                m.lathe('rock_pale', v(cx + x, 0, cz + z), [(0.07, 0), (0.045, 0.1), (0.085, 0.14)], 8, False)
    else:
        P.footing(m, cx, cz, wx, wz, 0.1, 'ashlar', seed)
    P.walls(m, cx, cz, wx, wz, base, 0.66, wall)
    P.frame(m, cx, cz, wx, wz, base, 0.66, 'timber_dark', 0.048, 0.56, seed, braces=age < 3) if age < 3 else P.quoins(m, cx, cz, wx, wz, 0.1, 0.66, 'ashlar', seed)
    front, side = P.Face('+z', cx, cz, wx, wz), P.Face('+x', cx, cz, wx, wz)
    P.door(m, front, -0.08, 0.38, 0.42, y=base, step=None)
    m.beam('timber_dark', front.p(-0.08, base + 0.02, 0.026), front.p(-0.08, base + 0.42, 0.026), 0.02)
    m.box('planks_dark', front.p(-0.08, base / 2, 0.14), (0.46, 0.02, 0.3), yaw=0.0)
    P.window(m, side, 0.0, 0.34, 0.12, 0.12, shutters=None)
    P.gable_roof(m, cx, cz, wx, wz, 0.66, 0.6, {1: 'thatch', 2: 'thatch_old', 3: 'tiles'}[age], 'z' if age == 2 else 'x', 0.13, 0.1, seed,
                 gable=wall, thatch=age < 3, ridge='tiles_dark' if age == 3 else 'thatch')
    P.banner(m, side, -0.28, 0.58, 0.13, 0.3)
    for i, (x, z) in enumerate(((0.62, 0.02), (0.74, 0.2), (0.56, 0.24), (0.68, 0.42))):
        R.sack(m, (x, 0, z), 0.08 - i * 0.006, i + 2)
    R.barrel(m, (0.68, 0, -0.5), 0.09, 0.21)
    R.barrel(m, (0.68, 0, -0.28), 0.08, 0.19)
    R.crate(m, (-0.66, 0, 0.42), 0.17, 0.3)
    R.crate(m, (-0.46, 0, 0.5), 0.13, -0.2)
    R.crate(m, (-0.62, 0.17, 0.43), 0.11, 0.6)
    R.cart(m, (0.18, 0, 0.7), 0.1, 'logs')
    _tufts(m, g, 0.95, seed, 18)
    return m


def shrine(age=2):
    """3 by 3: a ring of standing stones about a gilded needle, with a fire that burns through the night."""
    m = Model()
    g = rng(1400)
    m.lathe('cobble', v(0, 0, 0), [(1.3, 0.0), (1.28, 0.03), (0.0, 0.035)], 24, False)
    m.lathe('fieldstone', v(0, 0.02, 0), [(0.7, 0), (0.66, 0.1), (0.0, 0.11)], 16, False)
    m.lathe('ashlar', v(0, 0.12, 0), [(0.44, 0), (0.42, 0.09), (0.0, 0.1)], 16, False)
    m.lathe('limestone', v(0, 0.2, 0), [(0.17, 0), (0.1, 1.38)], 4, False, PI / 4)
    m.lathe('gilt', v(0, 1.58, 0), [(0.12, 0), (0.0, 0.24)], 4, False, PI / 4)
    for y in (0.5, 0.92):
        m.lathe('gilt', v(0, y, 0), [(0.16 - y * 0.035, 0), (0.158 - y * 0.035, 0.05)], 4, False, PI / 4)
    for i in range(9):
        a = i * 2 * PI / 9 + 0.35
        h = g.uniform(0.42, 0.66)
        m.box('rock' if i % 2 else 'rock_pale', v(1.05 * np.cos(a), h / 2, 1.05 * np.sin(a)), (0.19, h, 0.13), yaw=-a + PI / 2,
              jitter=0.028, seed=i + 90)
    P.flag(m, (-0.68, 0.05, 0.68), 1.25, 0.46, 0.34, 0.2, 0.8)
    for x, z in ((0.55, 0.5),):
        for k in range(3):
            a = k * 2 * PI / 3
            m.beam('iron', v(x + np.cos(a) * 0.09, 0.02, z + np.sin(a) * 0.09), v(x, 0.24, z), 0.022)
        m.lathe('iron', v(x, 0.23, z), [(0.04, 0), (0.12, 0.07), (0.13, 0.09)], 10, False)
        for k in range(9):
            a = k * 2 * PI / 9
            r = 0.06 * (k % 3) / 2
            m.cone('fire' if k % 2 else 'flame', (x + np.cos(a) * r, 0.3, z + np.sin(a) * r), 0.045, 0.1 + 0.07 * g.random(), 7)
    for i in range(34):
        x, z = g.uniform(-1.45, 1.45), g.uniform(-1.45, 1.45)
        if x * x + z * z > 1.5:
            R.tuft(m, v(x, 0, z), g.uniform(0.06, 0.11), 1400 + i)
    return m


def farm(stage):
    """3 by 3: a field of furrows. Stage 0 ploughed, 1 sprouting, 2 green, 3 ripe."""
    m = Model()
    seed = 1500 + stage
    g = rng(1500)
    half = 1.36
    rows = 11
    for i in range(rows):
        z = -half + 0.08 + i * (2 * half - 0.16) / (rows - 1)
        n = 14
        for k in range(n):
            x0, x1 = -half + k * 2 * half / n, -half + (k + 1) * 2 * half / n
            wob = lambda x: 0.012 * np.sin(x * 7 + i)
            top = 0.045
            a, b = v(x0, 0.002, z - 0.09 + wob(x0)), v(x1, 0.002, z - 0.09 + wob(x1))
            c, d = v(x1, top, z + wob(x1)), v(x0, top, z + wob(x0))
            e, f = v(x1, 0.002, z + 0.09 + wob(x1)), v(x0, 0.002, z + 0.09 + wob(x0))
            m.poly('furrow', [a, b, c, d], out=(0, 1, -0.4))
            m.poly('soil', [d, c, e, f], out=(0, 1, 0.4))
        if stage:
            count = {1: 22, 2: 30, 3: 34}[stage]
            for k in range(count):
                x = -half + 0.08 + k * (2 * half - 0.16) / (count - 1) + g.uniform(-0.02, 0.02)
                mat, size = {1: ('sprouts', 0.08), 2: ('wheat_green', 0.16), 3: ('wheat', 0.21)}[stage]
                size *= g.uniform(0.85, 1.15)
                turn = g.uniform(-0.3, 0.3)
                for a in (turn, turn + PI / 2):
                    m.card(mat, (x, 0.03 + size * 0.45, z + g.uniform(-0.02, 0.02)), size * 1.1, size, (np.cos(a), 0, np.sin(a)), shade=(0.1, 1, 0.35))
    for a, b in (((-1.45, -1.45), (1.45, -1.45)), ((-1.45, -1.45), (-1.45, 1.45)), ((1.45, -1.45), (1.45, 0.3))):
        R.fence(m, (a[0], 0, a[1]), (b[0], 0, b[1]), 0.13, seed=seed + int(a[0] * 3 + b[1] * 5) + 20)
    # a scarecrow
    m.beam('timber_pale', v(0.55, 0, -0.45), v(0.55, 0.44, -0.45), 0.026)
    m.beam('timber_pale', v(0.4, 0.34, -0.45), v(0.7, 0.33, -0.45), 0.02)
    m.lathe('wool_dark', v(0.55, 0.19, -0.45), [(0.07, 0), (0.05, 0.14), (0.02, 0.18)], 8)
    m.ball('sack', v(0.55, 0.46, -0.45), 0.05)
    m.cone('hay', (0.55, 0.49, -0.45), 0.09, 0.07, 10)
    if stage == 3:
        for i, (x, z) in enumerate(((-1.2, 1.3), (-0.95, 1.36), (-0.68, 1.3))):
            R.haystack(m, (x, 0, z), 0.09, 0.17, i)
    _tufts(m, g, 1.55, seed, 30, lambda x, z: max(abs(x), abs(z)) > 1.42)
    return m
