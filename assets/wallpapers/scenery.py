"""What the coasts share (Blender): the light, hills with woods, stones, boats,
and the camera that photographs every plate on its own for sea.py.

Used as `from scenery import *` by coast.py and city.py, which are called as
  blender -b -P <script> -- <directory> <mood> [samples] [plate,plate]
and write <directory>/<mood>-<plate>.npz: what the camera sees (linear light,
premultiplied), how far away it is, and which part of the view it covers.
One unit is about 20 m.
"""
import math
import os
import sys
import tempfile

import bpy
import numpy as np
import OpenImageIO

args = sys.argv[sys.argv.index("--") + 1:]
OUT, MOOD = args[0], args[1]
SAMPLES = int(args[2]) if len(args) > 2 else 96
STORM = MOOD == "storm"
D, EYE = 14.0, 0.50                   # the camera: this far before the origin, this high

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
rng = np.random.default_rng(11)


def lin(h, k=1.0):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [k * (v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c]


class Nodes:
    """Short hand for shader trees"""

    def __init__(self, tree):
        self.tree = tree
        tree.nodes.clear()

    def add(self, kind, **inputs):
        n = self.tree.nodes.new("ShaderNode" + kind)
        for k, v in inputs.items():
            self.put(n, k.replace("_", " "), v)
        return n

    def put(self, node, key, v):
        key = int(key) if key.isdigit() else key
        if isinstance(v, bpy.types.NodeSocket):
            self.tree.links.new(v, node.inputs[key])
        elif isinstance(v, (list, tuple)) and len(v) == 3 and node.inputs[key].type == "RGBA":
            node.inputs[key].default_value = (*v, 1)
        else:
            node.inputs[key].default_value = v

    def math(self, op, a, b=0.0, c=0.0):
        n = self.tree.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b, c)):
            self.put(n, str(i), v)
        return n.outputs[0]

    def sum(self, *terms):
        out = terms[0]
        for t in terms[1:]:
            out = self.math("ADD", out, t)
        return out

    def mul(self, *terms):
        out = terms[0]
        for t in terms[1:]:
            out = self.math("MULTIPLY", out, t)
        return out

    def step(self, v, lo, hi):
        """0 at lo, 1 at hi, smooth between (hi may be below lo)"""
        n = self.tree.nodes.new("ShaderNodeMapRange")
        n.interpolation_type = "SMOOTHSTEP"
        flip = hi < lo
        for key, x in ((0, v), (1, min(lo, hi)), (2, max(lo, hi)), (3, 1.0 if flip else 0.0), (4, 0.0 if flip else 1.0)):
            self.put(n, str(key), x)
        return n.outputs[0]

    def vec(self, op, a, b):
        n = self.tree.nodes.new("ShaderNodeVectorMath")
        n.operation = op
        self.put(n, "0", a)
        self.put(n, "1", b)
        return n.outputs["Value" if op in ("DOT_PRODUCT", "LENGTH", "DISTANCE") else "Vector"]

    def xyz(self, v):
        n = self.add("SeparateXYZ", Vector=v)
        return [n.outputs[i] for i in range(3)]

    def join(self, x, y, z):
        return self.add("CombineXYZ", X=x, Y=y, Z=z).outputs[0]

    def mix(self, fac, a, b):
        n = self.tree.nodes.new("ShaderNodeMixRGB")
        for i, v in enumerate((fac, a, b)):
            self.put(n, str(i), v)
        return n.outputs[0]

    def noise(self, at, scale, detail=2.0, rough=0.5, stretch=None, **more):
        if stretch:
            m = self.add("Mapping", Vector=at)
            m.inputs["Scale"].default_value = stretch
            at = m.outputs[0]
        return self.add("TexNoise", Vector=at, Scale=scale, Detail=detail, Roughness=rough, **more).outputs[0]

    def ramp(self, fac, stops, mode=None):
        n = self.tree.nodes.new("ShaderNodeValToRGB")
        n.color_ramp.interpolation = mode or ("B_SPLINE" if len(stops) > 3 else "EASE")
        el = n.color_ramp.elements
        while len(el) < len(stops):
            el.new(0.5)
        for e, (pos, color) in zip(el, stops):
            e.position = pos
            e.color = (*lin(color), 1)
        self.tree.links.new(fac, n.inputs[0])
        return n.outputs[0]

    def out(self, shader, kind="OutputMaterial"):
        self.tree.links.new(shader, self.tree.nodes.new("ShaderNode" + kind).inputs[0])


def material(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    return m, Nodes(m.node_tree)


def place(obj, mat, loc=(0, 0, 0), scale=(1, 1, 1), smooth=True):
    obj.location, obj.scale = loc, scale
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = smooth
    return obj


def mesh(name, verts, faces):
    m = bpy.data.meshes.new(name)
    m.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new(name, m)
    scene.collection.objects.link(obj)
    return obj


def lathe(name, profile, steps=256):
    """A body of revolution around z from (radius, height) points"""
    verts = [(r * math.cos(a), r * math.sin(a), z) for r, z in profile
             for a in (2 * math.pi * i / steps for i in range(steps))]
    faces = [(j * steps + i, j * steps + (i + 1) % steps, (j + 1) * steps + (i + 1) % steps, (j + 1) * steps + i)
             for j in range(len(profile) - 1) for i in range(steps)]
    return mesh(name, verts, faces)


# ---- Light: what is left of the evening, or a covered sky ----
world = bpy.data.worlds.new("sky")
world.use_nodes = True
scene.world = world
n = Nodes(world.node_tree)
_, toward, up = n.xyz(n.add("TexCoord").outputs["Generated"])
up = n.math("MAXIMUM", up, 0.0)
if STORM:
    color, power = n.ramp(up, [(0.0, "#5c6b72"), (0.25, "#39454f"), (1.0, "#2a333d")]), 0.42
elif MOOD == "city":
    # Glass shows what is behind the viewer: a sky that is nearly night, with a last glow low down
    warm = n.ramp(n.math("POWER", up, 0.5), [(0.0, "#ffb487"), (0.18, "#c98a9a"), (0.42, "#4a5f98"), (0.8, "#17254f")])
    cool = n.ramp(n.math("POWER", up, 0.5), [(0.0, "#8a7f98"), (0.22, "#5f688e"), (0.55, "#36476f"), (0.9, "#182342")])
    color, power = n.mix(n.step(toward, -0.35, 0.45), cool, warm), 0.80
else:
    warm = n.ramp(n.math("POWER", up, 0.5), [(0.0, "#ff8a50"), (0.2, "#a8566a"), (0.45, "#39406e"), (0.8, "#141c3c")])
    cool = n.ramp(n.math("POWER", up, 0.5), [(0.0, "#4a4a72"), (0.4, "#2b3560"), (0.8, "#141c3c")])
    color, power = n.mix(n.step(toward, -0.35, 0.45), cool, warm), 0.75
n.out(n.add("Background", Color=color, Strength=power).outputs[0], "OutputWorld")


# ---- Islands: hills worn down by water, dark against the evening ----
table = rng.random((256, 256))


def slope_noise(u, v):
    """Smooth noise and its two derivatives"""
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    s, t = u - i, v - j
    a, b = table[j & 255, i & 255], table[j & 255, (i + 1) & 255]
    c, d = table[(j + 1) & 255, i & 255], table[(j + 1) & 255, (i + 1) & 255]
    fs, ft = s ** 3 * (s * (s * 6 - 15) + 10), t ** 3 * (t * (t * 6 - 15) + 10)
    ds, dt = 30 * s * s * (s * (s - 2) + 1), 30 * t * t * (t * (t - 2) + 1)
    k = a - b - c + d
    return a + (b - a) * fs + (c - a) * ft + k * fs * ft, ds * (b - a + k * ft), dt * (c - a + k * fs)


def worn(u, v, octaves=11):
    """Terrain with ridges and gullies: detail gathers where it is flat and
    leaves the steep faces clean, as erosion does"""
    out, amp, total, du, dv = 0.0, 1.0, 0.0, 0.0, 0.0
    for _ in range(octaves):
        h, a, b = slope_noise(u, v)
        sharp = 1 - np.abs(2 * h - 1)
        sign = -np.sign(2 * h - 1) * 2
        du, dv = du + amp * a * sign * 0.55, dv + amp * b * sign * 0.55
        out = out + amp * sharp / (1 + du * du + dv * dv)
        total += amp
        amp *= 0.52
        u, v = 1.6 * u - 1.2 * v + 17.3, 1.2 * u + 1.6 * v + 9.1
    return out / total


def settle(z, dx, dy, steep):
    """What stands steeper than rock holds comes down: no needles, no walls"""
    z = z.copy()
    for _ in range(2):
        for step in (32, 16, 8, 4, 2, 1, 1, 1):
            for i, j in ((0, 1), (1, 0), (1, 1), (1, -1)):
                i, j = i * step, j * step
                rise = steep * math.hypot(i * dy, j * dx)
                for a, b in ((i, j), (-i, -j)):
                    z = np.minimum(z, np.roll(z, (a, b), (0, 1)) + rise)
    return z


def plain(name, color, glow=0.0):
    mat, n = material(name)
    n.out(n.add("Emission", Color=lin(color), Strength=glow).outputs[0] if glow
          else n.add("BsdfDiffuse", Color=lin(color)).outputs[0])
    return mat


def solid(name, verts, faces, mat, smooth=False):
    """Mesh from arrays"""
    return place(mesh(name, np.asarray(verts, float).tolist(), [list(map(int, f)) for f in faces]), mat, smooth=smooth)


class Shape:
    """Collects simple bodies into one mesh"""

    def __init__(self):
        self.v, self.f = [], []

    def add(self, verts, faces):
        k = len(self.v)
        self.v += [tuple(p) for p in verts]
        self.f += [[k + i for i in f] for f in faces]

    def box(self, at, size, turn=0.0, roof=0.0):
        """Standing on `at`; `roof` adds a gable of that height instead of the box"""
        w, d, h = (s / 2 for s in size)
        c, s = math.cos(turn), math.sin(turn)
        put = lambda x, y, z: (at[0] + c * x - s * y, at[1] + s * x + c * y, at[2] + z)  # noqa: E731
        if roof:
            self.add([put(-w, -d, 0), put(w, -d, 0), put(w, d, 0), put(-w, d, 0), put(-w, 0, roof), put(w, 0, roof)],
                     [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)])
        else:
            self.add([put(a, b, z) for z in (0, 2 * h) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))],
                     [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)])

    def rod(self, a, b, r0, r1=None, sides=8):
        a, b = np.array(a, float), np.array(b, float)
        t = (b - a) / np.linalg.norm(b - a)
        p = np.cross(t, (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0))
        p /= np.linalg.norm(p)
        q = np.cross(t, p)
        ring = [math.cos(k) * p + math.sin(k) * q for k in np.arange(sides) * 2 * math.pi / sides]
        self.add([a + r0 * e for e in ring] + [b + (r0 if r1 is None else r1) * e for e in ring],
                 [(k, (k + 1) % sides, sides + (k + 1) % sides, sides + k) for k in range(sides)])


# ---- Trees: a few models, strewn over the hills by the thousand ----
def leaves():
    mat, n = material("leaves")
    pick = n.add("ObjectInfo").outputs["Random"]
    color = n.ramp(pick, [(0.0, "#24352a"), (0.35, "#37492e"), (0.7, "#545a34"), (1.0, "#75623a")])
    leaf = n.add("BsdfDiffuse", Color=color).outputs[0]
    through = n.add("BsdfTranslucent", Color=color).outputs[0]
    both = n.add("MixShader", Fac=0.3)
    n.tree.links.new(leaf, both.inputs[1])
    n.tree.links.new(through, both.inputs[2])
    n.out(both.outputs[0])
    return mat


def crown(balls, seed, trunk=0.0, rough=0.34):
    """Clumps of leaves (x, y, z, radius, flatness) of a tree one unit high"""
    r = np.random.default_rng(seed)
    out = Shape()
    if trunk:
        out.rod((0, 0, -0.1), (0.03, 0, trunk), 0.03, 0.02, 5)
    for bx, by, bz, size, flat in balls:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1)
        ball = bpy.context.object
        v = np.array([p.co for p in ball.data.vertices])
        f = [tuple(p.vertices) for p in ball.data.polygons]
        bpy.data.objects.remove(ball)
        ph = r.random((3, 3)) * 6.28
        bumps = sum(np.prod([np.sin(k * v[:, i] + ph[j, i]) for i in range(3)], 0) / (1 + 0.5 * j) for j, k in enumerate((4.0, 7.5, 13.0)))
        v = v * (1 + rough * bumps + r.normal(0, 0.07, len(v)))[:, None] * size
        out.add(v * (1, 1, flat) + (bx, by, bz), f)
    return out


def strew(name, model, mat, spots):
    """`model` at every (x, y, z, size): one small face each, that carries it"""
    turn = rng.random(len(spots)) * 6.28
    v = []
    for (x, y, z, s), t in zip(spots, turn):
        v += [(x + s / math.sqrt(2) * math.cos(t + k), y + s / math.sqrt(2) * math.sin(t + k), z) for k in (0, 1.5708, 3.1416, 4.7124)]
    ground = mesh(name + "s", v, [(4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3) for i in range(len(spots))])
    ground.instance_type, ground.use_instance_faces_scale, ground.show_instancer_for_render = "FACES", True, False
    solid(name, model.v, model.f, mat).parent = ground


GREEN = leaves()
WOOD = (
    ("oak", 0.50, crown([(0, 0, 0.45, 0.42, 0.9), (0.28, 0.1, 0.38, 0.3, 0.9), (-0.27, 0.05, 0.42, 0.31, 0.9), (0.05, -0.25, 0.36, 0.3, 0.8), (0.02, 0.05, 0.75, 0.26, 0.9)], 1)),
    ("bush", 0.27, crown([(0, 0, 0.22, 0.42, 0.7), (0.35, 0.1, 0.18, 0.32, 0.7), (-0.3, -0.15, 0.2, 0.34, 0.7)], 2)),
    ("pine", 0.17, crown([(0, 0, 0.86, 0.34, 0.42), (0.26, 0.05, 0.78, 0.24, 0.45), (-0.24, -0.06, 0.80, 0.25, 0.45)], 3, trunk=0.8)),
    ("cypress", 0.06, crown([(0, 0, 0.55, 0.13, 4.0)], 4, trunk=0.15, rough=0.2)))


def island(x, y, wide, deep, tall, peaks, seed, trees, size, bays=()):
    """Hills with woods on them. `bays`: (from, to) along the shore that faces
    the viewer, where the land comes down gently to a village. Returns the
    height of the ground at a point, and what plants the woods around the
    (x, y, radius) that are taken."""
    N, M = 620, 1500
    v, u = np.meshgrid(np.linspace(-1, 1, N), np.linspace(-1, 1, M), indexing="ij")
    k = wide / 13 * 2.6
    bend = [slope_noise(u * 2.2 * k / 2.6 + seed * q, v * 2.2 + seed)[0] - 0.5 for q in (3.7, 5.3)]
    a, b = u + 0.30 * bend[0], v + 0.55 * bend[1]
    ridge = np.zeros_like(u)                                                    # peaks, joined by saddles
    for c, d, w, h in peaks:
        r = np.hypot((a - c) / w, (b - d) / 0.62)
        ridge = (ridge ** 3 + (h * np.exp(1.0 - np.sqrt(1.0 + 1.9 * r * r))) ** 3) ** (1 / 3)
    rock = worn(u * k + seed, v * k * deep / wide + seed * 1.7)
    rim = np.clip((1 - np.maximum(np.abs(u), np.abs(v))) * 5, 0, 1)
    z = ridge * (0.62 + 0.80 * rock) * rim - 0.10
    z = np.where(z > 0, z, z * 0.6) * tall
    steep = 0.38 + 0.50 * slope_noise(u * k * 3 + seed, v * k * 3)[0]
    dx, dy = 2 * wide / (M - 1), 2 * deep / (N - 1)
    z = settle(z, dx, dy, steep)
    # The sea has eaten into the foot of the hills
    calm = np.zeros_like(u)
    for a_, b_ in bays:
        calm = np.maximum(calm, np.clip((u - a_) * 12, 0, 1) * np.clip((b_ - u) * 12, 0, 1) * (v < 0.2))
    bite = 0.10 + 0.55 * np.clip(slope_noise(u * k * 2.3 + 5 * seed, v * k * 2.3)[0] - 0.25, 0, 1)
    z += (1 - calm) * bite * np.clip(z / 0.12, 0, 1) ** 2 * (0.75 + 0.6 * worn(u * k * 5, v * k * 5, 5))
    z += 0.05 * (worn(u * k * 9, v * k * 9, 4) - 0.4) * np.clip(z * 3, 0, 1)
    verts = np.stack([x + u * wide, y + v * deep, z], -1).reshape(-1, 3)
    q = np.arange(N * M).reshape(N, M)
    f = np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 4)

    mat, n = material("ground")
    geo = n.add("NewGeometry")
    pos, face = geo.outputs["Position"], n.xyz(geo.outputs["Normal"])[2]
    speck = n.noise(pos, 4.0, 8.0, 0.68)
    bands = n.noise(pos, 1.4, 6.0, 0.65, (0.5, 0.5, 4.0))
    stone = n.mix(bands, lin("#241f24"), lin("#6b5a56"))
    earth = n.mix(speck, lin("#1d2118"), lin("#4a4229"))
    skin = n.mix(n.step(n.sum(face, n.mul(n.sum(speck, -0.5), 0.5)), 0.66, 0.84), stone, earth)
    skin = n.mix(n.step(n.sum(n.xyz(pos)[2], n.mul(speck, 0.10)), 0.17, 0.07), skin, lin("#110f13"))      # wet foot
    bump = n.add("Bump", Strength=0.8, Distance=0.06, Height=n.sum(speck, bands)).outputs[0]
    n.out(n.add("BsdfDiffuse", Color=skin, Normal=bump).outputs[0])
    solid("island", verts, f, mat, smooth=True)

    slope = np.hypot(np.gradient(z, dx, axis=1), np.gradient(z, dy, axis=0))
    wood = slope_noise(u * k * 1.6 + 3 * seed, v * k * 1.6 + seed)[0] + 0.5 * slope_noise(u * k * 6, v * k * 6 + seed)[0]
    chance = np.clip((wood - 0.42) * 4, 0.04, 1) * np.clip((0.95 - slope) * 4, 0, 1) * np.clip((z - 0.22) * 6, 0, 1) * (1 - 0.88 * calm * (z < 1.7))
    chance *= v < 0.45                                                          # the far side is not seen
    at = rng.choice(z.size, trees, p=(chance / chance.sum()).ravel())
    kind = rng.choice(len(WOOD), trees, p=[w[1] for w in WOOD])
    def plant(taken=()):
        for i, (name, _, model) in enumerate(WOOD):
            mine = at[kind == i]
            s = size * rng.uniform(0.6, 1.25, len(mine)) * (0.55 if name == "bush" else 1.25 if name != "oak" else 1.0)
            jitter = rng.uniform(-0.5, 0.5, (2, len(mine))) * [[dx], [dy]]
            spots = np.stack([verts[mine, 0] + jitter[0], verts[mine, 1] + jitter[1], verts[mine, 2] - 0.04 * s, s], -1)
            for tx, ty, tr in taken:
                spots = spots[np.hypot(spots[:, 0] - tx, spots[:, 1] - ty) > tr + 0.35 * spots[:, 3]]
            strew(name, model, GREEN, spots)

    def ground(px, py):
        i = np.clip(np.rint(((py - y) / deep + 1) / 2 * (N - 1)).astype(int), 0, N - 1)
        j = np.clip(np.rint(((px - x) / wide + 1) / 2 * (M - 1)).astype(int), 0, M - 1)
        return z[i, j]
    return ground, plant


def hull(shape, at, length, turn=0.0, beam=0.29, side=0.088, heel=0.0):
    """A boat's body, bow toward +x"""
    rows_ = []
    c, s, ch, sh = math.cos(turn), math.sin(turn), math.cos(heel), math.sin(heel)
    def put(x, y, z):
        y, z = ch * y - sh * z, sh * y + ch * z
        return (at[0] + c * x - s * y, at[1] + s * x + c * y, at[2] + z)
    for k in np.linspace(0, 1, 17):
        half = beam / 2 * (1 - max(0, (k - 0.42) / 0.58) ** 1.9) * (0.40 + 0.60 * math.sin(min(k / 0.42, 1) * math.pi / 2))
        top = side * (1 + 0.42 * (2 * k - 0.70) ** 2)                          # the sheer
        rake = lambda z: (k - 0.5) + (z / top - 0.4) * (0.085 * k ** 7 - 0.045 * (1 - k) ** 7)  # noqa: B023, E731  slanting bow and stern
        rows_.append([put(length * rake(z), length * half * e, length * z) for e, z in
                      ((-0.97, top), (-1, 0.6 * top), (-0.88, 0.018), (-0.4, -0.05), (0.4, -0.05), (0.88, 0.018), (1, 0.6 * top), (0.97, top))])
    n_ = len(rows_[0])
    shape.add([p for r in rows_ for p in r],
              [(i * n_ + j, (i + 1) * n_ + j, (i + 1) * n_ + j + 1, i * n_ + j + 1) for i in range(16) for j in range(n_ - 1)]
              + [tuple(range(n_))] + [(i * n_, i * n_ + n_ - 1, (i + 1) * n_ + n_ - 1, (i + 1) * n_) for i in range(16)])
    return put


def weathered(name, color, spread=0.28, scale=7.0):
    """Plaster and tiles: no two places have quite the same color"""
    mat, n = material(name)
    pos = n.add("NewGeometry").outputs["Position"]
    blotch, streak = n.noise(pos, scale, 6.0, 0.65), n.noise(pos, scale * 3, 4.0, 0.6, (1.0, 1.0, 0.18))
    worn_ = n.mix(n.mul(n.sum(blotch, streak), 0.5), [c * (1 - 1.6 * spread) for c in lin(color)], [min(c * (1 + spread), 1) for c in lin(color)])
    n.out(n.add("BsdfDiffuse", Color=worn_).outputs[0])
    return mat


STONE = plain("stone", "#4b4346")
boulder = crown([(0, 0, 0.25, 0.6, 0.75)], 9, rough=0.25)


def shore(ground, px, y0, y1):
    """Where the land begins at `px`, seen from the viewer"""
    ys = np.linspace(y0, y1, 400)
    dry = np.nonzero(ground(np.full(400, px), ys) > 0.10)[0]
    return ys[dry[0]] if len(dry) else None


def lantern(where, power):
    """The light a lamp throws on walls and stones"""
    bulb = bpy.data.lights.new("lantern", "POINT")
    bulb.energy, bulb.color, bulb.shadow_soft_size = power, (1.0, 0.52, 0.20), 0.035
    obj = bpy.data.objects.new("lantern", bulb)
    obj.location, obj.visible_camera = where, False
    scene.collection.objects.link(obj)


def rocks(ground, left, right, y0, y1, count, but=()):
    """Stones along the foot of the hills"""
    out = []
    for px in rng.uniform(left, right, count):
        edge = shore(ground, px, y0, y1)
        if edge is not None and not any(a < px < b for a, b in but):
            out.append((px, edge + rng.normal(-0.02, 0.14), rng.uniform(-0.10, 0.02), rng.uniform(0.07, 0.30)))
    return out


PLATES, BEACONS = {}, []


def plate(name, move, window, sharp):
    """Everything made since the last plate belongs to it. It stands `move`d
    (x, y); `window`: (left, right, low, high) of the view it covers, as
    slopes from the eye; `sharp`: pixels per pixel of a 4K picture (times
    $SHARP, for a quick look)."""
    known = {o for objs, *_ in PLATES.values() for o in objs}
    PLATES[name] = [o for o in bpy.data.objects if o not in known], move, window, sharp * float(os.environ.get("SHARP", 1))


def photograph():
    """One picture of each plate"""
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(cam)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    cam.data.lens, cam.data.sensor_fit = 50.0, "HORIZONTAL"
    cam.data.clip_start, cam.data.clip_end = 0.05, 20000
    scene.camera = cam
    scene.render.engine = "CYCLES"
    scene.render.film_transparent = True
    scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.max_bounces = SAMPLES, True, 6
    scene.cycles.sample_clamp_indirect = 6
    scene.view_layers[0].use_pass_position = True
    scene.render.image_settings.media_type = "MULTI_LAYER_IMAGE"
    scene.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"
    scene.render.image_settings.color_depth = "32"
    raw = tempfile.mkdtemp()
    for name, (objs, move, (u0, u1, v0, v1), sharp) in PLATES.items():
        if len(args) > 3 and name not in args[3].split(","):
            continue
        for other, *_ in PLATES.values():
            for o in other:
                o.hide_render = o not in objs
        cam.location = (-move[0], -D - move[1], EYE)
        focal = 50 / 36 * 3840 * sharp
        scene.render.resolution_x, scene.render.resolution_y = round((u1 - u0) * focal), round((v1 - v0) * focal)
        cam.data.sensor_width = 50.0 * (u1 - u0)
        cam.data.shift_x, cam.data.shift_y = (u0 + u1) / 2 / (u1 - u0), (v0 + v1) / 2 / (u1 - u0)
        scene.render.filepath = f"{raw}/{name}.exr"
        bpy.ops.render.render(write_still=True)
        file, passes = OpenImageIO.ImageInput.open(scene.render.filepath), {}
        while file.seek_subimage(len(passes), 0):
            names = file.spec().channelnames
            passes[names[0].split(".")[-2]] = np.asarray(file.read_image(len(passes), 0, 0, len(names), "float"))
        color, where = passes["Combined"], passes["Position"]
        far = np.where(color[..., 3] > 0, where[..., 1] + D + move[1], 0)
        np.savez(os.path.join(OUT, f"{MOOD}-{name}.npz"), color=color.astype(np.float16), far=far.astype(np.float32),
                 window=(u0, u1, v0, v1), beacons=BEACONS)
        print("plate", name, color.shape)
