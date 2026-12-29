"""Makes the two fonts of the runes from the strokes in runes.py.

    python3 font.py <folder with AlegreyaSans-*.ttf> fonts/ [sheet.svg]

Isola Rune       the alphabet: capitals, and small capitals for small letters
Isola Rune Text  Alegreya Sans with lining figures, for everything longer
Both carry the shell's icons, at the places the Nerd Font has them, so every
icon in the shell is drawn with the same pen. Needs fontTools besides."""
import math, os, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from shapely.geometry.polygon import orient
from shapely.ops import unary_union
from runes import Pen, letters

UPM = 1000
icons = {}
def icon(*codes, thick=5.4, thin=2.7):
    def add(f):
        p = Pen(thick, thin); f(p); g = unary_union(p.parts).buffer(0).simplify(0.06)
        for c in codes: icons[c] = g
        return f
    return add
def rot(p, n, draw):
    """The same strokes, n times around the middle."""
    real = p.stroke
    def turned(pts, **o):
        import numpy as np
        for i in range(n):
            a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
            real(np.array(pts, float) @ np.array([[c, s], [-s, c]]), **o)
        return p
    p.stroke = turned; draw(p); p.stroke = real
def rays(p, n, r0, r1, a0=0, a1=360, cx=0, cy=0, k=1):
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n if a1 - a0 == 360 else n - 1)); c, s = math.cos(a), math.sin(a)
        p.line(cx + r0 * c, cy + r0 * s, cx + r1 * c, cy + r1 * s, start=0.9, end=0.1, taper=0.7, k=k)
def cloud(p, y=0, s=1):
    f = lambda *v: [q * s + (y if i % 2 else 0) for i, q in enumerate(v)]
    p.curve(*f(-20, 12, -34, 10, -32, -8, -17, -7)); p.curve(*f(-19, -7, -16, -26, 10, -27, 14, -8), k=1.1); p.curve(*f(12, -8, 28, -12, 34, 10, 20, 12)); p.line(*f(-21, 12, 21, 12), start=0.5, end=0.5)
def note(p, x, y, h=30): p.line(x, y, x, y - h, start=0.7, end=0.9); p.gem(x - 5, y + 1, 6.5, 7.5)
def chev(p, dx, dy, x=0, y=0, s=11):
    # The point is at (dx, dy), the arms open the other way
    for q in (-1, 1): p.line(x + dx * s * 0.6, y + dy * s * 0.6, x - dx * s * 0.6 + dy * s * q, y - dy * s * 0.6 + dx * s * q, start=0.95, end=0.05, k=1.15)
def lock(p): p.curve(-18, 0, -16, 26, 16, 26, 18, 0, start=0.7, end=0.7); p.line(-22, 0, 22, 0, k=1.1, start=0.2, end=0.2); p.gem(0, 10, 4.6)

@icon(0xf0026)   # alert
def _(p): p.line(0, -27, -27, 22, start=0.6, end=0.8); p.line(0, -27, 27, 22, start=0.6, end=0.8); p.line(-28, 22, 28, 22, start=0.5, end=0.5); p.line(0, -10, 0, 7, start=1, end=0.1, taper=0.7); p.gem(0, 14, 3.4)
def bell(p):
    p.mirror(lambda p: p.curve(0, -24, -18, -21, -12, -2, -18, 9, -20, 12, -23, 15, -26, 16, start=0.6)); p.curve(-25, 17, -9, 20, 9, 20, 25, 17); p.gem(0, 26, 4.2)
@icon(0xf009a, 0xf009c)
def _(p): bell(p)
@icon(0xf009b)
def _(p): bell(p); p.line(-26, 26, 26, -26)
def bind(p, r=22, d=11.5):
    p.line(0, -27, 0, 27, start=0.4, end=0.4); p.line(0, -27, d, -d, start=0.7, end=0.8); p.line(d, -d, -d, d, start=0.7); p.line(0, 27, d, d, start=0.7, end=0.8); p.line(d, d, -d, -d, start=0.7)
@icon(0xf00af)
def _(p): bind(p)
@icon(0xf00b1)
def _(p): bind(p); p.gem(-23, 0, 4.4); p.gem(23, 0, 4.4)
@icon(0xf00b2)
def _(p): bind(p); p.line(-24, -22, 24, 22)
@icon(0xf00e0, 0xf0599, 0xf05a8)
def _(p): p.ring(0, 0, 12.5); rays(p, 8, 17, 28)
@icon(0xf00ed)
def _(p): p.line(-23, -17, 23, -17, k=1.2, start=0.3, end=0.3); p.line(-21, -18, -21, 23, start=0.7, end=0.5); p.line(21, -18, 21, 23, start=0.7, end=0.5); p.line(-23, 23, 23, 23, start=0.4, end=0.4); p.line(-10, -28, -10, -12, end=0.3); p.line(10, -28, 10, -12, end=0.3); p.gem(0, 4, 6)
@icon(0xf0100)
def _(p): p.ring(0, 4, 11); p.line(-27, -13, -27, 22, start=0.6, end=0.6); p.line(27, -13, 27, 22, start=0.6, end=0.6); p.line(-28, 22, 28, 22, start=0.5, end=0.5); p.line(-28, -13, -11, -13, start=0.5); p.line(28, -13, 11, -13, start=0.5); p.curve(-12, -13, -8, -24, 8, -24, 12, -13); p.gem(0, 4, 3)
@icon(0xf012c)
def _(p): p.line(-21, 2, -6, 19, start=0.2, end=0.95, k=1.1); p.line(-6, 19, 24, -19, start=0.95, k=1.1)
for code, dx, dy in ((0xf0140, 0, 1), (0xf0141, -1, 0), (0xf0142, 1, 0), (0xf0143, 0, -1)):
    @icon(code)
    def _(p): chev(p, dx, dy, s=18)
@icon(0xf0156)
def _(p): p.line(-17, -17, 17, 17); p.line(17, -17, -17, 17)
@icon(0xf0176)   # caffeine: the open eye
def _(p): p.curve(-29, 1, -13, -20, 13, -20, 29, 1, k=1.1); p.curve(-29, 1, -13, 20, 13, 20, 29, 1); p.ring(0, 0, 8); p.gem(0, 0, 3.4)
@icon(0xf04b2, 0xf0904)   # asleep
def _(p):
    p.curve(-28, -7, -13, 13, 13, 13, 28, -7, k=1.15)
    for x, y, a in ((-18, 5, 126), (0, 11, 90), (18, 5, 54)): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); p.line(x, y, x + 12 * c, y + 12 * s, start=0.9, taper=0.8)
@icon(0xf018d, 0xf07b7)
def _(p): p.line(-25, -16, -6, 1, start=0.2, end=0.9, k=1.1); p.line(-6, 1, -25, 18, start=0.9, end=0.1, k=1.1); p.line(3, 19, 26, 19)
def cup(p): p.curve(-26, 6, -22, 7, -24, 24, -8, 24, 0, 24, 0, 24, 8, 24, 24, 24, 22, 7, 26, 6, k=1.1)
@icon(0xf01da, 0xf03d4)
def _(p): cup(p); p.line(0, -28, 0, 12, start=0.2, end=0.8); p.line(-12, 0, 0, 13, end=0.9); p.line(12, 0, 0, 13, end=0.9)
@icon(0xf0552)
def _(p): cup(p); p.line(0, 13, 0, -27, start=0.2, end=0.8); p.line(-12, -15, 0, -28, end=0.9); p.line(12, -15, 0, -28, end=0.9)
@icon(0xf0200)
def _(p): p.line(0, 24, 0, -20, start=0.5, end=0.4); p.mirror(lambda p: p.curve(0, 12, -9, 8, -18, 2, -19, -10, start=0.6, end=0.4)); p.gem(0, -24, 5); p.gem(-19, -14, 5); p.gem(19, -14, 5); p.line(-12, 25, 12, 25)
@icon(0xf02ad)
def _(p): p.arc(0, 0, 23, -42, -330, start=0.2, end=0.6, k=1.1); p.line(1, 2, 24, 2, start=0.1, end=0.9)
@icon(0xf02d1)
def _(p): p.mirror(lambda p: p.curve(0, 25, -14, 12, -28, 1, -26, -12, -23, -26, -4, -26, 0, -11, k=1.15, end=0.6, start=0.6))
@icon(0xf0306)
def _(p): p.ring(0, -15, 10.5); p.line(0, -4, 0, 28, start=0.9, end=0.2); p.line(0, 12, 12, 6, start=0.9); p.line(0, 22, 14, 15, start=0.9)
@icon(0xf030c)
def _(p):
    a, r = 8, 8
    for i in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][i]; R = lambda x, y: (x * c - y * s, x * s + y * c)
        p.line(*R(-a - r, -a), *R(a + r, -a), start=0.9, end=0.9); m = R(-a - r, -a - r); p.arc(*m, r, 90 + 90 * i, 360 + 90 * i, start=0.9, end=0.9)
@icon(0xf033e)
def _(p): lock(p); p.curve(-13, 0, -14, -30, 14, -30, 13, 0, start=0.7, end=0.7)
@icon(0xf033f)
def _(p): lock(p); p.curve(-13, 0, -14, -30, 14, -30, 13, -12, start=0.7, end=0.1)
@icon(0xf0349)
def _(p): p.ring(-5, -5, 16.5); p.line(7, 7, 26, 26, start=0.7, end=0.3, k=1.35)
@icon(0xf035b)
def _(p):
    p.line(-28, -13, 28, -13, start=0.2, end=0.2, k=1.1); p.line(-28, 13, 28, 13, start=0.2, end=0.2)
    for x in (-18, -6, 6, 18): p.line(x, -9, x, 5, start=1, end=0.1, taper=0.7)
def mic(p): p.curve(-8, -14, -8, -30, 8, -30, 8, -14, start=0.7, end=0.7); p.curve(-8, -14, -9, 6, 9, 6, 8, -14, start=0.7, end=0.7); p.curve(-18, -4, -17, 17, 17, 17, 18, -4); p.line(0, 14, 0, 28, start=0.8, end=0.2)
@icon(0xf036c)
def _(p): mic(p)
@icon(0xf036d)
def _(p): mic(p); p.line(-24, -24, 24, 24)
@icon(0xf039f)
def _(p): p.line(-8, -16, 27, -16, start=0.2); p.line(-18, 0, 17, 0, start=0.2); p.line(-28, 16, 7, 16, start=0.2)
@icon(0xf03d7)   # a gift of Gebo: the crossed parcel
def _(p):
    q = [(0, -27), (25, -12), (25, 14), (0, 28), (-25, 14), (-25, -12)]
    for i in range(6): p.line(*q[i], *q[(i + 1) % 6], start=0.5, end=0.5)
    p.line(-25, -12, 0, 1, start=0.5, end=0.8); p.line(25, -12, 0, 1, start=0.5, end=0.8); p.line(0, 1, 0, 28, start=0.8, end=0.5)
@icon(0xf03d8)
def _(p): p.arc(0, 0, 25, 60, 372, k=1.1); p.curve(12, 21, 2, 14, 12, 6, 24, 5); p.gem(-11, -9, 4.4); p.gem(4, -14, 4.4); p.gem(-13, 6, 4.4)
@icon(0xf03e4)
def _(p): p.line(-9, -20, -9, 20, start=0.5, end=0.5, k=1.3); p.line(9, -20, 9, 20, start=0.5, end=0.5, k=1.3)
@icon(0xf040a)
def _(p): p.line(-13, -23, -13, 23, start=0.5, end=0.5, k=1.1); p.line(-14, -22, 21, 0, start=0.6, end=0.9, k=1.1); p.line(-14, 22, 21, 0, start=0.6, end=0.9, k=1.1)
@icon(0xf0425)
def _(p): p.arc(0, 3, 22, -52, 232, k=1.1); p.line(0, -28, 0, 2, start=0.3, end=0.3, k=1.1)
@icon(0xf044a)
def _(p): p.ring(0, 0, 24); p.gem(0, 0, 12)
def turn(p, r=20, k=1.1): p.arc(0, 0, r, -300, -25, start=0.1, end=0.8, k=k); x, y = r * math.cos(math.radians(-22)), r * math.sin(math.radians(-22)); p.line(x, y, x - 13, y - 5, start=0.9, k=k); p.line(x, y, x + 6, y - 13, start=0.9, k=k)
@icon(0xf0450, 0xf0453, 0xf0709)
def _(p): turn(p)
def loop(p): p.line(-20, -13, 18, -13, start=0.2, end=0.9); p.line(20, -13, 10, -23, start=0.9); p.line(20, -13, 10, -3, start=0.9); p.line(20, 13, -18, 13, start=0.2, end=0.9); p.line(-20, 13, -10, 3, start=0.9); p.line(-20, 13, -10, 23, start=0.9)
@icon(0xf0456)
def _(p): loop(p)
@icon(0xf0458)
def _(p): loop(p); p.gem(0, 0, 5)
def shield(p): p.mirror(lambda p: p.curve(0, -27, -7, -21, -14, -19, -23, -19, start=0.6)); p.mirror(lambda p: p.curve(-22.5, -21, -24, 5, -14, 20, 0, 28, k=1.1, end=0.4))
@icon(0xf0483)
def _(p): shield(p); p.line(0, 14, 0, -12, start=0.3, end=0.3); p.line(0, 2, -9, -9, start=0.8); p.line(0, 2, 9, -9, start=0.8)
@icon(0xf0ecc)
def _(p): shield(p); p.line(0, -11, 0, 7, start=1, end=0.1, taper=0.7); p.gem(0, 14, 3.4)
@icon(0xf049d)
def _(p): p.curve(-26, -14, -6, -14, 2, 14, 22, 14, end=0.8); p.curve(-26, 14, -6, 14, 2, -14, 22, -14, end=0.8); chev(p, 1, 0, 20, -14, 8); chev(p, 1, 0, 20, 14, 8)
def skip(p, m):
    for x in (-15, 1): p.line(x * m, -15, (x + 14) * m, 0, end=0.9, k=1.1); p.line(x * m, 15, (x + 14) * m, 0, end=0.9, k=1.1)
    p.line(20 * m, -17, 20 * m, 17, start=0.4, end=0.4)
@icon(0xf04ad)
def _(p): skip(p, 1)
@icon(0xf04ae)
def _(p): skip(p, -1)
def horn(p): p.gem(-20, 0, 6.5, 6)
@icon(0xf057f)
def _(p): horn(p); p.arc(-20, 0, 14, -48, 48)
@icon(0xf0580)
def _(p): horn(p); p.arc(-20, 0, 14, -48, 48); p.arc(-20, 0, 26, -48, 48)
@icon(0xf057e, 0xf04c3)
def _(p):
    horn(p)
    for r in (14, 26, 38): p.arc(-20, 0, r, -46, 46)
@icon(0xf075f)
def _(p): horn(p); p.line(0, -11, 22, 11); p.line(22, -11, 0, 11)
@icon(0xf04c5)
def _(p): p.arc(0, 8, 26, 180, 360, k=1.1); p.line(0, 10, 13, -9, start=0.95, end=0, k=1.2); p.gem(0, 10, 4.6); p.line(-26, 18, 26, 18)
@icon(0xf04db)
def _(p):
    for i in range(4): c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][i]; p.line(-17 * c + 17 * s, -17 * s - 17 * c, 17 * c + 17 * s, 17 * s - 17 * c, start=0.6, end=0.6, k=1.15)
@icon(0xf050e)
def _(p): p.ring(0, 0, 24); p.line(0, -24, 0, 24, start=0.7, end=0.7)
@icon(0xf051f)
def _(p): p.line(-17, -26, 17, -26, start=0.3, end=0.3); p.line(-17, 26, 17, 26, start=0.3, end=0.3); p.line(-14, -25, 14, 25, start=0.6, end=0.6); p.line(14, -25, -14, 25, start=0.6, end=0.6)
@icon(0xf0567)
def _(p): p.line(-28, -14, 8, -14, start=0.4, end=0.5); p.line(-28, 14, 8, 14, start=0.4, end=0.5); p.line(-27, -15, -27, 15, start=0.6, end=0.6); p.line(8, -15, 8, 15, start=0.6, end=0.6); p.line(13, 0, 28, -12, start=0.9, end=0.6); p.line(13, 0, 28, 12, start=0.9, end=0.6); p.line(28, -12, 28, 12, start=0.6, end=0.6)
def drop(p):
    p.mirror(lambda p: p.curve(0, -27, -7, -14, -17, -4, -17, 8, -17, 20, -9, 25, 0, 25, k=1.05, end=0.7, start=0.3))
@icon(0xf058c)
def _(p): drop(p)
@icon(0xf058e)
def _(p): drop(p); p.line(-6, 13, 6, 1); p.gem(-5, 1, 3); p.gem(5, 13, 3)
@icon(0xf0590)
def _(p): cloud(p, 4)
@icon(0xf0591)
def _(p):
    for y, x in ((-15, 2), (0, -3), (15, 2)): p.curve(-26 + x, y, -13 + x, y - 7, -9 + x, y + 7, x, y, 9 + x, y - 7, 13 + x, y + 7, 26 + x, y)
@icon(0xf0593)
def _(p): cloud(p, -8, 0.9); p.line(4, 4, -6, 17, end=0.9, start=0.4); p.line(-6, 17, 6, 14, start=0.9, end=0.9); p.line(6, 14, -3, 29, start=0.9)
@icon(0xf0594)
def _(p): p.arc(-2, 0, 25, 48, 290, k=1.1); p.arc(8, -6, 20, 66, 262, k=0.9); p.gem(17, -15, 5); p.gem(24, 1, 3)
@icon(0xf0595)
def _(p): cloud(p, 9, 0.85); p.arc(13, -12, 9, 190, 380); rays(p, 5, 12, 19, 200, 370, 13, -12)
@icon(0xf0596)
def _(p):
    cloud(p, -9, 0.9)
    for x in (-15, -5, 5, 15): p.line(x + 2, 8, x - 4, 25, start=0.1, end=0.8)
@icon(0xf0597)
def _(p):
    cloud(p, -8, 0.9)
    for x, y in ((-12, 9), (0, 13), (12, 9)): p.line(x + 2, y, x - 3, y + 14, start=0.1, end=0.8)
@icon(0xf0598)
def _(p):
    cloud(p, -8, 0.9)
    for x, y in ((-13, 14), (0, 21), (13, 14)): p.gem(x, y, 4.6)
def dusk(p, up):
    p.arc(0, 12, 14, 180, 360, k=1.1); p.line(-29, 15, 29, 15); p.line(-16, 24, 16, 24); m = -1 if up else 1
    p.line(0, -25 if up else -12, 0, -10 if up else -27, start=0.9, end=0.1); chev(p, 0, m, 0, -21 if up else -15, 6)
@icon(0xf059b)
def _(p): dusk(p, False)
@icon(0xf059c)
def _(p): dusk(p, True)
@icon(0xf059d)
def _(p): p.curve(-28, -7, -8, -7, 8, -5, 12, -10, 17, -18, 8, -27, 2, -20, k=1.1); p.curve(-22, 3, 0, 3, 18, 0, 23, 6, 27, 14, 17, 22, 12, 15); p.curve(-28, 13, -14, 13, -8, 12, -4, 16, -2, 22, -8, 25, -11, 21)
def wifi(p):
    p.gem(0, 20, 5.4)
    for r in (15, 27, 39): p.arc(0, 21, r, 226, 314, k=1.1)
@icon(0xf05a9, 0xf0928)
def _(p): wifi(p)
@icon(0xf092e)
def _(p): wifi(p); p.line(-25, 24, 25, -20)
@icon(0xf05fd)
def _(p): p.curve(4, -25, -26, -27, -26, 27, 4, 25, k=1.1); p.line(-8, 0, 25, 0, start=0.1, end=0.9); p.line(27, 0, 15, -11, start=0.9); p.line(27, 0, 15, 11, start=0.9)
@icon(0xf0607)
def _(p): p.curve(-22, 24, -22, -14, -14, -22, 24, -22, k=1.15); p.gem(16, 16, 4)
@icon(0xf06a9)   # the AI star
def _(p): rot(p, 4, lambda p: p.curve(0, -27, 3, -8, 8, -3, 27, 0, k=1.1)); p.gem(20, -20, 5); p.gem(-20, 20, 4)
@icon(0xf075a)
def _(p): note(p, -7, 18, 38); note(p, 20, 13, 38); p.line(-8, -20, 21, -25, start=0.9, end=0.9, k=1.3)
@icon(0xf0cb8)
def _(p): p.line(-28, -18, 12, -18); p.line(-28, -4, 6, -4); p.line(-28, 10, -4, 10); note(p, 16, 20, 34); p.line(16, -14, 28, -8, start=0.9)
@icon(0xf08ae)   # GPU
def _(p): rot(p, 5, lambda p: p.arc(0, 0, 10, 0, 84, r1=27, start=0.2)); p.gem(0, 0, 4)
@icon(0xf08ea)
def _(p): p.line(2, -8, -20, 27, start=0.5, end=0.9, k=1.2); p.line(-14, -20, 18, 0, start=0.7, end=0.7, k=1.7); p.line(18, 0, 24, -8, start=0.8, end=0.2)
@icon(0xf0e51)
def _(p): p.ring(0, 0, 24); [p.line(23 * math.cos(math.radians(i * 60)), 23 * math.sin(math.radians(i * 60)), 11 * math.cos(math.radians(i * 60 + 125)), 11 * math.sin(math.radians(i * 60 + 125)), start=0.8, k=0.8) for i in range(6)]
@icon(0xf0ee0)   # CPU: Ingwaz
def _(p): rot(p, 4, lambda p: p.line(-27, 4.5, 4.5, -27)); p.gem(0, 0, 6)
@icon(0xf126b)
def _(p): p.line(-10, -26, -10, 14, start=0.6, end=0.6); p.line(22, -26, 22, 14, start=0.6, end=0.6); p.line(-11, -26, 23, -26, start=0.5, end=0.5); p.line(-11, 14, 23, 14, start=0.5, end=0.5); p.line(-22, -14, -22, 26, start=0.4, end=0.6); p.line(-23, 26, 11, 26, start=0.6, end=0.3); p.line(-2, -13, 14, -13); p.line(-2, 1, 14, 1)

# ---- Writing ----
def put(pen, g, k, dx, dy):
    """Shapely to TrueType: y up, outer rings clockwise."""
    for q in getattr(g, "geoms", [g]):
        if q.is_empty: continue
        q = orient(q, 1.0)
        for ring in [q.exterior, *q.interiors]:
            pts = [(round(x * k + dx), round(-y * k + dy)) for x, y in list(ring.coords)[:-1]]
            pen.moveTo(pts[0]); [pen.lineTo(v) for v in pts[1:]]; pen.closePath()
def glyph(g, k, dx, dy): p = TTGlyphPen(None); put(p, g, k, dx, dy); return p.glyph()

def rune_font(path, weight, thick, thin, sharp, taper, upm=UPM):
    from runes import Pen as P
    cap = 700; k = cap / 100
    shapes = {}
    for ch, (w, parts) in letters.items():
        def shape(t, n):
            p = P(t, n, sharp)
            for kind, *v in parts:
                if kind == "l": p.line(*v[:4], start=v[4], end=v[5], taper=taper)
                elif kind == "c": m = len(v) - (len(v) - 2) % 6; e = v[m:] or (0, 0); p.curve(*v[:m], start=e[0], end=e[1], taper=taper)
                elif kind == "g": p.gem(*v)
                elif kind == "r": p.ring(*v, k=0.75)
            return unary_union(p.parts).buffer(0).simplify(0.1) if parts else Polygon()
        shapes[ch] = (w, shape(thick, thin), shape(thick * 1.16, thin * 1.16) if ch.isalpha() else None)
    names, cmap, glyphs, adv = [".notdef"], {}, {".notdef": glyph(Point(0, 0).buffer(1), 1, 300, 300)}, {".notdef": (600, 0)}
    def add(name, code, g, k, w, dx=0, dy=0):
        names.append(name); cmap[code] = name; gl = glyph(g, k, dx, dy); glyphs[name] = gl; adv[name] = (round(w), 0)
    gap = 14 if weight > 500 else 13
    digits = max(shapes[c][0] for c in "0123456789")
    for ch, (w, g, small) in shapes.items():
        o = ord(ch); cell = digits if ch.isdigit() else w
        add(f"u{o:04X}", o, g, k, (cell + gap) * k, (gap / 2 + (cell - w) / 2) * k, cap)
        if small is not None and ch.lower() != ch:
            add(f"u{ord(ch.lower()):04X}", ord(ch.lower()), small, k * 0.8, (w + gap * 1.1) * k * 0.8, gap * 0.55 * k * 0.8, cap * 0.8)
    for c, g in icons.items(): add(f"u{c:X}", c, g, 13.6, 860, 430, 350)
    fb = FontBuilder(upm, isTTF=True); fb.setupGlyphOrder(names); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs)
    m = {n: (a, fb.font["glyf"][n].xMin if fb.font["glyf"][n].numberOfContours else 0) for n, (a, _) in adv.items()}
    fb.setupHorizontalMetrics(m); fb.setupHorizontalHeader(ascent=970, descent=-270)
    style = "Bold" if weight > 500 else "Regular"
    fb.setupNameTable({"familyName": "Isola Rune", "styleName": style, "fullName": f"Isola Rune {style}", "psName": f"IsolaRune-{style}", "uniqueFontIdentifier": f"IsolaRune-{style}", "version": "1.0"})
    fb.setupOS2(sTypoAscender=970, sTypoDescender=-270, sTypoLineGap=0, usWinAscent=970, usWinDescent=270, sxHeight=560, sCapHeight=700, usWeightClass=weight, fsSelection=0x20 if weight > 500 else 0x40)
    fb.font["head"].macStyle = 1 if weight > 500 else 0; fb.setupPost(); fb.save(path)

def text_font(src, path, weight):
    f = TTFont(src); size = 0.86                              # a smaller em: as large as the shell's font
    cm = {}; subs = {}
    for t in ("lnum", "tnum"):                               # lining figures of one width
        for r in f["GSUB"].table.FeatureList.FeatureRecord:
            if r.FeatureTag != t: continue
            for i in r.Feature.LookupListIndex:
                for st in f["GSUB"].table.LookupList.Lookup[i].SubTable:
                    subs.setdefault(t, {}).update(getattr(getattr(st, "ExtSubTable", st), "mapping", {}))
    best = f.getBestCmap()
    for o in range(0x30, 0x3A):
        n = best[o]
        for t in ("lnum", "tnum"): n = subs.get(t, {}).get(n, n)
        cm[o] = n
    order = f.getGlyphOrder()[:]
    f["head"].unitsPerEm = upm = round(f["head"].unitsPerEm * size)
    for c, g in icons.items():
        n = f"u{c:X}"; gl = glyph(g, 13.6 * size, 430 * size, 322); f["glyf"][n] = gl; gl.recalcBounds(f["glyf"]); f["hmtx"][n] = (round(860 * size), gl.xMin); cm[c] = n; order.append(n) if n not in order else None
    f.setGlyphOrder(order)
    from fontTools.ttLib.tables._c_m_a_p import CmapSubtable
    best.update(cm); f["cmap"].tables = []
    for fmt, eid in ((4, 1), (12, 10)):
        t = CmapSubtable.newSubtable(fmt); t.platformID, t.platEncID, t.language = 3, eid, 0; t.cmap = {k: v for k, v in best.items() if fmt == 12 or k < 0x10000}; f["cmap"].tables.append(t)
    asc, desc = round(970 * size), round(-290 * size)
    for a in ("DSIG", "vhea", "vmtx"):
        if a in f: del f[a]
    f["hhea"].ascent, f["hhea"].descent, f["hhea"].lineGap = asc, desc, 0; o = f["OS/2"]; o.sTypoAscender, o.sTypoDescender, o.sTypoLineGap, o.usWinAscent, o.usWinDescent, o.usWeightClass = asc, desc, 0, asc, -desc, weight
    style = "Bold" if weight > 500 else "Regular"
    for r in f["name"].names[:]:
        if r.nameID in (16, 17, 21, 22, 25): f["name"].removeNames(nameID=r.nameID)
    for i, v in ((1, "Isola Rune Text"), (2, style), (3, f"IsolaRuneText-{style}"), (4, f"Isola Rune Text {style}"), (6, f"IsolaRuneText-{style}")): f["name"].setName(v, i, 3, 1, 0x409); f["name"].setName(v, i, 1, 0, 0)
    f["maxp"].numGlyphs = len(order); f.save(path)

if __name__ == "__main__":
    from shapely.geometry import Point, Polygon
    src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
    rune_font(f"{out}/IsolaRune-Regular.ttf", 400, 11.5, 4.4, 1.1, 0.42)
    rune_font(f"{out}/IsolaRune-Bold.ttf", 700, 14.5, 7, 1.0, 0.4)
    text_font(f"{src}/AlegreyaSans-Medium.ttf", f"{out}/IsolaRuneText-Regular.ttf", 400)
    text_font(f"{src}/AlegreyaSans-Bold.ttf", f"{out}/IsolaRuneText-Bold.ttf", 700)
