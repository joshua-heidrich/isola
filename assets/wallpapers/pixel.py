#!/usr/bin/env python3
"""isola-pixel.webm: the evening on a 16-bit console, alive - 640 x 360
pixels, a small palette, dithering, and a loop of 24 seconds without a seam:
everything that moves comes back to where it was.

Usage: pixel.py <file.webm>            (needs numpy, pillow and ffmpeg)
       pixel.py <file.png> <second>    a single frame
"""
import math
import subprocess
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

W, H = 640, 360
SECONDS, FPS = 24, 12
SEA, CX = 216, 426
TAU = 2 * math.pi
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32
y, x = np.mgrid[0:H, 0:W]
dither = BAYER[y % 4, x % 4]


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)


def steps(t, colors, d=dither):
    """Color bands that run into each other in a dither pattern"""
    c = np.stack([rgb(h) for h in colors])
    v = np.clip(t, 0, 1) * (len(c) - 1)
    return c[np.clip(np.floor(v + d), 0, len(c) - 1).astype(int)]


def wave(t, cycles, phase):
    """-1..1, a whole number of times per loop"""
    return math.sin(TAU * (t * cycles + phase))


class Canvas:
    def __init__(self, img):
        self.img = img

    def put(self, mask, color):
        self.img[mask] = rgb(color)

    def dot(self, px, py, color):
        if 0 <= int(px) < W and 0 <= int(py) < H:
            self.img[int(py), int(px)] = rgb(color)

    def row(self, py, a, b, color):
        if 0 <= py < H and b > 0:
            self.img[int(py), max(int(a), 0):int(b)] = rgb(color)

    def box(self, x0, y0, x1, y1, color):
        self.img[y0:y1, x0:x1] = rgb(color)


# ==== What stands still, or is known before the first frame ====

SKY = ["#120f33", "#1a1547", "#271c5c", "#3b246f", "#552d80", "#77378d", "#a24391", "#cf5688", "#ef757a", "#ff9c6e", "#ffc67a"]
fall = (np.arange(H)[:, None] / SEA) ** 1.12 * np.ones((1, W))
sky = steps(fall, SKY)
lifted = steps(fall + 0.13, SKY)                # one band brighter, around the sun
far = np.hypot(x - CX, (y - SEA) * 1.25)

g = np.random.default_rng(21)
stars = [(int(g.integers(0, W)), int(128 * g.random() ** 1.6), int(g.integers(2, 7)), g.random(), g.random()) for _ in range(210)]
bright = [(52, 26), (214, 18), (318, 44), (540, 30), (604, 70), (268, 74), (128, 58), (486, 14)]


def heap(width, tall, seed):
    """A cumulus: heaps of (x, height, radius, two phases, bumps around it).
    A heap is lit as one; the bumps only make its outline curl."""
    g = np.random.default_rng(seed)
    heaps = []
    for _ in range(int(width / 4.2)):
        a = g.uniform(-0.5, 0.5)
        top = tall * (1 - abs(2 * a) ** 1.6) * (0.72 + 0.28 * math.sin(a * 11 + seed))
        b = top * g.random() ** 0.75
        r = tall * g.uniform(0.11, 0.17) * (1.25 - 0.45 * b / tall)
        bumps = [(math.cos(w) * r * 0.80, math.sin(w) * r * 0.80, r * g.uniform(0.30, 0.52), g.random())
                 for w in np.arange(-0.5, math.pi + 0.5, 0.42) + g.uniform(-0.15, 0.15)]
        heaps.append((a * width, b, r, g.random(), g.random(), bumps))
    heaps.sort(key=lambda h: -h[1] + g.uniform(-0.22, 0.22) * tall)       # the lower, the nearer
    return heaps


FARC = ("#7a3f92", "#a84a90", "#e06f82", "#ffab80", "#ffd79a")
NEARC = ("#46307f", "#74429a", "#c0608f", "#f5937f", "#ffdca6")
clouds = [(20, 214, heap(210, 78, 9), FARC), (262, 214, heap(130, 42, 6), FARC), (598, 214, heap(190, 70, 12), FARC),
          (98, 213, heap(230, 135, 25), NEARC)]
streaks = [(g.uniform(0, W), int(yy), int(g.uniform(40, 110)), g.random()) for yy in (38, 42, 60, 64, 88, 96, 100, 104, 124, 132, 136, 150, 154)
           for _ in range(2)]


def line(pts):
    return np.interp(np.arange(W), *zip(*pts))


def ridge(pts, seed, rough):
    g = np.random.default_rng(seed)
    knots = np.arange(0, W + 8, 5)
    top = line(pts)
    top = top + np.interp(np.arange(W), knots, g.normal(0, rough, len(knots))) * (top > 1.5)
    return np.round(np.maximum(top, 0))


far_islands = [(ridge(((200, 0), (232, 9), (262, 25), (285, 28), (310, 14), (338, 6), (352, 0)), 1, 1.6), "#5b3488", "#c4608e"),
               (ridge(((500, 0), (532, 8), (556, 24), (574, 22), (606, 9), (640, 12)), 2, 1.6), "#4d2f82", "#c4608e")]

WATER = ["#f08a78", "#cf6488", "#97498f", "#6a3a8c", "#483080", "#33276e", "#241e58", "#1a1743"]
water = steps(np.clip((y - SEA) / (H - SEA), 0, 1) ** 0.62, WATER)
g = np.random.default_rng(5)
dashes = []
for py in range(SEA + 1, H):
    d = (py - SEA) / (H - SEA)
    for _ in range(int(20 - 9 * d)):
        up = g.random() < 0.5
        dashes.append((py, g.uniform(-10, W), g.uniform(4, 12 + 38 * d), g.uniform(-3, 9) * (0.4 + d), int(g.integers(3, 7)), g.random(),
                       WATER[int(np.clip(d ** 0.62 * 7 + (-1.5 if up else 1.4), 0, 7))]))

K = 3.81 / 6
trail = []                                      # rows of the sun's reflection
for mid, width, tall, tones, gap in ((36, 256, 25, ("#ff7a6e", "#ff9a5f"), "#b0568c"), (78, 180, 24, ("#ffbb5c", "#ffd866"), "#b0568c"),
                                     (120, 96, 22, ("#ffd866", "#fff08a"), "#6a3a8c")):
    top, bottom = round(SEA + (mid - tall / 2) * K), round(SEA + (mid + tall / 2) * K)
    for py in range(top, bottom + 1):
        f = (py - (top + bottom) / 2) / max(1, (bottom - top) / 2)
        trail.append((py, width / 2 * K * (1 - 0.18 * f * f), tones, gap, int(g.integers(4, 8)), g.random(), int(g.integers(3, 6)), g.random(),
                      [(g.uniform(-1, 1), g.uniform(0.15, 0.5), int(g.integers(3, 7)), g.random()) for _ in range(6)],
                      [(g.uniform(-0.95, 0.95), g.uniform(2, 8), int(g.integers(4, 8)), g.random()) for _ in range(3)]))

# The near island
BASE = 252
g = np.random.default_rng(17)
knots = np.arange(0, W + 6, 4)
top = line(((0, 0), (22, 0), (34, 7), (52, 14), (74, 24), (100, 31), (128, 36), (150, 38), (172, 35), (188, 24), (200, 12), (212, 5), (222, 0), (640, 0)))
top = np.round(top + np.interp(np.arange(W), knots, g.normal(0, 1.1, len(knots))) * (top > 2))
ground = BASE - top.astype(int)


def island():
    """Rock, grass, cottage, pines and lighthouse: (picture, where it is)"""
    c = Canvas(np.zeros((H, W, 3), np.uint8))
    rock = (y <= BASE) & (y > ground[None, :]) & (top[None, :] > 0)
    g = np.random.default_rng(3)
    seeds = np.stack([g.uniform(20, 225, 130), g.uniform(205, 256, 130)], 1)
    near = np.argmin((x[..., None] - seeds[:, 0]) ** 2 + ((y[..., None] - seeds[:, 1]) * 1.7) ** 2, -1)
    face = g.random(130)[near] + (x - 120) / 260 - (y - 225) / 90 + (dither - 0.5) * 0.25
    for level, color in ((-9, "#2a1d50"), (0.38, "#43296a"), (0.78, "#6e3a7e"), (1.12, "#b35a86")):
        c.put(rock & (face > level), color)
    c.put(rock & (near != np.roll(near, 1, 0)) & (face < 1.0), "#1d1540")
    turf = (y >= ground[None, :] - 1) & (y < ground[None, :] + 3 + (np.sin(x * 1.3) + np.sin(x * 0.37 + 1) > 0.4)) & (top[None, :] > 9)
    c.put(turf, "#2f4a5e")
    c.put(turf & (y <= ground[None, :]), "#5f8a6e")
    c.put(turf & (y <= ground[None, :] - 1) & (x % 3 != 0), "#a9b06e")
    for px, h in ((44, 15), (52, 21), (61, 17), (70, 25), (80, 19), (180, 17), (188, 13)):
        base = ground[px]
        c.box(px, base - 4, px + 1, base + 1, "#2a1d38")
        for i in range(h):
            half = (h - i) * 0.30 + (2 if (h - i) % 5 in (1, 2) else 0) * (1 - i / h) + 0.4
            for a in range(-int(half), int(half) + 1):
                t = a / (half + 0.1)
                c.dot(px + a, base - 3 - i, "#7a8f6a" if t > 0.72 else "#2f4a5e" if t > 0.0 else "#1f2a4c")
    hx, hy = HOUSE
    c.box(hx, hy - 11, hx + 18, hy, "#5a3a72")
    c.box(hx + 11, hy - 11, hx + 18, hy, "#e09a8c")
    for i in range(8):
        c.box(hx - 2 + i, hy - 12 - i, hx + 20 - i, hy - 11 - i, "#3a2450" if i % 2 else "#4a2c5c")
        c.box(hx + 17 - i, hy - 12 - i, hx + 20 - i, hy - 11 - i, "#d8667a")
    c.box(hx + 3, hy - 21, hx + 6, hy - 15, "#4a2c5c")
    c.box(hx + 13, hy - 7, hx + 16, hy, "#6e3048")
    lx, ly = LIGHT
    for i in range(52):
        half = 6.4 - i * 0.055
        tones = ("#7a2450", "#c8385a", "#ff6a62") if (i // 10) % 2 else ("#8a78b8", "#e6cfd8", "#fff6e2")
        for a in range(-round(half), round(half) + 1):
            c.dot(lx + a, ly - i, tones[2] if a / half > 0.45 else tones[1] if a / half > -0.35 else tones[0])
    c.box(lx - 6, ly - 54, lx + 7, ly - 52, "#2a1d50")
    c.box(lx + 3, ly - 54, lx + 7, ly - 53, "#d8667a")
    c.box(lx - 3, ly - 62, lx + 4, ly - 54, "#2a1d50")
    for i, half in enumerate((4, 4, 3, 2, 1, 0, 0)):
        c.box(lx - half, ly - 63 - i, lx + half + 1, ly - 62 - i, "#c8385a" if i < 5 else "#2a1d50")
    c.box(lx - 1, ly - 8, lx + 2, ly, "#3a2450")
    for i in (18, 38):
        c.box(lx - 1, ly - i - 3, lx + 1, ly - i, "#3a2450")
    return c.img, c.img.any(-1), rock


HOUSE, LIGHT = (98, int(ground[104]) + 2), (150, int(ground[150]) + 2)
island_img, island_at, rock = island()
shadow = []                                     # its rows in the water
g = np.random.default_rng(8)
for py in range(BASE + 3, BASE + 44):
    solid = np.flatnonzero(rock[BASE - int((py - BASE) * 1.15)])
    if len(solid) and g.random() < 0.86:
        shadow.append((py, solid[0], solid[-1], int(g.integers(3, 6)), g.random()))
glints = [(BASE + 12 + i * 3, g.uniform(3, 9), int(g.integers(4, 8)), g.random()) for i in range(18)]


# ==== One frame, t from 0 to 1 ====

def cloud(c, t, cx, base, heaps, tones):
    zone, shade = np.zeros((H, W), bool), np.full((H, W), -1.0)
    side = 1 if CX > cx else -1
    tall = max(b + r for _, b, r, *_ in heaps)
    for a, b, r, p, q, bumps in heaps:
        k = 1 + 0.05 * wave(t, 1, p)            # they swell and sink, slowly
        px, py = cx + a + 1.2 * wave(t, 1, q), base - b - 0.8 * wave(t, 1, p + 0.2)
        far_out = r * 1.5
        s = np.s_[max(int(py - far_out), 0):base + 1, max(int(px - far_out), 0):max(int(px + far_out) + 2, 0)]
        dx, dy = x[s] - px, y[s] - py
        inside = dx ** 2 + dy ** 2 < (r * k) ** 2
        # What is under it belongs to it as well: no holes at the foot
        inside |= (np.abs(dx) < r * 0.9) & (dy > 0)
        curl = np.zeros(inside.shape)
        for u, v, w, f in bumps:
            w = w * (1 + 0.10 * wave(t, 2, f))
            d2 = (dx - u * k) ** 2 + (dy + v * k) ** 2
            hit = d2 < w * w
            inside |= hit
            curl = np.where(hit, ((dx - u * k) * side * 0.6 - (dy + v * k) * 0.8) / w, curl)
        lit = (dx * side * 0.55 - dy * 0.70) / r * 0.62 + 0.16 * curl + 0.42 * (b / tall - 0.35) + 0.16 * a * side / 60
        lit = np.where(dy > r * 0.4, np.minimum(lit, -0.2 + 0.1 * curl), lit)
        shade[s] = np.where(inside, lit, shade[s])
        zone[s] |= inside
    solid = zone & ((base - y) / 14 > dither)   # its foot dissolves in the haze
    v = shade + (dither - 0.5) * 0.22
    c.put(solid, tones[0])
    for level, tone in zip((-0.24, 0.12, 0.42, 0.70), tones[1:]):
        c.put(solid & (v > level), tone)


def frame(t):
    glow = np.exp(-(far / (120 + 5 * wave(t, 2, 0))) ** 2)
    c = Canvas(np.where(((glow > 0.28 + dither * 0.45) & (y < SEA))[..., None], lifted, sky))

    for a, b, k, p, level in stars:
        v = level + 0.45 * wave(t, k, p)
        if v > 0.05:
            c.dot(a, b, "#5a4d9e" if v < 0.4 else "#9d8fd8" if v < 0.85 else "#e6dcff")
    for i, (a, b) in enumerate(bright):
        v = wave(t, 3 + i % 4, i * 0.37)
        c.dot(a, b, "#ffffff")
        for da, db in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if v > -0.5:
                c.dot(a + da, b + db, "#a99be8" if v < 0.55 else "#e6dcff")
            if v > 0.80:
                c.dot(a + 2 * da, b + 2 * db, "#6d5fb0")
    for start, sx, sy, dx, dy in ((0.18, 392, 16, -96, 34), (0.71, 236, 8, 84, 30)):      # shooting stars
        f = (t - start) * SECONDS / 0.9
        if 0 <= f <= 1.35:
            for i in range(26):
                q = f - i * 0.013
                if 0 <= q <= 1:
                    c.dot(sx + dx * q, sy + dy * q, "#ffffff" if i < 5 else "#cfc4ff" if i < 13 else "#6d5fb0")

    # Moon
    mx, my, mr = CX, SEA - 113, 19
    dist = np.hypot(x - mx, y - my)
    disc = dist < mr
    c.img = np.where(disc[..., None], steps((((y - my) * 0.92 + (x - mx) * 0.1) / mr + 0.75) / 1.45, ["#8878b8", "#b9a2c8", "#e3c9cf", "#ffeed8", "#fffbec"]), c.img)
    for a, b, r in ((-6, -6, 5.2), (-1, -11, 3), (-12, 1, 2.6), (7, 3, 2.4), (11, -4, 1.5), (1, 11, 1.5)):
        c.put(disc & (np.hypot(x - mx - a, y - my - b) < r), "#9a86bb" if b < 0 else "#dcbfc4")
    c.put((np.abs(dist - mr - 3) < 1) & (dither > 0.55 + 0.2 * wave(t, 3, 0)), "#8a4b96")

    # Sun
    r = 68.5
    dist = np.hypot(x - CX, y - SEA)
    up = (SEA - y) / r
    c.img = np.where(((dist < r) & (y < SEA))[..., None],
                     steps(up, ["#ff5f7a", "#ff7a6e", "#ff9a5f", "#ffbb5c", "#ffd866", "#fff08a", "#fffbc4"]), c.img)
    c.put((dist >= r) & (dist < r + 3.2 + 0.8 * wave(t, 4, 0)) & (y < SEA) & (dither > 0.45), "#ffc67a")

    # Veils of cloud: they drift, and appear and dissolve on the way
    for a, b, w, p in streaks:
        q = (t + p) % 1
        full = math.sin(math.pi * q)
        px = (a + 46 * q) % (W + 120) - 60
        near = np.abs(x[b:b + 2] - px) / (w / 2)
        m = (near < 1) & (dither[b:b + 2] < full * (1 - near) * 1.1) & ((y[b:b + 2] == b) | (near < 0.55))
        c.img[b:b + 2][m] = rgb("#6d3a92" if b < 80 else "#b84a8e" if b < 118 else "#ffab7a")

    for args in clouds:
        cloud(c, t, *args)

    for tops, color, edge in far_islands:
        body = (y < SEA) & (y >= SEA - tops[None, :])
        c.put(body, color)
        c.put(body & (y < SEA - tops[None, :] + 1), edge)
        c.put(body & (SEA - y < 7) & (dither > (SEA - y) / 7), "#b04f8c")

    # Sea: every glint grows, moves on and is gone
    c.img = np.where((y >= SEA)[..., None], water, c.img)
    for py, a, w, drift, k, p, color in dashes:
        q = (t * k + p) % 1
        half = w * math.sin(math.pi * q) / 2
        if half >= 0.8:
            c.row(py, a + drift * q - half, a + drift * q + half, color)
    for py, half, tones, gap, k1, p1, k2, p2, lights, gaps in trail:
        half = half + 5 * wave(t, k1, p1)
        mid = CX + 3 * wave(t, k2, p2)
        c.row(py, mid - half, mid + half, tones[0])
        for a, w, k, p in lights:
            s = half * w * (0.6 + 0.4 * wave(t, k, p))
            m = mid + a * (half - s) * 0.9
            c.row(py, m - s, m + s, tones[1])
        for a, w, k, p in gaps:
            s = w * wave(t, k, p) / 2
            if s > 0.5:
                c.row(py, mid + a * half - s, mid + a * half + s, gap)
        s = 5 * wave(t, k2, p1)
        if s > 1:
            for sign in (-1, 1):
                m = mid + sign * (half + 9 + 4 * wave(t, k1, p2))
                c.row(py, m - s / 2, m + s / 2, tones[0])

    # The lamp turns, two beams, four times a loop; toward us it flares
    lx, ly = LIGHT
    lamp = ly - 58
    turn = TAU * t * 4
    flare = max(0.0, abs(math.sin(turn)) - 0.80) / 0.20
    for angle in (turn, turn + math.pi):
        across, toward = math.cos(angle), math.sin(angle)
        reach = 215 * abs(across)
        if reach < 12:
            continue
        ax = (x - lx) * (1 if across > 0 else -1)
        spread = 1.5 + ax * (0.075 + 0.10 * (1 - abs(across)))
        away = np.abs(y - lamp - ax * 0.10 * toward) / np.maximum(spread, 1)
        m = (ax > 3) & (ax < reach) & (away < 1) & (y < SEA)
        c.put(m & (dither < (0.72 + 0.2 * toward) * (1 - ax / reach) * (1.1 - away * 0.7)), "#ffe9a8")
    halo = np.hypot(x - lx, y - lamp)
    c.put((halo < 5 + 13 * flare) & (dither < 0.75 - halo / (9 + 17 * flare)), "#ffe9a8")

    # Smoke from the cottage
    hx, hy = HOUSE
    for i in range(16):
        q = (t * 5 + i / 16) % 1
        a, b = hx + 4 + 9 * q ** 1.3 + 1.6 * math.sin(TAU * (q * 1.5 + i / 16)), hy - 22 - 26 * q
        if q < 0.92:
            c.dot(a, b, "#d0a0c8" if q < 0.4 else "#a070ac")
            if 0.15 < q < 0.75:
                c.dot(a + 1, b, "#a070ac")
                c.dot(a, b - 1, "#b98ac0")

    c.img[island_at] = island_img[island_at]
    c.box(lx - 2, ly - 62, lx + 3, ly - 54, "#ffe9a8")
    c.box(lx - 1, ly - 61, lx + 2, ly - 55, "#ffffff")
    warm = wave(t, 7, 0.1) + 0.6 * wave(t, 17, 0.4)
    for a in (2, 7):
        c.box(hx + a, hy - 8, hx + a + 3, hy - 4, "#ffd866" if warm > -0.9 else "#ffbb5c")

    # Foam, and the island in the water
    for py, a, b, p in ((BASE + 1, 20, 226, 0), (BASE + 2, 30, 214, 0.3), (BASE + 4, 44, 150, 0.55), (BASE + 4, 164, 208, 0.8)):
        s = 4 * wave(t, 4, p)
        at = np.arange(int(a - s), int(b + s))
        at = at[((at * 7 + py * 13 + int(3 * wave(t, 4, p + 0.25))) % 11) > 2]
        c.img[py, at] = rgb("#ffd9c4" if py < BASE + 3 else "#c88ab0")
    for py, a, b, k, p in shadow:
        s = 2.5 * wave(t, k, p)
        at = np.arange(int(a + s), int(b + s))
        c.img[py, at[(at * 5 + py * 7) % 13 > (py - BASE) / 6]] = rgb("#2a1f58" if py % 3 else "#3a2a72")
    for i, (py, w, k, p) in enumerate(glints):
        s = w * (0.75 + 0.35 * wave(t, k, p)) / 2 + 2.5 * flare
        m = lx + 2 * wave(t, k, p + 0.3)
        c.row(py, m - s, m + s, "#ffe9a8" if i < 6 or flare > 0.4 else "#d08a98")

    # The boat rides the swell
    bx = 300 + round(7 * wave(t, 1, 0))
    by = 246 + round(1.2 * wave(t, 5, 0))
    lean = 1.6 * wave(t, 5, 0.18)
    for i in range(26):
        off = round(lean * i / 26)
        for a in range(0, int((26 - i) * 0.55) + 1):
            c.dot(bx + 1 + a + off, by - 5 - i, "#fff2d8" if a > (26 - i) * 0.25 else "#f0bfb8")
        for a in range(0, int((22 - i) * 0.36) + 1 if i < 22 else 0):
            c.dot(bx - 2 - a + off, by - 5 - i, "#a87ab8" if a > 2 else "#d8a0b8")
    for i in range(30):
        c.dot(bx - 1 + round(lean * i / 26), by - 3 - i, "#2a1d50")
    for i, (a, b) in enumerate(((-12, 17), (-11, 16), (-9, 14), (-7, 12))):
        c.box(bx + a, by - 4 + i, bx + b, by - 3 + i, ("#e8788a", "#8a3464", "#5a2858", "#3a1f4c")[i])
    for i in range(12):
        w = (12 - i) * 1.6 * (0.85 + 0.25 * wave(t, 6, i * 0.21))
        if i % 3 != 2:
            m = bx + 2 + 1.8 * wave(t, 5, i * 0.17)
            c.row(249 + i, m - w / 2, m + w / 2, "#f0bfb8" if i % 2 else "#a86a9c")

    # Gulls on a wide round
    for i, (a, b, s) in enumerate(((0, 0, 3), (15, -7, 2), (24, 5, 2), (-88, -28, 3), (-72, -35, 2))):
        q = TAU * (t + i * 0.012)
        px, py = 316 + a + 62 * math.cos(q), 146 + b + 13 * math.sin(2 * q)
        beat = wave(t, 26 + i % 3, i * 0.3) if (t * 6 + i * 0.13) % 1 < 0.6 else 0.35        # flapping, then gliding
        for k in range(-s, s + 1):
            c.dot(px + k, py - round(beat * abs(k) * 0.8) - (abs(k) in (1, 2)) + (k == 0), "#2a1d50")
    return c.img


if __name__ == "__main__":
    if len(sys.argv) > 2:
        Image.fromarray(frame(float(sys.argv[2]) / SECONDS)).save(sys.argv[1])
        sys.exit()
    ffmpeg = subprocess.Popen(
        ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
         "-c:v", "libvpx-vp9", "-lossless", "1", "-pix_fmt", "gbrp", "-g", "96", "-row-mt", "1", "-cpu-used", "2", sys.argv[1]],
        stdin=subprocess.PIPE)
    n = SECONDS * FPS
    with Pool() as pool:
        for img in pool.imap(frame, [i / n for i in range(n)]):
            ffmpeg.stdin.write(img.astype(np.uint8).tobytes())
    ffmpeg.stdin.close()
    sys.exit(ffmpeg.wait())
