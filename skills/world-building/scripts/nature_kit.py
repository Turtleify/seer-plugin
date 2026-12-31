"""Low-poly plants, rocks and set pieces in Blender: leaves from one small painted sheet, everything else shaded by colours painted on the points.

    python ground_textures.py TEX leaves                                    draws the leaf sheet TEX/leaves_c.png
    blender -b -P nature_kit.py -- OUT.glb [seed] --leaves TEX/leaves_c.png [--cards] [--look]
    python ../../modeling/scripts/studio_preview.py OUT.glb
A starting kit that shows the method, not a library: change the shapes and colours to fit the reference of the place.
What makes it read as nature and not as plastic:
 - each leaf card shows a whole sprig, so 40 cards look like 1000 leaves; its normals point away from the middle of the crown, so a crown is lit like one soft ball
 - light to dark is six steps drawn on the sheet: sunny sprigs high and outside, blue-green ones low and inside, never black (a cut-out picture hides painted point colours)
 - matte: SmoothPlastic shines, so painted pieces get a plain white roughness picture (studio_preview.py does it)
 - rocks are big planes with worn light edges, lighter on top, cooler below; cliff walls are blocks stacked in layers, set against the terrain to hide its lumps
 - leaves that can rustle: a crown is cut into three sets that sit through each other (Tree1Leaves1..3). Each shivers in its own time, so neighbouring sprigs slide past each other
 - two or three shapes per kind, turned and resized by the placer, with a little change of colour in Studio
"""
import math, os, sys
import bpy, bmesh
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]; OUT = os.path.abspath(args[0]); R = np.random.default_rng(int(args[1]) if len(args) > 1 and args[1].isdigit() else 4)
if "--leaves" not in args: raise SystemExit("needs --leaves SHEET.png: python ground_textures.py OUTDIR leaves")
bpy.ops.wm.read_factory_settings(use_empty=True)
lin = lambda c: tuple((v / 255) ** 2.2 for v in c)
mix = lambda a, b, t: tuple(x + (y - x) * max(0, min(1, t)) for x, y in zip(a, b))
unit = lambda v: v / (np.linalg.norm(v) + 1e-9)


BARKS = (0.625, 0.125)  # a spot on the sheet for faces that need no picture of their own
LEAF = bpy.data.materials.new("Leaf"); LEAF.use_nodes = True; _t = LEAF.node_tree; _i = _t.nodes.new("ShaderNodeTexImage"); _i.image = bpy.data.images.load(os.path.abspath(args[args.index("--leaves") + 1])); _p = _t.nodes["Principled BSDF"]; _p.inputs["Roughness"].default_value = 1; _t.links.new(_i.outputs[0], _p.inputs["Base Color"]); _t.links.new(_i.outputs[1], _p.inputs["Alpha"])


class Mesh:  # collects triangles with a normal and a colour per corner
    def __init__(self): self.v, self.f, self.n, self.c, self.u = [], [], [], [], []

    def tri(self, pts, normals, colours, uv=None):
        k = len(self.v); self.u += uv or [BARKS] * len(pts); self.v += [tuple(p) for p in pts]; self.n += [tuple(n) for n in normals]; self.c += list(colours); self.f.append(tuple(range(k, k + len(pts))))

    def tube(self, path, radii, sides, low, high):
        rings = []; path = [np.array(p, float) for p in path]
        for i, p in enumerate(path):
            d = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]); a = unit(np.cross(d, [0.3, 1, 0.1])); b = np.cross(d, a); rings.append([(p + (a * math.cos(q) + b * math.sin(q)) * radii[i], a * math.cos(q) + b * math.sin(q)) for q in np.arange(sides) * 2 * math.pi / sides])
        for i in range(len(rings) - 1):
            for j in range(sides):
                q = [rings[i][j], rings[i][(j + 1) % sides], rings[i + 1][(j + 1) % sides], rings[i + 1][j]]; t = [i / (len(rings) - 1)] * 2 + [(i + 1) / (len(rings) - 1)] * 2; g = 0.8 + 0.35 * ((j * 7 + i * 3) % 5) / 5; self.tri([x[0] for x in q], [x[1] for x in q], [tuple(v * g for v in mix(low, high, w)) for w in t], [(0.5 + 0.25 * (0.04 + 0.92 * x), 0.25 * (0.04 + 0.92 * w)) for x, w in zip((j / sides, (j + 1) / sides, (j + 1) / sides, j / sides), t)])

    def sprigs(self, centre, size, count, card, crown, reach, flat=0.72, tone=0.0, sun=(0.35, -0.3, 0.88), into=None):  # leaf cards on a ball; crown and reach: middle and size of the whole plant; into: meshes that take turns
        centre, crown, sun = np.array(centre, float), np.array(crown, float), unit(np.array(sun))
        for i in range(count):
            z = 1 - 1.62 * (i + 0.5) / count; a = i * 2.39996 + R.normal(0, 0.2); w = math.sqrt(max(0, 1 - z * z)); d = np.array([math.cos(a) * w, math.sin(a) * w, z]); p = centre + d * np.array([size, size, size * flat]) * R.uniform(0.8, 1.02)
            face = unit(d + R.normal(size=3) * 0.42); x = unit(np.cross(face, R.normal(size=3))); y = np.cross(face, x); c = card * R.uniform(0.82, 1.2) * 0.5; n = unit(d * 0.6 + unit(p - crown) * 0.7 + np.array([0, 0, 0.25]))
            lit = 0.5 + 0.32 * float(d @ sun) + 0.3 * float((p - crown)[2]) / reach + tone + R.normal(0, 0.07); k = int(np.clip(round(lit * 5), 0, 5)) * 2 + int(R.random() < 0.5); u0, v0 = (k % 4) / 4, 1 - (k // 4 + 1) / 4
            (into[i % len(into)] if into else self).tri([p - x * c - y * c, p + x * c - y * c, p + x * c + y * c, p - x * c + y * c], [n] * 4, [(1, 1, 1)] * 4, [(u0, v0), (u0 + 0.25, v0), (u0 + 0.25, v0 + 0.25), (u0, v0 + 0.25)])

    def blob(self, centre, size, colour, flat=0.72, cut=1):
        b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=cut, radius=1)
        for f in b.faces: pts = [np.array(v.co) * np.array([size, size, size * flat]) + centre for v in f.verts]; ns = [np.array(v.co) for v in f.verts]; self.tri(pts, ns, [mix(tuple(x * 0.6 for x in colour), colour, 0.5 + 0.5 * n[2]) for n in ns], [(0.875, 0.125 + 0.11 * n[2]) for n in ns])
        b.free()

    def build(self, name, leafy=False):
        me = bpy.data.meshes.new(name); me.from_pydata(self.v, [], self.f); a = me.uv_layers.new(name="UV"); a.data.foreach_set("uv", np.array(self.u, np.float32).ravel()); a = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.array([(*c[:3], 1) for c in self.c], np.float32).ravel()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices(self.n); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.data.materials.append(LEAF) if leafy else None; print(f"{name}: {sum(len(f) - 2 for f in self.f)} triangles"); return ob


def chunk(m, r, half, cuts, at, turn, dark, light, top=None, span=None, bevel=0.05, keep=(0.62, 0.98), tile=16, lean=(0, 0)):  # one stone: a box cut by planes, edges worn light. half: half sizes. span: height range the colours run over
    b = bmesh.new(); bmesh.ops.create_cube(b, size=2)
    for _ in range(cuts):
        n = unit(r.normal(size=3) * np.array([1, 1, 0.75])); d = r.uniform(*keep) * (1 + 0.45 * (np.abs(n).sum() - 1)); g = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=tuple(n * d), plane_no=tuple(n), clear_outer=True); e = [x for x in g["geom_cut"] if isinstance(x, bmesh.types.BMEdge)]
        if e: bmesh.ops.contextual_create(b, geom=e)
    bmesh.ops.bevel(b, geom=b.edges[:], offset=bevel, segments=1, affect="EDGES", profile=0.6); bmesh.ops.triangulate(b, faces=b.faces[:]); cs, sn = math.cos(turn), math.sin(turn); half = np.array(half, float); at = np.array(at, float); area = np.median([f.calc_area() for f in b.faces])
    for f in b.faces:
        edge = f.calc_area() < area * 0.8; pts = []
        for v in f.verts: q = np.array(v.co) * half; q = np.array([q[0] + q[2] * lean[0], q[1] + q[2] * lean[1], q[2] - q[0] * lean[0] - q[1] * lean[1]]); pts.append(np.array([q[0] * cs - q[1] * sn, q[0] * sn + q[1] * cs, q[2]]) + at)
        n = unit(np.cross(pts[1] - pts[0], pts[2] - pts[0])); lo, hi = span or (at[2] - half[2], at[2] + half[2]); shade = r.uniform(-0.03, 0.03); cols = []
        for p in pts: h = (p[2] - lo) / (hi - lo); c = mix(dark, light, 0.16 + 0.44 * h + 0.3 * max(0, n[2]) + 0.08 * n[0] + (0.2 if edge else 0) + shade); cols.append(mix(c, top, 0.6 * min(1, max(0, (n[2] - 0.62) * 2.6)) + r.uniform(-0.12, 0.12) * (n[2] > 0.62)) if top else c)
        flat = int(np.argmax(np.abs(n))); m.tri(pts, [n] * 3, cols, [(float(p[1 if flat == 0 else 0]) / tile, float(p[1 if flat == 2 else 2]) / tile) for p in pts])  # laid on from the side it faces, once every `tile` studs: for a SurfaceAppearance. A MaterialVariant ignores it and goes by its own StudsPerTile
    b.free()


def rock(name, size, cuts, seed, dark, light, top=None, squash=(1, 1, 0.8)): m = Mesh(); chunk(m, np.random.default_rng(seed), np.array(squash) * size, cuts, (0, 0, size * squash[2] * 0.62), 0, dark, light, top, None, 0.05, (0.62, 0.98), 11); return m.build(name)


def cliff(name, seed, wide, tall, columns):  # a wall of blocks in layers; its face looks to -y (Roblox +Z), its back goes into the hill, its foot goes 4 studs under
    r = np.random.default_rng(seed); m = Mesh(); x = -wide / 2
    for i in range(columns):
        w = wide / columns * r.uniform(0.7, 1.4); H = tall * (1 - 0.62 * abs((i + 0.5) / columns * 2 - 1) ** 1.6) * r.uniform(0.72, 1.08); z = -4.0; y = r.uniform(-1.5, 1.5)
        while z < H - 2:  # upper blocks step back a little and hang over now and then
            h = min(r.uniform(0.2, 0.52) * tall, H - z + 1.5); d = r.uniform(5.2, 7.8); up = max(0, (z + h) / tall); chunk(m, r, (w * (0.7 - 0.16 * up), d, h * 0.58), 9, (x + w / 2 + r.uniform(-0.8, 0.8), y + 2.5, z + h / 2), r.uniform(-0.3, 0.3), STONE, PALE, MOSS if z + h > H - 2 else None, (-6, tall), 0.045, (0.74, 1.04), 17, (r.uniform(-0.13, 0.13), r.uniform(-0.05, 0.16))); z += h * 0.93; y += r.uniform(-0.4, 1.6)
        x += w * 0.95
    return m.build(name)


BARK, BARK2 = lin((66, 50, 44)), lin((142, 112, 86)); DEEP, SUN = lin((20, 56, 44)), lin((142, 178, 66)); STONE, PALE, MOSS = lin((92, 84, 92)), lin((206, 190, 166)), lin((112, 134, 68))

def sets(n): return [Mesh() for _ in range(n)]


def leaves(name, parts): [p.build(f"{name}Leaves{i + 1}", True) for i, p in enumerate(parts)]


def tree(k, simple):  # wind-bent: the trunk leans, and the clumps stream the same way
    global R; R = np.random.default_rng(100 + k); m = Mesh(); loose = None if simple else sets(3); H = (21, 26, 17)[k]; lean = (6.5, 5.0, 8.5)[k]; path = [np.array([lean * (t ** 1.7), math.sin(t * 5 + k * 2) * 0.7, H * t * 0.74 - 1.2]) for t in np.linspace(0, 1, 7)]; m.tube(path, [1.5, 1.02, 0.86, 0.74, 0.62, 0.48, 0.3], 4 if simple else 7, BARK, BARK2)
    for a in range(0 if simple else 5): q = a * 1.256 + k; m.tube([(math.cos(q) * 0.7, math.sin(q) * 0.7, 0.9), (math.cos(q) * 2.3, math.sin(q) * 2.3, -0.7)], [0.62, 0.16], 5, BARK, BARK)
    spots = [(0.0, 0.0, 0.0, 4.6), (4.6, 1.8, -1.6, 3.7), (3.4, -3.6, -1.0, 3.6), (-3.4, 2.4, -1.8, 3.4), (-2.6, -2.9, -1.4, 3.3), (1.6, 0.4, 2.8, 3.4), (6.9, -0.9, -2.7, 2.6)][: (7, 7, 5)[k]]
    crown = path[-1] + np.array([1.2, 0, 0.6])
    for i, (x, y, z, s) in enumerate(spots):
        c = path[-1] + np.array([x, y, z + 1.4]); s *= (1, 1.08, 0.86)[k]
        if i and not simple: m.tube([path[4] + (path[5] - path[4]) * R.random(), c * 0.55 + path[5] * 0.45 - np.array([0, 0, 0.8]), c], [0.34, 0.22, 0.1], 5, BARK, BARK2)
        m.blob(c, s * 0.7, SUN); m.sprigs(c, s, *((16, 5.0) if simple else (46, 3.3)), crown, 8, tone=R.uniform(-0.06, 0.06), into=loose)
    if loose: leaves(f"Tree{k + 1}", loose)
    return m.build(f"Tree{k + 1}" + ("Simple" if simple else ""), True)


def palm(k):  # ringed trunk that curves up out of the sand, fronds folded along the middle, a few nuts
    global R; R = np.random.default_rng(300 + k); m = Mesh(); loose = sets(3); H, lean = ((22, 8), (16, 11))[k]; path = [np.array([lean * t ** 1.5, math.sin(t * 3) * 0.8, H * (t ** 0.9) - 1.5]) for t in np.linspace(0, 1, 9)]; m.tube(path, [1.35, 0.95, 0.8, 0.74, 0.7, 0.66, 0.62, 0.6, 0.55], 7, BARK, BARK2); top = path[-1]
    for i in range(12):
        a = i * 2.39996; up = 1.0 - 0.115 * i; L = R.uniform(9.5, 12); o = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-math.sin(a), math.cos(a), 0]); last = None
        for t in np.linspace(0, 1, 6):
            p = top + o * L * (t * (0.92 - 0.12 * t)) + np.array([0, 0, L * (up * t * 0.75 - (0.62 + 0.3 * max(0, up)) * t * t)]) + s * 0.5 * t * t; w = 2.5; now = (p, p + s * w * 0.93 - np.array([0, 0, w * (0.2 + 0.35 * t)]), p - s * w * 0.93 - np.array([0, 0, w * (0.2 + 0.35 * t)]), t)
            if last:
                for e, vv in ((1, 0.245), (2, 0.005)): q = [last[0], now[0], now[e], last[e]]; g = [(0.47 * last[3], 0.125), (0.47 * now[3], 0.125), (0.47 * now[3], vv), (0.47 * last[3], vv)]; n = unit(np.array([0, 0, 1.0]) + o * 0.35 * t + s * (0.35 if e == 1 else -0.35)); loose[i % 3].tri(q if e == 2 else q[::-1], [n] * 4, [(1, 1, 1)] * 4, g if e == 2 else g[::-1])
            last = now
    for i in range(4): a = i * 1.7; m.tube([top + np.array([math.cos(a) * 0.7, math.sin(a) * 0.7, -0.2]), top + np.array([math.cos(a) * 0.85, math.sin(a) * 0.85, -1.0]), top + np.array([math.cos(a) * 0.8, math.sin(a) * 0.8, -1.7])], [0.3, 0.55, 0.2], 6, BARK, BARK2)
    leaves(f"Palm{k + 1}", loose); return m.build(f"Palm{k + 1}", True)


for k in range(3): tree(k, False); tree(k, True)
palm(0); palm(1)
R = np.random.default_rng(9)
for k in range(2):
    m = Mesh(); loose = sets(2)
    for i in range(4 - k): a = i * 2.2 + k; s = R.uniform(1.0, 1.6); c = np.array([math.cos(a) * 1.0 * (i > 0), math.sin(a) * 1.0 * (i > 0), s * 0.55]); m.blob(c, s * 0.7, SUN); m.sprigs(c, s, 26, 1.55, (0, 0, 0.6), 2.2, tone=0.04 + 0.05 * k, into=loose)
    if k:
        for _ in range(16): d = unit(R.normal(size=3)); d[2] = abs(d[2]); p = c * 0 + d * 1.75 + np.array([0, 0, 0.7]); [m.tri([p, p + np.array([math.cos(q) * 0.26, math.sin(q) * 0.26, 0.1]), p + np.array([math.cos(q + 0.9) * 0.26, math.sin(q + 0.9) * 0.26, 0.1])], [d] * 3, [lin((255, 210, 120))] + [lin((246, 236, 226))] * 2, [(0.74, 0.245)] * 3) for q in np.arange(5) * 1.2566]
    leaves(f"Bush{k + 1}", loose); m.build(f"Bush{k + 1}", True)
rock("Boulder1", 3.0, 13, 3, STONE, PALE, MOSS); rock("Boulder2", 3.4, 12, 8, STONE, PALE, MOSS, (1.25, 0.85, 0.62)); rock("Boulder3", 2.8, 14, 15, STONE, PALE, None, (0.8, 0.75, 1.25))
cliff("Cliff1", 5, 30, 26, 4); cliff("Cliff2", 12, 22, 34, 3); cliff("Cliff3", 23, 38, 18, 5)
rock("Stones1", 0.8, 10, 21, STONE, PALE, None, (1.2, 0.9, 0.6)); rock("Stones2", 0.6, 9, 25, STONE, PALE, None, (1, 0.9, 0.7))
m = Mesh(); path = [(0, 0, -0.8), (0, 0, 0.2), (0.05, 0, 1.2), (0.1, 0.05, 2.1)]; m.tube(path, [1.9, 1.45, 1.2, 1.15], 9, BARK, BARK2)  # a stump: flat top to stand on, rings of the tree, roots
for r0, r1, tone in ((0, 0.4, 0.8), (0.4, 0.75, 1.0), (0.75, 1.02, 0.85), (1.02, 1.17, 0.5)):
    for i in range(9): a, b = i * 0.698, (i + 1) * 0.698; q = [np.array([0.1 + math.cos(x) * r, 0.05 + math.sin(x) * r, 2.1 + (0.02 if r < 1 else 0)]) for x, r in ((a, r0), (a, r1), (b, r1), (b, r0))]; q = q if r0 else q[1:]; m.tri(q, [(0, 0, 1)] * len(q), [tuple(v * tone for v in lin((196, 158, 112)))] * len(q))
for i in range(5): a = i * 1.257 + 0.3; o = np.array([math.cos(a), math.sin(a), 0]); m.tube([o * 0.9 + np.array([0, 0, 0.8]), o * 1.9 + np.array([0, 0, 0.12]), o * 2.9 + np.array([0, 0, -0.5])], [0.5, 0.4, 0.2], 5, BARK, BARK2)
m.build("Stump")
m = Mesh()  # reeds: tall blades that bend one way, a few cattails
for i in range(22):
    a, d = i * 2.4, 0.18 * math.sqrt(i + 1); p = np.array([math.cos(a) * d, math.sin(a) * d, -0.8]); L = R.uniform(3.6, 6.2); w = R.uniform(0.09, 0.15); s = unit(np.array([math.sin(a * 3), math.cos(a * 3), 0])); b = np.array([math.cos(a) * 0.2 + 0.32, math.sin(a) * 0.2, 0]); lo, hi = lin((52, 78, 42)), lin((150, 168, 84)); u = p + b * L * 0.18 + np.array([0, 0, L * 0.6]); t = p + b * L * 0.75 + np.array([0, 0, L * 0.94]); c = mix(lo, hi, 0.6); m.tri([p - s * w, p + s * w, u + s * w, u - s * w], [(0.1, 0, 1)] * 4, [lo, lo, c, c]); m.tri([u - s * w, u + s * w, t], [(0.1, 0, 1)] * 3, [c, c, hi])
    if i % 11 == 0: q = p + b * L * 0.15 + np.array([0, 0, L * 1.08]); m.tube([p, q], [0.05, 0.05], 3, lo, hi); m.tube([q - np.array([0, 0, 1.1]), q - np.array([0, 0, 1.0]), q - np.array([0, 0, 0.2]), q], [0.05, 0.17, 0.17, 0.05], 6, lin((78, 54, 36)), lin((134, 98, 62)))
m.build("Reed")
m = Mesh()  # lily pads lying on the water, one in flower
for i, (x, y, r) in enumerate(((0, 0, 1.5), (2.3, 0.7, 1.1), (-1.4, 2.0, 1.25), (0.9, -2.2, 0.9), (-2.4, -0.8, 0.8))):
    c = np.array([x, y, 0.02 * i]); st = i * 1.9; col = mix(lin((62, 108, 58)), lin((112, 146, 74)), (i % 3) / 2)
    for k in range(10): e = [c + np.array([math.cos(st + v * 0.59) * r, math.sin(st + v * 0.59) * r, 0.06]) for v in (k, k + 1)]; m.tri([c, *e], [(0, 0, 1)] * 3, [tuple(v * 0.75 for v in col), mix(col, lin((168, 184, 104)), 0.35), mix(col, lin((168, 184, 104)), 0.35)])
for ring, (n, L, up) in enumerate(((7, 0.62, 0.35), (6, 0.45, 0.75))):
    for k in range(n): a = k * 6.283 / n + ring * 0.4; o = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-math.sin(a), math.cos(a), 0]); c = np.array([0.5, 0.3, 0.1]); m.tri([c, c + o * L * 0.55 + s * 0.15 + np.array([0, 0, L * up * 0.6]), c + o * L + np.array([0, 0, L * up * 1.2]), c + o * L * 0.55 - s * 0.15 + np.array([0, 0, L * up * 0.6])], [(o[0] * 0.3, o[1] * 0.3, 1)] * 4, [lin((250, 206, 120)), lin((244, 214, 222)), lin((226, 150, 178)), lin((244, 214, 222))])
m.build("Lily")
for k in range(2):  # long grass, bent by the same wind
    m = Mesh()
    for _ in range(26):
        a, d = R.random() * 6.28, R.random() ** 0.6 * 0.85; p = np.array([math.cos(a) * d, math.sin(a) * d, -0.1]); L = R.uniform(1.0, 2.1) * (1.15 - d * 0.4); w = R.uniform(0.05, 0.1); side = unit(np.array([math.sin(a * 3), math.cos(a * 3), 0])); b = np.array([math.cos(a) * 0.35 + 0.55, math.sin(a) * 0.35, 0]); mid, tip = p + b * L * 0.22 + np.array([0, 0, L * 0.6]), p + b * L * 0.72 + np.array([0, 0, L * 0.92]); lo, hi = lin((44, 82, 40)), (lin((166, 184, 82)), lin((196, 182, 96)))[k]; n = [(0.1, 0, 1)] * 4; m.tri([p - side * w, p + side * w, mid + side * w * 0.8, mid - side * w * 0.8], n, [lo, lo, mix(lo, hi, 0.6)] + [mix(lo, hi, 0.6)]); m.tri([mid - side * w * 0.8, mid + side * w * 0.8, tip], n[:3], [mix(lo, hi, 0.6)] * 2 + [hi])
    m.build(f"Tuft{k + 1}")
for k, col in enumerate(((246, 240, 232), (232, 132, 150), (250, 200, 88))):
    m = Mesh()
    for i in range(6):
        a = i * 2.4; d = 0.16 + 0.12 * i; h = R.uniform(0.7, 1.25); p = np.array([math.cos(a) * d, math.sin(a) * d, 0]); q = p + np.array([0.18, 0.02, h]); s = np.array([0.03, 0.03, 0]); g = lin((78, 120, 56)); m.tri([p - s, p + s, q + s * 0.5, q - s * 0.5], [(0, 0, 1)] * 4, [lin((40, 76, 40))] * 2 + [g] * 2)
        for u in range(5): t = u * 1.2566 + i; e = np.array([math.cos(t), math.sin(t), 0.25]); f = np.array([-math.sin(t), math.cos(t), 0]); m.tri([q, q + e * 0.17 + f * 0.09, q + e * 0.29, q + e * 0.17 - f * 0.09], [(0.1, 0, 1)] * 4, [lin((236, 176, 60)), lin(col), lin(col), lin(col)])
    m.build(f"Flower{k + 1}")


def plank(m, a, b, w, t, tone, up=(0, 0, 1)):  # a board from a to b with worn light edges
    a, b = np.array(a, float), np.array(b, float); d = unit(b - a); s = unit(np.cross(d, up)); u = np.cross(s, d); lo, hi = tuple(v * tone for v in lin((72, 54, 44))), tuple(v * tone for v in lin((168, 136, 100)))
    P = lambda x, y, z: a + (b - a) * x + s * w * y / 2 + u * t * z / 2
    for n, q in (((0, 0, 1), [(0, -1, 1), (0, 1, 1), (1, 1, 1), (1, -1, 1)]), ((0, 0, -1), [(0, 1, -1), (0, -1, -1), (1, -1, -1), (1, 1, -1)]), ((0, 1, 0), [(0, 1, 1), (0, 1, -1), (1, 1, -1), (1, 1, 1)]), ((0, -1, 0), [(0, -1, -1), (0, -1, 1), (1, -1, 1), (1, -1, -1)]), ((-1, 0, 0), [(0, -1, -1), (0, 1, -1), (0, 1, 1), (0, -1, 1)]), ((1, 0, 0), [(1, 1, -1), (1, -1, -1), (1, -1, 1), (1, 1, 1)])): nn = d * n[0] + s * n[1] + u * n[2]; m.tri([P(*x) for x in q], [nn] * 4, [mix(lo, hi, 0.25 + 0.5 * (x[2] > 0) + 0.2 * n[2]) for x in q])


m = Mesh(); N = 15; arc = lambda t: np.array([-15 + 30 * t, 0, 1.0 + 2.6 * math.sin(math.pi * t)])  # rope and plank bridge, a gentle arch
for i in range(N): p = arc((i + 0.5) / N); g = R.uniform(-0.12, 0.12); plank(m, p + np.array([g * 0.3, -3.4 + g, g * 0.3]), p + np.array([-g * 0.3, 3.4 + g, 0]), 1.82, 0.36, R.uniform(0.8, 1.2))
for y in (-2.7, 2.7):
    for i in range(6): plank(m, arc(i / 6) + np.array([0, y, -0.45]), arc((i + 1) / 6) + np.array([0, y, -0.45]), 0.6, 0.7, 0.8)
    posts = []
    for t in (0.0, 0.25, 0.5, 0.75, 1.0): p = arc(t) + np.array([0, y * 1.2, -0.8 - 1.4 * (t in (0, 1))]); q = p + np.array([0, 0, 4.4 + 1.6 * (t in (0, 1))]); m.tube([p, q], [0.34, 0.28], 6, BARK, BARK2); posts.append(q)
    for a, b in zip(posts, posts[1:]): m.tube([a * (1 - t) + b * t - np.array([0, 0, 0.35 + 1.5 * t * (1 - t) * 2]) for t in np.linspace(0, 1, 6)], [0.13] * 6, 5, lin((150, 122, 84)), lin((196, 168, 120)))
m.build("Bridge")
m = Mesh()  # the wreck on the sand: a keel, ribs that thin out, a few boards left, a broken mast
keel = lambda t: np.array([-15 + 30 * t, 0, 0.4 + 5.0 * max(0, t - 0.72) ** 1.5 * 6]); half = lambda t: 5.4 * math.sin(math.pi * min(1, 0.16 + 0.8 * t)) ** 0.7
rib = lambda t, s, h: keel(t) + np.array([0, s * half(t) * math.sin(h * 1.5), 6.6 * h ** 1.8])
m.tube([keel(t) for t in np.linspace(0, 1, 11)], [0.55] * 11, 6, BARK, BARK2)
for i, t in enumerate(np.linspace(0.06, 0.94, 10)):
    for s in (-1, 1): top = max(0.35, R.uniform(0.55, 1.0) * (1 if s > 0 else 0.7)); m.tube([rib(t, s, h) for h in np.linspace(0, top, 6)], [0.46, 0.43, 0.4, 0.36, 0.31, 0.2], 5, BARK, BARK2)
for s, hs in ((1, (0.3, 0.42, 0.55, 0.68, 0.8)), (-1, (0.3, 0.44))):
    for h in hs:
        a = R.uniform(0.04, 0.3); e = a + R.uniform(0.3, 0.55); ts = np.linspace(a, min(e, 0.94), 5)
        for q, w in zip(ts, ts[1:]): plank(m, rib(q, s, h), rib(w, s, h), 0.95, 0.24, R.uniform(0.75, 1.15), up=(0, s * 0.8, 0.5))
m.tube([(-3, 0.5, 0.6), (-5.5, 1.2, 9), (-8, 1.9, 17)], [0.75, 0.62, 0.4], 7, BARK, BARK2); m.tube([(-9.2, -3.4, 12.4), (-4.6, 6.0, 13.8)], [0.24, 0.2], 5, BARK, BARK2)
cloth = lambda a, b: np.array([-9.0 + 4.4 * a + b * 1.5 + 0.6 * math.sin(a * 7 + b * 3), -3.2 + 9.0 * a, 12.4 + 1.4 * a - b * (6.2 - 2.6 * abs(a - 0.4) + 0.9 * math.sin(a * 11))])
for i in range(9):
    for j in range(5):
        q = [cloth((i + x) / 9, (j + y) / 5) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))]; n = unit(np.cross(q[1] - q[0], q[3] - q[0])); c = mix(lin((226, 208, 172)), lin((150, 92, 72)), (i % 3 == 1) * 0.85); s = 0.75 + 0.3 * abs(n[0])
        if (i * 5 + j * 3) % 11 != 0 or j < 2: m.tri(q, [n] * 4, [tuple(v * s for v in c)] * 4); m.tri(q[::-1], [-n] * 4, [tuple(v * s * 0.8 for v in c)] * 4)
m.build("Wreck")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True, export_normals=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_image_format="AUTO", export_animations=False)
if "--cards" in args:  # flat pictures of the trees for the far distance: OUT_Tree1.png .. with a clear background, 40 studs wide and high
    s = bpy.context.scene; mat = bpy.data.materials.new("card"); mat.use_nodes = True; t = mat.node_tree; a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"; t.links.new(a.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"]); t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1; s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.85; l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 1.4; l.rotation_euler = (0.5, 0.2, 0); s.collection.objects.link(l); c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); c.data.type = "ORTHO"; c.data.ortho_scale = 40; c.location = (0, -100, 18); c.rotation_euler = (math.pi / 2, 0, 0); s.collection.objects.link(c); s.camera = c; s.render.engine = "BLENDER_EEVEE"; s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = 256; s.view_settings.view_transform = "Standard"
    for k in ("Tree1", "Tree2", "Tree3", "Palm1", "Palm2"):
        for o in s.collection.objects:
            if o.type == "MESH": o.hide_render = o.name.split("Leaves")[0] != k
        s.render.filepath = OUT[:-4] + f"_{k}.png"; bpy.ops.render.render(write_still=True)
    for o in s.collection.objects: o.hide_render = False
if "--look" in args:  # one picture of everything
    s = bpy.context.scene; mat = bpy.data.materials.new("m"); mat.use_nodes = True; t = mat.node_tree; a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"; t.links.new(a.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"]); t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    spots = dict(Tree1=(-44, 20), Tree2=(-18, 24), Tree3=(8, 20), Bush1=(-34, -4), Bush2=(-26, -4), Boulder1=(-16, -4), Boulder2=(-6, -4), Boulder3=(3, -4), Stones1=(9, -5), Stones2=(12, -5), Tuft1=(-33, -13), Tuft2=(-29, -13), Flower1=(-24, -13), Flower2=(-21, -13), Flower3=(-18, -13), Bridge=(36, -6), Wreck=(42, 22), Palm1=(26, 24), Palm2=(60, 10), Cliff1=(-70, 40), Cliff2=(-36, 46), Cliff3=(0, 48), Stump=(16, -8), Reed=(-40, -12), Lily=(20, -14))
    for o in [o for o in s.collection.objects if o.name.split("Leaves")[0] in spots]: o.data.materials.append(mat) if not o.data.materials else None; o.location = (*spots[o.name.split("Leaves")[0]], 0)
    bpy.ops.mesh.primitive_plane_add(size=400); w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.62, 0.85, 1); l = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); l.data.energy = 3.5; l.rotation_euler = (0.8, 0.25, 0.5); s.collection.objects.link(l); c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); c.location = (0, -84, 32); c.rotation_euler = (1.2, 0, 0); c.data.lens = 30; s.collection.objects.link(c); s.camera = c; s.render.engine = "BLENDER_EEVEE"; s.render.resolution_x, s.render.resolution_y = 1700, 760; s.view_settings.view_transform = "Standard"; s.render.filepath = OUT[:-4] + ".png"; bpy.ops.render.render(write_still=True)
