"""Houses, the town hall, the tower and the temple, in the looks of the three ages: wood and thatch, stone and tile,
and the grand town of pale stone and slate. A model stands with the middle of its footprint at 0, 0."""
import numpy as np

import parts as P
import props as R
from mesh import Model, rng, unit, v, UP

PI = np.pi


def _cottage(m, cx, cz, wx, wz, variant, seed):
    """Age 1: daub between heavy posts under a deep thatch."""
    P.footing(m, cx, cz, wx, wz, 0.07, seed=seed)
    wall = ('daub', 'plaster_ochre', 'daub')[variant % 3]
    P.walls(m, cx, cz, wx, wz, 0.04, 0.46, wall)
    P.frame(m, cx, cz, wx, wz, 0.05, 0.46, 'timber', 0.045, 0.34, seed)
    front = P.Face('+z', cx, cz, wx, wz)
    side = P.Face('+x', cx, cz, wx, wz)
    P.door(m, front, -wx * 0.18, 0.2, 0.34, iron=False)
    P.window(m, front, wx * 0.24, 0.18, 0.11, 0.12, shutters='planks_dark', sill='timber')
    P.window(m, side, 0.05, 0.18, 0.11, 0.12, shutters=None, sill='timber')
    P.banner(m, front, wx * 0.02, 0.42, 0.09, 0.22)
    P.gable_roof(m, cx, cz, wx, wz, 0.44, 0.52, 'thatch' if variant != 2 else 'thatch_old', 'x', 0.15, 0.1,
                 seed + 1, gable=wall, thatch=True)
    P.chimney(m, (cx - wx * 0.3, 0.6, cz - wz * 0.12), 0.46, 'fieldstone_dark', 0.11)


def _townhouse(m, cx, cz, wx, wz, variant, seed):
    """Age 2: a stone ground floor, a framed upper one jutting over it, and a tiled roof."""
    P.footing(m, cx, cz, wx, wz, 0.07, seed=seed)
    P.walls(m, cx, cz, wx, wz, 0.04, 0.40, 'fieldstone')
    P.quoins(m, cx, cz, wx, wz, 0.06, 0.40, 'rock_pale', seed)
    ux, uz = wx + 0.09, wz + 0.09
    tone = ('plaster', 'plaster_white', 'plaster_rose')[variant % 3]
    for i in range(6):
        x = cx - wx / 2 + wx * (i + 0.5) / 6
        m.beam('timber_dark', v(x, 0.385, cz - uz / 2 - 0.02), v(x, 0.385, cz + uz / 2 + 0.02), 0.04)
    P.walls(m, cx, cz, ux, uz, 0.41, 0.74, tone)
    P.frame(m, cx, cz, ux, uz, 0.41, 0.74, 'timber_dark', 0.038, 0.27, seed + 2)
    front = P.Face('+z', cx, cz, wx, wz)
    side = P.Face('+x', cx, cz, wx, wz)
    upper = P.Face('+z', cx, cz, ux, uz)
    upper_side = P.Face('+x', cx, cz, ux, uz)
    P.door(m, front, -wx * 0.2, 0.19, 0.29, arch=True)
    P.window(m, front, wx * 0.23, 0.16, 0.12, 0.13, shutters='planks', sill='rock_pale')
    P.window(m, side, 0.0, 0.17, 0.12, 0.12, shutters=None)
    for u in (-ux * 0.26, ux * 0.24):
        P.window(m, upper, u, 0.50, 0.11, 0.14, shutters='own', box_=u > 0)
    P.window(m, upper_side, uz * 0.18, 0.50, 0.11, 0.14, shutters='own')
    roof = 'tiles' if variant != 2 else 'slate'
    P.gable_roof(m, cx, cz, ux, uz, 0.73, 0.50, roof, 'x' if variant != 1 else 'z', 0.1, 0.07, seed + 3, gable=tone)
    P.chimney(m, (cx - wx * 0.28, 0.9, cz - wz * 0.16), 0.46, 'fieldstone', 0.12)


def _manor(m, cx, cz, wx, wz, variant, seed):
    """Age 3: pale cut stone, tall windows, slate or dark tile with dormers."""
    P.footing(m, cx, cz, wx, wz, 0.09, 'ashlar', seed)
    P.walls(m, cx, cz, wx, wz, 0.05, 0.78, 'limestone' if variant != 1 else 'ashlar')
    P.quoins(m, cx, cz, wx, wz, 0.07, 0.78, 'ashlar' if variant != 1 else 'limestone', seed)
    for y in (0.43, 0.775):
        m.box('rock_pale', v(cx, y, cz), (wx + 0.05, 0.035, wz + 0.05))
    front = P.Face('+z', cx, cz, wx, wz)
    side = P.Face('+x', cx, cz, wx, wz)
    P.door(m, front, 0.0, 0.2, 0.3, 'planks_dark', 'rock_pale', arch=True)
    for u in (-wx * 0.3, wx * 0.3):
        P.window(m, front, u, 0.14, 0.11, 0.18, 'rock_pale', shutters=None)
    for u in (-wx * 0.3, 0.0, wx * 0.3):
        P.window(m, front, u, 0.50, 0.1, 0.18, 'rock_pale', shutters='own' if u else None)
    for u in (-wz * 0.22, wz * 0.22):
        P.window(m, side, u, 0.14, 0.11, 0.18, 'rock_pale', shutters=None)
        P.window(m, side, u, 0.50, 0.1, 0.18, 'rock_pale', shutters=None)
    roof = ('slate', 'tiles_dark', 'slate')[variant % 3]
    P.hip_roof(m, cx, cz, wx, wz, 0.79, 0.45, roof, 0.08, seed + 3, ridge='lead', finial='gilt')
    # a dormer toward the eye
    P.walls(m, cx + wx * 0.05, cz + wz * 0.3, 0.2, 0.18, 0.9, 1.06, 'limestone')
    P.window(m, P.Face('+z', cx + wx * 0.05, cz + wz * 0.3, 0.2, 0.18), 0.0, 0.93, 0.09, 0.1, 'rock_pale', None, None)
    P.gable_roof(m, cx + wx * 0.05, cz + wz * 0.3, 0.2, 0.2, 1.06, 0.1, roof, 'z', 0.03, 0.04, seed + 4,
                 gable='limestone', gable_frame=False, ridge='lead', barge='rock_pale')
    for x in (-0.32, 0.3):
        P.chimney(m, (cx + x * wx, 0.95, cz - wz * 0.12), 0.42, 'ashlar', 0.11)


def house(age, variant=0):
    """2 by 2 tiles. The fourth is the second turned a quarter, its front to the shaded side."""
    if variant == 3:
        turned = Model()
        turned.merge(house(age, 1), yaw=PI / 2)
        return turned
    m = Model()
    seed = 100 + age * 10 + variant
    g = rng(seed)
    cx, cz = -0.12, -0.14
    wx, wz = [(1.02, 0.74), (0.86, 0.86), (1.12, 0.7)][variant % 3]
    (_cottage if age == 1 else _townhouse if age == 2 else _manor)(m, cx, cz, wx, wz, variant, seed)
    # the yard
    if variant % 3 == 0:
        R.barrel(m, (cx + wx / 2 + 0.14, 0, cz + wz / 2 - 0.08))
        R.barrel(m, (cx + wx / 2 + 0.15, 0, cz + wz / 2 - 0.25), 0.058, 0.14)
        R.woodstack(m, (cx - 0.15, 0, cz + wz / 2 + 0.3), 6, 3, PI / 2)
        R.fence(m, (-0.88, 0, 0.1), (-0.88, 0, 0.82), seed=seed)
        R.fence(m, (-0.88, 0, 0.82), (-0.45, 0, 0.82), seed=seed + 1)
    elif variant % 3 == 1:
        R.laundry(m, (cx + wx / 2 + 0.3, 0, cz - 0.3), (cx + wx / 2 + 0.3, 0, cz + 0.36))
        R.sack(m, (cx + 0.1, 0, cz + wz / 2 + 0.14), 0.06, 3)
        R.sack(m, (cx + 0.22, 0, cz + wz / 2 + 0.12), 0.05, 4)
        R.bench(m, (cx - 0.28, 0, cz + wz / 2 + 0.11))
        R.pot(m, (cx + 0.34, 0, cz + wz / 2 + 0.1))
    else:
        R.haystack(m, (cx + wx / 2 + 0.2, 0, cz - 0.2), 0.17, 0.3, seed)
        R.crate(m, (cx + wx / 2 + 0.1, 0, cz + 0.25))
        R.log_pile(m, (cx - 0.2, 0, cz + wz / 2 + 0.27), 0.42, 2, 0.038, (1, 0, 0), seed)
        R.fence(m, (0.12, 0, 0.84), (0.86, 0, 0.84), seed=seed + 2)
    for i in range(16):
        a = g.uniform(0, 2 * PI)
        p = v(cx + np.cos(a) * (wx / 2 + 0.07) + g.uniform(-0.04, 0.04), 0,
              cz + np.sin(a) * (wz / 2 + 0.07) + g.uniform(-0.04, 0.04))
        R.tuft(m, p, g.uniform(0.05, 0.085), seed * 40 + i)
    return m


def _round_tower(m, at, r, h, roof, mat, seed, flag_h=0.36, phase=1.0):
    at = np.asarray(at, np.float64)
    m.lathe(mat, at, [(r * 1.12, 0), (r, 0.16), (r * 0.95, h)], 14, False)
    m.lathe('rock_pale', at, [(r * 0.96, h - 0.02), (r * 1.14, h + 0.05), (r * 1.14, h + 0.09), (r * 0.9, h + 0.09)], 14, False)
    for i, t in enumerate(np.linspace(0, 2 * PI, 9)[:-1]):
        m.beam('timber_dark', at + v(np.cos(t) * r * 0.92, h - 0.09, np.sin(t) * r * 0.92),
               at + v(np.cos(t) * r * 1.13, h + 0.04, np.sin(t) * r * 1.13), 0.03)
    for t, y in ((PI * 0.5, h * 0.35), (PI * 0.5, h * 0.66), (0.15, h * 0.52), (0.15, h * 0.8)):
        n = v(np.cos(t), 0, np.sin(t))
        p = at + n * r * 0.99 + UP * y
        m.box('void', p, (0.022, 0.13, 0.05), yaw=-t)
        m.box('window', p + n * 0.01, (0.008, 0.1, 0.035), yaw=-t)
        m.box('rock_pale', p - UP * 0.075 + n * 0.012, (0.04, 0.02, 0.08), yaw=-t)
    m.lathe(roof, at + UP * (h + 0.09), [(r * 1.3, 0), (r * 0.86, r * 0.6), (r * 0.42, r * 1.55), (0.0, r * 2.3)], 14, False)
    m.lathe('timber_dark', at + UP * (h + 0.088), [(r * 1.3, 0), (r * 0.9, 0.0)], 14, False)
    P.flag(m, at + UP * (h + 0.09 + r * 2.22), flag_h, 0.3, 0.17, 0.25, phase)


def hall(age):
    """4 by 4 tiles: it stands over the whole town."""
    m = Model()
    seed = 200 + age
    g = rng(seed)
    cx, cz = -0.25, -0.45
    wx, wz = 2.3, 1.35
    base = {1: 'planks', 2: 'fieldstone', 3: 'limestone'}[age]
    # a stone platform with steps up to it
    P.paving(m, 0.0, 0.05, 1.75, 1.7, seed, 0.014)
    for i in range(3):
        m.box('rock_pale', v(cx + 0.1, 0.028 + i * 0.03, cz + wz / 2 + 0.4 - i * 0.07), (0.86 - i * 0.07, 0.03, 0.2), jitter=0.006, seed=i)
    y0 = 0.14
    P.footing(m, cx, cz, wx, wz, 0.17, 'ashlar' if age == 3 else 'fieldstone_dark', seed)
    P.walls(m, cx, cz, wx, wz, y0, 0.70, base)
    front = P.Face('+z', cx, cz, wx, wz)
    side = P.Face('+x', cx, cz, wx, wz)
    if age == 1:
        P.frame(m, cx, cz, wx, wz, y0, 0.70, 'logs', 0.085, 0.45, seed)
        P.walls(m, cx, cz, wx - 0.02, wz - 0.02, 0.70, 0.98, 'daub')
        P.frame(m, cx, cz, wx, wz, 0.70, 0.98, 'timber_dark', 0.05, 0.3, seed + 1)
        top, upper_w, upper_d = 0.98, wx, wz
    else:
        P.quoins(m, cx, cz, wx, wz, y0, 0.70, 'rock_pale' if age == 2 else 'ashlar', seed)
        upper_w, upper_d = wx + (0.1 if age == 2 else 0.0), wz + (0.1 if age == 2 else 0.0)
        m.box('timber_dark' if age == 2 else 'rock_pale', v(cx, 0.71, cz), (upper_w + 0.04, 0.05, upper_d + 0.04))
        P.walls(m, cx, cz, upper_w, upper_d, 0.72, 1.14, 'plaster' if age == 2 else 'limestone')
        if age == 2:
            P.frame(m, cx, cz, upper_w, upper_d, 0.73, 1.14, 'timber_dark', 0.048, 0.29, seed + 1)
        else:
            P.quoins(m, cx, cz, upper_w, upper_d, 0.73, 1.14, 'ashlar', seed + 1)
            m.box('rock_pale', v(cx, 1.15, cz), (upper_w + 0.07, 0.05, upper_d + 0.07))
        top = 1.14
    upper = P.Face('+z', cx, cz, upper_w, upper_d)
    upper_side = P.Face('+x', cx, cz, upper_w, upper_d)
    for u in (-0.86, -0.56, 0.62, 0.9):
        P.window(m, front, u, 0.30, 0.13, 0.22, 'timber_dark' if age < 3 else 'rock_pale', None, 'rock_pale')
    for u in (-0.38, 0.0, 0.4):
        P.window(m, side, u, 0.30, 0.13, 0.22, 'timber_dark' if age < 3 else 'rock_pale', None, 'rock_pale')
    if age > 1:
        for u in (-0.93, -0.62, -0.31, 0.62, 0.93):
            P.window(m, upper, u, 0.83, 0.12, 0.2, 'timber_dark' if age == 2 else 'rock_pale', 'own' if age == 2 else None)
        for u in (-0.4, 0.05, 0.46):
            P.window(m, upper_side, u, 0.83, 0.12, 0.2, 'timber_dark' if age == 2 else 'rock_pale', 'own' if age == 2 else None)
    roof = {1: 'thatch', 2: 'tiles', 3: 'slate'}[age]
    P.gable_roof(m, cx, cz, upper_w, upper_d, top, 0.82 if age > 1 else 0.9, roof, 'x', 0.17, 0.09, seed + 2,
                 gable='plaster' if age < 3 else 'limestone', thatch=age == 1,
                 ridge={1: 'thatch_old', 2: 'tiles_dark', 3: 'copper'}[age])
    # the gabled porch over the great door
    px, pz = cx + 0.1, cz + wz / 2 + 0.17
    P.walls(m, px, pz, 0.72, 0.36, y0, 0.86, base if age > 1 else 'daub')
    if age == 1:
        P.frame(m, px, pz, 0.72, 0.36, y0, 0.86, 'logs', 0.07, 0.36, seed + 3)
    else:
        P.quoins(m, px, pz, 0.72, 0.36, y0, 0.86, 'rock_pale', seed + 3)
    porch = P.Face('+z', px, pz, 0.72, 0.36)
    P.door(m, porch, 0.0, 0.34, 0.46, 'planks_dark', 'timber_dark' if age < 3 else 'rock_pale', y=y0, arch=True, step=None)
    P.shield(m, porch.p(0.0, 0.76, 0.02), porch.n, 0.072)
    for s in (-1, 1):
        P.banner(m, porch, s * 0.26, 0.72, 0.12, 0.42)
    P.gable_roof(m, px, pz, 0.72, 0.42, 0.86, 0.42, roof, 'z', 0.09, 0.06, seed + 4,
                 gable='plaster' if age < 3 else 'limestone', thatch=age == 1,
                 ridge={1: 'thatch_old', 2: 'tiles_dark', 3: 'copper'}[age])
    # the keep tower at the back left, tall above everything
    tx, tz = cx - wx / 2 - 0.08, cz - 0.28
    if age == 1:
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('logs', v(tx + sx * 0.3, 0, tz + sz * 0.3), v(tx + sx * 0.23, 1.95, tz + sz * 0.23), 0.085)
        for y in (0.6, 1.25):
            for sx in (-1, 1):
                m.beam('timber', v(tx - 0.3, y - 0.45, tz + sx * 0.29), v(tx + 0.27, y, tz + sx * 0.27), 0.045)
                m.beam('timber', v(tx + sx * 0.29, y - 0.45, tz - 0.3), v(tx + sx * 0.27, y, tz + 0.27), 0.045)
        m.box('planks', v(tx, 1.97, tz), (0.72, 0.07, 0.72))
        for f in P.faces(tx, tz, 0.7, 0.7):
            m.box('planks', f.p(0, 2.1, -0.02), (0.7, 0.2, 0.035), yaw=f.yaw)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('timber', v(tx + sx * 0.31, 2.0, tz + sz * 0.31), v(tx + sx * 0.31, 2.44, tz + sz * 0.31), 0.05)
        P.hip_roof(m, tx, tz, 0.72, 0.72, 2.45, 0.46, 'thatch_old', 0.13, seed + 6, ridge='thatch', finial='gilt')
        P.flag(m, (tx, 2.9, tz), 0.46, 0.4, 0.24, 0.25, 0.6)
        P.banner(m, P.Face('+z', tx, tz, 0.66, 0.66), 0.0, 1.9, 0.2, 0.5)
    else:
        mat = 'fieldstone' if age == 2 else 'limestone'
        P.footing(m, tx, tz, 0.78, 0.78, 0.2, 'ashlar', seed + 5)
        P.walls(m, tx, tz, 0.76, 0.76, 0.1, 2.0, mat)
        P.quoins(m, tx, tz, 0.76, 0.76, 0.2, 2.0, 'rock_pale', seed + 5)
        for y in (0.74, 1.42, 1.98):
            m.box('rock_pale', v(tx, y, tz), (0.83, 0.05, 0.83))
        tf, ts = P.Face('+z', tx, tz, 0.76, 0.76), P.Face('+x', tx, tz, 0.76, 0.76)
        for y in (1.0, 1.55):
            P.window(m, tf, -0.14, y, 0.09, 0.22, 'rock_pale', None, 'rock_pale')
            P.window(m, tf, 0.14, y, 0.09, 0.22, 'rock_pale', None, 'rock_pale')
        P.window(m, ts, -0.1, 1.55, 0.1, 0.22, 'rock_pale', None, 'rock_pale')
        P.banner(m, tf, 0.0, 1.38, 0.24, 0.56)
        # battlements
        m.box('rock_pale', v(tx, 2.04, tz), (0.92, 0.07, 0.92))
        for f in P.faces(tx, tz, 0.9, 0.9):
            for u in (-0.33, 0.0, 0.33):
                m.box(mat, f.p(u, 2.15, -0.05), (0.16, 0.16, 0.1), yaw=f.yaw)
        roof_t = 'tiles_dark' if age == 2 else 'slate'
        P.hip_roof(m, tx, tz, 0.64, 0.64, 2.16, 0.72, roof_t, 0.1, seed + 6, ridge='lead' if age == 3 else 'tiles_dark', finial='gilt')
        P.flag(m, (tx, 2.86, tz), 0.5, 0.44, 0.26, 0.25, 0.6)
    if age == 3:
        _round_tower(m, (cx + wx / 2, 0, cz - wz / 2), 0.25, 1.62, 'slate', 'limestone', seed + 8)
        _round_tower(m, (cx + wx / 2, 0, cz + wz / 2), 0.19, 1.28, 'slate', 'limestone', seed + 9, 0.28, 2.2)
    else:
        P.chimney(m, (cx + wx * 0.34, 1.4, cz - 0.2), 0.75, 'fieldstone', 0.17)
    # about the yard
    R.cart(m, (1.18, 0.07, 0.62), -1.2, 'sack', 1.1)
    R.barrel(m, (1.3, 0.07, -0.2), 0.08, 0.19)
    R.barrel(m, (1.42, 0.07, -0.38), 0.07, 0.17)
    R.crate(m, (1.2, 0.07, -0.42), 0.15)
    R.woodstack(m, (cx - 0.75, 0.07, cz + wz / 2 + 0.3), 6, 3, PI / 2)
    for x, z in ((-1.55, 1.45), (1.5, 1.5)):
        P.flag(m, (x, 0.07, z), 0.85, 0.34, 0.2, 0.2, x)
        R.stones(m, (x, 0.07, z), 4, 0.07, 0.04, 9)
    for i in range(26):
        x, z = g.uniform(-1.82, 1.82), g.uniform(-1.82, 1.82)
        if max(abs(x), abs(z)) > 1.66:
            R.tuft(m, v(x, 0, z), g.uniform(0.06, 0.1), seed * 50 + i)
    return m


def tower(age):
    """1 tile: a watch tower."""
    m = Model()
    seed = 300 + age
    if age == 1:
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('logs', v(sx * 0.33, 0, sz * 0.33), v(sx * 0.25, 1.2, sz * 0.25), 0.07)
        for y in (0.45, 0.95):
            for s in (-1, 1):
                m.beam('timber', v(-0.3, y - 0.35, s * 0.3), v(0.27, y, s * 0.28), 0.035)
                m.beam('timber', v(s * 0.3, y - 0.35, -0.3), v(s * 0.28, y, 0.27), 0.035)
        m.box('planks', v(0, 1.22, 0), (0.68, 0.06, 0.68))
        for f in P.faces(0, 0, 0.66, 0.66):
            m.box('planks', f.p(0, 1.34, -0.02), (0.66, 0.18, 0.03), yaw=f.yaw)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('timber', v(sx * 0.3, 1.25, sz * 0.3), v(sx * 0.3, 1.62, sz * 0.3), 0.04)
        P.hip_roof(m, 0, 0, 0.62, 0.62, 1.62, 0.34, 'thatch', 0.1, seed, ridge='thatch_old', finial=None)
        P.flag(m, (0, 1.95, 0), 0.28, 0.28, 0.16, 0.25, 0.4)
        return m
    mat = 'fieldstone' if age == 2 else 'limestone'
    P.footing(m, 0, 0, 0.68, 0.68, 0.14, 'ashlar', seed)
    m.lathe(mat, v(0, 0, 0), [(0.47, 0.05), (0.43, 0.2), (0.39, 1.4)], 4, False, PI / 4)
    for f in P.faces(0, 0, 0.59, 0.59):
        if f.side in ('+x', '+z'):
            for y in (0.55, 1.02):
                m.box('void', f.p(0, y, 0.0), (0.045, 0.15, 0.05), yaw=f.yaw)
    P.door(m, P.Face('+z', 0, 0, 0.62, 0.62), -0.08, 0.17, 0.28, arch=True, step='rock_pale')
    m.box('rock_pale', v(0, 1.42, 0), (0.7, 0.07, 0.7))
    for f in P.faces(0, 0, 0.68, 0.68):
        for u in (-0.24, 0.0, 0.24):
            m.box(mat, f.p(u, 1.53, -0.045), (0.12, 0.15, 0.09), yaw=f.yaw)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam('timber', v(sx * 0.24, 1.45, sz * 0.24), v(sx * 0.24, 1.84, sz * 0.24), 0.04)
    P.hip_roof(m, 0, 0, 0.56, 0.56, 1.84, 0.42, 'tiles' if age == 2 else 'slate', 0.1, seed, finial='gilt')
    P.banner(m, P.Face('+z', 0, 0, 0.66, 0.66), 0.1, 1.3, 0.14, 0.4)
    P.flag(m, (0, 2.27, 0), 0.3, 0.3, 0.17, 0.25, 0.4)
    return m


def temple(age):
    """3 by 3 tiles: a nave with a tall tower and spire."""
    m = Model()
    seed = 400 + age
    g = rng(seed)
    mat = {1: 'planks', 2: 'ashlar', 3: 'limestone'}[age]
    roof = {1: 'shingles', 2: 'slate', 3: 'slate'}[age]
    cx, cz = 0.22, -0.15
    wx, wz = 1.55, 0.95
    P.footing(m, cx, cz, wx, wz, 0.12, 'fieldstone_dark', seed)
    P.walls(m, cx, cz, wx, wz, 0.05, 0.86, mat)
    front = P.Face('+z', cx, cz, wx, wz)
    side = P.Face('+x', cx, cz, wx, wz)
    for u in (-0.42, 0.02, 0.46):
        P.window(m, front, u, 0.30, 0.13, 0.34, 'rock_pale', None, 'rock_pale')
        m.box('rock_pale', front.p(u + 0.22, 0.34, 0.045), (0.09, 0.66, 0.11), yaw=front.yaw)
        m.box(roof, front.p(u + 0.22, 0.69, 0.05), (0.11, 0.04, 0.13), yaw=front.yaw)
    P.door(m, side, 0.0, 0.3, 0.44, arch=True, trim='rock_pale')
    P.window(m, side, 0.0, 0.66, 0.16, 0.16, 'rock_pale', None, 'rock_pale')
    P.gable_roof(m, cx, cz, wx, wz, 0.86, 0.66, roof, 'x', 0.1, 0.06, seed, gable=mat, gable_frame=age == 1,
                 ridge='lead', barge='rock_pale' if age > 1 else 'timber_dark')
    tx, tz = cx - wx / 2 - 0.2, cz
    P.footing(m, tx, tz, 0.66, 0.66, 0.16, 'ashlar', seed + 1)
    P.walls(m, tx, tz, 0.62, 0.62, 0.05, 1.82, mat)
    if age > 1:
        P.quoins(m, tx, tz, 0.62, 0.62, 0.18, 1.82, 'rock_pale', seed)
    for y in (0.9, 1.45, 1.84):
        m.box('rock_pale' if age > 1 else 'timber_dark', v(tx, y, tz), (0.69, 0.05, 0.69))
    for f in P.faces(tx, tz, 0.62, 0.62, ('+x', '+z')):
        for u in (-0.1, 0.1):
            P.window(m, f, u, 1.52, 0.09, 0.22, 'rock_pale', None, 'rock_pale', cross=False)
    P.window(m, P.Face('+z', tx, tz, 0.62, 0.62), 0.0, 1.04, 0.14, 0.24, 'rock_pale', None, 'rock_pale')
    P.banner(m, P.Face('+z', tx, tz, 0.62, 0.62), 0.0, 0.84, 0.18, 0.5)
    m.lathe(roof, v(tx, 1.86, tz), [(0.5, 0), (0.33, 0.16), (0.0, 1.05 if age > 1 else 0.6)], 4, False, PI / 4)
    m.cylinder('gilt', (tx, 2.86 if age > 1 else 2.42, tz), 0.012, 0.18, 6)
    m.ball('gilt', v(tx, 3.06 if age > 1 else 2.62, tz), 0.045, sides=10, rings=6)
    for i in range(5):
        x = 0.95 - i * 0.26
        m.box('rock_pale', v(x, 0.08, 0.9 + g.uniform(-0.05, 0.05)), (0.1, 0.16, 0.035), yaw=g.uniform(-0.2, 0.2), jitter=0.012, seed=i)
    R.fence(m, (-1.3, 0, 1.3), (1.3, 0, 1.3), seed=seed)
    R.fence(m, (1.3, 0, 1.3), (1.3, 0, 0.55), seed=seed + 1)
    for i in range(22):
        R.tuft(m, v(g.uniform(-1.3, 1.3), 0, g.uniform(0.55, 1.25)), g.uniform(0.05, 0.09), seed * 30 + i)
    return m
