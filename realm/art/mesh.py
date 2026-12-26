"""Shapes the art is modelled from. One world unit is a tile; y is up, +x goes toward +tx and +z toward +ty. The camera
sees the tops and the +x and +z faces; the sun stands over the -x, +z side, so +z faces are lit and +x faces shaded.

A `Model` is a bag of triangles sorted by material name. Texture coordinates are laid on each face in world units, so
that a material has one grain size on whatever it covers."""
import numpy as np

UP = np.array([0.0, 1.0, 0.0])


def v(*a):
    return np.array(a, np.float64)


def unit(a):
    n = np.linalg.norm(a)
    return a / n if n > 1e-12 else a


def rng(*seed):
    return np.random.default_rng([int(s) & 0xFFFFFFFF for s in seed])


class Model:
    def __init__(self):
        self.parts = {}

    def _part(self, mat):
        if mat not in self.parts:
            self.parts[mat] = [[], [], 0]
        return self.parts[mat]

    def add(self, mat, pos, nrm, uv, tri):
        p = self._part(mat)
        p[0].append(np.hstack([pos, nrm, uv]).astype(np.float32))
        p[1].append(np.asarray(tri, np.int64).reshape(-1, 3) + p[2])
        p[2] += len(pos)

    def merge(self, other, at=(0, 0, 0), yaw=0.0, scale=1.0, rename=None):
        """Adds another model, turned about y by `yaw` radians, scaled and moved."""
        c, s = np.cos(yaw), np.sin(yaw)
        r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        for mat, (verts, tris, _) in other.parts.items():
            base = 0
            for vs, ts in zip(verts, tris):
                pos = (vs[:, 0:3] * scale) @ r.T + np.asarray(at, np.float64)
                nrm = vs[:, 3:6] @ r.T
                self.add(rename(mat) if rename else mat, pos, nrm, vs[:, 6:8], ts - base)
                base += len(vs)

    def meshes(self):
        for mat, (verts, tris, _) in self.parts.items():
            yield mat, np.concatenate(verts), np.concatenate(tris).astype(np.uint32)

    def bounds(self):
        lo = np.min([v[:, :3].min(0) for _, v, _ in self.meshes()], axis=0)
        hi = np.max([v[:, :3].max(0) for _, v, _ in self.meshes()], axis=0)
        return lo, hi

    # --- flat faces -----------------------------------------------------------------------------------------------
    def poly(self, mat, pts, uv=None, out=None, offset=(0.0, 0.0), turn=False):
        """A flat convex face. `out` says which side its normal is on. Without `uv` the face is mapped in its own plane:
        u level, v up the face."""
        pts = [np.asarray(p, np.float64) for p in pts]
        n = unit(np.cross(pts[1] - pts[0], pts[2] - pts[0]))
        if np.linalg.norm(n) < 0.5:
            n = unit(np.cross(pts[2] - pts[0], pts[-1] - pts[0]))
        if out is not None and np.dot(n, out) < 0:
            n = -n
        if uv is None:
            if abs(n[1]) > 0.999:
                tu, tv = v(1, 0, 0), v(0, 0, -1)
            else:
                tu = unit(np.cross(UP, n))
                tv = unit(np.cross(n, tu))
            if turn:
                tu, tv = tv, -tu
            uv = [(np.dot(p, tu) + offset[0], np.dot(p, tv) + offset[1]) for p in pts]
        count = len(pts)
        tri = [(0, i, i + 1) for i in range(1, count - 1)]
        self.add(mat, np.array(pts), np.tile(n, (count, 1)), np.array(uv, np.float64), tri)

    def box(self, mat, c, size, yaw=0.0, turn=False, offset=(0.0, 0.0), skip=(), bevel=0.0, jitter=0.0, seed=0):
        """A box with its middle at `c`. `jitter` pushes the corners about, for hewn stone and old wood."""
        hx, hy, hz = [s / 2 for s in size]
        cs, sn = np.cos(yaw), np.sin(yaw)
        r = np.array([[cs, 0, sn], [0, 1, 0], [-sn, 0, cs]])
        corners = {}
        g = rng(seed, 7) if jitter else None
        for i in (-1, 1):
            for j in (-1, 1):
                for k in (-1, 1):
                    p = v(i * hx, j * hy, k * hz)
                    if jitter:
                        p += g.uniform(-jitter, jitter, 3)
                    corners[(i, j, k)] = r @ p + c
        faces = {
            '+x': ([(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)], (1, 0, 0)),
            '-x': ([(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)], (-1, 0, 0)),
            '+z': ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], (0, 0, 1)),
            '-z': ([(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)], (0, 0, -1)),
            '+y': ([(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)], (0, 1, 0)),
            '-y': ([(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], (0, -1, 0)),
        }
        for name, (keys, out) in faces.items():
            if name in skip:
                continue
            self.poly(mat, [corners[k] for k in keys], out=r @ v(*out), turn=turn, offset=offset)

    def beam(self, mat, a, b, thick, depth=None, up=UP):
        """A square timber from `a` to `b`, its grain along it."""
        a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
        d = b - a
        length = np.linalg.norm(d)
        d = d / length
        side = np.cross(d, up)
        if np.linalg.norm(side) < 1e-6:
            side = np.cross(d, v(1, 0, 0))
        side = unit(side)
        other = unit(np.cross(side, d))
        w, h = thick / 2, (depth or thick) / 2
        ring = [side * w + other * h, -side * w + other * h, -side * w - other * h, side * w - other * h]
        outs = [other, -side, -other, side]
        g = float(np.dot(a, v(1.3, 2.1, 0.7)))
        for i in range(4):
            p, q = ring[i], ring[(i + 1) % 4]
            across = thick if i % 2 == 0 else (depth or thick)
            self.poly(mat, [a + p, b + p, b + q, a + q],
                      uv=[(g, i * 0.31), (g + length, i * 0.31), (g + length, i * 0.31 + across), (g, i * 0.31 + across)],
                      out=outs[i])
        self.poly(mat, [b + r for r in ring], out=d)
        self.poly(mat, [a + r for r in ring[::-1]], out=-d)

    # --- round things ---------------------------------------------------------------------------------------------
    def lathe(self, mat, c, profile, sides=12, smooth=True, yaw=0.0, squash=(1.0, 1.0), lumpy=0.0, seed=0):
        """Turns `profile` [(radius, height)...] about the upright through `c`."""
        g = rng(seed, 11)
        angles = np.linspace(0, 2 * np.pi, sides + 1) + yaw
        bumps = g.uniform(1 - lumpy, 1 + lumpy, (len(profile), sides))
        bumps = np.concatenate([bumps, bumps[:, :1]], axis=1)
        grid = np.array([[(np.cos(a) * r * squash[0] * bumps[i, j], h, np.sin(a) * r * squash[1] * bumps[i, j])
                          for j, a in enumerate(angles)] for i, (r, h) in enumerate(profile)]) + np.asarray(c, np.float64)
        radius = max(r for r, _ in profile) or 1.0
        along = np.concatenate([[0], np.cumsum([np.hypot(profile[i + 1][0] - profile[i][0],
                                                         profile[i + 1][1] - profile[i][1])
                                                for i in range(len(profile) - 1)])])
        around = np.linspace(0, 2 * np.pi * radius, sides + 1)
        for i in range(len(profile) - 1):
            for j in range(sides):
                quad = [grid[i, j], grid[i, j + 1], grid[i + 1, j + 1], grid[i + 1, j]]
                uv = [(around[j], along[i]), (around[j + 1], along[i]), (around[j + 1], along[i + 1]),
                      (around[j], along[i + 1])]
                mid = np.mean(quad, axis=0) - v(c[0], np.mean([q[1] for q in quad]), c[2])
                dr, dh = profile[i + 1][0] - profile[i][0], profile[i + 1][1] - profile[i][1]
                flat = unit(v(mid[0], 0, mid[2]))
                out = unit(flat * dh - UP * dr) if (abs(dh) + abs(dr)) > 1e-9 else flat
                if not smooth:
                    a, b = quad[1] - quad[0], quad[3] - quad[0]
                    n = np.cross(a, b)
                    if np.linalg.norm(n) < 1e-10:
                        n = np.cross(quad[2] - quad[1], quad[3] - quad[1])
                    n = unit(n)
                    if np.dot(n, out) < 0:
                        n = -n
                    normals = np.tile(n, (4, 1))
                else:
                    normals = []
                    for p, k in zip(quad, (i, i, i + 1, i + 1)):
                        f = unit(v(p[0] - c[0], 0, p[2] - c[2]))
                        if np.linalg.norm(f) < 0.5:
                            f = flat
                        normals.append(unit(f * dh - UP * dr) if (abs(dh) + abs(dr)) > 1e-9 else f)
                    normals = np.array(normals)
                    normals[np.array([np.dot(n, out) for n in normals]) < -0.5] *= -1
                self.add(mat, np.array(quad), normals, np.array(uv), [(0, 1, 2), (0, 2, 3)])

    def cylinder(self, mat, c, r, h, sides=12, top=True, taper=1.0, smooth=True, yaw=0.0):
        prof = [(r, 0.0), (r * taper, h)]
        if top:
            prof.append((0.0, h))
        self.lathe(mat, c, prof, sides, smooth, yaw)

    def cone(self, mat, c, r, h, sides=12, smooth=True, yaw=0.0):
        self.lathe(mat, c, [(r, 0.0), (0.0, h)], sides, smooth, yaw)

    def ball(self, mat, c, rx, ry=None, rz=None, sides=10, rings=7, lumpy=0.0, seed=0, yaw=0.0):
        ry, rz = ry or rx, rz or rx
        prof = [(np.sin(t), -np.cos(t) * ry) for t in np.linspace(0, np.pi, rings)]
        self.lathe(mat, c, prof, sides, True, yaw, (rx, rz), lumpy, seed)

    def capsule(self, mat, a, b, r0, r1=None, sides=8):
        """A rounded limb from `a` to `b`."""
        a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
        r1 = r0 if r1 is None else r1
        d = b - a
        length = np.linalg.norm(d)
        if length < 1e-6:
            return self.ball(mat, a, r0)
        d = d / length
        x = unit(np.cross(d, v(0, 0, 1)) if abs(d[2]) < 0.9 else np.cross(d, v(1, 0, 0)))
        z = np.cross(x, d)
        prof = [(r0 * np.sin(t), -r0 * np.cos(t)) for t in (0.0, np.pi / 4, np.pi / 2)]
        prof += [(r1 * np.sin(t), length - r1 * np.cos(t)) for t in (np.pi / 2, 3 * np.pi / 4, np.pi)]
        angles = np.linspace(0, 2 * np.pi, sides + 1)
        grid = np.array([[a + x * np.cos(q) * r + d * h + z * np.sin(q) * r for q in angles] for r, h in prof])
        nrm = []
        for i, (r, h) in enumerate(prof):
            centre = a + d * (0 if i < 3 else length)
            nrm.append([unit(p - centre) for p in grid[i]])
        nrm = np.array(nrm)
        for i in range(len(prof) - 1):
            for j in range(sides):
                ids = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                self.add(mat, np.array([grid[k] for k in ids]), np.array([nrm[k] for k in ids]),
                         np.array([(k[1] / sides, prof[k[0]][1]) for k in ids]), [(0, 1, 2), (0, 2, 3)])

    def rock(self, mat, c, rx, ry, rz, seed, rough=0.22, facets=3):
        """A broken stone: a ball pushed in and out, shaded flat."""
        g = rng(seed, 3)
        t = (1 + 5 ** 0.5) / 2
        pts = [unit(v(*p)) for p in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t),
                                     (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
        tri = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2),
               (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11),
               (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        for _ in range(max(facets - 2, 0)):
            mids, new = {}, []
            def mid(i, j):
                k = (min(i, j), max(i, j))
                if k not in mids:
                    mids[k] = len(pts)
                    pts.append(unit(pts[i] + pts[j]))
                return mids[k]
            for a, b, d in tri:
                ab, bd, da = mid(a, b), mid(b, d), mid(d, a)
                new += [(a, ab, da), (b, bd, ab), (d, da, bd), (ab, bd, da)]
            tri = new
        scale = g.uniform(1 - rough, 1 + rough, len(pts))
        moved = [np.asarray(c) + p * s * v(rx, ry, rz) for p, s in zip(pts, scale)]
        for a, b, d in tri:
            face = [moved[a], moved[b], moved[d]]
            self.poly(mat, face, out=np.mean(face, axis=0) - c)

    def card(self, mat, c, wide, high, normal, spin=0.0, shade=None, uv=(0, 0, 1, 1)):
        """A flat leaf or tuft: a textured square facing `normal`. Its picture's alpha cuts it out. `shade` is the
        normal it is lit by, when not its own, so that a crown of them reads as one round mass."""
        normal = unit(np.asarray(normal, np.float64))
        a = unit(np.cross(UP if abs(normal[1]) < 0.95 else v(1, 0, 0), normal))
        b = np.cross(normal, a)
        a, b = a * np.cos(spin) + b * np.sin(spin), b * np.cos(spin) - a * np.sin(spin)
        c = np.asarray(c, np.float64)
        pts = [c - a * wide / 2 - b * high / 2, c + a * wide / 2 - b * high / 2,
               c + a * wide / 2 + b * high / 2, c - a * wide / 2 + b * high / 2]
        u0, v0, u1, v1 = uv
        n = unit(shade) if shade is not None else normal
        self.add(mat, np.array(pts), np.tile(n, (4, 1)), np.array([(u0, v0), (u1, v0), (u1, v1), (u0, v1)]),
                 [(0, 1, 2), (0, 2, 3)])
