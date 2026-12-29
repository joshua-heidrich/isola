"""What the wallpapers that move share: offscreen rendering on the graphics
card, noise that comes back to where it started, and the film.

Every scene is a function of `T`, the place in the loop from 0 to 1. The
still version of a wallpaper is the picture at T = 0, so switching between
the two is invisible.

Needs moderngl, numpy, pillow and ffmpeg.
"""
import argparse
import subprocess
import sys

import moderngl
import numpy as np
from PIL import Image

GLSL = """#version 430
#define PI 3.14159265
uniform float T;            // 0..1 through the loop
uniform float SECONDS;
float sat(float v) { return clamp(v, 0., 1.); }
// 0 at a, 1 at b, smooth between; b may be below a
float soft(float v, float a, float b) { float t = sat((v - a) / (b - a)); return t * t * (3. - 2. * t); }
vec3 over(vec3 a, vec3 b, float m) { return mix(a, b, sat(m)); }
// Turns n times per loop, starts at phase p
float turn(float n, float p) { return sin(2. * PI * n * T + p); }
// Something that drifts cannot loop. Two of it can: one starts at its place
// and leaves, the other arrives there at the end. later() is the other's share.
float later() { return smoothstep(.45, 1., T); }
float join(float a, float b, float w) { return .5 + ((a - .5) * (1. - w) + (b - .5) * w) / sqrt((1. - w) * (1. - w) + w * w); }

uint rot(uint x, int k) { return (x << k) | (x >> (32 - k)); }
uint hash3(uint x, uint y, uint z) {
    uint a = 0xdeadbeefu + 25u + x, b = 0xdeadbeefu + 25u + y, c = 0xdeadbeefu + 25u + z;
    c ^= b; c -= rot(b, 14); a ^= c; a -= rot(c, 11); b ^= a; b -= rot(a, 25);
    c ^= b; c -= rot(b, 16); a ^= c; a -= rot(c, 4); b ^= a; b -= rot(a, 14); c ^= b; c -= rot(b, 24);
    return c;
}
float rnd(vec3 p) { ivec3 i = ivec3(floor(p)); return float(hash3(uint(i.x), uint(i.y), uint(i.z))) / 4294967295.; }
float corner(ivec3 i, vec3 f) {
    uint h = hash3(uint(i.x), uint(i.y), uint(i.z)) & 15u;
    float u = h < 8u ? f.x : f.y, w = (h == 12u || h == 14u) ? f.x : f.z, v = h < 4u ? f.y : w;
    return ((h & 1u) != 0u ? -u : u) + ((h & 2u) != 0u ? -v : v);
}
float perlin(vec3 p) {
    ivec3 i = ivec3(floor(p)); vec3 f = p - vec3(i), s = f * f * f * (f * (f * 6. - 15.) + 10.);
    #define C(x, y, z) corner(i + ivec3(x, y, z), f - vec3(x, y, z))
    return .982 * mix(mix(mix(C(0,0,0), C(1,0,0), s.x), mix(C(0,1,0), C(1,1,0), s.x), s.y),
                      mix(mix(C(0,0,1), C(1,0,1), s.x), mix(C(0,1,1), C(1,1,1), s.x), s.y), s.z);
}
// 0..1, as Blender's noise texture
float noise(vec3 p, float scale, int detail, float rough) {
    float sum = 0., amp = 1., total = 0.; p *= scale;
    for (int i = 0; i <= detail; i++) { sum += amp * perlin(p); total += amp; amp *= rough; p *= 2.; }
    return .5 * sum / total + .5;
}
"""
QUAD = "#version 430\nout vec2 at; void main() { at = vec2(gl_VertexID & 1, gl_VertexID >> 1); gl_Position = vec4(at * 2. - 1., 0., 1.); }"


def rgb(h):
    """A color of the screen, 0..1"""
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def lin(h, k=1.0):
    """The same in linear light"""
    v = rgb(h)
    return k * np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def vec(c):
    return f"vec{len(c)}({', '.join(f'{float(v):.6f}' for v in c)})"


def ramp(name, stops, color=lin):
    """GLSL: colors at places along a line"""
    out = f"vec3 {name}(float t) {{ vec3 c = {vec(color(stops[0][1]))};\n"
    for (a, _), (b, c) in zip(stops, stops[1:]):
        out += f"  c = mix(c, {vec(color(c))}, sat((t - {a:.5f}) / {b - a:.5f}));\n"
    return out + "  return c; }\n"


class Studio:
    def __init__(self, about, seconds=20, fps=30, scenes=()):
        p = argparse.ArgumentParser(description=about)
        if scenes:
            p.add_argument("scene", choices=scenes)
        p.add_argument("out", help="path without an ending: <out>.jpg is the still, <out>.mp4 the loop")
        p.add_argument("--still", action="store_true", help="only the still")
        p.add_argument("--at", type=float, default=0.0, help="the still from another place of the loop, 0..1")
        p.add_argument("--size", type=int, default=3840, help="width")
        p.add_argument("--crf", type=float, default=25)
        p.add_argument("--every", type=int, default=1, help="only every n-th picture, for a quick look")
        self.parser = p
        self.seconds, self.fps, self.filming = seconds, fps, False
        self.ctx = moderngl.create_standalone_context(backend="egl", require=430)

    def start(self):
        self.args = self.parser.parse_args()
        self.W, self.H = self.args.size, self.args.size * 9 // 16
        self.S = self.W / 3840
        self.last = self.target(self.W, self.H, "f2")
        return self.args

    def target(self, w, h, dtype="f2", parts=4, depth=False, mips=False):
        t = self.ctx.texture((w, h), parts, dtype=dtype)
        t.repeat_x = t.repeat_y = False
        t.filter = (moderngl.LINEAR_MIPMAP_LINEAR if mips else moderngl.LINEAR, moderngl.LINEAR)
        return self.ctx.framebuffer([t], self.ctx.depth_texture((w, h)) if depth else None)

    def texture(self, a, mips=False, dtype=None):
        """From an array, height x width x channels, top row first"""
        a = np.ascontiguousarray(a if a.ndim == 3 else a[..., None])
        dtype = dtype or {"uint8": "f1", "float16": "f2", "float32": "f4"}[a.dtype.name]
        t = self.ctx.texture((a.shape[1], a.shape[0]), a.shape[2], a.tobytes(), alignment=1, dtype=dtype)
        t.repeat_x = t.repeat_y = False
        t.filter = (moderngl.LINEAR, moderngl.LINEAR)
        if mips:
            t.build_mipmaps()
            t.filter = (moderngl.LINEAR_MIPMAP_LINEAR, moderngl.LINEAR)
            t.anisotropy = 8.0
        return t

    def program(self, fragment, vertex=QUAD, **kw):
        return self.ctx.program(vertex_shader=vertex, fragment_shader=GLSL + fragment, **kw)

    def draw(self, program, into, textures={}, **uniforms):
        """`program` over the whole of `into`"""
        self.bind(program, textures, **uniforms)
        into.use()
        self.ctx.vertex_array(program, []).render(moderngl.TRIANGLE_STRIP, vertices=4)
        self.ctx.finish()           # the desktop wants its turn too

    def bind(self, program, textures={}, **uniforms):
        for i, (name, t) in enumerate(textures.items()):
            if name in program:
                t.use(i)
                program[name] = i
        for name, v in {"T": self.T, "SECONDS": float(self.seconds), **uniforms}.items():
            if name in program:
                program[name] = v

    def picture(self):
        """`last` as 16 bits per channel, top row first"""
        a = np.frombuffer(self.last.read(components=4, dtype="f2"), np.float16).reshape(self.H, self.W, 4)
        return (np.clip(a.astype(np.float32), 0, 1) * 65535 + 0.5).astype(np.uint16)

    def film(self, paint, grain=0.004):
        """`paint(t)` leaves the finished picture for the place t in `last`,
        first row on top"""
        a = self.args
        self.T = a.at
        paint(a.at)
        still = self.picture()[..., :3] / 65535 * 255
        rng = np.random.default_rng(1)
        still = still + rng.uniform(-0.5, 0.5, still.shape[:2] + (1,)) + rng.normal(0, grain * 255 + 1e-6, still.shape[:2] + (1,))
        Image.fromarray(np.clip(still + 0.5, 0, 255).astype(np.uint8)).save(a.out + ".jpg", quality=94, subsampling=0)
        if a.still:
            return
        count, self.filming = self.seconds * self.fps // a.every, True
        # Ten bits: the sky has no steps
        enc = subprocess.Popen(
            ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba64le", "-s", f"{self.W}x{self.H}", "-r", str(self.fps / a.every), "-i", "-",
             "-vf", "scale=out_color_matrix=bt709:out_range=tv:flags=accurate_rnd+full_chroma_int,format=yuv420p10le",
             "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", "-color_range", "tv",
             "-c:v", "libx265", "-preset", "medium", "-crf", str(a.crf), "-tag:v", "hvc1", "-movflags", "+faststart",
             "-x265-params", "log-level=error:keyint=-1:aq-mode=3", a.out + ".mp4"], stdin=subprocess.PIPE)
        for i in range(count):
            self.T = i / count
            paint(self.T)
            enc.stdin.write(self.picture().tobytes())
            if i % 30 == 0:
                print(f"{i}/{count}", flush=True)
        enc.stdin.close()
        sys.exit(enc.wait())
