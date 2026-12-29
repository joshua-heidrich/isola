#!/usr/bin/env python3
"""isola-anime: the evening as a painted background of an old animated film -
gouache on paper, no 3D. A platform in the shallow sea, a cat waits, the last
train comes.

Painted in layers, back to front, like on glass: sky, clouds, islands, the
line across the sea, the train, the platform, the meadow. The camera stand
(the shader at the end) moves the sheets, and lays most of them once more
into the water.

Usage: anime.py <out> [--still] ...
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from live import Studio, rgb as rgb_, vec      # noqa: E402

studio = Studio(__doc__, seconds=24)
studio.start()
W, H = studio.W, studio.H
S = W / 3840                                    # everything below is in pixels of 3840 x 2160
SEA, CX, U = 1296, 0.665 * 3840, 3.81           # horizon, middle of the sun, one unit of the logo
rng = np.random.default_rng(4)
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
y, x = (y + 0.5) / S, (x + 0.5) / S


# ==== Brushes ====

def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def ramp(t, stops):
    pos, col = [p for p, _ in stops], np.stack([rgb(c) for _, c in stops])
    return np.stack([np.interp(t, pos, col[:, k]) for k in range(3)], -1).astype(np.float32)


def soft(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


table = rng.random((512, 512)).astype(np.float32)


def noise(u, v, octaves=4, gain=0.5):
    """Smooth noise at any place, 0..1"""
    out, amp, total = 0, 1.0, 0.0
    for o in range(octaves):
        i, j = np.floor(u), np.floor(v)
        s, t = u - i, v - j
        s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
        i, j = i.astype(np.int64) + 37 * o, j.astype(np.int64) + 91 * o
        a = table[j & 511, i & 511] * (1 - s) + table[j & 511, (i + 1) & 511] * s
        b = table[(j + 1) & 511, i & 511] * (1 - s) + table[(j + 1) & 511, (i + 1) & 511] * s
        out = out + amp * (a * (1 - t) + b * t)
        total += amp
        amp *= gain
        u, v = u * 2.03, v * 2.03
    return (out / total).astype(np.float32)


def over(img, color, alpha):
    a = np.clip(alpha, 0, 1)[..., None]
    return img * (1 - a) + color * a


class Glass:
    """A layer drawn with shapes: color and cover, edges smoothed 3 x 3"""
    SS = 3

    def __init__(self, box):
        self.box = box                          # x0, y0, x1, y1
        self.k = S * self.SS
        w, h = round((box[2] - box[0]) * S) * self.SS, round((box[3] - box[1]) * S) * self.SS
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def at(self, pts):
        return [((a - self.box[0]) * self.k, (b - self.box[1]) * self.k) for a, b in pts]

    def poly(self, pts, color):
        self.d.polygon(self.at(pts), fill=color)

    def rect(self, a, b, c, d, color, r=0):
        p, q = self.at([(a, b), (c, d)])
        if r:
            self.d.rounded_rectangle([p, q], r * self.k, fill=color)
        else:
            self.d.rectangle([p, (q[0] - 1, q[1] - 1)], fill=color)

    def oval(self, cx, cy, rx, ry, color):
        self.d.ellipse(self.at([(cx - rx, cy - ry), (cx + rx, cy + ry)]), fill=color)

    def line(self, pts, width, color):
        self.d.line(self.at(pts), fill=color, width=max(1, round(width * self.k)), joint="curve")

    def done(self):
        """(color, cover) in the size of the picture"""
        w, h = self.im.width // self.SS, self.im.height // self.SS
        a = np.asarray(self.im, np.float32) / 255
        a[..., :3] *= a[..., 3:]
        a = a.reshape(h, self.SS, w, self.SS, 4).mean((1, 3))
        full = np.zeros((H, W, 4), np.float32)
        x0, y0 = round(self.box[0] * S), round(self.box[1] * S)
        sx, sy = max(-x0, 0), max(-y0, 0)
        part = a[sy:H - y0, sx:W - x0]
        full[max(y0, 0):max(y0, 0) + part.shape[0], max(x0, 0):max(x0, 0) + part.shape[1]] = part
        return full


def lay(img, glass):
    return img * (1 - glass[..., 3:]) + glass[..., :3]


# ==== Sky ====

wash = noise(x / 700, y / 210, 5, 0.6) - 0.5     # uneven, as a broad wet brush leaves it
fall = y / SEA + wash * 0.10
sky = ramp(fall, [(0.0, "#2f6ea6"), (0.20, "#4b8fbd"), (0.40, "#80b7c8"), (0.58, "#b9d3c4"), (0.73, "#ecdcae"), (0.87, "#fbc988"), (1.0, "#f9ae76")])
near = np.hypot((x - CX) * 0.70, y - SEA)
sky = over(sky, rgb("#ffe0a0"), 0.75 * np.exp(-(near / 620) ** 2))
# The first stars, where the blue is deepest
for _ in range(26):
    a, b = rng.random() * 3840, rng.random() ** 1.6 * 420
    sky = over(sky, rgb("#fffbe8"), 0.85 * (1 - b / 520) * soft(np.hypot(x - a, y - b), 3.4 + rng.random() * 1.6, 1.6))

# High cloud, in long strokes of a flat brush
bend = y + 0.00006 * (x - 2200) ** 2 + 60 * (noise(x / 800, y / 500, 2) - 0.5)
for seed, y0, y1, thick, tone, shade, cover in ((3.3, 60, 620, 0.585, "#e6f0ea", "#a9cbd8", 0.60), (7.9, 420, 980, 0.585, "#fff3d6", "#dcd6c4", 0.75),
                                                (12.4, 820, 1210, 0.57, "#fff0c0", "#f2b88c", 0.85)):
    n = noise(x / 620 + seed * 9, bend / 44 + seed, 6, 0.56) * 0.72 + 0.28 * noise(x / 1500 + seed, bend / 150, 3)
    where = soft(bend, y0, y0 + 120) * soft(bend, y1, y1 - 120)
    m = soft(n, thick, thick + 0.055) * where
    top = soft(n - noise(x / 620 + seed * 9, (bend + 9) / 44 + seed, 6, 0.56) * 0.72 - 0.28 * noise(x / 1500 + seed, (bend + 9) / 150, 3), -0.03, 0.05)
    sky = over(sky, rgb(shade) * (1 - top[..., None]) + rgb(tone) * top[..., None], m * cover)

# Moon
mx, my, mr = CX, SEA - 178 * U, 30 * U
d = np.hypot(x - mx, y - my)
lit = ((y - my) * 0.93 + (x - mx) * 0.2) / mr
seas = noise((x - mx) / 46 + 3, (y - my) / 40 + 8, 4)
face = ramp(lit * 0.5 + 0.5 + wash * 0.2, [(0.0, "#a9cdd6"), (0.40, "#e4e9d8"), (0.75, "#fff8e2"), (1.0, "#fffdf2")])
face = over(face, rgb("#a8c6cc"), 0.55 * soft(seas, 0.50, 0.60) * soft(d, mr, mr * 0.7))
sky = over(sky, face, 0.95 * soft(d, mr + 1.2, mr - 1.2))
plain = sky.copy()                              # without the sun: what the water shows beside its bands

# Sun
r = 108 * U
d = np.hypot(x - CX, y - SEA)
disc = ramp((SEA - y) / r + wash * 0.12, [(0.0, "#ee6a45"), (0.22, "#f58a4c"), (0.52, "#fcb65e"), (0.80, "#ffdc88"), (1.0, "#fff2bf")])
sky = over(sky, disc, soft(d, r + 0.9, r - 0.9))
sky = over(sky, rgb("#ffe7ae"), 0.55 * np.exp(-np.maximum(d - r, 0) / 46) * (d > r))


# ==== Clouds: heaps lit as one, with curls upon curls along their edge ====

warp = (noise(x / 38, y / 38, 3) - 0.5) * 17, (noise(x / 38 + 50, y / 38 + 20, 3) - 0.5) * 17
grain = noise(x / 70 + y / 160, y / 30 - x / 240, 5, 0.62) - 0.5       # slanting strokes


def heaps(width, tall, count, seed, lean=0.0, crown=0.0):
    g = np.random.default_rng(seed)
    out = []
    for _ in range(count):
        a = g.uniform(-0.5, 0.5)
        top = tall * (1 - abs(2 * a) ** 1.5) * (0.70 + 0.30 * math.sin(a * 11 + seed))
        b = top * g.random() ** 0.72
        r = tall * g.uniform(0.085, 0.14) * (1.3 - 0.5 * b / tall) * (1 + crown * (b / tall) ** 3)
        curls = []
        for w in np.arange(-0.6, math.pi + 0.6, 0.36):
            w += g.uniform(-0.14, 0.14)
            c = r * g.uniform(0.24, 0.46)
            u, v = math.cos(w) * r * 0.84, math.sin(w) * r * 0.84
            curls.append((u, v, c))
            for z in np.arange(w - 1.5, w + 1.5, 0.55):
                z += g.uniform(-0.2, 0.2)
                e = c * g.uniform(0.24, 0.46)
                curls.append((u + math.cos(z) * c * 0.88, v + math.sin(z) * c * 0.88, e))
        out.append((a * width + lean * b, b, r, curls))
    out.sort(key=lambda h: -h[1] + g.uniform(-0.2, 0.2) * tall)
    return out


def cloud(img, cx, base, parts, tones, foot, haze):
    cover, shade = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    side = 1 if CX > cx else -1
    tall = max(b + r for _, b, r, _ in parts)
    px = 1.2 / S
    for a, b, r, curls in parts:
        far = r * 1.75
        sl = np.s_[max(int((base - b - far) * S), 0):int(base * S) + 1, max(int((cx + a - far) * S), 0):max(int((cx + a + far) * S), 0)]
        if x[sl].size == 0:
            continue
        dx, dy = x[sl] - cx - a + warp[0][sl], y[sl] - base + b + warp[1][sl]
        d = np.hypot(dx, dy)
        inside = np.maximum(soft(d, r + px, r - px), soft(np.abs(dx), r * 0.9, r * 0.8) * (dy > 0))
        curl = np.zeros_like(inside)
        for u, v, c in curls:
            e = np.hypot(dx - u, dy + v)
            hit = soft(e, c + px, c - px)
            inside = np.maximum(inside, hit)
            curl = curl * (1 - hit) + hit * ((dx - u) * side * 0.62 - (dy + v) * 0.78) / c
        lit = (dx * side * 0.58 - dy * 0.70) / r * 0.58 + 0.15 * curl + 0.46 * (b / tall - 0.36) + 0.20 * (a * side) / (tall * 0.6)
        lit = lit * (1 - soft(dy, r * 0.25, r * 0.8)) + (-0.32 + 0.10 * curl) * soft(dy, r * 0.25, r * 0.8)
        shade[sl] = shade[sl] * (1 - inside) + lit * inside
        cover[sl] = np.maximum(cover[sl], inside)
    v = shade + grain * 0.42
    dark, low, mid, high, rim = (rgb(c) for c in tones)
    up = np.clip((base - y) / tall, 0, 1)[..., None]
    color = np.broadcast_to(dark, (H, W, 3)) * up + low * (1 - up)              # shadows catch light from below
    color = over(color, low, soft(v, -0.36, -0.12))
    color = over(color, mid, soft(v, -0.10, 0.08))
    color = over(color, high, soft(v, 0.16, 0.34))
    color = over(color, rim, soft(v, 0.42, 0.56))
    color = color * (1 + grain[..., None] * 0.07)
    color = over(color, rgb(foot), haze * soft(base - y, tall * 0.42, 0) ** 1.3)
    return over(img, color, cover * soft(base - y, 0, 34))


def sheet(paint):
    """What `paint` puts on a picture, as a layer of its own: (color, cover)"""
    black, white = paint(np.zeros((H, W, 3), np.float32)), paint(np.ones((H, W, 3), np.float32))
    cover = np.clip(1 - (white - black).mean(-1, keepdims=True), 0, 1)
    return np.concatenate([black, cover], -1)


CLOUDS = [sheet(lambda img, a=a: cloud(img, *a)) for a in (
    (1500, SEA, heaps(1500, 250, 62, 6), ("#a9b6b8", "#cdbfb0", "#eccfae", "#fbe3ba", "#fff5da"), "#fdd49c", 0.90),
    (3560, SEA, heaps(1150, 430, 60, 12), ("#8fa9b8", "#b9b9b6", "#e6cbae", "#fbe2b8", "#fff6dd"), "#fcc894", 0.88),
    (640, SEA, heaps(1750, 1120, 120, 25, lean=0.10, crown=0.5), ("#6f95b4", "#9db3c1", "#d9cdbd", "#f9e4c2", "#fffaea"), "#f9cb9a", 0.85))]

# ==== Islands: the same heaps, small and green, are woods ====

def woods(img, crest, seed, size, tones, haze, foot):
    """Tree crowns along and below a crest line, far ones first"""
    g = np.random.default_rng(seed)
    a0, a1 = crest[0][0], crest[-1][0]
    top = lambda a: np.interp(a, *zip(*crest))
    trees = []
    for _ in range(int((a1 - a0) * 8 / size)):
        a = g.uniform(a0, a1)
        trees.append((a, top(a) * g.random() ** 0.6))
    trees.sort(key=lambda t: -t[1])
    cover, shade = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    px = 1.2 / S
    for a, b in trees:
        r = size * g.uniform(0.6, 1.15) * (0.75 + 0.5 * (1 - b / max(p[1] for p in crest))) * min(1, 0.25 + top(a) / (2.2 * size))
        for k in range(5):
            u, v = g.normal(0, 0.5) * r, abs(g.normal(0, 0.42)) * r
            c = r * g.uniform(0.35, 0.62)
            sl = np.s_[max(int((SEA - b - v - 2 * c) * S), 0):int(SEA * S) + 1, max(int((a + u - 2 * c) * S), 0):max(int((a + u + 2 * c) * S), 0)]
            if x[sl].size == 0:
                continue
            dx, dy = x[sl] - a - u + warp[0][sl] * 0.45, y[sl] - SEA + b + v + warp[1][sl] * 0.45
            hit = np.maximum(soft(np.hypot(dx, dy), c + px, c - px), soft(np.abs(dx), c * 0.9, c * 0.7) * (dy > 0))
            side = 1 if CX > a else -1
            lit = np.maximum((dx * side * 0.6 - dy * 0.8) / c, -0.9) * 0.55 + 0.35 * (b + v) / (top(a) + 1) - 0.16 + g.normal(0, 0.07)
            shade[sl] = shade[sl] * (1 - hit) + lit * hit
            cover[sl] = np.maximum(cover[sl], hit)
    v = shade + grain * 0.5
    color = np.broadcast_to(rgb(tones[0]), (H, W, 3))
    for level, tone in zip((-0.22, 0.10, 0.36), tones[1:]):
        color = over(color, rgb(tone), soft(v, level, level + 0.12))
    color = over(color, rgb(foot), haze + (0.75 - haze) * soft(SEA - y, 70, 0))
    return over(img, color, cover)


def both(img):
    img = woods(img, ((1130, 0), (1290, 40), (1430, 96), (1540, 122), (1640, 92), (1790, 40), (1980, 0)), 3, 26,
                ("#6f9a9a", "#86ab9c", "#a5bf9c", "#c9cf9e"), 0.42, "#f3cf9c")
    return woods(img, ((3010, 0), (3130, 70), (3260, 190), (3370, 262), (3470, 236), (3600, 150), (3740, 128), (3900, 96)), 5, 44,
                 ("#2f6a68", "#4a8468", "#7ba568", "#c2c673"), 0.16, "#f0c690")


ISLANDS = sheet(both)


# ==== The line across the sea, with the train ====

RAIL = SEA + 46                                 # its waterline
INK, RED = "#54463f", "#c4523c"
g = Glass((0, SEA - 330, 3840, RAIL))
for px_ in range(-120, 3960, 26):               # sleepers' supports
    g.rect(px_, RAIL - 17, px_ + 6, RAIL, "#6b574a")
g.rect(0, RAIL - 24, 3840, RAIL - 15, INK)
g.rect(0, RAIL - 26, 3840, RAIL - 23.5, "#f3d9a4")
poles = range(150, 3900, 415)
for px_ in poles:
    g.rect(px_ - 4, RAIL - 250, px_ + 4, RAIL, INK)
    g.rect(px_ + 2, RAIL - 250, px_ + 4, RAIL, "#d9b07c")
    g.rect(px_ - 40, RAIL - 236, px_ + 40, RAIL - 230, INK)
    g.rect(px_ - 28, RAIL - 212, px_ + 28, RAIL - 207, INK)
    for a in (-36, -14, 14, 36):
        g.rect(px_ + a - 2.5, RAIL - 244, px_ + a + 2.5, RAIL - 235, "#8fa59a")
for (h, sag, a) in ((244, 30, -36), (244, 34, 36), (212, 26, 0)):
    for px_ in range(150 - 415, 3900, 415):
        g.line([(px_ + a + 415 * q, RAIL - h + sag * 4 * q * (1 - q)) for q in np.linspace(0, 1, 24)], 2.0, INK)

line = g.done()


def car(x0, w, front):
    """A railcar from the side; the sun is on its right"""
    top, low = RAIL - 128, RAIL - 34
    g.rect(x0 + 30, low - 2, x0 + 110, RAIL - 26, "#3f3a3a", 5)
    g.rect(x0 + w - 110, low - 2, x0 + w - 30, RAIL - 26, "#3f3a3a", 5)
    for a in (48, 92, w - 92, w - 48):
        g.oval(x0 + a, RAIL - 31, 8, 8, "#2c2a2c")
    g.rect(x0, top, x0 + w, low, "#cfc3a4", 13)
    g.rect(x0, top + 26, x0 + w, low, "#efe2bf", 8)
    g.rect(x0, low - 34, x0 + w, low - 6, RED, 5)
    g.rect(x0, low - 34, x0 + w, low - 31, "#e98a5c")
    g.rect(x0 + 16, top - 9, x0 + w - 16, top + 2, "#6d706c", 4)
    g.rect(x0 + 8, top, x0 + w - 8, top + 4, "#fff0c8", 2)
    n = int((w - 60) / 52)
    gap = (w - 60) / n
    for i in range(n):
        a = x0 + 30 + gap * (i + 0.5)
        if i in (1, n - 2):                     # doors
            g.rect(a - 17, top + 20, a + 17, low - 4, "#d9c69c", 3)
            g.rect(a - 13, top + 25, a + 13, low - 40, "#fff2bb", 3)
        else:
            g.rect(a - 20, top + 24, a + 20, low - 42, "#fff2bb", 5)
            g.rect(a - 20, top + 24, a + 20, top + 30, "#f4c574", 3)
            if rng.random() < 0.5:              # passengers
                b = a + rng.uniform(-9, 9)
                g.oval(b, low - 53, 5, 6, "#7d6a5c")
                g.rect(b - 8, low - 48, b + 8, low - 42, "#7d6a5c", 3)
    if front:
        g.rect(x0 + w - 13, top + 14, x0 + w, low - 6, "#fff4d2", 5)
        g.oval(x0 + w - 6, low - 20, 7, 7, "#fffbe0")


T0 = 1170
g = Glass((0, SEA - 330, 3840, RAIL))
for i in range(3):
    car(T0 + i * 306, 298, i == 2)
    if i:
        g.rect(T0 + i * 306 - 9, RAIL - 104, T0 + i * 306 + 1, RAIL - 42, "#45403e")
train = g.done()

# ==== The platform in front ====

DECK, FOOT = 1730, 1846                         # its floor, its waterline
g = Glass((-60, 700, 1500, FOOT))
END = 1290
for px_ in (60, 330, 600, 870, 1140):           # legs in the water
    g.rect(px_, DECK + 40, px_ + 40, FOOT, "#5a4538")
    g.rect(px_ + 31, DECK + 40, px_ + 40, FOOT, "#a98258")
    g.rect(px_ - 6, FOOT - 16, px_ + 46, FOOT, "#46382f", 4)
g.poly([(-60, DECK - 26), (END - 34, DECK - 26), (END, DECK + 8), (-60, DECK + 8)], "#b0956c")
for i, px_ in enumerate(range(-60, END, 86)):   # slabs
    if i % 2:
        g.poly([(px_, DECK - 26), (min(px_ + 86, END - 34), DECK - 26), (min(px_ + 92, END), DECK + 8), (px_ + 4, DECK + 8)], "#a3875f")
g.poly([(-60, DECK - 8), (END - 16, DECK - 8), (END - 10, DECK - 2), (-60, DECK - 2)], "#ecd08a")
g.rect(-60, DECK + 8, END, DECK + 52, "#7a6248")
g.rect(-60, DECK + 8, END, DECK + 13, "#e9c98e")
g.rect(END - 7, DECK + 8, END, DECK + 52, "#f2d49a")
for px_ in range(-20, END - 20, 173):
    g.rect(px_, DECK + 16, px_ + 3, DECK + 52, "#5d4937")
F = DECK - 16                                   # where things stand

# Shelter: two posts, a light roof, a bench under it
for px_ in (150, 700):
    g.rect(px_, F - 440, px_ + 20, F, "#5f4736")
    g.rect(px_ + 15, F - 440, px_ + 20, F, "#e2b67a")
    g.poly([(px_ + 10, F - 380), (px_ + 90, F - 446), (px_ + 90, F - 434), (px_ + 10, F - 362)], "#5f4736")
g.poly([(20, F - 470), (880, F - 500), (906, F - 474), (900, F - 456), (40, F - 436), (20, F - 446)], "#4f5f52")
g.poly([(20, F - 470), (880, F - 500), (906, F - 474), (24, F - 458)], "#7d9678")
g.poly([(880, F - 500), (906, F - 474), (900, F - 456), (878, F - 484)], "#dfe0a8")
g.line([(20, F - 471), (880, F - 501)], 4, "#e9e6b4")
for i in range(1, 9):
    a = 20 + 860 * i / 9
    g.line([(a, F - 470 - 30 * i / 9), (a + 10, F - 459 - 16 * i / 9)], 2.5, "#5f7a62")
# Sign with the logo, hanging from the roof
g.rect(296, F - 446, 300, F - 400, "#4a3a30")
g.rect(556, F - 452, 560, F - 400, "#4a3a30")
g.rect(270, F - 402, 586, F - 318, "#fbf3da", 9)
g.rect(270, F - 402, 586, F - 396, "#e6d5ac", 3)
g.rect(270, F - 336, 586, F - 324, RED)
k = 0.17
for a, b, r_ in ((330, F - 382, 34 * k),):
    g.oval(a, b, r_, r_, "#5f4736")
g.d.pieslice(g.at([(330 - 108 * k, F - 372), (330 + 108 * k, F - 372 + 216 * k)]), 180, 360, fill="#5f4736")
for a, w in ((0, 256), (7, 180)):
    g.rect(330 - w * k / 2, F - 351 + a, 330 + w * k / 2, F - 347.5 + a, "#5f4736", 1.7)
for i, (a, w) in enumerate(((392, 58), (456, 34), (496, 64))):
    g.rect(a, F - 378, a + w, F - 371, "#5f5148", 3)
    g.rect(a, F - 362, a + w * 0.8, F - 357, "#a89c88", 2)
# Bench
for a in (260, 590):
    g.poly([(a, F - 66), (a + 14, F - 66), (a + 20, F), (a + 6, F)], "#4d3a2e")
    g.rect(a - 2, F - 140, a + 9, F - 60, "#4d3a2e")
for i, b in enumerate((F - 140, F - 114)):
    g.rect(236, b, 632, b + 17, "#97744c", 4)
    g.rect(236, b, 632, b + 4, "#e4c386", 2)
g.rect(228, F - 76, 642, F - 60, "#a37f52", 4)
g.rect(228, F - 76, 642, F - 71, "#f0d298", 2)
# The cat, looking out for the train
cx_, cy = 540, F - 76
FUR, EDGE = "#2b2830", "#d9a878"
for off, color in ((3.2, EDGE), (0, FUR)):
    g.oval(cx_ - 4 + off, cy - 27, 29, 29, color)
    g.oval(cx_ + 8 + off, cy - 46, 21, 28, color)
    g.oval(cx_ + 16 + off, cy - 80, 21, 18, color)
    g.poly([(cx_ + off, cy - 88), (cx_ + 3 + off, cy - 110), (cx_ + 15 + off, cy - 95)], color)
    g.poly([(cx_ + 19 + off, cy - 95), (cx_ + 31 + off, cy - 110), (cx_ + 34 + off, cy - 88)], color)
    g.rect(cx_ + 10 + off, cy - 40, cx_ + 22 + off, cy, color, 5)
g.line([(cx_ - 26, cy - 12), (cx_ - 46, cy - 8), (cx_ - 58, cy + 12), (cx_ - 56, cy + 36), (cx_ - 44, cy + 48)], 9, FUR)
g.oval(cx_ - 43, cy + 48, 5, 5, FUR)
# A forgotten umbrella
g.line([(612, F - 4), (640, F - 118)], 5, "#a83e36")
g.poly([(606, F), (626, F - 88), (642, F - 84), (616, F)], "#cf5a44")
g.line([(640, F - 118), (646, F - 128), (656, F - 126)], 4, "#4d3a2e")
# Lamp at the end
LX = 1130
g.rect(LX - 6, F - 560, LX + 6, F, "#56604e")
g.rect(LX + 2, F - 560, LX + 6, F, "#e2b67a")
g.rect(LX - 14, F - 22, LX + 14, F, "#4a3a30", 4)
g.line([(LX, F - 556), (LX + 14, F - 588), (LX + 46, F - 600), (LX + 76, F - 588)], 9, "#56604e")
g.poly([(LX + 50, F - 566), (LX + 102, F - 566), (LX + 88, F - 592), (LX + 64, F - 592)], "#56604e")
g.oval(LX + 76, F - 562, 20, 11, "#fff3c4")
LAMP = LX + 76, F - 560
g.rect(LX - 46, F - 372, LX + 46, F - 300, RED, 8)                               # stop sign
g.rect(LX - 38, F - 364, LX + 38, F - 308, "#fbf3da", 5)
g.rect(LX - 26, F - 352, LX + 26, F - 345, "#5f5148", 3)
g.rect(LX - 26, F - 336, LX + 12, F - 330, "#a89c88", 2)
g.rect(LX - 26, F - 322, LX + 20, F - 316, "#a89c88", 2)
# Railing on the far side
for px_ in range(772, 1100, 80):
    g.rect(px_, F - 118, px_ + 7, F - 8, "#6e5641")
g.rect(764, F - 122, 1104, F - 113, "#8d6c48", 4)
g.rect(764, F - 122, 1104, F - 119, "#e9ca90", 1)
g.rect(764, F - 72, 1104, F - 66, "#6e5641", 3)
platform = g.done()


# ==== The meadow in front, painted in tufts from back to front ====

def shore(a):
    """Upper edge of the hill"""
    t = np.clip((a - 1980) / 1860, 0, 1)
    return 2230 - 560 * t ** 1.25 - 26 * np.sin(a / 170) * t


GREENS = ("#2f5a3c", "#3f7343", "#558a45", "#74a24a", "#9dbb55", "#c9d06c")
g = Glass((1900, 1200, 3840, 2160))
edge = np.arange(1900, 3850, 10)
g.poly([(a, shore(a) + 14) for a in edge] + [(3860, 2200), (1900, 2200)], GREENS[1])
blades = []
for _ in range(int(7600)):
    a = rng.uniform(1960, 3880)
    b = shore(a) + rng.random() ** 0.8 * (2230 - shore(a))
    blades.append((b, a))
flowers = []
for b, a in sorted(blades):
    near_ = (b - shore(a)) / 420                # 0 at the edge, 1 before the eye
    h = 46 + 74 * near_ + rng.uniform(-12, 20)
    lean, w = (rng.uniform(-0.5, 0.15) + 0.20 * math.sin(a / 210)) * h, 5 + 6 * near_
    patch = noise(np.float32([a / 260]), np.float32([b / 120]), 3)[0]
    tone = 3.1 - 2.4 * near_ + 5.0 * (patch - 0.5) + rng.normal(0, 0.7) + (1.3 if near_ < 0.05 else 0)
    curve = [(a + lean * q ** 1.7, b + 16 - h * q) for q in (0, 0.25, 0.5, 0.75, 1)]
    g.poly([(p - w / 2 * (1 - i / 4.2), q) for i, (p, q) in enumerate(curve)] + [(p + w / 2 * (1 - i / 4.2), q) for i, (p, q) in reversed(list(enumerate(curve)))],
           GREENS[int(np.clip(tone, 0, 5))])
    if rng.random() < 0.055 and near_ < 0.8 and patch > 0.42:
        size = 6 + 9 * near_
        color, eye = (("#fffaf0", "#f2c04e"), ("#fbe38a", "#dd9a3a"), ("#f3a6a0", "#fbe38a"), ("#e8ddf2", "#f2c04e"))[int(rng.integers(4))]
        fx, fy = curve[-1]
        for k in range(6):
            q = k * math.pi / 3 + a
            g.oval(fx + math.cos(q) * size * 0.8, fy + math.sin(q) * size * 0.52, size * 0.52, size * 0.38, color)
        g.oval(fx, fy, size * 0.38, size * 0.28, eye)
for a, h in ((3764, 330), (3660, 270), (3548, 200), (3822, 190), (3452, 150), (3330, 96), (3196, 60)):      # tall cosmos
    b = shore(a) + 330
    lean = -0.15 * h
    stem = [(a + lean * q ** 1.6, b - (h + 180) * q) for q in np.linspace(0, 1, 16)]
    g.line(stem, 6, "#4a7a42")
    for q in (0.45, 0.62):
        p0, p1 = stem[int(q * 15)]
        g.line([(p0, p1), (p0 + 30, p1 - 34), (p0 + 38, p1 - 58)], 3.5, "#5d8f48")
    fx, fy = stem[-1]
    size = 25 + h * 0.045
    pink = (("#f7b0b4", "#fcd0c8", "#e98f9e"), ("#fff4ea", "#fffdf6", "#ecd9d0"))[a % 3 == 0]
    for k in range(8):
        w = k * math.pi / 4 + 0.2
        qx, qy = math.cos(w), math.sin(w) * 0.66
        g.poly([(fx + qx * size * c - qy * size * e * 1.5, fy + qy * size * c + qx * size * e * 0.75) for c, e in
                ((0.1, 0), (0.55, 0.24), (0.95, 0.21), (1.05, 0.07), (0.98, 0), (1.05, -0.07), (0.95, -0.21), (0.55, -0.24))], pink[(0, 1, 1, 0, 0, 2, 2, 0)[k]])
    g.oval(fx, fy, size * 0.22, size * 0.16, "#f2bb48")
meadow = g.done()

# ==== The camera stand ====

grain = (noise(x / 210 + y / 500, y / 46, 4, 0.6) - 0.5) * 0.075 + (noise(x / 4, y / 4, 2) - 0.5) * 0.040      # paint dries unevenly, on paper with a tooth
petals = [(rng.uniform(1700, 3700), rng.uniform(1000, 1900), rng.uniform(6, 12), rng.uniform(0, math.pi)) for _ in range(26)]
GULLS = ((2330, 760, 30), (2430, 720, 24), (2250, 690, 20), (2520, 800, 17), (1960, 560, 15))
sheets = {"plain": plain, "sky": sky, "far": CLOUDS[0], "right": CLOUDS[1], "tower": CLOUDS[2], "islands": ISLANDS, "line": line, "train": train,
          "platform": platform, "meadow": meadow, "grain": grain}
textures = {name: studio.texture(a.astype(np.float16)) for name, a in sheets.items()}
textures["dots"] = studio.texture(table)
textures["dots"].repeat_x = textures["dots"].repeat_y = True
paint_ = studio.program(f"""
in vec2 at; out vec4 o; uniform vec2 nudge;
uniform sampler2D {", ".join(textures)};
uniform vec4 petals[{len(petals)}];
const float SEA = {SEA}., CX = {CX}, U = {U}, RAIL = {RAIL}., FOOT = {FOOT}., DECK = {DECK}., HIGH = 2160.;
const vec3 GULLS[5] = vec3[]({", ".join(vec(g_) for g_ in GULLS)});
#define INK(r, g, b) (vec3(r, g, b) / 255.)
""" + """
// The brush noise of the painting, from the same table; it boils: every
// octave goes round in a small circle, and all of them come back
float brush(vec2 p, int octaves, float boil, float runs) {
    float sum = 0., amp = 1., total = 0.;
    for (int k = 0; k < octaves; k++) {
        float a = 2. * PI * runs * T + 2.1 * k; vec2 q = p + boil * (vec2(cos(a), sin(a)) - vec2(cos(2.1 * k), sin(2.1 * k)));
        vec2 i = floor(q), f = q - i; f = f * f * (3. - 2. * f); ivec2 c = ivec2(i) + ivec2(37, 91) * k;
        #define D(x, y) texelFetch(dots, (c + ivec2(x, y)) & 511, 0).r
        sum += amp * mix(mix(D(0,0), D(1,0), f.x), mix(D(0,1), D(1,1), f.x), f.y);
        total += amp; amp *= .5; p *= 2.03;
    }
    return sum / total;
}
vec4 sheet(sampler2D s, vec2 p) { return texture(s, p / vec2(3840., HIGH)); }
vec3 lay(vec3 c, vec4 s) { return c * (1. - s.a) + s.rgb; }
// Clouds swell and lean, slowly; the towers more at the top
vec2 drift(vec2 p, float far, float phase) {
    float h = sat((SEA - p.y) / 1100.);
    return p - far * vec2(9. * (turn(1., phase) - sin(phase)) * (.4 + h) + 2.5 * h * (sin(p.y / 90. + 2. * PI * T) - sin(p.y / 90.)), 0.)
             - far * vec2(0., 3. * h * (sin(p.x / 170. + 2. * PI * T) - sin(p.x / 170.)));
}
vec3 above(sampler2D back, vec2 p) {
    vec3 c = sheet(back, p).rgb;
    c = lay(c, sheet(far, drift(p, .6, .5))); c = lay(c, sheet(right, drift(p, .9, 1.4))); c = lay(c, sheet(tower, drift(p, 1.3, 0.)));
    return lay(c, sheet(islands, p));
}
// The train goes out on the right and comes in again on the left, once a loop
vec4 cars(vec2 p) {
    const float WAY = 5200.; float x = p.x - WAY * T; if (x < 1170. - 40.) x += WAY;
    if (x < 1100. || x > 2140.) return vec4(0.);
    float shake = 1.1 * max(0., turn(46., 0.)) * step(.7, turn(9., 0.));
    return sheet(train, vec2(x, p.y + shake));
}
vec4 rails(vec2 p) { vec4 a = sheet(line, p), b = cars(p); return vec4(lay(a.rgb, b), 1. - (1. - a.a) * (1. - b.a)); }
// The cat's tail: from the edge of the bench down it swings, the tip most
vec4 station(vec2 p) {
    vec2 q = p - vec2(500., 1638.); float down = sat((q.y + 14.) / 60.);
    float in_ = soft(abs(q.x + 8.), 62., 34.) * soft(q.y, -16., 6.) * soft(q.y, 78., 56.);
    float swing = 13. * down * down * (turn(6., 0.) * soft(turn(1., .9), .1, .7) + .35 * turn(3., 0.));
    return sheet(platform, p + vec2(swing * in_, 0.));
}
// Grass: gusts run over the hill from left to right
vec4 grass(vec2 p) {
    float edge = 2230. - 560. * pow(sat((p.x - 1980.) / 1860.), 1.25), up = soft(p.y, edge + 420., edge - 60.);
    float gust = .5 + .5 * sin(p.x / 300. - p.y / 500. - 2. * PI * 5. * T), still = .5 + .5 * sin(p.x / 300. - p.y / 500.);
    float flutter = sin(p.x / 47. + p.y / 31. + 2. * PI * 19. * T) - sin(p.x / 47. + p.y / 31.);
    return sheet(meadow, p - vec2((gust - still) * (5. + 17. * up) + flutter * 1.6 * (.4 + gust) * up, (gust - still) * 3. * up));
}
vec3 body(float depth) {
    vec3 c = """ + vec(rgb_("#f3c793")) + "; " + " ".join(f"c = mix(c, {vec(rgb_(q))}, sat((depth - {a}) / {b - a:.3f}));" for a, b, q in ((0.0, 0.10, "#b9c4a4"), (0.10, 0.28, "#6fa9a6"), (0.28, 0.60, "#3d8292"), (0.60, 1.0, "#235f7a"))) + """
    return c;
}
void main() {
    vec2 p = (at + nudge) * vec2(3840., HIGH); vec3 c;
    float depth = sat((p.y - SEA) / (HIGH - SEA)), far_ = 1. / (depth + .035);
    vec2 uv = vec2((p.x - CX) * far_ / 900., far_ * 5.2);
    float lng = brush(uv * vec2(1., 2.2), 3, .55, 4.), fine = brush(uv * vec2(3.1, 6.5) + vec2(40., 0.), 3, .60, 5.);
    float sway = (lng - .5) + (fine - .5) * .8, bob = brush(uv * vec2(1.4, 3.4) + vec2(9., 5.), 3, .50, 3.) - .5;
    #define MIRROR(line_, k) vec2(p.x + sway * (26. + 150. * depth) * k, min(2. * line_ - p.y + bob * (20. + 190. * depth) * k, line_ - 1.))
    if (p.y < SEA) c = above(sky, p);
    else {
        vec3 deep = body(depth);
        c = (above(plain, MIRROR(SEA, 1.)) * .5 + deep * .5) * (1. - .14 * depth);
        c = over(c, deep * .86, .38 * soft(lng, .52, .44) * soft(depth, .02, .2));
        // The sun in it: the three bands of the logo
        vec2 d = vec2(p.x - CX, p.y - SEA) / U;
""" + "".join(f"""        {{ float half_ = {w / 2}. * (1. - .20 * pow((d.y - {m}.) / {t / 2}, 2.));
          float edge = min(half_ - abs(d.x + sway * 62. + (fine - .5) * 26.), ({t / 2} - abs(d.y - {m}. + (bob + fine - .5) * 9.)) * 5.), m = soft(edge, -.6, .6);
          c = over(c, {vec(rgb_(a))}, m); c = over(c, {vec(rgb_(b))}, m * soft(fine + .12 * soft(edge, 0., 60.), .50, .53)); c = over(c, {vec(rgb_(a))}, .28 * soft(edge, -46., 6.) * (1. - m)); }}
""".replace(".0.", ".0") for m, w, t, a, b in ((36, 256, 27, "#f79a5e", "#fdbd78"), (78, 180, 25, "#fdc472", "#ffdf98"), (120, 96, 23, "#ffdf92", "#fff4c8"))) + """
        // Glitter on the crests, more of it below the sun
        float crest = brush(uv * vec2(5.2, 9.5) + vec2(80., 3.), 2, .8, 6.), lane = exp(-pow((p.x - CX) / (420. + 500. * depth), 2.));
        c = over(c, INK(255., 243., 207.), .85 * soft(crest, .83 - .10 * lane, .86 - .10 * lane) * soft(depth, .005, .05));
        c = over(c, INK(207., 227., 210.), .34 * soft(fine, .67, .71) * soft(depth, .02, .2));
        c = over(c, INK(255., 226., 172.), .6 * exp(-max(p.y - SEA, 0.) / 24.));
    }
    // What stands in the water, first upside down
    vec3 deep = body(depth);
    for (int k = 0; k < 2; k++) {
        float foot = k == 0 ? RAIL : FOOT, dim = k == 0 ? .80 : .86;
        if (p.y >= foot) { vec2 q = MIRROR(foot, .55); vec4 m = k == 0 ? rails(q) : station(q); c = c * (1. - m.a * dim) + (m.rgb * .72 + m.a * deep * .28) * dim; }
        c = lay(c, k == 0 ? rails(p) : station(p));
        float touched = 0.; for (int i = -2; i <= 2; i++) { vec2 q = vec2(p.x + 6. * i, foot - 2.); touched += (k == 0 ? sheet(line, q) : sheet(platform, q)).a / 5.; }
        float ring = soft(abs(p.y - foot - 3. + 5. * (fine - .5) - 1.5 * (turn(3., p.x / 200.) - sin(p.x / 200.))), 4.2, 2.4);
        c = over(c, INK(244., 240., 216.), .75 * ring * soft(touched, .45, .55) * soft(brush(vec2(p.x / 34., p.y / 9.), 2, .4, 4.), .35, .5));
    }
    c = lay(c, grass(p));

    // Light: little of it, the paint does the work
    float d = length(p - vec2(""" + f"{LAMP[0]}., {LAMP[1]}." + """));
    c = over(c, INK(255., 243., 196.), (.75 * exp(-pow(d / 30., 2.)) + .28 * exp(-d / 70.)) * (1. - .06 * (.5 + .5 * turn(23., 0.)) * soft(turn(2., 1.), .6, .9)));
    float head = """ + f"{T0 + 2 * 306 + 294}." + """ + 5200. * T; if (head > 4600.) head -= 5200.;
    c = over(c, INK(255., 246., 208.), .55 * exp(-length(vec2(p.x - head, (p.y - RAIL + 54.) * 1.5)) / 26.));
    for (int i = 0; i < 5; i++) {               // gulls, sailing in circles, a beat of the wings now and then
        vec3 g = GULLS[i]; float a = 1.3 * i, beat = max(0., turn(1. + mod(float(i), 2.), 2. * a) - .3) * turn(26., a);
        g.xy += vec2(150., 38.) * (vec2(cos(2. * PI * T + a), sin(4. * PI * T + a)) - vec2(cos(a), sin(a)));
        float u = abs(p.x - g.x) / g.z, w = clamp(u, 0., 1.6), wing = -.62 * sin(w * 1.9) * (1. + .9 * beat) + .30 * w * (1. - .8 * beat);
        c = over(c, g.y < 780. ? INK(255., 253., 242.) : INK(243., 234., 214.), soft(abs((p.y - g.y) / g.z - wing), .17 * (1.25 - w / 1.6) + .03, .05) * step(u, 1.6));
    }
    for (int i = 0; i < petals.length(); i++) { // petals on the wind: across the picture and back in, tumbling
        vec4 q = petals[i]; float n = 1. + mod(float(i), 2.), way = 4100.;
        vec2 s = vec2(mod(q.x + 130. - way * n * T, way) - 130., q.y + 60. * (turn(3., 6.28 * q.w) - sin(6.28 * q.w)));
        float a = q.w + 2. * PI * T * floor(3. + q.z / 2.), sl = cos(a), sn = sin(a); vec2 e = p - s;
        vec2 f = vec2(e.x * sl + e.y * sn, e.y * sl - e.x * sn) / q.z; float flat_ = .5 + .3 * (turn(floor(q.z), q.w) - sin(q.w));
        c = over(c, i % 2 == 0 ? INK(252., 208., 200.) : INK(255., 244., 234.), .9 * soft(dot(f, f / vec2(1., flat_ * flat_)), 1.15, .85));
    }
    o = vec4(c, 1.);
}""")
paint_["petals"].write(np.array(petals, "f4").tobytes())
finish = studio.program("""in vec2 at; out vec4 o; uniform sampler2D light, halo, grain; uniform float share;
void main() { vec3 c = clamp(texture(light, at).rgb * share, 0., 1.); c = 1. - (1. - c) * (1. - clamp(texture(halo, at).rgb * .30, 0., 1.)); o = vec4(c * (1. + texture(grain, at).r), 1.); }""")
smear = studio.program("""in vec2 at; out vec4 o; uniform sampler2D light; uniform vec2 along; uniform float share, floor_;
void main() { vec4 c = vec4(0.); float n = 0.; for (int i = -14; i <= 14; i++) { float w = exp(-.5 * i * i / 23.); c += w * max(textureLod(light, at + along * i, floor_ > 0. ? 4. : 0.) * share - floor_, 0.); n += w; } o = c / n; }""")
total, a_, b_ = studio.target(W, H, mips=True), studio.target(W // 16, H // 16), studio.target(W // 16, H // 16)
ctx = studio.ctx


def shoot(T):
    total.clear()
    ctx.blend_func = ctx.ONE, ctx.ONE
    grid = ((-3, -1), (1, -3), (3, 1), (-1, 3))
    for u, v in grid:
        ctx.enable(ctx.BLEND)
        studio.draw(paint_, total, textures, nudge=(u / 8 / W, v / 8 / H))
        ctx.disable(ctx.BLEND)
    light = {"light": total.color_attachments[0]}
    light["light"].build_mipmaps()
    studio.draw(smear, a_, light, along=(16 / W, 0.0), share=0.25, floor_=0.80)
    studio.draw(smear, b_, {"light": a_.color_attachments[0]}, along=(0.0, 16 / H), share=1.0, floor_=0.0)
    studio.draw(finish, studio.last, {**light, "halo": b_.color_attachments[0], "grain": textures["grain"]}, share=0.25)


studio.film(shoot, grain=0)
