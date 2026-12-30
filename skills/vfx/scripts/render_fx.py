"""render_fx: render particle flipbooks from real 3D scenes in headless Blender.

    blender -b --factory-startup -P render_fx.py -- explosion --out out --name FireBurst
    blender -b --factory-startup -P render_fx.py -- vortex --out out --palette "#0b1a6b,#2f7bff,#d8f4ff"
    blender -b --factory-startup -P render_fx.py -- slash --out out --grid 4

It never touches a Blender window the user has open. Every sheet is 1024 x 1024 with
a <name>.flipbook.json note beside it. Palettes run dark, middle, hot.

  explosion  fluid simulation of fire and smoke      alpha sheet, LightEmission 0
  vortex     energy ribbons spiralling round a core  additive sheet, LightEmission 1
  slash      crescent that sweeps, then erodes       additive sheet, LightEmission 1
  firepuff   one rolling fire billow, use many       alpha sheet, LightEmission 0
  smokepuff  one lit smoke billow, use many          alpha sheet, LightEmission 0
  nebula     glowing gas threads, use many           additive sheet, LightEmission 1
  star       the boiling face of a sun              alpha sheet, for a billboard (--grid 2)

These are starting points: copy a scene function and change it for a new effect.
"""
import argparse
import math
import os
import random
import sys
import tempfile
import types

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
vfx = types.ModuleType("vfx")
with open(os.path.join(HERE, "vfxblender.py"), encoding="utf-8") as handle:
    exec(handle.read(), vfx.__dict__)

PALETTES = {
    "explosion": "#7a1200,#ff6a00,#ffe9a0",
    "vortex": "#10158a,#2f7bff,#d8f4ff",
    "slash": "#3a0a8c,#a044ff,#fff0ff",
    "firepuff": "#8a1400,#ff6a08,#ffe6a0",
    "smokepuff": "#000000,#000000,#000000",
    "nebula": "#2a3cff,#ff3ca8,#ffc070",
    "star": "#a01800,#ff7a10,#fff0b0",
}


def linear(hex_colour):
    """'#rrggbb' as linear RGBA, which is what shader nodes expect."""
    text = hex_colour.strip().lstrip("#")
    if len(text) != 6:
        raise SystemExit(f"palette colours must look like #rrggbb, got {hex_colour!r}")
    channels = [int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels], 1.0)


def key(owner, prop, pairs, linear_curve=False):
    for frame, value in pairs:
        setattr(owner, prop, value)
        owner.keyframe_insert(prop, frame=frame)
    if linear_curve:
        _linear(owner.id_data)


def _linear(id_block):
    action = id_block.animation_data.action
    curves = getattr(action, "fcurves", None)
    if curves is None:
        curves = [c for layer in action.layers for strip in layer.strips
                  for bag in strip.channelbags for c in bag.fcurves]
    for curve in curves:
        for point in curve.keyframe_points:
            point.interpolation = "LINEAR"


def camera(location, target=(0, 0, 0), ortho=None, lens=50):
    from mathutils import Vector
    data = bpy.data.cameras.new("Camera")
    if ortho:
        data.type, data.ortho_scale = "ORTHO", ortho
    else:
        data.lens = lens
    obj = bpy.data.objects.new("Camera", data)
    obj.location = location
    obj.rotation_euler = (Vector(target) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.scene.camera = obj
    return obj


def use_gpu():
    """Point Cycles at the graphics card when there is one; the CPU works too, slower."""
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        found = [d for d in prefs.devices if d.type == kind]
        if found:
            for device in prefs.devices:
                device.use = device.type == kind
            bpy.context.scene.cycles.device = "GPU"
            return kind
    return "CPU"


def clean_edges(rgba):
    """Drop stray specks and spread colour under the clear pixels.

    A noisy render leaves random colours where alpha is nearly 0, and Roblox's texture
    filtering drags them into the edge as a speckled or dark fringe.
    """
    import numpy
    alpha = rgba[:, :, 3].astype(numpy.float32)
    alpha[alpha < 10] = 0
    colour = rgba[:, :, :3].astype(numpy.float32) * (alpha[:, :, None] / 255)
    weight = alpha / 255
    for _ in range(12):
        for data in (colour, weight):
            data[:] = (data * 2 + numpy.roll(data, 1, 0) + numpy.roll(data, -1, 0)
                       + numpy.roll(data, 1, 1) + numpy.roll(data, -1, 1)) / 6
    spread = colour / numpy.maximum(weight, 1e-4)[:, :, None]
    keep = numpy.clip((alpha - 10) / 60, 0, 1)[:, :, None]
    out = rgba.copy()
    out[:, :, :3] = numpy.clip(rgba[:, :, :3] * keep + spread * (1 - keep), 0, 255)
    out[:, :, 3] = alpha
    return out


_write = vfx._write_flipbook
vfx._write_flipbook = lambda name, sheet, note: _write(
    name, clean_edges(sheet) if note["mode"] == "alpha" else sheet, note)


# --- energy material -------------------------------------------------------

def energy_material(name, palette, strength, frames, erode, scroll, scale, sweep=False, seed=0.0):
    """Streaky noise along the U axis, fading at the edges, eaten away over time.

    erode is [(frame, threshold)]: noise below the threshold is gone, so a rising
    threshold tears the shape apart instead of fading it evenly.
    """
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.surface_render_method = "BLENDED"
    mat.use_backface_culling = False
    tree = mat.node_tree
    nodes, link = tree.nodes, tree.links.new
    nodes.clear()

    def math_node(op, a, b=None, clamp=False):
        node = nodes.new("ShaderNodeMath")
        node.operation, node.use_clamp = op, clamp
        for socket, value in zip(node.inputs, (a, b)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                link(value, socket)
        return node.outputs[0]

    uv = nodes.new("ShaderNodeUVMap")
    split = nodes.new("ShaderNodeSeparateXYZ")
    link(uv.outputs[0], split.inputs[0])
    u, v = split.outputs[0], split.outputs[1]

    mapping = nodes.new("ShaderNodeMapping")
    link(uv.outputs[0], mapping.inputs["Vector"])
    mapping.inputs["Scale"].default_value = (scale[0], scale[1], 1)
    place = mapping.inputs["Location"]
    for frame, offset in ((1, 0.0), (frames, scroll)):
        place.default_value = (offset, seed, seed)
        place.keyframe_insert("default_value", frame=frame)

    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.0
    noise.inputs["Detail"].default_value = 5.0
    noise.inputs["Distortion"].default_value = 0.8
    link(mapping.outputs[0], noise.inputs["Vector"])

    # 1 in the middle of the band, 0 on both edges.
    across = math_node("SUBTRACT", 1.0, math_node("ABSOLUTE", math_node("SUBTRACT", math_node("MULTIPLY", v, 2.0), 1.0)))
    ends = math_node("MULTIPLY", math_node("MULTIPLY", u, math_node("SUBTRACT", 1.0, u)), 9.0, clamp=True)
    body = math_node("MULTIPLY", math_node("POWER", across, 0.6), ends)
    # Raw noise huddles around 0.5; stretch it so the band has real gaps and streaks.
    streaks = math_node("MULTIPLY", math_node("SUBTRACT", noise.outputs[0], 0.28), 2.3, clamp=True)
    field = math_node("MULTIPLY", streaks, body)

    threshold = nodes.new("ShaderNodeValue")
    for frame, value in erode:
        threshold.outputs[0].default_value = value
        threshold.outputs[0].keyframe_insert("default_value", frame=frame)
    heat = math_node("MULTIPLY", math_node("SUBTRACT", field, threshold.outputs[0]), 1.7, clamp=True)

    if sweep:
        head = nodes.new("ShaderNodeValue")
        for frame, value in ((1, 0.12), (max(3, frames // 4), 1.15)):
            head.outputs[0].default_value = value
            head.outputs[0].keyframe_insert("default_value", frame=frame)
        reveal = math_node("MULTIPLY", math_node("SUBTRACT", head.outputs[0], u), 9.0, clamp=True)
        heat = math_node("MULTIPLY", heat, reveal)

    ramp = nodes.new("ShaderNodeValToRGB")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.0, (0, 0, 0, 1)
    stops[1].position, stops[1].color = 0.85, linear(palette[2])
    for position, colour in ((0.16, palette[0]), (0.48, palette[1])):
        stops.new(position).color = linear(colour)
    link(heat, ramp.inputs[0])

    emission = nodes.new("ShaderNodeEmission")
    emission.inputs["Strength"].default_value = strength
    link(ramp.outputs[0], emission.inputs["Color"])
    clear, add, out = (nodes.new(kind) for kind in
                       ("ShaderNodeBsdfTransparent", "ShaderNodeAddShader", "ShaderNodeOutputMaterial"))
    link(emission.outputs[0], add.inputs[0])
    link(clear.outputs[0], add.inputs[1])
    link(add.outputs[0], out.inputs["Surface"])
    for block in (tree,):
        _linear(block)
    return mat


# --- scenes ----------------------------------------------------------------

def explosion(args, palette, rng):
    """A short burst of fuel, simulated: fire rolls up, tears, and turns to smoke."""
    scene = bpy.context.scene
    last = 32
    scene.frame_start, scene.frame_end = 1, last

    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 2.4))
    domain = bpy.context.active_object
    domain.scale = (5.6, 5.6, 5.6)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    fluid = domain.modifiers.new("Fluid", "FLUID")
    fluid.fluid_type = "DOMAIN"
    d = fluid.domain_settings
    d.domain_type = "GAS"
    d.resolution_max = args.resolution
    d.use_adaptive_domain = False
    d.cache_directory = tempfile.mkdtemp(prefix="seer_fluid_")
    d.cache_type = "ALL"
    d.cache_frame_start, d.cache_frame_end = 1, last
    d.vorticity = 0.25
    d.alpha, d.beta = 0.6, 1.6
    d.burning_rate = 0.38
    d.flame_smoke, d.flame_vorticity = 1.0, 0.9
    d.flame_ignition, d.flame_max_temp = 1.6, 3.2
    d.use_dissolve_smoke, d.dissolve_speed = True, 34
    for side in ("front", "back", "left", "right", "top", "bottom"):
        setattr(d, f"use_collision_border_{side}", False)

    # One heavy core and lopsided jets, so the silhouette is not a ball.
    jets = [((0, 0, 0.9), 0.5, (0, 0, 5.0))]
    for i in range(6):
        turn = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / 6
        push, lift = rng.uniform(5.0, 10.0), rng.uniform(2.0, 11.0)
        jets.append(((0.4 * math.cos(turn), 0.4 * math.sin(turn), 0.9), rng.uniform(0.16, 0.3),
                     (push * math.cos(turn), push * math.sin(turn), lift)))
    for place, radius, velocity in jets:
        bpy.ops.mesh.primitive_ico_sphere_add(radius=radius, subdivisions=3, location=place)
        source = bpy.context.active_object
        source.hide_render = True
        mod = source.modifiers.new("Fluid", "FLUID")
        mod.fluid_type = "FLOW"
        f = mod.flow_settings
        f.flow_type, f.flow_behavior = "BOTH", "INFLOW"
        f.fuel_amount, f.temperature, f.density = 1.6, 2.0, 1.0
        f.use_initial_velocity = True
        f.velocity_coord = velocity
        stop = rng.randint(4, 6)
        for frame, on in ((1, True), (stop, True), (stop + 1, False)):
            f.use_inflow = on
            f.keyframe_insert("use_inflow", frame=frame)

    mat = bpy.data.materials.new("Blast")
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    nodes.clear()
    volume = nodes.new("ShaderNodeVolumePrincipled")
    out = nodes.new("ShaderNodeOutputMaterial")
    link(volume.outputs[0], out.inputs["Volume"])
    volume.inputs["Color"].default_value = (0.13, 0.105, 0.1, 1)
    # Noise eats into the density, more each frame: it breaks up the smooth simulated
    # surface and makes the smoke tear away instead of hanging there.
    density = nodes.new("ShaderNodeAttribute")
    density.attribute_name = "density"
    spot = nodes.new("ShaderNodeTexCoord")
    grain = nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 2.1
    grain.inputs["Detail"].default_value = 6.0
    link(spot.outputs["Object"], grain.inputs["Vector"])
    eaten = nodes.new("ShaderNodeMapRange")
    link(grain.outputs[0], eaten.inputs["Value"])
    for frame, low in ((1, 0.2), (14, 0.3), (last, 0.6)):
        for socket, value in (("From Min", low), ("From Max", low + 0.14)):
            eaten.inputs[socket].default_value = value
            eaten.inputs[socket].keyframe_insert("default_value", frame=frame)
    torn, thick = (nodes.new("ShaderNodeMath") for _ in range(2))
    torn.operation = thick.operation = "MULTIPLY"
    thick.inputs[1].default_value = 14.0
    link(density.outputs["Fac"], torn.inputs[0])
    link(eaten.outputs[0], torn.inputs[1])
    link(torn.outputs[0], thick.inputs[0])
    link(thick.outputs[0], volume.inputs["Density"])
    volume.inputs["Density Attribute"].default_value = ""
    flame = nodes.new("ShaderNodeAttribute")
    flame.attribute_name = "flame"
    ramp = nodes.new("ShaderNodeValToRGB")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.02, (0, 0, 0, 1)
    stops[1].position, stops[1].color = 0.9, linear(palette[2])
    for position, colour in ((0.2, palette[0]), (0.55, palette[1])):
        stops.new(position).color = linear(colour)
    # Finer noise cools parts of the fire, so dark cracks run between hot cores.
    crust = nodes.new("ShaderNodeTexNoise")
    crust.inputs["Scale"].default_value = 3.2
    crust.inputs["Detail"].default_value = 5.0
    crust.inputs["Distortion"].default_value = 0.6
    link(spot.outputs["Object"], crust.inputs["Vector"])
    cool = nodes.new("ShaderNodeMapRange")
    link(crust.outputs[0], cool.inputs["Value"])
    for frame, low in ((1, 0.18), (8, 0.36), (last, 0.5)):
        for socket, value in (("From Min", low), ("From Max", low + 0.24)):
            cool.inputs[socket].default_value = value
            cool.inputs[socket].keyframe_insert("default_value", frame=frame)
    burn = nodes.new("ShaderNodeMath")
    burn.operation = "MULTIPLY"
    link(flame.outputs["Fac"], burn.inputs[0])
    link(cool.outputs[0], burn.inputs[1])
    link(burn.outputs[0], ramp.inputs[0])
    link(ramp.outputs[0], volume.inputs["Emission Color"])
    heat = nodes.new("ShaderNodeMath")
    heat.operation = "MULTIPLY"
    heat.inputs[1].default_value = 11.0
    link(burn.outputs[0], heat.inputs[0])
    link(heat.outputs[0], volume.inputs["Emission Strength"])
    domain.data.materials.clear()
    domain.data.materials.append(mat)

    for energy, angle in ((11.0, (38, 0, 48)), (0.8, (70, 0, 230))):
        sun = bpy.data.lights.new("Sun", "SUN")
        sun.energy = energy
        obj = bpy.data.objects.new("Sun", sun)
        obj.rotation_euler = [math.radians(a) for a in angle]
        scene.collection.objects.link(obj)

    camera((0, -12, 2.5), (0, 0, 2.15), ortho=5.3)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.cycles.volume_bounces = 1
    print("render device:", use_gpu(), flush=True)

    bpy.context.view_layer.objects.active = domain
    domain.select_set(True)
    bpy.ops.fluid.bake_all()
    # The smoke has torn away by here; later frames would be blank cells.
    return "alpha", 2, 30


def vortex(args, palette, rng):
    """Ribbons of energy winding around a bright core, seen slightly from above."""
    scene = bpy.context.scene
    last = 65
    scene.frame_start, scene.frame_end = 1, last
    for i in range(14):
        inner = i < 4
        radius = rng.uniform(0.5, 0.9) if inner else rng.uniform(1.0, 2.1)
        ribbon = vfx.vfx_swirl(f"Ribbon{i}", radius * 0.55, rng.uniform(1.4, 2.6), rng.uniform(0.25, 0.8),
                               turns=rng.uniform(0.6, 1.3), top_radius=radius, segments=128)
        ribbon.location.z = rng.uniform(-1.3, -0.5)
        tilt = rng.uniform(-0.22, 0.22)
        begin = rng.uniform(0, 2 * math.pi)
        turns = rng.uniform(1.0, 1.8)
        for frame, angle in ((1, begin), (last, begin + turns * 2 * math.pi)):
            ribbon.rotation_euler = (tilt, tilt, angle)
            ribbon.keyframe_insert("rotation_euler", frame=frame)
        _linear(ribbon)
        late = rng.uniform(0.0, 0.12)
        ribbon.data.materials.append(energy_material(
            f"Energy{i}", palette, 1.1 if inner else 0.7, last,
            [(1, 0.6), (12, 0.08 + late), (34, 0.16 + late), (last, 0.85)],
            scroll=rng.uniform(1.5, 3.0), scale=(3.0, 1.6), seed=rng.uniform(0, 50)))
    camera((0, -8, 4.2), (0, 0, 0.2), ortho=4.7)
    scene.render.engine = "BLENDER_EEVEE"
    return "additive", 1, last


def slash(args, palette, rng):
    """Stacked crescents that sweep across fast, then tear apart."""
    scene = bpy.context.scene
    last = 33
    scene.frame_start, scene.frame_end = 1, last
    for i, (radius, width, strength) in enumerate(((2.2, 1.35, 0.55), (2.15, 0.75, 0.6), (2.25, 0.2, 1.3))):
        arc = vfx.vfx_arc(f"Arc{i}", radius, width, sweep=205 - 12 * i, segments=128)
        arc.location = (0, 0.75, 0.02 * i)
        arc.data.materials.append(energy_material(
            f"Slash{i}", palette, strength, last,
            [(1, 0.02), (9, 0.1), (last, 0.9)],
            scroll=-1.4, scale=(2.2, 5.0), sweep=True, seed=rng.uniform(0, 50)))
    camera((0, 0, 10), ortho=5.2)
    scene.render.engine = "BLENDER_EEVEE"
    return "additive", 1, last


def puff(args, palette, rng, fire):
    """One billow that fills its cell, for building big clouds out of many small sharp ones.

    A whole explosion on one sprite is blurry and flat in 3D. Thirty of these, placed
    through a volume, hold their detail up close and shift against each other as the
    camera moves. Lit from above, so keep the particle's Rotation within about 25 degrees.
    """
    scene = bpy.context.scene
    last = 48
    scene.frame_start, scene.frame_end = 1, last
    bpy.ops.mesh.primitive_cube_add(size=2.6)
    box = bpy.context.active_object
    mat = bpy.data.materials.new("Puff")
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    nodes.clear()

    def op(kind, a, b=None, clamp=False):
        node = nodes.new("ShaderNodeMath")
        node.operation, node.use_clamp = kind, clamp
        for socket, value in zip(node.inputs, (a, b)):
            if isinstance(value, (int, float)):
                socket.default_value = value
            elif value is not None:
                link(value, socket)
        return node.outputs[0]

    def track(pairs):
        node = nodes.new("ShaderNodeValue")
        for frame, value in pairs:
            node.outputs[0].default_value = value
            node.outputs[0].keyframe_insert("default_value", frame=frame)
        return node.outputs[0]

    spot = nodes.new("ShaderNodeTexCoord").outputs["Object"]
    seed = rng.uniform(0, 80)

    def noise(scale, detail, rush):
        node = nodes.new("ShaderNodeTexNoise")
        node.noise_dimensions = "4D"
        node.inputs["Scale"].default_value = scale
        node.inputs["Detail"].default_value = detail
        link(spot, node.inputs["Vector"])
        link(track([(1, seed), (last, seed + rush)]), node.inputs["W"])
        return node.outputs[0]

    # Rounded lobes: distance to scattered points, pushed around by noise.
    lumps = noise(1.5, 3, 0.7)
    warp = nodes.new("ShaderNodeVectorMath")
    warp.operation = "ADD"
    link(spot, warp.inputs[0])
    link(lumps, warp.inputs[1])
    cells = nodes.new("ShaderNodeTexVoronoi")
    cells.feature = "SMOOTH_F1"
    cells.inputs["Scale"].default_value = 2.3
    cells.inputs["Smoothness"].default_value = 0.25
    link(warp.outputs[0], cells.inputs["Vector"])
    fine = noise(5.5, 6, 1.1)

    away = nodes.new("ShaderNodeVectorMath")
    away.operation = "LENGTH"
    link(spot, away.inputs[0])
    radius = track([(1, 0.62), (12, 0.86), (last, 1.0)] if fire else [(1, 0.7), (last, 1.12)])
    depth = op("SUBTRACT", radius, away.outputs["Value"])
    depth = op("ADD", depth, op("MULTIPLY", op("SUBTRACT", lumps, 0.5), 0.9))
    depth = op("SUBTRACT", depth, op("MULTIPLY", cells.outputs["Distance"], 0.55))
    depth = op("ADD", depth, op("MULTIPLY", op("SUBTRACT", fine, 0.5), 0.42 if fire else 0.75))
    depth = op("ADD", depth, 0.12)
    # Late frames wear through from the outside, along the noise.
    depth = op("SUBTRACT", depth, track([(1, 0.0), (20, 0.02), (last, 0.62 if fire else 0.42)]))
    solid = op("MULTIPLY", depth, 9.0 if fire else 2.0, clamp=True)  # fire has a crust, smoke does not
    # Nothing may touch the cell's edge.
    solid = op("MULTIPLY", solid, op("MULTIPLY", op("SUBTRACT", 1.2, away.outputs["Value"]), 8.0, clamp=True))
    density = op("MULTIPLY", solid, track([(1, 26.0), (20, 18.0), (last, 5.0)] if fire else [(1, 11.0), (16, 7.0), (last, 0.9)]))

    volume = nodes.new("ShaderNodeVolumePrincipled")
    out = nodes.new("ShaderNodeOutputMaterial")
    link(volume.outputs[0], out.inputs["Volume"])
    volume.inputs["Density Attribute"].default_value = ""
    volume.inputs["Color"].default_value = (0.2, 0.17, 0.165, 1) if fire else (0.62, 0.6, 0.6, 1)
    link(density, volume.inputs["Density"])
    if fire:
        hot = op("ADD", op("MULTIPLY", op("SUBTRACT", noise(2.6, 5, 1.6), 0.5), 3.4), track([(1, 0.95), (10, 0.55), (30, -0.45), (last, -1.2)]))
        hot = op("MULTIPLY", op("ADD", hot, 0.0), solid, clamp=True)
        ramp = nodes.new("ShaderNodeValToRGB")
        stops = ramp.color_ramp.elements
        stops[0].position, stops[0].color = 0.03, (0, 0, 0, 1)
        stops[1].position, stops[1].color = 0.95, linear(palette[2])
        for position, colour in ((0.25, palette[0]), (0.6, palette[1])):
            stops.new(position).color = linear(colour)
        link(hot, ramp.inputs[0])
        link(ramp.outputs[0], volume.inputs["Emission Color"])
        link(op("MULTIPLY", hot, 26.0), volume.inputs["Emission Strength"])
    _linear(mat.node_tree)
    box.data.materials.append(mat)

    for energy, angle in ((9.0, (42, 0, 38)), (0.5, (120, 0, 200))):
        sun = bpy.data.lights.new("Sun", "SUN")
        sun.energy = energy
        obj = bpy.data.objects.new("Sun", sun)
        obj.rotation_euler = [math.radians(a) for a in angle]
        scene.collection.objects.link(obj)
    camera((0, -8, 0), ortho=2.5)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.cycles.volume_bounces = 2
    print("render device:", use_gpu(), flush=True)
    return "alpha", 1, last - 1


def nebula(args, palette, rng):
    """A torn scrap of glowing gas made of thin threads and knots, like a supernova remnant.

    Real remnants are shells of bright filaments with little between them, not billows. A
    volume averages threads into fog, so they are drawn on nested, crumpled, clear shells.
    Put 30-60 of these on an expanding shell, in several palettes.
    """
    scene = bpy.context.scene
    last = 48
    scene.frame_start, scene.frame_end = 1, last
    count = 5
    for index in range(count):
        depth = index / (count - 1)  # 0 inside, 1 outside
        seed = rng.uniform(0, 90)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=6, radius=0.42 + 0.44 * depth)
        ball = bpy.context.active_object
        ball.rotation_euler = [rng.uniform(0, 6.28) for _ in range(3)]
        for size, amount in ((0.75, 0.5), (0.28, 0.2)):
            tex = bpy.data.textures.new("Crumple", "CLOUDS")
            tex.noise_scale, tex.noise_depth = size, 3
            bump = ball.modifiers.new("Crumple", "DISPLACE")
            bump.texture, bump.strength, bump.mid_level = tex, amount, 0.5
            bump.texture_coords = "LOCAL"
        bpy.ops.object.shade_smooth()
        for frame, value in ((1, 0.62), (14, 0.9), (last, 1.02)):
            ball.scale = (value, value, value)
            ball.keyframe_insert("scale", frame=frame)
        mat = bpy.data.materials.new("Threads")
        mat.use_nodes = True
        nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
        nodes.clear()

        def op(kind, a, b=None, clamp=False):
            node = nodes.new("ShaderNodeMath")
            node.operation, node.use_clamp = kind, clamp
            for socket, value in zip(node.inputs, (a, b)):
                if isinstance(value, (int, float)):
                    socket.default_value = value
                elif value is not None:
                    link(value, socket)
            return node.outputs[0]

        def track(pairs):
            node = nodes.new("ShaderNodeValue")
            for frame, value in pairs:
                node.outputs[0].default_value = value
                node.outputs[0].keyframe_insert("default_value", frame=frame)
            return node.outputs[0]

        spot = nodes.new("ShaderNodeTexCoord").outputs["Object"]

        def noise(scale, detail, offset, rush=0.0, warp=0.0):
            node = nodes.new("ShaderNodeTexNoise")
            node.noise_dimensions = "4D"
            node.inputs["Scale"].default_value = scale
            node.inputs["Detail"].default_value = detail
            node.inputs["Distortion"].default_value = warp
            link(spot, node.inputs["Vector"])
            link(track([(1, seed + offset), (last, seed + offset + rush)]), node.inputs["W"])
            return node.outputs[0]

        def thread(source, thin):
            fold = op("ABSOLUTE", op("SUBTRACT", source, 0.5))
            return op("POWER", op("SUBTRACT", 1.0, op("MULTIPLY", fold, thin), clamp=True), 3.0)

        big = thread(noise(1.9, 7, 0, 0.35, 0.9), 9.0)
        small = thread(noise(4.6, 8, 20, 0.5, 0.7), 8.0)
        patch = op("MULTIPLY", op("SUBTRACT", noise(1.7, 3, 40), 0.42, clamp=True), 5.0, clamp=True)
        knots = op("POWER", op("MULTIPLY", op("SUBTRACT", noise(7.0, 4, 50), 0.56, clamp=True), 6.0, clamp=True), 2.0)
        light = op("ADD", op("MULTIPLY", big, 1.5), op("MULTIPLY", small, op("MULTIPLY", patch, 0.9)))
        light = op("ADD", light, op("MULTIPLY", knots, op("MULTIPLY", big, 4.0)))
        light = op("ADD", light, op("MULTIPLY", patch, 0.035))
        wear = op("SUBTRACT", noise(2.4, 4, 80), track([(1, 0.1), (20, 0.24), (last, 0.68)]))
        light = op("MULTIPLY", light, op("MULTIPLY", wear, 5.0, clamp=True))

        hue = op("ADD", op("MULTIPLY", op("SUBTRACT", noise(0.9, 2, 61), 0.5), 3.0), 0.75 - 0.6 * depth)
        ramp = nodes.new("ShaderNodeValToRGB")
        stops = ramp.color_ramp.elements
        stops[0].position, stops[0].color = 0.1, linear(palette[0])
        stops[1].position, stops[1].color = 0.92, linear(palette[2])
        stops.new(0.5).color = linear(palette[1])
        link(hue, ramp.inputs[0])
        glow = nodes.new("ShaderNodeEmission")
        link(ramp.outputs[0], glow.inputs["Color"])
        link(op("MULTIPLY", light, track([(1, 0.8), (12, 0.42), (last, 0.36)])), glow.inputs["Strength"])
        both = nodes.new("ShaderNodeAddShader")
        link(glow.outputs[0], both.inputs[0])
        link(nodes.new("ShaderNodeBsdfTransparent").outputs[0], both.inputs[1])
        link(both.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
        _linear(mat.node_tree)
        ball.data.materials.append(mat)
    camera((0, -8, 0), ortho=2.0)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = False
    scene.cycles.transparent_max_bounces = 32
    print("render device:", use_gpu(), flush=True)
    return "additive", 1, last - 1


def star(args, palette, rng):
    """The boiling face of a sun: bright grains, dark lanes, hot rim. Use with --cutout on a billboard."""
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, 48
    bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64, radius=1)
    ball = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    mat = bpy.data.materials.new("Sun")
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    nodes.clear()

    def op(kind, a, b):
        node = nodes.new("ShaderNodeMath")
        node.operation = kind
        for socket, value in zip(node.inputs, (a, b)):
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                link(value, socket)
        return node.outputs[0]

    spot = nodes.new("ShaderNodeTexCoord").outputs["Object"]

    def noise(scale, detail, warp, offset, rush):
        node = nodes.new("ShaderNodeTexNoise")
        node.noise_dimensions = "4D"
        node.inputs["Scale"].default_value = scale
        node.inputs["Detail"].default_value = detail
        node.inputs["Distortion"].default_value = warp
        link(spot, node.inputs["Vector"])
        key(node.inputs["W"], "default_value", [(1, args.seed + offset), (48, args.seed + offset + rush)])
        return node.outputs[0]

    grain = op("SUBTRACT", 1.0, op("MULTIPLY", op("ABSOLUTE", op("SUBTRACT", noise(7.0, 6, 1.2, 0, 0.5), 0.5), 0.0), 4.2))
    big = noise(1.8, 4, 0.8, 20, 0.25)
    facing = nodes.new("ShaderNodeLayerWeight")
    facing.inputs[0].default_value = 0.35
    heat = op("ADD", op("MULTIPLY", grain, op("MULTIPLY", big, 1.25)), op("MULTIPLY", facing.outputs["Facing"], 0.3))
    ramp = nodes.new("ShaderNodeValToRGB")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.12, linear(palette[0])
    stops[1].position, stops[1].color = 0.8, linear(palette[2])
    stops.new(0.45).color = linear(palette[1])
    link(heat, ramp.inputs[0])
    glow = nodes.new("ShaderNodeEmission")
    link(ramp.outputs[0], glow.inputs[0])
    link(glow.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    ball.data.materials.append(mat)
    camera((0, -8, 0), ortho=2.06)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = False
    print("render device:", use_gpu(), flush=True)
    return "alpha", 1, 48


def firepuff(args, palette, rng):
    return puff(args, palette, rng, True)


def smokepuff(args, palette, rng):
    return puff(args, palette, rng, False)


SCENES = {"explosion": explosion, "vortex": vortex, "slash": slash,
          "firepuff": firepuff, "smokepuff": smokepuff, "nebula": nebula, "star": star}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render_fx")
    parser.add_argument("effect", choices=SCENES)
    parser.add_argument("--out", default="out")
    parser.add_argument("--name")
    parser.add_argument("--grid", type=int, choices=(2, 4, 8), default=4)
    parser.add_argument("--palette", help="dark,middle,hot as #rrggbb")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--resolution", type=int, default=96, help="explosion: simulation detail")
    parser.add_argument("--samples", type=int, default=48, help="explosion: render quality")
    parser.add_argument("--blend", action="store_true", help="also save the .blend, to adjust by hand")
    parser.add_argument("--cutout", action="store_true", help="also save <name>.cutout.png: black turned into alpha, for BillboardGuis")
    args = parser.parse_args(argv)

    palette = (args.palette or PALETTES[args.effect]).split(",")
    if len(palette) != 3:
        raise SystemExit("--palette needs three colours: dark,middle,hot")
    vfx.OUTPUT_DIR = os.path.abspath(args.out)
    os.makedirs(vfx.OUTPUT_DIR, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if bpy.context.scene.world is None:
        bpy.context.scene.world = bpy.data.worlds.new("World")
    name = args.name or args.effect.capitalize()
    mode, start, end = SCENES[args.effect](args, palette, random.Random(args.seed))
    if args.blend:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(vfx.OUTPUT_DIR, name + ".blend"))
    path = vfx.flipbook(name, grid=args.grid, mode=mode, start=start, end=end)
    print("SHEET", path, flush=True)
    if args.cutout:
        import numpy
        sheet = bpy.data.images.load(str(path))
        data = numpy.array(sheet.pixels[:], numpy.float32).reshape(-1, 4)
        alpha = data[:, :3].max(1)
        data[:, :3] /= numpy.maximum(alpha, 1e-3)[:, None]
        data[:, 3] = alpha
        cut = bpy.data.images.new("Cutout", *sheet.size, alpha=True)
        cut.alpha_mode = "STRAIGHT"
        cut.pixels = data.ravel()
        cut.filepath_raw, cut.file_format = str(path).replace(".flipbook.png", ".cutout.png"), "PNG"
        cut.save()
        print("CUTOUT", cut.filepath_raw, flush=True)


try:
    main()
except SystemExit:
    raise
except BaseException:
    # Blender exits 0 after a script error unless told otherwise.
    import traceback
    traceback.print_exc()
    sys.exit(1)
