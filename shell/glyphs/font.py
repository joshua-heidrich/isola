#!/usr/bin/env python3
"""python3 font.py <folder of Geist-*.ttf>: writes fonts/IsolaGrotesk-*.ttf.

Geist (SIL Open Font License) whose plain figures all have the same width, so
numbers that change stand still. The shell's icons come from the Nerd Font."""
import os, sys
from fontTools.ttLib import TTFont
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")
for src, style, weight in (("Medium", "Regular", 400), ("Bold", "Bold", 700)):
    f = TTFont(f"{sys.argv[1]}/Geist-{src}.ttf")
    swap = {n[:-3]: n for n in f.getGlyphOrder() if n.endswith(".tf")}
    for t in f["cmap"].tables:
        t.cmap = {c: swap.get(n, n) for c, n in t.cmap.items()}
    n = f["name"]
    for i in (16, 17, 21, 22, 25): n.removeNames(nameID=i)
    for i, v in ((1, "Isola Grotesk"), (2, style), (3, f"IsolaGrotesk-{style}"), (4, f"Isola Grotesk {style}"), (6, f"IsolaGrotesk-{style}")): n.setName(v, i, 3, 1, 0x409)
    f["OS/2"].usWeightClass = weight; f["OS/2"].fsSelection = f["OS/2"].fsSelection & ~0x61 | (0x20 if weight > 500 else 0x40)
    f["head"].macStyle = 1 if weight > 500 else 0
    f.save(f"{here}/IsolaGrotesk-{style}.ttf")
