"""build_prop_kit_v24.py — headless Blender prop kit (v24 art pass, phase C).

Builds ~28 small set-dressing GLBs in one run into assets/models/. Table-driven:
("b", (sx,sy,sz), (x,y,z), col) box | ("c", (r,h), (x,y,z), col, axis) cylinder
("s", r, (x,y,z), col) sphere | ("k", (r,h), (x,y,z), col) cone
col = (r,g,b) or (r,g,b,emission)
Run: blender.exe -b -P tools/build_prop_kit_v24.py
"""
import bpy, math, os
from mathutils import Vector

OUT = "G:/mrscoops-v12/project/assets/models"
M = (0.45, 0.47, 0.50); RUST = (0.42, 0.28, 0.18); ST = (0.55, 0.57, 0.60); YEL = (0.85, 0.68, 0.18)
RED = (0.62, 0.12, 0.10); CRM = (0.90, 0.86, 0.78); WOOD = (0.55, 0.42, 0.28); GRN = (0.22, 0.45, 0.28)
DK = (0.12, 0.12, 0.14); WHT = (0.90, 0.90, 0.90); ICE = (0.72, 0.88, 1.0, 0.25); ORG = (0.90, 0.42, 0.10)
BLK = (0.06, 0.06, 0.07); BULB = (1.0, 0.85, 0.55, 4.0); LEDR = (1.0, 0.15, 0.1, 5.0); LEDG = (0.2, 1.0, 0.35, 4.0)

PROPS = {
 "baseboard": [("b", (2.0, 0.12, 0.035), (0, 0.06, 0), DK), ("b", (2.0, 0.03, 0.05), (0, 0.115, 0), (0.2, 0.2, 0.22))],
 "beam": [("b", (3.0, 0.22, 0.16), (0, 0, 0), (0.34, 0.26, 0.18)), ("b", (0.08, 0.26, 0.2), (-1.45, 0, 0), DK), ("b", (0.08, 0.26, 0.2), (1.45, 0, 0), DK)],
 "duct": [("b", (2.4, 0.45, 0.6), (0, 0, 0), M), ("b", (0.06, 0.5, 0.66), (-1.18, 0, 0), ST), ("b", (0.06, 0.5, 0.66), (1.18, 0, 0), ST)],
 "duct_grille": [("b", (0.62, 0.46, 0.06), (0, 0, 0), M), ("b", (0.52, 0.03, 0.08), (0, 0.15, 0.01), DK), ("b", (0.52, 0.03, 0.08), (0, 0.05, 0.01), DK), ("b", (0.52, 0.03, 0.08), (0, -0.05, 0.01), DK), ("b", (0.52, 0.03, 0.08), (0, -0.15, 0.01), DK)],
 "pipe_elbow": [("c", (0.12, 0.55), (0, 0.27, 0), RUST, "z"), ("c", (0.12, 0.55), (0.27, 0.55, 0), RUST, "x"), ("s", 0.14, (0, 0.55, 0), RUST)],
 "valve_wheel": [("c", (0.19, 0.05), (0, 0, 0), RED, "x"), ("c", (0.03, 0.3), (-0.15, 0, 0), ST, "x"), ("b", (0.34, 0.035, 0.035), (0, 0, 0), RED), ("b", (0.035, 0.34, 0.035), (0, 0, 0), RED)],
 "cable_tray": [("b", (2.4, 0.06, 0.36), (0, 0, 0), DK), ("b", (0.05, 0.1, 0.36), (-1.0, 0.06, 0), DK), ("b", (0.05, 0.1, 0.36), (0, 0.06, 0), DK), ("b", (0.05, 0.1, 0.36), (1.0, 0.06, 0), DK), ("c", (0.022, 2.4), (0, -0.06, 0.09), BLK, "x"), ("c", (0.018, 2.4), (0, -0.05, 0.03), RED, "x"), ("c", (0.02, 2.4), (0, -0.07, -0.04), (0.2, 0.2, 0.22), "x")],
 "pallet": [("b", (1.2, 0.045, 0.14), (0, 0, -0.1), WOOD), ("b", (1.2, 0.045, 0.14), (0, 0, 0), WOOD), ("b", (1.2, 0.045, 0.14), (0, 0, 0.1), WOOD), ("b", (0.1, 0.12, 0.14), (-0.5, 0, -0.1), (0.4, 0.3, 0.2)), ("b", (0.1, 0.12, 0.14), (0, 0, -0.1), (0.4, 0.3, 0.2)), ("b", (0.1, 0.12, 0.14), (0.5, 0, -0.1), (0.4, 0.3, 0.2))],
 "crate_small": [("b", (0.6, 0.6, 0.6), (0, 0.3, 0), WOOD), ("b", (0.64, 0.06, 0.64), (0, 0.04, 0), (0.4, 0.3, 0.2)), ("b", (0.64, 0.06, 0.64), (0, 0.56, 0), (0.4, 0.3, 0.2)), ("b", (0.05, 0.6, 0.64), (0.2, 0.3, 0), (0.42, 0.31, 0.2))],
 "vat_lid": [("c", (0.9, 0.09), (0, 0.05, 0), ST, "z"), ("c", (0.12, 0.08), (0, 0.13, 0), DK, "z"), ("b", (0.5, 0.05, 0.22), (0, 0.16, 0), M)],
 "conveyor": [("b", (2.5, 0.12, 0.85), (0, 0, 0.72), DK), ("b", (0.08, 0.4, 0.9), (-1.22, 0, 0.55), M), ("b", (0.08, 0.4, 0.9), (1.22, 0, 0.55), M), ("c", (0.17, 0.8), (0, 0.1, 0.62), ST, "z"), ("c", (0.17, 0.8), (0.6, 0.1, 0.62), ST, "z"), ("c", (0.17, 0.8), (-0.6, 0.1, 0.62), ST, "z"), ("b", (0.1, 0.1, 0.55), (-1.1, 0, 0.28), M), ("b", (0.1, 0.1, 0.55), (1.1, 0, 0.28), M)],
 "control_cabinet": [("b", (0.8, 1.6, 0.4), (0, 0.8, 0), (0.3, 0.34, 0.36)), ("b", (0.62, 0.5, 0.05), (0, 1.22, 0.22), DK), ("c", (0.045, 0.06), (-0.18, 1.3, 0.25), RED, "z"), ("c", (0.045, 0.06), (0, 1.3, 0.25), LEDG, "z"), ("c", (0.045, 0.06), (0.18, 1.3, 0.25), YEL, "z"), ("b", (0.05, 1.5, 0.03), (-0.36, 0.8, 0.21), M), ("b", (0.05, 1.5, 0.03), (0.36, 0.8, 0.21), M)],
 "pendant_lamp": [("k", (0.26, 0.3), (0, 0.9, 0), DK), ("c", (0.02, 0.9), (0, 1.5, 0), DK, "z"), ("s", 0.09, (0, 0.86, 0), BULB)],
 "cage_lamp": [("c", (0.1, 0.2), (0, 0.6, 0), (1.0, 0.9, 0.7, 3.0), "z"), ("b", (0.02, 0.3, 0.02), (0.11, 0.6, 0), DK), ("b", (0.02, 0.3, 0.02), (-0.11, 0.6, 0), DK), ("b", (0.02, 0.3, 0.02), (0, 0.6, 0.11), DK), ("b", (0.02, 0.3, 0.02), (0, 0.6, -0.11), DK), ("b", (0.24, 0.03, 0.24), (0, 0.75, 0), DK)],
 "beacon": [("c", (0.11, 0.18), (0, 0.42, 0), LEDR, "z"), ("c", (0.13, 0.05), (0, 0.3, 0), DK, "z"), ("c", (0.15, 0.04), (0, 0.26, 0), ST, "z")],
 "mop_bucket": [("c", (0.24, 0.36), (0, 0.18, 0), YEL, "z"), ("c", (0.02, 1.25), (0.12, 0.6, 0.05), WOOD, "z"), ("s", 0.11, (0.12, 0.12, 0.05), CRM), ("b", (0.34, 0.2, 0.14), (0.05, 0.18, 0.06), DK)],
 "clipboard": [("b", (0.24, 0.33, 0.02), (0, 0.16, 0), WOOD), ("b", (0.16, 0.05, 0.03), (0, 0.31, 0.005), ST), ("b", (0.19, 0.23, 0.012), (0, 0.14, 0.012), CRM)],
 "poster": [("b", (0.6, 0.85, 0.02), (0, 0.5, 0), CRM), ("b", (0.6, 0.18, 0.024), (0, 0.82, 0.002), RED), ("b", (0.42, 0.08, 0.024), (0, 0.3, 0.002), (0.25, 0.3, 0.4)), ("b", (0.5, 0.05, 0.024), (0, 0.2, 0.002), (0.55, 0.45, 0.3))],
 "wall_clock": [("c", (0.22, 0.06), (0, 0.25, 0), CRM, "y"), ("c", (0.24, 0.04), (0, 0.25, -0.02), DK, "y"), ("b", (0.02, 0.16, 0.02), (0, 0.33, 0.02), DK), ("b", (0.12, 0.02, 0.02), (0.05, 0.25, 0.025), DK)],
 "floor_drain": [("c", (0.16, 0.03), (0, 0.015, 0), ST, "z"), ("b", (0.26, 0.012, 0.03), (0, 0.035, 0.05), DK), ("b", (0.26, 0.012, 0.03), (0, 0.035, -0.05), DK), ("b", (0.26, 0.012, 0.03), (0, 0.035, 0.0), DK)],
 "traffic_cone": [("k", (0.16, 0.5), (0, 0.25, 0), ORG), ("b", (0.36, 0.04, 0.36), (0, 0.02, 0), DK), ("c", (0.1, 0.07), (0, 0.33, 0), WHT, "z")],
 "ice_block": [("b", (0.8, 0.7, 0.6), (0, 0.35, 0), ICE), ("b", (0.5, 0.3, 0.35), (0.12, 0.85, -0.06), ICE), ("b", (0.3, 0.2, 0.24), (-0.3, 0.08, 0.18), ICE)],
 "toolbox": [("b", (0.5, 0.25, 0.25), (0, 0.125, 0), RED), ("b", (0.52, 0.04, 0.27), (0, 0.24, 0), (0.4, 0.08, 0.07)), ("b", (0.26, 0.05, 0.03), (0, 0.31, 0), DK)],
 "bin": [("c", (0.24, 0.62), (0, 0.31, 0), GRN, "z"), ("c", (0.26, 0.06), (0, 0.62, 0), DK, "z"), ("b", (0.04, 0.2, 0.04), (0.2, 0.55, 0), DK)],
 "bottle_cluster": [("c", (0.05, 0.3), (0.1, 0.15, 0.08), (0.3, 0.5, 0.35), "z"), ("c", (0.05, 0.3), (-0.1, 0.15, 0.05), (0.5, 0.3, 0.2), "z"), ("c", (0.05, 0.3), (0.02, 0.15, -0.12), (0.2, 0.25, 0.4), "z"), ("c", (0.045, 0.22), (0.16, 0.11, -0.08), (0.5, 0.45, 0.2), "z")],
 "hanging_chain": [("c", (0.025, 1.3), (0, 0.65, 0), DK, "z"), ("c", (0.03, 0.2), (0, 0.06, 0), ST, "z"), ("c", (0.03, 0.22), (0.06, 0.02, 0), ST, "x")],
 "gauge": [("c", (0.13, 0.07), (0, 0.6, 0), CRM, "y"), ("c", (0.15, 0.05), (0, 0.6, -0.02), ST, "y"), ("b", (0.015, 0.1, 0.02), (0.03, 0.63, 0.05), RED), ("c", (0.02, 0.22), (0, 0.4, -0.02), ST, "z")],
 "wet_floor_sign": [("b", (0.02, 0.6, 0.3), (0, 0.3, 0.09), YEL), ("b", (0.02, 0.6, 0.3), (0, 0.3, -0.09), YEL), ("b", (0.025, 0.22, 0.12), (0, 0.38, 0.1), DK)],
}


def make_mat(name, col):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    em = col[3] if len(col) > 3 else 0.0
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1.0)
    b.inputs["Roughness"].default_value = 0.55
    if em > 0.0:
        b.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1.0)
        b.inputs["Emission Strength"].default_value = em
    return m


def build(name, parts):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = []
    for part in parts:
        k = part[0]; sz = part[1]; loc = part[2]; col = part[3]
        axis = part[4] if len(part) > 4 else "z"
        if k == "b":
            bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
            o = bpy.context.active_object
            o.scale = sz
        elif k == "c":
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=sz[0], depth=sz[1],
                                                location=loc,
                                                rotation=(0, math.radians(90) if axis == "x" else 0, 0))
            o = bpy.context.active_object
        elif k == "s":
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=sz, location=loc)
            o = bpy.context.active_object
        else:  # cone
            bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=sz[0], radius2=0.0, depth=sz[1], location=loc)
            o = bpy.context.active_object
            o.location.y += 0.0
        o.data.materials.append(make_mat("m_%s_%d" % (name, len(objs)), col))
        objs.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    out = os.path.join(OUT, "kit_%s.glb" % name)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=False, export_yup=True)
    return os.path.getsize(out) // 1024


tot = 0
for nm, parts in PROPS.items():
    tot += build(nm, parts)
print("PROP KIT", len(PROPS), "pieces,", tot, "KB total")
