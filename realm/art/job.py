"""Writes what the renderer (realm_art.film) reads, runs it, and reads back the pictures."""
import os, struct, subprocess
import numpy as np
from PIL import Image

import exr

lin = lambda c: np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - 0.055)


# How far the camera stands, as the film has it.
DIST = 2000.0


class Shot:
    """One picture to draw: `wide` by `high` pixels, the world's 0, 0, 0 at `anchor`, `ppu` pixels to a world unit."""

    def __init__(self, wide, high, anchor, ppu, light, spp=48, denoise=0):
        self.wide, self.high, self.anchor, self.ppu = wide, high, anchor, ppu
        self.light, self.spp, self.denoise = light, spp, denoise
        self.stands, self.lamps = [], []

    def lamp(self, at, color, softening2=0.03):
        """A small lamp of its own: a hearth or a candle. What it gives falls off with the square of the distance."""
        self.lamps.append(struct.pack('<3f3ff', *at, *color, softening2))
        return self

    def add(self, model, at=(0.0, 0.0, 0.0), yaw=0.0, scale=1.0):
        self.stands.append((model, at, yaw, scale))
        return self


def _text(s):
    b = s.encode()
    return struct.pack('<I', len(b)) + b + b'\0' * (-len(b) % 4)


def write(path, shots, library):
    """`library` answers `material(name)` with what a material is and where its textures lie."""
    wide, high = shots[0].wide, shots[0].high
    textures, materials, meshes = [], [], []
    tex_ids, mat_ids, model_ids = {}, {}, {}

    def texture(p):
        if p is None:
            return 0
        if p not in tex_ids:
            tex_ids[p] = len(textures) + 1
            textures.append(p)
        return tex_ids[p]

    def material(name):
        if name not in mat_ids:
            m = library.material(name)
            tint = lin(np.array(m['tint'], np.float32) / 255)
            glow = tint * m.get('glow', 0.0)
            if m.get('glow', 0.0) > 0:
                tint = tint * 0
            mat_ids[name] = len(materials)
            materials.append(struct.pack('<3ff3f3IfIf', *tint, m.get('rough', 0.85), *glow, texture(m.get('albedo')),
                                         texture(m.get('normal')), texture(m.get('alpha')),
                                         m.get('bump', 1.0), m.get('group', 1), m.get('through', 0.0)))
        return mat_ids[name]

    def parts(model):
        if id(model) not in model_ids:
            out = []
            for mat, verts, tris in model.meshes():
                dense = library.material(mat).get('dense', 1.0)
                verts = verts.copy()
                verts[:, 6:8] *= dense
                out.append((len(meshes), material(mat)))
                meshes.append(struct.pack('<II', len(verts), tris.size) + verts.astype('<f4').tobytes()
                              + tris.astype('<u4').tobytes())
            model_ids[id(model)] = out
        return model_ids[id(model)]

    body = []
    for s in shots:
        assert (s.wide, s.high) == (wide, high), 'one job draws one size'
        inst = []
        for model, at, yaw, scale in s.stands:
            c, n = np.cos(yaw), np.sin(yaw)
            sx, sy, sz = scale if isinstance(scale, tuple) else (scale, scale, scale)
            pose = [c * sx, 0, -n * sx, 0, sy, 0, n * sz, 0, c * sz, at[0], at[1], at[2]]
            for mesh, mat in parts(model):
                inst.append(struct.pack('<II12f', mesh, mat, *pose))
        L = s.light
        sun = np.array(L['sun'], np.float64)
        sun /= np.linalg.norm(sun)
        body.append(struct.pack('<3f3f3f3ff3fIIII', s.ppu, s.anchor[0], s.anchor[1], *L['env'], *L['zenith'], *sun,
                                L['radius'], *L['color'], s.spp, s.denoise, len(inst), len(s.lamps))
                    + b''.join(s.lamps) + b''.join(inst))
    with open(path, 'wb') as f:
        f.write(b'RLM1' + struct.pack('<II', wide, high))
        f.write(struct.pack('<I', len(textures)) + b''.join(_text(t) for t in textures))
        f.write(struct.pack('<I', len(meshes)) + b''.join(meshes))
        f.write(struct.pack('<I', len(materials)) + b''.join(materials))
        f.write(struct.pack('<I', len(body)) + b''.join(body))


def render(binary, work, name, shots, library, matte=True, queue=None):
    """Draws `shots` (all one size) and gives back the folder of them, `f0.png`..."""
    out = os.path.join(work, name)
    frames, aov = os.path.join(out, 'frames'), os.path.join(out, 'aov')
    os.makedirs(aov, exist_ok=True)
    os.makedirs(frames, exist_ok=True)
    job = os.path.join(out, 'job.bin')
    write(job, shots, library)
    env = dict(os.environ, REALM_JOB=job)
    if matte:
        env.update(BLOODSHOT_AOV='matte', BLOODSHOT_AOV_DIR=aov)
    at = ','.join('f%d' % i for i in range(len(shots)))
    cmd = [binary, '--stills', frames, '--at', at, '--size', '%dx%d' % (shots[0].wide, shots[0].high), '--scale', '1']
    if queue:
        cmd = ['sh', queue] + cmd
    subprocess.run(cmd, env=env, check=True, stdout=subprocess.DEVNULL)
    return out


def picture(out, i):
    """A drawn picture in linear light, as it was rendered."""
    png = np.asarray(Image.open('%s/frames/f%d.png' % (out, i)).convert('RGB'), np.float32) / 255
    return lin(png)


def matte(out, i):
    """How much of each pixel is the thing, the ground that catches shadows, and the part in a player's colour."""
    m = exr.read('%s/aov/f%d_matte.exr' % (out, i))
    return np.clip(m['R'], 0, 1), np.clip(m['G'], 0, 1), np.clip(m['B'], 0, 1)
