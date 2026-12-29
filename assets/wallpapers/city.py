"""The city of isola-metropolis (Blender): an island of towers whose skyline is the
hill of the logo, with gardens on every ledge, glass domes at the shore, a
bridge for the maglev and a trimaran with wings for sails. sea.py puts it into
the sea.

Usage: blender -b -P assets/wallpapers/city.py -- <directory> city [samples] [plate,plate]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from scenery import *          # noqa: E402, F403

dice = np.random.default_rng(2089)
FLOOR = 0.19                          # 3.8 m
FAR = 126.0                           # the city stands this far behind the origin


# ---- Fronts: rooms behind glass ----
def front(name, bay, share, glass, frame, lit=0.32, bar=0.10, slab=0.16, tone=0.25, power=1.0):
    """A front of glass. Its map: around the house (every house starts at
    another thousand) and up, in units. `lit`: how many rooms are, `bar`,
    `slab`: how much of a bay and a floor is frame, `tone`: how cold the
    light is, `share`: how even the floors are lit."""
    mat, n = material(name)
    u, v, _ = n.xyz(n.add("UVMap").outputs[0])
    a, b = n.math("DIVIDE", u, bay), n.math("DIVIDE", v, FLOOR)
    house = n.math("FLOOR", n.math("DIVIDE", u, 1000.0))
    col, row = n.math("FLOOR", a), n.math("FLOOR", b)
    x, z = n.math("FRACT", a), n.math("FRACT", b)

    def luck(p, q, r):
        m = n.tree.nodes.new("ShaderNodeTexWhiteNoise")
        m.noise_dimensions = "3D"
        n.put(m, "Vector", n.join(p, q, r))
        return m.outputs["Value"]
    room, whole, zone = luck(col, row, 1.0), luck(house, row, 2.0), luck(n.math("FLOOR", n.math("DIVIDE", col, 6.0)), n.math("FLOOR", n.math("DIVIDE", row, 7.0)), 3.0)
    busy = n.math("MULTIPLY", n.math("ADD", n.math("MULTIPLY", zone, 1.5), 0.25), lit)
    on = n.math("MAXIMUM", n.math("LESS_THAN", room, busy), n.math("LESS_THAN", whole, share))
    pane = n.math("MULTIPLY", n.math("GREATER_THAN", x, bar), n.math("GREATER_THAN", z, slab))
    # Lamps hang under the ceiling; some have the blinds half down
    blind = n.math("GREATER_THAN", n.math("ADD", z, n.math("MULTIPLY", luck(col, row, 5.0), 0.9)), 0.62)
    glow = n.math("MULTIPLY", n.math("ADD", n.math("POWER", z, 2.0), 0.30), n.math("ADD", n.math("MULTIPLY", blind, 0.7), 0.3))
    strong = n.math("ADD", n.math("MULTIPLY", n.math("POWER", luck(col, row, 7.0), 4.0), 3.2), 0.28)
    color = n.ramp(n.math("ADD", n.math("MULTIPLY", luck(col, row, 9.0), 0.75), tone - 0.25),
                   [(0.0, "#ff9a48"), (0.30, "#ffc27a"), (0.62, "#ffe6c4"), (0.80, "#d9e8ff"), (1.0, "#8fd4ff")], "LINEAR")
    light = n.add("Emission", Color=color, Strength=n.math("MULTIPLY", n.math("MULTIPLY", on, pane), n.math("MULTIPLY", n.math("MULTIPLY", glow, strong), 2.1 * power))).outputs[0]
    # Panes are never quite in one plane: every one mirrors another bit of sky
    geo = n.add("NewGeometry")
    tilt = n.tree.nodes.new("ShaderNodeTexWhiteNoise")
    tilt.noise_dimensions = "3D"
    n.put(tilt, "Vector", n.join(col, row, 11.0))
    wobble = n.vec("SCALE", n.vec("SUBTRACT", tilt.outputs["Color"], (0.5, 0.5, 0.5)), (0, 0, 0))
    wobble.node.inputs["Scale"].default_value = 0.035
    face = n.vec("NORMALIZE", n.vec("ADD", geo.outputs["Normal"], wobble), (0, 0, 0))
    mirror = n.add("BsdfGlossy", Color=lin(glass), Roughness=0.06, Normal=face).outputs[0]
    dark = n.add("BsdfDiffuse", Color=[0.15 * c for c in lin(glass)]).outputs[0]
    edge = n.add("LayerWeight", Blend=0.35, Normal=face).outputs["Fresnel"]
    both = n.add("MixShader", Fac=n.math("ADD", n.math("MULTIPLY", edge, 0.5), 0.46))
    solid_ = n.add("BsdfPrincipled", Base_Color=lin(frame), Roughness=0.45, Metallic=0.2).outputs[0]
    skin = n.add("MixShader", Fac=pane)
    all_ = n.add("AddShader")
    for node, k, s in ((both, 1, dark), (both, 2, mirror), (skin, 1, solid_), (skin, 2, both.outputs[0]), (all_, 0, skin.outputs[0]), (all_, 1, light)):
        n.tree.links.new(s, node.inputs[k])
    n.out(all_.outputs[0])
    return mat


FRONTS = [front("clear", 0.15, 0.030, "#8fb4d8", "#cfd3d8", 0.17, 0.09, 0.15, 0.22),
          front("bronze", 0.12, 0.020, "#c9a48a", "#6f5a50", 0.15, 0.16, 0.20, 0.10),
          front("homes", 0.21, 0.004, "#8aa0b0", "#e4ddd2", 0.27, 0.22, 0.30, 0.06),
          front("dark", 0.10, 0.045, "#6f8fc0", "#2c333f", 0.11, 0.12, 0.10, 0.42),
          front("stone", 0.17, 0.006, "#8798a8", "#d8c9b6", 0.26, 0.42, 0.38, 0.08)]
CLEAR, BRONZE, HOMES, DARK, MASONRY = range(5)


def metal(name, color, rough=0.35, metallic=0.7):
    mat, n = material(name)
    n.out(n.add("BsdfPrincipled", Base_Color=lin(color), Roughness=rough, Metallic=metallic).outputs[0])
    return mat


WHITE, STEEL, NIGHT, PAVE, GRASS = metal("white", "#dfe2e6", 0.4, 0.1), metal("steel", "#9aa6b4"), metal("night", "#2a2f38", 0.5, 0.3), metal("pave", "#8d8781", 0.8, 0.0), metal("grass", "#31452c", 0.9, 0.0)
WARM, COOL, TEAL, RED, SOFT = (plain(f"glow{i}", c, p) for i, (c, p) in enumerate((("#ffb468", 5.0), ("#d8ecff", 4.0), ("#58e0d8", 2.6), ("#ff3a2c", 7.0), ("#ffcf98", 0.55))))
WARM_ROOM = plain("room", "#ffbf7a", 1.5)

parts, walls, green, signals = {}, {k: ([], [], []) for k in range(5)}, {"oak": [], "bush": [], "pine": [], "cypress": []}, []


def of(mat):
    return parts.setdefault(mat, Shape())


# ---- Towers: rings of a plan, floor by floor ----
def plan(kind, count=40):
    """An outline one unit wide"""
    t = np.arange(count) * 2 * math.pi / count
    if kind == "round":
        return np.stack([np.cos(t), np.sin(t)], -1) / 2
    if kind == "box":
        return np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)]) / 2
    if kind == "tri":                                             # three soft corners
        r = 0.42 + 0.075 * np.cos(3 * t)
        return np.stack([r * np.cos(t + 0.5), r * np.sin(t + 0.5)], -1)
    if kind == "leaf":
        c, s = np.cos(t), np.sin(t)
        return np.stack([np.sign(c) * np.abs(c) ** 0.9, 0.62 * np.sign(s) * np.abs(s) ** 1.35], -1) / 2
    c, s = np.cos(t), np.sin(t)                                   # a square with round corners
    return np.stack([np.sign(c) * np.abs(c) ** 0.5, np.sign(s) * np.abs(s) ** 0.5], -1) / 2


houses = 0


def ring(outline, x, y, size, turn):
    c, s = math.cos(turn), math.sin(turn)
    p = outline * size
    return np.stack([x + c * p[:, 0] - s * p[:, 1], y + s * p[:, 0] + c * p[:, 1]], -1)


def tower(skin, outline, x, y, z0, height, wide, deep=None, turn=0.0, twist=0.0, shape=lambda t: 1.0, ledge=0.0, every=1, ledge_mat=None,
          shift=lambda t: (0.0, 0.0), garden=0.0, roof=None):
    """Glass from floor to floor, with a ledge under each `every`th; returns
    the outline of the roof. `shape`, `shift`: size and place at a height 0..1."""
    global houses
    houses += 1
    deep = deep or wide
    floors = max(int(round(height / FLOOR)), 1)
    step = 1 if twist or ledge else max(floors // 24, 1)
    levels = sorted(set(range(0, floors, step)) | {floors})
    n_ = len(outline)
    around = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([outline, outline[:1]]) * (wide, deep), axis=0), axis=1))])
    v, f, uv = walls[skin]
    ledge_mat = ledge_mat or WHITE
    last = None
    for i in levels:
        t = i / floors
        k, (sx, sy) = shape(t), shift(t)
        size = np.array([wide, deep]) * k
        r = ring(outline, x + sx, y + sy, size, turn + twist * t)
        z = z0 + i * FLOOR
        base = len(v)
        v.extend((a, b, z) for a, b in r)
        if last is not None:
            for j in range(n_):
                q = (j + 1) % n_
                f.append((last[0] + j, last[0] + q, base + q, base + j))
                lo, hi = last[1] * FLOOR + 1e-4, i * FLOOR + 1e-4
                uv.extend(((1000 * houses + around[j], lo), (1000 * houses + around[j + 1], lo), (1000 * houses + around[j + 1], hi), (1000 * houses + around[j], hi)))
        last = (base, i)
        if ledge and i % every == 0 and i:
            out = ring(outline, x + sx, y + sy, size + 2 * ledge, turn + twist * t)
            of(ledge_mat).add([(a, b, z - 0.022) for a, b in out] + [(a, b, z + 0.012) for a, b in out],
                              [tuple(range(n_))[::-1], tuple(range(n_, 2 * n_))] + [(j, (j + 1) % n_, n_ + (j + 1) % n_, n_ + j) for j in range(n_)])
            if garden:
                for a, b in out:
                    if b < y + 0.2 * deep and dice.random() < garden:
                        green["bush"].append((a, b, z, dice.uniform(0.10, 0.20)))
    of(roof or NIGHT).add([(a, b, z) for a, b in r], [tuple(range(n_))])
    return r, z


def crowned(r, z, tall, mat=WHITE):
    """A parapet around a roof"""
    n_ = len(r)
    of(mat).add([(a, b, z) for a, b in r] + [(a, b, z + tall) for a, b in r], [(j, (j + 1) % n_, n_ + (j + 1) % n_, n_ + j) for j in range(n_)])


def mast(x, y, z, tall, radius=0.05, blink=True):
    of(STEEL).rod((x, y, z), (x, y, z + tall), radius, radius * 0.25, 6)
    if blink:
        signals.append((x, y, z + tall))


def park(x, y, z, wide, deep, count, tall=0.30, turn=0.0):
    """Trees on a roof, with lamps between them"""
    c, s = math.cos(turn), math.sin(turn)
    lantern((x, y - 0.38 * deep, z + 1.6 * tall), 14.0 * wide)
    of(WARM).box((x - 0.2 * wide, y - 0.45 * deep, z + 0.10), (0.03,) * 3)
    of(WARM).box((x + 0.25 * wide, y - 0.45 * deep, z + 0.10), (0.03,) * 3)
    for _ in range(count):
        a, b = dice.uniform(-0.46, 0.46) * wide, dice.uniform(-0.46, 0.46) * deep
        green[dice.choice(("oak", "bush", "pine", "cypress"), p=(0.45, 0.33, 0.12, 0.10))].append((x + c * a - s * b, y + s * a + c * b, z, tall * dice.uniform(0.6, 1.3)))


def line_of_light(a, b, mat, radius=0.022):
    of(mat).rod(a, b, radius, sides=4)


def diagrid(x, y, z0, height, radius, turns, count, mat=WHITE, shape=lambda t: 1.0, thick=0.045):
    """Two families of ribs that wind around a tower"""
    steps = int(height / 0.6)
    for way in (-1, 1):
        for k in range(count):
            pts = []
            for i in range(steps + 1):
                t = i / steps
                a = 2 * math.pi * (k / count + way * turns * t)
                pts.append((x + radius * shape(t) * math.cos(a), y + radius * shape(t) * math.sin(a), z0 + height * t))
            for p, q in zip(pts, pts[1:]):
                if min(p[1], q[1]) < y + 0.3 * radius:
                    of(mat).rod(p, q, thick, sides=4)


# The hill of the logo, as a skyline
CX, CY, WIDE, PEAK = 1.5, 16.0, 37.0, 21.0


def skyline(x):
    q = np.clip(1 - ((x - CX) / WIDE) ** 2, 0, 1)
    return 1.3 + (PEAK - 1.3) * q ** 1.15


# ---- The ground: hills with woods at both ends, terraces of stone between ----
ground, plant = island(CX, CY + 4, 52.0, 27.0, 7.5, ((-0.80, -0.10, 0.17, 0.78), (0.88, -0.02, 0.17, 0.66), (0.0, 0.1, 0.70, 0.12), (-0.55, 0.15, 0.14, 0.34)), 31.7, 9000, 0.62)
STEPS = ((41.0, 21.0, 0.55), (39.6, 19.8, 0.95), (38.0, 18.3, 1.35))
for a, b, z in STEPS:
    r = ring(plan("soft", 96), CX, CY + 1.5, np.array([2 * a, 2 * b]), 0.0)
    of(PAVE).add([(p, q, -0.4) for p, q in r] + [(p, q, z) for p, q in r], [tuple(range(96, 192))] + [(j, (j + 1) % 96, 96 + (j + 1) % 96, 96 + j) for j in range(96)])
    crowned(ring(plan("soft", 96), CX, CY + 1.5, np.array([2 * a + 0.04, 2 * b + 0.04]), 0.0), z - 0.045, 0.035, SOFT)
    for p, q in r:
        if q < CY - 5:
            for _ in range(9):
                green[dice.choice(("oak", "bush", "cypress", "pine"), p=(0.45, 0.30, 0.13, 0.12))].append((p + dice.uniform(-1.3, 1.3), q + dice.uniform(0.10, 0.9), z, dice.uniform(0.25, 0.72)))
            if dice.random() < 0.9:                               # lamps along the promenade
                of(WARM).box((p, q + 0.12, z + 0.30), (0.045,) * 3)
                lantern((p, q - 0.12, z + 0.50), 13.0)
# The foot of it: heaped stones, a lower walk with lamps, gardens over the edge
edge = [(p, q) for p, q in ring(plan("soft", 400), CX, CY + 1.5, np.array([82.4, 42.4]), 0.0) if q < CY]
strew("boulder", boulder, STONE, [(p + dice.normal(0, 0.25), q - abs(dice.normal(0, 0.28)), dice.uniform(-0.12, 0.06), dice.uniform(0.14, 0.42)) for p, q in edge for _ in range(7)])
for i, (p, q) in enumerate(edge):
    if i % 3 == 0:
        green["bush"].append((p, q + dice.uniform(0.15, 0.4), 0.50, dice.uniform(0.16, 0.36)))
    if i % 9 == 0:
        of(WARM).box((p, q - 0.02, 0.34), (0.05, 0.02, 0.03))
        lantern((p, q - 0.22, 0.36), 7.0)
taken = [(CX + a * 0.97, CY + 1.5 + b, 2.4) for a in np.linspace(-37, 37, 40) for b in np.linspace(-17, 17, 18) if abs(a / 40) ** 4 + abs(b / 20) ** 4 < 1]
plant(taken)
strew("boulder", boulder, STONE, rocks(ground, -52, 56, -10, 40, 1500))
TOP = STEPS[-1][2]
for x in np.arange(-33, 37, 3.1):                                 # cafes and boat houses along the water
    x += dice.uniform(-0.9, 0.9)
    y = CY + 1.5 - 21.0 * max(1 - abs((x - CX) / 41) ** 4, 0) ** 0.25
    w = dice.uniform(0.9, 2.2)
    of(WHITE).box((x, y + 0.9, 0.55), (w, 0.7, 0.05))
    of(WARM_ROOM).box((x, y + 0.9, 0.60), (w * 0.94, 0.5, 0.20))
    of(WHITE).box((x, y + 0.85, 0.80), (w * 1.05, 0.8, 0.035))
    for a in np.arange(-0.47, 0.48, 0.12):
        of(NIGHT).box((x + a * w, y + 0.645, 0.60), (0.02, 0.01, 0.20))
    lantern((x, y - 0.35, 0.65), 9.0)

# ---- The ones everybody knows, from the middle outward ----
used = []


def claim(x, y, r):
    used.append((x, y, r))


soft_, round_, tri, leaf, box = plan("soft"), plan("round", 48), plan("tri", 48), plan("leaf", 48), plan("box")

# The needle: a three-cornered tower that turns as it rises, gardens in its folds
swell = lambda t: (1.0 + 0.10 * math.sin(math.pi * t)) * (1 - 0.52 * t ** 1.6)  # noqa: E731
r, z = tower(CLEAR, tri, CX, CY - 1, TOP, PEAK - TOP, 5.0, twist=1.75, shape=swell, ledge=0.07, garden=0.035)
crowned(r, z, 0.8, STEEL)
for j in range(0, 48, 4):
    of(WHITE).rod((*r[j], z), (CX + 0.2 * (r[j][0] - CX), CY - 1 + 0.2 * (r[j][1] - CY + 1), z + 1.9), 0.05, 0.03, 5)
mast(CX, CY - 1, z, 3.4, 0.09)
park(CX, CY - 1, z, 1.4, 1.4, 16)
claim(CX, CY - 1, 3.8)

# Three towers that carry a ring with a park on it
ringed = [(-9.6, CY - 3.0), (-13.8, CY - 1.0), (-11.0, CY + 2.8)]
for i, (x, y) in enumerate(ringed):
    r, z = tower((HOMES, CLEAR, HOMES)[i], soft_, x, y, TOP, (13.2, 13.2, 13.2)[i], 2.7, 2.3, turn=0.2 * i, shape=lambda t: 1 - 0.12 * t, ledge=0.06, garden=0.05)
    claim(x, y, 2.4)
cx, cy, cz = -11.5, CY - 0.6, TOP + 13.2
for rad, high, dz, mat in ((4.9, 0.18, 0.0, WHITE), (4.7, 0.46, 0.18, None), (5.0, 0.10, 0.64, WHITE)):
    out, in_ = plan("round", 80) * 2 * rad, plan("round", 80) * 2 * (rad - 1.8)
    n_ = 80
    for k, side in enumerate((out, in_)):
        p = side + (cx, cy)
        of(mat or WARM_ROOM).add([(a, b, cz + dz) for a, b in p] + [(a, b, cz + dz + high) for a, b in p], [(j, (j + 1) % n_, n_ + (j + 1) % n_, n_ + j) for j in range(n_)])
    if mat:
        for e in (0, high):
            of(mat).add([(a + cx, b + cy, cz + dz + e) for a, b in np.vstack([out, in_])], [(j, (j + 1) % n_, n_ + (j + 1) % n_, n_ + j) for j in range(n_)])
for j in range(0, 80):
    a = j * 2 * math.pi / 80
    of(STEEL).rod((cx + 4.73 * math.cos(a), cy + 4.73 * math.sin(a), cz + 0.16), (cx + 4.73 * math.cos(a), cy + 4.73 * math.sin(a), cz + 0.66), 0.02, sides=4)
    for _ in range(3):
        q, rr = a + dice.uniform(0, 0.08), dice.uniform(3.3, 4.85)
        green[dice.choice(("oak", "bush", "pine"))].append((cx + rr * math.cos(q), cy + rr * math.sin(q), cz + 0.76, dice.uniform(0.25, 0.5)))
for i, (x, y) in enumerate(ringed):
    mast(x, y, TOP + 14.0, 1.6)

# Two leaves that lean toward each other, bridges between them
for e in (-1, 1):
    x = 12.4 + e * 2.1
    r, z = tower(DARK, leaf, x, CY - 2.0, TOP, 15.6 + 1.2 * e, 3.2, 3.4, turn=e * 0.5, shape=lambda t: 1 - 0.45 * t ** 2.2, shift=lambda t, e=e: (-e * 1.15 * math.sin(math.pi * t / 2) ** 2 * t, 0.0), ledge=0.035, every=4, ledge_mat=STEEL)
    mast(x - e * 1.15, CY - 2.0, z, 1.8)
    claim(x, CY - 2.0, 2.4)
for h in (5.2, 8.4, 11.4):
    of(WHITE).box((12.4, CY - 2.2, TOP + h), (3.0, 0.7, 0.07))
    of(WARM_ROOM).box((12.4, CY - 2.2, TOP + h + 0.07), (3.0, 0.62, 0.22))
    of(WHITE).box((12.4, CY - 2.2, TOP + h + 0.29), (3.1, 0.8, 0.06))
    park(12.4, CY - 2.2, TOP + h + 0.35, 2.6, 0.6, 14, 0.24)

# A round one in a net of ribs, open at the top around a wood
belly = lambda t: 0.80 + 0.32 * math.sin(math.pi * (0.12 + 0.80 * t))  # noqa: E731
r, z = tower(BRONZE, round_, 6.6, CY + 3.2, TOP, 16.6, 3.3, shape=belly, ledge=0.02, every=3, ledge_mat=STEEL)
diagrid(6.6, CY + 3.2, TOP, 17.9, 1.74, 0.62, 12, shape=lambda t: belly(min(t * 17.9 / 16.6, 1.0)))
park(6.6, CY + 3.2, z, 2.2, 2.2, 40, 0.42)
claim(6.6, CY + 3.2, 2.4)
r, z = tower(CLEAR, round_, -5.4, CY + 4.2, TOP, 17.6, 3.0, shape=lambda t: 1 - 0.30 * t ** 2, ledge=0.05, garden=0.02)
diagrid(-5.4, CY + 4.2, TOP, 17.6, 1.62, 0.45, 10, STEEL, shape=lambda t: 1 - 0.30 * t ** 2, thick=0.035)
mast(-5.4, CY + 4.2, z, 2.4, 0.07)
claim(-5.4, CY + 4.2, 2.3)

# A gate: two legs and a garden across
for e in (-1, 1):
    tower(MASONRY, box, 20.6 + e * 1.9, CY - 3.2, TOP, 9.4, 1.5, 2.6, ledge=0.05, garden=0.10)
tower(HOMES, box, 20.6, CY - 3.2, TOP + 9.4, 1.9, 5.5, 2.7, ledge=0.05, garden=0.25)
park(20.6, CY - 3.2, TOP + 11.3, 5.0, 2.4, 40, 0.36)
mast(22.9, CY - 3.0, TOP + 11.3, 1.0)
claim(20.6, CY - 3.2, 3.6)

# Boxes, pushed over each other, a garden on every step
z, at = TOP, (-20.4, CY - 3.5)
for i in range(6):
    dx, dy = dice.uniform(-0.55, 0.55, 2)
    h = FLOOR * int(dice.integers(7, 11))
    size = 3.4 - 0.26 * i
    tower((HOMES, MASONRY)[i % 2], box, at[0] + dx, at[1] + dy, z, h, size, size * 0.9, turn=dice.normal(0, 0.12), ledge=0.05, garden=0.35, roof=GRASS)
    park(at[0] + dx, at[1] + dy, z + h, size * 0.95, size * 0.85, 22, 0.28)
    z += h
mast(at[0] + dx, at[1] + dy, z, 1.0)
claim(*at, 3.0)

# ---- All the others: the closer to the middle, the taller ----
def ordinary(x, y, tall):
    turn = dice.normal(0, 0.18)
    w, d = dice.uniform(1.15, 2.1), dice.uniform(1.1, 1.8)
    kind = dice.random()
    if tall > 5 and kind < 0.30:                                  # setbacks, a garden on each
        z, k = TOP, 1.0
        skin = int(dice.choice((MASONRY, HOMES, BRONZE)))
        for share in (0.45, 0.33, 0.22):
            h = FLOOR * max(round(tall * share / FLOOR), 1)
            r, _ = tower(skin, box, x, y, z, h, w * k, d * k, turn, ledge=0.03, every=2)
            z += h
            park(x, y, z, w * k, d * k, int(10 * k), 0.24, turn)
            k *= 0.76
        if dice.random() < 0.6:
            mast(x, y, z, dice.uniform(0.6, 1.6), 0.04, dice.random() < 0.5)
        return
    skin = int(dice.integers(5))
    outline = (soft_, box, leaf, round_, tri)[int(dice.choice(5, p=(0.32, 0.34, 0.14, 0.10, 0.10)))]
    slim = dice.uniform(0.0, 0.32)
    homes = skin in (HOMES, MASONRY)
    r, z = tower(skin, outline, x, y, TOP, tall, w, d, turn, twist=dice.normal(0, 0.5) if dice.random() < 0.2 else 0.0, shape=lambda t: 1 - slim * t ** 2,
                 ledge=0.045 if homes else 0.02, every=1 if homes else 5, ledge_mat=WHITE if homes else STEEL, garden=0.06 if homes else 0.0)
    crowned(r, z, dice.uniform(0.08, 0.35), (WHITE, STEEL, NIGHT)[int(dice.integers(3))])
    if dice.random() < 0.55:
        park(x, y, z, w * 0.7, d * 0.7, int(dice.integers(5, 14)), 0.24, turn)
    else:
        of(NIGHT).box((x, y, z), (w * 0.4, d * 0.4, dice.uniform(0.15, 0.45)), turn)
    if tall > 7 and dice.random() < 0.45:
        mast(x, y, z, dice.uniform(0.7, 2.0), 0.045, dice.random() < 0.6)
    if dice.random() < 0.16:                                      # an edge of light
        j = int(np.argmin(r[:, 1] + 0.4 * r[:, 0]))
        low = ring(outline, x, y, np.array([w, d]) * 1.02, turn)[j]
        line_of_light((*low, TOP + 0.4), (*(r[j] * 1.0), z), dice.choice((COOL, TEAL, WARM)))


for _ in range(9000):
    x, y = CX + dice.uniform(-36, 36), CY + 1.5 + dice.uniform(-16.5, 16.0)
    if abs((x - CX) / 36.5) ** 4 + abs((y - CY - 1.5) / 17) ** 4 > 1:
        continue
    row = (y - CY + 15) / 31                                      # 0 at the shore, 1 at the back
    groups = 0.5 + 0.5 * math.sin(0.62 * x + 1.1) * math.cos(0.23 * x - 0.4)
    tall = float(skyline(x)) * (0.10 + 0.72 * min(row * 1.45, 1.0) ** 1.3) * dice.uniform(0.45, 1.0) * (0.55 + 0.55 * groups)
    gap = 1.10 + 0.075 * tall ** 0.8
    if any(math.hypot(x - a, y - b) < gap + c * 0.72 for a, b, c in used):
        continue
    if y < CY - 9 and abs(x + 27) < 7.5 or y < CY - 10.5 and abs(x - 4) < 5:      # the domes, the plaza
        continue
    claim(x, y, gap)
    ordinary(x, y, max(tall, 0.9))

# ---- Under glass: the woods the island had before ----
def glasshouse(x, y, z, radius):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=radius, location=(0, 0, 0))
    ball = bpy.context.object
    v = np.array([p.co for p in ball.data.vertices])
    edges = [tuple(e.vertices) for e in ball.data.edges]
    faces = [tuple(p.vertices) for p in ball.data.polygons]
    bpy.data.objects.remove(ball)
    up_ = v[:, 2] > -0.02 * radius
    for a, b in edges:
        if up_[a] and up_[b]:
            of(STEEL).rod(v[a] + (x, y, z), v[b] + (x, y, z), 0.022 if radius > 2.5 else 0.016, sides=4)
    solid("glass", v + (x, y, z), [f for f in faces if all(up_[i] for i in f)], PANES, smooth=False)
    for _ in range(int(26 * radius ** 1.6)):
        r_, a = radius * 0.88 * math.sqrt(dice.random()), dice.uniform(0, 2 * math.pi)
        tall = min(dice.uniform(0.35, 1.25), 0.8 * math.sqrt(max(radius ** 2 - r_ ** 2, 0)))
        green[dice.choice(("oak", "pine", "cypress", "bush"), p=(0.45, 0.2, 0.15, 0.2))].append((x + r_ * math.cos(a), y + r_ * math.sin(a), z, tall))
    for _ in range(int(6 * radius)):
        r_, a = radius * 0.8 * math.sqrt(dice.random()), dice.uniform(0, 2 * math.pi)
        lantern((x + r_ * math.cos(a), y + r_ * math.sin(a), z + dice.uniform(0.5, 1.5)), 95.0)
    lantern((x, y, z + radius * 0.80), 300.0)
    lantern((x, y - radius * 0.5, z + radius * 0.6), 110.0)


PANES, n = material("panes")
mix = n.add("MixShader", Fac=n.math("ADD", n.math("MULTIPLY", n.add("LayerWeight", Blend=0.3).outputs["Fresnel"], 0.5), 0.05))
n.tree.links.new(n.add("BsdfTransparent", Color=(0.86, 0.95, 0.93)).outputs[0], mix.inputs[1])
n.tree.links.new(n.add("BsdfGlossy", Color=(0.8, 0.9, 1.0), Roughness=0.04).outputs[0], mix.inputs[2])
n.out(mix.outputs[0])
for x, y, radius in ((-29.0, CY - 11.6, 3.3), (-24.2, CY - 13.4, 2.0), (-33.0, CY - 11.2, 1.7)):
    glasshouse(x, y, TOP, radius)

# ---- The bridge for the maglev, from the left edge of the picture ----
DECK, LINE = 1.75, CY - 14.5
ends = -92.0, -24.0
for z, h, w, mat in ((DECK, 0.12, 0.55, WHITE), (DECK + 0.12, 0.05, 0.16, STEEL), (DECK - 0.03, 0.03, 0.40, SOFT)):
    of(mat).box(((ends[0] + ends[1]) / 2, LINE, z), (ends[1] - ends[0], w, h))
for x in (-76.0, -53.0):
    for e in (-1, 1):
        of(WHITE).rod((x, LINE + e * 0.95, -0.5), (x, LINE + e * 0.10, 9.0), 0.17, 0.09, 8)
    of(WHITE).rod((x, LINE, 8.8), (x, LINE, 10.6), 0.10, 0.04, 6)
    of(WHITE).box((x, LINE, DECK - 0.25), (0.35, 1.7, 0.2))
    signals.append((x, LINE, 10.7))
    lantern((x, LINE - 1.6, 0.8), 45.0)
    for i in range(1, 15):
        for e in (-1, 1):
            of(STEEL).rod((x, LINE, 9.9 - 0.26 * i), (x + e * i * 0.78, LINE, DECK + 0.1), 0.014, sides=4)
for x in np.arange(-91, -28, 0.75):
    of(WARM).box((x, LINE - 0.29, DECK + 0.02), (0.05, 0.012, 0.025))
for x in np.concatenate([np.arange(-90, -84, 5.5), np.arange(-40.5, -26, 4.6)]):
    of(WHITE).rod((x, LINE, -0.5), (x, LINE, DECK), 0.16, 0.24, 8)

# ---- Harbor: pontoons with ships whose windows are lit ----
for x in np.linspace(-14, 30, 8):
    y = CY + 1.5 - 21.0 * (1 - abs((x - CX) / 41) ** 4) ** 0.25
    of(PAVE).box((x, y - 1.2, 0.02), (0.22, 2.6, 0.08))
    for e in (-0.5, 0.0, 0.5, 1.0):
        of(COOL).box((x, y - 1.2 + e, 0.10), (0.03, 0.03, 0.05))
    for e in (-1, 1):
        if dice.random() < 0.75:
            size = dice.uniform(0.8, 1.7)
            put = hull(of(WHITE), (x + e * 0.42, y - dice.uniform(0.9, 2.0), 0.0), size, math.pi / 2 + dice.normal(0, 0.05), side=0.13)
            of(NIGHT).box(put(-0.05 * size, 0, 0.13 * size), (0.17 * size, 0.40 * size, 0.07 * size))
            of(WARM_ROOM).box(put(-0.05 * size, 0, 0.15 * size), (0.175 * size, 0.36 * size, 0.03 * size))

for mat, shape in parts.items():
    solid("part", shape.v, shape.f, mat)
for skin, (v, f, uv) in walls.items():
    obj = solid("front", v, f, FRONTS[skin])
    obj.data.uv_layers.new(name="map").data.foreach_set("uv", np.asarray(uv, "f4").ravel())
for name, spots in green.items():
    if spots:
        strew("garden", next(m for n_, _, m in WOOD if n_ == name), GREEN, spots)
# Light from the streets, up into the lower floors
for x in np.arange(-32, 36, 4.0):
    for y in (CY - 11, CY - 5, CY + 2):
        lantern((x + dice.normal(0, 0.8), y + dice.normal(0, 0.8), TOP + 0.7), 70.0)
CITY = (0.0, FAR)
BEACONS += [(x + CITY[0], y + CITY[1], z) for x, y, z in signals]
plate("city", CITY, (-0.485, 0.245, -0.008, 0.185), 1.3)

# ---- A trimaran on its way home: wings instead of sails ----
LONG, TURN, AT = 1.15, math.pi - 0.42, (-2.95, 11.0, 0.0)
shell, wings, black, windows = Shape(), Shape(), Shape(), Shape()
put = hull(shell, AT, LONG, TURN, beam=0.10, side=0.075, heel=0.05)
at = lambda x, y, z: put(LONG * x, LONG * y, LONG * z)  # noqa: E731
for e in (-1, 1):
    c_, s_ = math.cos(TURN), math.sin(TURN)
    hull(shell, (AT[0] + c_ * -0.05 - s_ * e * 0.34, AT[1] + s_ * -0.05 + c_ * e * 0.34, 0.015), LONG * 0.72, TURN, beam=0.055, side=0.06)
    for x in (-0.20, 0.17):
        for k in range(6):
            a, b = k / 6, (k + 1) / 6
            shell.rod(at(x - 0.06 * a, e * 0.29 * a, 0.085 + 0.055 * math.sin(math.pi * a)), at(x - 0.06 * b, e * 0.29 * b, 0.085 + 0.055 * math.sin(math.pi * b)), 0.024, sides=8)
rows_ = []
for k in np.linspace(0, 1, 14):                                   # the cabin, one drop of glass
    half, high = 0.062 * math.sin(math.pi * min(k * 0.93 + 0.05, 1)) ** 0.6, 0.075 * math.sin(math.pi * (k * 0.9 + 0.05)) ** 0.8
    rows_.append([at(-0.24 + 0.46 * k, half * math.cos(a), 0.078 + high * math.sin(a)) for a in np.linspace(0, math.pi, 13)])
black.add([p for q in rows_ for p in q], [(i * 13 + j, (i + 1) * 13 + j, (i + 1) * 13 + j + 1, i * 13 + j + 1) for i in range(13) for j in range(12)])
for k in np.linspace(-0.17, 0.13, 9):
    for e in (-1, 1):
        windows.box(at(k, e * 0.066, 0.092), (0.028, 0.006, 0.020), TURN)
for foot, chord, tall in ((0.14, 0.26, 1.02), (-0.20, 0.22, 0.80)):    # a wing profile, narrower toward the top
    secs = []
    for t in np.linspace(0, 1, 16):
        w = chord * (1 - 0.62 * t ** 1.5)
        prof = [(0.5, 0.0), (0.42, 0.055), (0.2, 0.075), (-0.2, 0.045), (-0.5, 0.0), (-0.2, -0.045), (0.2, -0.075), (0.42, -0.055)]
        secs.append([at(foot - 0.05 * t + w * a * math.cos(0.30) - w * b * math.sin(0.30), w * a * math.sin(0.30) + w * b * math.cos(0.30), 0.17 + tall * t) for a, b in prof])
    wings.add([p for q in secs for p in q], [(i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j) for i in range(15) for j in range(8)] + [tuple(range(120, 128))])
    for t in (0.2, 0.4, 0.6, 0.8):
        i = int(t * 15)
        black.add([(p[0] * 1.0, p[1] - 0.002, p[2] + dz) for dz in (0.0, 0.008) for p in secs[i]], [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)])
solid("shell", shell.v, shell.f, metal("shell", "#e8ebee", 0.3, 0.0), smooth=True)
solid("wings", wings.v, wings.f, metal("wing", "#eef1f4", 0.55, 0.0), smooth=True)
solid("black", black.v, black.f, NIGHT)
solid("windows", windows.v, windows.f, plain("lit", "#ffc98a", 6.0))
tips = Shape()
tips.box(at(0.09, 0, 1.20), (0.014,) * 3)
tips.box(at(-0.25, 0, 0.98), (0.012,) * 3)
solid("tips", tips.v, tips.f, COOL)
lantern(at(0.0, -0.55, 0.30), 0.5)
lantern(at(-0.02, -0.25, 0.16), 0.5)
lantern(at(-0.02, -0.5, 0.75), 1.6)
plate("boat", (-1.25, 6.0), (-0.172, -0.098, -0.024, 0.030), 4.0)
photograph()
