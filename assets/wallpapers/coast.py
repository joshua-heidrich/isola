"""The coast of isola-real and isola-storm (Blender): three wooded islands with
their villages and a sailing boat, each photographed on its own for sea.py,
which puts them into the sea.

Usage: blender -b -P assets/wallpapers/coast.py -- <directory> <dusk|storm> [samples] [plate,plate]
"""
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from scenery import *          # noqa: E402, F403

# ---- Villages: rows of houses up the slope, a church, a quay with lamps ----
WALLS = [weathered(f"wall{i}", c) for i, c in enumerate(("#dcd3c4", "#cfa468", "#b8694c", "#d9c08c", "#c99186", "#a99f92", "#d6cdb8", "#93a0a6"))]
ROOFS = [weathered(f"roof{i}", c, 0.4, 11.0) for i, c in enumerate(("#8a4a34", "#74392b", "#9a5f42", "#5d4038"))]
SHUTTERS = [plain(f"shutter{i}", c) for i, c in enumerate(("#3d5a4a", "#41566b", "#5a3c2c", "#7c3a30"))]
ROOF, PANE, QUAY, HULL, RIG, TRIM, IRON, CLOTH, PLANK = (plain(*a) for a in (
    ("roof", "#7d4636"), ("pane", "#17161d"), ("quay", "#6a5f5c"), ("hull", "#cfc8c4"), ("rig", "#b5a9a2"), ("trim", "#e2dacb"), ("iron", "#232127"), ("cloth", "#a85a44"), ("plank", "#4d4038")))
# What is on behind a window: how often, color, strength
LAMPLIGHT = ((0.44, "#ffae58", 2.1), (0.22, "#ff8d3e", 1.2), (0.20, "#ffd092", 2.7), (0.125, "#c9722f", 0.5), (0.015, "#b4ccff", 1.3))


def lighthouse(x, y, z, k=1.0):
    place(lathe("tower", [(0.17, 0.0), (0.17, 0.30), (0.125, 0.34), (0.095, 0.98), (0.135, 1.0), (0.135, 1.03), (0.07, 1.04)], 32), plain("tower", "#d9d0c6"), (x, y, z), (k, k, k))
    place(lathe("cap", [(0.10, 1.16), (0.085, 1.19), (0.012, 1.27), (0.001, 1.33)], 32), plain("cap", "#7a2f28"), (x, y, z), (k, k, k))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.048 * k)
    place(bpy.context.object, plain("beacon", "#ffd9a0", 5.0), (x, y, z + 1.1 * k))
    lantern((x, y - 0.2 * k, z + 1.1 * k), 4.0)
    return x, y, z + 1.1 * k


class Town:
    """The bodies of a village, sorted by what they are made of"""

    def __init__(self, seed, bright):
        self.rng, self.bright, self.parts, self.made = np.random.default_rng(seed), bright, {}, []

    def __getitem__(self, mat):
        return self.parts.setdefault(mat, Shape())

    def light(self):
        """The lamp behind some window"""
        k = self.rng.choice(len(LAMPLIGHT), p=[q[0] for q in LAMPLIGHT])
        return "lit", k

    def build(self):
        for mat, shape in self.parts.items():
            if isinstance(mat, tuple):
                kind, k = mat
                mat = plain("lit", LAMPLIGHT[k][1], LAMPLIGHT[k][2] * self.bright) if kind == "lit" else plain("lamp", ("#ffc074", "#ffa24e", "#ffe0b4")[k], 5.0 * self.bright)
            solid("village", shape.v, shape.f, mat)


class House:
    """Boxes in the frame of one building: x along the front, y into it, z up from its floor"""

    def __init__(self, town, at, turn):
        self.town, self.at, self.turn = town, at, turn
        self.c, self.s = math.cos(turn), math.sin(turn)

    def to(self, x, y, z):
        return (self.at[0] + self.c * x - self.s * y, self.at[1] + self.s * x + self.c * y, self.at[2] + z)

    def box(self, mat, x, y, z, w, d, h):
        self.town[mat].box(self.to(x, y, z), (w, d, h), self.turn)

    def gable(self, mat, x, y, z, w, d, rise, across=False):
        self.town[mat].box(self.to(x, y, z), (d, w, 0) if across else (w, d, 0), self.turn + (math.pi / 2 if across else 0), roof=rise)

    def hip(self, mat, x, y, z, w, d, rise):
        i = max(w - d, 0) / 2
        self.town[mat].add([self.to(x + a, y + b, z + c) for a, b, c in ((-w / 2, -d / 2, 0), (w / 2, -d / 2, 0), (w / 2, d / 2, 0), (-w / 2, d / 2, 0), (-i, 0, rise), (i, 0, rise))],
                           [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4)])

    def window(self, x, z, face, w=0.036, h=0.060, on=False, shutters=None, side=0):
        """In the front, or with `side` -1, 1 in one of the walls beside it; `face`: how far out that wall is"""
        def put(mat, a, dz, wide, high, out):
            if side:
                self.box(mat, side * (face + out / 2), x + a, z + dz, out, wide, high)
            else:
                self.box(mat, x + a, -face - out / 2, z + dz, wide, out, high)
        put(TRIM, 0, -0.007, w + 0.013, h + 0.014, 0.003)
        put(self.town.light() if on else PANE, 0, 0, w, h, 0.006)
        put(TRIM, 0, 0, 0.004, h, 0.008)                         # the bar in its middle
        if shutters:
            for e in (-1, 1):
                put(shutters, e * (w / 2 + 0.011), -0.002, 0.016, h + 0.004, 0.009)


def dwelling(town, at, turn, w, d, floors, awake, shop=False):
    """One house with everything that is large enough to be seen"""
    r, house = town.rng, House(town, at, turn)
    wall, roof = WALLS[r.integers(len(WALLS))], ROOFS[r.integers(len(ROOFS))]
    shutters = SHUTTERS[r.integers(len(SHUTTERS))] if r.random() < 0.6 else None
    storey, h = 0.13, 0.13 * floors + 0.03
    house.box(wall, 0, 0, -0.25, w, d, h + 0.25)
    house.box(STONE, 0, 0, -0.25, w + 0.008, d + 0.008, 0.275)
    if floors > 2 and r.random() < 0.6:
        house.box(TRIM, 0, 0, storey + 0.008, w + 0.010, d + 0.010, 0.010)
    house.box(TRIM, 0, 0, h, w * 1.05, d * 1.07, 0.014)
    kind, rise = r.random(), r.uniform(0.10, 0.16)
    if kind < 0.50:
        house.gable(roof, 0, 0, h + 0.014, w * 1.07, d * 1.16, rise)
    elif kind < 0.72:                                           # its gable toward the sea
        house.gable(roof, 0, 0, h + 0.014, w * 1.10, d * 1.10, rise * 1.1, across=True)
        house.town[wall].add([house.to(a, -d / 2, h + b) for a, b in ((-w / 2, 0.014), (w / 2, 0.014), (0, rise * 1.0))], [(0, 1, 2)])
        house.window(0, h + 0.028, d / 2, 0.026, 0.040, r.random() < awake * 0.6)
    elif kind < 0.92:
        house.hip(roof, 0, 0, h + 0.014, w * 1.08, d * 1.14, rise * 0.9)
    else:                                                       # a terrace on top
        house.box(wall, 0, -d / 2 + 0.01, h + 0.014, w, 0.02, 0.05)
        house.box(wall, 0.2 * w, 0.1 * d, h, 0.4 * w, 0.5 * d, 0.13)
    if kind < 0.92 and r.random() < 0.8:
        x = r.choice((-1, 1)) * r.uniform(0.2, 0.36) * w
        house.box(wall, x, 0.04, h, 0.040, 0.045, rise + 0.07)
        house.box(STONE, x, 0.04, h + rise + 0.07, 0.050, 0.055, 0.010)
    if kind < 0.50 and w > 0.36 and r.random() < 0.45:          # dormers
        for x in ((-0.2 * w, 0.2 * w) if r.random() < 0.6 else (0.0,)):
            house.box(wall, x, -0.24 * d, h + 0.02, 0.066, 0.12, 0.072)
            house.gable(roof, x, -0.24 * d, h + 0.092, 0.084, 0.15, 0.032, across=True)
            house.window(x, h + 0.030, 0.24 * d + 0.06, 0.030, 0.046, r.random() < awake)
    # Someone is at home, or nobody is
    home = awake * r.choice((0.15, 1.0, 1.7), p=(0.3, 0.45, 0.25))
    cols = max(int(round(w / 0.112)), 2)
    xs = (np.arange(cols) - (cols - 1) / 2) * w * 0.86 / cols
    for floor in range(floors):
        z = floor * storey + 0.045
        if floor == 0 and shop:
            for x in (np.arange(max(cols - 1, 2)) - (max(cols - 1, 2) - 1) / 2) * w * 0.92 / max(cols - 1, 2):
                house.window(x, 0.012, d / 2, 0.082, 0.088, r.random() < 0.8)
            if r.random() < 0.7:
                y = -d / 2
                town[CLOTH if r.random() < 0.5 else shutters or TRIM].add(
                    [house.to(a, b, c) for a, b, c in ((-0.46 * w, y, 0.135), (0.46 * w, y, 0.135), (0.46 * w, y - 0.09, 0.108), (-0.46 * w, y - 0.09, 0.108))], [(0, 1, 2, 3), (3, 2, 1, 0)])
            continue
        door = r.integers(cols) if floor == 0 else -1
        for i, x in enumerate(xs):
            if i == door:
                house.box(shutters or PLANK, x, -d / 2 - 0.004, 0.0, 0.046, 0.008, 0.092)
            elif r.random() < 0.94:
                house.window(x, z, d / 2, on=r.random() < home, shutters=shutters)
        for side in (-1, 1):
            for y in ((-0.22 * d, 0.22 * d) if d > 0.36 else (0.0,)):
                if r.random() < 0.7:
                    house.window(y, z, w / 2, on=r.random() < home, side=side)
        if 0 < floor < floors and r.random() < 0.16:            # a balcony
            x = xs[r.integers(cols)]
            house.box(TRIM, x, -d / 2 - 0.025, z - 0.012, 0.11, 0.05, 0.008)
            house.box(IRON, x, -d / 2 - 0.049, z + 0.026, 0.11, 0.002, 0.004)
            for a in np.linspace(-0.052, 0.052, 7):
                house.box(IRON, x + a, -d / 2 - 0.049, z - 0.004, 0.0025, 0.002, 0.032)
    return house, h


def church(town, at, turn, k, bright):
    """Nave, aisle, apse and a tower with bells and a clock"""
    house = House(town, at, turn)
    b = lambda mat, *a: house.box(mat, *(k * q for q in a))  # noqa: E731
    wall, roof = WALLS[0], ROOFS[0]
    b(STONE, 0.0, 0.0, -0.4, 0.92, 0.62, 0.43)
    b(wall, 0.0, 0.06, 0.0, 0.88, 0.40, 0.50)
    b(TRIM, 0.0, 0.06, 0.50, 0.92, 0.44, 0.018)
    house.gable(roof, 0, 0.06 * k, 0.518 * k, 0.94 * k, 0.47 * k, 0.22 * k)
    b(wall, 0.0, -0.22, 0.0, 0.88, 0.18, 0.24)
    town[roof].add([house.to(*(k * q for q in p)) for p in ((-0.46, -0.33, 0.235), (0.46, -0.33, 0.235), (0.46, -0.135, 0.33), (-0.46, -0.135, 0.33))], [(0, 1, 2, 3)])
    warm = ("lit", 1)
    for x in np.linspace(-0.33, 0.33, 6):
        b(TRIM, x, -0.142, 0.345, 0.052, 0.004, 0.125)
        b(warm, x, -0.145, 0.352, 0.034, 0.004, 0.105)
        b(TRIM, x + 0.066, -0.325, 0.0, 0.020, 0.03, 0.20)      # buttresses
        b(warm if abs(x) > 0.1 else ("lit", 3), x, -0.313, 0.075, 0.030, 0.004, 0.095)
    town[wall].rod(house.to(0.44 * k, 0.06 * k, 0), house.to(0.44 * k, 0.06 * k, 0.40 * k), 0.17 * k, sides=16)
    town[roof].rod(house.to(0.44 * k, 0.06 * k, 0.40 * k), house.to(0.44 * k, 0.06 * k, 0.52 * k), 0.19 * k, 0.004, 16)
    # The tower
    x = -0.57
    b(wall, x, -0.02, -0.3, 0.27, 0.27, 1.42)
    for z, out in ((0.40, 0.012), (0.80, 0.012), (1.10, 0.030)):
        b(TRIM, x, -0.02, z, 0.27 + out, 0.27 + out, 0.020)
    for e in (-0.055, 0.055):                                   # where the bells hang
        b(TRIM, x + e, -0.157, 0.875, 0.068, 0.004, 0.185)
        b(PANE, x + e, -0.160, 0.880, 0.050, 0.004, 0.170)
        b(("lit", 3), x + e, -0.163, 0.880, 0.050, 0.003, 0.035)
        house.box(PANE, (x + 0.137) * k, (e - 0.02) * k, 0.880 * k, 0.004, 0.050 * k, 0.170 * k)
    for r0, out, mat in ((0.072, 0.004, TRIM), (0.058, 0.007, ("lit", 0))):
        town[mat].rod(house.to(x * k, -0.150 * k, 0.665 * k), house.to(x * k, (-0.155 - out) * k, 0.665 * k), 0, r0 * k, 20)
        town[mat].rod(house.to(x * k, (-0.155 - out) * k, 0.665 * k), house.to(x * k, (-0.156 - out) * k, 0.665 * k), r0 * k, 0, 20)
    for a, len_ in ((0.9, 0.046), (-1.1, 0.034)):
        town[IRON].rod(house.to(x * k, -0.166 * k, 0.665 * k), house.to((x + len_ * math.sin(a)) * k, -0.166 * k, (0.665 + len_ * math.cos(a)) * k), 0.005 * k, sides=4)
    b(TRIM, x, -0.157, 0.18, 0.040, 0.004, 0.11)
    b(PANE, x, -0.160, 0.185, 0.026, 0.004, 0.10)
    town[wall].rod(house.to(x * k, -0.02 * k, 1.12 * k), house.to(x * k, -0.02 * k, 1.22 * k), 0.125 * k, sides=8)
    town[roof].rod(house.to(x * k, -0.02 * k, 1.22 * k), house.to(x * k, -0.02 * k, 1.68 * k), 0.150 * k, 0.004, 8)
    town[IRON].rod(house.to(x * k, -0.02 * k, 1.66 * k), house.to(x * k, -0.02 * k, 1.79 * k), 0.005 * k, sides=4)
    b(IRON, x, -0.02, 1.735, 0.050, 0.008, 0.009)
    for a, c, z, e in ((-0.62, -0.75, 0.05, 2.6), (-0.2, -0.85, 0.02, 1.5), (0.3, -0.85, 0.02, 1.5), (-0.62, -0.42, 0.95, 0.5)):
        lantern(house.to(a * k, c * k, z * k), e * bright)      # somebody lights it from below


def village(ground, left, right, y0, y1, rows, seed, bright=1.0, lamp=0.030, awake=0.40, boats=0, spire=None):
    """Houses side by side in `rows` that follow the shore up the slope, with
    lanes of steps between them. From far away the lights are `bright`er and
    the lamps larger than they are, or they would be lost. Returns the line of
    the quay and what is built on, for the woods to stay away from."""
    town, taken, green = Town(seed, bright), [], []
    r, glow, wide = town.rng, bright ** 0.8, right - left
    line = [(px, shore(ground, px, y0, y1)) for px in np.linspace(left - 0.5, right + 0.3, 40)]
    line = np.array([p for p in line if p[1] is not None], float)
    line[:, 1] = np.convolve(np.pad(line[:, 1], 4, mode="edge"), np.ones(9) / 9, "valid") - 0.25
    edge = lambda px: float(np.interp(px, line[:, 0], line[:, 1]))  # noqa: E731
    along = lambda px: math.atan2(edge(px + 0.4) - edge(px - 0.4), 0.8)  # noqa: E731

    def post(px, py, z, power, tall=0.26):
        """A street lamp; no two burn alike"""
        town[IRON].rod((px, py, z), (px, py, z + tall), 0.006, 0.004, 5)
        size = lamp * r.uniform(0.75, 1.15)
        town["lamp", int(r.choice(3, p=(0.55, 0.3, 0.15)))].box((px, py, z + tall), (size, size, size * 1.2))
        town[IRON].box((px, py, z + tall + size * 1.2), (size * 1.3, size * 1.3, 0.006))
        lantern((px, py + 0.02, z + tall + size * 1.2 + 0.05), power * r.uniform(0.7, 1.2) * glow)

    cx = cy = None
    if spire is not None:                                       # on a height of its own in the middle of it
        ys = edge(spire) + np.linspace(1.2, 5.5, 60)
        cx, cy = spire, float(ys[np.argmin(np.abs(ground(np.full(60, spire), ys) - 1.05))])
        k = 1.12
        church(town, (cx, cy, float(ground(cx, cy)) + 0.10), 0.10, k, glow)
        taken += [(cx + a, cy + b, 0.55) for a in (-0.6, 0.0, 0.5) for b in (-0.5, 0.1)]
    lanes = [left + wide * (i + r.uniform(0.3, 0.7)) / max(round(wide / 4.4), 1) for i in range(max(round(wide / 4.4), 1))]
    for row in range(rows):
        inset = wide * 0.42 * (row / rows) ** 1.6
        px, stop = left + inset * r.uniform(0.6, 1.2), right - inset * r.uniform(0.6, 1.2)
        while px < stop:
            w = r.uniform(0.30, 0.46) if row else r.uniform(0.34, 0.56)
            x, px = px + w / 2, px + w + (0.004 if r.random() < 0.72 - 0.05 * row else r.uniform(0.06, 0.26))
            y = edge(x) + 0.98 + row * 0.74 + r.normal(0, 0.045)
            h0 = float(ground(x, y))
            near = cx is not None and abs(x - cx + 0.05) < 0.92 and -0.95 < y - cy < 0.62
            if any(abs(x - q - 0.05 * math.sin(3 * row + q)) < w / 2 + 0.05 for q in lanes) or not 0.0 < h0 < 2.9 or near or r.random() < 0.02 + 0.035 * row:
                if 0.05 < h0 < 2.9 and not near and r.random() < 0.6:
                    green.append((x, y, h0, r.uniform(0.28, 0.46)))
                continue
            d = r.uniform(0.32, 0.42)
            floors = int(r.choice((2, 3, 4), p=((0.12, 0.53, 0.35) if row == 0 else (0.36, 0.50, 0.14) if row < 4 else (0.66, 0.32, 0.02))))
            turn = along(x) + r.normal(0, 0.05 if row == 0 else 0.10)
            house, h = dwelling(town, (x, y, max(h0, 0.10) + 0.01), turn, w, d, floors, awake, shop=row == 0 and r.random() < 0.6)
            taken.append((x, y, 0.36))
            if r.random() < (0.5 if row else 0.3):              # a lamp at the corner
                a = r.choice((-1, 1)) * w * 0.42
                size = lamp * 0.7
                house.box(("lamp", int(r.integers(2))), a, -d / 2 - 0.035, 0.150, size, size, size)
                lantern(house.to(a, -d / 2 - 0.11, 0.155), r.uniform(0.45, 1.3) * glow)
        # What holds the terrace: a wall of field stones
        for a, b in zip(line[:-1], line[1:]):
            if row and wide > 8 and left + inset < a[0] < right - inset:
                y = (a[1] + b[1]) / 2 + 0.98 + row * 0.74 - 0.30
                z = float(ground((a[0] + b[0]) / 2, y))
                town[STONE].box(((a[0] + b[0]) / 2, y, z - 0.25), (np.hypot(*(b - a)) * 1.03, 0.05, 0.31), math.atan2(b[1] - a[1], b[0] - a[0]))
    for q in lanes:                                             # lamps up the steps
        for row in range(rows - 1):
            x, y = q + 0.05 * math.sin(3 * row + q), edge(q) + 1.30 + row * 0.74
            z = float(ground(x, y))
            taken.append((x, y, 0.25))
            if 0.05 < z < 2.6 and r.random() < 0.62 and left + wide * 0.42 * (row / rows) ** 1.6 < q < right - wide * 0.42 * (row / rows) ** 1.6:
                post(x, y, z - 0.02, 0.9, 0.20)

    # The quay: paved, with an edge of lighter stone
    for a, b in zip(line[:-1], line[1:]):
        mid, way = (a + b) / 2, b - a
        turn, far = math.atan2(way[1], way[0]), np.hypot(*way) * 1.05
        town[QUAY].box((mid[0], mid[1] + 0.35, -0.2), (far, 0.9, 0.31), turn)
        town[TRIM].box((mid[0], mid[1] - 0.09, 0.105), (far, 0.05, 0.014), turn)
    px = line[0][0] + 0.4
    while px < line[-1][0] - 0.2:
        post(px, edge(px) + 0.02, 0.11, 2.3)
        px += r.uniform(0.62, 0.98) if wide > 8 else r.uniform(0.8, 1.3)
    if not STORM and wide > 8:                                  # a terrace on the quay, with bulbs over the tables
        for x in (left + 0.52 * wide, left + 0.60 * wide, left + 0.68 * wide):
            for t in np.linspace(0, 1, 15):
                y = edge(x + 0.8 * t) + 0.28 + 0.16 * math.sin(9 * x)
                town["lamp", 0].box((x + 0.8 * t, y, 0.36 - 0.24 * t * (1 - t)), (0.009,) * 3)
            lantern((x + 0.4, edge(x + 0.4) + 0.25, 0.30), 0.8)
    for x in (left + wide * q for q in ((0.24, 0.47, 0.80) if boats > 8 else (0.5,) if boats else ())):      # jetties
        y, reach = edge(x), 1.5
        town[PLANK].box((x, y - reach / 2, 0.075), (0.13, reach, 0.016))
        for b in np.linspace(0.1, reach - 0.03, 7):
            for e in (-0.06, 0.06):
                town[PLANK].rod((x + e, y - b, -0.1), (x + e, y - b, 0.115), 0.010, sides=5)
        post(x + 0.05, y - reach + 0.05, 0.09, 1.2, 0.17)
    for i in range(boats):                                      # at their moorings, masts bare
        px = r.uniform(left + 0.5, right + 4.0)
        size, turn = r.uniform(0.45, 0.85), r.normal(0.0, 0.35) + (math.pi if r.random() < 0.5 else 0)
        put = hull(town[HULL if r.random() < 0.7 else SHUTTERS[r.integers(len(SHUTTERS))]], (px, edge(px) - r.uniform(0.35, 2.3), 0.0), size, turn)
        fishes = r.random() < 0.3
        if not fishes:
            for a, b, r0, r1, sides in (((0.05, 0, 0.1), (0.03, 0, 1.25), 0.012, 0.007, 5), ((0.04, 0, 0.27), (-0.38, 0, 0.25), 0.012, 0.009, 5),
                                        ((0.03, 0, 1.22), (0.49, 0, 0.13), 0.0022, 0.0022, 3), ((0.03, 0, 1.22), (-0.48, 0, 0.13), 0.0022, 0.0022, 3)):
                town[RIG].rod(put(*(q * size for q in a)), put(*(q * size for q in b)), r0, r1, sides)
            if r.random() < 0.3:
                town["lamp", 2].box(put(0.03 * size, 0, 1.27 * size), (0.016,) * 3)
        cabin = (0.20, 0.16, 0.19) if fishes else (0.34, 0.17, 0.09)
        town[TRIM].box(put(0.0, 0, 0.1 * size), tuple(q * size for q in cabin), turn)
        if fishes:
            town[RIG].rod(put(-0.1 * size, 0, 0.1 * size), put(-0.16 * size, 0, 0.62 * size), 0.007, 0.004, 5)
        if r.random() < 0.35:
            for a in (-0.06, 0.06):
                for e in (-1, 1):
                    town[town.light()].box(put(a * size, e * cabin[1] / 2 * size, (0.1 + cabin[2] * 0.45) * size), (0.05 * size, 0.004, 0.035 * size), turn)
    town.build()
    for name, share, tall in (("cypress", 0.45, 1.5), ("oak", 0.35, 1.0), ("bush", 0.2, 0.9)):      # gardens
        pick, green = green[:math.ceil(len(green) * share)], green[math.ceil(len(green) * share):]
        if pick:
            strew("garden", next(m for n_, _, m in WOOD if n_ == name), GREEN, [(x, y, z - 0.02, q * tall) for x, y, z, q in pick])
    return line, taken + [(p[0], p[1] + 0.35, 0.65) for p in line]


def cottages(ground, spots, bright, lamp):
    """Single lights in the woods: a farm, a chapel, a lamp at a path"""
    lights, walls, roofs = Shape(), Shape(), Shape()
    for px, py in spots:
        z = float(ground(px, py))
        if z > 0.2:
            h = z + 0.44                                        # just over the trees
            walls.box((px, py, z), (0.36, 0.3, 0.52))
            roofs.box((px, py, z + 0.52), (0.40, 0.36, 0), roof=0.13)
            lights.box((px - 0.07, py - 0.155, h - lamp / 2), (lamp, 0.004, lamp))
            lights.box((px + 0.08, py - 0.155, h - lamp / 2), (lamp, 0.004, lamp))
            lantern((px + 0.05, py - 0.32, h), 0.5)
    solid("walls", walls.v, walls.f, WALLS[1])
    solid("roofs", roofs.v, roofs.f, ROOF)
    solid("lights", lights.v, lights.f, plain("lit", "#ffae58", 4.0 * bright))


# ---- The island with the harbor ----
ground, plant = island(-34.5, 74, 22.0, 13.0, 6.0, ((-0.14, 0.12, 0.32, 0.92), (0.20, 0.05, 0.28, 0.62), (-0.60, 0.0, 0.30, 0.62), (0.48, -0.08, 0.24, 0.38)), 26.1, 16000, 0.50, bays=((0.12, 0.72),))
line, taken = village(ground, -31.0, -20.0, 61.0, 79.0, 9, 5, bright=1.3, lamp=0.030, boats=20, spire=-26.6)
plant(taken)
cottages(ground, ((-38.5, 70), (-44, 69), (-41, 73), (-34, 72.5), (-24, 74), (-49, 70)), 1.0, 0.05)
# Mole: heaped stones out into the water, the light at its end
t = np.linspace(0, 1, 240)
start = np.array([line[-1][0] + 0.6, line[-1][1] + 0.6])
mole = np.stack([start[0] + 6.6 * t, start[1] - 3.6 * t ** 1.7], -1)
heap = [(px + rng.normal(0, 0.17), py + rng.normal(0, 0.24), rng.uniform(-0.12, 0.05), rng.uniform(0.16, 0.34)) for px, py in mole for _ in range(4)]
strew("boulder", boulder, STONE, heap + rocks(ground, -56, -13, 60, 80, 2600, but=((-31.6, -19.8),)))
wall = Shape()
for a, b in zip(mole[:-6:6], mole[6::6]):
    mid, along = (a + b) / 2, b - a
    wall.box((mid[0], mid[1], -0.1), (np.hypot(*along) * 1.08, 0.24, 0.36), math.atan2(along[1], along[0]))
solid("mole", wall.v, wall.f, QUAY)
HARBOR, MIDDLE, RIGHT = (-15.0, 50.0), (-20.0, 130.0), (28.0, 115.0)
x, y, z = lighthouse(*mole[-1], 0.1)
BEACONS.append((x + HARBOR[0], y + HARBOR[1], z))
plate("harbor", HARBOR, (-0.56, -0.19, -0.010, 0.056), 1.6)

# ---- The one in the middle, far out: two villages ----
ground, plant = island(-46, 260, 36.0, 15.0, 9.0, ((-0.34, 0.0, 0.26, 0.60), (0.02, 0.1, 0.26, 0.80), (0.32, 0.0, 0.22, 0.46), (0.62, 0.0, 0.18, 0.24)), 16.9, 12000, 0.62, bays=((-0.36, 0.02), (0.34, 0.60)))
_, first = village(ground, -57.0, -47.0, 245, 266, 6, 7, bright=4.0, lamp=0.062, spire=-52.5)
_, second = village(ground, -32.5, -25.5, 245, 266, 5, 8, bright=4.0, lamp=0.062)
plant(first + second)
cottages(ground, ((-62, 254), (-43, 254), (-40, 257), (-66, 256), (-22, 257), (-36, 256)), 3.0, 0.11)
strew("boulder", boulder, STONE, rocks(ground, -80, -12, 245, 266, 1500))
plate("middle", MIDDLE, (-0.262, -0.055, -0.004, 0.034), 1.6)

# ---- The one on the right, with a lighthouse on its cape ----
ground, plant = island(50, 185, 24.0, 11.0, 7.6, ((-0.10, 0.0, 0.28, 0.62), (0.34, 0.05, 0.30, 1.00), (-0.48, 0.0, 0.22, 0.32)), 42.3, 9000, 0.58, bays=((-0.62, -0.22),))
_, taken = village(ground, 36.0, 44.5, 174, 190, 6, 9, bright=2.9, lamp=0.052, boats=5, spire=40.6)
plant(taken)
cottages(ground, ((47, 181), (42, 183), (50, 180), (33, 182.5)), 2.4, 0.09)
strew("boulder", boulder, STONE, rocks(ground, 27, 74, 174, 190, 1500))
px = next(q for q in np.linspace(26, 40, 200) if shore(ground, q, 174, 190) is not None) + 0.5
py = shore(ground, px, 174, 190) + 0.5
x, y, z = lighthouse(px, py, float(ground(px, py)) - 0.05, 1.5)
BEACONS.append((x + RIGHT[0], y + RIGHT[1], z))
plate("right", RIGHT, (0.150, 0.300, -0.005, 0.040), 1.6)

# ---- The boat that sails home ----
LONG, TURN = 0.66, math.pi - 0.30
BOAT, HEEL = (-2.95, 11.0, 0.0), (0.34 if STORM else 0.13)
body, spars = Shape(), Shape()
put = hull(body, BOAT, LONG, TURN, heel=HEEL)
at = lambda x, y, z: put(LONG * x, LONG * y, LONG * z)  # noqa: E731
body.add([at(*p) for p in ((-0.18, -0.08, 0.07), (0.16, -0.06, 0.07), (0.16, 0.06, 0.07), (-0.18, 0.08, 0.07),
                           (-0.16, -0.065, 0.142), (0.10, -0.05, 0.128), (0.10, 0.05, 0.128), (-0.16, 0.065, 0.142))],
         [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)])
TOP = 1.38
spars.rod(at(0.08, 0, 0.08), at(0.06, 0, TOP), 0.0075, 0.0045)
boom = (-0.40, 0.13, 0.235)
spars.rod(at(0.075, 0, 0.225), at(*boom), 0.006, 0.005)
for a, b in (((0.06, 0, TOP), (0.52, 0, 0.14)), ((0.06, 0, TOP), (-0.49, 0, 0.13)), ((0.065, 0, 0.98), (0.05, 0.13, 0.11)), ((0.065, 0, 0.98), (0.05, -0.13, 0.11))):
    spars.rod(at(*a), at(*b), 0.0013, sides=4)
solid("boat", body.v, body.f, plain("boat", "#4a4550"))
stripe = Shape()
for e in (-1, 1):      # a light band along the hull
    ks = np.linspace(0.02, 0.97, 24)
    edge_ = [0.145 * (1 - max(0, (k - 0.42) / 0.58) ** 1.9) * (0.40 + 0.60 * math.sin(min(k / 0.42, 1) * math.pi / 2)) + 0.0015 for k in ks]
    rail = [0.088 * (1 + 0.42 * (2 * k - 0.70) ** 2) for k in ks]
    stripe.add([at(k - 0.5 + 0.03 * k ** 7, e * w_, t_ * q_) for q_ in (0.62, 0.78) for k, w_, t_ in zip(ks, edge_, rail)],
               [(i, i + 1, 25 + i, 24 + i) for i in range(23)])
solid("stripe", stripe.v, stripe.f, plain("stripe", "#c9bfba"))
solid("spars", spars.v, spars.f, plain("spars", "#2c2226"))
solid("skipper", *(lambda s: (s.v, s.f))(crown([(0, 0, 0.55, 0.16, 1.7), (0, 0, 0.93, 0.085, 1.2)], 5, rough=0.05)), plain("skipper", "#1d1c26"), smooth=True)
crew = bpy.data.objects["skipper"]
crew.location, crew.scale = at(-0.30, -0.02, 0.07), (0.092,) * 3


def sail(name, tack, clew, head, belly, roach=0.0):
    """Cloth between three corners, filled by the wind"""
    A, B, C = (np.array(p, float) for p in (tack, clew, head))
    rows_, cols_ = 26, 14
    v = []
    for i in range(rows_):
        h = i / (rows_ - 1)
        lo, hi = A + (C - A) * h, B + (C - B) * h
        hi = hi + (B - A) / np.linalg.norm(B - A) * roach * math.sin(math.pi * h) * (1 - 0.3 * h)
        for j in range(cols_):
            k_ = j / (cols_ - 1)
            p = lo + (hi - lo) * k_
            p[1] += belly * math.sin(math.pi * k_ ** 0.8) * (0.35 + math.sin(math.pi * min(h + 0.12, 1)))
            v.append(at(*p))
    f = [(i * cols_ + j, i * cols_ + j + 1, (i + 1) * cols_ + j + 1, (i + 1) * cols_ + j) for i in range(rows_ - 1) for j in range(cols_ - 1)]
    solid(name, v, f, cloth, smooth=True)


cloth, n = material("cloth")
seams = n.math("FRACT", n.mul(n.xyz(n.add("NewGeometry").outputs["Position"])[2], 11.0))
tone = n.mix(n.mul(n.step(seams, 0.07, 0.03), 0.35), lin("#f4e6d2"), lin("#8c7768"))
weave, shine = n.add("BsdfDiffuse", Color=tone).outputs[0], n.add("BsdfTranslucent", Color=tone).outputs[0]
both = n.add("MixShader", Fac=0.62)
n.tree.links.new(weave, both.inputs[1])
n.tree.links.new(shine, both.inputs[2])
n.out(both.outputs[0])
REEF = 0.60 if STORM else 1.0         # as much cloth as the wind allows
sail("main", (0.065, 0.0, 0.25), (-0.38, 0.125, 0.255), (0.055, 0.0, 0.25 + (TOP - 0.28) * REEF), 0.055, roach=0.05)
if STORM:
    sail("jib", (0.40, 0.0, 0.30), (0.12, 0.09, 0.27), (0.17, 0.0, 0.88), 0.045)
else:
    sail("jib", (0.50, 0.0, 0.17), (0.02, 0.12, 0.22), (0.085, 0.0, TOP - 0.16), 0.075)
lights = Shape()                      # at the top of the mast, and somebody cooks
lights.box(at(0.06, 0, TOP + 0.015), (0.010,) * 3)
for k in (-0.09, 0.0, 0.07):
    lights.box(at(k, 0.0735 - 0.08 * (k + 0.09), 0.100), (0.026, 0.006, 0.012), TURN)
solid("lights", lights.v, lights.f, plain("lit", "#ffb868", 7.0))
plate("boat", (-1.25, 6.0), (-0.164, -0.106, -0.024, 0.026), 4.0)

# What the sun left, on the flanks that face it
if not STORM:
    lamp = bpy.data.lights.new("flank", "SUN")
    lamp.energy, lamp.color, lamp.angle = 2.6, (1.0, 0.36, 0.17), 0.08
    flank = bpy.data.objects.new("flank", lamp)
    scene.collection.objects.link(flank)
    flank.rotation_euler = Vector((-0.90, -0.36, -0.20)).to_track_quat("-Z", "Y").to_euler()

photograph()
