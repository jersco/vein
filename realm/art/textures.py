"""The surfaces of the art, made from noise: plaster, timber, stone, thatch, tiles, leaves. Each gives its colour
(sRGB, 0..1), a height for its normal map, and for leaves and tufts an alpha."""
import numpy as np
from PIL import Image, ImageDraw

from noise import cells, colour, fbm, grid, mix, ramp

SIZE = 512


def _base(rgb):
    return colour(rgb, (SIZE, SIZE))


def _c(rgb):
    return np.array(rgb, np.float32) / 255


def plaster(tone=(218, 200, 164), seed=1):
    x, y = grid(SIZE)
    blot = fbm(x, y, 4, seed, 5)
    fine = fbm(x, y, 48, seed + 1, 3)
    c = _base(tone)
    c = mix(c, _c(tone) * _c((225, 214, 196)), ramp(blot, 0.45, 0.72) * 0.85)
    c = mix(c, _c((240, 228, 196)), ramp(fbm(x, y, 7, seed + 2), 0.55, 0.75) * 0.5)
    c *= (0.9 + 0.2 * fine)[..., None]
    # hairline cracks, and where the plaster has fallen off the stones show
    f1, f2, _ = cells(x + fbm(x, y, 12, seed + 3) * 0.06, y + fbm(x, y, 12, seed + 4) * 0.06, 5, 5, seed + 5)
    crack = (1 - ramp(f2 - f1, 0.0, 0.035)) * ramp(fbm(x, y, 3, seed + 6), 0.5, 0.7)
    c = mix(c, _c((118, 100, 78)), crack * 0.6)
    h = fine * 0.25 + blot * 0.2 - crack * 0.3
    return c, h, None


def timber(tone=(104, 74, 50), seed=2):
    """Grain along u."""
    x, y = grid(SIZE)
    warp = fbm(x, y, 3, seed, 3) * 0.08
    grain = fbm(x, y + warp, 4, seed + 1, 4, fy=40)
    fine = fbm(x, y + warp, 10, seed + 2, 3, fy=120)
    c = mix(_base(tone), _c(tone) * 0.72, ramp(grain, 0.40, 0.66))
    c = mix(c, np.clip(_c(tone) * 1.28, 0, 1), ramp(fine, 0.6, 0.8) * 0.4)
    c *= (0.85 + 0.3 * fbm(x, y, 2, seed + 3))[..., None]
    return c, grain * 0.5 + fine * 0.3, None


def planks(tone=(146, 108, 72), seed=3, boards=7):
    """Upright boards with dark joints and nail heads."""
    x, y = grid(SIZE)
    col = np.floor(x * boards)
    shade = np.random.default_rng(seed).uniform(0.78, 1.18, boards).astype(np.float32)[col.astype(int) % boards]
    warp = fbm(x, y, 4, seed + 1, 3) * 0.05
    grain = fbm(x + warp, y, 60, seed + 2, 3, fy=4)
    c = mix(_base(tone), _c(tone) * 0.6, ramp(grain, 0.45, 0.65) * 0.8)
    c *= (shade * (0.85 + 0.3 * fbm(x, y, 3, seed + 3)))[..., None]
    edge = np.abs((x * boards) % 1 - 0.5) * 2
    joint = ramp(edge, 0.86, 0.97)
    c = mix(c, _c((46, 32, 22)), joint)
    nails = np.zeros_like(x)
    for row in (0.12, 0.62):
        nails += 1 - ramp(np.hypot(((x * boards) % 1 - 0.5) / boards, y - row), 0.006, 0.010)
    c = mix(c, _c((52, 46, 42)), np.clip(nails, 0, 1))
    return c, grain * 0.3 - joint * 0.8 + nails * 0.3, None


def stonework(tone=(166, 152, 130), mortar=(128, 114, 92), rows=8, cols=6, seed=4, moss=0.35, rounded=True):
    """Fieldstone when `rounded`, cut blocks otherwise."""
    x, y = grid(SIZE)
    wx = x + (fbm(x, y, 9, seed) - 0.5) * (0.05 if rounded else 0.012)
    wy = y + (fbm(x, y, 9, seed + 1) - 0.5) * (0.05 if rounded else 0.012)
    if rounded:
        f1, f2, own = cells(wx, wy, cols, rows, seed + 2, 0.75, 0.5)
        stone = ramp(f2 - f1, 0.05, 0.2)
        bulge = ramp(f2 - f1, 0.0, 0.55)
    else:
        row = np.floor(wy * rows)
        u = wx * cols + 0.5 * (row % 2) + (np.sin(row * 12.9898) * 0.5) * 0.4
        v = wy * rows
        inx = np.minimum(u % 1, 1 - u % 1) / cols
        iny = np.minimum(v % 1, 1 - v % 1) / rows
        edge = np.minimum(inx, iny)
        stone = ramp(edge, 0.003, 0.010)
        bulge = ramp(edge, 0.0, 0.028)
        key = (np.floor(u) % cols) * 7.31 + (row % rows) * 3.17
        own = (np.sin(key * 91.7) * 43758.5453) % 1.0
        own = own.astype(np.float32)
    grain = fbm(x, y, 40, seed + 3, 3)
    broad = fbm(x, y, 7, seed + 4, 3)
    c = _base(tone) * (0.72 + 0.55 * own)[..., None]
    warm = ramp((own * 7.7) % 1.0, 0.6, 0.9)
    c = mix(c, c * _c((255, 224, 190)), warm)
    c *= (0.78 + 0.3 * grain + 0.25 * (broad - 0.5))[..., None]
    c = mix(_base(mortar) * (0.8 + 0.4 * grain)[..., None], c, stone)
    green = ramp(fbm(x, y, 5, seed + 5, 4), 0.62 - moss * 0.15, 0.74) * moss * 2
    c = mix(c, _c((104, 112, 52)) * 1.0, np.clip(green, 0, 0.8) * ramp(grain, 0.35, 0.65))
    h = bulge * 0.8 + grain * 0.25
    return c, h, None


def thatch(tone=(176, 144, 82), seed=6):
    """Straw lying down the slope (v), in layers."""
    x, y = grid(SIZE)
    warp = fbm(x, y, 6, seed, 3) * 0.05
    straw = fbm(x + warp, y, 90, seed + 1, 2, fy=7)
    fine = fbm(x + warp * 1.4, y, 190, seed + 2, 2, fy=16)
    c = mix(_base(tone) * 0.62, _c((214, 184, 112)), ramp(straw, 0.38, 0.68))
    c = mix(c, _c((106, 84, 46)), ramp(fine, 0.55, 0.75) * 0.7)
    c = mix(c, _c((236, 212, 140)), ramp(fine, 0.0, 0.3)[..., ] * 0.0 + ramp(0.5 - fine, 0.12, 0.3) * 0.55)
    c *= (0.82 + 0.36 * fbm(x, y, 4, seed + 3))[..., None]
    weathered = ramp(fbm(x, y, 3, seed + 4, 4), 0.5, 0.72)
    c = mix(c, _c((128, 114, 84)), weathered * 0.6)
    moss = ramp(fbm(x, y, 5, seed + 7, 4), 0.62, 0.75)
    c = mix(c, _c((100, 104, 50)), moss * 0.55)
    return c, straw * 0.6 + fine * 0.35, None


def rooftiles(tone=(170, 88, 54), rows=8, cols=10, seed=8, moss=0.3, flat=False):
    """Rows of clay tiles or, when `flat`, of slates and shingles. v goes up the slope."""
    x, y = grid(SIZE)
    up = 1 - y
    row = np.floor(up * rows)
    u = x * cols + 0.5 * (row % 2) + (fbm(x, y, 30, seed) - 0.5) * 0.12
    in_row = (up * rows) % 1
    across = u % 1
    tile = (np.floor(u) % cols).astype(int)
    shades = np.random.default_rng(seed).uniform(0.72, 1.22, (rows, cols)).astype(np.float32)
    own = shades[(row % rows).astype(int), tile]
    warm = np.random.default_rng(seed + 1).random((rows, cols)).astype(np.float32)[(row % rows).astype(int), tile]
    c = _base(tone) * own[..., None]
    c = mix(c, c * _c((255, 214, 170)), ramp(warm, 0.7, 0.9))
    c = mix(c, c * _c((190, 170, 170)), ramp(0.3 - warm, 0.0, 0.2))
    round_ = np.sqrt(np.clip(1 - (2 * across - 1) ** 2, 0, 1)) if not flat else np.ones_like(x)
    lip = in_row - (0.0 if flat else 0.22 * (1 - round_))
    under = 1 - ramp(lip, 0.04, 0.22)
    seam = ramp(np.abs(across - 0.5) * 2, 0.88, 0.98)
    c *= (0.86 + 0.2 * round_ + 0.14 * in_row)[..., None]
    c = mix(c, c * 0.45, np.clip(under + seam * 0.7, 0, 1))
    grain = fbm(x, y, 36, seed + 2, 3)
    c *= (0.84 + 0.32 * grain)[..., None]
    green = ramp(fbm(x, y, 4, seed + 3, 4), 0.6, 0.74) * moss * 2
    c = mix(c, _c((110, 112, 66)), np.clip(green * ramp(grain, 0.4, 0.7), 0, 0.85))
    h = round_ * 0.5 + (1 - in_row) * 0.6 - seam * 0.4 + grain * 0.1
    return c, h, None


def bark(tone=(100, 78, 58), seed=9, birch=False):
    x, y = grid(SIZE)
    ridge = fbm(x, y, 24, seed, 3, fy=5)
    if birch:
        c = mix(_base((218, 212, 198)), _c((168, 160, 146)), ramp(ridge, 0.5, 0.7))
        fleck = ramp(fbm(x, y, 6, seed + 1, 3, fy=26), 0.62, 0.68)
        c = mix(c, _c((52, 46, 40)), fleck)
    else:
        c = mix(_base(tone) * 0.76, np.clip(_c(tone) * 1.2, 0, 1), ramp(ridge, 0.36, 0.68))
        c = mix(c, _c((98, 108, 56)), ramp(fbm(x, y, 3, seed + 2), 0.62, 0.75) * 0.5)
    return c, ridge, None


def cloth(seed=10):
    """Pale, woven and creased: a player's colour is multiplied over it."""
    x, y = grid(SIZE)
    weave = fbm(x, y, 120, seed, 2)
    fold = fbm(x, y, 5, seed + 1, 3, fy=2)
    c = _base((226, 226, 226)) * (0.82 + 0.3 * fold + 0.12 * (weave - 0.5))[..., None]
    return c, fold * 0.8 + weave * 0.1, None


def mottled(tone, seed=11, freq=10, strength=0.35):
    """A plain surface with a little wear: iron, rope, clay pots, cut wood."""
    x, y = grid(SIZE)
    a = fbm(x, y, freq, seed, 4)
    b = fbm(x, y, freq * 6, seed + 1, 3)
    c = _base(tone) * (1 + strength * ((a - 0.5) * 1.6 + (b - 0.5)))[..., None]
    return c, a * 0.5 + b * 0.5, None


def crag(tone, seed=90, cracks=0.45):
    """Weathered rock: broad patches, fine grain, a net of cracks and a little lichen."""
    x, y = grid(SIZE)
    wx = x + (fbm(x, y, 6, seed, 3) - 0.5) * 0.06
    wy = y + (fbm(x, y, 6, seed + 1, 3) - 0.5) * 0.06
    broad = fbm(wx, wy, 5, seed + 2, 4)
    grain = fbm(x, y, 48, seed + 3, 3)
    split = ramp(1 - np.abs(fbm(wx, wy, 7, seed + 4, 3) * 2 - 1), 0.9, 0.99)
    fine = ramp(1 - np.abs(fbm(wx, wy, 19, seed + 5, 2) * 2 - 1), 0.92, 0.99)
    dark = np.clip(split + fine * 0.6, 0, 1) * ramp(fbm(x, y, 8, seed + 6, 2), 0.35, 0.65)
    c = _base(tone) * (1 + (broad - 0.5) * 0.7 + (grain - 0.5) * 0.55)[..., None]
    c = c * (1 - dark * cracks)[..., None]
    lichen = ramp(fbm(x, y, 22, seed + 7, 3), 0.64, 0.76)
    c = mix(c, _c((158, 154, 108)), lichen * 0.45)
    return c, broad * 0.6 + grain * 0.4 - dark * 0.5, None


def endgrain(seed=12):
    """The sawn end of a log, u and v centred on the middle."""
    x, y = grid(SIZE)
    r = np.hypot(x - 0.5, y - 0.5) + fbm(x, y, 7, seed) * 0.04
    rings = ramp(np.sin(r * 90), -0.2, 0.6)
    c = mix(_base((196, 156, 102)), _c((150, 110, 68)), rings)
    c *= (0.85 + 0.3 * fbm(x, y, 20, seed + 1))[..., None]
    return c, rings * 0.2, None


# --- cut out by alpha --------------------------------------------------------------------------------------------------
def _leaves(shape, n, long, wide, greens, seed, spread=0.46):
    """A spray of leaves drawn large and then shrunk, so that their edges are smooth."""
    g = np.random.default_rng(seed)
    big = shape * 2
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(n):
        r = np.sqrt(g.random()) * spread * big
        a = g.random() * 2 * np.pi
        cx, cy = big / 2 + np.cos(a) * r, big / 2 + np.sin(a) * r
        turn = a + g.uniform(-0.8, 0.8)
        l, w = long * big * g.uniform(0.75, 1.25), wide * big * g.uniform(0.75, 1.25)
        t = (i / n) * 0.75 + g.random() * 0.25
        k = int(t * (len(greens) - 1) + 0.5)
        col = tuple(int(np.clip(v * g.uniform(0.86, 1.14), 0, 255)) for v in greens[k])
        ux, uy = np.cos(turn), np.sin(turn)
        pts = [(cx - ux * l, cy - uy * l), (cx - ux * l * 0.3 - uy * w, cy - uy * l * 0.3 + ux * w),
               (cx + ux * l * 0.5 - uy * w * 0.7, cy + uy * l * 0.5 + ux * w * 0.7), (cx + ux * l, cy + uy * l),
               (cx + ux * l * 0.5 + uy * w * 0.7, cy + uy * l * 0.5 - ux * w * 0.7),
               (cx - ux * l * 0.3 + uy * w, cy - uy * l * 0.3 - ux * w)]
        d.polygon(pts, fill=col + (255,))
        d.line([pts[0], pts[3]], fill=tuple(int(v * 1.25) if v * 1.25 < 255 else 255 for v in col) + (255,), width=2)
    im = im.resize((shape, shape), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    alpha = a[..., 3]
    rgb = a[..., :3] / np.maximum(alpha, 1e-3)[..., None]
    mean = rgb[alpha > 0.6].mean(0)
    rgb = np.where(alpha[..., None] > 0.3, rgb, mean)
    return np.clip(rgb, 0, 1), np.zeros_like(alpha), alpha


def oakleaves(seed=20):
    return _leaves(SIZE, 260, 0.052, 0.030, [(52, 76, 28), (72, 100, 34), (94, 122, 40), (124, 146, 50), (150, 164, 60)], seed)


def darkleaves(seed=21):
    return _leaves(SIZE, 300, 0.046, 0.026, [(36, 62, 32), (50, 80, 36), (66, 98, 42), (86, 116, 48), (108, 134, 56)], seed)


def birchleaves(seed=22):
    return _leaves(SIZE, 220, 0.040, 0.028, [(104, 112, 36), (138, 140, 42), (170, 162, 50), (196, 180, 60), (214, 198, 76)], seed, 0.44)


def needles(seed=23):
    """A bough of a fir seen from above: needles off a few twigs."""
    g = np.random.default_rng(seed)
    big = SIZE * 2
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    greens = [(28, 52, 36), (38, 66, 44), (50, 84, 52), (66, 100, 58), (88, 118, 66)]
    mid = big / 2
    for twig in range(13):
        a = twig / 13 * 2 * np.pi + g.uniform(-0.2, 0.2)
        length = big * g.uniform(0.34, 0.48)
        for i in range(60):
            t = i / 60
            px, py = mid + np.cos(a) * length * t, mid + np.sin(a) * length * t
            for side in (-1, 1):
                b = a + side * g.uniform(0.7, 1.1)
                l = big * 0.055 * (1 - t * 0.6)
                col = greens[min(int((t * 0.6 + g.random() * 0.4) * len(greens)), len(greens) - 1)]
                d.line([(px, py), (px + np.cos(b) * l, py + np.sin(b) * l)], fill=col + (255,), width=7)
        d.line([(mid, mid), (mid + np.cos(a) * length, mid + np.sin(a) * length)], fill=(72, 58, 36, 255), width=6)
    d.ellipse([mid - big * 0.13, mid - big * 0.13, mid + big * 0.13, mid + big * 0.13], fill=greens[0] + (255,))
    im = im.resize((SIZE, SIZE), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    alpha = a[..., 3]
    rgb = a[..., :3] / np.maximum(alpha, 1e-3)[..., None]
    rgb = np.where(alpha[..., None] > 0.3, rgb, rgb[alpha > 0.6].mean(0))
    return np.clip(rgb, 0, 1), np.zeros_like(alpha), alpha


def stalks(tone=(212, 176, 86), head=(232, 198, 104), seed=24, heads=True, n=46):
    """A tuft of grain or grass seen from the side; u across, v up."""
    g = np.random.default_rng(seed)
    big = SIZE * 2
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(n):
        x = g.uniform(0.08, 0.92) * big
        top = g.uniform(0.06, 0.34) * big
        lean = g.uniform(-0.1, 0.1) * big
        shade = g.uniform(0.7, 1.15)
        col = tuple(int(np.clip(v * shade, 0, 255)) for v in tone)
        d.line([(x, big), (x + lean * 0.4, (big + top) / 2), (x + lean, top)], fill=col + (255,), width=13)
        if heads:
            hc = tuple(int(np.clip(v * shade, 0, 255)) for v in head)
            d.ellipse([x + lean - 17, top - 20, x + lean + 17, top + 74], fill=hc + (255,))
    im = im.resize((SIZE, SIZE), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    alpha = a[..., 3]
    rgb = a[..., :3] / np.maximum(alpha, 1e-3)[..., None]
    rgb = np.where(alpha[..., None] > 0.3, rgb, rgb[alpha > 0.6].mean(0))
    rgb = rgb * (0.7 + 0.3 * (1 - grid(SIZE)[1]))[..., None]
    return np.clip(rgb, 0, 1), np.zeros_like(alpha), alpha
