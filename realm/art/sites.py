"""What a building is on the way up and on the way down: pegged ground and footings, walls in scaffolding, the roof
timbers; then fallen tiles and scorched timbers, and the places where its smoke and flames come from."""
import numpy as np

import parts as P
import props as R
from mesh import Model, rng, unit, v, UP

PI = np.pi
STAGES = 3


def _footprint(cells):
    return cells - 0.55


def scaffold(m, cx, cz, wx, wz, high, seed=1):
    """Poles, ledgers and plank walks round the walls, on the two sides that are seen."""
    g = rng(seed, 61)
    lifts = max(1, int(high / 0.36))
    for face in P.faces(cx, cz, wx, wz, ('+x', '+z')):
        half = face.wide / 2 + 0.04
        n = max(2, int(face.wide / 0.5) + 1)
        for u in np.linspace(-half, half, n):
            for out in (0.07, 0.2):
                lean = g.uniform(-0.012, 0.012)
                m.beam('timber_pale', face.p(u, 0, out), face.p(u + lean, high + 0.14 + g.uniform(-0.03, 0.05), out), 0.026)
        for k in range(1, lifts + 1):
            y = high * k / lifts
            for out in (0.07, 0.2):
                m.beam('timber', face.p(-half - 0.03, y, out), face.p(half + 0.03, y, out), 0.022, up=face.n)
            for i in range(3):
                z = 0.09 + i * 0.045
                m.beam('planks_pale', face.p(-half, y + 0.02, z), face.p(half - g.uniform(0, 0.2), y + 0.02, z), 0.04, 0.014)
        m.beam('timber_pale', face.p(-half, 0, 0.2), face.p(-half + 0.34, high * 0.9, 0.2), 0.022, up=face.n)
    # a ladder against the front
    f = P.Face('+z', cx, cz, wx, wz)
    for s in (-0.05, 0.05):
        m.beam('timber_pale', f.p(wx * 0.18 + s, 0, 0.42), f.p(wx * 0.18 + s, high * 0.75, 0.22), 0.018, up=f.n)
    for k in range(int(high * 0.75 / 0.075)):
        t = (k + 0.5) / int(high * 0.75 / 0.075)
        y, out = high * 0.75 * t, 0.42 - 0.2 * t
        m.beam('timber', f.p(wx * 0.18 - 0.05, y, out), f.p(wx * 0.18 + 0.05, y, out), 0.012, up=f.n)


def yard(m, cx, cz, wx, wz, seed):
    """Stacked stone and beams, mortar, and a barrow about a building site."""
    g = rng(seed, 62)
    R.log_pile(m, (cx - wx * 0.2, 0, cz + wz / 2 + 0.42), 0.5, 2, 0.03, (1, 0, 0), seed)
    for i in range(14):
        p = v(cx + wx / 2 + 0.3 + g.uniform(-0.1, 0.1), 0.035 + 0.06 * (i // 6), cz + g.uniform(-0.2, 0.2))
        m.box('ashlar', p, (0.1, 0.06, 0.08), yaw=g.uniform(-0.3, 0.3), jitter=0.006, seed=seed + i)
    R.sack(m, (cx + wx / 2 + 0.22, 0, cz + wz / 2 + 0.2), 0.055, seed)
    R.barrel(m, (cx - wx / 2 - 0.12, 0, cz + wz / 2 + 0.22), 0.06, 0.13, lid=False)
    R.stones(m, (cx + 0.2, 0, cz + wz / 2 + 0.3), 9, 0.18, 0.03, seed)


def site(cells, age, stage, seed=None):
    """A building site of `cells` by `cells` tiles at stage 0, 1 or 2."""
    m = Model()
    seed = seed if seed is not None else 2000 + cells * 10 + stage
    g = rng(seed)
    w = _footprint(cells)
    m.box('soil', v(0, 0.008, 0), (w + 0.2, 0.016, w + 0.2), skip=('-y',))
    stone = 'fieldstone' if age < 3 else 'limestone'
    if stage == 0:
        # pegs and line, a first course, a trench's spoil
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.beam('timber_pale', v(sx * w / 2, 0, sz * w / 2), v(sx * w / 2, 0.18, sz * w / 2), 0.03)
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            m.beam('linen', v(a[0] * w / 2, 0.15, a[1] * w / 2), v(b[0] * w / 2, 0.15, b[1] * w / 2), 0.006)
        P.footing(m, 0, -0.02, w * 0.82, w * 0.72, 0.09, 'ashlar', seed, 0.0)
        for i in range(cells * 2):
            p = v(g.uniform(-w / 2, w / 2), 0, g.uniform(-w / 2, w / 2))
            m.lathe('soil', p, [(g.uniform(0.09, 0.15), 0), (0.0, g.uniform(0.06, 0.11))], 9, True, lumpy=0.2, seed=i)
    elif stage == 1:
        wx, wz = w * 0.82, w * 0.72
        high = 0.24 + 0.08 * cells
        for face in P.faces(0, -0.02, wx, wz):
            u = -face.wide / 2
            while u < face.wide / 2 - 0.04:
                seg = min(g.uniform(0.18, 0.34), face.wide / 2 - u)
                h = high * g.uniform(0.6, 1.0)
                m.box(stone, face.p(u + seg / 2, h / 2, -0.05), (seg, h, 0.1), yaw=face.yaw, offset=(u, 0), skip=('-y',))
                u += seg
        scaffold(m, 0, -0.02, wx, wz, high * 1.15, seed)
    else:
        wx, wz = w * 0.82, w * 0.72
        high = 0.36 + 0.1 * cells
        P.walls(m, 0, -0.02, wx, wz, 0.0, high, stone)
        P.frame(m, 0, -0.02, wx, wz, 0.02, high, 'timber', 0.036, 0.34, seed)
        for face in P.faces(0, -0.02, wx, wz, ('+x', '+z')):
            m.box('void', face.p(0, high * 0.3, 0.012), (0.16, high * 0.6, 0.01), yaw=face.yaw)
        # rafters, bare
        rise = 0.2 + 0.08 * cells
        n = max(4, int(wx / 0.22))
        for i in range(n + 1):
            x = -wx / 2 + wx * i / n
            for s in (-1, 1):
                m.beam('timber_pale', v(x, high, -0.02 + s * (wz / 2 + 0.06)), v(x, high + rise, -0.02), 0.028)
        m.beam('timber', v(-wx / 2, high + rise, -0.02), v(wx / 2, high + rise, -0.02), 0.034)
        for s in (-1, 1):
            m.beam('timber', v(-wx / 2, high + rise * 0.45, -0.02 + s * wz * 0.3),
                   v(wx / 2, high + rise * 0.45, -0.02 + s * wz * 0.3), 0.022)
        scaffold(m, 0, -0.02, wx, wz, high, seed)
    yard(m, 0, -0.02, w * 0.82, w * 0.72, seed)
    return m


def rubble(cells, seed=7):
    """What lies round a building that has been struck: broken stone, tiles, charred beams."""
    m = Model()
    g = rng(seed, 63)
    w = _footprint(cells)
    for i in range(int(16 * cells)):
        a = g.uniform(-0.3, PI / 2 + 0.3)
        r = g.uniform(w * 0.46, w * 0.68)
        p = v(np.clip(np.cos(a) * r * 1.3, -w / 2 - 0.2, w / 2 + 0.2), 0.02, np.clip(np.sin(a) * r * 1.3, -w / 2, w / 2 + 0.25))
        if i % 5 == 0:
            d = v(g.uniform(-1, 1), g.uniform(0, 0.4), g.uniform(-1, 1))
            d = unit(d) * g.uniform(0.1, 0.22)
            m.beam('wool_dark' if i % 2 else 'timber_dark', p, p + d, 0.035)
        else:
            m.box(['rock', 'fieldstone_dark', 'tiles_dark'][i % 3], p, (g.uniform(0.04, 0.09), g.uniform(0.025, 0.05),
                  g.uniform(0.04, 0.08)), yaw=g.uniform(0, PI), jitter=0.01, seed=i)
    return m


def fire(m, at, size, step, seed=1):
    """A tongue of flame that leans and flickers; `step` of 8 goes once through."""
    g = rng(seed, 64)
    at = np.asarray(at, np.float64)
    for i in range(7):
        phase = 2 * PI * (step / 8 + g.random())
        off = v(g.uniform(-0.5, 0.5), 0, g.uniform(-0.5, 0.5)) * size
        high = size * g.uniform(1.0, 2.1) * (0.8 + 0.25 * np.sin(phase))
        lean = v(np.sin(phase) * 0.18 + 0.12, 0, -0.1) * high
        r = size * g.uniform(0.18, 0.34)
        m.capsule('fire', at + off, at + off + lean * 0.5 + UP * high * 0.5, r, r * 0.6, sides=7)
        m.capsule('fire', at + off + lean * 0.5 + UP * high * 0.5, at + off + lean + UP * high, r * 0.6, 0.004, sides=7)
        if i % 2 == 0:
            m.capsule('flame', at + off + v(0.01, 0.01, 0.02), at + off + lean * 0.4 + UP * high * 0.45, r * 0.55, 0.004,
                      sides=6)
    return m
