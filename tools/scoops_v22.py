"""scoops_v22.py — build the new Mr. Scoops from scratch (ice-cream golem concept, 2026-12-27).

Humanoid melting-sundae monster: cream/pink/chocolate scoop blobs over a rib-exposed frame,
hollow eye sockets with glowing amber eyes, gaping needle-toothed maw, cherry + syrup on a
skull-like head, broken waffle-cone horn, waffle shard pauldrons / bracers / greave, red bow
tie, rainbow sprinkles, ape-long arms with talons and syrup drips, clawed feet in puddles.

Builds a 13-bone armature with the same bone names the game animates (root, hips, spine,
chest, head, arm_L/R_upper/lower, leg_L/R_upper/lower), skins with procedural 2-nearest-bone
weights and exports a GLB.

Run:  blender.exe -b -P tools/scoops_v22.py -- --out G:/mrscoops-v12/out/scoops_v22.glb
"""
import bpy, sys, math, os, argparse, random
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--out", default="G:/mrscoops-v12/out/scoops_v22.glb")
a = ap.parse_args(argv)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
rng = random.Random(22)
OBJS = []


def mat(name, col, rough=0.55, emis=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    if emis > 0.0:
        b.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1.0)
        b.inputs["Emission Strength"].default_value = emis
    return m


CREAM = mat("fb_cream", (0.93, 0.86, 0.74), 0.35)
PINK = mat("fb_pink", (0.95, 0.60, 0.66), 0.35)
CHOC = mat("fb_choc", (0.28, 0.15, 0.10), 0.40)
WAFFLE = mat("fb_waffle", (0.70, 0.50, 0.24), 0.72)
RED = mat("fb_red", (0.66, 0.04, 0.05), 0.18)
SYRUP = mat("fb_syrup", (0.30, 0.05, 0.04), 0.12)
DARK = mat("fb_dark", (0.03, 0.02, 0.02), 0.9)
TEETH = mat("fb_teeth", (0.86, 0.80, 0.60), 0.4)
EYE = mat("fb_eye", (1.0, 0.55, 0.10), 0.3, 4.0)
SPR = [mat("fb_spr_cyan", (0.25, 0.85, 0.95), 0.4), mat("fb_spr_yel", (0.98, 0.86, 0.25), 0.4),
       mat("fb_spr_grn", (0.45, 0.85, 0.40), 0.4), mat("fb_spr_org", (0.98, 0.55, 0.20), 0.4),
       mat("fb_spr_wht", (0.95, 0.95, 0.95), 0.4)]


def _fin(m):
    o = bpy.context.active_object
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    OBJS.append(o)
    return o


def sph(loc, r, m, sc=(1.0, 1.0, 1.0), seg=14, ring=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=r, location=loc)
    o = bpy.context.active_object
    o.scale = sc
    return _fin(m)


def seg(p1, p2, r1, r2, m, verts=12):
    p1 = Vector(p1); p2 = Vector(p2); d = p2 - p1
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=d.length, location=(p1 + p2) * 0.5)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = d.to_track_quat('Z', 'Y')
    return _fin(m)


def blob(p1, p2, r, m, verts=12, rings=8):
    """ellipsoid stretched along p1->p2 (melting muscle look)"""
    p1 = Vector(p1); p2 = Vector(p2); d = p2 - p1; L = d.length
    bpy.ops.mesh.primitive_uv_sphere_add(segments=verts, ring_count=rings, radius=1.0, location=(p1 + p2) * 0.5)
    o = bpy.context.active_object
    o.scale = (r, r, L * 0.5 + r * 0.35)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = d.to_track_quat('Z', 'Y')
    return _fin(m)


def cone(loc, r, depth, m, rot=(0, 0, 0), verts=10):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=0.0, depth=depth, location=loc,
                                    rotation=(math.radians(rot[0]), math.radians(rot[1]), math.radians(rot[2])))
    return _fin(m)


def cyl(loc, r, depth, m, rot=(0, 0, 0), verts=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc,
                                        rotation=(math.radians(rot[0]), math.radians(rot[1]), math.radians(rot[2])))
    return _fin(m)


# =====================================================================  LEGS + FEET
for s in (1.0, -1.0):
    thigh_m = PINK if s > 0 else CHOC
    foot_m = CREAM if s > 0 else CHOC
    hip = (s * 0.24, 0.0, 1.04)
    knee = (s * 0.28, 0.07, 0.60)
    ankle = (s * 0.27, 0.0, 0.20)
    blob(hip, knee, 0.165, thigh_m, 12, 8)                     # thigh
    sph(knee, 0.145, CREAM if s < 0 else PINK)                 # knee blob
    blob(knee, ankle, 0.125, CREAM, 12, 8)                     # shin
    sph((ankle[0], 0.11, 0.10), 0.155, foot_m, (1.05, 1.45, 0.70))   # foot
    for k in (-1, 0, 1):                                        # toe claws
        cone((ankle[0] + k * 0.055, 0.30, 0.075), 0.032, 0.12, DARK, (78, 0, k * -8))
    for k in range(2):                                                 # melting drips on the leg
        sph((ankle[0] + rng.uniform(-0.1, 0.1), rng.uniform(-0.02, 0.14), rng.uniform(0.3, 0.55)),
            rng.uniform(0.04, 0.06), thigh_m if k else CREAM, (1, 1, 1.5))
    cyl((ankle[0], 0.06, 0.012), 0.30, 0.024, SYRUP)            # puddle ring
# right shin waffle greave + spikes
cone((-0.27, 0.16, 0.36), 0.15, 0.30, WAFFLE, (12, 0, 0), 6)
cone((-0.30, 0.10, 0.50), 0.055, 0.22, WAFFLE, (10, -22, 0))
cone((-0.18, 0.14, 0.30), 0.045, 0.16, WAFFLE, (5, 30, 0))
# left thigh waffle patch
cone((0.26, 0.16, 0.84), 0.10, 0.20, WAFFLE, (8, 8, 0), 6)

# =====================================================================  HIPS / TORSO
sph((0, 0.0, 1.06), 0.27, PINK, (1.25, 0.95, 0.85))            # hips
sph((0, 0.03, 1.30), 0.26, PINK, (1.10, 0.95, 0.80))           # melting belly swirl
sph((0.14, 0.04, 1.62), 0.26, CREAM, (1.15, 0.90, 1.05))       # ribcage (cream)
sph((-0.16, 0.02, 1.66), 0.22, CHOC, (0.95, 0.85, 1.0))        # chocolate flank patch
for i, z in enumerate((1.50, 1.61, 1.72)):                     # exposed rib bars
    cyl((0.0, 0.26 - i * 0.015, z), 0.030, 0.40 - i * 0.03, CREAM, (0, 90, 0), 8)
sph((0.0, 0.0, 1.90), 0.16, CREAM, (1.2, 0.9, 0.8))            # trapezius hump (hunched)
# bow tie (upper chest, slightly melting)
for s in (1.0, -1.0):
    sph((s * 0.105, 0.29, 1.80), 0.075, RED, (1.5, 0.45, 0.95))
    cone((s * 0.10, 0.30, 1.745), 0.028, 0.10, RED, (180, 0, 0), 8)
sph((0.0, 0.305, 1.80), 0.048, RED, (0.75, 0.7, 0.95))

# =====================================================================  ARMS (ape-long)
for s in (1.0, -1.0):
    up_m = PINK if s > 0 else CHOC
    hand_m = CREAM if s > 0 else CHOC
    sh = (s * 0.50, 0.0, 1.79)
    el = (s * 0.66, 0.03, 1.30)
    wr = (s * 0.63, 0.12, 0.82)
    sph(sh, 0.20, CHOC if s < 0 else PINK, (1.05, 0.95, 0.95))   # shoulder ball
    blob(sh, el, 0.145, up_m, 12, 8)                             # upper arm
    sph(el, 0.125, CREAM, (1, 1, 1))                             # elbow
    blob(el, wr, 0.115, CREAM if s > 0 else up_m, 12, 8)         # forearm
    sph((wr[0], wr[1] + 0.03, wr[2] - 0.10), 0.115, hand_m, (1.0, 1.15, 1.05))   # hand
    for k in range(4):                                           # fingers + talons
        fx = wr[0] + (k - 1.5) * 0.047
        base = (fx, wr[1] + 0.08, wr[2] - 0.14)
        tip = (fx + (k - 1.5) * 0.02, wr[1] + 0.16, wr[2] - 0.34 - abs(k - 1.5) * 0.02)
        seg(base, tip, 0.026, 0.017, hand_m, 8)
        cone((tip[0], tip[1] + 0.02, tip[2] - 0.05), 0.022, 0.11, SYRUP if s < 0 else CHOC, (160, 0, 0), 8)
    for k in range(2):                                                  # syrup drips off the claws
        sph((wr[0] + rng.uniform(-0.08, 0.08), wr[1] + rng.uniform(0.05, 0.15), wr[2] - 0.36 - k * 0.07),
            rng.uniform(0.022, 0.034), SYRUP, (1, 1, 1.9))
    # waffle bracer shards on the forearm
    cone((s * 0.70, 0.10, 1.12), 0.065, 0.26, WAFFLE, (0, s * -28, 0), 6)
    cone((s * 0.62, 0.18, 1.02), 0.05, 0.18, WAFFLE, (18, 0, 0), 6)
    # shoulder pauldron spikes
    n = 3 if s > 0 else 2
    for k in range(n):
        cone((s * (0.48 + 0.09 * k), -0.02 + 0.07 * k, 1.96 + 0.05 * k), 0.075 - 0.014 * k,
             0.34 - 0.05 * k, WAFFLE, (0, s * (18 + 12 * k), s * -10), 6)

# =====================================================================  NECK + HEAD
seg((0, 0.0, 1.88), (0, 0.02, 2.04), 0.115, 0.10, CREAM, 12)
sph((0, 0.03, 2.16), 0.25, CREAM, (0.95, 1.05, 1.10))            # skull scoop
sph((0.08, 0.05, 2.34), 0.135, PINK, (1.20, 1.05, 0.50))         # strawberry crown patch
sph((-0.17, 0.06, 2.10), 0.115, PINK, (0.55, 1.0, 0.85))         # cheek blob
sph((0.18, 0.05, 2.09), 0.11, CHOC, (0.55, 1.0, 0.85))           # chocolate cheek
seg((-0.16, 0.235, 2.265), (0.16, 0.235, 2.265), 0.042, 0.042, CREAM, 8)   # brow ridge
for s in (1.0, -1.0):                                             # hollow sockets + glowing eyes
    sph((s * 0.105, 0.245, 2.185), 0.078, DARK, (1.0, 0.55, 1.0))
    sph((s * 0.105, 0.285, 2.185), 0.031, EYE, (1, 1, 1), 10, 6)
# gaping maw: lower jaw, dark throat, needle teeth
sph((0, 0.19, 2.00), 0.15, CREAM, (1.0, 0.95, 0.55))
sph((0, 0.245, 2.075), 0.105, DARK, (0.92, 0.55, 0.95))
for k in range(6):
    tx = -0.075 + k * 0.03
    cone((tx, 0.30, 2.115), 0.016, 0.085 + 0.02 * (k % 2), TEETH, (180, 0, 0), 6)
for k in range(5):
    tx = -0.06 + k * 0.03
    cone((tx, 0.295, 2.005), 0.014, 0.065 + 0.015 * (k % 2), TEETH, (0, 0, 0), 6)
# cherry + stem + glaze drips
sph((0.0, 0.03, 2.46), 0.095, RED, (1, 1, 1), 14, 8)
seg((0.0, 0.03, 2.55), (0.05, 0.02, 2.63), 0.016, 0.013, CHOC, 6)
seg((0.05, 0.02, 2.63), (0.12, 0.01, 2.66), 0.013, 0.009, CHOC, 6)
seg((0.02, 0.20, 2.38), (0.02, 0.265, 2.20), 0.030, 0.016, SYRUP, 8)    # syrup down the forehead
sph((-0.13, 0.22, 2.31), 0.030, SYRUP, (1, 1, 1.8))
# broken waffle-cone horn (left side of the skull)
cone((0.21, 0.03, 2.36), 0.085, 0.36, WAFFLE, (0, 34, 0), 8)
cone((0.15, -0.06, 2.31), 0.05, 0.18, WAFFLE, (-24, 46, 0), 6)

# =====================================================================  SPRINKLES
zones = [(0.0, 0.30, 1.72, 0.26), (0.20, 0.26, 1.60, 0.20), (-0.20, 0.26, 1.62, 0.20),
         (0.50, 0.12, 1.90, 0.14), (-0.50, 0.12, 1.90, 0.14), (0.0, 0.20, 2.30, 0.16),
         (0.24, 0.16, 0.90, 0.12)]
for zx, zy, zz, zr in zones:
    for k in range(3):
        ang = rng.uniform(0, math.pi)
        cyl((zx + rng.uniform(-zr, zr), zy + rng.uniform(-0.03, 0.05), zz + rng.uniform(-zr, zr)),
            0.017, 0.075, SPR[rng.randrange(len(SPR))],
            (rng.uniform(0, 90), rng.uniform(0, 60), rng.uniform(0, 180)), 6)

# =====================================================================  JOIN + APPLY
bpy.ops.object.select_all(action='DESELECT')
for o in OBJS:
    o.select_set(True)
bpy.context.view_layer.objects.active = OBJS[0]
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = "ScoopsBody"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

xs = [v.co.x for v in body.data.vertices]; ys = [v.co.y for v in body.data.vertices]; zs = [v.co.z for v in body.data.vertices]
minz, maxz = min(zs), max(zs); H = maxz - minz; W = max(xs) - min(xs)
print("bbox", round(W, 3), round(max(ys) - min(ys), 3), round(H, 3), "tris", sum(len(p.vertices) - 2 for p in body.data.polygons))

# ---- armature (same 13 bone names the game animates)
arm_data = bpy.data.armatures.new("ScoopsRig")
arm = bpy.data.objects.new("ScoopsArmature", arm_data)
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None):
    b = eb.new(name)
    b.head = head
    b.tail = tail
    if parent is not None:
        b.parent = parent
        b.use_connect = False
    b.envelope_distance = 0.42
    b.envelope_weight = 1.0
    return b


root = bone("root", (0, 0, 0.02), (0, 0, 0.30))
hips = bone("hips", (0, 0, 1.02), (0, 0, 1.30), root)
spine = bone("spine", (0, 0, 1.30), (0, 0, 1.56), hips)
chest = bone("chest", (0, 0, 1.56), (0, 0, 1.90), spine)
head = bone("head", (0, 0, 1.90), (0, 0, 2.40), chest)
for s, nm in ((1.0, "L"), (-1.0, "R")):
    sh = bone("arm_%s_upper" % nm, (s * 0.50, 0, 1.79), (s * 0.66, 0.03, 1.30), chest)
    bone("arm_%s_lower" % nm, (s * 0.66, 0.03, 1.30), (s * 0.63, 0.12, 0.72), sh)
    th = bone("leg_%s_upper" % nm, (s * 0.24, 0, 1.04), (s * 0.28, 0.07, 0.60), hips)
    bone("leg_%s_lower" % nm, (s * 0.28, 0.07, 0.60), (s * 0.27, 0.05, 0.05), th)
bpy.ops.object.mode_set(mode='OBJECT')

# ---- skin: 2 nearest bone segments per vertex (deterministic)
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
for b in arm_data.bones:
    if body.vertex_groups.get(b.name) is None:
        body.vertex_groups.new(name=b.name)
body.parent = arm
mod = body.modifiers.new("Armature", 'ARMATURE')
mod.object = arm


def seg_dist(p, a0, b0):
    ab = b0 - a0
    t = max(0.0, min(1.0, (p - a0).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a0 + ab * t)).length


segs = [(b.name, b.head_local.copy(), b.tail_local.copy()) for b in arm_data.bones if b.name != "root"]
vg = {g.name: g for g in body.vertex_groups}
for v in body.data.vertices:
    ds = sorted((seg_dist(v.co, h, t), nm) for nm, h, t in segs)[:2]
    (d0, n0), (d1, n1) = ds
    w0 = 1.0 / (d0 + 0.06) ** 2
    w1 = 1.0 / (d1 + 0.06) ** 2
    tot = w0 + w1
    if w1 / tot > 0.2:
        vg[n0].add([v.index], w0 / tot, 'REPLACE')
        vg[n1].add([v.index], w1 / tot, 'REPLACE')
    else:
        vg[n0].add([v.index], 1.0, 'REPLACE')
unw = sum(1 for v in body.data.vertices if len(v.groups) == 0)
print("manual weights done, unweighted:", unw, "of", len(body.data.vertices), "groups:", len(body.vertex_groups))

os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=a.out, export_format='GLB', export_skins=True, export_animations=False, export_yup=True)
print("EXPORTED", a.out, os.path.getsize(a.out) // 1024, "KB  H=", round(H, 3), " W=", round(W, 3))
