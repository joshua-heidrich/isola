"""Draws the runes of the bar and their alphabet, and writes them to Runes.js.

    python3 runes.py Runes.js [sheet.svg]

Everything is made of one stroke: a pen with a broad nib, held at one angle,
that swells and runs out into a point. A sign is a list of such strokes on a
field of 60 x 60 with an empty middle, where its value stands. Letters and
digits are 100 high. Needs numpy and shapely. font.py makes fonts of the same strokes."""
import json, math, sys
import numpy as np
from shapely.geometry import MultiPoint, Point, Polygon
from shapely.ops import unary_union

NIB = math.radians(-38)


class Pen:
    """Collects strokes: the outline to fill, and the line the light runs along."""
    def __init__(self, thick, thin, sharp=0.8):
        self.sharp = sharp      # how slowly a stroke swells out of its point
        self.thick, self.thin, self.parts, self.lines = thick, thin, [], []

    def stroke(self, pts, k=1.0, start=0.0, end=0.0, taper=0.32, line=True):
        """`start`, `end`: width left at the ends (0 a point, 1 full)."""
        p = np.array(pts, float); d = np.gradient(p, axis=0)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))]); s = s / s[-1]
        a = np.arctan2(d[:, 1], d[:, 0])
        w = self.thin + (self.thick - self.thin) * np.abs(np.sin(a - NIB)) ** 1.2
        ease = lambda t: np.sin(np.clip(t, 0, 1) * math.pi / 2) ** self.sharp
        w = w * k * (start + (1 - start) * ease(s / taper)) * (end + (1 - end) * ease((1 - s) / taper))
        w = np.maximum(w, 0.12 * self.thick)
        discs = [Point(x, y).buffer(r / 2, quad_segs=5) for (x, y), r in zip(p, w)]
        self.parts += [unary_union([discs[i], discs[i + 1]]).convex_hull for i in range(len(discs) - 1)]
        if line:
            q = p[:: max(1, len(p) // 14)]; q = q if np.allclose(q[-1], p[-1]) else np.vstack([q, p[-1]])
            self.lines.append("M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in q))
        return self

    def line(self, x0, y0, x1, y1, **o):
        t = np.linspace(0, 1, 24)[:, None]
        return self.stroke(np.array([x0, y0]) * (1 - t) + np.array([x1, y1]) * t, **o)

    def curve(self, *c, n=34, **o):
        """x0 y0, then control, control, end for every piece."""
        p = np.array(c, float).reshape(-1, 2); out = []
        for i in range(0, len(p) - 1, 3):
            t = np.linspace(0, 1, n)[:, None]; a, b, c_, d = p[i:i + 4]
            out.append((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c_ + t ** 3 * d)
        return self.stroke(np.vstack([out[0]] + [q[1:] for q in out[1:]]), **o)

    def arc(self, cx, cy, r, a0, a1, r1=None, **o):
        a = np.radians(np.linspace(a0, a1, max(12, int(abs(a1 - a0) / 5)))); q = np.linspace(r, r if r1 is None else r1, len(a))
        return self.stroke(np.stack([cx + q * np.cos(a), cy + q * np.sin(a)], 1), **o)

    def ring(self, cx, cy, r, **o):
        return self.arc(cx, cy, r, -140, 220, start=1, end=1, **o)

    def gem(self, x, y, s, sx=None):
        sx = sx or s * 0.78
        self.parts.append(Polygon([(x, y - s), (x + sx, y), (x, y + s), (x - sx, y)]))
        return self

    def mirror(self, draw):
        """Draws the left half, and the same mirrored."""
        real = self.stroke
        def both(pts, **o):
            real(pts, **o); return real(np.array(pts, float) * [-1, 1], **o)
        self.stroke = both; draw(self); self.stroke = real
        return self

    def out(self, tol):
        g = unary_union(self.parts).buffer(0).simplify(tol); d = ""
        for q in getattr(g, "geoms", [g]):
            for ring in [q.exterior, *q.interiors]:
                d += "M" + "L".join(f"{x:.2f} {y:.2f}" for x, y in list(ring.coords)[:-1]) + "Z"
        return d, "".join(self.lines)


signs = {}
def sign(name, thick=2.5, thin=0.9):
    def add(f):
        p = Pen(thick, thin); f(p); d, l = p.out(0.03); signs[name] = {"d": d, "l": l}
        return f
    return add

# ---- The bar's signs ----
@sign("isola")
def _(p):
    p.arc(0, -13, 10.5, 150, 390)
    p.mirror(lambda p: p.curve(0, -9, -8, -9, -9, 7, -25, 8, end=0, start=1))
    p.line(-17, 15, 17, 15, k=1.1); p.line(-9.5, 21, 9.5, 21); p.gem(0, 27.5, 2.2)
    p.gem(0, -13, 2.4)
@sign("shield")
def _(p):
    p.mirror(lambda p: p.curve(0, -28, -7, -21, -15, -19, -24, -19.5, start=0.6))
    p.mirror(lambda p: p.curve(-24.5, -23, -26, 6, -16, 20, 0, 29.5, k=1.15, end=0.2))
    p.gem(0, -18.5, 2.3)
@sign("bell")
def _(p):
    p.mirror(lambda p: p.curve(0, -23.5, -17, -21, -13, -4, -17, 6, -19, 12, -22, 14, -26, 17, k=1.1, start=0.5))
    p.curve(-26, 19.5, -9, 23, 9, 23, 26, 19.5); p.gem(0, -28, 2.4)
@sign("clapper")
def _(p): p.gem(0, 27.5, 2.8)
@sign("chalice")
def _(p):
    p.mirror(lambda p: p.curve(-29, -5, -24, -4, -25, 3, -22, 11, -18, 21, -9, 25, 0, 25, k=1.15, end=0.7))
    p.gem(0, 29.2, 1.6)
@sign("arrow")
def _(p):
    p.line(0, -31, 0, -13, start=0.1, end=0.5); p.mirror(lambda p: p.curve(-8.5, -21, -5, -19, -2, -17, 0, -12.5, end=0.5))
@sign("ingwaz")
def _(p):
    for a in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][a]
        q = [(-29.5, 4.5), (4.5, -29.5)]; r = [(x * c - y * s, x * s + y * c) for x, y in q]
        p.line(*r[0], *r[1], taper=0.22)
    for x, y in ((0, -29), (29, 0), (0, 29), (-29, 0)): p.gem(x * 1.0, y * 1.0, 1.7)
@sign("rails")
def _(p):
    p.curve(-31, -23, -12, -25.5, 12, -25.5, 31, -23); p.curve(-31, 23, -12, 25.5, 12, 25.5, 31, 23)
@sign("notch")
def _(p): p.line(0, -5, 0, 5, start=1, end=0, taper=0.7)
@sign("arms")
def _(p):
    for i in range(6): p.arc(0, 0, 15.5, i * 60, i * 60 + 96, r1=29, start=0.0, taper=0.4)
@sign("tree")
def _(p):
    p.line(0, 25, 0, -23, start=0.4, end=0.3); p.mirror(lambda p: p.curve(0, 9, -8, 6, -17, 0, -18, -13, start=0.5, end=0.3))
    for x, y in ((0, -26.5), (-18, -16.5), (18, -16.5)): p.gem(x, y, 3.2)
    p.line(-11, 26, 11, 26)
@sign("waves")
def _(p):
    p.gem(0, 19, 3.6)
    for r in (13, 23.5, 34): p.arc(0, 19, r, 222, 318, taper=0.4)
for i, r in enumerate((13, 23.5, 34)):
    @sign(f"wave{i}")
    def _(p): p.arc(0, 19, r, 222, 318, taper=0.4)
@sign("bind")
def _(p):
    p.line(0, -28, 0, 28, start=0.35, end=0.35, taper=0.2)
    p.line(-1, -28, 13.5, -13, start=0.6, end=0.7); p.line(13.5, -13.5, -14.5, 14.5, start=0.7)
    p.line(-1, 28, 13.5, 13, start=0.6, end=0.7); p.line(13.5, 13.5, -14.5, -14.5, start=0.7)
@sign("wheel")
def _(p):
    p.ring(0, 0, 16)
    for i in range(8):
        a = i * math.pi / 4; c, s = math.cos(a), math.sin(a); p.line(18.5 * c, 18.5 * s, 29 * c, 29 * s, start=0.9, end=0, taper=0.8, k=1.25)
    p.ring(0, 0, 6.5, k=0.85)
@sign("wheelet")
def _(p):
    p.ring(0, 0, 7.5, k=0.8)
    for i in range(6):
        a = i * math.pi / 3; c, s = math.cos(a), math.sin(a); p.line(9.5 * c, 9.5 * s, 14.5 * c, 14.5 * s, start=0.9, end=0, taper=0.8)
@sign("knot")
def _(p):
    a, r = 8.2, 8.4
    for i in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][i]; R = lambda x, y: (x * c - y * s, x * s + y * c)
        p.line(*R(-a - r, -a), *R(a + r, -a), start=0.9, end=0.9)
        m = R(-a - r, -a - r); p.arc(*m, r, 90 + 90 * i, 360 + 90 * i, start=0.9, end=0.9)
    p.gem(0, 0, 2.6)
@sign("key")
def _(p):
    p.arc(0, -15.5, 11.5, 100, 440, start=0.3, end=0.3); p.line(0, -4, 0, 29, start=0.8, end=0.1)
    p.line(0, 14, 11, 8.5, start=0.9); p.line(0, 23, 14, 16, start=0.9); p.gem(0, -15.5, 2.8)
@sign("lid")
def _(p): p.curve(-29, 2, -13, -21, 13, -21, 29, 2, k=1.15)
@sign("lashes")
def _(p):
    for x, y, a in ((-15.5, -15.5, 236), (0, -20, 270), (15.5, -15.5, 304)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); p.line(x, y, x + 8 * c, y + 8 * s, start=0.9, taper=0.8)
@sign("eye")
def _(p): p.curve(-29, 2, -13, 20, 13, 20, 29, 2); p.ring(0, 0, 8.6); p.gem(0, 0, 3)
@sign("asleep")
def _(p):
    p.curve(-29, -4, -13, 15, 13, 15, 29, -4, k=1.15)
    for x, y, a in ((-20, 6, 128), (-10.5, 11.5, 108), (0, 13, 90), (10.5, 11.5, 72), (20, 6, 52)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); p.line(x, y, x + 8 * c, y + 8 * s, start=0.9, taper=0.8)
@sign("iris")
def _(p):
    p.ring(0, 0, 27)
    for i in range(6):
        a = math.radians(i * 60); b = math.radians(i * 60 + 128)
        p.line(25.5 * math.cos(a), 25.5 * math.sin(a), 11.2 * math.cos(b), 11.2 * math.sin(b), start=0.8, taper=0.6)
@sign("gem")
def _(p): p.gem(0, 0, 5)
@sign("disc")
def _(p):
    p.arc(0, 0, 20.5, 200, 290); p.arc(0, 0, 20.5, 20, 110); p.arc(0, 0, 14, 235, 325); p.arc(0, 0, 14, 55, 145); p.ring(0, 0, 6.5, k=0.8); p.gem(0, 0, 2)
@sign("rim", 1.7, 0.7)
def _(p): p.ring(0, 0, 27)
@sign("mark")
def _(p): p.line(0, -28, 0, -21.5, start=0.6, end=0, taper=0.9)
@sign("flare", 2.0, 1.3)
def _(p): p.line(-23, 0, 23, 0, k=0.7, taper=0.5); p.gem(0, 0, 3)
@sign("horn")
def _(p):
    p.gem(-15, 0, 4)
    for r in (11, 19, 27): p.arc(-15, 0, r, -48, 48, taper=0.4)
# ---- Sky ----
@sign("sun")
def _(p):
    p.ring(0, 0, 17)
    for i in range(16):
        a = i * math.pi / 8; c, s = math.cos(a), math.sin(a); r = 29.5 if i % 2 == 0 else 25
        p.line(20 * c, 20 * s, r * c, r * s, start=0.9, taper=0.8)
@sign("moon")
def _(p):
    p.arc(0, 0, 27, 40, 280, k=1.15); p.arc(9, -5.5, 21.5, 58, 262, k=0.8)
    p.gem(17, -21, 3.2); p.gem(24.5, -9, 1.8); p.gem(22, 12, 1.5)
@sign("cloud")
def _(p):
    p.curve(-28, -1, -34, -15, -18, -20, -13, -13); p.curve(-16.5, -14, -14, -34, 11, -34, 13, -16, k=1.15); p.curve(11, -17.5, 21, -23, 33, -12, 27, -1)
@sign("glimpse")
def _(p):
    p.arc(17, -17, 8, 190, 385)
    for a in (205, 245, 285, 325, 365):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); p.line(17 + 10.5 * c, -17 + 10.5 * s, 17 + 15 * c, -17 + 15 * s, start=0.9, taper=0.8)
@sign("fog")
def _(p):
    for y, x in ((-22, 0), (-15.5, 5), (19, -4), (25.5, 2)): p.curve(-24 + x, y, -12 + x, y - 5, -8 + x, y + 5, x, y, 8 + x, y - 5, 12 + x, y + 5, 24 + x, y)
@sign("drop")
def _(p): p.line(2, -5, -2, 5, start=0, end=0.7, k=1.1)
@sign("flake")
def _(p):
    for i in range(3):
        a = math.radians(30 + 60 * i); c, s = math.cos(a), math.sin(a); p.line(-4 * c, -4 * s, 4 * c, 4 * s, k=0.7)
@sign("bolt")
def _(p): p.line(4, -11, -4, 1, start=0.2, end=0.8); p.line(-4, 1, 4, -2, start=0.8, end=0.8); p.line(4, -2, -4, 12, start=0.8, end=0)
@sign("sunlet", 1.9, 1.0)
def _(p):
    p.ring(0, 0, 4)
    for i in range(8):
        a = i * math.pi / 4; c, s = math.cos(a), math.sin(a); p.line(6 * c, 6 * s, 9.5 * c, 9.5 * s, start=0.9, taper=0.8)
@sign("moonlet", 1.9, 1.0)
def _(p): p.arc(0, 0, 6.5, 40, 290, k=1.2); p.arc(2.6, -1.4, 5, 62, 268, k=0.8)
# The way of the sun over the clock: orbit() in ClockRune.qml
@sign("orbit", 1.8, 0.9)
def _(p):
    u = np.linspace(-1, 1, 70); p.stroke(np.stack([82 * u, 26 - 52 * (1 - np.abs(u) ** 3.2)], 1), taper=0.45)
@sign("horizon", 1.6, 1.0)
def _(p): p.line(-86, 0, 86, 0, taper=0.5)
@sign("thread", 1.6, 1.0)
def _(p): p.line(0, 0, 100, 0, taper=0.12)
# ---- Actions ----
@sign("pause")
def _(p): p.line(-4.5, -9, -4.5, 9, start=0.5, end=0.5, k=1.2); p.line(4.5, -9, 4.5, 9, start=0.5, end=0.5, k=1.2)
@sign("play")
def _(p): p.line(-6, -11, -6, 11, start=0.4, end=0.4); p.line(-7, -10, 10, 0, start=0.6, end=0.9); p.line(-7, 10, 10, 0, start=0.6, end=0.9)
@sign("next")
def _(p):
    for x in (-8, 2): p.curve(x, -9, x + 3, -5, x + 6, -2, x + 8, 0, end=0.9); p.curve(x, 9, x + 3, 5, x + 6, 2, x + 8, 0, end=0.9)
@sign("check")
def _(p): p.line(-8, 1, -2, 8, start=0.2, end=0.9); p.line(-2, 8, 10, -9, start=0.9)
@sign("alert")
def _(p): p.line(0, -11, 0, 4, start=1, end=0.1, taper=0.7, k=1.3); p.gem(0, 9, 2.4)
@sign("turn")
def _(p): p.arc(0, 0, 9.5, -300, -15, start=0.1, end=0.8); p.line(9.2, -1.5, 3.5, -5, start=0.9); p.line(9.2, -1.5, 12.5, -8, start=0.9)
@sign("slash")
def _(p): p.line(-25, 25, 25, -25, k=1.1)
# ---- Apps ----
@sign("ai")
def _(p):
    for i in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][i]; q = [(0, -24), (2.5, -7), (7, -2.5), (24, 0)]; p.curve(*[v for x, y in q for v in (x * c - y * s, x * s + y * c)])
    p.gem(18, -18, 3.4); p.gem(-19, 17, 2.4)
@sign("spotify")
def _(p):
    p.ring(0, 0, 24); p.curve(-14, -7, -5, -11, 7, -10, 15, -4, k=1.1); p.curve(-12, 1, -4, -3, 5, -2, 12, 4); p.curve(-10, 9, -3, 6, 4, 6, 9, 11)
@sign("discord")
def _(p):
    p.mirror(lambda p: p.curve(-7, -15, -14, -14, -18, -12, -20, -8, -25, 2, -26, 10, -25, 15, -21, 19, -15, 21, -11, 13, start=0.6, end=0.4))
    p.curve(-12, -11, -5, -14, 5, -14, 12, -11); p.curve(-15, 11, -7, 16, 7, 16, 15, 11); p.gem(-8, 2, 4.2); p.gem(8, 2, 4.2)
@sign("steam")
def _(p): p.arc(0, 0, 24, 165, 500); p.ring(8, -7, 7.5); p.ring(-7, 10, 5); p.line(-23, 3, -11, 8.5, start=0.6, end=0.7); p.line(-3, 6.5, 3, -2, start=0.8, end=0.8); p.gem(8, -7, 2.2)
@sign("browser")
def _(p):
    p.ring(0, 0, 24); p.ring(0, 0, 9)
    for i in range(3):
        a = math.radians(-90 + 120 * i); b = a + math.radians(68); p.line(9 * math.cos(a), 9 * math.sin(a), 24 * math.cos(b), 24 * math.sin(b), start=0.8, end=0.7)
@sign("whatsapp")
def _(p): p.arc(1, -1, 23, 128, 460); p.line(-13, 17.5, -21, 24, start=0.7); p.line(-21, 24, 2, 22, start=0.3, end=0.8); p.curve(-9, -11, -11, 1, 0, 13, 13, 10, k=1.3, start=0.7, end=0.7); p.line(-9, -11, -4, -7, start=0.9); p.line(13, 10, 8, 5, start=0.9)
@sign("github")
def _(p):
    p.arc(0, 0, 24, 112, 428, start=0.3, end=0.3)
    p.mirror(lambda p: p.curve(-11, -13, -17, -2, -13, 6, -4, 8, start=0.9, end=0.6)); p.mirror(lambda p: p.line(-11, -14, -4, -10, start=0.8)); p.line(-4, -10, 4, -10, start=1, end=1)
    p.mirror(lambda p: p.line(-4.5, 9, -4.5, 21, start=0.7)); p.curve(-5, 17, -11, 19, -10, 13, -15, 12)
@sign("note")
def _(p): p.line(-7, -20, -7, 15, start=0.9, end=0.7); p.line(-7, -20, 12, -24, start=1, end=1, k=1.3); p.line(12, -24, 12, 10, start=0.9, end=0.7); p.gem(-11, 16, 4.6, 5.4); p.gem(8, 11, 4.6, 5.4)

# ---- The alphabet: pointed arches and staves, 100 high ----
letters = {
    "0": (54, [("c", 27, 0, -5, 26, -5, 74, 27, 100), ("c", 27, 0, 59, 26, 59, 74, 27, 100)]),
    "1": (34, [("l", 23, 0, 23, 100, .8, .5), ("l", 23, 1, 4, 24, .8, 0)]),
    "2": (54, [("c", 4, 22, 12, -8, 50, -8, 47, 28, 44, 54, 18, 74, 5, 98), ("l", 4, 98, 53, 98, .8, 0)]),
    "3": (52, [("c", 5, 5, 40, -8, 62, 32, 20, 45, 0, .5), ("c", 20, 45, 70, 50, 58, 106, 3, 98, .5, 0)]),
    "4": (58, [("l", 41, 0, 4, 69, .7, .7), ("l", 3, 69, 57, 69, .7, 0), ("l", 41, 0, 41, 100, .7, .4)]),
    "5": (52, [("l", 13, 1, 48, 1, .8, 0), ("l", 13, 0, 10, 45, .8, .6), ("c", 10, 45, 60, 24, 68, 90, 5, 100, .5, 0)]),
    "6": (54, [("c", 44, 0, 12, 20, -14, 76, 27, 100, 0, .3), ("c", 27, 100, 62, 82, 58, 42, 28, 43, 18, 44, 10, 54, 7, 64, .3, 0)]),
    "7": (50, [("l", 3, 2, 48, 2, .1, .8), ("l", 48, 2, 17, 100, .8, .4)]),
    "8": (54, [("c", 27, 0, -1, 14, 3, 33, 27, 46, 65, 62, 56, 88, 27, 100), ("c", 27, 0, 55, 14, 51, 33, 27, 46, -11, 62, -2, 88, 27, 100)]),
    "9": (54, [("c", 10, 100, 42, 80, 68, 24, 27, 0, 0, .3), ("c", 27, 0, -8, 18, -4, 58, 26, 57, 36, 56, 44, 46, 47, 36, .3, 0)]),
    "A": (64, [("l", 32, 0, 3, 100, .7, .3), ("l", 32, 0, 61, 100, .7, .3), ("l", 14, 66, 50, 66, .5, .5)]),
    "B": (52, [("l", 8, 0, 8, 100, .6, .6), ("c", 8, 1, 50, 4, 52, 36, 9, 46, .7, .5), ("c", 9, 46, 62, 52, 58, 96, 8, 99, .5, .7)]),
    "C": (56, [("c", 52, 12, 24, -14, -14, 40, 14, 80, 24, 96, 40, 100, 53, 86)]),
    "D": (60, [("l", 8, 0, 8, 100, .6, .6), ("c", 8, 1, 74, 6, 74, 94, 8, 99, .7, .7)]),
    "E": (48, [("l", 8, 0, 8, 100, .6, .6), ("l", 8, 2, 45, 2, .8, 0), ("l", 8, 48, 37, 48, .8, 0), ("l", 8, 98, 46, 98, .8, 0)]),
    "F": (46, [("l", 8, 0, 8, 100, .6, .3), ("l", 8, 2, 45, 2, .8, 0), ("l", 8, 48, 36, 48, .8, 0)]),
    "G": (60, [("c", 53, 12, 24, -14, -14, 40, 14, 80, 24, 98, 46, 98, 53, 82, 0, .6), ("l", 53, 52, 53, 96, .7, .3), ("l", 33, 54, 55, 54, 0, .8)]),
    "H": (60, [("l", 8, 0, 8, 100, .4, .4), ("l", 52, 0, 52, 100, .4, .4), ("l", 8, 52, 52, 44, .7, .7)]),
    "I": (18, [("l", 9, 0, 9, 100, .4, .4)]),
    "J": (36, [("c", 27, 0, 27, 40, 34, 92, 2, 100, .5, 0)]),
    "K": (54, [("l", 8, 0, 8, 100, .4, .4), ("l", 48, 0, 9, 54, .1, .6), ("l", 18, 42, 53, 100, .6, .1)]),
    "L": (46, [("l", 8, 0, 8, 98, .4, .8), ("l", 8, 98, 46, 98, .8, 0)]),
    "M": (74, [("l", 10, 0, 6, 100, .7, .3), ("l", 10, 0, 37, 66, .7, .5), ("l", 64, 0, 37, 66, .7, .5), ("l", 64, 0, 68, 100, .7, .3)]),
    "N": (62, [("l", 8, 0, 8, 100, .6, .3), ("l", 8, 0, 54, 100, .7, .7), ("l", 54, 0, 54, 100, .3, .6)]),
    "O": (66, [("c", 33, 0, -8, 26, -8, 74, 33, 100), ("c", 33, 0, 74, 26, 74, 74, 33, 100)]),
    "P": (50, [("l", 8, 0, 8, 100, .6, .3), ("c", 8, 1, 60, 2, 60, 50, 8, 58, .7, .3)]),
    "Q": (66, [("c", 33, 0, -8, 26, -8, 74, 33, 100), ("c", 33, 0, 74, 26, 74, 74, 33, 100), ("l", 36, 74, 62, 108, 0, 0)]),
    "R": (54, [("l", 8, 0, 8, 100, .6, .3), ("c", 8, 1, 58, 2, 58, 46, 9, 53, .7, .3), ("l", 20, 52, 53, 100, .5, .1)]),
    "S": (48, [("c", 44, 10, 26, -10, -8, 14, 14, 38, 28, 52, 54, 62, 41, 84, 32, 102, 12, 100, 3, 88)]),
    "T": (56, [("l", 2, 2, 54, 2, 0, 0), ("l", 28, 2, 28, 100, .8, .3)]),
    "U": (60, [("c", 8, 0, 6, 50, 8, 84, 30, 100, .4, .4), ("c", 52, 0, 54, 50, 52, 84, 30, 100, .4, .4)]),
    "V": (60, [("l", 3, 0, 30, 100, .3, .6), ("l", 57, 0, 30, 100, .3, .6)]),
    "W": (84, [("l", 3, 0, 22, 100, .3, .6), ("l", 42, 14, 22, 100, .4, .6), ("l", 42, 14, 62, 100, .4, .6), ("l", 81, 0, 62, 100, .3, .6)]),
    "X": (56, [("l", 4, 0, 52, 100, .3, .3), ("l", 52, 0, 4, 100, .3, .3)]),
    "Y": (56, [("l", 3, 0, 28, 50, .3, .8), ("l", 53, 0, 28, 50, .3, .8), ("l", 28, 48, 28, 100, .8, .3)]),
    "Z": (54, [("l", 3, 2, 51, 2, .1, .8), ("l", 51, 2, 3, 98, .8, .8), ("l", 3, 98, 53, 98, .8, .1)]),
    ":": (22, [("g", 11, 34, 9), ("g", 11, 76, 9)]), ".": (20, [("g", 10, 94, 8)]), ",": (20, [("l", 12, 86, 5, 112, .9, 0)]),
    "'": (16, [("l", 10, 0, 6, 24, .9, 0)]), "°": (30, [("r", 15, 14, 11)]), "-": (34, [("l", 3, 54, 31, 54, 0, 0)]), "–": (48, [("l", 3, 54, 45, 54, 0, 0)]),
    "+": (46, [("l", 3, 54, 43, 54, 0, 0), ("l", 23, 32, 23, 76, 0, 0)]), "/": (40, [("l", 37, 0, 3, 104, .1, .1)]), "!": (20, [("l", 10, 0, 10, 70, 1, 0), ("g", 10, 92, 8)]),
    "?": (46, [("c", 4, 18, 10, -8, 48, -6, 42, 28, 38, 46, 22, 44, 21, 68), ("g", 21, 92, 8)]), "(": (26, [("c", 23, -4, -2, 24, -2, 78, 23, 106)]), ")": (26, [("c", 3, -4, 28, 24, 28, 78, 3, 106)]),
    "%": (74, [("l", 60, 0, 14, 100, .2, .2), ("r", 16, 20, 14), ("r", 58, 80, 14)]), "·": (24, [("g", 12, 54, 9)]), "…": (70, [("g", 10, 94, 8), ("g", 35, 94, 8), ("g", 60, 94, 8)]), "_": (50, [("l", 0, 104, 50, 104, .2, .2)]),
    "\"": (30, [("l", 9, 0, 7, 24, .9, 0), ("l", 23, 0, 21, 24, .9, 0)]), "→": (60, [("l", 3, 54, 56, 54, 0, .9), ("l", 57, 54, 38, 36, .9, 0), ("l", 57, 54, 38, 72, .9, 0)]),
    "&": (64, [("c", 60, 100, 34, 72, 4, 32, 14, 12, 24, -8, 46, 6, 36, 26, 26, 44, 0, 56, 6, 82, 14, 106, 48, 100, 56, 58)]), " ": (30, []),
}
for a, b, x in (("A", "Ä", 32), ("O", "Ö", 33), ("U", "Ü", 30)):
    w, parts = letters[a]; letters[b] = (w, [*parts, ("g", x - 14, -16, 8), ("g", x + 14, -16, 8)])
def alphabet(thick, thin, sharp, taper):
    out = {}
    for ch, (w, parts) in letters.items():
        p = Pen(thick, thin, sharp)
        for kind, *v in parts:
            if kind == "l": p.line(*v[:4], start=v[4], end=v[5], taper=taper)
            elif kind == "c":
                n = len(v) - (len(v) - 2) % 6; ends = v[n:] or (0, 0); p.curve(*v[:n], start=ends[0], end=ends[1], taper=taper)
            elif kind == "g": p.gem(*v)
            elif kind == "r": p.ring(*v, k=0.75)
        out[ch] = {"d": p.out(0.12)[0] if parts else "", "w": w}
    return out
display, small = alphabet(11.5, 4.2, 1.15, 0.45), alphabet(15.5, 8, 1, 0.4)

if __name__ == "__main__":
    with open(sys.argv[1], "w") as f:
        f.write(".pragma library\n// Written by runes.py: outlines to fill (d), the lines light runs along (l),\n// and two cuts of the alphabet, for large and for small type (w: width).\n")
        for n, v in (("signs", signs), ("display", display), ("small", small)):
            f.write(f"const {n} = {{\n" + ",\n".join(f"  {json.dumps(k, ensure_ascii=False)}: {json.dumps(x)}" for k, x in v.items()) + "\n};\n")
    if len(sys.argv) > 2:
        s = ""; x = y = 0
        for k, v in signs.items():
            s += f'<g transform="translate({40 + x * 80} {42 + y * 90})"><path d="{v["d"]}" fill="#dfe6ff"/></g>'; x += 1
            if x == 14: x, y = 0, y + 1
        y0 = 42 + (y + 1) * 90
        for (al, h, text) in ((display, 44, "0123456789 14:36 9° -2°"), (display, 26, "ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789 14:36"), (small, 15, "MIDNIGHT DRIVE  THE EXAMPLE BAND & SONS  (LIVE)  QUICK WAXY JUMP  UPDATE 41/120"), (small, 11, "MIDNIGHT DRIVE  THE EXAMPLE BAND  WEDNESDAY DIENSTAG")):
            x = 20
            for ch in text: s += f'<g transform="translate({x} {y0 - h}) scale({h / 100})"><path d="{al[ch]["d"]}" fill="#fff"/></g>'; x += (al[ch]["w"] + 16) * h / 100
            y0 += h + 26
        open(sys.argv[2], "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="1140" height="{y0}"><rect width="100%" height="100%" fill="#1e1b3a"/>{s}</svg>')
