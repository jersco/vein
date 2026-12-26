"""Mountains: massifs with a few great ridges running down from each summit, spurs off the ridges and gullies between
them; bare rock where it is steep, scree in the gullies, turf on the low ledges, a skirt of scree at the foot that the
packer thins out into the ground, and snow on the summits and shoulders. In winter the snow line comes far down, and that snow is a picture of its own."""
import numpy as np

import noise
from mesh import Model, rng

# A vertex to this much ground.
STEP = 0.062


def soft(a, times=1):
    """`a` with each value averaged with those about it."""
    for _ in range(times):
        for axis in (0, 1):
            a = (np.roll(a, 1, axis) + 2 * a + np.roll(a, -1, axis)) / 4
    return a


def split(verts, tris, field):
    """Cuts the triangles along the line where `field` (one value to a vertex) is nought: the vertices, the triangles
    where it is above and those where it is not. So one material meets the next along a smooth line and not along the
    teeth of the grid."""
    over = field[tris] > 0
    many = over.sum(1)
    above, below = [tris[many == 3]], [tris[many == 0]]
    for lone_over in (True, False):
        mixed = tris[many == (1 if lone_over else 2)]
        if len(mixed) == 0:
            continue
        # turned so that the one alone on its side comes first
        first = np.argmax((field[mixed] > 0) == lone_over, axis=1)
        a, b, c = (mixed[np.arange(len(mixed)), (first + k) % 3] for k in range(3))
        made = []
        for other in (b, c):
            t = (field[a] / (field[a] - field[other]))[:, None]
            made.append(len(verts) + np.arange(len(a)))
            verts = np.concatenate([verts, verts[a] + (verts[other] - verts[a]) * t])
            field = np.concatenate([field, np.zeros(len(a), field.dtype)])
        ab, ac = made
        tip = np.stack([a, ab, ac], 1)
        rest = np.concatenate([np.stack([ab, b, c], 1), np.stack([ab, c, ac], 1)])
        (above if lone_over else below).append(tip)
        (below if lone_over else above).append(rest)
    return verts, np.concatenate(above), np.concatenate(below)


def _faces():
    """The planes a rock texture is laid from: from above, and from eight sides steep and shallow. Each as two axes."""
    out = [(0.0, 1.0, 0.0)]
    for up in (0.7071, 0.17):
        flat = np.sqrt(1 - up * up)
        out += [(np.cos(a) * flat, up, np.sin(a) * flat) for a in np.arange(8) * np.pi / 4]
    way = np.array(out)
    across = np.cross((0.0, 1.0, 0.0), way)
    across[0] = (1, 0, 0)
    across /= np.linalg.norm(across, axis=1)[:, None]
    return way, across, np.cross(way, across)


class Range:
    """`peaks` are (x, z, radius, height): more than one stand on a saddle between them. `joined` makes that a ridge
    running high from summit to summit with snow along it, and `bare` leaves summer's snow off."""

    def __init__(self, peaks, seed=5, joined=False, bare=False):
        self.peaks, self.seed, self.joined, self.bare = peaks, seed, joined, bare
        g = rng(seed, 3)
        # to each summit the ways its great ridges run, and the gullies carved between them
        self.ridges, self.gullies = [], []
        for px, pz, radius, high in peaks:
            count = int(g.integers(4, 6))
            turn = g.uniform(0, 2 * np.pi)
            ways = [turn + k * 2 * np.pi / count + g.uniform(-0.3, 0.3) for k in range(count)]
            self.ridges.append([(a, g.uniform(0.2, 0.5)) for a in ways])
            cuts = []
            for k in range(count):
                a = ways[k] + ((ways[(k + 1) % count] - ways[k]) % (2 * np.pi)) * g.uniform(0.4, 0.6)
                line = self._run(g, px, pz, a, radius * 0.13, radius * 1.1, 5)
                cuts.append((line, high * g.uniform(0.15, 0.25)))
                # side gullies that climb toward the ridges
                for s, side in ((2, -1), (3, 1), (4, -1 if k % 2 else 1)):
                    (x, z), (bx, bz) = line[s], line[s - 1]
                    b = np.arctan2(z - bz, x - bx) + side * g.uniform(0.7, 1.1)
                    long = radius * g.uniform(0.25, 0.45)
                    end = (x - np.cos(b + np.pi) * long, z - np.sin(b + np.pi) * long)
                    cuts.append(([end, (x, z)], high * g.uniform(0.07, 0.13)))
            self.gullies.append(cuts)

    def _run(self, g, x, z, a, start, long, steps):
        """A wandering way out from a summit."""
        line = [(x + np.cos(a) * start, z + np.sin(a) * start)]
        for _ in range(steps):
            b = a + g.uniform(-0.55, 0.55)
            line.append((line[-1][0] + np.cos(b) * (long - start) / steps, line[-1][1] + np.sin(b) * (long - start) / steps))
        return line

    def height(self, x, z):
        x, z = np.asarray(x, np.float32), np.asarray(z, np.float32)
        wx = x + (noise.fbm(x / 16, z / 16, 14, self.seed, 3) - 0.5) * 0.7
        wz = z + (noise.fbm(x / 16, z / 16, 14, self.seed + 7, 3) - 0.5) * 0.7
        out = np.full_like(wx, -1.0)
        for (px, pz, radius, high), ridges, gullies in zip(self.peaks, self.ridges, self.gullies):
            dx, dz = wx - px, wz - pz
            way = np.arctan2(dz, dx)
            # the foot reaches far out along each ridge and draws back between them
            reach = np.zeros_like(wx)
            for a, much in ridges:
                reach = np.maximum(reach, np.clip(np.cos(way - a), 0, 1) ** 7 * much)
            t = np.hypot(dx, dz) / (radius * (0.82 + reach))
            body = high * (np.clip(1 - t, -0.2, 1) * 0.62 + np.clip(1 - t, 0, 1) ** 2.2 * 0.38)
            carve = np.zeros_like(wx)
            for line, deep in gullies:
                for k, ((ax, az), (bx, bz)) in enumerate(zip(line, line[1:])):
                    ex, ez = bx - ax, bz - az
                    u = np.clip(((wx - ax) * ex + (wz - az) * ez) / max(ex * ex + ez * ez, 1e-6), 0, 1)
                    off = np.sqrt((wx - ax - ex * u) ** 2 + (wz - az - ez * u) ** 2 + 0.0025) - 0.05
                    along = (k + u) / (len(line) - 1)
                    depth = deep * np.clip(along * 3, 0.15, 1) * np.clip((1.25 - along) * 2, 0, 1)
                    carve = np.maximum(carve, depth - off * 0.8)
            out = np.maximum(out, body - carve * noise.ramp(body, 0.0, high * 0.3))
        for off, crest in self.saddles(wx, wz):
            out = np.maximum(out, crest - off * (1.0 if self.joined else 1.25))
        # crags and small gullies, which die away toward the foot
        rough = noise.ramp(out, 0.0, 0.8)
        fine = 1 - np.abs(noise.fbm(wx / 16, wz / 16, 30, self.seed + 19, 3, 0.55) * 2 - 1)
        finer = noise.fbm(wx / 16, wz / 16, 90, self.seed + 21, 2)
        out = out + ((fine - 0.65) * 0.42 + (finer - 0.5) * 0.08) * rough
        # the foot runs out unevenly
        out = out + (noise.fbm(x / 16, z / 16, 30, self.seed + 27, 3) - 0.5) * 0.24 * (1 - rough)
        return np.where(out < 0.0, -0.05, out)

    def saddles(self, x, z):
        """For each pair of neighbouring summits: how far x, z are from the line between them, and how high it runs."""
        for i, ((ax, az, _, ah), (bx, bz, _, bh)) in enumerate(zip(self.peaks, self.peaks[1:])):
            ex, ez = bx - ax, bz - az
            u = np.clip(((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez), 0, 1)
            off = np.hypot(x - ax - ex * u, z - az - ez * u)
            high = ah + (bh - ah) * u
            if self.joined:
                # a crest that stays high and rises and falls along its way
                teeth = noise.fbm(x / 16, z / 16, 24, self.seed + 41 + i, 3) - 0.5
                yield off, high * (0.93 - 0.13 * np.sin(np.pi * u)) + teeth * 0.5 * np.sin(np.pi * u)
            else:
                yield off, high * (0.85 - 0.3 * np.sin(np.pi * u))

    def box(self):
        lo_x, hi_x = min(p[0] - p[2] * 1.45 for p in self.peaks), max(p[0] + p[2] * 1.45 for p in self.peaks)
        lo_z, hi_z = min(p[1] - p[2] * 1.45 for p in self.peaks), max(p[1] + p[2] * 1.45 for p in self.peaks)
        return lo_x, lo_z, hi_x, hi_z

    def model(self, winter=False):
        lo_x, lo_z, hi_x, hi_z = self.box()
        xs = np.arange(lo_x, hi_x, STEP, dtype=np.float32)
        zs = np.arange(lo_z, hi_z, STEP, dtype=np.float32)
        gx, gz = np.meshgrid(xs, zs)
        h = soft(self.height(gx, gz))
        dz, dx = np.gradient(h, STEP)
        n = np.dstack([-dx, np.ones_like(h), -dz])
        n /= np.linalg.norm(n, axis=2)[..., None]
        rows, cols = h.shape
        ids = np.arange(rows * cols).reshape(rows, cols)
        a, b, c, d = ids[:-1, :-1], ids[:-1, 1:], ids[1:, 1:], ids[1:, :-1]
        tris = np.concatenate([np.stack([a, d, c], -1).reshape(-1, 3), np.stack([a, c, b], -1).reshape(-1, 3)])
        verts = np.concatenate([np.dstack([gx, h, gz]).reshape(-1, 3), n.reshape(-1, 3)], 1).astype(np.float32)
        tris = tris[verts[tris, 1].max(1) > 0.0]

        top = max(p[3] for p in self.peaks)
        jag = noise.fbm(gx / 16, gz / 16, 30, self.seed + 31, 4, 0.6) - 0.5
        up = soft(n[..., 1], 2)
        hollow = soft(h, 6) - h
        summit = np.zeros_like(h)
        for px, pz, radius, high in self.peaks:
            near = noise.ramp(radius * 0.55 - np.hypot(gx - px, gz - pz), 0.0, radius * 0.3)
            summit = np.maximum(summit, noise.ramp(h, high * 0.62, high * 0.82) * near)
        if self.joined:
            for off, crest in self.saddles(gx, gz):
                summit = np.maximum(summit, noise.ramp(h - crest, -0.45, -0.12) * noise.ramp(0.55 - off, 0.0, 0.3))

        def snow_from(line):
            # more the higher, less the steeper, closed on the summits, its edge broken
            # more in the gullies, less on the crests
            lies = (h - line) / (top * 0.24) + (up - 0.62) * 2.2 + jag * 3.0 + np.clip(hollow * 26, -0.9, 1.5)
            return np.where(h > 0.12, lies + summit * 1.3, -1.0)

        bands = []
        line = top * 0.68 if top > 1.5 else 99.0
        if winter:
            deep = snow_from(min(line, top * 0.2) if top > 0.8 else 0.1)
            bands += [('winter', deep - 0.5), ('winter_thin', deep)]
        if not self.bare:
            snow = snow_from(line)
            bands += [('snow', snow - 0.55), ('snow_thin', snow - 0.1)]
        # what is left: the skirt at the foot, turf low down and on the ledges, scree in the gullies, rock; in winter's
        # own picture the skirt is not set apart, as only its snow is kept
        bands += [('scree' if winter else 'skirt', 0.3 + jag * 0.3 - h),
                  ('turf', np.minimum(top * 0.14 + 0.15 + jag * top * 0.4 - h, up - 0.6 + jag * 0.3)),
                  ('scree', np.minimum(hollow - 0.022 + jag * 0.05, up - 0.5)),
                  ('crag_brown', noise.fbm(gx / 16, gz / 16, 18, self.seed + 33, 3) - 0.55 + jag * 0.1),
                  ('crag_dark', 0.52 - up + jag * 0.25)]

        def at(field, where):
            col = np.clip((where[:, 0] - xs[0]) / STEP, 0, cols - 1.001)
            row = np.clip((where[:, 2] - zs[0]) / STEP, 0, rows - 1.001)
            i, j = row.astype(int), col.astype(int)
            u, v = col - j, row - i
            return ((field[i, j] * (1 - u) + field[i, j + 1] * u) * (1 - v)
                    + (field[i + 1, j] * (1 - u) + field[i + 1, j + 1] * u) * v).astype(np.float32)

        parts = []
        for name, field in bands:
            verts, mine, tris = split(verts, tris, at(field, verts))
            parts.append((name, mine))
        parts.append(('crag', tris))

        way, across, along = _faces()
        m = Model()
        for mat, t in parts:
            if len(t) == 0:
                continue
            p = verts[t.ravel(), :3]
            nn = verts[t.ravel(), 3:6]
            nn = nn / np.linalg.norm(nn, axis=1)[:, None]
            # each triangle's texture is laid from the side that faces it most squarely, so that none is drawn long
            face = np.cross(verts[t[:, 1], :3] - verts[t[:, 0], :3], verts[t[:, 2], :3] - verts[t[:, 0], :3])
            face *= np.where(face[:, 1:2] < 0, -1, 1)
            side = np.argmax(face @ way.T, axis=1).repeat(3)
            uv = np.stack([(p * across[side]).sum(1), (p * along[side]).sum(1)], 1)
            m.add(mat, p, nn, uv, np.arange(len(p)).reshape(-1, 3))
        # fallen blocks about the foot, so that it does not end in one line
        g = rng(self.seed, 7)
        for px, pz, radius, high in self.peaks:
            for _ in range(int(radius * 26)):
                a, d = g.uniform(0, 2 * np.pi), radius * g.uniform(0.6, 1.05)
                x, z = px + np.cos(a) * d, pz + np.sin(a) * d
                size = g.uniform(0.03, 0.085) * (1 + 1.2 * (g.random() < 0.07))
                y = max(float(self.height(np.float32([x]), np.float32([z]))[0]), 0.0)
                m.rock('crag' if g.random() < 0.6 else 'crag_brown', (x, y + size * 0.2, z), size, size * 0.7, size,
                       int(g.integers(1 << 30)), 0.3)
        return m
