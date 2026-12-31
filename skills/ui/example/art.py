# Trader menu art: driftwood, sailcloth and six wares, one light from the upper left. blender -b --factory-startup -P art.py -- outdir [names]
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix, noise
a = sys.argv[sys.argv.index("--") + 1:]; OUT = os.path.abspath(a[0]); ONLY = a[1:]
C = lambda r, g, b: tuple(((x / 255) ** 2.2) for x in (r, g, b)) + (1,)
WOOD, DARK, PALE, SAIL, TEAL, BRASS, INK, ROPE, RED, LEATHER = C(134,98,70), C(62,48,42), C(176,146,110), C(226,206,166), C(38,122,124), C(222,168,78), C(26,32,40), C(190,158,108), C(186,62,46), C(104,60,40)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 40; s.cycles.use_denoising = True; s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"; s.render.threads_mode = "FIXED"; s.render.threads = max(2, os.cpu_count() // 2)
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .68, .8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .55
    for rot, e, col in (((.75, -.55, 0), 3.4, (1, .93, .8)), ((-.9, .7, 0), .7, (.5, .8, 1))):
        l = bpy.data.lights.new("l", "SUN"); l.energy = e; l.color = col; l.angle = .12; o = bpy.data.objects.new("l", l); o.rotation_euler = rot; s.collection.objects.link(o)

def mat(col, kind="flat", rough=.7, metal=0, glow=0, seed=0):
    m = bpy.data.materials.new("m"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal; b.inputs["Base Color"].default_value = col
    if glow: b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = glow
    if kind != "flat":
        t = n.new("ShaderNodeTexCoord"); mp = n.new("ShaderNodeMapping"); no = n.new("ShaderNodeTexNoise"); r = n.new("ShaderNodeValToRGB"); bu = n.new("ShaderNodeBump")
        mp.inputs["Scale"].default_value = {"wood": (1.1, 13, 5), "cloth": (3, 3, 3), "metal": (4, 4, 4)}[kind]; mp.inputs["Location"].default_value = (seed * 3.1, seed * 1.7, seed)
        no.inputs["Detail"].default_value = 4; no.inputs["Scale"].default_value = 1.6 if kind == "wood" else 2.2; no.inputs["Distortion"].default_value = .5 if kind == "wood" else 0
        d, h = (.5, 1.35) if kind == "wood" else (.82, 1.1)
        e = r.color_ramp.elements; e[0].position, e[1].position = .32, .68; e[0].color = tuple(x * d for x in col[:3]) + (1,); e[1].color = tuple(min(1, x * h) for x in col[:3]) + (1,)
        geo = n.new("ShaderNodeNewGeometry"); er = n.new("ShaderNodeValToRGB"); er.color_ramp.elements[0].position, er.color_ramp.elements[1].position = .52, .6
        mix = n.new("ShaderNodeMixRGB"); mix.blend_type = "MIX"; mix.inputs[2].default_value = tuple(min(1, x * 1.9 + .05) for x in col[:3]) + (1,)
        l.new(t.outputs["Object"], mp.inputs[0]); l.new(mp.outputs[0], no.inputs[0]); l.new(no.outputs[0], r.inputs[0]); l.new(geo.outputs["Pointiness"], er.inputs[0]); l.new(er.outputs[0], mix.inputs[0]); l.new(r.outputs[0], mix.inputs[1]); l.new(mix.outputs[0], b.inputs["Base Color"])
        l.new(no.outputs[0], bu.inputs["Height"]); bu.inputs["Strength"].default_value = .35 if kind == "wood" else .15; bu.inputs["Distance"].default_value = .05; l.new(bu.outputs[0], b.inputs["Normal"])
    return m

def put(bm, m, smooth=False, at=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new("o"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("o", me); o.data.materials.append(m); o.location = at; o.rotation_euler = rot
    for p in me.polygons: p.use_smooth = smooth
    bpy.context.scene.collection.objects.link(o); return o

def plank(w, h, d, m, at, rot=0, seed=0, rough=.05, notch=True):
    r = random.Random(seed); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(w, h, d), verts=bm.verts)
    n = max(3, int(w * 1.6)); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).x) > w * .9], cuts=n)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).y) > h * .9], cuts=2)
    for v in bm.verts:
        q = noise.noise_vector(Vector((v.co.x * .9 + seed * 7, v.co.y * 2, seed)))
        v.co.y += q.y * rough * 1.6; v.co.z += q.z * rough * .6
        if notch and abs(v.co.x) > w * .49: v.co.x += (r.random() - .65) * rough * 5 * (1 if v.co.x > 0 else -1) * (.4 + abs(math.sin(v.co.y * 9 + seed)))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(h, d) * .07, segments=1, affect="EDGES", clamp_overlap=True)
    return put(bm, m, at=at, rot=(0, 0, rot))

def lathe(prof, m, seg=20, at=(0, 0, 0), rot=(0, 0, 0), smooth=False):
    bm = bmesh.new(); rings = [[bm.verts.new((r * math.cos(k / seg * math.tau), r * math.sin(k / seg * math.tau), z)) for k in range(seg)] for r, z in prof]
    for p, q in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((p[k], p[(k + 1) % seg], q[(k + 1) % seg], q[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return put(bm, m, smooth, at, rot)

def tube(pts, rad, m, seg=8, twist=0):
    bm = bmesh.new(); P = [Vector(p) for p in pts]; rings = []; up = Vector((.13, .2, 1)).normalized()
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = (up - t * up.dot(t)).normalized(); up = u; v = t.cross(u); r = rad(i / (len(P) - 1)) if callable(rad) else rad
        rings.append([bm.verts.new(p + (u * math.cos(k / seg * math.tau + twist * i) + v * math.sin(k / seg * math.tau + twist * i)) * r * (1 + (.22 if twist and k % 3 == 0 else 0))) for k in range(seg)])
    for p, q in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((p[k], p[(k + 1) % seg], q[(k + 1) % seg], q[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return put(bm, m, True)

def rope(pts, r=.09): return tube(pts, r, mat(ROPE, "cloth", .9), 9, .35)
def nail(x, y, z, r=.07): lathe([(r, 0), (r, .03), (r * .5, .07)], mat(C(70, 74, 80), "metal", .45, .7), 7, (x, y, z))

def cloth(w, h, m, at, seed, torn=.16, wave=.07):
    r = random.Random(seed); nx, ny = 40, int(40 * h / w); bm = bmesh.new(); g = {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            x, y = (i / nx - .5) * w, (j / ny - .5) * h; ex = noise.noise((x * 2.2, seed, y * .3)) * torn + r.random() * torn * .35; ey = noise.noise((seed, y * 2.2, x * .4)) * torn + r.random() * torn * .3
            if j in (0, ny): y -= math.copysign(abs(ex) * (1.5 if j == 0 else .5), y)
            if i in (0, nx): x -= math.copysign(abs(ey) * .7, x)
            g[i, j] = bm.verts.new((x, y, noise.noise((x * .7 + seed, y * .7, 0)) * wave * 2 + .05 * math.sin(x * 2.4 + y)))
    for i in range(nx):
        for j in range(ny): bm.faces.new((g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]))
    o = put(bm, m, True, at); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .04; return o

def shoot(name, W, H, wide, persp=False):
    s = bpy.context.scene; c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); s.collection.objects.link(o); s.camera = o
    if persp: o.location = (0, -6.2, 4.1); o.rotation_euler = (Vector((0, 0, 0)) - o.location).to_track_quat("-Z", "Y").to_euler(); c.lens = 36 * 7.4 / wide
    else: c.type = "ORTHO"; c.ortho_scale = wide; o.location = (0, 0, 12)
    s.render.resolution_x, s.render.resolution_y = W, H; s.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)

def arc(cx, cy, r, a0, a1, n=20, z=0): return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n), z) for i in range(n + 1)]

def board():
    r = random.Random(4)
    for k in range(6): plank(9.4 + r.uniform(-.25, .25), 1.02, .3, mat(tuple(x * r.uniform(.42, .6) for x in WOOD[:3]) + (1,), "wood", .85, seed=k), (r.uniform(-.1, .1), 2.62 - k * 1.05, r.uniform(-.04, .04)), r.uniform(-.006, .006), k + 1, .07)
    for y, s in ((3.05, 21), (-3.05, 22)): plank(9.85, .5, .34, mat(WOOD, "wood", .8, seed=s), (0, y, .3), r.uniform(-.008, .008), s)
    for x, s in ((-4.72, 23), (4.72, 24)): plank(6.7, .5, .34, mat(tuple(v * .9 for v in WOOD[:3]) + (1,), "wood", .8, seed=s), (x, 0, .36), math.pi / 2 + r.uniform(-.01, .01), s)
    for x in (-4.72, 4.72):
        for y in (-3.05, 3.05): rope([(x + math.cos(t * .5) * .42 * (1 if i < 99 else 1), y + math.sin(t * .5) * .42, .58 + .05 * math.sin(t)) for i, t in enumerate(range(0, 27))], .085); nail(x, y, .54, .1)
    shoot("board", 1024, 728, 10.75)
def sail(): cloth(4.1, 5.9, mat(SAIL, "cloth", .95), (0, 0, 0), 3); [nail(x, y, .12, .08) for x, y in ((-1.75, 2.65), (1.75, 2.65))]; shoot("sail", 640, 914, 4.4 * 914 / 640 if False else 6.28)
def sign():
    plank(6.2, 1.25, .34, mat(TEAL, "wood", .75, seed=5), (0, 0, 0), .008, 31, .07)
    for x in (-2.7, 2.7): nail(x, .02, .17, .1)
    shoot("sign", 768, 180, 6.6)
def slot(sel):
    for k in range(3): plank(2, .66, .16, mat(tuple(x * (.62 + .1 * k) for x in (PALE if sel else WOOD)[:3]) + (1,), "wood", .85, seed=40 + k), (0, .66 - k * .66, 0), 0, 50 + k, .03, False)
    q = [(-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1)]; pts = [(q[i][0] * .98 + (q[i + 1][0] - q[i][0]) * .98 * t / 12, q[i][1] * .98 + (q[i + 1][1] - q[i][1]) * .98 * t / 12, .16) for i in range(4) for t in range(12)] + [(-.98, -.98, .16)]
    if sel: tube(pts, .075, mat(BRASS, "metal", .35, .55, .25), 8)
    else: rope(pts, .06)
    shoot("slotB" if sel else "slot", 256, 256, 2.2)
def button(): plank(4.6, 1.2, .4, mat(C(236, 236, 230), "wood", .7, seed=8), (0, 0, 0), 0, 61, .05); [nail(x, 0, .2, .08) for x in (-2, 2)]; shoot("button", 512, 146, 4.85)
def close():
    for s in (1, -1): plank(1.9, .5, .3, mat(RED, "wood", .7, seed=9 + s), (0, 0, .12 * s), s * .78, 71 + s, .05)
    nail(0, 0, .28, .1); shoot("close", 192, 192, 2.1)
def coin(): lathe([(.85, -.1), (1, -.05), (1, .05), (.85, .1), (.72, .1), (.7, .05)], mat(BRASS, "metal", .35, .6), 14); lathe([(.3, .05), (.22, .15)], mat(C(250, 208, 120), "metal", .35, .5), 4); shoot("coin", 128, 128, 2.15)

def spyglass():
    b, l = mat(BRASS, "metal", .3, .75), mat(LEATHER, "cloth", .7); R = (0, 1.12, .55); ax = Matrix.Rotation(.55, 3, "Z") @ Matrix.Rotation(1.12, 3, "Y")
    for z, r0, r1, L, m in ((-1.7, .3, .32, 1.1, b), (-.7, .4, .42, 1.2, l), (.45, .54, .6, 1.4, l)):
        lathe([(r0, 0), (r1, L)], m, 16, ax @ Vector((0, 0, z)), R); [lathe([(q, 0), (q * 1.14, .05), (q * 1.14, .16), (q, .2)], b, 16, ax @ Vector((0, 0, z + d)), R) for q, d in ((r0, 0), (r1, L - .12))]
    lathe([(.52, 0), (.4, .05)], mat(C(130, 206, 220), rough=.1, glow=.35), 16, ax @ Vector((0, 0, 1.93)), R); shoot("i1", 384, 384, 5, True)
def lantern():
    d, b = mat(C(66, 74, 82), "metal", .5, .5), mat(BRASS, "metal", .35, .7); z = -1.25
    lathe([(.95, z), (1, z + .1), (.8, z + .3)], d, 8); lathe([(.62, z + .3), (.72, z + .9), (.55, z + 1.6)], mat(C(255, 196, 96), rough=.4, glow=1.5), 8); lathe([(.16, z + .35), (.3, z + .75), (.03, z + 1.4)], mat(C(255, 246, 214), glow=5), 7)
    lathe([(.86, z + 1.6), (.9, z + 1.72), (.5, z + 2.1), (.2, z + 2.2), (.24, z + 2.35)], d, 8)
    for k in range(4): t = k * math.pi / 2 + .4; tube([(math.cos(t) * .8, math.sin(t) * .8, z + .2), (math.cos(t) * .86, math.sin(t) * .86, z + .9), (math.cos(t) * .76, math.sin(t) * .76, z + 1.68)], .055, b)
    tube([(math.cos(t) * .55, 0, z + 2.3 + math.sin(t) * .55) for t in [i * math.pi / 14 for i in range(15)]], .06, b); shoot("i2", 384, 384, 3.9, True)
def compass():
    b = mat(BRASS, "metal", .3, .7); T = (.42, 0, .2); M = Matrix.Rotation(.2, 3, "Z") @ Matrix.Rotation(.42, 3, "X"); lathe([(1.2, -.2), (1.4, -.1), (1.4, .15), (1.22, .22), (1.18, .08)], b, 24, (0, 0, -.2), T); lathe([(1.18, .06), (1.17, .1)], mat(SAIL, "cloth"), 24, (0, 0, -.2), T)
    for k in range(8): v = M @ Vector((math.sin(k * math.pi / 4) * .95, math.cos(k * math.pi / 4) * .95, .12)); lathe([(.09 if k % 2 == 0 else .045, 0), (.09 if k % 2 == 0 else .045, .03)], mat(INK), 4, v + Vector((0, 0, -.2)), T)
    for s, c in ((1, RED), (-1, INK)):
        bm = bmesh.new(); f = [bm.verts.new(p) for p in ((-.19, 0, .16), (.19, 0, .16), (0, .92 * s, .16), (0, 0, .3))]; [bm.faces.new([f[i] for i in q]) for q in ((0, 2, 3), (1, 3, 2), (0, 3, 1), (0, 1, 2))]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); o = put(bm, mat(c, rough=.5), at=(0, 0, -.2)); o.rotation_euler = (Matrix.Rotation(.2, 3, "Z") @ Matrix.Rotation(.42, 3, "X") @ Matrix.Rotation(-.6, 3, "Z")).to_euler()
    tube([tuple(M @ Vector((math.cos(t) * .3, 1.62 + math.sin(t) * .3, 0)) + Vector((0, 0, -.2))) for t in [i * math.tau / 18 for i in range(19)]], .07, b); shoot("i3", 384, 384, 4.5, True)
def hook():
    m = mat(C(92, 100, 110), "metal", .4, .6)
    for k in range(4): rope([(math.cos(t) * (1.02 - .05 * k) - .25, math.sin(t) * (.98 - .05 * k) + .1, -1 + k * .2 + .03 * math.sin(3 * t)) for t in [i * math.tau / 40 + k for i in range(41)]], .12)
    rope([(.7, .3, -.4), (.55, 0, .0), (.3, -.1, .35), (.15, -.1, .7)], .1); tube([(.15, -.1, .5), (.2, -.12, 1.55)], .11, m)
    for k in range(3): t = k * math.tau / 3 + .5; tube([(.2 + math.cos(t) * .95 * math.sin(q), -.12 + math.sin(t) * .95 * math.sin(q), 1.5 + .28 - .95 * (1 - math.cos(q)) * .9) for q in [i * 2.2 / 12 for i in range(13)]], lambda u: .12 * (1 - u) + .015, m)
    shoot("i4", 384, 384, 4.6, True)
def shell():
    m1, m2 = mat(C(238, 206, 176), "cloth", .45), mat(C(214, 120, 96), "cloth", .4); pts = []
    for i in range(90): t = i / 89; an = t * 5.2 * math.tau; r = .1 + .62 * t ** 1.5; pts.append((r * math.cos(an), 1.45 - 2.2 * t ** 1.15, r * math.sin(an)))
    bm = tube(pts, lambda u: .06 + .52 * u ** 1.4, m1, 10); bm.rotation_euler = (.25, .1, -.75); bm.location = (.1, 0, .05); o = lathe([(.3, 0), (.62, .22), (.7, .3), (.5, .22), (.12, .05)], m2, 14); o.scale = (.75, 1.25, 1); o.location = (-.62, -1.05, .05); o.rotation_euler = (1.0, .1, -.9)
    shoot("i5", 384, 384, 4.4, True)
def chart():
    m = mat(SAIL, "cloth", .95); bm = bmesh.new(); g = {}
    for i in range(25):
        for j in range(13):
            x, y = (i / 24 - .5) * 2.7, (j / 12 - .5) * 1.9 * (1 + .03 * math.sin(i)); e = abs(x) / 1.35; g[i, j] = bm.verts.new((x, y, .5 * e ** 4 + .04 * math.sin(x * 3)))
    [bm.faces.new((g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1])) for i in range(24) for j in range(12)]; put(bm, m, True).rotation_euler = (.25, 0, .15)
    T = Matrix.Rotation(.15, 3, "Z") @ Matrix.Rotation(.25, 3, "X")
    for x in (-1.45, 1.45): lathe([(.2, -1.02), (.26, -.98), (.26, .98), (.2, 1.02)], m, 12, T @ Vector((x, 0, .42)), (math.pi / 2 + .25, 0, .15))
    L = lambda P, r, c: tube([tuple(T @ Vector((x, y, .5 * (abs(x) / 1.35) ** 4 + .06 + .04 * math.sin(x * 3)))) for x, y in P], r, mat(c))
    L([(.38, .1), (.82, .55)], .06, RED); L([(.38, .55), (.82, .1)], .06, RED); [L([(-1 + k * .27, -.55 + .16 * math.sin(k * 1.2) + k * .11), (-.87 + k * .27, -.5 + .16 * math.sin(k * 1.2 + .5) + k * .12)], .04, INK) for k in range(5)]; L([(-.8 + .32 * math.cos(t), .45 + .2 * math.sin(t) + .05 * math.sin(3 * t)) for t in [i * math.tau / 14 for i in range(15)]], .03, C(60, 120, 120))
    shoot("i6", 384, 384, 4.7, True)

def tag(): cloth(2.3, .82, mat(SAIL, 'cloth', .95), (0, 0, 0), 9, .13, .04); shoot('tag', 256, 100, 2.5)

JOBS = dict(tag=tag, board=board, sail=sail, sign=sign, slot=lambda: slot(False), slotB=lambda: slot(True), button=button, close=close, coin=coin, i1=spyglass, i2=lantern, i3=compass, i4=hook, i5=shell, i6=chart)
for n, f in JOBS.items():
    if not ONLY or n in ONLY: reset(); f(); print("made", n)
