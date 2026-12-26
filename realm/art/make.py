"""Renders every frame of the art film, cuts each out of its ground and packs them into one sheet.

usage: make.py ART_BINARY WORK_DIR SHEET_PNG TABLE_BLOOD
"""
import os, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import exr

FRAME, AX, AY, WIDE = 384, 192, 288, 2048

lin = lambda v: np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)
srgb = lambda v: np.where(v <= 0.0031308, v * 12.92, 1.055 * np.maximum(v, 0) ** (1 / 2.4) - 0.055)
lum = lambda v: v @ np.array([0.2126, 0.7152, 0.0722], np.float32)

def render(binary, work):
    env = dict(os.environ, REALM_LIST='1')
    out = subprocess.run([binary], env=env, capture_output=True, text=True, check=True).stderr
    names = [line.split(' ', 1)[1] for line in out.splitlines()]
    frames = os.path.join(work, 'frames')
    aov = os.path.join(work, 'aov')
    os.makedirs(aov, exist_ok=True)
    env = dict(os.environ, BLOODSHOT_AOV='matte', BLOODSHOT_AOV_DIR=aov)
    at = ','.join('f%d' % i for i in range(len(names)))
    subprocess.run([binary, '--stills', frames, '--at', at, '--size', '%dx%d' % (FRAME, FRAME), '--scale', '1'],
                   env=env, check=True, stdout=subprocess.DEVNULL)
    return names

def load(work, i):
    png = np.asarray(Image.open('%s/frames/f%d.png' % (work, i)).convert('RGB'), np.float32) / 255
    m = exr.read('%s/aov/f%d_matte.exr' % (work, i))
    return lin(png), np.clip(m['R'], 0, 1), np.clip(m['B'], 0, 1)

def cut(work, names):
    """name -> (rgb in linear light, alpha)"""
    void = load(work, names.index('void'))[0]
    bare = load(work, names.index('bare'))[0]
    flat = ('grass', 'water', 'sand', 'wood', 'hills', 'farm')
    out = {}
    for i, name in enumerate(names):
        if name in ('void', 'bare'):
            continue
        F, obj, own = load(work, i)
        if name.endswith('.night'):
            a = np.clip(F.max(axis=2) * 1.6, 0, 1)
            rgb = F / np.maximum(F.max(axis=2), 1e-4)[..., None]
            out[name] = (rgb, a)
            continue
        if name.startswith('hair.'):
            # the picture is only for its hair, grey there
            bright = np.percentile(lum(F)[own > 0.6], 92) if (own > 0.6).any() else 1
            out[name] = (np.clip(F * (0.9 / max(bright, 1e-3)), 0, 1), own)
            continue
        cover = np.clip(obj + own, 0, 1)
        behind = void if name.startswith(flat) else bare
        rgb = (F - (1 - cover[..., None]) * behind) / np.maximum(cover[..., None], 1e-4)
        rgb = np.clip(rgb, 0, 1) * (cover[..., None] > 0.02)
        if name.startswith(flat) and name != 'farm':
            out[name] = floor(rgb, cover)
        elif not name.startswith(flat):
            shade = np.clip(1 - lum(F) / np.maximum(lum(bare), 1e-4), 0, 1)
            shade = np.where(shade < 0.035, 0, shade) * (1 - cover)
            # A shadow that would run off the frame fades out before its edge, and is not cut along it.
            y, x = np.mgrid[0:FRAME, 0:FRAME]
            shade = shade * np.clip(np.minimum(np.minimum(x, y), FRAME - 1 - np.maximum(x, y)) / 48, 0, 1)
            a = cover + shade * (1 - cover)
            out[name] = (rgb * (cover / np.maximum(a, 1e-4))[..., None], a)
        else:
            out[name] = (rgb, cover)
        if own.max() > 0.5 and not name.endswith('.night'):
            # the parts painted in a player's colour, grey here and tinted when drawn
            # its brightest faces white, so that the colour it is tinted with is the colour seen
            bright = np.percentile(lum(rgb)[own > 0.6], 92) if (own > 0.6).any() else 1
            out[name + '.own'] = (np.clip(rgb * (0.9 / max(bright, 1e-3)), 0, 1), own)
    out.update(banks(out['sand.0'], 'shore'))
    out.update(banks(out['grass.0'], 'meadow'))
    out.update(banks(out['wood.0'], 'litter'))
    out.update(banks(out['hills.0'], 'scree'))
    out.update(foam())
    out.update(fog())
    out.update(air())
    return out

def diamond():
    """Where the pixels of a frame lie on its tile: `u` toward +tx and `v` toward +ty, -0.5 to 0.5 across it."""
    y, x = np.mgrid[0:FRAME, 0:FRAME].astype(np.float32)
    u = ((x + 0.5 - AX) / 64 + (y + 0.5 - AY) / 32) / 2
    v = ((y + 0.5 - AY) / 32 - (x + 0.5 - AX) / 64) / 2
    return u, v

def over(d):
    """1 where `d` is positive, softened over a pixel."""
    return np.clip(d / 0.0175 + 0.5, 0, 1)

def ground_mask(u, v, back=0.52):
    """A tile's own shape, past its edges on every side. The tiles toward +tx and +ty are drawn after it and cover
    what reaches under them. On the other two sides it is whole at the seam, over the tile drawn before: two soft edges
    there would let that tile's ground show through as a thin line."""
    return over(0.533 - u) * over(0.533 - v) * over(u + back) * over(v + back)

# How far back a piece that lies on a tile reaches: further than the tile, so that it covers all of the tile's edge.
OVER = 0.54

def floor(rgb, cover):
    """A ground picture cut to the tile's shape, its colour carried out from the middle: the renderer's own edges are
    soft, and show the box's sides."""
    u, v = diamond()
    core = (np.abs(u) <= 0.49) & (np.abs(v) <= 0.49) & (cover > 0.98)
    return bleed(rgb, core.astype(np.float32), 8), ground_mask(u, v)

def ways(u, v):
    """For each of the eight neighbours, how far each pixel is from it: the four sides (+tx, +ty, -tx, -ty), then the
    four corners between them; with the reach of its wave."""
    # Level at the tile's ends, so that pieces side by side meet.
    wave = lambda t: 0.22 - 0.05 * np.cos(2 * np.pi * t + np.pi) + 0.028 * np.sin(4 * np.pi * t)
    out = [(0.5 - u, wave(v)), (0.5 - v, wave(u)), (u + 0.5, wave(-v)), (v + 0.5, wave(-u))]
    for cu, cv in ((0.5, 0.5), (-0.5, 0.5), (-0.5, -0.5), (0.5, -0.5)):
        out.append((np.hypot(u - cu, v - cv), np.float32(0.17)))
    return out

def flat_colour(c):
    return np.ones((FRAME, FRAME, 3), np.float32) * lin(np.float32(c))

def banks(land, kind):
    """The next tile's ground reaching into this one."""
    u, v = diamond()
    return {'%s.%d' % (kind, i): (land[0], over(wide - far) * ground_mask(u, v, OVER)) for i, (far, wide) in enumerate(ways(u, v))}

def foam():
    """What water has along a shore: it pales into the shallows, with a white line where it meets the sand. It lies
    under the sand's own piece, so that two of them cross without a mark."""
    u, v = diamond()
    out = {}
    for i, (far, wide) in enumerate(ways(u, v)):
        line = over(wide + 0.052 - far) * 0.85
        shallow = np.clip(1 - (far - wide) / 0.72, 0, 1) ** 2 * 0.6
        a = line + shallow * (1 - line)
        c = (flat_colour([0.86, 0.95, 0.95]) * (line / np.maximum(a, 1e-4))[..., None]
             + flat_colour([0.55, 0.76, 0.80]) * (shallow * (1 - line) / np.maximum(a, 1e-4))[..., None])
        out['foam.%d' % i] = (c, a * ground_mask(u, v))
    return out

# What the app paints behind the map: the pieces that fade into it are the same colour.
MIST = [0.41, 0.47, 0.55]

def fog():
    """Where what is known ends: the mist reaches into the tile from the unknown neighbour, and a veil for the tiles
    barely seen."""
    u, v = diamond()
    out = {}
    for i, (far, _) in enumerate(ways(u, v)):
        t = np.clip(1 - far / 0.62, 0, 1)
        out['fog.%d' % i] = (flat_colour(MIST), t * t * (3 - 2 * t) * ground_mask(u, v, OVER))
    out['veil'] = (flat_colour(MIST), ground_mask(u, v) * 0.34)
    return out

def air():
    """The warm light round a lit window, and the drifting mist: soft, and drawn by hand."""
    y, x = np.mgrid[0:FRAME, 0:FRAME].astype(np.float32)
    dx, dy = x - AX, (y - AY) * 2
    r = np.hypot(dx, dy) / 120
    pool = np.clip(1 - r * r, 0, 1) ** 2 * 0.8
    out = {'pool': (flat_colour([1.0, 0.70, 0.36]), pool)}
    grain = np.random.default_rng(7)
    for i in range(2):
        soft = np.zeros_like(r)
        for _ in range(9):
            cx, cy = grain.uniform(-90, 90), grain.uniform(-50, 50)
            soft += np.exp(-(((dx - cx) / 52) ** 2 + ((dy - cy) / 52) ** 2))
        a = np.clip(soft * 0.55, 0, 0.92) * np.clip((1 - np.hypot(dx / 180, dy / 130)) * 2.5, 0, 1)
        out['mist.%d' % i] = (flat_colour([0.56, 0.63, 0.73]), a)
    for i in range(4):
        # An arrow in flight: down-right, down-left, up-left, up-right.
        ux, uy = ((0.894, 0.447), (-0.894, 0.447), (-0.894, -0.447), (0.894, -0.447))[i]
        fx, fy = x - AX, y - (AY - 30)
        along, off = fx * ux + fy * uy, np.abs(fy * ux - fx * uy)
        shaft = np.clip(2.2 - off, 0, 1) * np.clip(20 - np.abs(along), 0, 1)
        head = np.clip(5.5 - off - (along - 14) * 0.5, 0, 1) * ((along > 14) & (along < 25))
        out['arrow.%d' % i] = (flat_colour([0.24, 0.17, 0.12]), np.maximum(shaft, head))
    puff = np.zeros_like(r)
    for _ in range(14):
        cx, cy = grain.uniform(-44, 44), grain.uniform(-18, 18)
        puff += np.exp(-(((dx - cx) / 24) ** 2 + ((dy - cy * 2) / 30) ** 2))
    out['dust'] = (flat_colour([0.80, 0.73, 0.60]), np.clip(puff * 0.35, 0, 0.75) * np.clip((1 - np.hypot(dx / 90, dy / 90)) * 2.5, 0, 1))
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

def pack(sprites):
    cells = []
    for name, (rgb, a) in sprites.items():
        ys, xs = np.nonzero(a > 0.012)
        if len(xs) == 0:
            continue
        x0, x1, y0, y1 = max(xs.min() - 1, 0), min(xs.max() + 2, FRAME), max(ys.min() - 1, 0), min(ys.max() + 2, FRAME)
        c = bleed(rgb[y0:y1, x0:x1], a[y0:y1, x0:x1])
        s = srgb(c)
        if not name.endswith('.night') and name != 'pool' and not name.startswith(('fog', 'veil', 'foam')):
            grey = lum(s)[..., None]
            s = np.clip(grey + 1.2 * (s - grey), 0, 1)
        px = np.dstack([s, a[y0:y1, x0:x1]])
        cells.append((name, (px * 255 + 0.5).astype(np.uint8), int(x0 - AX), int(y0 - AY)))
    cells.sort(key=lambda c: (-c[1].shape[0], c[0]))
    x = y = row = 2
    row = 0
    places = {}
    for name, px, ox, oy in cells:
        h, w = px.shape[:2]
        if x + w + 2 > WIDE:
            x, y, row = 2, y + row + 3, 0
        places[name] = [x, y, w, h, ox, oy]
        x += w + 3
        row = max(row, h)
    high = y + row + 2
    sheet = np.zeros((high, WIDE, 4), np.uint8)
    for name, px, ox, oy in cells:
        x, y, w, h = places[name][:4]
        sheet[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(px, ((1, 1), (1, 1), (0, 0)), mode='edge')
    return Image.fromarray(sheet), places

def cut_of(places, name):
    # A hood or a helmet can hide all of the hair: a clear pixel of the sheet then.
    x, y, w, h, ox, oy = places.get(name, [0, 0, 1, 1, 0, 0]) if name.startswith('hair.') else places[name]
    return 'ui.Cut { x: %du16, y: %du16, w: %du16, h: %du16, foot_x: %di16, foot_y: %di16 }' % (x, y, w, h, -ox, -oy)

def table(places, wide, high):
    """The Blood table: a function for each kind of picture, so that nothing is named by a word at run time."""
    lines = ['/// Written by art/make.py: where each picture is in assets/sheet.png.', 'namespace realm', '',
             'pub const SHEET_WIDE: u32 = %du32' % wide, 'pub const SHEET_HIGH: u32 = %du32' % high]
    def pick(name, args, names, default=None):
        lines.append('')
        if args:
            lines.append('pub fn %s(n: u64) -> ui.Cut {' % name)
            for i, n in enumerate(names[:-1]):
                lines.append('    if n %% %du64 == %du64 { return %s }' % (len(names), i, cut_of(places, n)))
            lines.append('    %s' % cut_of(places, names[-1]))
            lines.append('}')
        else:
            lines.append('pub fn %s() -> ui.Cut { %s }' % (name, cut_of(places, names[0])))
    for kind, many in (('grass', 4), ('water', 2), ('sand', 2), ('wood', 2), ('hills', 2), ('gold', 2), ('stone', 2), ('mist', 2)):
        pick('%s_cut' % kind, True, ['%s.%d' % (kind, i) for i in range(many)])
    pick('tree_cut', True, ['oak', 'pine', 'birch'])
    for kind, what in (('shore', 'The sand of the next tile reaching into water'), ('meadow', 'The grass of the next tile reaching in'),
                       ('litter', 'The wood\'s floor of the next tile reaching in'), ('scree', 'The stony ground of the next tile reaching in'),
                       ('foam', 'What lies under the sand along a shore'), ('fog', 'The mist of an unseen neighbour reaching in')):
        lines.append('')
        lines.append('/// %s: sides 0 to 3 toward +tx, +ty, -tx, -ty, then the corners between.' % what)
        lines.append('pub fn %s_cut(side: u64) -> ui.Cut {' % kind)
        for i in range(7):
            lines.append('    if side == %du64 { return %s }' % (i, cut_of(places, '%s.%d' % (kind, i))))
        lines.append('    %s' % cut_of(places, '%s.7' % kind))
        lines.append('}')
    pick('farm_cut', False, ['farm'])
    pick('fallen_cut', True, ['fallen.%d' % i for i in range(4)])
    pick('fallen_own_cut', True, ['fallen.%d.own' % i for i in range(4)])
    pick('dust_cut', False, ['dust'])
    pick('arrow_cut', True, ['arrow.%d' % i for i in range(4)])
    lines.append('')
    lines.append('/// A tile of wall: along +tx, along +ty, a corner, the gates on each; then the same in stone.')
    lines.append('pub fn wall_cut(n: u64) -> ui.Cut {')
    for i in range(9):
        lines.append('    if n == %du64 { return %s }' % (i, cut_of(places, 'wall.%d' % i)))
    lines.append('    %s' % cut_of(places, 'wall.9'))
    lines.append('}')
    lines.append('')
    lines.append('/// The owner\'s colour on a corner or a gate, numbered as `wall_cut`.')
    lines.append('pub fn wall_own_cut(n: u64) -> Option<ui.Cut> {')
    for i in (2, 3, 4, 7, 8, 9):
        lines.append('    if n == %du64 { return .Some(%s) }' % (i, cut_of(places, 'wall.%d.own' % i)))
    lines.append('    .None')
    lines.append('}')
    pick('shrine_cut', False, ['shrine'])
    pick('shrine_own_cut', False, ['shrine.own'])
    pick('shrine_lit_cut', False, ['shrine.night'])
    pick('pool_cut', False, ['pool'])
    pick('veil_cut', False, ['veil'])
    for b in ('house', 'hall', 'camp', 'quarry', 'store', 'barracks', 'stable'):
        pick('%s_cut' % b, False, [b])
        pick('%s_own_cut' % b, False, [b + '.own'])
    for b in ('house', 'hall', 'barracks'):
        pick('%s_lit_cut' % b, False, [b + '.night'])
    for b in ('house', 'hall'):
        pick('%s_site_cut' % b, False, [b + '.site'])
    people(lines, places)
    return '\n'.join(lines) + '\n'

POSES = (('walk', 8, 6), ('logs', 8, 6), ('sack', 8, 6), ('chop', 4, 4), ('hoe', 4, 4), ('spear', 8, 6), ('stab', 4, 4),
         ('bow', 8, 6), ('shoot', 4, 4), ('ride', 8, 4), ('charge', 4, 4), ('push', 8, 4))

def people(lines, places):
    """Every picture of a person in one order, so that a walk names a run of them by arithmetic."""
    at = 0
    lines.append('')
    lines.append('/// Where a pose\'s pictures begin in a layer, from how many sides it is seen, and its steps.')
    lines.append('@derive(Copy, Eq)')
    lines.append('pub struct Pose { pub at: u64, pub sides: u64, pub steps: u64 }')
    lines.append('')
    for pose, sides, frames in POSES:
        lines.append('pub const %s: Pose = Pose { at: %du64, sides: %du64, steps: %du64 }' % (pose.upper(), at, sides, frames))
        at += sides * frames
    lines.append('/// Pictures in one layer: body, coat, then hair.')
    lines.append('pub const LAYER: u64 = %du64' % at)
    lines.append('')
    lines.append('pub fn people_cuts(mut cuts: Vec<ui.Cut>) {')
    for layer, suffix in (('man', ''), ('man', '.own'), ('hair', '')):
        for pose, sides, frames in POSES:
            for d in range(sides):
                for f in range(frames):
                    name = '%s.%s.%d.%d%s' % (layer, pose, d * (8 // sides), f, suffix)
                    lines.append('    cuts.push(%s)' % cut_of(places, name))
    lines.append('}')

def main():
    binary, work, sheet_path, table_path = sys.argv[1:5]
    t = time.time()
    names = render(binary, work)
    rendered = time.time() - t
    sprites = cut(work, names)
    image, places = pack(sprites)
    image.save(sheet_path, optimize=True)
    open(table_path, 'w').write(table(places, image.width, image.height))
    print('%d frames rendered in %.0f s; %d sprites in %dx%d, %.1f MB of texture, %.2f MB file' % (
        len(names), rendered, len(places), image.width, image.height, image.width * image.height * 4 / 1e6,
        os.path.getsize(sheet_path) / 1e6))

main()
