"""Reads the small ZIP-compressed EXR files bloodshot writes (HALF or FLOAT channels)."""
import struct, zlib
import numpy as np

def read(path):
    d = open(path, 'rb').read()
    p, chans, comp, win = 8, [], 0, None
    while d[p] != 0:
        e = d.index(b'\0', p); name = d[p:e]; p = e + 1
        e = d.index(b'\0', p); p = e + 1
        n = struct.unpack_from('<i', d, p)[0]; p += 4
        v = d[p:p + n]; p += n
        if name == b'channels':
            q = 0
            while v[q] != 0:
                e = v.index(b'\0', q); c = v[q:e].decode(); q = e + 1
                kind = struct.unpack_from('<i', v, q)[0]; q += 16
                chans.append((c, {1: np.float16, 2: np.float32, 0: np.uint32}[kind]))
        elif name == b'compression':
            comp = v[0]
        elif name == b'dataWindow':
            win = struct.unpack('<4i', v)
    p += 1
    w, h = win[2] - win[0] + 1, win[3] - win[1] + 1
    per = {0: 1, 2: 1, 3: 16}[comp]
    blocks = (h + per - 1) // per
    offs = struct.unpack_from('<%dQ' % blocks, d, p)
    out = {c: np.zeros((h, w), np.float32) for c, _ in chans}
    line = sum(np.dtype(t).itemsize for _, t in chans) * w
    for o in offs:
        y, n = struct.unpack_from('<ii', d, o)
        rows = min(per, h - (y - win[1]))
        raw = d[o + 8:o + 8 + n]
        if comp and n < rows * line:
            t = np.frombuffer(zlib.decompress(raw), np.uint8).astype(np.int64)
            t[1:] -= 128
            t = (np.cumsum(t) & 255).astype(np.uint8)
            half = (len(t) + 1) // 2
            buf = np.empty(len(t), np.uint8)
            buf[0::2] = t[:half]
            buf[1::2] = t[half:]
            raw = buf.tobytes()
        q = 0
        for r in range(rows):
            for c, t in chans:
                size = np.dtype(t).itemsize * w
                out[c][y - win[1] + r] = np.frombuffer(raw[q:q + size], t).astype(np.float32)
                q += size
    return out
