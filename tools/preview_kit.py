"""Render a quick preview PNG for a GLB in project/assets/models.
Run: blender.exe -b --python preview_kit.py -- <name> [fpcam]
"""
import bpy, sys, os, math, mathutils

GLB = r"G:/mrscoops-enhanced/project/assets/models"
OUT = r"G:/mrscoops-enhanced/out/kit_previews"
os.makedirs(OUT, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
name = args[0] if args else "item_chillbite"
mode = args[1] if len(args) > 1 else ""

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=GLB + "/" + name + ".glb")
bpy.context.view_layer.update()

mn = mathutils.Vector((1e9, 1e9, 1e9))
mx = mathutils.Vector((-1e9, -1e9, -1e9))
for ob in sc.objects:
    if ob.type == "MESH":
        for c in ob.bound_box:
            w = ob.matrix_world @ mathutils.Vector(c)
            mn.x = min(mn.x, w.x); mn.y = min(mn.y, w.y); mn.z = min(mn.z, w.z)
            mx.x = max(mx.x, w.x); mx.y = max(mx.y, w.y); mx.z = max(mx.z, w.z)
ctr = (mn + mx) * 0.5
size = max((mx - mn).x, (mx - mn).y, (mx - mn).z, 0.05)
print("BBOX", mn, mx)

if mode == "fpcam":
    cam_loc = (0, 0, 0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.location = cam_loc
    cam.rotation_euler = (math.pi / 2, 0, 0)
    cam.data.sensor_fit = "VERTICAL"
    cam.data.sensor_height = 24
    cam.data.lens = 12.0 / math.tan(math.radians(39.0))
    sc.camera = cam
    sc.render.resolution_x = 1280
    sc.render.resolution_y = 720
else:
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    d = size * 2.6
    yaw = math.radians(35)
    cam.location = (ctr.x + math.sin(yaw) * d, ctr.y + math.cos(yaw) * d, ctr.z + size * 0.55)
    look = ctr - mathutils.Vector(cam.location)
    cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 45
    sc.camera = cam
    sc.render.resolution_x = 480
    sc.render.resolution_y = 480

bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
fl = bpy.context.object
m = bpy.data.materials.new("fl")
b = m.node_tree.nodes.get("Principled BSDF")
b.inputs["Base Color"].default_value = (0.22, 0.23, 0.25, 1)
b.inputs["Roughness"].default_value = 0.85
fl.data.materials.append(m)

if mode != "fpcam":
    bpy.ops.object.light_add(type="SUN", location=(1, -2, 3), rotation=(0.9, 0.1, 0.7))
    bpy.context.object.data.energy = 3.0
bpy.ops.object.light_add(type="POINT", location=(ctr.x - size, ctr.y - size, ctr.z + size * 1.2))
pt = bpy.context.object
pt.data.energy = 60 * size * size + 20
pt.data.shadow_soft_size = size * 0.5

sc.render.engine = "BLENDER_EEVEE"
world = bpy.data.worlds.new("w")
sc.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (0.06, 0.07, 0.09, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
sc.render.filepath = "%s/%s.png" % (OUT, name)
bpy.ops.render.render(write_still=True)
print("PREVIEW DONE", sc.render.filepath)
