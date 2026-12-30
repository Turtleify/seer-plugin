"""render_sky: six seamless skybox faces of deep space, from headless Blender.

    blender -b --factory-startup -P render_sky.py -- --out out --name Void
    [--palette "#1a0b4a,#c02c8c,#ffb070,#0f8c9c"] [--size 1024] [--seed 1]

Add --galaxy to draw <name>.png instead: a spiral galaxy seen from above, additive.

Palette: deep gas, bright gas, band core, second gas. Writes <name>Rt/Lf/Up/Dn/Ft/Bk.png
for a Roblox Sky object. The gas is a Blender world shader, sampled by direction, so no
edges show. Stars are then drawn by direction too, sharp, and crowd along the bright band.
"""
import argparse
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix

# name: (what the face looks toward, which way is up on it), in Roblox axes.
# Measured in Studio with labelled faces: Rt really is toward -X.
FACES = {
    "Rt": ((-1, 0, 0), (0, 1, 0)), "Lf": ((1, 0, 0), (0, 1, 0)),
    "Ft": ((0, 0, -1), (0, 1, 0)), "Bk": ((0, 0, 1), (0, 1, 0)),
    "Up": ((0, 1, 0), (1, 0, 0)), "Dn": ((0, -1, 0), (-1, 0, 0)),
}


def linear(text):
    text = text.strip().lstrip("#")
    return tuple((int(text[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1.0,)


def blender(v):
    return np.array([v[0], -v[2], v[1]], float)


def world(palette, seed):
    w = bpy.data.worlds.new("Space")
    bpy.context.scene.world = w
    w.use_nodes = True
    nodes, link = w.node_tree.nodes, w.node_tree.links.new
    nodes.clear()

    def op(kind, a, b=None, clamp=False):
        n = nodes.new("ShaderNodeMath")
        n.operation, n.use_clamp = kind, clamp
        for socket, value in zip(n.inputs, (a, b)):
            if isinstance(value, (int, float)):
                socket.default_value = value
            elif value is not None:
                link(value, socket)
        return n.outputs[0]

    look = nodes.new("ShaderNodeTexCoord").outputs["Generated"]

    def noise(scale, detail, offset, vector=look, rough=0.55):
        n = nodes.new("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["W"].default_value = seed * 7.1 + offset
        link(vector, n.inputs["Vector"])
        return n

    bend = nodes.new("ShaderNodeVectorMath")
    bend.operation = "MULTIPLY_ADD"
    link(noise(1.6, 4, 1).outputs["Color"], bend.inputs[0])
    bend.inputs[1].default_value = (0.9, 0.9, 0.9)
    link(look, bend.inputs[2])
    bent = bend.outputs[0]

    # A band across the sky: how close the direction is to a tilted great circle.
    dot = nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    link(look, dot.inputs[0])
    dot.inputs[1].default_value = BAND
    off = op("ADD", dot.outputs["Value"], op("MULTIPLY", op("SUBTRACT", noise(1.4, 5, 9).outputs[0], 0.5), 0.5))
    band = op("POWER", op("SUBTRACT", 1.0, op("MULTIPLY", op("ABSOLUTE", off), 1.9), clamp=True), 2.4)

    clouds = op("POWER", op("MULTIPLY", op("SUBTRACT", noise(2.2, 10, 20, bent, 0.62).outputs[0], 0.36, clamp=True), 2.6, clamp=True), 1.7)
    fold = op("ABSOLUTE", op("SUBTRACT", noise(2.6, 9, 33, bent, 0.6).outputs[0], 0.5))
    threads = op("POWER", op("SUBTRACT", 1.0, op("MULTIPLY", fold, 6.0), clamp=True), 3.0)
    dust = op("MULTIPLY", op("SUBTRACT", noise(3.2, 11, 47, bent, 0.65).outputs[0], 0.45, clamp=True), 7.0, clamp=True)
    clear = op("SUBTRACT", 1.0, op("MULTIPLY", dust, op("ADD", 0.45, op("MULTIPLY", band, 0.5))))
    patch = op("POWER", op("MULTIPLY", op("SUBTRACT", noise(1.0, 3, 61).outputs[0], 0.47, clamp=True), 4.5, clamp=True), 1.5)

    total = None
    for colour, amount in (
        (palette[0], op("ADD", 0.05, op("MULTIPLY", clouds, 0.7))),
        (palette[1], op("MULTIPLY", op("ADD", op("MULTIPLY", clouds, 0.55), op("MULTIPLY", threads, 0.4)), op("ADD", op("MULTIPLY", band, 1.1), 0.05))),
        (palette[2], op("MULTIPLY", op("POWER", band, 2.2), op("ADD", 0.12, op("MULTIPLY", clouds, 0.9)))),
        (palette[3], op("MULTIPLY", patch, op("ADD", op("MULTIPLY", clouds, 0.6), op("MULTIPLY", threads, 0.5)))),
    ):
        scale = nodes.new("ShaderNodeVectorMath")
        scale.operation = "SCALE"
        scale.inputs[0].default_value = linear(colour)[:3]
        link(op("MULTIPLY", amount, clear), scale.inputs["Scale"])
        if total is None:
            total = scale.outputs[0]
        else:
            add = nodes.new("ShaderNodeVectorMath")
            link(total, add.inputs[0])
            link(scale.outputs[0], add.inputs[1])
            total = add.outputs[0]
    back = nodes.new("ShaderNodeBackground")
    link(total, back.inputs[0])
    link(back.outputs[0], nodes.new("ShaderNodeOutputWorld").inputs[0])


BAND = (0.42, 0.25, 0.87)


def star_list(rng, count):
    d = rng.normal(size=(count * 3, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    near = np.exp(-((d @ (np.array(BAND) / np.linalg.norm(BAND))) / 0.3) ** 2)
    d = d[rng.random(len(d)) < 0.22 + 0.78 * near][:count]
    size = rng.random(len(d)) ** 75  # a few giants, thousands of points
    heat = rng.random(len(d))
    tint = np.where(heat[:, None] < 0.5, [0.72, 0.84, 1.0], np.where(heat[:, None] < 0.8, [1, 0.97, 0.92], [1, 0.72, 0.5]))
    return d, size, tint, 0.12 + 0.9 * rng.random(len(d)) ** 3


def draw_stars(img, stars, f, u):
    n = img.shape[0]
    f, u = blender(f), blender(u)
    r = np.cross(f, u)
    d, size, tint, glow = stars
    z = d @ f
    for i in np.where(z > 0.5)[0]:
        x, y = (d[i] @ r) / z[i], (d[i] @ u) / z[i]
        if max(abs(x), abs(y)) > 1.08:
            continue
        px, py = (x + 1) / 2 * n - 0.5, (y + 1) / 2 * n - 0.5
        s = size[i]
        w = 0.72 + 1.5 * s
        reach = int(4 + 70 * s)
        x0, x1, y0, y1 = (int(max(0, px - reach)), int(min(n, px + reach + 2)), int(max(0, py - reach)), int(min(n, py + reach + 2)))
        if x0 >= x1 or y0 >= y1:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) - px, np.arange(y0, y1) - py)
        q = np.hypot(gx, gy)
        v = np.exp(-(q / w) ** 2) * (glow[i] + 1.6 * s)
        if s > 0.12:
            fade = np.clip(1 - q / reach, 0, 1) ** 2
            v += s * 0.35 * np.exp(-q / (3 + 9 * s)) * fade
            v += s * 0.9 * (np.exp(-np.abs(gx) / 0.7) + np.exp(-np.abs(gy) / 0.7)) * np.exp(-q / (5 + 14 * s)) * fade
        img[y0:y1, x0:x1, :3] += v[..., None] * tint[i]


def galaxy(args, out):
    """Gold core, blue arms, pink knots, dark dust lanes, on a clear background."""
    n = args.size
    g = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(g, g)
    scene = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=2)
    mat = bpy.data.materials.new("Gas")
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    nodes.clear()
    # Blender supplies three independent noises, already wound along the arms.
    r = np.maximum(np.hypot(x, y), 1e-3)
    look = nodes.new("ShaderNodeTexCoord").outputs["Object"]
    length = nodes.new("ShaderNodeVectorMath")
    length.operation = "LENGTH"
    link(look, length.inputs[0])
    wind = nodes.new("ShaderNodeMath")
    wind.operation = "LOGARITHM"
    link(length.outputs["Value"], wind.inputs[0])
    wind.inputs[1].default_value = math.e
    turn = nodes.new("ShaderNodeMath")
    turn.operation = "MULTIPLY"
    link(wind.outputs[0], turn.inputs[0])
    turn.inputs[1].default_value = -2.7
    spin = nodes.new("ShaderNodeVectorRotate")
    spin.rotation_type = "Z_AXIS"
    link(look, spin.inputs["Vector"])
    link(turn.outputs[0], spin.inputs["Angle"])
    join = nodes.new("ShaderNodeCombineColor")
    for k, (scale, detail) in enumerate(((3.0, 10), (6.5, 10), (13.0, 8))):
        tex = nodes.new("ShaderNodeTexNoise")
        tex.noise_dimensions = "4D"
        tex.inputs["Scale"].default_value = scale
        tex.inputs["Detail"].default_value = detail
        tex.inputs["Roughness"].default_value = 0.62
        tex.inputs["W"].default_value = args.seed * 3 + k * 17
        link(spin.outputs[0], tex.inputs["Vector"])
        link(tex.outputs[0], join.inputs[k])
    glow = nodes.new("ShaderNodeEmission")
    link(join.outputs[0], glow.inputs[0])
    link(glow.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    bpy.context.active_object.data.materials.append(mat)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2
    cam.location = (0, 0, 3)
    scene.collection.objects.link(cam)
    scene.camera = cam
    temp = os.path.join(out, "_galaxy.exr")
    scene.render.filepath = temp
    bpy.ops.render.render(write_still=True)
    loaded = bpy.data.images.load(temp)
    loaded.colorspace_settings.name = "Non-Color"
    a, b, c = np.moveaxis(np.array(loaded.pixels[:], np.float32).reshape(n, n, -1)[..., :3], 2, 0)
    bpy.data.images.remove(loaded)
    os.remove(temp)
    a, b, c = ((k - 0.5) * 2.4 for k in (a, b, c))
    phase = 2 * np.arctan2(y, x) + 5.4 * np.log(r + 0.05) + a * 2.4
    arm = (0.5 + 0.5 * np.cos(phase)) ** 2.2 + 0.4 * (0.5 + 0.5 * np.cos(phase * 2 + 1.3 + b * 2)) ** 4
    lane = (0.5 + 0.5 * np.cos(phase + 1.05)) ** 7
    disk = np.exp(-(r / 0.5) ** 1.9) * np.clip((1 - r) * 5, 0, 1)
    gas = disk * np.clip(0.1 + arm * (0.85 + b * 1.6), 0, None) * np.clip(1 - lane * (0.85 + c * 1.2), 0.05, 1)
    knots = disk * arm * np.clip(c * 2.6 + b * 1.8 - 0.28, 0, 1) ** 1.4
    core = np.exp(-(r / 0.075) ** 1.1) * 1.9 + np.exp(-(r / 0.2) ** 1.4) * 0.45 * np.clip(1 - lane * 0.6, 0, 1)
    warm = np.exp(-(r / 0.24) ** 2)[..., None]
    arms = np.array([0.16, 0.34, 1.0]) * (1 - warm) + np.array([1.0, 0.46, 0.3]) * warm
    rgb = gas[..., None] * arms * 1.9 + knots[..., None] * np.array([1.0, 0.12, 0.46]) * 3.4 + core[..., None] * np.array([1.0, 0.66, 0.3])
    rng = np.random.default_rng(args.seed)
    for _ in range(9000):
        q, t = abs(rng.normal(0, 0.36)), rng.random() * 2 * np.pi
        i, j = int((q * math.sin(t) + 1) / 2 * n), int((q * math.cos(t) + 1) / 2 * n)
        if 0 < i < n - 1 and 0 < j < n - 1 and rng.random() < 0.15 + arm[i, j]:
            v = rng.random() ** 5 * 2.2 * np.clip((0.95 - q) * 5, 0, 1)
            rgb[i, j] += v
            rgb[i - 1:i + 2, j - 1:j + 2] += v * 0.16
    rgb = 1 - np.exp(-rgb * 1.5)
    alpha = np.clip(rgb.max(-1), 0, 1)
    rgb = np.where(alpha[..., None] > 1e-3, rgb / np.maximum(alpha, 1e-3)[..., None], 0) ** 0.8
    final = bpy.data.images.new("Galaxy", n, n, alpha=True)
    final.alpha_mode = "STRAIGHT"
    final.pixels = np.dstack([rgb, alpha ** 0.7]).astype(np.float32).ravel()
    final.filepath_raw = os.path.join(out, args.name + ".png")
    final.file_format = "PNG"
    final.save()
    print("SPRITE", final.filepath_raw, flush=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser(prog="render_sky")
    ap.add_argument("--out", default="out")
    ap.add_argument("--name", default="Void")
    ap.add_argument("--size", type=int, default=1024)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--stars", type=int, default=14000)
    ap.add_argument("--galaxy", action="store_true")
    ap.add_argument("--palette", default="#1a0b4a,#c02c8c,#ffb070,#0f8c9c")
    a = ap.parse_args(argv)
    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    if not a.galaxy:
        world(a.palette.split(","), a.seed)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = a.size
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.view_settings.view_transform = "Raw"
    if a.galaxy:
        galaxy(a, out)
        return
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.angle = math.radians(90)
    scene.collection.objects.link(cam)
    scene.camera = cam
    stars = star_list(np.random.default_rng(a.seed), a.stars)
    for face, (f, u) in FACES.items():
        bf, bu = blender(f), blender(u)
        br = np.cross(bf, bu)
        cam.matrix_world = Matrix([[br[k], bu[k], -bf[k], 0] for k in range(3)] + [[0, 0, 0, 1]])
        temp = os.path.join(out, f"_{a.name}{face}.exr")
        scene.render.filepath = temp
        bpy.ops.render.render(write_still=True)
        loaded = bpy.data.images.load(temp)
        loaded.colorspace_settings.name = "Non-Color"
        img = np.array(loaded.pixels[:], np.float32).reshape(a.size, a.size, -1)[..., :4]
        bpy.data.images.remove(loaded)
        os.remove(temp)
        draw_stars(img, stars, f, u)
        rgb = (1 - np.exp(-np.clip(img[..., :3], 0, None) * 1.5)) ** (1 / 2.2)
        dither = np.random.default_rng(0).random(rgb.shape) / 255 - 0.5 / 255
        final = bpy.data.images.new(face, a.size, a.size)
        final.pixels = np.dstack([np.clip(rgb + dither, 0, 1), np.ones(rgb.shape[:2])]).astype(np.float32).ravel()
        final.filepath_raw = os.path.join(out, f"{a.name}{face}.png")
        final.file_format = "PNG"
        final.save()
        print("FACE", final.filepath_raw, flush=True)


try:
    main()
except SystemExit:
    raise
except BaseException:
    import traceback
    traceback.print_exc()
    sys.exit(1)
