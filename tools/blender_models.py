"""Procedural Blender models -> GLB for Mr. Scoops (runs headless in Blender 5.3).

Units: metres. Blender Z-up, character/prop FRONT = +Y (-> Godot -Z after glTF).
"""
import bpy, math, random

OUT = r"G:/mrscoops/project/assets/models"
rnd = random.Random(7)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough=0.6, metal=0.0, emit=None, es=1.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit is not None:
        b.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1.0)
        b.inputs["Emission Strength"].default_value = es
    return m


def _fin(ob, m, smooth=False):
    if m is not None:
        ob.data.materials.append(m)
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
    return ob


def sphere(loc, r, m=None, scale=(1, 1, 1), seg=18, rings=12, rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    ob = bpy.context.object
    ob.scale = scale
    if rot:
        ob.rotation_euler = rot
    return _fin(ob, m, True)


def cyl(loc, r, depth, m=None, r2=None, verts=16, rot=None, scale=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc)
    ob = bpy.context.object
    if rot:
        ob.rotation_euler = rot
    if scale:
        ob.scale = scale
    return _fin(ob, m, True)


def cone(loc, r1, r2, depth, m=None, verts=14, rot=None):
    return cyl(loc, r1, depth, m, r2=r2, verts=verts, rot=rot)


def box(loc, size, m=None, rot=None, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    ob = bpy.context.object
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rot:
        ob.rotation_euler = rot
    if bevel > 0:
        md = ob.modifiers.new("Bevel", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
    return _fin(ob, m, False)


def torus(loc, r_maj, r_min, m=None, rot=None):
    bpy.ops.mesh.primitive_torus_add(location=loc, major_radius=r_maj, minor_radius=r_min,
                                     major_segments=20, minor_segments=8)
    ob = bpy.context.object
    if rot:
        ob.rotation_euler = rot
    return _fin(ob, m, True)


def export(name):
    for ob in list(bpy.data.objects):
        if ob.type == "MESH" and len(ob.modifiers):
            bpy.context.view_layer.objects.active = ob
            ob.select_set(True)
            for md in list(ob.modifiers):
                bpy.ops.object.modifier_apply(modifier=md.name)
    tris = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            ob.data.calc_loop_triangles()
            tris += len(ob.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=OUT + "/" + name + ".glb", export_format="GLB")
    print("[MODEL] %s  tris=%d  objs=%d" % (name, tris, len([o for o in bpy.data.objects if o.type == "MESH"])))


# ------------------------------------------------------------------ VILLAIN
def build_scoops():
    reset()
    vanilla = mat("vanilla", (0.96, 0.90, 0.78), 0.45)
    straw = mat("strawberry", (0.95, 0.60, 0.66), 0.42)
    choc = mat("chocolate", (0.30, 0.17, 0.10), 0.5)
    waffle = mat("waffle", (0.80, 0.60, 0.30), 0.72)
    cherry = mat("cherry", (0.72, 0.05, 0.07), 0.22)
    teeth = mat("teeth", (0.93, 0.88, 0.62), 0.45)
    mouth = mat("mouth", (0.16, 0.04, 0.05), 0.6)
    eyew = mat("eyew", (0.95, 0.95, 0.90), 0.3)
    iris = mat("iris", (0.55, 0.08, 0.06), 0.25)
    pupil = mat("pupil", (0.03, 0.02, 0.02), 0.3)
    bow = mat("bow", (0.80, 0.05, 0.09), 0.4)
    spr_mats = [
        mat("spr_p", (0.97, 0.66, 0.76), 0.4), mat("spr_m", (0.64, 0.90, 0.76), 0.4),
        mat("spr_s", (0.68, 0.87, 0.97), 0.4), mat("spr_b", (1.0, 0.95, 0.70), 0.4),
    ]
    # legs (stacked melting scoops + cone shin guards)
    for sx, m1, m2 in ((-1, choc, vanilla), (1, straw, choc)):
        sphere((sx * 0.44, 0.05, 0.2), 0.3, m1, (1.05, 1.15, 0.7))
        sphere((sx * 0.42, 0.0, 0.66), 0.33, m2, (1.0, 0.95, 0.95))
        sphere((sx * 0.40, 0.0, 1.1), 0.37, m1, (1.0, 0.95, 0.9))
        cyl((sx * 0.42, 0.06, 0.42), 0.24, 0.5, waffle, r2=0.16)  # cone guard
        cone((sx * 0.42, 0.3, 0.36), 0.1, 0.0, 0.3, waffle, rot=(math.pi / 2, 0, 0))
    # belly + chest scoops
    sphere((0, 0.0, 1.52), 0.74, vanilla, (1.0, 0.88, 0.95))
    sphere((0.45, 0.42, 1.45), 0.42, straw)
    sphere((-0.48, 0.38, 1.30), 0.38, choc)
    sphere((0.58, 0.02, 2.02), 0.44, straw)
    sphere((-0.58, 0.02, 2.0), 0.44, choc)
    sphere((0.05, -0.45, 1.62), 0.5, straw)   # back bulge
    # head + swirl top
    sphere((0, 0.12, 2.62), 0.52, vanilla, (1.0, 0.95, 1.05))
    sphere((0, 0.16, 3.0), 0.31, straw, (1.0, 0.95, 0.8))
    sphere((0.12, 0.08, 3.2), 0.17, straw)
    # waffle cone hat + cherry
    cone((-0.32, 0.02, 3.12), 0.26, 0.02, 0.9, waffle, rot=(0.1, -0.32, 0))
    sphere((0.36, 0.2, 3.06), 0.14, cherry)
    cyl((0.36, 0.2, 3.26), 0.02, 0.22, cherry, rot=(0.3, 0.2, 0))
    # face (front = +Y)
    sphere((0.0, 0.5, 2.44), 1.0, mouth, (0.42, 0.24, 0.3))
    for i in range(6):
        tx = -0.24 + i * 0.096
        cone((tx, 0.62, 2.60), 0.05, 0.0, 0.17, teeth, rot=(math.pi, 0, 0))
        if i % 2 == 0:
            cone((tx + 0.05, 0.62, 2.28), 0.045, 0.0, 0.15, teeth)
    for sx in (-1, 1):
        sphere((sx * 0.24, 0.48, 2.86), 0.125, eyew)
        sphere((sx * 0.24, 0.585, 2.86), 0.058, iris)
        sphere((sx * 0.24, 0.635, 2.86), 0.024, pupil)
        box((sx * 0.24, 0.44, 3.02), (0.22, 0.06, 0.06), choc, rot=(0, sx * 0.35, 0))
    # bow tie
    cone((0.17, 0.68, 2.08), 0.16, 0.02, 0.3, bow, rot=(0, math.pi / 2, 0))
    cone((-0.17, 0.68, 2.08), 0.16, 0.02, 0.3, bow, rot=(0, -math.pi / 2, 0))
    sphere((0, 0.7, 2.08), 0.07, bow)
    # arms (scoop chains) + claws + spikes
    for sx in (-1, 1):
        sphere((sx * 0.86, 0.06, 1.78), 0.3, straw if sx > 0 else choc)
        sphere((sx * 1.0, 0.14, 1.32), 0.28, vanilla if sx > 0 else straw)
        sphere((sx * 1.06, 0.30, 0.9), 0.25, choc if sx > 0 else vanilla)
        for k in (-1, 0, 1):
            cone((sx * 1.06 + k * 0.1, 0.42, 0.68), 0.05, 0.0, 0.3, waffle, rot=(0.5, 0, k * 0.2))
        # shoulder / forearm / shin spikes
        cone((sx * 0.95, 0.1, 2.2), 0.17, 0.0, 0.55, waffle, rot=(0, sx * 0.5, 0))
        cone((sx * 1.05, 0.05, 2.05), 0.13, 0.0, 0.4, waffle, rot=(0, sx * 1.0, 0))
        cone((sx * 1.15, 0.15, 1.5), 0.1, 0.0, 0.34, waffle, rot=(0, sx * 1.5, 0))
        cone((sx * 0.46, 0.36, 0.86), 0.1, 0.0, 0.3, waffle, rot=(1.2, 0, 0))
    # melt drips
    for (dx, dy, dz) in ((0.3, 0.5, 1.15), (-0.35, 0.5, 1.05), (0.6, 0.35, 1.9), (-0.62, 0.3, 1.75), (0.1, 0.6, 1.95)):
        cone((dx, dy, dz), 0.09, 0.0, 0.32, vanilla, rot=(math.pi, 0, 0))
    # sprinkles scattered on the body
    for i in range(46):
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(0.35, 2.6)
        rr = 0.75
        px = math.sin(b) * math.cos(a) * rr
        py = math.sin(b) * math.sin(a) * rr * 0.88
        pz = 1.52 + math.cos(b) * rr * 0.95
        if pz < 0.4:
            continue
        cyl((px, py, pz), 0.017, 0.1, spr_mats[i % 4],
            rot=(rnd.uniform(0, 3), rnd.uniform(0, 3), rnd.uniform(0, 3)))
    export("scoops")


# ------------------------------------------------------------------ HEROES
def hero_base(pants, boots, torso_m, skin, glove, torso_shape="box"):
    # boots + legs
    for sx in (-1, 1):
        box((sx * 0.115, 0.05, 0.07), (0.17, 0.29, 0.14), boots, bevel=0.03)
        cyl((sx * 0.115, 0.0, 0.28), 0.085, 0.34, pants)
        cyl((sx * 0.115, 0.0, 0.63), 0.1, 0.4, pants)
    box((0, 0, 0.95), (0.34, 0.22, 0.2), pants, bevel=0.04)
    # torso
    if torso_shape == "long":
        cyl((0, 0, 1.08), 0.25, 0.95, torso_m, r2=0.34)
    else:
        box((0, 0, 1.28), (0.42, 0.25, 0.52), torso_m, bevel=0.06)
    # arms + hands
    for sx in (-1, 1):
        sphere((sx * 0.25, 0, 1.5), 0.105, torso_m)
        cyl((sx * 0.30, 0, 1.25), 0.07, 0.52, torso_m)
        sphere((sx * 0.30, 0.02, 0.96), 0.07, glove)
    cyl((0, 0, 1.6), 0.055, 0.1, skin)
    sphere((0, 0.01, 1.74), 0.155, skin, (0.95, 1.0, 1.12))


def build_volt():
    reset()
    suit = mat("v_suit", (0.16, 0.17, 0.20), 0.6)
    orange = mat("v_orange", (1.0, 0.42, 0.08), 0.45, emit=(1.0, 0.42, 0.08), es=0.25)
    helm = mat("v_helm", (0.09, 0.10, 0.12), 0.35)
    visor = mat("v_visor", (0.30, 0.75, 1.0), 0.2, emit=(0.35, 0.8, 1.0), es=1.2)
    gun = mat("v_gun", (0.35, 0.36, 0.4), 0.4, metal=0.6)
    boots = mat("v_boots", (0.08, 0.08, 0.09), 0.6)
    skin = mat("skin1", (0.93, 0.79, 0.66), 0.6)
    hero_base(suit, boots, suit, skin, mat("v_glove", (0.1, 0.1, 0.11), 0.6))
    box((0, 0.135, 1.38), (0.32, 0.035, 0.22), orange, bevel=0.01)
    box((0, 0.13, 1.13), (0.36, 0.03, 0.05), orange)
    for sx in (-1, 1):
        box((sx * 0.30, 0.075, 1.02), (0.13, 0.02, 0.1), orange)
        cyl((sx * 0.19, 0.01, 1.76), 0.06, 0.06, gun, rot=(0, math.pi / 2, 0))
        box((sx * 0.115, 0.05, 0.18), (0.16, 0.2, 0.06), suit, bevel=0.02)  # knee pads
    sphere((0, 0.01, 1.76), 0.19, helm, (1.0, 1.0, 1.02))
    box((0, 0.17, 1.77), (0.26, 0.05, 0.075), visor, bevel=0.015)
    cyl((0.21, -0.02, 1.95), 0.008, 0.3, gun)  # antenna
    box((0, -0.145, 1.32), (0.3, 0.06, 0.3), mat("v_pack", (0.13, 0.14, 0.16), 0.5), bevel=0.02)
    box((0, -0.19, 1.32), (0.1, 0.02, 0.1), orange)
    export("volt")


def build_cryo():
    reset()
    coat = mat("c_coat", (0.30, 0.40, 0.50), 0.7, )
    fur = mat("c_fur", (0.90, 0.87, 0.78), 0.9)
    scarf = mat("c_scarf", (0.16, 0.17, 0.2), 0.8)
    hair = mat("c_hair", (0.13, 0.10, 0.08), 0.7)
    skin = mat("skin2", (0.94, 0.80, 0.67), 0.6)
    boots = mat("c_boots", (0.24, 0.18, 0.12), 0.6)
    pants = mat("c_pants", (0.16, 0.18, 0.22), 0.7)
    hero_base(pants, boots, coat, skin, mat("c_glove", (0.14, 0.14, 0.16), 0.6), torso_shape="long")
    torus((0, 0, 1.58), 0.19, 0.055, fur)
    box((0, 0.07, 1.5), (0.28, 0.22, 0.1), scarf, bevel=0.03)
    sphere((0, -0.02, 1.83), 0.165, hair, (1.0, 1.0, 0.85))
    box((0, 0.08, 1.15), (0.05, 0.02, 0.7), fur)  # coat seam trim
    for sx in (-1, 1):
        cyl((sx * 0.22, 0.02, 1.05), 0.03, 0.12, mat("c_vial", (0.45, 0.8, 1.0), 0.2, emit=(0.45, 0.8, 1.0), es=0.8))
    cyl((-0.24, 0.14, 0.98), 0.05, 0.16, mat("c_lamp", (0.85, 0.62, 0.25), 0.4, emit=(1.0, 0.7, 0.3), es=0.5))
    export("cryo")


def build_echo():
    reset()
    shirt = mat("e_shirt", (0.64, 0.60, 0.44), 0.75)
    vest = mat("e_vest", (0.36, 0.37, 0.24), 0.7)
    pants = mat("e_pants", (0.36, 0.33, 0.24), 0.75)
    boots = mat("e_boots", (0.14, 0.11, 0.08), 0.6)
    skin = mat("skin3", (0.92, 0.78, 0.64), 0.6)
    metal = mat("e_metal", (0.55, 0.56, 0.60), 0.35, metal=0.8)
    gold = mat("e_gold", (0.95, 0.78, 0.3), 0.3, metal=0.9, emit=(1.0, 0.8, 0.3), es=0.3)
    hair = mat("e_hair", (0.15, 0.12, 0.09), 0.7)
    hero_base(pants, boots, shirt, skin, mat("e_glove", (0.25, 0.23, 0.2), 0.6))
    box((0, 0.02, 1.33), (0.44, 0.28, 0.36), vest, bevel=0.04)
    box((0, 0.155, 1.38), (0.3, 0.03, 0.26), vest, bevel=0.01)
    cylinder = cyl
    cylinder((0, 0, 1.04), 0.22, 0.06, mat("e_belt", (0.25, 0.18, 0.12), 0.6))
    for sx in (-1, 1):
        sphere((sx * 0.13, 0.17, 1.02), 0.045, gold)
        cone((sx * 0.19, 0.0, 1.82), 0.09, 0.0, 0.26, metal, rot=(0, sx * math.pi / 2, 0))
        box((sx * 0.2, 0.1, 1.35), (0.12, 0.06, 0.14), vest, bevel=0.02)  # pouches
    sphere((0, 0.01, 1.78), 0.165, shirt, (1.0, 1.0, 1.02))
    sphere((0, -0.01, 1.84), 0.16, hair, (1.0, 1.0, 0.8))
    cyl((0, 0.12, 1.88), 0.14, 0.05, metal)  # headband
    box((0, -0.17, 1.35), (0.3, 0.08, 0.34), mat("e_pack", (0.28, 0.25, 0.18), 0.7), bevel=0.03)
    export("echo")


def build_cocoa():
    reset()
    cream = mat("k_cream", (0.92, 0.88, 0.78), 0.75)
    white = mat("k_white", (0.96, 0.94, 0.88), 0.7)
    maroon = mat("k_maroon", (0.5, 0.15, 0.18), 0.65)
    copper = mat("k_copper", (0.72, 0.42, 0.22), 0.35, metal=0.85)
    skin = mat("skin4", (0.94, 0.80, 0.66), 0.6)
    boots = mat("k_boots", (0.3, 0.22, 0.14), 0.6)
    pants = mat("k_pants", (0.42, 0.36, 0.26), 0.75)
    hero_base(pants, boots, cream, skin, mat("k_glove", (0.3, 0.25, 0.2), 0.6), torso_shape="long")
    box((0, 0.17, 1.02), (0.27, 0.035, 0.5), white, bevel=0.01)
    box((0, 0.195, 0.80), (0.27, 0.03, 0.06), maroon)
    box((0, 0.19, 1.2), (0.1, 0.035, 0.03), maroon)
    box((0, 0.19, 1.2), (0.03, 0.035, 0.1), maroon)
    for sx in (-1, 1):
        cyl((sx * 0.3, 0, 0.96), 0.055, 0.18, skin)      # rolled sleeves forearms
        box((sx * 0.16, 0.13, 1.05), (0.1, 0.06, 0.12), maroon, bevel=0.02)  # pouches
    sphere((0, 0.01, 1.76), 0.155, skin, (0.95, 1.0, 1.1))
    cyl((0, 0.01, 1.93), 0.175, 0.13, white)
    box((0, 0.14, 1.88), (0.28, 0.16, 0.025), white, bevel=0.01)
    cyl((0, -0.20, 1.24), 0.11, 0.44, copper)
    cyl((0, -0.20, 1.5), 0.04, 0.08, mat("k_valve", (0.5, 0.5, 0.52), 0.3, metal=0.9))
    tour = torus((0, -0.20, 1.42), 0.115, 0.02, maroon)
    export("cocoa")


# ------------------------------------------------------------------ PROPS
def build_vending():
    reset()
    red = mat("vm_red", (0.82, 0.16, 0.2), 0.4)
    dark = mat("vm_dark", (0.07, 0.07, 0.08), 0.5)
    cream = mat("vm_cream", (0.93, 0.9, 0.8), 0.55, emit=(0.93, 0.9, 0.8), es=0.45)
    glass = mat("vm_glass", (0.85, 0.9, 0.92), 0.1, emit=(0.8, 0.88, 0.9), es=0.25)
    scr = mat("vm_screen", (0.3, 0.85, 0.6), 0.2, emit=(0.3, 0.85, 0.6), es=1.2)
    chrome = mat("vm_chrome", (0.6, 0.62, 0.66), 0.25, metal=0.9)
    box((0, 0, 0.06), (1.26, 0.84, 0.12), dark, bevel=0.02)
    box((0, 0, 1.05), (1.2, 0.78, 1.86), red, bevel=0.03)
    box((0, 0, 2.02), (1.26, 0.84, 0.08), dark, bevel=0.02)
    box((0, 0.395, 1.72), (0.72, 0.03, 1.0), glass)          # window bg
    box((0, 0.4, 1.98), (1.0, 0.06, 0.16), cream)            # sign plate
    for r in range(3):
        z = 1.32 + r * 0.34
        box((0, 0.42, z), (0.68, 0.05, 0.02), dark)
        for k in range(4):
            box((-0.24 + k * 0.16, 0.425, z + 0.11), (0.12, 0.05, 0.2),
                [mat("vm_p1", (0.95, 0.9, 0.75)), mat("vm_p2", (0.45, 0.25, 0.12)),
                 mat("vm_p3", (0.92, 0.5, 0.55)), mat("vm_p4", (0.6, 0.88, 0.75))][(k + r) % 4])
    # control column
    box((0.43, 0.4, 1.25), (0.26, 0.04, 1.25), dark, bevel=0.01)
    box((0.43, 0.425, 1.75), (0.18, 0.02, 0.09), scr)
    for b in range(3):
        box((0.36 + b * 0.07, 0.425, 1.55), (0.045, 0.02, 0.045), chrome)
    box((0.43, 0.425, 1.36), (0.06, 0.02, 0.12), mat("vm_slot", (0.02, 0.02, 0.02)))
    box((0, 0.4, 0.5), (0.66, 0.05, 0.24), dark, bevel=0.01)   # pickup flap
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl((sx * 0.5, sy * 0.3, 0.02), 0.05, 0.04, chrome)
    export("vending_machine")


def build_crate():
    reset()
    wood = mat("cr_wood", (0.55, 0.40, 0.24), 0.8)
    wood2 = mat("cr_wood2", (0.68, 0.52, 0.32), 0.75)
    box((0, 0, 0.38), (0.72, 0.72, 0.72), wood)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((sx * 0.36, sy * 0.36, 0.39), (0.08, 0.08, 0.8), wood2, bevel=0.01)
    for z in (0.08, 0.39, 0.7):
        for s in (-1, 1):
            box((0, s * 0.37, z), (0.8, 0.05, 0.07), wood2)
            box((s * 0.37, 0, z), (0.05, 0.8, 0.07), wood2)
    box((0, 0.375, 0.39), (0.62, 0.03, 0.09), wood2, rot=(0, 0.6, 0))
    box((0, -0.375, 0.39), (0.62, 0.03, 0.09), wood2, rot=(0, -0.6, 0))
    export("crate")


def build_barrel():
    reset()
    steel = mat("br_steel", (0.35, 0.38, 0.42), 0.45, metal=0.75)
    band = mat("br_band", (0.2, 0.22, 0.25), 0.5, metal=0.8)
    cyl((0, 0, 0.45), 0.3, 0.9, steel, verts=20)
    for z in (0.12, 0.45, 0.78):
        torus((0, 0, z), 0.305, 0.022, band)
    cyl((0, 0, 0.902), 0.29, 0.02, band, verts=20)
    cyl((0, 0, 0.92), 0.06, 0.04, steel)
    export("barrel")


def build_cone_sign():
    reset()
    wafer = mat("cs_wafer", (0.82, 0.63, 0.30), 0.65)
    pink = mat("cs_pink", (0.98, 0.62, 0.72), 0.4, emit=(1.0, 0.6, 0.72), es=0.9)
    mint = mat("cs_mint", (0.64, 0.92, 0.78), 0.4, emit=(0.6, 0.9, 0.75), es=0.8)
    cherry = mat("cs_cherry", (0.85, 0.06, 0.1), 0.3, emit=(0.9, 0.1, 0.12), es=0.6)
    dark = mat("cs_dark", (0.1, 0.1, 0.11), 0.5)
    cyl((0, 0, 1.9), 0.05, 1.6, dark)          # pole
    box((0, 0, 2.75), (0.08, 0.08, 0.8), dark)  # bracket
    cone((0, 0.12, 2.9), 0.26, 0.02, 0.62, wafer, rot=(0.2, 0, 0))
    sphere((0, 0.2, 3.3), 0.28, pink)
    sphere((0.02, 0.18, 3.55), 0.2, mint)
    sphere((0, 0.16, 3.76), 0.09, cherry)
    export("cone_sign")


def build_lamp():
    reset()
    dark = mat("lp_dark", (0.06, 0.065, 0.07), 0.5)
    tube = mat("lp_tube", (1.0, 0.98, 0.9), 0.4, emit=(1.0, 0.95, 0.82), es=3.0)
    box((0, 0, 0.04), (1.0, 1.0, 0.08), dark, bevel=0.02)
    box((0, 0, -0.015), (0.72, 0.72, 0.05), tube)
    for sx in (-1, 1):
        cyl((sx * 0.4, 0, 0.0), 0.012, 0.5, dark, rot=(math.pi / 2, 0, 0))
    export("lamp_fixture")


if __name__ == "__main__":
    build_scoops()
    build_volt()
    build_cryo()
    build_echo()
    build_cocoa()
    build_vending()
    build_crate()
    build_barrel()
    build_cone_sign()
    build_lamp()
    print("ALL MODELS DONE")
