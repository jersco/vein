"""Draws the drawing board that lies on the land while a building is placed: one tile's plate, its rim and the cross of
a tile that will not do, white so the game can tint them.

usage: board.py BOARD_PNG
"""
import sys
from PIL import Image, ImageDraw, ImageFilter

# Sheet pixels to a point of the world, four times what shows on a phone, so it stays crisp when the camera is close.
PER = 8
CELL_W, CELL_H = 400, 208
SUPER = 4


def diamond(k):
    """The tile's corners, `k` of its size, about the middle of a cell."""
    cx, cy, a, b = CELL_W / 2, CELL_H / 2, 24 * PER * k, 12 * PER * k
    return [(cx - a, cy), (cx, cy - b), (cx + a, cy), (cx, cy + b)]


def mid(p, q):
    return ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)


def piece(strokes, fill=None):
    big = (CELL_W * SUPER, CELL_H * SUPER)
    up = lambda pts: [(x * SUPER, y * SUPER) for x, y in pts]
    halo = Image.new('L', big, 0)
    white = Image.new('L', big, 0)
    for pts, width in strokes:
        for layer, wide, ink in ((halo, width * 2.2, 130), (white, width, 255)):
            d = ImageDraw.Draw(layer)
            d.line(up(pts), fill=ink, width=round(wide * PER * SUPER), joint='curve')
            r = wide * PER * SUPER / 2
            for x, y in up(pts):
                d.ellipse((x - r, y - r, x + r, y + r), fill=ink)
    if fill is not None:
        ImageDraw.Draw(white).polygon(up(fill), fill=255)
    halo = halo.filter(ImageFilter.GaussianBlur(PER * SUPER * 0.4))
    dark = Image.new('RGBA', big, (0, 0, 0, 0))
    dark.putalpha(halo)
    light = Image.new('RGBA', big, (255, 255, 255, 0))
    light.putalpha(white)
    return Image.alpha_composite(dark, light).resize((CELL_W, CELL_H), Image.LANCZOS)


def main(out):
    plate = piece([], fill=diamond(0.90))
    corners = diamond(0.90)
    rim = piece([(corners + corners[:2], 0.9)])
    c = diamond(0.56)
    cross = piece([([mid(c[0], c[1]), mid(c[2], c[3])], 2.0), ([mid(c[1], c[2]), mid(c[3], c[0])], 2.0)])
    sheet = Image.new('RGBA', (CELL_W * 3, CELL_H), (0, 0, 0, 0))
    for i, p in enumerate((plate, rim, cross)):
        sheet.paste(p, (i * CELL_W, 0))
    sheet.save(out, optimize=True)


main(sys.argv[1])
