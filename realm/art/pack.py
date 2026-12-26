"""Draws every picture of the game, cuts each out with its shadow and packs them into one sheet.

    python3 pack.py RENDERER WORK SHEET_WEBP TABLE_BLOOD [--reuse] [--only PREFIX]

`--reuse` cuts again from what was drawn before. `--only` draws the things whose names begin so, into WORK/proof.png,
and writes neither the sheet nor the table."""
import os
import sys
import time

import numpy as np
from PIL import Image

import flat
import job
import mats
import noise
import people
import roster
import table
from mesh import Model

STYLE = mats.CHOSEN
PPU = flat.TILE / np.sqrt(2)
FRAME, WIDE = 2048, 4096
# What a phone and a browser hold, a side.
MOST = 4096
BLUE_GREY = (255, 255, 255)

lin, srgb = job.lin, job.srgb
lum = lambda c: c @ np.array([0.2126, 0.7152, 0.0722], np.float32)


def ground_plane():
    m = Model()
    m.poly('ground_catch', [(-40, 0, -40), (40, 0, -40), (40, 0, 40), (-40, 0, 40)], out=(0, 1, 0))
    return m


def layout(things):
    """Lays the things' cells on frames: [[(thing, ax, ay, (l, r, u, d) in pixels)]]."""
    boxes = []
    for t in things:
        left, right, up, down = [int(np.ceil(v * PPU)) for v in t.reach]
        boxes.append((t, (left, right, up, down)))
    boxes.sort(key=lambda b: (-(b[1][2] + b[1][3]), b[0].name))
    frames, frame, x, y, row = [], [], 4, 4, 0
    for t, (left, right, up, down) in boxes:
        w, h = left + right, up + down
        if x + w + 4 > FRAME:
            x, y, row = 4, y + row + 8, 0
        if y + h + 4 > FRAME:
            frames.append(frame)
            frame, x, y, row = [], 4, 4, 0
        frame.append((t, x + left, y + up, (left, right, up, down)))
        x += w + 8
        row = max(row, h)
    if frame:
        frames.append(frame)
    return frames


def stand_at(ax, ay):
    """Where on the ground a thing stands whose foot is at pixel ax, ay of a frame."""
    # the camera is far but not endlessly so: what is nearer is drawn a hair larger
    q = (ay - FRAME / 2) / PPU
    d = q * job.DIST / (job.DIST * 0.5 + 0.8660254 * q)
    r = (ax - FRAME / 2) / PPU * (job.DIST - 0.8660254 * d) / job.DIST
    return ((d + r) / np.sqrt(2), 0.0, (d - r) / np.sqrt(2))


def draw(renderer, work, name, frames, library, night=False, spp=40, reuse=False):
    """Draws the frames (the first two shots of the job are the bare ground and nothing at all)."""
    ground = ground_plane()
    light = library.light(night)
    shots = []
    new = lambda: job.Shot(FRAME, FRAME, (FRAME / 2, FRAME / 2), PPU, light, spp=spp, denoise=1)
    shots.append(new().add(ground))
    shots.append(new().add(ground, (0.0, -5000.0, 0.0)))
    for frame in frames:
        shot = new().add(ground)
        for thing, ax, ay, _ in frame:
            model = thing.make()
            if night:
                dark = Model()
                dark.merge(model, rename=lambda m: 'lit' if m == 'window' else m if m in ('fire', 'flame') else m + '@night')
                model = dark
            shot.add(model, stand_at(ax, ay))
        shots.append(shot)
    out = os.path.join(work, name)
    if not (reuse and os.path.exists(out + '/frames/f%d.png' % (len(shots) - 1))):
        t = time.time()
        job.render(renderer, work, name, shots, library)
        print('%s: %d frames drawn in %.0f s' % (name, len(shots), time.time() - t), flush=True)
    return out


def bleed(rgb, a, steps=3):
    """Colour carried outward into clear pixels, so that filtering never pulls in black."""
    rgb, have = rgb.copy(), a > 0.01
    for _ in range(steps):
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            take = ~have & np.roll(have, (dy, dx), (0, 1))
            rgb[take] = np.roll(rgb, (dy, dx), (0, 1))[take]
            have = have | take
    return rgb


class Cells:
    """The cut pictures: name -> (RGBA bytes, foot x, foot y)."""

    def __init__(self):
        self.all = {}

    def put(self, name, rgb, a, ax, ay, grade=True):
        """`rgb` 0..1 as it is shown, `a` its cover; trims to what is there."""
        ys, xs = np.nonzero(a > 0.012)
        if len(xs) == 0:
            return
        x0, x1 = max(xs.min() - 1, 0), min(xs.max() + 2, a.shape[1])
        y0, y1 = max(ys.min() - 1, 0), min(ys.max() + 2, a.shape[0])
        a = a[y0:y1, x0:x1]
        c = bleed(np.asarray(rgb[y0:y1, x0:x1], np.float32), a)
        if grade:
            c = mats.grade(c, STYLE)
        px = np.dstack([np.clip(c, 0, 1), a])
        self.all[name] = ((px * 255 + 0.5).astype(np.uint8), int(ax - x0), int(ay - y0))


def tinted(rgb, own):
    """A part painted in a player's colour, grey with its brightest faces white, so that the tint is what is seen."""
    bright = np.percentile(lum(rgb)[own > 0.6], 92) if (own > 0.6).any() else 1.0
    grey = lum(rgb)[..., None] * np.ones(3, np.float32)
    return srgb(np.clip(grey * (0.9 / max(bright, 1e-3)), 0, 1))


def thinned(cover):
    """How much is kept of what lies at a mountain's foot: less and less toward the edge of the whole, raggedly, so that
    the piece has no rim against the ground."""
    reach = 16
    sums = np.pad(cover, ((reach + 1, reach), (reach + 1, reach))).cumsum(0).cumsum(1)
    n = 2 * reach + 1
    inside = (sums[n:, n:] - sums[:-n, n:] - sums[n:, :-n] + sums[:-n, :-n]) / (n * n)
    h, w = cover.shape
    x, y = noise.grid((h, w))
    speck = noise.fbm(x * w / 512, y * h / 512, 40, 3, 3)
    return noise.ramp(inside + (speck - 0.5) * 0.7, 0.5, 0.97)


def cut(cells, out, frames, rename=None):
    """Takes each thing out of the drawn frames."""
    bare = job.picture(out, 0)
    for k, frame in enumerate(frames):
        lit = job.picture(out, k + 2)
        obj, _, own = job.matte(out, k + 2)
        for thing, ax, ay, (left, right, up, down) in frame:
            s = (slice(ay - up, ay + down), slice(ax - left, ax + right))
            F, O, P, B = lit[s], obj[s], own[s], bare[s]
            cover = np.clip(O + P, 0, 1)
            rgb = (F - (1 - cover[..., None]) * B) / np.maximum(cover[..., None], 1e-4)
            rgb = np.clip(rgb, 0, 1) * (cover[..., None] > 0.02)
            shade = np.clip(1 - lum(F) / np.maximum(lum(B), 1e-4), 0, 1)
            shade = np.where(shade < 0.045, 0, shade) * (1 - cover)
            # A shadow that would run off its cell fades out before the edge, and is not cut along it.
            y, x = np.mgrid[0:F.shape[0], 0:F.shape[1]]
            edge = np.minimum(np.minimum(x, F.shape[1] - 1 - x), np.minimum(y, F.shape[0] - 1 - y))
            shade = shade * np.clip(edge / 20, 0, 1)
            a = cover + shade * (1 - cover)
            name = thing.name
            if name.startswith('hair.'):
                cells.put(name, tinted(F, P), P, left, up, grade=False)
                continue
            if '_snow.' in name:
                # only the snow of it, to lie over the bare one and fade in with winter
                cells.put(name, srgb(rgb), P * thinned(cover), left, up)
                continue
            if name.startswith(('peak.', 'foothill.')):
                cover = cover * (1 - np.clip(P, 0, 1) * (1 - thinned(cover)))
            if thing.baked:
                # black, and under it in the one picture: a person's shadow walks with them
                cells.put(name, srgb(rgb) * (cover / np.maximum(a, 1e-4))[..., None], a, left, up)
            else:
                # the shadow lies flat on its own, so that it falls over what else lies or grows there
                cells.put(name, srgb(rgb), cover, left, up)
                cells.put(name + '.shadow', np.zeros_like(rgb), shade, left, up, grade=False)
            if thing.own and P.max() > 0.5:
                cells.put(name + '.own', tinted(rgb, P), P * cover, left, up, grade=False)
    return bare


def cut_night(cells, out, frames):
    for k, frame in enumerate(frames):
        lit = srgb(job.picture(out, k + 2))
        for thing, ax, ay, (left, right, up, down) in frame:
            F = lit[ay - up:ay + down, ax - left:ax + right]
            top = F.max(axis=2)
            a = np.clip((top - 0.03) * 1.6, 0, 1)
            cells.put(thing.name + '.night', F / np.maximum(top, 1e-4)[..., None], a, left, up, grade=False)


def folk_things():
    """Every picture of a person: the body in its coat, then the same again for the hair alone."""
    out = []
    for layer, locks in (('man', False), ('hair', True)):
        for pose in roster.POSES:
            for d in range(roster.SIDES):
                for f in range(roster.STEPS):
                    def make(pose=pose, f=f, d=d, locks=locks):
                        m = Model()
                        m.merge(people.man(pose, f, locks=locks), yaw=d * np.pi / 4)
                        return m
                    out.append(roster.Thing('%s.%s.%d.%d' % (layer, pose, d, f), make,
                                            roster.REACH.get(pose, roster.MAN), own=True, baked=True))
    for n in range(4):
        def make(n=n):
            m = Model()
            m.merge(people.man('fall', roster.STEPS - 1, seed=n), yaw=(n * 2 + 1) * np.pi / 4)
            return m
        out.append(roster.Thing('fallen.%d' % n, make, roster.REACH['fall'], own=True, baked=True))
    return out


def flats(cells, library, bare):
    """The ground and all that is painted flat, lit as the renderer lights level ground."""
    light = bare[FRAME // 2 - 64:FRAME // 2 + 64, FRAME // 2 - 64:FRAME // 2 + 64].reshape(-1, 3).mean(0)
    light = light / lin(np.array(library.material('ground_catch')['tint'], np.float32) / 255)
    shine = lambda rgb: srgb(np.clip(lin(rgb) * light, 0, 1))
    made = flat.paintings()
    for name, (rgb, a) in flat.tiles(made).items():
        cells.put(name, shine(rgb), a, flat.AX, flat.AY)
    for name, (rgb, a) in flat.banks(made).items():
        cells.put(name, shine(rgb), a, flat.AX, flat.AY)
    for name, (rgb, a, half) in flat.yards().items():
        _, rgb, a, ax, ay = flat.laid(name, rgb, a, half)
        cells.put(name, shine(rgb), a, ax, ay)
    for name, (rgb, a) in {**flat.foam(), **flat.fog(), **flat.air()}.items():
        cells.put(name, rgb, a, flat.AX, flat.AY - (30 if name.startswith('arrow') else 0), grade=False)


def pack(cells):
    order = sorted(cells.all.items(), key=lambda c: (-c[1][0].shape[0], c[0]))
    x, y, row = 2, 2, 0
    places = {}
    for name, (px, ox, oy) in order:
        h, w = px.shape[:2]
        if x + w + 2 > WIDE:
            x, y, row = 2, y + row + 3, 0
        places[name] = (x, y, w, h, ox, oy)
        x += w + 3
        row = max(row, h)
    sheet = np.zeros((y + row + 2, WIDE, 4), np.uint8)
    for name, (px, _, _) in order:
        x, y, w, h = places[name][:4]
        sheet[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(px, ((1, 1), (1, 1), (0, 0)), mode='edge')
    # Nothing behind clear pixels, so that the file is no larger for what is never seen.
    sheet[sheet[..., 3] == 0] = 0
    return Image.fromarray(sheet), places


def proof(cells, path):
    """The pictures of `cells` side by side on a grass ground, to look at."""
    image, _ = pack(cells)
    back = Image.new('RGBA', image.size, (104, 120, 58, 255))
    back.alpha_composite(image)
    back.crop((0, 0, max(1, image.getbbox()[2]), image.height)).convert('RGB').save(path)


def main():
    args = sys.argv[1:]
    reuse = '--reuse' in args
    only = args[args.index('--only') + 1] if '--only' in args else None
    args = [a for i, a in enumerate(args) if a not in ('--reuse', '--only') and (i == 0 or args[i - 1] != '--only')]
    renderer, work, sheet_path, table_path = args[:4]
    os.makedirs(work, exist_ok=True)
    library = mats.Library(STYLE, os.path.join(work, 'tex'))
    library.made['own'] = dict(library.material('own'), tint=BLUE_GREY)
    started = time.time()
    cells = Cells()

    things = roster.buildings() + roster.wild()
    folk = folk_things()
    if only:
        things = [t for t in things + folk if t.name.startswith(tuple(only.split(',')))]
        folk = []
    frames = layout(things)
    out = draw(renderer, work, 'things', frames, library, reuse=reuse)
    bare = cut(cells, out, frames)
    lit = [t for t in things if t.night]
    if lit:
        frames = layout(lit)
        cut_night(cells, draw(renderer, work, 'night', frames, library, night=True, spp=16, reuse=reuse), frames)
    if only:
        proof(cells, os.path.join(work, 'proof.png'))
        print('%d pictures in %.0f s' % (len(cells.all), time.time() - started))
        return
    # The people are many small models: a few frames to a job, so that no job is too large to hold.
    frames = layout(folk)
    for i in range(0, len(frames), 2):
        few = frames[i:i + 2]
        cut(cells, draw(renderer, work, 'folk%d' % (i // 2), few, library, spp=32, reuse=reuse), few)
    flats(cells, library, bare)
    image, places = pack(cells)
    if max(image.size) > MOST:
        raise SystemExit('the sheet is %dx%d; phones and the web shrink a picture over %d a side' % (*image.size, MOST))
    # WebP at this quality is under half a PNG's size and shows no difference at three times; alpha is kept exactly.
    image.save(sheet_path, 'WEBP', quality=92, method=6)
    with open(table_path, 'w') as f:
        f.write(table.table(places, image.width, image.height))
    print('%d sprites in %dx%d, %.1f MB of texture, %.1f MB file, %.0f s in all' % (
        len(places), image.width, image.height, image.width * image.height * 4 / 1e6,
        os.path.getsize(sheet_path) / 1e6, time.time() - started))


if __name__ == '__main__':
    main()
