#!/usr/bin/env python3
"""Draws the 630 by 500 itch.io cover: the title in the game's block letters (odin/banner.odin) and
lines in the game's font (DINOBYTE, unmodified), in the page's colours."""
import sys
from PIL import Image, ImageDraw

SHEET = "assets/dinobyte/dbyte_1x.png"
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/cover.png"
BG = (11, 11, 18)
PINK, GREEN, OLIVE, GRAY, WHITE = (255, 175, 175), (95, 215, 95), (175, 175, 0), (200, 200, 200), (255, 255, 255)
W, H = 630, 500

GLYPHS = {
    "A": [" ## ", "#  #", "####", "#  #", "#  #"],
    "C": [" ###", "#   ", "#   ", "#   ", " ###"],
    "D": ["### ", "#  #", "#  #", "#  #", "### "],
    "E": ["####", "#   ", "### ", "#   ", "####"],
    "G": [" ###", "#   ", "# ##", "#  #", " ###"],
    "I": ["###", " # ", " # ", " # ", "###"],
    "L": ["#   ", "#   ", "#   ", "#   ", "####"],
    "N": ["#  #", "## #", "# ##", "#  #", "#  #"],
    "O": [" ## ", "#  #", "#  #", "#  #", " ## "],
    "P": ["### ", "#  #", "### ", "#   ", "#   "],
    "R": ["### ", "#  #", "### ", "# # ", "#  #"],
    "S": [" ###", "#   ", " ## ", "   #", "### "],
    "W": ["#   #", "#   #", "# # #", "## ##", "#   #"],
    "Y": ["#  #", "#  #", " ## ", " ## ", " ## "],
}

img = Image.new("RGB", (W, H), BG)
draw = ImageDraw.Draw(img)
sheet = Image.open(SHEET).convert("RGBA")


def word_width(w):
    return sum(len(GLYPHS[c][0]) + 1 for c in w) - 1


def block_word(word, y, cell):
    x = (W - word_width(word) * cell) // 2
    for ch in word:
        rows = GLYPHS[ch]
        for gy, line in enumerate(rows):
            for gx, bit in enumerate(line):
                if bit == "#":
                    draw.rectangle([x + gx * cell, y + gy * cell, x + (gx + 1) * cell - 2, y + (gy + 1) * cell - 2], fill=PINK)
        x += (len(rows[0]) + 1) * cell


def text(s, y, color, scale):
    width = len(s) * 6 * scale
    x = (W - width) // 2
    for ch in s:
        code = ord(ch)
        cx, cy = (code % 16) * 6, (code // 16) * 8
        cell = sheet.crop((cx, cy, cx + 6, cy + 8))
        glyph = Image.new("RGBA", (6, 8), (0, 0, 0, 0))
        for gy in range(8):
            for gx in range(6):
                if cell.getpixel((gx, gy))[3] > 0:
                    glyph.putpixel((gx, gy), color + (255,))
        glyph = glyph.resize((6 * scale, 8 * scale), Image.NEAREST)
        img.paste(glyph, (x, y), glyph)
        x += 6 * scale


CELL = 11
y = 34
for word in ("DANCE", "PRINCESS", "GWENDOLYN"):
    block_word(word, y, CELL)
    y += 6 * CELL
text("Solving disputes with dance", 266, GREEN, 3)
text("instead of violence", 296, GREEN, 3)
text("Now what?", 352, OLIVE, 2)
draw.rectangle([96, 372, W - 96, 389], fill=PINK)
text("1. DANCE OFF!!                  ", 374, BG, 2)
text("2. Buy Ice Cream                ", 394, GRAY, 2)
text("TheGrumpyGameDev", 452, WHITE, 2)
img.save(OUT)
print(OUT, img.size)
