#!/usr/bin/env python3
"""The typeface of the glass look: "Isola Glass".

Letters and digits are those of JetBrains Mono (SIL Open Font License 1.1, and
so is the result): crisp, even shapes are what cut glass wants. The signs at the
Nerd Font code points the shell uses are drawn here, one set for it: straight
ends, slightly broken edges, and strokes as heavy as those of the letters next
to them, so that light finds the same body in both.

    font.py <directory of JetBrainsMonoNerdFont-*.ttf> <output directory>

Signs are SVG paths in a box of 24, y down. Extra commands: `O x y r` a ring,
`@ x y r` a disc, `R x y w h r` a rounded box, F before a stroke fills it, and
`!` cuts a gap into everything so far before it draws the rest.
"""
import math
import re
import sys
from pathlib import Path

import pathops
from fontTools import subset
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._c_m_a_p import CmapSubtable
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

# style: the letters it is made of, and the weight of the strokes of the signs in
# 1/1000 em. Light needs a body to run through: what is regular here is as heavy
# as the bold of other typefaces
WEIGHTS = {"Regular": ("Bold", 106), "Medium": ("Bold", 110), "SemiBold": ("Bold", 112), "Bold": ("ExtraBold", 122), "ExtraBold": ("ExtraBold", 130)}
UNIT = 39            # size of a step of the 24 box
CENTER = (300, 357)  # of an advance of 600, halfway up the capitals

# ------------------------------------------------------------------ signs ----
sun = lambda r, a, b, n=8, off=0: f"@ 12 12 {r} " + " ".join(
    "M%.2f %.2f L%.2f %.2f" % (12 + a * math.cos(t), 12 + a * math.sin(t), 12 + b * math.cos(t), 12 + b * math.sin(t))
    for t in (math.tau * i / n + off for i in range(n)))
SLASH = " ! M3.5 3.5 L20.5 20.5"     # `!`: cuts a gap into what is below, then draws
CLOUD = "F M7 {b} C0.6 {b} 0.9 {m} 6.4 {m} C7.4 {t} 16.8 {t} 17.7 {n} C23.4 {n} 23 {b} 17.4 {b} Z"
cloud = lambda dy=0: CLOUD.format(b=18.6 + dy, m=10.4 + dy, t=3.2 + dy, n=10.0 + dy)
BELL = "F M12 2.6 C8.4 2.6 6.2 5.2 6.2 8.6 C6.2 12.4 5 14 4 15.4 H20 C19 14 17.8 12.4 17.8 8.6 C17.8 5.2 15.6 2.6 12 2.6 Z M10.6 21 H13.4"
SHIELD = "M12 2.8 L20 5.7 V11.4 C20 16.4 16.8 19.8 12 21.6 C7.2 19.8 4 16.4 4 11.4 V5.7 Z"
SPEAKER = "F M3.4 9.2 H7 L12 4.6 V19.4 L7 14.8 H3.4 Z "
WAVE1, WAVE2 = "M15.6 9 C17.2 10.8 17.2 13.2 15.6 15 ", "M18.4 6 C21.8 9.5 21.8 14.5 18.4 18 "
BLUE = "M6.5 7.4 L17.4 16.6 L12 21.4 V2.6 L17.4 7.4 L6.5 16.6"
WIFI = "M2.6 9.6 C8 4 16 4 21.4 9.6 M6.2 13.6 C9.6 10.4 14.4 10.4 17.8 13.6 @ 12 18 2"
BOX = "M12 2.8 L20.4 7.4 V16.6 L12 21.2 L3.6 16.6 V7.4 Z "
MOON = "F M20.4 14.2 C12.6 17 6.6 10.8 9.6 3.4 C5.6 4.8 3 8.2 3 12.2 C3 17.2 7 21 12 21 C15.8 21 19 18.4 20.4 14.2 Z"
LOOP = "M6 13.6 V10 C6 7.6 7.2 6.4 9.6 6.4 H19.6 M16.2 3 L19.8 6.4 L16.2 9.8 M18 10.4 V14 C18 16.4 16.8 17.6 14.4 17.6 H4.4 M7.8 14.2 L4.2 17.6 L7.8 21"
def again(r=8.2, start=28, end=292, head=4.7, x=12, y=12.7):
    """Clockwise around and into the head of an arrow, which stands across its way"""
    at = lambda d, q=r: (x + q * math.cos(math.radians(d)), y + q * math.sin(math.radians(d)))
    path, n, k = "M%.3f %.3f " % at(start), 4, 0
    for i in range(n):
        a, b = (start + (end - start) * j / n for j in (i, i + 1))
        k = 4 / 3 * math.tan(math.radians(b - a) / 4) * r
        (ax, ay), (bx, by) = at(a), at(b)
        ta, tb = math.radians(a), math.radians(b)
        path += "C%.3f %.3f %.3f %.3f %.3f %.3f " % (ax - k * math.sin(ta), ay + k * math.cos(ta), bx + k * math.sin(tb), by - k * math.cos(tb), bx, by)
    (px, py), t = at(end), math.radians(end)
    tip = (px - 1.25 * head * math.sin(t), py + 1.25 * head * math.cos(t))
    return path + "F M%.3f %.3f L%.3f %.3f L%.3f %.3f Z" % (*at(end, r - 0.86 * head), *tip, *at(end, r + 0.86 * head))
AGAIN = again()
NOTE = "M9.2 17.4 V5.8 L20.2 3.6 V15.4 @ 6.4 17.4 3 @ 17.4 15.4 3"
SKIP = "F M4.6 4.6 L15 12 L4.6 19.4 Z M19.4 5 V19"
SIGNS = {
    0xF0026: "M12 3.4 L21.6 20.4 H2.4 Z M12 10 V13.8 @ 12 17.2 1.35",
    0xF009A: BELL, 0xF009B: BELL + SLASH,
    0xF009C: "M12 3 C8.2 3 6 5.8 6 9.3 C6 13.6 4.6 15.4 3.6 16.8 H20.4 C19.4 15.4 18 13.6 18 9.3 C18 5.8 15.8 3 12 3 Z M9.8 20.8 C10.6 21.8 13.4 21.8 14.2 20.8",
    0xF00AF: BLUE, 0xF00B1: BLUE + " @ 2.8 12 1.5 @ 21.2 12 1.5", 0xF00B2: BLUE + SLASH,
    0xF00E0: sun(4.6, 8.2, 10.2, 8), 0xF0599: sun(5, 8.6, 10.6, 8, math.pi / 8), 0xF05A8: sun(4.6, 8.0, 10.6, 8),
    0xF00ED: "R 3.5 5 17 15.5 3.6 M3.5 10.2 H20.5 M8 3 V6.4 M16 3 V6.4",
    0xF0100: "M8.4 6.8 L9.8 4.2 H14.2 L15.6 6.8 H18 C20.4 6.8 21.5 8 21.5 10.2 V16.4 C21.5 18.6 20.4 19.8 18 19.8 H6 C3.6 19.8 2.5 18.6 2.5 16.4 V10.2 C2.5 8 3.6 6.8 6 6.8 Z @ 12 13.2 3.3",
    0xF012C: "M4 12.8 L9.6 18.2 L20 6.4", 0xF0140: "M5 9 L12 16 L19 9", 0xF0141: "M15 5 L8 12 L15 19", 0xF0142: "M9 5 L16 12 L9 19", 0xF0143: "M5 15 L12 8 L19 15",
    0xF0156: "M6 6 L18 18 M18 6 L6 18",
    0xF0176: "F M4 9.4 H16.8 V14 C16.8 18 14.8 20.2 11.8 20.2 H9 C6 20.2 4 18 4 14 Z M16.8 11 H18.2 C21.6 11 21.6 16 18.2 16 H16.6 M8 5.8 V3.4 M12.6 5.8 V3.4",
    0xF018D: "M4.4 6.4 L10 12 L4.4 17.6 M12.6 18 H20", 0xF07B7: "M4.4 6.4 L10 12 L4.4 17.6 M12.6 18 H20",
    0xF01DA: "M12 3.2 V15 M6.4 9.8 L12 15.4 L17.6 9.8 M4.4 20.6 H19.6", 0xF0552: "M12 15.6 V3.8 M6.4 9 L12 3.4 L17.6 9 M4.4 20.6 H19.6",
    0xF0200: "@ 12 4.8 2.9 M12 5 V12 M5 18.6 V12 H19 V18.6 @ 5 19.2 2.9 @ 19 19.2 2.9",
    0xF02AD: "M19.6 6.6 C17.8 4.4 15.2 3.2 12.2 3.2 C7.2 3.2 3.2 7 3.2 12 C3.2 17 7.2 20.8 12.2 20.8 C17 20.8 20.6 17.4 20.6 12.4 H13",
    0xF02D1: "F M12 20.4 C6 16.2 2.8 13 2.8 8.9 C2.8 5.9 5 3.9 7.6 3.9 C9.5 3.9 11.2 4.9 12 6.6 C12.8 4.9 14.5 3.9 16.4 3.9 C19 3.9 21.2 5.9 21.2 8.9 C21.2 13 18 16.2 12 20.4 Z",
    0xF0306: "O 7.4 15.8 4.4 M10.7 12.5 L20 3.6 M16.2 7.4 L19.6 10.8",
    0xF030C: "R 2 5.4 20 13.4 3.8 @ 6.4 9.8 1.15 @ 10.1 9.8 1.15 @ 13.9 9.8 1.15 @ 17.6 9.8 1.15 M8 14.6 H16",
    0xF033E: "F R 4.6 10.4 14.8 10.8 3.6 M7.8 11 V7.6 C7.8 1.8 16.2 1.8 16.2 7.6 V11", 0xF033F: "F R 4.6 10.4 14.8 10.8 3.6 M7.8 11 V7.4 C7.8 2 14.6 1.2 16 5.6",
    0xF0349: "O 10.2 10.2 6.8 M15.4 15.4 L21 21",
    0xF035B: "R 2.4 6.6 19.2 9.6 2.6 M7 9.8 V13 M12 9.8 V13 M17 9.8 V13 M7 16.2 V19.8 M12 16.2 V19.8 M17 16.2 V19.8",
    0xF0EE0: "R 5.6 5.6 12.8 12.8 3.2 F R 9.8 9.8 4.4 4.4 1.2 M9 5.6 V2.6 M15 5.6 V2.6 M9 21.4 V18.4 M15 21.4 V18.4 M2.6 9 H5.6 M2.6 15 H5.6 M18.4 9 H21.4 M18.4 15 H21.4",
    0xF08AE: "R 2.4 6 19.2 11.4 3 @ 8.8 11.7 2.9 M14.8 9.6 V13.8 M18 9.6 V13.8 M5.4 17.4 V20.6 M9 17.4 V20.6",
    0xF036C: "F R 8.6 2.4 6.8 12.2 3.4 M5 11.4 C5 19.8 19 19.8 19 11.4 M12 17.8 V21.4", 0xF036D: "F R 8.6 2.4 6.8 12.2 3.4 M5 11.4 C5 19.8 19 19.8 19 11.4 M12 17.8 V21.4" + SLASH,
    0xF039F: "M7.4 6 H21 M5.2 12 H18.8 M3 18 H16.6",
    0xF03D4: BOX + "M12 7.8 V15.6 M8.6 12.4 L12 15.8 L15.4 12.4", 0xF03D7: BOX + "M3.6 7.4 L12 12 L20.4 7.4 M12 12 V21.2",
    0xF03D8: "M12 3 C7 3 3 7 3 12 C3 17 7 21 12 21 C14.2 21 14.8 19.6 14 18 C13.2 16.3 14.2 15 16 15 H18 C20.2 15 21 13.8 21 11.8 C21 6.8 17 3 12 3 Z @ 7.6 11.8 1.5 @ 10.2 7.6 1.5 @ 15 7.8 1.5",
    0xF03E4: "F R 5.4 4 4.8 16 0.9 F R 13.8 4 4.8 16 0.9", 0xF040A: "F M7 4 L19.8 12 L7 20 Z", 0xF04DB: "F R 5 5 14 14 3.6",
    0xF0425: "M12 2.6 V11.6 M7 5.6 C0.4 10.4 3.4 20.8 12 20.8 C20.6 20.8 23.6 10.4 17 5.6",
    0xF044A: "O 12 12 9 @ 12 12 4.6",
    0xF0450: "M4.4 9.4 C5.6 5.8 8.6 3.6 12 3.6 C15 3.6 17.6 5.2 19.2 7.8 M19.8 3.4 V8.2 H15 M19.6 14.6 C18.4 18.2 15.4 20.4 12 20.4 C9 20.4 6.4 18.8 4.8 16.2 M4.2 20.6 V15.8 H9",
    0xF0453: AGAIN,
    0xF0709: AGAIN,
    0xF0456: LOOP, 0xF0458: LOOP + " @ 12 12 1.9",
    0xF0483: "F " + SHIELD, 0xF0ECC: SHIELD + " M12 7.6 V12.4 @ 12 16 1.4",
    0xF049D: "M3 6.4 H6 C9.2 6.4 11 9 12 12 C13 15 14.8 17.6 18 17.6 H20.6 M3 17.6 H6 C7.6 17.6 8.8 17 9.8 15.9 M14.2 8.1 C15.2 7 16.4 6.4 18 6.4 H20.6 M17.8 3.4 L20.9 6.4 L17.8 9.4 M17.8 14.6 L20.9 17.6 L17.8 20.6",
    0xF04AD: SKIP, 0xF04AE: "F M19.4 4.6 L9 12 L19.4 19.4 Z M4.6 5 V19",
    0xF04B2: "M4.4 4.4 H12.4 L4.4 13.4 H12.4 M14.4 13 H20.4 L14.4 20 H20.4",
    0xF04C3: "R 5.4 2.4 13.2 19.2 3.8 @ 12 14.6 3.4 @ 12 7 1.6", 0xF04C5: "M4.8 18.4 C0.8 12.4 4 4 12 4 C20 4 23.2 12.4 19.2 18.4 M12 14.6 L16 9.2 @ 12 14.6 2",
    0xF050E: "O 12 12 9 F M12 3 C17 3 21 7 21 12 C21 17 17 21 12 21 Z",
    0xF051F: "M5.6 3 H18.4 M5.6 21 H18.4 M7.4 3 V6 C7.4 9 12 10.4 12 12 C12 10.4 16.6 9 16.6 6 V3 M7.4 21 V18 C7.4 15 12 13.6 12 12 C12 13.6 16.6 15 16.6 18 V21",
    0xF0567: "F R 2.2 6 13 12 3.8 F M18 10.6 L21.6 8 V16 L18 13.4 Z",
    0xF057E: SPEAKER + WAVE1 + WAVE2, 0xF0580: SPEAKER + WAVE1, 0xF057F: SPEAKER, 0xF075F: SPEAKER + "M16 9.6 L20.8 14.4 M20.8 9.6 L16 14.4",
    0xF058C: "F M12 2.8 C15.5 7.2 18.8 10.8 18.8 14.6 C18.8 18.5 15.8 21.2 12 21.2 C8.2 21.2 5.2 18.5 5.2 14.6 C5.2 10.8 8.5 7.2 12 2.8 Z",
    0xF058E: "M12 2.8 C15.5 7.2 18.8 10.8 18.8 14.6 C18.8 18.5 15.8 21.2 12 21.2 C8.2 21.2 5.2 18.5 5.2 14.6 C5.2 10.8 8.5 7.2 12 2.8 Z F M7 14.6 H17 C17 17.8 14.8 19.6 12 19.6 C9.2 19.6 7 17.8 7 14.6 Z",
    0xF0590: cloud(1), 0xF0591: cloud(-2.6) + " M5 20.6 H19", 0xF0593: cloud(-2.8) + " ! M13 11.4 L10 16.4 H14 L11.4 21.4",
    0xF0594: MOON, 0xF0904: MOON,
    0xF0595: "@ 15.8 8.2 3.6 M15.8 2.6 V1.6 M20.0 4.0 L20.8 3.2 M21.4 8.2 H22.4 M11.6 4.0 L10.8 3.2 ! " + cloud(2.2),
    0xF0596: cloud(-3.9) + " M8.6 19.2 L7 23 M16 19.2 L14.4 23",
    0xF0597: cloud(-3.4) + " M12.6 19.4 L11.2 22.8", 0xF0598: cloud(-3.4) + " @ 7 20.2 1.5 @ 12 21.4 1.5 @ 17 20.2 1.5",
    0xF059B: "M2.8 16.6 H21.2 M6.6 20.8 H17.4 F M6.4 16.4 C6.4 9 17.6 9 17.6 16.4 Z M12 2.4 V7 M9.4 4.8 L12 7.2 L14.6 4.8", 0xF059C: "M2.8 16.6 H21.2 M6.6 20.8 H17.4 F M6.4 16.4 C6.4 9 17.6 9 17.6 16.4 Z M12 7.4 V2.8 M9.4 5 L12 2.6 L14.6 5",
    0xF059D: "M2.8 9 H13.6 C17.6 9 17.4 3.4 13.8 3.4 C12.4 3.4 11.4 4 11 5 M2.8 13.2 H18 C22.4 13.2 22.2 19 18.4 19 C17 19 16 18.4 15.6 17.4 M2.8 17.4 H10 C13 17.4 13 21.6 10.4 21.6 C9.4 21.6 8.6 21.2 8.2 20.4",
    0xF05A9: WIFI, 0xF0928: WIFI, 0xF092E: "M2.6 9.6 C8 4 16 4 21.4 9.6 M8.8 13.2 L15.2 19.6 M15.2 13.2 L8.8 19.6",
    0xF05FD: "M10 3.6 H7.4 C4.8 3.6 3.6 4.8 3.6 7.4 V16.6 C3.6 19.2 4.8 20.4 7.4 20.4 H10 M9.6 12 H20.6 M16.4 7.4 L21 12 L16.4 16.6",
    0xF0607: "M4 20 V13 C4 7 7 4 13 4 H20", 0xF0632: "M12 2.8 L20.4 11.4 H16.2 V15.8 H7.8 V11.4 H3.6 Z M8 20.6 H16",
    0xF06A9: "R 3.8 8 16.4 12.6 4.4 M12 8 V5 @ 12 3.6 1.7 @ 8.8 13.4 1.7 @ 15.2 13.4 1.7 M9.6 17.2 H14.4",
    0xF075A: NOTE, 0xF0CB8: "M3 6 H14 M3 11 H11 M3 16 H8 M16 17.4 V6.4 L21 5.2 @ 13.4 17.4 3",
    0xF08EA: "F M7 3.4 H15.4 C18.6 3.4 20.4 5 21 8.2 H16 V9.8 H7 Z M11.5 9.8 V21", 0xF0E51: "R 2.4 3.6 19.2 13.4 3.4 M9 21 H15 M12 17 V21 M6.6 9.6 V7.8 H9 M17.4 11 V12.8 H15",
    0xF126B: "R 7.6 5.6 12.8 15.6 3.2 M11 3 H6 C4.4 3 3.6 3.8 3.6 5.4 V16.6 M11.2 10.8 H16.8 M11.2 15 H16.8",
}


# --------------------------------------------------------------- geometry ----
def tokens(path):
    return re.findall(r"[A-Za-z@!]|-?\d*\.?\d+", path)


class Glyph:
    """Collects the bodies of the strokes of one path."""

    def __init__(self, weight, place, gap):
        self.w, self.place, self.gap = weight, place, gap
        self.solid = []

    def bezier(self, p, a, b, q, out):
        for i in range(1, 25):
            t = i / 24
            s = 1 - t
            out.append(tuple(s**3 * p[k] + 3 * s * s * t * a[k] + 3 * s * t * t * b[k] + t**3 * q[k] for k in (0, 1)))

    def stroke(self, points, closed, filled):
        points = [self.place(p) for p in points]
        clean = [points[0]] + [q for p, q in zip(points, points[1:]) if math.dist(p, q) > 1e-6]
        if len(clean) == 1:
            self.solid.append(Point(clean[0]).buffer(self.w / 2, 24))
            return
        if closed and clean[0] != clean[-1]:
            clean.append(clean[0])
        if filled:
            # the outline of a solid is drawn with the same round drop, only thinner
            self.solid.append(Polygon(clean).buffer(0).buffer(self.w * 0.30, 24, join_style="mitre", mitre_limit=2.5))
        elif closed:
            self.solid.append(LineString(clean + clean[1:2]).buffer(self.w / 2, 24, join_style="mitre", mitre_limit=2.5))
        else:
            # straight ends reach a little further than the points they are drawn to
            for end, inner in ((0, 1), (-1, -2)):
                (x, y), (u, v) = clean[end], clean[inner]
                f = 0.28 * self.w / math.dist((x, y), (u, v))
                clean[end] = (x + (x - u) * f, y + (y - v) * f)
            self.solid.append(LineString(clean).buffer(self.w / 2, 24, cap_style="flat", join_style="mitre", mitre_limit=2.5))

    def ring(self, x, y, r):
        x, y = self.place((x, y))
        r *= UNIT
        self.solid.append(Point(x, y).buffer(r + self.w / 2, 32).difference(Point(x, y).buffer(max(r - self.w / 2, 8), 32)))

    def run(self, path):
        t, i, pts, pos, start, filled = tokens(path), 0, [], (0, 0), (0, 0), False

        def num(n):
            nonlocal i
            v = [float(x) for x in t[i:i + n]]
            i += n
            return v

        def flush(closed=False):
            nonlocal pts
            if pts:
                self.stroke(pts, closed, filled)
            pts = []

        cmd = None
        while i < len(t):
            if not re.match(r"-?[\d.]*\d", t[i]):
                cmd, i = t[i], i + 1
            if cmd == "F":
                flush(); filled = True
                continue
            if cmd == "M":
                if pts:
                    flush(); filled = False
                pos = start = tuple(num(2)); pts = [pos]; cmd = "L"
                if len(t) > i - 3 and i >= 4 and t[i - 4] == "F":
                    filled = True
            elif cmd == "Z":
                flush(True); filled = False
            elif cmd in "LHV":
                x, y = num(2) if cmd == "L" else (num(1)[0], pos[1]) if cmd == "H" else (pos[0], num(1)[0])
                pos = (x, y); pts.append(pos)
            elif cmd == "C":
                a = num(6); q = (a[4], a[5]); self.bezier(pos, a[:2], a[2:4], q, pts); pos = q
            elif cmd == "O":
                flush(); x, y, r = num(3)
                self.ring(x, y, r)
            elif cmd == "@":
                flush(); x, y, r = num(3)
                self.stroke([(x + max(r - self.inset, 0.05) * math.cos(math.tau * j / 48), y + max(r - self.inset, 0.05) * math.sin(math.tau * j / 48)) for j in range(48)], True, True)
            elif cmd == "R":
                x, y, w, h, r = num(5); flush(); box = []
                for cx, cy, a0 in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
                    box += [(cx + r * math.cos(math.radians(a0 + 6 * j)), cy + r * math.sin(math.radians(a0 + 6 * j))) for j in range(16)]
                self.stroke(box, True, filled); filled = False
            elif cmd == "!":
                # what follows stays clear of what is there
                flush(); below = unary_union(self.solid); rest = " ".join(t[i:])
                over = Glyph(self.w, self.place, self.gap); over.inset = self.inset; over.run(rest)
                top = unary_union(over.solid)
                self.solid = [below.difference(top.buffer(self.gap, 24)), top]
                return
        flush()

    inset = 0.0


def polish(shapes, r):
    """Breaks the edges: inner corners fill a little, outer ones lose their point."""
    body = unary_union(shapes).buffer(0)
    return body.buffer(-r, 16).buffer(2 * r, 16).buffer(-r, 16)


def sign(path, w):
    g = Glyph(w, lambda p: ((p[0] - 12) * UNIT + CENTER[0], (12 - p[1]) * UNIT + CENTER[1]), w * 0.7)
    g.inset = 0.30 * w / UNIT
    g.run(path)
    return polish(g.solid, w * 0.13)


# ------------------------------------------------------------------- font ----
def outline(shape, dx=0, dy=0):
    pen = TTGlyphPen(None)
    polys = [shape] if shape.geom_type == "Polygon" else list(getattr(shape, "geoms", []))
    for poly in polys:
        if poly.is_empty or poly.geom_type != "Polygon" or poly.area < 30:
            continue
        for ring, clockwise in [(poly.exterior, True)] + [(r, False) for r in poly.interiors]:
            ring = ring.simplify(0.35)
            pts = [(round(x + dx), round(y + dy)) for x, y in ring.coords[:-1]]
            pts = [p for p, q in zip(pts, pts[1:] + pts[:1]) if p != q]
            if len(pts) < 3:
                continue
            area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
            if (area > 0) == clockwise:
                pts.reverse()
            pen.moveTo(pts[0])
            for p in pts[1:]:
                pen.lineTo(p)
            pen.closePath()
    return pen.glyph()


def build(source, target, style, letters, w):
    font = TTFont(source / f"JetBrainsMonoNerdFont-{letters}.ttf")
    options = subset.Options(drop_tables=["DSIG", "PfEd", "FFTM"], layout_features=["kern", "mark", "mkmk", "ccmp", "locl", "zero"], name_IDs=["*"], notdef_outline=True, hinting=False)
    cutter = subset.Subsetter(options)
    # everything but the private use areas; brands and signs that are not drawn
    # here come from the Nerd Font, as fallback
    cutter.populate(unicodes=[c for c in font.getBestCmap() if c < 0x2C00])
    cutter.subset(font)
    # Letters whose parts overlap show the seam: one outline each
    glyphs = font.getGlyphSet()
    for name in font.getGlyphOrder():
        if font["glyf"][name].isComposite() or font["glyf"][name].numberOfContours < 2:
            continue
        path = pathops.Path()
        glyphs[name].draw(path.getPen(glyphSet=glyphs))
        path.simplify(clockwise=True)
        pen = TTGlyphPen(None)
        path.draw(pen)
        font["glyf"][name] = pen.glyph()
    # The signs lie beyond the first plane, which needs a table of its own kind
    full = CmapSubtable.newSubtable(12)
    full.platformID, full.platEncID, full.language, full.cmap = 3, 10, 0, dict(font.getBestCmap())
    font["cmap"].tables.append(full)
    for code, path in SIGNS.items():
        name = f"sign{code:05X}"
        font["glyf"][name] = outline(sign(path, w))
        font["hmtx"][name] = (600, min((x for x, _ in font["glyf"][name].coordinates), default=0))
        full.cmap[code] = name
    font.setGlyphOrder(font["glyf"].glyphOrder)     # which has grown by the signs
    weight = {"Regular": 400, "Medium": 500, "SemiBold": 600, "Bold": 700, "ExtraBold": 800}[style]
    font["OS/2"].usWeightClass = weight
    font["OS/2"].fsSelection = font["OS/2"].fsSelection & ~0b1100001 | {"Regular": 1 << 6, "Bold": 1 << 5}.get(style, 0)
    font["head"].macStyle = int(style == "Bold")
    for record in font["name"].names:
        if record.nameID in (1, 2, 3, 4, 6, 16, 17):
            record.string = {1: "Isola Glass" if style in ("Regular", "Bold") else f"Isola Glass {style}", 16: "Isola Glass",
                             6: f"IsolaGlass-{style}",
                             2: "Bold" if style == "Bold" else "Regular", 17: style}.get(record.nameID, f"Isola Glass {style}")
    font.save(target / f"IsolaGlass-{style}.ttf")


if __name__ == "__main__":
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    target.mkdir(parents=True, exist_ok=True)
    for style, made in WEIGHTS.items():
        build(source, target, style, *made)
