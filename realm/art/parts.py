"""The pieces buildings are put together from: framed and stone walls, doors, windows, roofs laid in courses, chimneys,
banners. A wall face is named by the way it looks: '+z' and '+x' are the two the camera sees."""
import numpy as np

import props as R
from mesh import Model, rng, unit, v, UP

PI = np.pi


class Face:
    """One side of a box of walls: `p(u, y, out)` is the point `u` along it from its middle, `y` up, `out` from it."""

    def __init__(self, side, cx, cz, wx, wz):
        self.side = side
        self.n = {'+x': v(1, 0, 0), '-x': v(-1, 0, 0), '+z': v(0, 0, 1), '-z': v(0, 0, -1)}[side]
        self.along = {'+x': v(0, 0, -1), '-x': v(0, 0, 1), '+z': v(1, 0, 0), '-z': v(-1, 0, 0)}[side]
        self.wide = wz if side[1] == 'x' else wx
        self.mid = v(cx, 0, cz) + self.n * (wx if side[1] == 'x' else wz) / 2
        self.yaw = {'+x': PI / 2, '-x': -PI / 2, '+z': 0.0, '-z': PI}[side]

    def p(self, u, y, out=0.0):
        return self.mid + self.along * u + UP * y + self.n * out


def faces(cx, cz, wx, wz, sides=('+x', '+z', '-x', '-z')):
    return [Face(s, cx, cz, wx, wz) for s in sides]


def paving(m, cx, cz, rx, rz, seed, y=0.035):
    """A paved yard `rx` by `rz` from its middle. Its edge wanders gently and breaks up into single setts, fewer and
    fewer outward, so that it has no line to show against the ground."""
    g = rng(seed, 9)
    waves = [(n, g.uniform(0, 2 * np.pi), much) for n, much in ((3, 0.025), (5, 0.018), (8, 0.01))]

    def edge(a):
        c, s = np.cos(a), np.sin(a)
        # between a square and a circle
        r = 0.9 / (abs(c) ** 4 + abs(s) ** 4) ** 0.25 * (1 + sum(much * np.sin(n * a + at) for n, at, much in waves))
        return c * r * rx, s * r * rz

    around = [edge(a) for a in np.linspace(0, 2 * np.pi, 72, endpoint=False)]
    for i, (px, pz) in enumerate(around):
        qx, qz = around[(i + 1) % len(around)]
        m.poly('cobble', [(cx, y, cz), (cx + px, y, cz + pz), (cx + qx, y, cz + qz)], out=(0, 1, 0))
    for _ in range(int((rx + rz) * 170)):
        px, pz = edge(g.uniform(0, 2 * np.pi))
        out = 0.98 + abs(g.normal(0, 0.075))
        size = g.uniform(0.025, 0.06) * max(1.0 - (out - 0.98) * 2.5, 0.5)
        # farther out, more of them are stones of the earth's own colour
        mat = 'cobble' if g.random() > (out - 0.98) * 9 else ('soil', 'rock_brown')[int(g.integers(2))]
        m.rock(mat, (cx + px * out, y * max(1.0 - (out - 0.98) * 8, 0.15), cz + pz * out), size, size * 0.28, size,
               int(g.integers(1 << 30)), 0.25)
    # grass grown in among the outermost
    for i in range(int((rx + rz) * 22)):
        px, pz = edge(g.uniform(0, 2 * np.pi))
        out = 1.0 + abs(g.normal(0, 0.07))
        R.tuft(m, (cx + px * out, 0.0, cz + pz * out), g.uniform(0.045, 0.085), seed * 41 + i)


def footing(m, cx, cz, wx, wz, h=0.1, mat='fieldstone_dark', seed=1, out=0.035):
    """A course of real stones standing out from under the walls."""
    g = rng(seed, 21)
    for f in faces(cx, cz, wx + out * 2, wz + out * 2):
        u = -f.wide / 2
        while u < f.wide / 2 - 0.02:
            w = min(g.uniform(0.09, 0.17), f.wide / 2 - u)
            high = h * g.uniform(0.85, 1.2)
            c = f.p(u + w / 2, high / 2, -0.035)
            m.box(mat if g.random() < 0.75 else 'rock', c, (w * 0.95, high, 0.1), yaw=f.yaw, jitter=0.012,
                  seed=int(g.integers(1e9)), offset=(g.random(), g.random()), skip=('-y', '-z'))
            u += w


def walls(m, cx, cz, wx, wz, y0, y1, mat, turn=False, offset=(0.0, 0.0)):
    m.box(mat, v(cx, (y0 + y1) / 2, cz), (wx, y1 - y0, wz), skip=('-y',), turn=turn, offset=offset)


def quoins(m, cx, cz, wx, wz, y0, y1, mat='limestone', seed=3):
    """Dressed stones up the corners."""
    g = rng(seed, 22)
    y, i = y0, 0
    while y < y1 - 0.03:
        h = min(g.uniform(0.07, 0.095), y1 - y)
        for sx in (-1, 1):
            for sz in (-1, 1):
                long_x = (i + (sx + sz) // 2) % 2 == 0
                a, b = (0.15, 0.085) if long_x else (0.085, 0.15)
                m.box(mat, v(cx + sx * (wx / 2 - a / 2 + 0.014), y + h / 2, cz + sz * (wz / 2 - b / 2 + 0.014)),
                      (a, h * 0.92, b), jitter=0.004, seed=seed + i, offset=(g.random(), g.random()), skip=('-y',))
        y += h
        i += 1


def frame(m, cx, cz, wx, wz, y0, y1, beam='timber_dark', thick=0.042, bay=0.3, seed=4, braces=True, sides=None):
    """Half-timbering over a wall: posts, sill, plate, rail and braces standing out from the plaster."""
    g = rng(seed, 23)
    for f in faces(cx, cz, wx, wz, sides or ('+x', '+z', '-x', '-z')):
        o = thick * 0.3
        half = f.wide / 2 - thick / 2
        n = max(1, int(round(f.wide / bay)))
        posts = np.linspace(-half, half, n + 1)
        for u in posts:
            m.beam(beam, f.p(u, y0, o), f.p(u + g.uniform(-0.008, 0.008), y1, o), thick, thick, up=f.n)
        for y in (y0 + thick / 2, y1 - thick / 2):
            m.beam(beam, f.p(-f.wide / 2, y, o + 0.002), f.p(f.wide / 2, y, o + 0.002), thick * 1.15, thick, up=f.n)
        mid = y0 + (y1 - y0) * 0.55
        for i in range(n):
            a, b = posts[i], posts[i + 1]
            m.beam(beam, f.p(a, mid + g.uniform(-0.01, 0.01), o), f.p(b, mid + g.uniform(-0.01, 0.01), o),
                   thick * 0.75, thick * 0.8, up=f.n)
            if braces and (i == 0 or i == n - 1):
                lo, hi = (a, b) if i == 0 else (b, a)
                m.beam(beam, f.p(lo, y0 + thick, o - 0.003), f.p(hi, mid, o - 0.003), thick * 0.7, thick * 0.7, up=f.n)


def door(m, f, u, w=0.2, h=0.36, mat='planks_dark', trim='timber', y=0.0, arch=False, step='rock_pale', iron=True):
    m.box('void', f.p(u, y + h / 2, -0.01), (w, h, 0.03), yaw=f.yaw, skip=('-z',))
    m.box(mat, f.p(u, y + h / 2 - 0.004, 0.008), (w * 0.86, h * 0.96, 0.018), yaw=f.yaw, skip=('-z',))
    for side in (-1, 1):
        m.beam(trim, f.p(u + side * (w / 2 + 0.012), y, 0.02), f.p(u + side * (w / 2 + 0.012), y + h, 0.02), 0.038, up=f.n)
    if arch:
        for i in range(7):
            a0, a1 = PI * i / 7, PI * (i + 1) / 7
            r = w / 2 + 0.014
            m.beam(trim, f.p(u - np.cos(a0) * r, y + h + np.sin(a0) * r * 0.62, 0.022),
                   f.p(u - np.cos(a1) * r, y + h + np.sin(a1) * r * 0.62, 0.022), 0.04, up=f.n)
            m.poly(mat, [f.p(u, y + h, 0.012), f.p(u - np.cos(a0) * w * 0.44, y + h + np.sin(a0) * w * 0.3, 0.012),
                         f.p(u - np.cos(a1) * w * 0.44, y + h + np.sin(a1) * w * 0.3, 0.012)], out=f.n)
    else:
        m.beam(trim, f.p(u - w / 2 - 0.05, y + h + 0.018, 0.024), f.p(u + w / 2 + 0.05, y + h + 0.018, 0.024), 0.048, up=f.n)
    if iron:
        for frac in (0.28, 0.72):
            m.box('iron', f.p(u - w * 0.1, y + h * frac, 0.022), (w * 0.64, 0.014, 0.006), yaw=f.yaw)
    if step:
        m.box(step, f.p(u, y + 0.014, 0.06), (w * 1.35, 0.028, 0.09), yaw=f.yaw, jitter=0.006, seed=5)


def window(m, f, u, y, w=0.11, h=0.13, trim='timber_dark', shutters='own', sill='rock_pale', cross=True, box_=False):
    """`y` is the foot of the opening. The pane is named `window`: dark by day, lit by night."""
    m.box('void', f.p(u, y + h / 2, -0.008), (w, h, 0.024), yaw=f.yaw, skip=('-z',))
    m.box('window', f.p(u, y + h / 2, 0.006), (w * 0.86, h * 0.86, 0.008), yaw=f.yaw, skip=('-z',))
    for side in (-1, 1):
        m.box(trim, f.p(u + side * w / 2, y + h / 2, 0.016), (0.02, h + 0.03, 0.024), yaw=f.yaw)
    m.box(trim, f.p(u, y + h + 0.008, 0.02), (w + 0.05, 0.024, 0.03), yaw=f.yaw)
    if sill:
        m.box(sill, f.p(u, y - 0.008, 0.026), (w + 0.05, 0.022, 0.048), yaw=f.yaw)
    if cross:
        m.box(trim, f.p(u, y + h / 2, 0.016), (0.012, h, 0.008), yaw=f.yaw)
        m.box(trim, f.p(u, y + h * 0.55, 0.016), (w, 0.012, 0.008), yaw=f.yaw)
    if shutters:
        for side in (-1, 1):
            m.box(shutters, f.p(u + side * (w / 2 + 0.036), y + h / 2, 0.02), (0.05, h, 0.014), yaw=f.yaw + side * 0.18)
    if box_:
        m.box('planks_dark', f.p(u, y - 0.035, 0.05), (w + 0.04, 0.035, 0.05), yaw=f.yaw)
        g = rng(int(u * 997) + 5)
        for i in range(9):
            m.ball('leaves_tone' if False else 'core_leaf', f.p(u + g.uniform(-w / 2, w / 2), y - 0.012, 0.055), 0.016, sides=6, rings=4)


def _course(m, mat, a0, a1, b0, b1, n, lift, thick, g, ragged, edge_mat):
    """One course of a roof: a strip from the lower edge a0-a1 to the upper b0-b1, its foot lifted off the slope."""
    length = np.linalg.norm(a1 - a0)
    pieces = max(1, int(length / 0.11)) if ragged else 1
    for i in range(pieces):
        t0, t1 = i / pieces, (i + 1) / pieces
        drop = g.uniform(0, ragged) if ragged else 0.0
        down = unit((a0 + a1) / 2 - (b0 + b1) / 2)
        p0 = a0 + (a1 - a0) * t0 + n * lift + down * drop
        p1 = a0 + (a1 - a0) * t1 + n * lift + down * drop * g.uniform(0.6, 1.2) if ragged else a0 + (a1 - a0) * t1 + n * lift
        p2 = b0 + (b1 - b0) * t1 + n * 0.004
        p3 = b0 + (b1 - b0) * t0 + n * 0.004
        across = unit(a1 - a0)
        up = unit(np.cross(n, across))
        if up[1] < 0:
            up = -up
        uv = [(float(np.dot(p, across)), float(np.dot(p, up))) for p in (p0, p1, p2, p3)]
        m.poly(mat, [p0, p1, p2, p3], uv=uv, out=n)
        q0, q1 = p0 - n * thick, p1 - n * thick
        m.poly(edge_mat or mat, [q0, q1, p1, p0], uv=[(uv[0][0], uv[0][1] - thick), (uv[1][0], uv[1][1] - thick), uv[1], uv[0]],
               out=-up)


def slope(m, mat, eave0, eave1, ridge0, ridge1, courses=None, lift=0.022, thick=0.024, ragged=0.0, seed=1, under='timber_dark', edge=None):
    """A sloped plane of roof laid in overlapping courses from the eave up to the ridge."""
    g = rng(seed, 24)
    eave0, eave1, ridge0, ridge1 = [np.asarray(p, np.float64) for p in (eave0, eave1, ridge0, ridge1)]
    n = unit(np.cross(eave1 - eave0, ridge0 - eave0))
    if n[1] < 0:
        n = -n
    rise = np.linalg.norm((ridge0 + ridge1) / 2 - (eave0 + eave1) / 2)
    count = courses or max(2, int(round(rise / 0.13)))
    for i in range(count):
        t0, t1 = i / count, min(1.0, (i + 1.22) / count)
        a0 = eave0 + (ridge0 - eave0) * t0
        a1 = eave1 + (ridge1 - eave1) * t0
        b0 = eave0 + (ridge0 - eave0) * t1
        b1 = eave1 + (ridge1 - eave1) * t1
        _course(m, mat, a0, a1, b0, b1, n, lift, thick, g, ragged, edge)
    if under:
        m.poly(under, [eave0 - n * 0.02, eave1 - n * 0.02, ridge1 - n * 0.02, ridge0 - n * 0.02], out=-n)
    return n


def gable_roof(m, cx, cz, wx, wz, eave, rise, mat='tiles', axis='x', over=0.09, end=0.07, seed=2, gable='plaster',
               ridge=None, barge='timber_dark', thatch=False, gable_frame=True):
    """Two slopes over a box `wx` by `wz`, the ridge along `axis`, and the gable triangles under them."""
    ragged = 0.035 if thatch else 0.0
    lift = 0.045 if thatch else 0.02
    thick = 0.05 if thatch else 0.022
    if axis == 'x':
        half, span, a, side = wz / 2, wx / 2 + end, v(1, 0, 0), v(0, 0, 1)
    else:
        half, span, a, side = wx / 2, wz / 2 + end, v(0, 0, 1), v(1, 0, 0)
    c = v(cx, 0, cz)
    reach = half + over
    drop = over * rise / half
    for s in (1, -1):
        e0 = c + side * (s * reach) - a * span + UP * (eave - drop)
        e1 = c + side * (s * reach) + a * span + UP * (eave - drop)
        r0 = c - a * span + UP * (eave + rise)
        r1 = c + a * span + UP * (eave + rise)
        slope(m, mat, e0, e1, r0, r1, seed=seed + s + 5, ragged=ragged, lift=lift, thick=thick,
              courses=max(3, int(np.hypot(reach, rise + drop) / (0.17 if thatch else 0.115))))
        for u in (-span, span):
            m.beam(barge, c + side * (s * (reach + 0.01)) + a * u + UP * (eave - drop),
                   c + a * u + UP * (eave + rise + 0.012), 0.04 if not thatch else 0.03, 0.05)
    inner = span - end
    for s in (-1, 1):
        base = c + a * (s * inner) + UP * eave
        tri = [base - side * half, base + side * half, base + UP * rise]
        m.poly(gable, tri, out=a * s)
        if gable_frame:
            off = a * s * 0.012
            m.beam(barge, tri[0] + off, tri[2] + off, 0.036, 0.03, up=a)
            m.beam(barge, tri[1] + off, tri[2] + off, 0.036, 0.03, up=a)
            m.beam(barge, base + off, base + UP * rise * 0.96 + off, 0.032, 0.03, up=a)
            m.beam(barge, tri[0] * 0.55 + tri[2] * 0.45 + off, tri[1] * 0.55 + tri[2] * 0.45 + off, 0.03, 0.028, up=a)
    r0 = c - a * (span + 0.01) + UP * (eave + rise + (0.03 if thatch else 0.012))
    r1 = c + a * (span + 0.01) + UP * (eave + rise + (0.03 if thatch else 0.012))
    if thatch:
        m.capsule(ridge or 'thatch_old', r0, r1, 0.06)
        for t in np.linspace(0.08, 0.92, 7):
            p = r0 + (r1 - r0) * t
            m.beam('timber_pale', p + UP * 0.05 + side * 0.075 - a * 0.03, p + UP * 0.0 - side * 0.0 + a * 0.01 + UP * 0.075, 0.012)
            m.beam('timber_pale', p + UP * 0.05 - side * 0.075 - a * 0.03, p + a * 0.01 + UP * 0.075, 0.012)
    else:
        step = 0.075
        length = np.linalg.norm(r1 - r0)
        for i in range(int(length / step) + 1):
            p = r0 + unit(r1 - r0) * min(i * step, length)
            m.capsule(ridge or 'tiles_dark', p, p + unit(r1 - r0) * step * 0.9, 0.028, 0.024, sides=7)


def hip_roof(m, cx, cz, wx, wz, eave, rise, mat='tiles', over=0.09, seed=3, ridge='tiles_dark', ridge_len=None, finial=None):
    """Four slopes to a ridge along the longer side, or to a point."""
    hx, hz = wx / 2 + over, wz / 2 + over
    rx = max(0.0, (wx - wz) / 2) if ridge_len is None else ridge_len / 2
    rz = max(0.0, (wz - wx) / 2) if ridge_len is None else 0.0
    drop = over * 0.6
    c = v(cx, 0, cz)
    p = lambda x, y, z: c + v(x, y, z)
    y0, y1 = eave - drop, eave + rise
    A, B, C, D = p(-hx, y0, hz), p(hx, y0, hz), p(hx, y0, -hz), p(-hx, y0, -hz)
    ra, rb = p(-rx, y1, rz), p(rx, y1, -rz)
    pts = {'+z': (A, B, ra, rb if rx else ra), '+x': (B, C, rb, rb if rx else p(0, y1, -rz)),
           '-z': (C, D, rb, ra if rx else rb), '-x': (D, A, ra if rz == 0 else p(0, y1, -rz), ra)}
    if rz:
        pts = {'+z': (A, B, ra, ra), '+x': (B, C, ra, rb), '-z': (C, D, rb, rb), '-x': (D, A, rb, ra)}
    for i, (e0, e1, r0, r1) in enumerate(pts.values()):
        slope(m, mat, e0, e1, r0, r1, seed=seed + i, lift=0.018,
              courses=max(3, int(np.hypot(hz, rise + drop) / 0.115)))
    for corner, top in ((A, ra), (B, rb if rx else ra), (C, rb), (D, rb if rz else ra)):
        m.capsule(ridge, corner + UP * 0.02, top + UP * 0.03, 0.026, 0.026, sides=6)
    if rx or rz:
        m.capsule(ridge, ra + UP * 0.02, rb + UP * 0.02, 0.034, 0.034, sides=7)
    if finial:
        for end in ([ra, rb] if (rx or rz) else [ra]):
            m.cylinder('iron', end, 0.012, 0.16, 6)
            m.ball(finial, end + UP * 0.17, 0.032, sides=8, rings=5)


def chimney(m, at, h, mat='fieldstone', w=0.13):
    x, y, z = at
    m.box(mat, v(x, y + h / 2, z), (w, h, w), skip=('-y',))
    m.box('rock_pale', v(x, y + h + 0.018, z), (w * 1.28, 0.035, w * 1.28))
    m.box('void', v(x, y + h + 0.04, z), (w * 0.6, 0.01, w * 0.6))
    for d in (-0.028, 0.028):
        m.cylinder('tiles_dark', (x + d, y + h + 0.03, z), 0.022, 0.055, 8, top=False)


def flag(m, at, pole, w=0.3, h=0.19, yaw=0.0, phase=0.0, mat='own', finial='gilt', swallow=True):
    """A pole and a cloth that ripples from it."""
    at = np.asarray(at, np.float64)
    m.cylinder('timber', at, 0.015, pole, 7)
    m.ball(finial, at + UP * (pole + 0.02), 0.027, sides=8, rings=5)
    along = v(np.cos(yaw), 0, -np.sin(yaw))
    across = v(np.sin(yaw), 0, np.cos(yaw))
    n = 6
    top = at + UP * (pole - 0.02)
    pts = []
    for i in range(n + 1):
        t = i / n
        wave = across * np.sin(t * 5.5 + phase) * 0.035 * t + UP * np.sin(t * 4 + phase + 1) * 0.014 * t
        pts.append((top + along * w * t + wave, top + along * w * t + wave - UP * h * (1 - 0.18 * t)))
    for i in range(n):
        a, b = pts[i]
        c, d = pts[i + 1]
        if swallow and i == n - 1:
            mid = (c + d) / 2 - along * w * 0.13
            m.poly(mat, [a, c, mid], out=across)
            m.poly(mat, [a, mid, b], out=across)
            m.poly(mat, [b, mid, d], out=across)
        else:
            m.poly(mat, [a, c, d, b], out=across)


def banner(m, f, u, y, w=0.16, h=0.3, mat='own', rod='timber'):
    """A cloth hung on a wall from a rod, pointed at the foot."""
    m.beam(rod, f.p(u - w / 2 - 0.03, y, 0.04), f.p(u + w / 2 + 0.03, y, 0.04), 0.018, up=f.n)
    a, b = f.p(u - w / 2, y - 0.01, 0.045), f.p(u + w / 2, y - 0.01, 0.045)
    c, d = f.p(u + w / 2, y - h * 0.82, 0.05), f.p(u - w / 2, y - h * 0.82, 0.05)
    tip = f.p(u, y - h, 0.05)
    m.poly(mat, [a, b, c, d], out=f.n)
    m.poly(mat, [d, c, tip], out=f.n)
    m.ball('gilt', f.p(u, y - h * 0.42, 0.056), 0.028, 0.034, 0.006, sides=10, rings=5, yaw=f.yaw)


def shield(m, at, n, r=0.07, mat='own', rim='iron'):
    """A round shield facing `n`."""
    n = unit(np.asarray(n, np.float64))
    a = unit(np.cross(UP, n))
    b = np.cross(n, a)
    at = np.asarray(at, np.float64)
    ring = [at + (a * np.cos(t) + b * np.sin(t)) * r for t in np.linspace(0, 2 * PI, 13)]
    for i in range(12):
        m.poly(mat, [at + n * 0.02, ring[i], ring[i + 1]], out=n)
        m.beam(rim, ring[i] + n * 0.002, ring[i + 1] + n * 0.002, 0.014)
    m.ball(rim, at + n * 0.022, 0.018, sides=8, rings=5)
