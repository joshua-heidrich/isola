#!/usr/bin/env python3
"""isola: the evening of the logo - a huge sun sinks into the sea, the moon
above it, its reflection in three bands - with everything reduced to its shape.
The same evening as a photograph, and in a storm, is sea.py.

Usage: evening.py <out> [--still] ... The loop of the repository: --crf 18
(every step shows).
"""
import math
import sys
from pathlib import Path

import moderngl
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from live import Studio, lin, ramp, vec      # noqa: E402

studio = Studio(__doc__)
studio.parser.add_argument("--passes", type=int, default=32, help="how often the still is drawn, for smooth edges; a third of it in motion")
args = studio.start()
W, H, ctx = studio.W, studio.H, studio.ctx
rng = np.random.default_rng(11)

# The view: x to the right, y into the picture, z up, the eye at (0, 0, EYE).
# (u, v) are slopes from the eye; one unit of the logo is 1/1400.
VIEW = f"""
const float EYE = .5, LOGO = 1. / 1400., FOCAL = 50. / 36., ASPECT = {W / H:.6f};
const vec2 CENTER = vec2(.665, .60);          // the sun's middle and the horizon in the picture
const float DROP = 0., SUN = 108.0 * LOGO;     // how far the sun has sunk, its size
vec2 slope(vec2 at) {{ return vec2((at.x - CENTER.x) / FOCAL, (CENTER.y - at.y) / FOCAL / ASPECT); }}
vec2 screen(vec2 uv) {{ return vec2(CENTER.x + FOCAL * uv.x, CENTER.y - FOCAL * ASPECT * uv.y); }}
// Where a direction is on the map of the sky: around, and up from the horizon
vec2 chart(vec3 d) {{ float az = atan(d.x, abs(d.y)); return vec2(az / PI + .5, sqrt(asin(clamp(d.z / length(d), 0., 1.)) / (PI / 2.))); }}
vec3 unchart(vec2 c) {{ float az = (c.x - .5) * PI, el = c.y * c.y * PI / 2.; return vec3(sin(az) * cos(el), cos(az) * cos(el), sin(el)); }}
"""

# ==== Sky ====

STARS = """
// Stars: a grid of cells, a few of them carry one
float stars(vec2 uv, float px, float amount) {
    float sum = 0.;
    for (int k = 0; k < 3; k++) {
        float scale = vec3(26., 62., 120.)[k];
        vec2 p = uv * scale + 7.3 * float(k), c = floor(p);
        float a = rnd(vec3(c, 1. + k)), b = rnd(vec3(c, 11. + k)), e = rnd(vec3(c, 21. + k));
        if (e > vec3(.62, .58, .60)[k] * amount) continue;
        vec2 q = (p - c - .15 - .7 * vec2(a, b)) / scale / px;
        float mag = pow(rnd(vec3(c, 31. + k)), 2.5) * vec3(1.6, .75, .38)[k] + .10;
        float blink = 1. + .32 * turn(floor(3. + 9. * a), 6.28 * b) * turn(floor(1. + 5. * b), 6.28 * e);
        sum += mag * blink * exp(-dot(q, q) / (1.1 + 1.0 * mag));
    }
    return sum;
}
"""
MOON = f"""
// Far behind the air: its dark side is the sky itself. In units of the logo.
vec3 moon(vec3 sky, vec2 uv, float height, float size, float strength) {{
    vec2 p = (uv / LOGO - vec2(0., height)) / size;
    float r2 = dot(p, p), front = sqrt(max(1. - r2, 0.));
    float seas = soft(noise(vec3(p.x + 4.3, p.y * .9 + 1.7, front + 6.1), 1.15, 5, .56), .36, .62), px = 2.2 / size / 3.81 * {3840 / W:.4f};
    float light = soft(sqrt(r2), 1. + px * .5, 1. - px * .5) * soft(p.y, 1.25, -.45) * (.62 + .38 * seas) * strength;
    return mix(sky, {vec(lin('#fff0da', 1.25))}, sat(max(light, .045 * exp(-.16 * r2))));
}}
"""
SKY = STARS + MOON + ramp("clear", [(0.0, "#ffa6a0"), (0.13, "#d97a9c"), (0.25, "#7f4f8c"), (0.38, "#40346f"), (0.52, "#1c1f45"), (0.72, "#0b0e20")]) \
    + ramp("tint", [(0.0, "#ffb7a0"), (0.10, "#e58aa0"), (0.22, "#8c5f9c")]) \
    + ramp("disc", [(0.0, "#a06be0"), (0.10, "#b872d0"), (0.32, "#ff7f86"), (0.62, "#ffa983"), (1.0, "#ffe0b0")]) + """
float veils(vec2 uv, float go) {
    float u = uv.x - go * .05, v = uv.y;
    float drift = v + (noise(vec3(u, v, 4.), 3., 2, .5) - .5) * .05;
    return noise(vec3(u * 1.7, drift * 26., go * .5), 1., 5, .52) * .75 + noise(vec3(u * .9, drift * 9., 7. + go * .4), 1., 2, .5) * .25;
}
vec3 sky(vec3 d, bool eye) {
    float z = abs(d.z), near = pow(max(d.y, 0.), 45.); vec2 uv = d.xz / max(d.y, .01);
    vec3 c = clear(sqrt(z));
    if (eye) c = moon(c, uv, 188., 13.5, .80);
    float w = later(), veil = join(veils(uv, T), veils(uv, T - 1.), w);
    float where = soft(uv.y, .015, .07) * soft(uv.y, .27, .13) * soft(d.y, 0., .2);
    c = mix(c, tint(z), sat(soft(veil, .50, .72) * where * (.34 + .5 * near)));
    if (eye) c += .75 * vec3(1.0, .96, 1.1) * stars(uv, 2.9e-4, .36) * soft(uv.y, .15, .24) * (1. - .8 * soft(length(uv / LOGO - vec2(0., 188.)), 40., 13.));
    return c * (.50 + .55 * near);
}
"""

SUNLIGHT = """
// The sun: (color, cover) at a place of the view; px: size of a pixel there
vec4 sun(vec2 uv, float px) {
    float r = length(vec2(uv.x, uv.y + DROP)), h = uv.y / (SUN - DROP);
    vec3 c = disc(h);
    return vec4(c * 1.12, soft(r, SUN + px, SUN - px)); }"""

chart = studio.program(VIEW + SKY + SUNLIGHT + """in vec2 at; out vec4 o; void main() { o = vec4(sky(unchart(at), false), 1.); }""")
backdrop = studio.program(VIEW + SKY + SUNLIGHT + """in vec2 at; out vec4 o;
void main() {
    vec2 uv = slope(at); vec3 c = sky(normalize(vec3(uv.x, 1., uv.y)), true);
    vec4 s = sun(uv, .6 / 5333. * 3840. / """ + str(W) + """.); o = vec4(mix(c, s.rgb, s.a), 1.); }""")

# ==== Sea ====

# The sun's reflection: middle below the horizon, width, height and strength
BANDS = [(36, 256, 24, 1.0), (78, 180, 22, 0.85), (120, 96, 20, 0.7)]
MIRROR = """
uniform sampler2D chartMap;
vec3 mirrored(vec3 d, float rough) { return textureLod(chartMap, chart(d), log2(1. + rough * 220.)).rgb; }
vec3 horizon(float u) { return textureLod(chartMap, chart(vec3(u, 1., .012)), 5.5).rgb; }
"""

water = studio.program(VIEW + MIRROR + """
in vec2 at; out vec4 o; uniform vec2 nudge; uniform vec3 dice; uniform sampler2D skyMap;
""" + ramp("light", [(0.10, "#b06fd8"), (0.35, "#f07f96"), (0.62, "#ff9f86"), (0.95, "#ffd3a4")]) + """
// Each a few flat hills that run out into the water: middle, distance; offset, width, height
const vec2 GROUPS[4] = vec2[](vec2(-150., 534.), vec2(-46., 134.), vec2(-37., 224.), vec2(31., 179.));
const vec3 HILLS[12] = vec3[](vec3(0., 17., 6.2), vec3(26., 24., 4.), vec3(-24., 18., 4.4), vec3(0., 6.2, 3.1), vec3(5.2, 6., 1.7), vec3(-5.5, 4.5, 1.2),
                              vec3(0., 5., 2.4), vec3(-4.6, 5., 1.3), vec3(58., 26., 2.4), vec3(0., 4.2, 2.2), vec3(4.4, 5.2, 1.2), vec3(0., 1., 0.));
const vec3 TINTS[4] = vec3[](""" + ", ".join(vec(lin(c)) for c in ("#8f5f8e", "#3d2c64", "#67437c", "#50366f")) + """);
// The hills a ray meets, over what lies behind them
vec3 hills(vec3 c, vec3 from, vec3 d, float until) {
    for (int q = 0; q < 4; q++) {
        int g = int[](0, 2, 3, 1)[q];
        for (int k = 0; k < 3; k++) {
            int i = g * 3 + k; vec3 h = HILLS[i]; vec2 m = GROUPS[g];
            if (i == 8) m = GROUPS[0];                       // the long one belongs to the far group
            float y = m.y + .2 * h.x, t = (y - from.y) / d.y; if (t < 0. || y > until) continue;
            vec3 p = from + d * t; float s = abs(p.x - m.x - h.x) / (1.5 * h.y);
            if (s > 1.) continue;
            float top = h.z * (cos(PI * s) + 1.) / 2., px = y / 9000.;
            vec3 tone = mix(""" + vec(lin("#7d5080")) + """, i == 8 ? TINTS[0] : TINTS[g], sat(p.z / 3. / .45)) * .62;
            c = mix(c, tone, soft(p.z, top + px, top - px) * step(-.02, p.z));
        }
    }
    return c;
}
float evolve(vec3 p, float scale, int detail, float rough, vec2 wind, float change) {
    return join(noise(p + vec3(wind * T, change * T), scale, detail, rough), noise(p + vec3(wind * (T - 1.), change * (T - 1.)), scale, detail, rough), later());
}
float swell(vec2 p) { return evolve(vec3(p * vec2(.55, 1.5), 0.), 1.6, 3, .45, vec2(.15, .9), 1.1); }
void main() {
    vec2 uv = slope(at + nudge); vec3 eye = vec3(0., 0., EYE), d = vec3(uv.x, 1., uv.y);
    if (uv.y >= 0.) { o = vec4(hills(texture(skyMap, at).rgb, eye, d, 1e9), 1.); return; }
    float gap = EYE / -uv.y; vec3 p = vec3(uv.x * gap, gap, 0.);
    float e = .02 + gap * .0015, h = swell(p.xy);
    vec2 grad = vec2(swell(p.xy + vec2(e, 0.)) - h, swell(p.xy + vec2(0., e)) - h) / e * .0045;
    grad += (dice.xy - .5) * .035;                           // not quite smooth
    vec3 n = normalize(vec3(-grad, 1.)), v = normalize(d), r = reflect(v, n); r.z = abs(r.z);
    float f = .034 + .966 * pow(1. - max(dot(-v, n), 0.), 5.);
    vec3 c = hills(mirrored(r, .05), p, vec3(r.x, max(r.y, .001), r.z), 1e9) * f + """ + vec(lin("#0a0c22", 0.5)) + """ * (1. - f);
    // The sun lies on it in three bands, their ends frayed into long streaks
    float sx = uv.x / LOGO, sy = -uv.y / LOGO;
    vec3 flat_ = vec3(sx * .012, sy * .55, 0.);
    float lng = evolve(flat_, 1., 2, .5, vec2(0., -.8), .9), fine = evolve(flat_, 3.2, 3, .6, vec2(0., -.4), .55);
    float a = sx + (lng - .5) * 90. + (fine - .5) * 46., b = sy + (fine - .5) * 9., mask = 0.;
    """ + "".join(f"{{ vec2 q = vec2(max(abs(a) - {w / 2 - t / 2:.2f}, 0.), b - {m:.1f}); mask = max(mask, soft(length(q) - {t / 2:.1f}, 2.6, -2.6) * {k}); }}\n" for m, w, t, k in BANDS) + """
    c = mix(c, light(b / 140.), sat(mask * (.62 + .42 * soft(fine, .40, .62))));
    o = vec4(hills(c, eye, d, gap), 1.);                     // what stands nearer than this water
}""")

# ==== The lens and the eye: light spreads, bright things saturate ====

FLOOR, SPREAD = 0.55, ((0.006, 0.10), (0.025, 0.22), (0.09, 0.38))
bright = studio.program(f"in vec2 at; out vec4 o; uniform sampler2D light; uniform float share; void main() {{ o = max(texture(light, at) * share - {FLOOR}, 0.); }}")
smear = studio.program("""in vec2 at; out vec4 o; uniform sampler2D light; uniform vec2 along; uniform float sigma, level;
void main() { vec4 c = vec4(0.); float n = 0.; for (int i = -18; i <= 18; i++) { float w = exp(-.5 * i * i / sigma / sigma); c += w * textureLod(light, at + along * i, level); n += w; } o = c / n; }""")
develop = studio.program(VIEW + """in vec2 at; out vec4 o; uniform sampler2D light, near, wide, far; uniform float share;
void main() {
    vec3 c = texture(light, at).rgb * share;
    c += texture(near, at).rgb * """ + str(SPREAD[0][1]) + " + texture(wide, at).rgb * " + str(SPREAD[1][1]) + " + texture(far, at).rgb * " + str(SPREAD[2][1]) + """;
    const float KNEE = .7;
    c = mix(max(c, 0.), KNEE + (1. - KNEE) * tanh((c - KNEE) / (1.5 * (1. - KNEE))), step(KNEE, c));
    o = vec4(mix(12.92 * c, 1.055 * pow(max(c, 1e-9), vec3(1. / 2.4)) - .055, step(.0031308, c)), 1.);
}""")

skyFrame, map_ = studio.target(W, H), studio.target(2560, 1280, mips=True)
once, total = studio.target(W, H, depth=True), studio.target(W, H, "f4")
glare = studio.target(W, H, mips=True)
haloes = [(studio.target(W // f, H // f), studio.target(W // f, H // f), f, sigma * W / f, amount) for f, (sigma, amount) in zip((4, 16, 64), SPREAD)]
copy = studio.program("in vec2 at; out vec4 o; uniform sampler2D light; void main() { o = texture(light, at); }")


def halton(i, base):
    f, r = 1.0, 0.0
    while i:
        f /= base
        r += f * (i % base)
        i //= base
    return r


def paint(T):
    studio.draw(backdrop, skyFrame)
    studio.draw(chart, map_)
    map_.color_attachments[0].build_mipmaps()
    sky_, mirror = {"light": skyFrame.color_attachments[0], "skyMap": skyFrame.color_attachments[0]}, {"chartMap": map_.color_attachments[0]}
    total.clear()
    passes = max(args.passes // 3, 1) if studio.filming else args.passes
    for i in range(passes):
        nudge = tuple((halton(i + 1, b) - 0.5) * 1.3 / size for b, size in ((2, W), (3, H)))
        studio.draw(water, once, {**sky_, **mirror}, nudge=nudge, dice=(halton(i + 1, 5), halton(i + 1, 7), 0.0))
        ctx.enable(moderngl.BLEND)
        ctx.blend_func = moderngl.ONE, moderngl.ONE
        studio.draw(copy, total, {"light": once.color_attachments[0]})
        ctx.disable(moderngl.BLEND)
    light = {"light": total.color_attachments[0]}
    studio.draw(bright, glare, light, share=1 / passes)
    glare.color_attachments[0].build_mipmaps()
    for a, b, f, sigma, _ in haloes:
        studio.draw(smear, a, {"light": glare.color_attachments[0]}, along=(1 / a.width, 0.0), sigma=sigma, level=math.log2(f))
        studio.draw(smear, b, {"light": a.color_attachments[0]}, along=(0.0, 1 / b.height), sigma=sigma, level=0.0)
    studio.draw(develop, studio.last, {**light, "near": haloes[0][1].color_attachments[0], "wide": haloes[1][1].color_attachments[0], "far": haloes[2][1].color_attachments[0]},
                share=1 / passes)


studio.film(paint)
