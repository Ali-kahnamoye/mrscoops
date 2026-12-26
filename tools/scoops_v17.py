"""scoops_v17.py — rebuild Mr. Scoops as a taller, leaner, skinned creature.

Imports the existing static scoops.glb (114 primitives), merges the meshes, slims the
proportions (x/y * 0.84 -> reads taller and stretched when normalised to ~2.95 m),
builds a fresh 11-bone armature (root, hips, spine, chest, head, arm L/R upper+lower,
leg L/R) and skins the mesh to it (automatic weights, envelope fallback), then exports.

Run:  blender.exe -b -P tools/scoops_v17.py -- --out G:/mrscoops-v12/out/scoops_v17.glb
"""
import bpy, bmesh, sys, math, os, argparse
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--src", default="G:/mrscoops-v12/project/assets/models/scoops.glb")
ap.add_argument("--out", default="G:/mrscoops-v12/out/scoops_v17.glb")
a = ap.parse_args(argv)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a.src)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
print("imported meshes", len(meshes))
# join
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = "ScoopsBody"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# ---- slimmer proportions (taller-looking once normalised to the new 2.95 m height)
for v in body.data.vertices:
    v.co.x *= 0.84
    v.co.y *= 0.84
body.data.update()

xs = [v.co.x for v in body.data.vertices]; ys = [v.co.y for v in body.data.vertices]; zs = [v.co.z for v in body.data.vertices]
minz, maxz = min(zs), max(zs)
H = maxz - minz
W = max(xs) - min(xs)
print("bbox", round(W, 3), round(max(ys) - min(ys), 3), round(H, 3), "minz", round(minz, 3))

# ---- fresh armature
arm_data = bpy.data.armatures.new("ScoopsRig")
arm = bpy.data.objects.new("ScoopsArmature", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones
hz = minz + H * 0.47
sx = W * 0.5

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

root = bone("root", (0, 0, minz + 0.02), (0, 0, minz + 0.30))
hips = bone("hips", (0, 0, hz), (0, 0, hz + 0.30), root)
spine = bone("spine", (0, 0, hz + 0.30), (0, 0, minz + H * 0.66), hips)
chest = bone("chest", (0, 0, minz + H * 0.66), (0, 0, minz + H * 0.80), spine)
head = bone("head", (0, 0, minz + H * 0.80), (0, 0, maxz), chest)
for s, nm in ((1.0, "L"), (-1.0, "R")):
    sh = bone("arm_%s_upper" % nm, (s * sx * 0.55, 0, minz + H * 0.74), (s * sx * 0.86, 0, minz + H * 0.62), chest)
    bone("arm_%s_lower" % nm, (s * sx * 0.86, 0, minz + H * 0.62), (s * sx * 0.96, 0.04, minz + H * 0.50), sh)
    th = bone("leg_%s_upper" % nm, (s * sx * 0.30, 0, hz), (s * sx * 0.32, 0, minz + H * 0.25), hips)
    bone("leg_%s_lower" % nm, (s * sx * 0.32, 0, minz + H * 0.25), (s * sx * 0.33, 0.06, minz + 0.03), th)
bpy.ops.object.mode_set(mode='OBJECT')

# ---- skin: deterministic procedural weights (2 nearest bones per vertex)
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

def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length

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
