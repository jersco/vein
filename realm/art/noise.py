"""Noise that wraps at the edges of a picture, so that every texture and every ground tiles without a seam."""
import numpy as np


def grid(size):
    """Where each pixel of a `size` picture lies, 0 to 1 across and down."""
    h, w = size if isinstance(size, tuple) else (size, size)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return (x + 0.5) / w, (y + 0.5) / h


def value(x, y, fx, fy, seed):
    """Smooth noise 0..1 at `x`, `y` (0..1 is one period), `fx` by `fy` cells to a period."""
    lattice = np.random.default_rng([seed, fx, fy]).random((fy, fx)).astype(np.float32)
    px, py = (x * fx) % fx, (y * fy) % fy
    ix, iy = np.floor(px).astype(np.int64), np.floor(py).astype(np.int64)
    tx, ty = (px - ix).astype(np.float32), (py - iy).astype(np.float32)
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    ix, iy = ix % fx, iy % fy
    jx, jy = (ix + 1) % fx, (iy + 1) % fy
    top = lattice[iy, ix] * (1 - tx) + lattice[iy, jx] * tx
    low = lattice[jy, ix] * (1 - tx) + lattice[jy, jx] * tx
    return top * (1 - ty) + low * ty


def fbm(x, y, freq, seed, octaves=4, gain=0.55, fy=None):
    """Layers of it, each twice as fine; 0..1, about 0.5 in the middle."""
    out, amp, total = np.zeros_like(x), 1.0, 0.0
    fx, fy = freq, fy or freq
    for o in range(octaves):
        out += amp * value(x, y, fx, fy, seed + o * 101)
        total += amp
        amp *= gain
        fx, fy = fx * 2, fy * 2
    return out / total


def cells(x, y, fx, fy, seed, jitter=0.9, stagger=0.0):
    """A field of stones: for each pixel the nearest and second nearest of one point to a cell, and which cell is the
    nearest (a number 0..1 of its own). `stagger` shifts every other row, as laid blocks are."""
    g = np.random.default_rng([seed, fx, fy, 5])
    ox = g.random((fy, fx)).astype(np.float32) * jitter + (1 - jitter) / 2
    oy = g.random((fy, fx)).astype(np.float32) * jitter + (1 - jitter) / 2
    own = g.random((fy, fx)).astype(np.float32)
    px, py = x * fx, y * fy
    iy = np.floor(py).astype(np.int64)
    f1 = np.full(x.shape, 9.0, np.float32)
    f2 = f1.copy()
    which = np.zeros_like(x)
    for dy in (-1, 0, 1):
        row = iy + dy
        shift = stagger * (row % 2)
        ix = np.floor(px - shift).astype(np.int64)
        for dx in (-1, 0, 1):
            col = ix + dx
            cx = col + shift + ox[row % fy, col % fx]
            cy = row + oy[row % fy, col % fx]
            d = np.sqrt((px - cx) ** 2 + (py - cy) ** 2).astype(np.float32)
            near = d < f1
            f2 = np.where(near, f1, np.minimum(f2, d))
            which = np.where(near, own[row % fy, col % fx], which)
            f1 = np.where(near, d, f1)
    return f1, f2, which


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def ramp(t, lo, hi):
    """0 below `lo`, 1 above `hi`, eased between."""
    s = np.clip((t - lo) / (hi - lo), 0, 1)
    return s * s * (3 - 2 * s)


def colour(rgb, shape):
    return np.ones(shape + (3,), np.float32) * (np.array(rgb, np.float32) / 255)


def normals(height, strength):
    """A tangent-space normal map of a height 0..1, its green toward the picture's top."""
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * strength * height.shape[1] / 64
    gy = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) * 0.5 * strength * height.shape[0] / 64
    n = np.dstack([-gx, -gy, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2)[..., None]
    return n * 0.5 + 0.5
