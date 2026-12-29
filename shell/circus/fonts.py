#!/usr/bin/env python3
"""Makes the text font of the circus: Fredoka in two weights, with figures of
one width so that numbers do not jump.

    python3 fonts.py "Fredoka[wdth,wght].ttf"

Needs fontTools. Rye and Lilita One are used as they are."""
import os, sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")
for style, weight in (("Regular", 460), ("Bold", 640)):
    f = instancer.instantiateVariableFont(TTFont(sys.argv[1]), {"wght": weight, "wdth": 100})
    cmap, glyf, hmtx = f.getBestCmap(), f["glyf"], f["hmtx"]
    digits = [cmap[ord(c)] for c in "0123456789"]
    wide = max(hmtx[g][0] for g in digits)
    for g in digits:
        adv, lsb = hmtx[g]; dx = (wide - adv) // 2
        glyf[g].coordinates.translate((dx, 0)); glyf[g].recalcBounds(glyf); hmtx[g] = (wide, lsb + dx)
    f["OS/2"].usWeightClass = 700 if style == "Bold" else 400
    f["OS/2"].fsSelection = 0x20 if style == "Bold" else 0x40
    f["head"].macStyle = 1 if style == "Bold" else 0
    names = {1: "Isola Circus", 2: style, 3: "IsolaCircus-" + style, 4: "Isola Circus " + style, 6: "IsolaCircus-" + style}
    f["name"].names = [n for n in f["name"].names if n.nameID in (0, 5, 13, 14)]
    for i, s in names.items(): f["name"].setName(s, i, 3, 1, 0x409)
    if "STAT" in f: del f["STAT"]
    f.save(os.path.join(here, "IsolaCircus-" + style + ".ttf"))
