#!/usr/bin/env python3
"""isola-print: the evening as a Japanese woodblock print - few inks,
hand-wiped gradients, bands of mist, the grain of the block and the paper.

Every part is cut on a block of its own. The press (the shader at the end)
prints them again for every moment, a little further on; grain and paper
stay where they are.

Usage: print.py <out> [--still] ...        (the loop of the repository: --crf 22)
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
from live import Studio, vec      # noqa: E402

studio = Studio(__doc__, seconds=24)
studio.start()
W, H, SS = 3840, 2160, 3
rng = np.random.default_rng(8)
CX, SEA = 0.665 * W, 0.60 * H                   # middle of the sun, horizon
U = 3.81                                        # one unit of the logo

PAPER, INDIGO, NIGHT = "#f0e4cc", "#1f3b63", "#14284a"
RED, ORANGE, PEACH = "#d5402b", "#ee7f45", "#f4bd8c"


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def ramp(t, stops):
    pos, col = [p for p, _ in stops], np.stack([rgb(c) for _, c in stops])
    return np.stack([np.interp(t, pos, col[:, k]) for k in range(3)], -1).astype(np.float32)


def noise(fx, fy, octaves=4, gain=0.5):
    """Smooth value noise with fx x fy cells over the picture, 0..1"""
    out, amp, total = np.zeros((H, W), np.float32), 1.0, 0.0
    for o in range(octaves):
        a, b = max(2, int(fy * 2 ** o)) + 1, max(2, int(fx * 2 ** o)) + 1
        g = Image.fromarray(rng.random((a, b)).astype(np.float32))
        out += amp * np.asarray(g.resize((W, H), Image.BICUBIC))
        total += amp
        amp *= gain
    return out / total


y, x = np.mgrid[0:H, 0:W].astype(np.float32)
hand = (noise(26, 15, 3) - 0.5) * 7, (noise(26, 15, 3) - 0.5) * 7       # no cut is quite straight


def shifted(m, dy, dx):
    """m, moved by a different amount at every place; edges stay smooth"""
    v, u = np.clip(y + dy, 0, H - 1.01), np.clip(x + dx, 0, W - 1.01)
    j, i = v.astype(np.int32), u.astype(np.int32)
    t, s = v - j, u - i
    return (m[j, i] * (1 - s) + m[j, i + 1] * s) * (1 - t) + (m[j + 1, i] * (1 - s) + m[j + 1, i + 1] * s) * t


def mask(draw, move=(0, 0)):
    """A shape drawn at twice the size, cut by hand, 0..1"""
    im = Image.new("L", (W * SS, H * SS), 0)
    draw(ImageDraw.Draw(im), SS)
    m = np.asarray(im.resize((W, H), Image.BOX), np.float32) / 255
    return shifted(m, hand[0] + move[1], hand[1] + move[0])


def ink(img, m, color, alpha=1.0):
    """On a picture, or on a block: (color, cover)"""
    a = (np.clip(m, 0, 1) * alpha)[..., None]
    out = img * (1 - a)
    out[..., :3] += color * a
    out[..., 3:] += a
    return out


BLOCKS = {}


def block(name):
    """Everything inked from here on goes on the block `name`"""
    BLOCKS[name] = None

    def done(img):
        BLOCKS[name] = img.astype(np.float16)
    return np.zeros((H, W, 4), np.float32), done


def outline(m, width=3):
    """The key line around a shape: as far as a blur of it reaches, so it is
    round at corners and smooth on slopes"""
    im = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(width)), np.float32) / 255
    return np.clip(np.clip((b - 0.159) * width / 0.242 + 0.5, 0, 1) - m, 0, 1)


grain = noise(9, 620, 3, 0.6) * 0.7 + 0.3 * noise(5, 170, 2)            # the block's wood, lying flat
img, done = block("back")
img = ink(img, np.ones((H, W), np.float32), rgb(PAPER))

# ---- Sky: indigo wiped down from the top, red wiped up from the horizon ----
t = y / SEA + (noise(5, 5, 2) - 0.5) * 0.05
sky = ramp(t, [(0.0, "#16305a"), (0.16, "#2b507c"), (0.36, "#7f9fae"), (0.54, "#e6d5b6"), (0.70, "#f3cda0"), (0.88, "#ee9a6a"), (1.0, "#dd6a48")])
img = ink(img, (y < SEA).astype(np.float32), sky, 1.0)

# ---- Moon: bare paper with a breath of gray ----
mx, my, mr = CX, SEA - 178 * U, 30 * U
m = mask(lambda d, s: d.ellipse([(mx - mr) * s, (my - mr) * s, (mx + mr) * s, (my + mr) * s], fill=255))
img = ink(img, m, ramp((y - my + mr) / (2 * mr), [(0.0, "#a9b6b8"), (0.45, "#eadfca"), (1.0, "#f8efdb")]))
img = ink(img, outline(m), rgb(NIGHT), 0.75)

# ---- Sun ----
r = 108 * U
m = mask(lambda d, s: d.ellipse([(CX - r) * s, (SEA - r) * s, (CX + r) * s, (SEA + r) * s], fill=255), (3, -2)) * (y < SEA)
img = ink(img, m, ramp((SEA - y) / r, [(0.0, "#f0915a"), (0.35, "#e4572f"), (1.0, "#cf3323")]))


# ---- Mist: bands with round ends, stepped like in old screens ----
done(img)
def mist(cx, cy, k, rows, tone="#f3e6cd", alpha=0.96):
    global img
    h = 34 * k

    def draw(d, s):
        for i, (off, half) in enumerate(rows):
            yy = cy + i * h * 0.98
            d.rounded_rectangle([(cx + off - half) * s, yy * s, (cx + off + half) * s, (yy + h) * s], h / 2 * s, fill=255)
    m = mask(draw)
    bottom = cy + len(rows) * h
    fade = np.clip((bottom - y) / (h * len(rows)), 0, 1) ** 0.6
    img = ink(img, m, rgb(tone), alpha * 1.0 * 1)
    img = ink(img, m * (1 - fade), rgb("#eab58c"), 0.75)
    img = ink(img, outline(m, 2), rgb(INDIGO), 0.85)


img, done = block("mist0")
mist(560, 250, 1.5, [(60, 330), (-120, 520), (90, 610), (-40, 300)])
done(img)
img, done = block("mist1")
mist(3330, 520, 1.35, [(120, 300), (-60, 480), (60, 360)])
done(img)
img, done = block("mist2")
mist(1330, 610, 1.1, [(0, 210), (120, 380), (-60, 280)])
done(img)
img, done = block("mist3")
mist(2010, 1010, 1.0, [(-40, 210), (60, 360), (-90, 250)], "#f5dcb8")
done(img)
img, done = block("mist4")
mist(3230, 1050, 1.0, [(40, 230), (-50, 380)], "#f5dcb8")
done(img)


# ---- Hills: far ones as flat tones, each with a wiped foot ----
def hill(points, top, foot, line=0.8, tall=None):
    global img
    xs, ys = zip(*points)
    fine = np.arange(xs[0], xs[-1] + 1, 4)
    # round interpolation through the points
    t_ = np.interp(fine, xs, np.arange(len(xs)))
    i = np.clip(t_.astype(int), 0, len(xs) - 2)
    f = t_ - i
    f = f * f * (3 - 2 * f)
    yy = np.array(ys)[i] * (1 - f) + np.array(ys)[i + 1] * f
    yy = SEA - yy - (np.interp(fine, np.arange(0, W + 60, 38), rng.random(len(np.arange(0, W + 60, 38)))) * 9)
    poly = list(zip(fine, yy)) + [(fine[-1], SEA), (fine[0], SEA)]
    m = mask(lambda d, s: d.polygon([(a * s, b * s) for a, b in poly], fill=255))
    crest = SEA - max(ys)
    img = ink(img, m, ramp((y - crest) / (SEA - crest), [(0.0, top), (0.45, top), (1.0, foot)]))
    img = ink(img, outline(m, 2) * (y < SEA - 3), rgb(NIGHT), line)
    return fine, yy


img, done = block("hills")
hill([(-40, 0), (240, 90), (520, 150), (800, 260), (930, 285), (1060, 255), (1330, 130), (1650, 45), (1900, 0)], "#6f8fa3", "#e3b48f", 0.5)
hill([(1290, 0), (1450, 40), (1600, 90), (1740, 70), (1900, 25), (2000, 0)], "#7f8f9f", "#e7ad86", 0.45)
hill([(3080, 0), (3260, 60), (3420, 150), (3560, 175), (3700, 110), (3900, 85)], "#5d7d95", "#e0a37e", 0.55)

# ---- Sea: wiped from light at the horizon to night at the bottom ----
depth = np.clip((y - SEA) / (H - SEA), 0, 1)
sea = ramp(depth, [(0.0, "#e39a72"), (0.07, "#b9938a"), (0.20, "#5f86a0"), (0.50, "#2c5580"), (1.0, "#13294d")])
img = ink(img, (y >= SEA).astype(np.float32), sea)
done(img)

# The sun on the water: three bands, their edges cut into tongues
BANDS, tongues = ((36, 256, 25, "#e8603a", "#e4572f"), (78, 180, 24, "#ec7a45", "#e8683a"), (120, 96, 22, "#f2a066", "#ee8a50")), []
for mid, width, tall, _, _ in BANDS:
    for i in range(9):
        f = (i + 0.5) / 9 * 2 - 1
        half = width / 2 * U * (1 - 0.16 * f * f) * (1 + 0.10 * rng.normal())
        tongues.append((CX + 10 * U * rng.normal() * 0.5, SEA + (mid + f * tall / 2) * U, half, tall * U / 9 * 0.62))

# Waves: rows of swelling strokes, closer together toward the horizon
rows, yy = [], SEA + 9.0
while yy < H + 60:
    d = (yy - SEA) / (H - SEA)
    rows.append((yy, 9 + 62 * d ** 0.9, 90 + 560 * d, rng.random() * 6.28, rng.random() * 6.28, 0.8 + 3.8 * d, 0, 0))
    yy += rows[-1][1]

# ---- A rock with pines in front ----
BX, BY = 640, 1560
img, done = block("rock")
rock = [(-420, 40), (-385, -8), (-330, -30), (-300, -86), (-232, -112), (-190, -178), (-120, -196), (-66, -240), (10, -228),
        (62, -176), (118, -160), (168, -96), (236, -80), (290, -34), (352, -18), (392, 40)]
m = mask(lambda d, s: d.polygon([((BX + a) * s, (BY + b) * s) for a, b in rock], fill=255))
img = ink(img, m, ramp((y - (BY - 240)) / 280, [(0.0, "#3b5a5c"), (0.45, "#28454f"), (1.0, "#14284a")]))
# cut marks: light comes from the right
marks = np.zeros((H, W), np.float32)


def strokes(d, s, a0, a1):
    for _ in range(75):
        a, b = rng.uniform(a0, a1), rng.uniform(-225, 26)
        l = rng.uniform(16, 60)
        d.line([((BX + a) * s, (BY + b) * s), ((BX + a + l * 0.42) * s, (BY + b + l) * s)], fill=255, width=int(rng.uniform(2, 6) * s))


img = ink(img, mask(lambda d, s: strokes(d, s, -380, -50)) * m, rgb(NIGHT), 0.7)
img = ink(img, mask(lambda d, s: strokes(d, s, -40, 350)) * m, rgb("#d98d62"), 0.65)
img = ink(img, outline(m, 4), rgb("#0f1f3b"), 0.95)


def pine(px, py, k, lean):
    """A crooked trunk and flat cushions of needles"""
    global img
    joints = [(0, 0)]
    for i in range(1, 8):
        joints.append((lean * i * 17 * k + 17 * k * math.sin(i * 1.5), -i * 43 * k))

    def trunk(d, s):
        for i in range(len(joints) - 1):
            (a, b), (c, e) = joints[i], joints[i + 1]
            d.line([((px + a) * s, (py + b) * s), ((px + c) * s, (py + e) * s)], fill=255, width=int((17 - 1.8 * i) * k * s))
            d.ellipse([(px + c - (7.5 - 0.8 * i) * k) * s, (py + e - (7.5 - 0.8 * i) * k) * s, (px + c + (7.5 - 0.8 * i) * k) * s, (py + e + (7.5 - 0.8 * i) * k) * s], fill=255)
    pads = []
    # branches to alternate sides, the wind has bent the tree away from the sea
    for i, side, far, wide in ((3, -1, 1.25, 0.80), (4, 1, 1.15, 1.00), (5, -1, 0.95, 0.95), (6, 1, 0.80, 0.95), (7, 0, 0.0, 1.05)):
        side = side if lean > 0 else -side
        reach = (9.2 - i) * 24 * k
        pads.append((joints[i][0] + side * reach * far, joints[i][1] - 10 * k, reach * wide * 0.80 + 22 * k, (23 + 3 * (7 - i)) * k))

    def limbs(d, s):
        trunk(d, s)
        for (a, b, w, h), i in zip(pads, (3, 4, 5, 6, 7)):
            c, e = joints[i - 1]
            d.line([((px + c) * s, (py + e) * s), ((px + (a + c) / 2) * s, (py + (b + e) / 2 + 9 * k) * s), ((px + a) * s, (py + b) * s)], fill=255, width=int(6.5 * k * s), joint="curve")
    m = mask(limbs)
    img = ink(img, outline(m, 2), rgb("#0f1f3b"), 0.9)
    img = ink(img, m, rgb("#4a2b33"))
    for a, b, w, h in pads:
        def pad(d, s):
            n = max(5, int(w / (13 * k)))
            for j in range(n):
                f = (j + 0.5) / n * 2 - 1
                rr = h * (0.55 + 0.45 * math.sqrt(1 - f * f))
                d.ellipse([(px + a + f * w - rr) * s, (py + b - rr) * s, (px + a + f * w + rr) * s, (py + b + rr * 0.55) * s], fill=255)
        m = mask(pad)
        img = ink(img, outline(m, 3), rgb("#0f1f3b"), 0.95)
        img = ink(img, m, ramp((y - (py + b - h)) / (1.5 * h), [(0.0, "#5c8272"), (0.5, "#2f5a58"), (1.0, "#17344a")]))

        def needles(d, s):
            for _ in range(int(w * 0.5 / k)):
                f = rng.uniform(-0.95, 0.95)
                q = py + b + rng.uniform(-0.75, 0.25) * h
                d.line([((px + a + f * w) * s, q * s), ((px + a + f * w + rng.normal(0, 4) * k) * s, (q - 11 * k) * s)], fill=255, width=int(2.4 * k * s))
        img = ink(img, mask(needles) * m, rgb("#9cb48c"), 0.55)


pine(BX - 70, BY - 222, 1.18, 0.62)
pine(BX - 262, BY - 98, 0.70, -0.55)
pine(BX + 176, BY - 88, 0.60, 0.75)
done(img)
# foam where it meets the water
foam = mask(lambda d, s: [d.rounded_rectangle([(BX + a - w) * s, (BY + b) * s, (BX + a + w) * s, (BY + b + 9) * s], 5 * s, fill=255)
                          for a, b, w in ((-20, 34, 440), (-160, 52, 250), (210, 50, 190), (30, 68, 210))])
img, done = block("foam")
img = ink(img, foam, rgb("#e9dcc4"), 0.9)
done(img)

# ---- A boat far out ----
SX, SY = 1610, SEA + 128
img, done = block("boat")
sail = mask(lambda d, s: d.polygon([(a * s, b * s) for a, b in ((SX - 34, SY - 128), (SX + 42, SY - 122), (SX + 50, SY - 26), (SX - 40, SY - 24))], fill=255))
img = ink(img, sail, ramp((y - SY + 128) / 104, [(0.0, "#f6ecd6"), (1.0, "#e9b78f")]))
ribs = mask(lambda d, s: [d.line([((SX - 34 + i * 19) * s, (SY - 126) * s), ((SX - 40 + i * 22.5) * s, (SY - 25) * s)], fill=255, width=2 * s) for i in range(1, 4)])
img = ink(img, ribs, rgb(INDIGO), 0.5)
img = ink(img, outline(sail, 2), rgb(NIGHT), 0.9)
hull = mask(lambda d, s: d.polygon([(a * s, b * s) for a, b in ((SX - 88, SY - 22), (SX - 62, SY + 6), (SX + 60, SY + 6), (SX + 100, SY - 30), (SX + 58, SY - 14), (SX - 50, SY - 14))], fill=255))
img = ink(img, hull, rgb("#2a1f35"))
done(img)

# ---- Ink does not cover evenly: wood grain, mottling, paper fibers. What this
# does to any color c is c * wear + bare ----
img = np.zeros((H, W, 4), np.float32)
worn_ = np.ones((H, W, 1), np.float32)
worn_ = worn_ * (1 + (grain[..., None] - 0.5) * 0.17)
dry = np.clip((noise(420, 240, 2) - 0.66) * 6, 0, 1) * np.clip(noise(12, 8, 2) * 2 - 0.75, 0, 1)
img = ink(img, dry, rgb(PAPER), 0.15)
mottle = 1 + (noise(1100, 640, 2)[..., None] - 0.5) * 0.09
worn_, img[..., :3] = worn_ * mottle, img[..., :3] * mottle
fib = mask(lambda d, s: [d.line([(a * s, b * s), ((a + math.cos(c) * l) * s, (b + math.sin(c) * l) * s)], fill=int(q), width=s)
                         for a, b, c, l, q in zip(rng.random(2600) * W, rng.random(2600) * H, rng.random(2600) * 6.3, 14 + 40 * rng.random(2600), 60 + 130 * rng.random(2600))])
img = ink(img, fib, rgb("#fff6e2"), 0.16)

# ---- The seal: the logo, cut into a red stamp ----
Q, qx, qy = 118, W - 262, H - 318
stamp = mask(lambda d, s: d.rounded_rectangle([qx * s, qy * s, (qx + Q) * s, (qy + Q) * s], 16 * s, fill=255))


def sign(d, s):
    k = Q / 420
    fx, fy = lambda v: (qx + Q / 2 + (v - 256) * k) * s, lambda v: (qy + Q / 2 + (v - 262) * k) * s
    d.ellipse([fx(222), fy(88), fx(290), fy(156)], fill=255)
    d.pieslice([fx(148), fy(180), fx(364), fy(396)], 180, 360, fill=255)
    for a, w in ((318, 256), (362, 180), (406, 96)):
        d.rounded_rectangle([fx(256 - w / 2), fy(a), fx(256 + w / 2), fy(a + 28)], 14 * k * s, fill=255)


wear = np.clip(1.25 - noise(300, 170, 2) * 0.75, 0, 1)
img = ink(img, stamp * wear, rgb("#c5321f"), 0.95)
img = ink(img, mask(sign), rgb(PAPER), 0.95)

BLOCKS["bare"], BLOCKS["wear"] = img[..., :3].astype(np.float16), (worn_ * (1 - img[..., 3:])).astype(np.float16)

# ==== The press ====

textures = {name: studio.texture(a) for name, a in BLOCKS.items()}
textures["hand"] = studio.texture(np.stack(hand, -1).astype(np.float16))
mists = [f"mist{i}" for i in range(5)]
press = studio.program(f"""
in vec2 at; out vec4 o; uniform vec2 nudge; uniform sampler2D {", ".join(textures)};
const float SEA = {SEA}, CX = {CX}, U = {U}; const vec2 BOAT = vec2({SX}., {SY});
uniform vec4 tongues[27]; uniform mat2x4 rows[{len(rows)}];
vec3 tint(float d) {{ vec3 c = {vec(rgb("#f0b48c"))}; c = mix(c, {vec(rgb("#a9c0c4"))}, sat(d / .15)); c = mix(c, {vec(rgb("#6d9ab4"))}, sat((d - .15) / .45)); return mix(c, {vec(rgb("#3f6d93"))}, sat((d - .6) / .4)); }}
vec3 fire(int k, float v) {{ vec3 a = vec3[]({", ".join(vec(rgb(b[3])) for b in BANDS)})[k], b = vec3[]({", ".join(vec(rgb(b[4])) for b in BANDS)})[k]; return mix(a, b, sat(v)); }}
""" + """
vec3 lay(vec3 c, sampler2D s, vec2 p) { vec4 q = texture(s, p / vec2(3840., 2160.)); return c * (1. - q.a) + q.rgb; }
float swing(float n, float p) { return turn(n, p) - sin(p); }       // starts from where it was cut
void main() {
    vec2 p = (at + nudge) * vec2(3840., 2160.); vec3 c = texture(back, p / vec2(3840., 2160.)).rgb;
""" + "".join(f"    c = lay(c, mist{i}, p - vec2({a}. * swing(1., {b}), 0.));\n" for i, (a, b) in enumerate(((54, 0.4), (-46, 1.3), (40, 2.2), (-30, 0.2), (34, 1.7)))) + """
    // Wild geese, once a loop, from right to left
    for (int i = 0; i < 9; i++) {
        float side = i % 2 == 0 ? 1. : -1., far = float((i + 1) / 2), beat = turn(20., .9 * i);
        vec2 g = vec2(4300. - 5200. * T + far * 74. + 9. * turn(2., i), 700. - 130. * T + side * far * 27. + 7. * turn(3., 2. * i)), q = (p - g) / 21.;
        float u = abs(q.x), wing = -(.55 + .5 * beat) * sin(min(u, 1.5) * 1.5) + .30 * u, m = soft(abs(q.y - wing), .16 * (1.4 - u * .7) + .05, .03) * step(u, 1.6);
        m = max(m, soft(length((q - vec2(-.25, .02)) * vec2(.62, 2.6)), .52, .42));
        c = over(c, vec3(.10, .14, .26), .88 * m * step(.02, T) * step(T, .98));
    }
    c = lay(c, hills, p);
    vec2 h = texture(hand, p / vec2(3840., 2160.)).rg, q = p + h.yx + vec2(3., -2.);
    if (p.y >= SEA) {
        for (int k = 0; k < 3; k++) {
            float m = 0.;
            for (int i = 0; i < 9; i++) {
                vec4 t = tongues[k * 9 + i]; float ph = 1.9 * i + 2.3 * k;
                t.x += 26. * swing(2. + mod(float(i), 2.), ph); t.z *= 1. + .07 * swing(3., 1.7 * ph);
                vec2 d = vec2(max(abs(q.x - t.x) - t.z + t.w, 0.), q.y - t.y); m = max(m, soft(length(d) - t.w, .7, -.7));
            }
            c = over(c, fire(k, (p.y - SEA) / U / 140.), m);
        }
        float line = 0.; vec2 w = vec2(p.x, p.y + h.x);
        for (int i = 0; i < rows.length(); i++) {
            vec4 r = rows[i][0]; float gap = r.y; if (abs(w.y - r.x) > gap) continue;
            float len = r.z, ph = r.w, near = r.y / 71., n = floor(6. - 3.5 * near), run = 2. * PI * T;
            float curve = r.x + gap * .10 * swing(2., ph) + gap * .20 * sin(w.x / len * 6.28 + ph - run * n) + gap * .09 * sin(w.x / len * 15.1 + ph * 2.3 - run * (n + 1.));
            float swell = sin(w.x / (len * 1.7) * 6.28 + ph * 1.7 - run * floor(n * .6 + .5)) + .6 * sin(w.x / (len * .61) * 6.28 + rows[i][1].x - run * (n + 2.));
            line = max(line, sat(max(swell + .15, 0.) * rows[i][1].y - abs(w.y - curve) + .5));
        }
        c = over(c, tint((p.y - SEA) / (2160. - SEA)), .8 * line * step(SEA + 5., p.y));
    }
    c = lay(c, rock, p);
    c = lay(c, foam, p - vec2(12. * swing(3., p.y / 9.), 2.5 * swing(3., 0.)));
    float a = .035 * swing(4., 0.), ca = cos(a), sa = sin(a); vec2 b = p - BOAT - vec2(8. * swing(1., 0.), 5. * swing(4., 1.2));
    c = lay(c, boat, vec2(ca * b.x + sa * b.y, ca * b.y - sa * b.x) + BOAT);
    o = vec4(c * texture(wear, p / vec2(3840., 2160.)).r + texture(bare, p / vec2(3840., 2160.)).rgb, 1.);
}""")
press["tongues"].write(np.array(tongues, "f4").tobytes())
press["rows"].write(np.array(rows, "f4").tobytes())
finish = studio.program("in vec2 at; out vec4 o; uniform sampler2D light; void main() { o = vec4(texture(light, at).rgb / 4., 1.); }")
total, ctx = studio.target(studio.W, studio.H), studio.ctx


def pull(T):
    total.clear()
    ctx.blend_func = ctx.ONE, ctx.ONE
    for u, v in ((-3, -1), (1, -3), (3, 1), (-1, 3)):
        ctx.enable(ctx.BLEND)
        studio.draw(press, total, textures, nudge=(u / 8 / studio.W, v / 8 / studio.H))
        ctx.disable(ctx.BLEND)
    studio.draw(finish, studio.last, {"light": total.color_attachments[0]})


studio.film(pull, grain=0)
