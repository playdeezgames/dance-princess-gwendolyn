#!/usr/bin/env python3
"""Draws a grid dump (cols, rows, then a glyph and an attribute byte per cell) as a PNG at 2x,
with the palette and inverse bars of odin/web/index.html and the DINOBYTE sheet."""
import sys
from PIL import Image

SHEET = "assets/dinobyte/dbyte_1x.png"
BG = (11, 11, 18)
PALETTE = ["#c8c8c8", "#ffffff", "#ffd75f", "#5fd75f", "#ff5f5f", "#808080", "#5fd7d7", "#d75fd7", "#ffafaf", "#afaf00"]
PAL = [tuple(int(p[i:i + 2], 16) for i in (1, 3, 5)) for p in PALETTE]
SCALE = 2

data = open(sys.argv[1], "rb").read()
cols, rows = data[0], data[1]
sheet = Image.open(SHEET).convert("RGBA")
mask = [[sheet.getpixel((x, y))[3] > 0 for x in range(sheet.width)] for y in range(sheet.height)]
img = Image.new("RGB", (cols * 6, rows * 8), BG)
px = img.load()
for r in range(rows):
    for c in range(cols):
        i = 2 + (r * cols + c) * 2
        ch, attr = data[i], data[i + 1]
        ink = PAL[attr & 15] if (attr & 15) < len(PAL) else PAL[0]
        fg, bg = (BG, ink) if attr & 0x80 else (ink, None)
        sx, sy = (ch % 16) * 6, (ch // 16) * 8
        for y in range(8):
            for x in range(6):
                on = ch not in (0, 32) and mask[sy + y][sx + x]
                if on:
                    px[c * 6 + x, r * 8 + y] = fg
                elif bg:
                    px[c * 6 + x, r * 8 + y] = bg
img.resize((cols * 6 * SCALE, rows * 8 * SCALE), Image.NEAREST).save(sys.argv[2])
