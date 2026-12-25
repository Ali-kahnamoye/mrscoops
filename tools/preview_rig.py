"""Render N frames of one action of a rigged hero (side view), each frame rendered
individually and saved as PNG; then a montage is built by the caller (PIL)."""
import bpy, math, sys, os, mathutils

GLB = r"G:/mrscoops/project/assets/models"
OUTDIR = r"G:/mrscoops/out/rigframes"
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
name = args[0] if args else "volt"
action = args[1] if len(args) > 1 else "Walk"
n = int(args[2]) if len(args) > 2 else 5
ang = float(args[3]) if len(args) > 3 else 90.0   # camera yaw around the character
os.makedirs(OUTDIR, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=GLB + "/" + name + ".glb")
arm = [o for o in sc.objects if o.type == "ARMATURE"][0]
act = bpy.data.actions.get(action)
if arm.animation_data is None:
    arm.animation_data_create()
arm.animation_data.action = act
try:
    if arm.animation_data.action_slot is None and len(act.slots):
        arm.animation_data.action_slot = act.slots[0]
except Exception as e:
    print("slot", e)
f0, f1 = act.frame_range
if action not in ("Start", "Stop", "Turn", "Hit", "Interact"):
    f1 = f1 - 1  # skip duplicate loop frame
print("RANGE", act.name, f0, f1)

# numeric check: world position of both feet + hands across frames
def bone_w(bn):
    pb = arm.pose.bones.get(bn)
    if pb is None:
        return None
    return arm.matrix_world @ pb.tail

bpy.context.view_layer.update()
for k in range(n):
    fr = int(round(f0 + (f1 - f0) * k / max(1, n - 1)))
    sc.frame_set(fr)
    bpy.context.view_layer.update()
    fl = bone_w("Foot.L"); fr_ = bone_w("Foot.R"); hl = bone_w("Hand.L"); hr = bone_w("Hand.R")
    print("POSE %s f=%d  footL=(%.2f,%.2f,%.2f) footR=(%.2f,%.2f,%.2f) handL_y=%.2f handR_y=%.2f" % (
        action, fr, fl.x, fl.y, fl.z, fr_.x, fr_.y, fr_.z, hl.y, hr.y))

bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
fl = bpy.context.object
m = bpy.data.materials.new("fl")
b = m.node_tree.nodes.get("Principled BSDF")
b.inputs["Base Color"].default_value = (0.25, 0.26, 0.28, 1)
b.inputs["Roughness"].default_value = 0.8
fl.data.materials.append(m)

bpy.ops.object.light_add(type="SUN", location=(0, -6, 9), rotation=(0.7, 0.2, 0.4))
bpy.context.object.data.energy = 3.5
bpy.ops.object.light_add(type="AREA", location=(0, -8, 5), rotation=(1.0, 0, 0))
bpy.context.object.data.energy = 900
bpy.context.object.data.size = 12

# camera orbits: ang=90 -> camera on +X (side view), facing the character's left side
rad = math.radians(ang)
cam_pos = mathutils.Vector((math.sin(rad) * 4.4, -math.cos(rad) * 4.4 if ang < 45 or ang > 135 else 0.0, 1.15))
if ang == 90:
    cam_pos = mathutils.Vector((4.4, 0.0, 1.15))
bpy.ops.object.camera_add(location=cam_pos)
cam = bpy.context.object
cam.data.lens = 35
d = mathutils.Vector((0.0, 0.0, 1.0)) - cam.location
cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
sc.camera = cam
sc.render.resolution_x = 420
sc.render.resolution_y = 520
sc.render.engine = "BLENDER_EEVEE"
world = bpy.data.worlds.new("w")
sc.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.08, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.7

for k in range(n):
    fr = int(round(f0 + (f1 - f0) * k / max(1, n - 1)))
    sc.frame_set(fr)
    sc.render.filepath = "%s/%s_%s_%d.png" % (OUTDIR, name, action, k)
    bpy.ops.render.render(write_still=True)
print("FRAMES DONE")
