#!/usr/bin/env python3
"""The evening of the logo at a real coast, with light as it would be:

  isola-real   after sunset: broken clouds lit from below, stars, a moon,
               villages that light up, a boat on its way home
  isola-storm  the same coast in a thunderstorm
  isola-metropolis  the island in some decades: towers with gardens under a
               full moon, a maglev on its bridge, traffic in the air

The clouds are a volume that is marched through, with the setting sun, the sky
and the lightning scattering inside it; the sea is a spectrum of waves (FFT)
that steepen, break and leave foam behind.

Usage: sea.py <real|storm|metropolis> <out> --plates <directory> [--still] [--at 0..1] ...
The land comes from coast.py and city.py (Blender) and lies in <directory>. The loops of
the repository: --crf 29.
"""
import math
import sys
from pathlib import Path

import moderngl
import numpy as np
import scipy.fft as fft
from scipy.special import gammaln

sys.path.insert(0, str(Path(__file__).parent))
from live import GLSL, Studio, vec      # noqa: E402

studio = Studio(__doc__, scenes=("real", "storm", "metropolis"))
studio.parser.add_argument("--plates", default=".")
studio.parser.add_argument("--passes", type=int, default=24, help="how often the still is drawn, for smooth edges; a third of it in motion")
args = studio.start()
W, H, ctx = studio.W, studio.H, studio.ctx
DUSK, CITY = args.scene != "storm", args.scene == "metropolis"      # the city has its evening too, a later one
rng = np.random.default_rng(11)

# The view: x to the right, y into the picture, z up. (u, v) are slopes from
# the eye. Lengths are km in the sky, meters on the sea; the plates of the
# coast were made in units of 20 m.
VIEW = ("#define DUSK\n" if DUSK else "") + ("#define METROPOLIS\n" if CITY else "") + f"""
const float EYE = 10., LOGO = 1. / 1400., FOCAL = 50. / 36., ASPECT = {W / H:.6f};
const vec2 CENTER = vec2(.665, .60);          // the sun and the horizon in the picture
const float DROP = 38. * LOGO, SUN = 104. * LOGO;     // how far the sun has sunk, its size
vec2 slope(vec2 at) {{ return vec2((at.x - CENTER.x) / FOCAL, (CENTER.y - at.y) / FOCAL / ASPECT); }}
vec2 screen(vec2 uv) {{ return vec2(CENTER.x + FOCAL * uv.x, CENTER.y - FOCAL * ASPECT * uv.y); }}
// Where a direction is on the map of the sky: all around, and up from the horizon
vec2 chart(vec3 d) {{ return vec2(atan(d.x, d.y) / (2. * PI) + .5, sqrt(asin(clamp(d.z / length(d), 0., 1.)) / (PI / 2.))); }}
vec3 unchart(vec2 c) {{ float az = (c.x - .5) * 2. * PI, el = c.y * c.y * PI / 2.; return vec3(sin(az) * cos(el), cos(az) * cos(el), sin(el)); }}
"""

# ==== Noise that tiles: billows, and the small stuff that frays them ====

VOLUME = "#version 430\n" + """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(rgba8, binding = 0) uniform writeonly image3D cells;
uniform int size, kind;
uvec3 scramble(uvec3 v) { v = v * 1664525u + 1013904223u; v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y; v ^= v >> 16u; v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y; return v; }
vec3 dice(ivec3 c, int n, int seed) { ivec3 q = ((c % n) + n) % n; return vec3(scramble(uvec3(q) + uvec3(seed * 131, seed * 17, seed * 71))) / 4294967295.; }
float worley(vec3 p, int n, int seed) {
    vec3 q = p * n; ivec3 c = ivec3(floor(q)); vec3 f = q - vec3(c); float near = 9.;
    for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
        vec3 d = vec3(x, y, z) + dice(c + ivec3(x, y, z), n, seed) - f; near = min(near, dot(d, d));
    }
    return 1. - clamp(sqrt(near), 0., 1.);
}
float perlin(vec3 p, int n, int seed) {
    vec3 q = p * n; ivec3 c = ivec3(floor(q)); vec3 f = q - vec3(c), s = f * f * f * (f * (f * 6. - 15.) + 10.); float v[8];
    for (int i = 0; i < 8; i++) { ivec3 o = ivec3(i & 1, (i >> 1) & 1, i >> 2); v[i] = dot(normalize(dice(c + o, n, seed) * 2. - 1.), f - vec3(o)); }
    return mix(mix(mix(v[0], v[1], s.x), mix(v[2], v[3], s.x), s.y), mix(mix(v[4], v[5], s.x), mix(v[6], v[7], s.x), s.y), s.z);
}
float billow(vec3 p, int n, int seed) { return worley(p, n, seed) * .625 + worley(p, n * 2, seed + 1) * .25 + worley(p, n * 4, seed + 2) * .125; }
float remap(float v, float a, float b, float c, float d) { return c + (v - a) / (b - a) * (d - c); }
void main() {
    vec3 p = (vec3(gl_GlobalInvocationID) + .5) / float(size); vec4 o;
    if (kind == 0) {
        float s = 0., a = 1.; for (int i = 0; i < 6; i++) { s += a * perlin(p, 4 << i, 40 + i); a *= .55; }
        float soft_ = clamp(s * .62 + .5, 0., 1.), w = billow(p, 4, 3);
        o = vec4(clamp(remap(soft_, 0., 1., w, 1.), 0., 1.), billow(p, 6, 11), billow(p, 12, 17), soft_);
    } else o = vec4(billow(p, 3, 23), billow(p, 6, 29), billow(p, 11, 31), .5 + .5 * clamp(perlin(p, 5, 60) * 1.4 + perlin(p, 11, 61) * .7, -1., 1.));
    imageStore(cells, ivec3(gl_GlobalInvocationID), o);
}"""


def volume(size, kind):
    t = ctx.texture3d((size,) * 3, 4)
    p = ctx.compute_shader(VOLUME)
    p["size"], p["kind"] = size, kind
    t.bind_to_image(0, read=False, write=True)
    p.run(*[size // 8] * 3)
    ctx.finish()
    t.filter = moderngl.LINEAR, moderngl.LINEAR
    return t


billows, frays = volume(128, 0), volume(64, 1)

# ==== Sky ====

if DUSK:
    AIR, GLOOM, SUNGAIN, STARLIGHT = (0.62, 0.55, 0.60), (1.0, 1.0, 1.0), 3.4 if CITY else 9.0, 0.42 if CITY else 1.25
else:
    AIR, GLOOM, SUNGAIN, STARLIGHT = (0.26, 0.22, 0.25), (1.6, 2.35, 2.75), 22.0, 0.0

# Four strikes a loop, two of them to be seen: when, how bright, and where (km)
STRIKES = ((0.0, 1.0, (1.95, 15.5, 1.25)), (0.335, 0.55, (-6.2, 15.0, 1.5)), (0.615, 0.8, (-1.05, 19.0, 1.35)), (0.80, 0.45, (3.4, 14.0, 1.6)))

SKY = f"const vec3 WHERE[4] = vec3[]({', '.join(vec(w) for _, _, w in STRIKES)}); const vec3 AIR = {vec(AIR)}; const float STARLIGHT = {STARLIGHT:.3f}, STARPX = {max(1.0 / W, 2.6e-4) * 0.9:.8f};" + """
uniform vec4 strikes;          // light of each strike now
uniform sampler3D billows, frays;
const float EARTH = 6371.;
const vec3 SUNWARD = normalize(vec3(0., 1., -.016));      // where the light on the clouds comes from: it rakes them from below
#ifdef DUSK
const float REACH = 120., SUNUP = -.030;
#else
const float REACH = 70., SUNUP = .040;
#endif

float remap(float v, float a, float b, float c, float d) { return c + (v - a) / (b - a) * (d - c); }

// ---- The air: Rayleigh, haze and ozone, the sun just above the horizon ----
const vec3 RAY = vec3(5.8e-3, 13.5e-3, 33.1e-3), OZONE = vec3(.65e-3, 1.88e-3, .085e-3); const float MIE = 9e-3;
vec3 depthTo(vec3 p, vec3 d) {          // what light from outside loses on its way to p
    float b = dot(p, d), c = dot(p, p) - (EARTH + 90.) * (EARTH + 90.), far = -b + sqrt(max(b * b - c, 0.)); vec3 sum = vec3(0.);
    float last = 0.;
    for (int i = 1; i <= 14; i++) {
        float t = far * pow(float(i) / 14., 2.2), h = max(length(p + d * (t + last) * .5) - EARTH, 0.), dt = t - last; last = t;
        sum += dt * (RAY * exp(-h / 8.) + MIE * 1.1 * exp(-h / 1.2) + OZONE * max(0., 1. - abs(h - 25.) / 15.));
    }
    return sum;
}
vec3 sunlight(float height, float up) { return exp(-depthTo(vec3(0., 0., EARTH + max(height, .01)), normalize(vec3(0., 1., up)))); }
float mie(float c, float g) { return (1. - g * g) / (4. * PI * pow(1. + g * g - 2. * g * c, 1.5)); }
vec3 air(vec3 d) {
    vec3 o = vec3(0., 0., EARTH + .01), s = normalize(vec3(0., 1., SUNUP)), sum = vec3(0.), lost = vec3(0.);
    d = normalize(vec3(d.xy, max(d.z, .002)));
    float b = dot(o, d), far = -b + sqrt(b * b - dot(o, o) + (EARTH + 90.) * (EARTH + 90.)), last = 0., c = dot(d, s);
    for (int i = 1; i <= 28; i++) {
        float t = far * pow(float(i) / 28., 2.5), dt = t - last; vec3 p = o + d * (t + last) * .5; last = t;
        float h = length(p) - EARTH, r = exp(-h / 8.), m = exp(-h / 1.2);
        vec3 step_ = dt * (RAY * r + MIE * 1.1 * m + OZONE * max(0., 1. - abs(h - 25.) / 15.));
        vec3 in_ = exp(-lost - .5 * step_ - depthTo(p, s));
        sum += dt * in_ * (RAY * r * (.0597 * (1. + c * c) + .03) + MIE * m * (mie(c, .76) + .02)); lost += step_;
    }
    return sum * 22.;
}

// ---- The clouds ----
// Everything drifts, and has to be back at the end: two of it take turns
vec4 pick(sampler3D s, vec3 p, vec3 wind, float lod) {
    float w = later(); vec4 a = textureLod(s, p - wind * T, lod);
    if (w > 0.) { vec4 b = textureLod(s, p - wind * (T - 1.), lod); a = mix(a, b, w) + (mix(a, b, w) - .5) * (1. / sqrt((1. - w) * (1. - w) + w * w) - 1.) * .6; }
    return a;
}
float flat_(vec2 p, float seed) { return textureLod(billows, vec3(p, seed), 0.).a; }
// Smooth between the cells of the texture: heights show every facet
float round_(vec3 p) {
    vec3 q = p * 128. - .5, f = fract(q); f = f * f * (3. - 2. * f);
    return textureLod(billows, (floor(q) + f + .5) / 128., 0.).a;
}
// How much cloud stands over a place, and how high its base is there
#ifdef DUSK
// Two decks: heaps far out over the horizon, and a broken sheet high above that lets the stars through
vec4 weather(vec3 q) {
    vec2 p = q.xy; float a = flat_(p / 47. + .33, .21), b = flat_(p / 17. + .17, .63), c = flat_(p / 5.7, .37);
    if (q.z + dot(p, p) / (2. * EARTH) < 2.4) {
        float cover = clamp((.24 + 1.5 * (a - .5) + 1.0 * (b - .5) + .5 * (c - .5)) * soft(p.y, 30., 48.) * mix(1., soft(abs(p.x / p.y), .04, .20), .8), 0., .66);
        #ifdef METROPOLIS
        cover *= .92;
        #endif
        return vec4(cover, .85 + .25 * (b - .5), .35 + 1.7 * cover * cover, 0.);
    }
    float bands = flat_(vec2(p.x * .35 + p.y * .25, p.y - p.x * .3) / 9., .81);
    float cover = clamp((.27 + 1.6 * (a - .5) + .8 * (b - .5) + .9 * (bands - .5)) * soft(p.y, 14., 34.) * mix(1., soft(abs(p.x / p.y + .01), .03, .20), .55), 0., .62);
    #ifdef METROPOLIS
    cover *= .95;
    #endif
    return vec4(cover, 3.3 + .35 * (b - .5), .30 + .75 * cover, 0.);
}
#else
vec4 weather(vec3 q) {
    vec2 p = q.xy;
    float a = flat_(p / 34. + .13, .21), b = flat_(p / 13. + .57, .63), c = flat_(p / 5.1, .37);
    float sunny = p.y - 20. - 6. * (a - .5) * 2. - 5. * (b - .5) * 2. + .012 * (p.x + 2.) * (p.x + 2.);                       // the storm ends out there
    float open_ = soft(sunny, -1.0, 5.5) * soft(abs(p.x + 1.5), 24., 8.);
    float cover = clamp(.80 + .55 * (a - .5) + .40 * (b - .5), 0., 1.) * (1. - open_) + open_ * clamp(.30 + 1.1 * (b - .5) + .5 * (c - .5), 0., .55);
    float base = 1.10 + .60 * (b - .5) + .45 * (c - .5) - .22 * soft(abs(sunny + 2.), 4., 0.) + .35 * open_;
    float tall = mix(1.1, 4.2, soft(cover, .45, .95)) * mix(1., .30, open_);
    float wet = soft(cover + .7 * (c - .5) + .5 * (b - .5), .74, 1.02) * (1. - open_);
    return vec4(cover, base, tall, wet);
}
#endif
float height(vec3 p) { return p.z + dot(p.xy, p.xy) / (2. * EARTH); }
float cloud(vec3 p, vec4 w, bool fine) {
    vec3 wind = vec3(.42, -.16, .02);
    float z = height(p);
    // The base bulges downwards in lumps
    float hang = (round_(vec3(p.xy, z * .5) / 9.3 + .4) - .5) * .75 + (textureLod(billows, vec3(p.xy, z) / 3.3, 0.).g - .4) * .20;
    float lift_ = z - w.y + hang, h = lift_ / w.z, d = 0.;
    if (lift_ > -.12 && h < 1.) {
        vec4 n = pick(billows, vec3(p.xy, z * 1.25) / 8.7, wind / 8.7, 0.);
        float shape = remap(n.r, (n.g * .65 + n.b * .35) * .62 - .62 + .30, 1., 0., 1.);
        float body = soft(lift_, -.12, .16) * soft(h, 1., .45);
        d = clamp(remap(shape * body, 1. - w.x, 1., 0., 1.), 0., 1.) * w.x;
    }
    // Torn scraps under the base
    #ifndef DUSK
    if (z > .28 && z < 1.05) {
        vec4 n = pick(billows, vec3(p.xy, z * 1.7) / 3.9 + .31, wind * 1.5 / 3.9, 0.);
        float s = soft(z, .28, .62) * soft(z, 1.05, .74) * soft(w.x, .25, .8);
        d = max(d, .55 * clamp(remap(n.r * s, .66, 1., 0., 1.), 0., 1.));
    }
    #endif
    if (d <= 0. || !fine) return d;
    vec4 e = pick(frays, vec3(p.xy, z) / 1.23 + .06 * (textureLod(frays, p / 2.9, 0.).agb - .5), vec3(.16, -.10, .30) / 1.23, 0.);
    float f = e.r * .5 + e.g * .3 + e.b * .2, up = soft(lift_, .05, .7);
    vec4 e2 = textureLod(frays, p / .37 + e.rgb * .12, 0.);
    f = mix(f, e2.r * .6 + e2.g * .4, .28); f = mix(1. - f, f, up);        // wisps below, cauliflower above
    return clamp(remap(d, f * .62, 1., 0., 1.) * 1.5, 0., 1.);
}
const float THICK = 26.;       // per km, in the densest cloud
float shade(vec3 p, vec3 to, float reach, int n) {
    float sum = 0., last = 0.;
    for (int i = 1; i <= n; i++) { float t = reach * pow(float(i) / float(n), 2.), dt = t - last; vec3 q = p + to * (t + last) * .5; last = t; vec4 w = weather(q); sum += dt * cloud(q, w, i < 4); }
    return sum * THICK;
}
float falling(vec3 p, vec4 w) {         // rain under the base, in curtains that the wind drags along
    float z = height(p); if (z > w.y + .2 || w.w <= 0.) return 0.;
    vec2 q = p.xy + vec2(.32, .1) * (w.y - z);
    float n = flat_(q / 2.6 + vec2(.2, .7), .11 + .02 * z), m = flat_(q / .9, .47 + .02 * z);
    return w.w * soft(n * .7 + m * .3, .36, .66) * soft(z, w.y + .2, w.y - .1);
}
#ifdef DUSK
// The sun is under the horizon for the air, and what is left of the day comes
// from high up: blue, and it has crossed the air more than once
vec3 evening(vec3 d) {
    float up = max(normalize(d).z, 0.), near = pow(max(normalize(d).y, 0.), 6.);
    #ifdef METROPOLIS
    // Half an hour later: a last band of orange, rose above it, then the blue hour
    return vec3(.95, .34, .115) * exp(-up * 24.) * (.25 + .75 * near) + vec3(.30, .085, .125) * exp(-pow((up - .035) / .060, 2.)) * (.35 + .65 * near)
         + vec3(.026, .098, .205) * exp(-up * 3.4) * soft(up, -.12, .13) * (.45 + .55 * near) + vec3(.010, .024, .078);
    #endif
    vec3 low = air(normalize(d)); low = mix(vec3(dot(low, vec3(.3, .5, .2))), low, .92) * AIR;
    return low * mix(vec3(1.), vec3(.55, .42, .75), soft(up, .02, .20)) * exp(-up * 7.) + vec3(.020, .046, .130) * (.35 + .65 * near) * exp(-up * 2.2) * soft(up, -.10, .10) + vec3(.16, .035, .085) * exp(-pow((up - .055) / .055, 2.)) * (.4 + .6 * near);
}
#endif
struct Light { vec3 seen; float left, atBolt; };
uniform vec3 sunColor, skyColor, seaColor;
#ifdef DUSK
// What reaches a place of the sun: the nearer, the longer its way through the air was
vec3 sunAt(vec3 p) { float far = max(75. - p.y, 0.); return sunColor * vec3(1., .80, .95) * exp(-far * vec3(.012, .021, .020)); }
#else
// What reaches a place of the sun: it comes in from the edge of the storm, through rain and haze
vec3 sunAt(vec3 p) { float far = max(23. - p.y, 0.); return sunColor * .55 * exp(-far * vec3(.135, .165, .21)); }
#endif
Light through(vec3 d, float dither, int count) {
    Light o; o.seen = vec3(0.); o.left = 1.; o.atBolt = 1.;
    float c = dot(d, normalize(vec3(0., 1., -.01))), t = .2 + .1 * dither; int calm = 9; bool inside = false;
    for (int i = 0; i < count && o.left > .004 && t < REACH; i++) {
        // Long steps through the air, short ones once there is cloud
        #ifdef DUSK
        float dt = inside ? clamp(.0032 * t, .022, .13) : clamp(.012 * t, .07, .8);
        #else
        float dt = inside ? clamp(.0085 * t, .022, .30) : clamp(.022 * t, .07, 1.2);
        #endif
        vec3 p = d * (t + dt * dither) + vec3(0., 0., .01); float z = height(p); if (z > 6.) break;
        vec4 w = weather(p);
        if (!inside && cloud(p, w, false) > 0.) { inside = true; calm = 0; t = max(t - dt * .9, .2); continue; }
        if (t < WHERE[0].y) o.atBolt = o.left;
        t += dt;
        float cl = cloud(p, w, true) * THICK, rain = falling(p, w) * .32, haze = .0065 * exp(-z / .7) + .0012;
        #ifdef DUSK
        cl *= .55 * soft(d.z, .003, .016); haze = .0035 * exp(-z / .8) + .0004;
        #endif
        float all = cl + rain + haze;
        if (inside) { calm = cl > 0. ? 0 : calm + 1; if (calm > 7) inside = false; }
        float shadow = shade(p, SUNWARD, cl > 0. ? 4.5 : 9., cl > 0. ? 7 : 5);
        vec3 sun = sunAt(p), lit = vec3(0.);
        if (cl > 0.) {
            // Light that is scattered many times goes further and forgets where it came from
            float a = 1., b = 1., g = 1.;
            for (int k = 0; k < 4; k++) { lit += sun * a * exp(-shadow * b) * mix(mie(c, .80 * g), mie(c, -.25 * g), .35) * 4. * PI; a *= .50; b *= .30; g *= .55; }
            float h = clamp((z - w.y) / w.z, 0., 1.), over_ = cloud(p + vec3(0., 0., .10), w, true) * .10 + cloud(p + vec3(0., 0., .38), w, false) * .38;
            lit = lit * .20 + skyColor * (.16 + .84 * exp(-over_ * THICK * .25)) * mix(.40, 1., h) * 3.2 / (1. + .16 * THICK * w.x * w.x * w.z * .5) + seaColor * exp(-h * 5.);
            lit *= cl;
        }
        lit += (haze + rain) * (sun * exp(-shadow * .8) * (mie(c, .70) * .55 + .035) + skyColor * .5);
        for (int k = 0; k < 4; k++) if (strikes[k] > .002) {
            vec3 q = p - WHERE[k]; q.z *= .75; float r2 = dot(q, q);
            lit += (cl + .5 * rain + haze) * strikes[k] * vec3(.62, .70, 1.) * (11. * exp(-sqrt(r2) * (.42 + .03 * cl)) / (r2 + .25) + .03);
        }
        float keep = exp(-all * dt); o.seen += o.left * lit / max(all, 1e-5) * (1. - keep); o.left *= keep;
    }
    return o;
}
// The sun itself, a size larger than life as in the logo
vec4 sun(vec2 uv, float px) {
    #ifdef METROPOLIS
    return vec4(0.);
    #endif
    float r = length(vec2(uv.x, uv.y + DROP)) / SUN, h = clamp(uv.y / (SUN - DROP), 0., 1.);
    #ifdef DUSK
    // Haze lies in bands before it
    float bands = noise(vec3(uv.x * 3.2, uv.y * 95., 3.), 1., 5, .55);
    return vec4(mix(vec3(1.9, .15, .03), vec3(6.6, 2.35, .36), pow(h, .85)) * (1. - .45 * soft(bands, .48, .66) * soft(h, .95, .1)) * (.70 + .30 * sqrt(max(1. - r * r, 0.))), soft(r, 1. + px, 1. - px));
    #endif
    return vec4(mix(vec3(10., 1.5, .12), vec3(23., 7.6, 1.5), pow(h, .9)) * (.55 + .45 * sqrt(max(1. - r * r, 0.))), soft(r, 1. + px, 1. - px));
}
"""
BOLT = f"const float PIXEL = {0.40 / W:.8f};" + """
uniform int boltCount; uniform vec4 bolts[260]; uniform vec2 boltLook[260];        // from, to; width, which strike
vec3 bolt(vec2 uv) {
    vec3 sum = vec3(0.);
    for (int i = 0; i < boltCount; i++) {
        float s = strikes[int(boltLook[i].y)]; if (s < .003) continue;
        vec2 a = bolts[i].xy, b = bolts[i].zw - a; float t = clamp(dot(uv - a, b) / dot(b, b), 0., 1.), r = length(uv - a - b * t), w = max(boltLook[i].x, PIXEL), thin = boltLook[i].x / w;
        sum = max(sum, s * thin * (vec3(26., 28., 36.) * soft(r, w * 1.4, w * .3) + vec3(1.2, 1.4, 2.6) * w / 3e-4 * exp(-r / .0011) + vec3(.10, .12, .24) * w / 3e-4 * exp(-r / .010)));
    }
    return sum;
}
"""
clouds = studio.program(VIEW + SKY + """in vec2 at; layout(location = 0) out vec4 o; layout(location = 1) out vec4 extra;
uniform vec2 nudge; uniform float seed; uniform int whole, count;
void main() {
    vec3 d; if (whole == 1) d = unchart(at); else { vec2 uv = slope(at + nudge); if (uv.y < -.004) { o = vec4(0., 0., 0., 1.); extra = vec4(0.); return; } d = normalize(vec3(uv.x, 1., max(uv.y, 0.))); }
    float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy + 5.588238 * seed, vec2(.06711056, .00583715))));
    Light l = through(d, dither, count); o = vec4(l.seen, l.left); extra = vec4(l.atBolt, 0., 0., 1.);
}""")
# Sky, sun and bolt behind what the clouds let through
STARS = """
// Stars: a grid of cells, a few of them carry one; most are faint, and they are not all of one color
vec3 stars(vec2 uv, float px) {
    vec3 sum = vec3(0.);
    for (int k = 0; k < 4; k++) {
        float scale = vec4(24., 58., 118., 210.)[k];
        vec2 p = uv * scale + 7.3 * float(k), c = floor(p);
        float a = rnd(vec3(c, 1. + k)), b = rnd(vec3(c, 11. + k)), e = rnd(vec3(c, 21. + k)), warm = rnd(vec3(c, 41. + k));
        if (e > vec4(.40, .42, .46, .50)[k]) continue;
        vec2 q = (p - c - .15 - .7 * vec2(a, b)) / scale / px;
        float mag = pow(rnd(vec3(c, 31. + k)), 4.) * vec4(3.2, 1.2, .5, .22)[k] + vec4(.16, .10, .06, .04)[k];
        float blink = 1. + .30 * turn(floor(3. + 9. * a), 6.28 * b) * turn(floor(1. + 5. * b), 6.28 * e);
        sum += mix(vec3(.70, .82, 1.15), vec3(1.15, .92, .70), warm * warm) * mag * blink * exp(-dot(q, q) / (.75 + .5 * mag));
    }
    return sum;
}
#ifdef METROPOLIS
const vec3 MOON = vec3(15., 288., 23.);       // over the highest tower, as the sun is over the hill in the logo
#else
const vec3 MOON = vec3(0., 178., 13.5);
#endif
// Far behind the air: its dark side is the sky itself. In units of the logo.
vec4 moon(vec2 uv, float px) {
    vec2 p = (uv / LOGO - MOON.xy) / MOON.z; float r2 = dot(p, p), front = sqrt(max(1. - r2, 0.));
    float seas = soft(noise(vec3(p.x + 4.3, p.y * .9 + 1.7, front + 6.1), 1.15, 6, .56), .36, .62), rays = noise(vec3(p * 5., front * 5.), 1., 5, .6);
    return vec4(vec3(2.6, 2.25, 1.75) * (.40 + .60 * seas) * (.80 + .40 * rays) * (.55 + .45 * sqrt(front)) * soft(p.y, 1.35, -.5), soft(sqrt(r2), 1. + px, 1. - px));
}
"""
finish = studio.program(VIEW + SKY + BOLT + STARS + """in vec2 at; out vec4 o; uniform sampler2D cloudMap, extraMap; uniform int whole; uniform float sunShare, share;
void main() {
    vec3 d = whole == 1 ? unchart(at) : vec3(slope(at), 0.); if (whole == 0) d = vec3(d.x, 1., d.y);
    vec2 uv = d.xz / max(d.y, .01); vec4 c = texture(cloudMap, at) * share; float open_ = texture(extraMap, at).r * share;
    #ifdef DUSK
    vec3 back = evening(d);
    if (d.y > 0.) {
        vec4 m = moon(uv, whole == 1 ? .5 : .05); float r = length(uv - MOON.xy * LOGO) / LOGO / (MOON.z / 13.5);
        if (whole == 0) back += stars(uv + .013 * uv.y, STARPX) * STARLIGHT * soft(uv.y, .035, .16) * (1. - .85 * soft(r, 55., 13.));
        back = back * (1. - .35 * m.a) + m.rgb * m.a + vec3(.05, .045, .04) * exp(-r / 22.);
    }
    #else
    vec3 back = air(normalize(d)) * vec3(.26, .22, .25);
    #endif
    if (d.y > 0.) { vec4 s = sun(uv, whole == 1 ? .04 : .012); back = mix(back, back * .4 + s.rgb * sunShare, s.a); }
    vec3 all = c.rgb + back * c.a; if (d.y > .05) all += bolt(uv) * open_;
    o = vec4(all, 1.);
}""")


def sunlit():
    """The light the clouds get: the same air that colors the sky has filtered it"""
    from_ = "sunlight(3.4, .004)" if DUSK else "sunlight(1.2, SUNUP)"
    p = studio.program(VIEW + SKY + "in vec2 at; out vec4 o; void main() { o = vec4(gl_FragCoord.x < 1. ? " + from_ + f" * {SUNGAIN:.1f}" + " : gl_FragCoord.x < 2. ? air(normalize(vec3(-.3, -.2, 1.))) : air(normalize(vec3(0., 1., .12))), 1.); }")
    t = studio.target(3, 1, "f4")
    studio.draw(p, t)
    return np.frombuffer(t.read(components=4, dtype="f4"), "f4").reshape(3, 4)[:, :3]


studio.T = 0.0
sunColor, zenith, glow = sunlit()

AMBIENT = (0.034, 0.047, 0.110) if DUSK else tuple(zenith * np.array(GLOOM))
LIGHTS = {"sunColor": tuple(sunColor), "skyColor": AMBIENT, "seaColor": tuple(zenith * 0.12)}

# ==== Sea: a wind sea in three squares that repeat, each a spectrum ====

N = 512
PATCHES = (661.0, 97.0 if DUSK else 661.0 / 7, 14.3)  # their sides in meters; in the storm the second fits the first, for the whitecaps
WIND, FETCH, G = (7.5, 60e3, 9.81) if DUSK else (20.0, 120e3, 9.81)
HIGH = (1.25, 1.5, 0.95) if DUSK else (1.45, 2.3, 1.9)                               # and how much higher than such a wind makes it
HEADING = math.radians(-118)                          # toward the viewer, from the right
STEEP = (1.2, 1.0, 0.9) if DUSK else (1.45, 1.2, 1.0)                             # how far the crests lean together
FRAMES = studio.seconds * studio.fps


def spectrum(i):
    """Heights of a JONSWAP sea for the waves only this square can show"""
    side = PATCHES[i]
    k1 = np.fft.fftfreq(N, side / N) * 2 * math.pi
    kx, ky = np.meshgrid(k1, k1)
    k = np.hypot(kx, ky)
    k[0, 0] = 1
    low = 0 if i == 0 else 2 * math.pi / PATCHES[i] * 6
    high = 2 * math.pi / PATCHES[i + 1] * 6 if i < 2 else math.pi * N / side
    peak = 22 * (G * G / (WIND * FETCH)) ** (1 / 3)
    w = np.sqrt(G * k + 7.4e-5 * k ** 3)
    alpha = 0.076 * (WIND * WIND / (FETCH * G)) ** 0.22
    gamma = 3.3 ** np.exp(-((w - peak) ** 2) / (2 * np.where(w <= peak, 0.07, 0.09) ** 2 * peak ** 2))
    energy = alpha * G * G / w ** 5 * np.exp(-1.25 * (peak / w) ** 4) * gamma * G / (2 * w) / k
    # Around the wind: long waves keep together, short ones run everywhere
    turn = np.arctan2(ky, kx) - HEADING
    s = np.where(w < peak, 6.97 * (w / peak) ** 4.06, 9.77 * np.maximum(w / peak, 1) ** -2.4) + (0.8, 0.35, 0.12)[i]
    norm = np.exp(gammaln(s + 1) - gammaln(s + 0.5)) / (2 * math.sqrt(math.pi))
    if args.scene != "real":
        # Waves against the wind would make the water boil on the spot instead of running
        s = np.maximum(s, (4.0, 1.6, 0.8)[i] if CITY else (5.0, 2.0, 0.9)[i])
        norm = np.exp(gammaln(s + 1) - gammaln(s + 0.5)) / (2 * math.sqrt(math.pi)) * (0.04 + 0.96 / (1 + np.exp(-(np.cos(turn) + 0.05) * 14)))
    energy *= norm * np.abs(np.cos(turn / 2)) ** (2 * s) * np.exp(-(k * 0.004) ** 2)
    energy = np.where((k >= low) & (k < high), energy, 0)
    energy[0, 0] = 0
    beats = w / (2 * math.pi) * studio.seconds
    if args.scene != "real" and i == 0:
        # The loop allows a wave only whole numbers of turns. Instead of
        # changing its speed, the ones that fit anyway carry the energy.
        fits = np.exp(-((beats - np.round(beats)) / 0.10) ** 2)
        energy *= fits * energy.sum() / (energy * fits).sum()
    dice = np.random.default_rng(40 + i)
    h = (dice.normal(size=k.shape) + 1j * dice.normal(size=k.shape)) * np.sqrt(energy) / 2 * 2 * math.pi / side * HIGH[i]
    # Every wave runs a whole number of times per loop
    turns = np.maximum(np.round(w / (2 * math.pi) * studio.seconds), 1) * 2 * math.pi
    return h.astype("c8"), np.conj(np.roll(h[::-1, ::-1], 1, (0, 1))).astype("c8"), kx.astype("f4"), ky.astype("f4"), k.astype("f4"), turns.astype("f4")


SPECTRA = [spectrum(i) for i in range(3)]


def surface(i, T):
    """Height, how far it is pushed sideways, slopes, and where it folds"""
    h0, h1, kx, ky, k, turns = SPECTRA[i]
    e = np.exp(-1j * turns * T).astype("c8")
    h = h0 * e + h1 * np.conj(e)
    st = STEEP[i]
    two = lambda a, b: fft.ifft2(a + 1j * b, workers=4, norm="forward")      # two real fields in one go
    dx, dy = -1j * kx / k * h * st, -1j * ky / k * h * st
    a, b, c, d = two(h, 1j * kx * h), two(1j * ky * h, dx), two(dy, 1j * kx * dx), two(1j * ky * dy, 1j * ky * dx)
    z, zx, zy, x, y, xx, yy, xy = a.real, a.imag, b.real, b.imag, c.real, c.imag, d.real, d.imag
    return x, y, z, zx, zy, xx, yy, xy


def tiled(parts):
    t = ctx.texture((N, N), parts, dtype="f2")
    t.repeat_x = t.repeat_y = True
    t.filter, t.anisotropy = (moderngl.LINEAR_MIPMAP_LINEAR, moderngl.LINEAR), 16.0
    return t


shifts, slopes, foams = [tiled(4) for _ in PATCHES], [tiled(4) for _ in PATCHES], tiled(4)
foam = [np.zeros((N, N), "f4") for _ in PATCHES]
LIFE = (5.0, 1.6)                                     # seconds the foam of a square lives
frame_of_foam = None


def break_(folds, i, dt):
    foam[i] = np.minimum(np.maximum(foam[i] * math.exp(-dt / LIFE[i]), np.clip(((0.60, 0.44)[i] - folds) * (2.2, 1.6)[i], 0, 1)), 1)


def folded(s):
    return (1 + s[5]) * (1 + s[6]) - s[7] ** 2


# In the storm waves break where the big and the middle ones fold the water
# together. Red is what is falling over, green what it leaves behind: foam
# that stays with the water while the waves run through under it.
CAPS, BACK = 2048, 24                                 # texels, seconds of history before the first picture
caps = [studio.target(CAPS, CAPS, mips=True) for _ in range(2)]
for c in caps:
    c.color_attachments[0].repeat_x = c.color_attachments[0].repeat_y = True
    c.color_attachments[0].anisotropy = 16.0
    c.color_attachments[0].build_mipmaps()            # it reads as black without
capping = studio.program("const vec2 SIDE = " + vec(PATCHES[:2]) + """; const float CRISIS = .40; in vec2 at; out vec4 o; uniform sampler2D old, foamMap; uniform float dt;
void main() {
    vec2 px = vec2(1. / textureSize(old, 0).x, 0.);
    vec4 was = textureLod(old, at, 0.), round = (textureLod(old, at + px.xy, 0.) + textureLod(old, at - px.xy, 0.) + textureLod(old, at + px.yx, 0.) + textureLod(old, at - px.yx, 0.)) / 4.;
    was = mix(was, round, min(dt * .9, .5));
    float folds = textureLod(foamMap, at, 0.).b + textureLod(foamMap, at * SIDE.x / SIDE.y, 0.).a - 1., fresh = clamp((CRISIS - folds) * 3., 0., 1.);
    o = vec4(max(was.r * exp(-dt / .8), fresh), max(was.g * exp(-dt / 4.5), fresh * .85), 0., 1.);
}""")


def cap(folds, dt):
    foams.write(np.stack([foam[0], foam[1], *folds], -1).astype("f2").tobytes())
    foams.build_mipmaps()
    studio.draw(capping, caps[1], {"old": caps[0].color_attachments[0], "foamMap": foams}, dt=dt)
    caps.reverse()


def sail(T):
    """The sea at T, as textures"""
    global frame_of_foam
    now = round(T * FRAMES)
    if frame_of_foam is None or now != frame_of_foam + 1:      # what broke before is still there
        for f in foam:
            f[:] = 0
        for c in caps:
            c.clear()
        for back in range(90 if DUSK else BACK * 6, 0, -1):
            folds = [folded(surface(i, T - back / 6 / studio.seconds)) for i in range(2)]
            if not DUSK:
                cap(folds, 1 / 6)
                continue
            for i in range(2):
                break_(folds[i], i, 1 / 6)
    all_ = [surface(i, T) for i in range(3)]
    for i, s in enumerate(all_):
        if i < 2 and DUSK:
            break_(folded(s), i, 1 / studio.fps)
        shifts[i].write(np.stack([s[0], s[1], s[2], np.zeros_like(s[0])], -1).astype("f2").tobytes())
        # The slope of the water where it is pushed to; its square keeps what the smaller sizes lose
        zx, zy = s[3] / (1 + np.maximum(s[5], -0.6)), s[4] / (1 + np.maximum(s[6], -0.6))
        slopes[i].write(np.stack([zx, zy, zx * zx, zy * zy], -1).astype("f2").tobytes())
        shifts[i].build_mipmaps(), slopes[i].build_mipmaps()
    if DUSK:
        foams.write(np.stack([foam[0], foam[1], folded(all_[0]), folded(all_[1])], -1).astype("f2").tobytes())
        foams.build_mipmaps()
    else:
        cap([folded(all_[0]), folded(all_[1])], 1 / studio.fps)
        caps[0].color_attachments[0].build_mipmaps()
    frame_of_foam = now


# A grid that is even in the picture
rows, cols = int(1500 * max(studio.S, 0.5)), int(2200 * max(studio.S, 0.5))
below = np.concatenate([[0.004, 0.05], np.geomspace(0.2, 600, rows - 2)])
dist = 10 * 1400 / below
grid = np.zeros((rows, cols, 3), "f4")
grid[..., 0] = (np.linspace(-1.3, 1.3, cols) * 0.36 - 0.12) * dist[:, None]
grid[..., 1] = dist[:, None]
grid[..., 2] = np.maximum(np.gradient(-dist), dist * 0.36 * 2.6 / cols)[:, None]
idx = np.arange(rows * cols, dtype="u4").reshape(rows, cols)
idx = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[:-1, 1:], idx[:-1, 1:], idx[1:, :-1], idx[1:, 1:]], -1)

# ==== The coast ====

PLATES = ("city", "boat") if CITY else ("middle", "right", "harbor", "boat")   # far ones first
DEPTHS = {"middle": 404.0, "right": 306.0, "harbor": 128.0, "city": 137.0, "boat": 31.0}      # in units of 20 m
BOAT = (-4.2, 31.0)
plates = {name: np.load(f"{args.plates}/{'city' if CITY else 'dusk' if DUSK else 'storm'}-{name}.npz") for name in PLATES}
textures = {}
for name, p in plates.items():
    far = np.where(p["far"] > 0, np.maximum(p["far"], DEPTHS[name] - 12), DEPTHS[name]).astype("f4")
    textures[name] = studio.texture(p["color"], mips=True)
    textures[name + "Far"] = studio.texture(far, dtype="f4")

COAST = "".join(f"uniform sampler2D {n}, {n}Far; const vec4 {n.upper()} = {vec(plates[n]['window'])}; const float {n.upper()}_AT = {DEPTHS[n] * 20:.1f};\n" for n in PLATES) + f"""
uniform sampler2D chartMap;
uniform vec4 strikes;
vec3 mirrored(vec3 d, float rough) {{ return textureLod(chartMap, chart(d), log2(1. + rough * 170.)).rgb; }}
// What the air in front of far things looks like: the light low over the horizon
vec3 haze(float u) {{ return textureLod(chartMap, chart(vec3(u{' * .5 + sign(u) * .16' if DUSK else ''}, 1., {'.045' if DUSK else '.020'})), {'4' if DUSK else '5'}.).rgb * .62; }}
float veil(float gap, float z) {{ return 1. - exp(-{'max(gap - 2350., gap * .06) / 2600.' if CITY else f'gap / {26000 if DUSK else 7200}.'} * (1. + 1.1 * exp(-max(z, 0.) / {'90' if CITY else '26'}.))); }}
// The boat rides the waves under it (afloat: how high, how steep)
uniform vec2 afloat;
vec2 ride(vec2 uv) {{
    vec2 foot = vec2({BOAT[0] / BOAT[1]:.6f}, -EYE / {BOAT[1] * 20}), q = uv - foot - vec2(0., afloat.x / {BOAT[1] * 20}); float s = sin(afloat.y), c = cos(afloat.y);
    return vec2(c * q.x + s * q.y, -s * q.x + c * q.y) + foot;
}}
vec4 plate(sampler2D color, sampler2D far, vec4 win, vec2 uv, float z, float blur) {{
    vec2 c = vec2((uv.x - win.x) / (win.y - win.x), (win.w - uv.y) / (win.w - win.z));
    if (c.x < 0. || c.y < 0. || c.x > 1. || c.y > 1.) return vec4(0.);
    vec4 p = blur < 0. ? texture(color, c) : textureLod(color, c, blur); float v = veil(texture(far, c).r * 20., z);
    // Lamps shine through the air better than walls do, and flicker in it
    float lamp = soft(max(p.r, p.g), .55, 1.6), cell = rnd(vec3(floor(uv * vec2(900., 700.)), 5.));
    float flash = dot(strikes, vec4(1.));
    p.rgb = p.rgb * mix({1.05 if CITY else 1.5 if DUSK else 0.62} + 5. * flash, {1.2 if CITY else 2.6} + lamp * ({.5 if CITY else 1.2} * v + .3 * turn(floor(5. + 25. * cell), 6.28 * cell) * turn(floor(2. + 9. * cell), 40. * cell)), lamp);
    return vec4(p.rgb * (1. - v) + haze(uv.x) * v * p.a, p.a);
}}
"""
SIDES = "const vec3 SIDE = " + vec(PATCHES) + ";\n"
water = studio.program(VIEW + SIDES + COAST + """
in vec3 p; in vec2 q; out vec4 o; uniform float seed; uniform vec3 sunColor;
#ifdef DUSK
#define LIFT .46
#define SMEAR .7
#ifdef METROPOLIS
#define BLUR 4.5 + rough * 9.
#define LAMPS .8
#else
#define BLUR 1.5 + rough * 9.
#define LAMPS mix(1., 3.5, soft(max(s.r, s.g), .25, .8))
#endif
#ifdef METROPOLIS
#define DEEP vec3(.0030, .0100, .0150)
#else
#define DEEP vec3(.0050, .0170, .0330)
#endif
#ifdef METROPOLIS
#define GLITTER vec3(0.)
#else
#define GLITTER vec3(9.5, 3.5, .70)
#endif
#define LEAST .016
#ifdef METROPOLIS
#define REACHES .034
#else
#define REACHES .013
#endif
#define DRAWN .42
#else
#define LIFT .66
#define SMEAR .25
#define BLUR 3. + rough * 16.
#define LAMPS 1.
#define DEEP vec3(.0042, .0150, .0190)
#define GLITTER vec3(24., 9.5, 2.3)
#define LEAST .006
#define DRAWN .62
#endif
uniform sampler2D slope0, slope1, slope2, foamMap, capMap; uniform sampler3D frays;
// The skin of foam: bubbles, torn into strings and holes
float lace(vec2 p, float wide) {
    p = vec2(p.x * .88 - p.y * .47, (p.x * .47 + p.y * .88) * DRAWN);          // the wind draws it out
    float l = log2(max(wide, 1e-4));
    vec4 a = textureLod(frays, vec3(p / 5.3, .3), l + log2(64. / 5.3)), b = textureLod(frays, vec3(p / 1.7 + .07 * a.gb, .6), l + log2(64. / 1.7)), c = textureLod(frays, vec3(p / .52 + .12 * b.gb, .1), l + log2(64. / .52));
    float bubbles = a.r * .34 + b.r * .36 + c.g * .30;
    // Seen up close it is a net: the walls between big bubbles
    float net = 1. - abs(textureLod(frays, vec3(p / 3.1 + .10 * b.gb, .8), l + log2(64. / 3.1)).a * 2. - 1.) * 3.2,
        mesh = 1. - abs(textureLod(frays, vec3(p / .97 + .14 * c.gb, .35), l + log2(64. / .97)).a * 2. - 1.) * 3.0;
    return soft(bubbles * .56 + clamp(net, 0., 1.) * .28 + clamp(mesh, 0., 1.) * .16, .22, .74);
}
void main() {
    vec3 v = p - vec3(0., 0., EYE); float gap = length(v); v /= gap;
    vec4 a = texture(slope0, q / SIDE.x), b = texture(slope1, q / SIDE.y), c = texture(slope2, q / SIDE.z);
    vec2 g = a.xy + b.xy + c.xy;
    vec2 lost = max(a.zw - a.xy * a.xy, 0.) + max(b.zw - b.xy * b.xy, 0.) + max(c.zw - c.xy * c.xy, 0.) + LEAST;
    // Slopes too small for this pixel: one of them at random, and a blur for the rest
    float r0 = fract(rnd(vec3(gl_FragCoord.xy, 1.)) + seed * .754878), r1 = fract(rnd(vec3(gl_FragCoord.xy, 2.)) + seed * .569840);
    vec2 dice = sqrt(-2. * log(max(r0, 1e-4))) * vec2(cos(6.2832 * r1), sin(6.2832 * r1));
    vec3 n = normalize(vec3(-g - dice * sqrt(lost) * .8, 1.));
    float facing = dot(n, -v); if (facing < .03) { n = normalize(n - v * (.03 - facing)); facing = .03; }
    float rough = sqrt(lost.x + lost.y);
    // The sun is so bright that chance would sparkle: less of it near the eye
    float away = soft(gap, 90., 420.); vec3 calm = normalize(vec3(-g - dice * sqrt(lost) * mix(.5, .7, away), 1.)); calm = normalize(calm - v * max(.03 + dot(calm, v), 0.)); vec3 r = reflect(v, n), straight = reflect(v, calm);
    // Low down one only sees the sides of the ripples that face the eye, and they mirror what is higher up
    float down = soft(r.z, .02, -.15); r.z = abs(r.z) + .02 + LIFT * rough * (1. - facing); r = normalize(r);
    float f = .02 + .98 * pow(1. - facing, 5.) / (1. + 9. * rough * rough);
    vec3 up = mirrored(vec3(0., 0., 1.), 1.5), round = textureLod(chartMap, vec2(.5, .45), 7.5).rgb, seen = mirrored(r, .05 + rough * SMEAR);
    seen = mix(seen, up * .75 + round * .16, down * .75);         // it looks at the next wave instead of the sky
    // The sun glitters in every ripple that is turned the right way
    #ifdef DUSK
    vec2 at = straight.xz / max(straight.y, .02); float even = rough * (1. - away) * .45;
    seen += GLITTER * soft(length(vec2(at.x, max(at.y, 0.) + DROP)) / SUN, 1.10 + even, .90 - .5 * even) * soft(at.y, -.045 - .35 * even, .01) * soft(at.y, .075 + .5 * even, .035) * .75 / (1. + 3. * even);
    #else
    // Ripples too small to see spread its picture: sideways little, the lower one looks, and upward a lot
    vec3 m = normalize(vec3(-g, 1.)); m = normalize(m - v * max(.03 + dot(m, v), 0.)); float flat_ = dot(m, -v); vec3 back = reflect(v, m);
    vec2 at = back.xz / max(back.y, .05), wide2 = vec2(SUN * SUN * .30, 4e-4), blur2 = wide2 + 4. * lost * vec2(flat_ * flat_ + .02, .6);
    vec2 off = vec2(at.x, at.y - .022); float lobe = exp(-.5 * dot(off * off, 1. / blur2)) * sqrt(wide2.x * wide2.y / blur2.x / blur2.y);
    seen += GLITTER * lobe * soft(back.y, .0, .2);
    #endif
    // What stands in it: a ray goes from here to where the coast is
    if (r.y > 0.) {
        #define MEET(NAME, FAR, WIN, AT, RIDE) if (AT > p.y) { vec3 hit = p + r * (AT - p.y) / r.y; vec2 uv = vec2(hit.x, hit.z - EYE) / AT; \\
            vec4 s = plate(NAME, FAR, WIN, RIDE(uv), hit.z, BLUR); seen = seen * (1. - s.a) + min(s.rgb, 1.5) * LAMPS; }
        """ + " ".join(f"MEET({n}, {n}Far, {n.upper()}, {n.upper()}_AT, {'ride' if n == 'boat' else ''})" for n in PLATES) + """
    }
    #ifdef DUSK
    // The lamps along the shore reach far over the water, broken up by every ripple
    #define LAMP(NAME, WIN, AT) if (AT > p.y) { float down_ = EYE / p.y - EYE / AT, x = p.x / p.y + g.x * .010; vec3 sum = vec3(0.); \\
        for (int i = 0; i < 4; i++) { vec2 c = vec2((x - WIN.x) / (WIN.y - WIN.x), (WIN.w - (-EYE / AT + .0015 + .0035 * i)) / (WIN.w - WIN.z)); if (c.x > 0. && c.x < 1.) sum += max(textureLod(NAME, c, 2.5).rgb - .10, 0.); } \\
        seen += min(sum, vec3(1.6)) * vec3(1., .72, .42) * exp(-down_ / REACHES) * soft(down_, 0., .0008) * soft(g.y * .7 + g.x * .3, .05, -.05) * 2.2; }
    """ + " ".join(f"LAMP({n}, {n.upper()}, {n.upper()}_AT)" for n in (("city",) if CITY else ("harbor", "middle", "right"))) + """
    #ifdef METROPOLIS
    // What shines high up in the towers lies further out in the water, and is drawn out longer
    float low = EYE / p.y - EYE / CITY_AT, across = (p.x / p.y + g.x * .016 - CITY.x) / (CITY.y - CITY.x); vec3 high = vec3(0.);
    if (across > 0. && across < 1.) for (int i = 0; i < 7; i++) {
        float h = .018 + .0145 * float(i), off = (low - h) / (.012 + .42 * h);
        high += max(textureLod(city, vec2(across, (CITY.w - h) / (CITY.w - CITY.z)), 4.5).rgb - .05, 0.) * exp(-off * off) * .30;
    }
    seen += min(high, vec3(1.2)) * soft(g.y * .7 + g.x * .3, .06, -.05) * soft(low, 0., .004) * 1.5;
    #endif
    #endif
    // Light that went into the water and comes out again: green where a crest is thin and the sun is behind it
    vec3 deep = DEEP, light = round * 3.14 + sunColor * .010;
    float thin = clamp((p.z + .8) / 4.5, 0., 1.), through = pow(max(dot(normalize(v.xy), normalize(vec2(0., 1.))), 0.), 4.) * pow(clamp(.5 + 1.4 * dot(g, vec2(0., 1.)) , 0., 1.), 2.);
    vec3 body = deep * (light + up * 3.6) * 5.0 + vec3(.010, .052, .046) * thin * thin * (light * .9 + (sunColor * vec3(.35, .8, 2.5)) * .20 * through);
    #ifndef DUSK
    f = min(f * 1.35 + .01, 1.);
    #endif
    vec3 all = seen * f + body * (1. - f);
    #ifndef DUSK
    // Foam: white where a crest falls over, behind it a skin that tears into a net and thins out
    vec2 cap = texture(capMap, q / SIDE.x).rg; float wide = max(length(dFdx(q)), length(dFdy(q)) * .35), web = lace(q, wide);
    float fresh = soft(cap.r + .7 * (web - .5), .22, .62), left = soft(cap.g, .10, .85);
    float cover = max(fresh, soft(web, .95 - .85 * left, 1.25 - .75 * left) * (.40 + .60 * left));
    all += (light * .9 + up * 2.) * vec3(.020, .040, .042) * left * (1. - f);          // the air it drove under water
    vec3 white = 1.35 * ((mirrored(normalize(n + vec3(0., -.35, .25)), 1.4) * 1.5 + round * .28) * (.55 + .45 * n.z) + sunColor * .030 * clamp(.25 + dot(n, vec3(0., .9, .1)), 0., 1.)) * (.55 + .75 * web + .5 * fresh);
    all = mix(all, white, cover * .92);
    #endif
    all = mix(all, haze(p.x / p.y), veil(gap, 0.));
    o = vec4(all, 1.);
}""", vertex="#version 430\n#define PI 3.14159265\n" + VIEW + SIDES + f"const float TEXELS = {N}.;" + """
uniform vec2 nudge; uniform sampler2D shift0, shift1, shift2; in vec3 place; out vec3 p; out vec2 q;
void main() {
    q = place.xy; p = vec3(q, 0.); vec3 lod = max(log2(place.z * TEXELS / SIDE), 0.);
    p += textureLod(shift0, q / SIDE.x, lod.x).xyz + textureLod(shift1, q / SIDE.y, lod.y).xyz + textureLod(shift2, q / SIDE.z, lod.z).xyz;
    p.z -= dot(p.xy, p.xy) / 12742000.;
    vec2 s = screen(vec2(p.x, p.z - EYE) / p.y) + nudge;
    gl_Position = vec4((s * 2. - 1.) * p.y, p.y - 40., p.y);
}""")
sea = ctx.vertex_array(water, [(ctx.buffer(grid.tobytes()), "3f", "place")], ctx.buffer(idx.tobytes()))
stand = {name: studio.program(VIEW + COAST + f"""
in vec2 at; out vec4 o; uniform vec2 nudge;
void main() {{ vec2 uv = slope(at + nudge); o = plate({name}, {name}Far, {name.upper()}, {'ride(uv)' if name == 'boat' else 'uv'}, EYE + uv.y * {name.upper()}_AT, -1.); if (o.a < .002) discard; }}""",
    vertex="""#version 430
#define PI 3.14159265
""" + VIEW + f"""
out vec2 at; uniform vec2 nudge;
void main() {{
    vec4 w = {vec(plates[name]['window'])} + {'.012' if name == 'boat' else '.0'} * vec4(-1., 1., -1., 1.); float y = {DEPTHS[name] * 20:.1f};
    at = screen(vec2((gl_VertexID & 1) == 0 ? w.x : w.y, (gl_VertexID >> 1) == 0 ? w.z : w.w));
    gl_Position = vec4((at * 2. - 1.) * y, y - 40., y);
}}""") for name in PLATES}


# Spray: the wind tears it off the crests and carries it along
FLECKS = 260_000
flecks = np.zeros((FLECKS, 4), "f4")
flecks[:, 1] = 10 * 1400 / np.exp(rng.uniform(math.log(9), math.log(260), FLECKS))
flecks[:, 0] = (rng.uniform(-1.3, 1.3, FLECKS) * 0.36 - 0.12) * flecks[:, 1]
flecks[:, 2:] = rng.random((FLECKS, 2))
spray = studio.program("""in float much; in vec3 light; out vec4 o;
void main() { vec2 c = gl_PointCoord * 2. - 1.; float a = much * exp(-3.2 * dot(c, c)); if (a < .002) discard; o = vec4(light * a, a); }""",
    vertex=GLSL + VIEW + SIDES + COAST + f"const float TEXELS = {N}., TALL = {float(H)};" + """
uniform vec2 nudge; uniform sampler2D shift0, shift1, foamMap; uniform vec3 sunColor; in vec4 fleck; out float much; out vec3 light;
void main() {
    vec2 q = fleck.xy; vec4 a = textureLod(foamMap, q / SIDE.x, 0.), b = textureLod(foamMap, q / SIDE.y, 0.);
    float lives = SECONDS / .8, age = fract(T * lives + fleck.z), turn_ = mod(floor(T * lives + fleck.z), lives), luck = rnd(vec3(fleck.w * 9000., turn_, fleck.z * 500.));
    vec3 p = vec3(q, 0.) + textureLod(shift0, q / SIDE.x, 0.).xyz + textureLod(shift1, q / SIDE.y, 0.).xyz;
    much = soft(a.b + .75 * (b.a - 1.), .78, .42) * soft(p.z, .2, 1.8) * step(luck, .55);
    p += vec3(-4.6, -8.2, 0.) * age * (.5 + luck) + vec3(0., 0., .1 + 1.5 * luck * sqrt(age) - 1.1 * age * age);
    float size = (.16 + 1.15 * age) * (.5 + luck); much *= .30 * (1. - age) * soft(age, 0., .12) / (.5 + 2. * size);
    light = (mirrored(vec3(0., -.35, .9), 1.4) * 1.5 + textureLod(chartMap, vec2(.5, .45), 7.5).rgb * .45 + sunColor * .035 * soft(abs(p.x / p.y), .25, .03)) * 1.1;
    light = mix(light, haze(p.x / p.y), veil(p.y, 0.));
    vec2 s = screen(vec2(p.x, p.z - EYE) / p.y) + nudge;
    gl_Position = much > .002 ? vec4((s * 2. - 1.) * p.y, p.y - 40., p.y) : vec4(0., 0., -9., 1.);
    gl_PointSize = clamp(size * FOCAL * ASPECT * TALL / p.y, 1.2, 90.);
}""")
drops = ctx.vertex_array(spray, [(ctx.buffer(flecks.tobytes()), "4f", "fleck")])


# What moves around the city: lanes in the air and close over the water, red
# lamps on the masts that take turns, and the maglev on its bridge
if CITY:
    #        from (x to the right, y into the picture, z up; meters), to, how high the arc, vehicles, runs per loop
    LANES = (((-1500, 3900, 330), (1200, 3500, 300), 60, 15, 1), ((1200, 3560, 345), (-1500, 3960, 380), 60, 15, 1), ((-1350, 2500, 210), (1000, 2560, 190), 35, 9, 1),
             ((1000, 2500, 235), (-1350, 2440, 260), 35, 9, 1), ((-420, 2950, 40), (-60, 2940, 300), 0, 4, 1), ((470, 2880, 250), (820, 2900, 45), 0, 4, 1),
             ((-950, 2380, 4), (500, 2600, 4), 0, 4, 1), ((760, 2300, 4), (-800, 2420, 4), 0, 3, 1), ((-200, 5200, 700), (700, 3100, 420), 40, 5, 1))
    flyers = []
    for lane, (a, b, arc, count, runs) in enumerate(LANES):
        for i in range(count):
            at = (i + rng.uniform(-0.35, 0.35)) / count
            for tail in (0, 1):
                flyers.append((*a, *b, arc, at, runs, tail, rng.random()))
    for x, y, z in plates["city"]["beacons"]:
        flyers.append((x * 20, (y + 14) * 20, z * 20, x * 20, (y + 14) * 20, z * 20, 0, rng.random(), 0, 2, rng.random()))
    traffic = studio.program("""in vec3 light; out vec4 o; void main() { vec2 c = gl_PointCoord * 2. - 1.; float r = dot(c, c); o = vec4(light * exp(-4.5 * r) * soft(r, 1., .6), 1.); }""",
        vertex=GLSL + VIEW + COAST + f"const float TALL = {float(H)};" + """
in vec3 from, to; in vec4 way; in float luck; uniform vec2 nudge; out vec3 light;     // way: arc, place, runs, tail
void main() {
    float t = fract(way.y + way.z * T), seen = soft(t, 0., .05) * soft(t, 1., .95); vec3 along = normalize(to - from + 1e-3);
    vec3 p = mix(from, to, t) + vec3(0., 0., way.x * 4. * t * (1. - t) + (from.z > 10. ? 14. * (luck - .5) : 0.)) - along * way.w * 11. * (way.w < 1.5 ? 1. : 0.);
    if (way.w > 1.5) { p = from; seen = 1.; }
    vec2 uv = vec2(p.x, p.z - EYE) / p.y, c = vec2((uv.x - CITY.x) / (CITY.y - CITY.x), (CITY.w - uv.y) / (CITY.w - CITY.z));
    if (way.w < 1.5 && c.x > 0. && c.x < 1. && c.y > 0. && c.y < 1.) {               // what stands before it hides it
        float far = textureLod(cityFar, c, 0.).r * 20.; if (textureLod(city, c, 0.).a > .5 && far < p.y) seen = 0.;
    }
    float beat = pow(.5 + .5 * cos(2. * PI * (floor(9. + 3. * luck) * T + way.y)), 14.);
    light = way.w > 1.5 ? vec3(9., .55, .28) * (.10 + beat) : way.w > .5 ? vec3(3.6, .34, .20) * .8 : mix(vec3(4.6, 4.4, 4.0), vec3(3.2, 4.2, 5.2), luck) * (.75 + 1.8 * beat * step(.6, luck));
    light *= seen * (1. - .6 * veil(p.y, p.z)) * 1.3;
    vec2 s = screen(uv) + nudge; gl_Position = seen > 0. ? vec4(s * 2. - 1., 0., 1.) : vec4(0., 0., -9., 1.);
    gl_PointSize = clamp((way.w > 1.5 ? 9. : 7.5) * TALL / 2160. * 2700. / p.y, 1.5, 16.);
}""")
    lights = ctx.vertex_array(traffic, [(ctx.buffer(np.array(flyers, "f4").tobytes()), "3f 3f 4f 1f", "from", "to", "way", "luck")])
    maglev = studio.program(VIEW + COAST + """in vec2 at; out vec4 o; uniform vec2 nudge;
const float LINE = 2826., DECK = 38.6, TRAIN = 190.;
// Two trains a loop, one each way
void main() {
    vec2 p = slope(at + nudge) * LINE; p.y += EYE - DECK; if (p.y < 0. || p.y > 5.2) discard;
    for (int k = 0; k < 2; k++) {
        float go = fract(T - vec2(.80, .34)[k]) / .40, nose = mix(-1750., -330., go); if (go > 1.) continue;
        float x = k == 0 ? nose - p.x : p.x + 2080. + nose; if (x < 0. || x > TRAIN || p.x > -560.) continue;
        // The hill and the pylons stand before it
        vec2 spot = vec2((p.x / LINE - CITY.x) / (CITY.y - CITY.x), (CITY.w - (p.y + DECK - EYE) / LINE) / (CITY.w - CITY.z));
        if (textureLod(city, spot, 0.).a > .5 && (p.x > -870. || textureLod(cityFar, spot, 0.).r * 20. < LINE - 5.)) continue;
        float ends = min(x, TRAIN - x), roof = 4.6 * (1. - pow(max(1. - ends / 17., 0.), 2.4)); if (p.y > roof) continue;
        float window = soft(p.y, 1.9, 2.1) * soft(p.y, 3.5, 3.3) * step(.16, fract(x / 2.4)) * step(4., mod(x, 24.)) * step(9., ends);
        vec3 c = vec3(.14, .16, .22) * (.5 + .5 * p.y / 4.6) + vec3(3.4, 2.5, 1.5) * window + vec3(.2, 1.5, 1.7) * soft(p.y, .7, .4);
        if (x < 6. && p.y < 2.2) c += vec3(9., 9., 8.5);
        if (TRAIN - x < 3. && p.y < 2.) c += vec3(6., .4, .2);
        o = vec4(c, 1.); return;
    }
    discard;
}""")


def height_at(T, x, y):
    z = 0.0
    for i in range(2):
        a = surface(i, T)[2]
        u, v = np.asarray(x) / PATCHES[i] * N - 0.5, np.asarray(y) / PATCHES[i] * N - 0.5
        iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
        fu, fv = u - iu, v - iv
        z = z + sum(a[(iv + b) % N, (iu + c) % N] * (fv if b else 1 - fv) * (fu if c else 1 - fu) for b in (0, 1) for c in (0, 1))
    return z


def afloat(T):
    x = BOAT[0] * 20 + np.linspace(-6, 6, 9)
    z = height_at(T, x, np.full(9, BOAT[1] * 20))
    return float(z.mean()) + 0.9, float(0.8 * np.polyfit(x, z, 1)[0] + 0.05 * math.sin(2 * math.pi * 5 * T + 0.6))


# ==== Lightning ====

def struck(T):
    out = []
    for at, power, _ in STRIKES:
        t = ((T - at) % 1.0) * studio.seconds
        light = math.exp(-t / 0.16) + (0.75 * math.exp(-(t - 0.23) / 0.20) if t > 0.23 else 0)
        out.append(power * light if t < 2.5 else 0.0)
    return tuple(out)


def fork(a, b, width, strike, rough=0.115, depth=0):
    """A jagged way from a to b, with branches that die out"""
    pts = [np.array(a, float), np.array(b, float)]
    while len(pts) < (65 if depth == 0 else 17):
        new = [pts[0]]
        for p, q in zip(pts, pts[1:]):
            d = q - p
            new += [(p + q) / 2 + np.array([-d[1], d[0]]) * rng.normal(0, rough), q]
        pts = new
    out = [(*p, *q, width * (1 - 0.35 * i / len(pts)) if depth == 0 else width * (1 - 0.8 * i / len(pts)), strike) for i, (p, q) in enumerate(zip(pts, pts[1:]))]
    if depth < 2:
        for i in range(5, len(pts) - 3, 9 if depth == 0 else 6):
            if rng.random() < 0.7:
                d = (pts[-1] - pts[0]) * rng.uniform(0.14, 0.38) * (1 - 0.6 * i / len(pts))
                turn = rng.choice([-1, 1]) * rng.uniform(0.4, 0.95)
                d = np.array([d[0] * math.cos(turn) - d[1] * math.sin(turn), d[0] * math.sin(turn) + d[1] * math.cos(turn)])
                out += fork(pts[i], pts[i] + d, width * 0.45, strike, rough, depth + 1)
    return out


rng = np.random.default_rng(23)
segments = (fork((0.128, 0.100), (0.106, 0.0005), 3.4e-4, 0) + fork((-0.058, 0.090), (-0.040, 0.0005), 1.8e-4, 2))[:260]
bolts = np.zeros((260, 6), "f4")
bolts[:len(segments)] = segments
finish["bolts"].write(bolts[:, :4].tobytes())
finish["boltLook"].write(bolts[:, 4:].tobytes())
finish["boltCount"] = len(segments)

# ==== The lens: light spreads, bright things saturate ====

EXPOSURE, RAIN = (0.55, 0.0) if DUSK else (0.42, 1.0)
SPREAD = ((0.004, 0.05), (0.02, 0.05), (0.10, 0.07))           # how wide, how much
smear = studio.program("""in vec2 at; out vec4 o; uniform sampler2D light; uniform vec2 along; uniform float sigma, level;
void main() { vec4 c = vec4(0.); float n = 0.; for (int i = -18; i <= 18; i++) { float w = exp(-.5 * i * i / sigma / sigma); c += w * textureLod(light, at + along * i, level); n += w; } o = c / n; }""")
BEAMS = ""
for i, (x, y, z) in enumerate(() if CITY else plates["harbor"]["beacons"]):
    y += 14.0
    BEAMS += f"c += beacon(uv, vec2({x / y:.6f}, {(z - 0.5) / y:.6f}), {(1.0, 0.62)[i]}, {(4.0, 3.0)[i]}, {(0.15, 0.62)[i]});\n"
develop = studio.program(VIEW + f"const float RAIN = {RAIN:.1f};" + """in vec2 at; out vec4 o; uniform sampler2D light, near, wide, far; uniform float share; uniform vec4 strikes;
// The lamp of a lighthouse goes round: a flash when it looks this way, two beams else
vec3 beacon(vec2 uv, vec2 from, float size, float rounds, float phase) {
    vec2 q = uv - from; float a = 2. * PI * (rounds * T + phase), r = length(q), face = pow(max(cos(a), 0.), 24.);
    vec3 c = vec3(1., .74, .42) * ((.3 + 3. * face) * exp(-r * r / 1.6e-6 / size) * 3. + (.03 + .25 * face) * exp(-r / .0045 / size));
    for (int k = 0; k < 2; k++) {
        float s = (k == 0 ? 1. : -1.) * sin(a), len = q.x * sign(s), reach = abs(s);
        if (len > 0.) c += vec3(1., .80, .52) * .20 * size * exp(-pow((q.y - len * .010) / (.0005 + len * .045), 2.)) * exp(-len / (.075 * reach + 1e-4)) * reach * (1. - .5 * face);
    }
    return c;
}
// Drops, drawn out while the shutter is open: near ones wide and faint, far ones fine
float rain(vec2 p) {
    float sum = 0.;
    for (int k = 0; k < 4; k++) {
        float n = vec4(38., 90., 190., 340.)[k], size = vec4(.42, .62, .85, 1.1)[k], lean = .16 + .02 * k;
        vec2 q = vec2(p.x + p.y * lean, p.y); float id = floor(q.x * n), a = rnd(vec3(id, k, 1.)), b = rnd(vec3(id, k, 2.));
        float falls = floor(SECONDS * (vec4(2.6, 2.1, 1.7, 1.4)[k] + .4 * b)), y = q.y * size + a - falls * T, cell = floor(y), len = vec4(.16, .12, .09, .07)[k];
        y = fract(y); float c = rnd(vec3(id, mod(cell, falls), k + 7.)), x = abs(fract(q.x * n) - .5 - .5 * (c - .5)) * 2.;
        sum += step(c, .36) * soft(x, vec4(.14, .15, .17, .22)[k], .0) * soft(y, 0., len * .6) * soft(y, len, len * .4) * vec4(.055, .06, .06, .05)[k] * (.8 + 2. * b);
    }
    return sum;
}
void main() {
    vec2 uv = slope(at); vec3 c = texture(light, at).rgb * share, soft_ = texture(far, at).rgb;
    """ + BEAMS + f"c = c * {1 - sum(a for _, a in SPREAD):.3f} + texture(near, at).rgb * {SPREAD[0][1]} + texture(wide, at).rgb * {SPREAD[1][1]} + soft_ * {SPREAD[2][1]};" + """
    c = mix(c, soft_ * 1.25 + vec3(.05, .055, .065), rain(at * vec2(ASPECT, 1.)) * RAIN);
    vec2 q = at * 2. - 1.; c *= (1. - .22 * pow(dot(q, q) / 2., 1.2)) * """ + str(EXPOSURE) + """;
    c = mix(vec3(dot(c, vec3(.2126, .7152, .0722))), c, .95);
    c = clamp((c * (2.51 * c + .03)) / (c * (2.43 * c + .59) + .14), 0., 1.);
    o = vec4(mix(12.92 * c, 1.055 * pow(max(c, 1e-9), vec3(1. / 2.4)) - .055, step(.0031308, c)), 1.);
}""")


def pair(w, h):
    t = [ctx.texture((w, h), 4, dtype="f2") for _ in range(2)]
    for a in t:
        a.repeat_x = a.repeat_y = False
        a.filter = moderngl.LINEAR, moderngl.LINEAR
    return ctx.framebuffer(t)


skyRaw, chartRaw = pair(W // 2, H // 2), pair(768, 256)
skyFrame, chartFrame = studio.target(W, H), studio.target(768, 256, mips=True)
chartFrame.color_attachments[0].repeat_x = True
once, total = studio.target(W, H, depth=True), studio.target(W, H, "f4")
glare = studio.target(W, H, mips=True)
haloes = [(studio.target(W // f, H // f), studio.target(W // f, H // f), f, sigma * W / f) for f, (sigma, _) in zip((4, 16, 64), SPREAD)]
copy = studio.program("in vec2 at; out vec4 o; uniform sampler2D light; void main() { o = texture(light, at); }")


def halton(i, base):
    f, r = 1.0, 0.0
    while i:
        f /= base
        r += f * (i % base)
        i //= base
    return r


def march(into, out, passes, count, whole, strikes):
    """The clouds, then sky, sun and bolt behind them"""
    w, h = into.size
    into.clear()
    ctx.enable(moderngl.BLEND)
    ctx.blend_func = moderngl.ONE, moderngl.ONE
    into.use()
    for i in range(passes):
        studio.bind(clouds, {"billows": billows, "frays": frays}, whole=whole, count=count, seed=float(i), strikes=strikes,
                    nudge=((halton(i + 1, 2) - 0.5) * 1.5 / w, (halton(i + 1, 3) - 0.5) * 1.5 / h), **LIGHTS)
        for y in range(0, h if whole else int(h * 0.62), 45):       # in strips: the desktop wants its turn too
            into.scissor = 0, y, w, 45
            ctx.vertex_array(clouds, []).render(moderngl.TRIANGLE_STRIP, vertices=4)
            ctx.finish()
    into.scissor = None
    ctx.disable(moderngl.BLEND)
    a, b = into.color_attachments
    studio.draw(finish, out, {"cloudMap": a, "extraMap": b}, whole=whole, share=1 / passes, sunShare=1.0, strikes=strikes)


def paint(T):
    now = {"strikes": (0.0,) * 4 if DUSK else struck(T), "afloat": afloat(T)}
    march(skyRaw, skyFrame, 4 if studio.filming else 12, 700, 0, now["strikes"])
    march(chartRaw, chartFrame, 1, 400, 1, now["strikes"])
    chartFrame.color_attachments[0].build_mipmaps()
    sail(T)
    maps = {"chartMap": chartFrame.color_attachments[0], "foamMap": foams, "capMap": caps[0].color_attachments[0], "frays": frays, **textures,
            **{f"shift{i}": t for i, t in enumerate(shifts)}, **{f"slope{i}": t for i, t in enumerate(slopes)}}
    total.clear()
    passes = max(args.passes // 3, 1) if studio.filming else args.passes
    for i in range(passes):
        nudge = tuple((halton(i + 1, b) - 0.5) * 1.3 / size for b, size in ((2, W), (3, H)))
        once.clear(depth=1.0)
        studio.draw(copy, once, {"light": skyFrame.color_attachments[0]})
        ctx.enable(moderngl.DEPTH_TEST)
        studio.bind(water, maps, nudge=nudge, seed=float(i), sunColor=LIGHTS["sunColor"], **now)
        once.use()
        sea.render(moderngl.TRIANGLES)
        ctx.finish()
        ctx.enable(moderngl.BLEND)
        ctx.blend_func = moderngl.ONE, moderngl.ONE_MINUS_SRC_ALPHA
        ctx.enable(moderngl.PROGRAM_POINT_SIZE)
        ctx.depth_mask = False
        studio.bind(spray, maps, nudge=nudge, sunColor=LIGHTS["sunColor"], **now)
        once.use()
        if not DUSK:
            drops.render(moderngl.POINTS)
        ctx.depth_mask = True
        for name in PLATES:
            studio.draw(stand[name], once, {"chartMap": maps["chartMap"], name: textures[name], name + "Far": textures[name + "Far"]}, nudge=nudge, **now)
        if CITY:
            studio.draw(maglev, once, maps, nudge=nudge)
            ctx.blend_func = moderngl.ONE, moderngl.ONE
            studio.bind(traffic, maps, nudge=nudge)
            once.use()
            lights.render(moderngl.POINTS)
        ctx.disable(moderngl.DEPTH_TEST | moderngl.BLEND)
        ctx.enable(moderngl.BLEND)
        ctx.blend_func = moderngl.ONE, moderngl.ONE
        studio.draw(copy, total, {"light": once.color_attachments[0]})
        ctx.disable(moderngl.BLEND)
    light = total.color_attachments[0]
    studio.draw(share_, glare, {"light": light}, share=1 / passes)
    glare.color_attachments[0].build_mipmaps()
    for a, b, f, sigma in haloes:
        studio.draw(smear, a, {"light": glare.color_attachments[0]}, along=(1 / a.width, 0.0), sigma=sigma, level=math.log2(f))
        studio.draw(smear, b, {"light": a.color_attachments[0]}, along=(0.0, 1 / b.height), sigma=sigma, level=0.0)
    studio.draw(develop, studio.last, {"light": light, **{n: h[1].color_attachments[0] for n, h in zip(("near", "wide", "far"), haloes)}}, share=1 / passes, **now)


share_ = studio.program("in vec2 at; out vec4 o; uniform sampler2D light; uniform float share; void main() { o = texture(light, at) * share; }")
studio.film(paint)
