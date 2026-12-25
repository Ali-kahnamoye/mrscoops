import bpy, math
from mathutils import Vector

GLB = r"G:/mrscoops/project/assets/models"
OUTP = r"G:/mrscoops/out/model_preview.png"

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

def imp(name, tx, scale=1.0, rotz=0.0):
    bpy.ops.import_scene.gltf(filepath=GLB + "/" + name + ".glb")
    objs = list(bpy.context.selected_objects)
    emp = bpy.data.objects.new("grp_" + name, None)
    sc.collection.objects.link(emp)
    for o in objs:
        if o.parent is None:
            o.parent = emp
    # world bbox
    mn = Vector((1e9, 1e9, 1e9)); mx = Vector((-1e9, -1e9, -1e9))
    bpy.context.view_layer.update()
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn.x, mn.y, mn.z = min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)
            mx.x, mx.y, mx.z = max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)
    cx = (mn.x + mx.x) * 0.5
    emp.scale = (scale, scale, scale)
    emp.rotation_euler = (0, 0, rotz)
    emp.location = (tx - cx * scale, 0, -mn.z * scale)
    bpy.context.view_layer.update()
    print("PLACED", name, "h=%.2f w=%.2f" % ((mx.z - mn.z) * scale, (mx.x - mn.x) * scale))

imp("scoops", -9.5, 0.8)
imp("volt", -5.5)
imp("cryo", -3.6)
imp("echo", -1.8)
imp("cocoa", 0.0)
imp("vending_machine", 3.0, 1.0, 0.0)
imp("crate", 5.4)
imp("barrel", 7.0)
imp("cone_sign", 8.8)
imp("lamp_fixture", 10.4)

bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
fl = bpy.context.object
m = bpy.data.materials.new("fl"); b = m.node_tree.nodes.get("Principled BSDF")
b.inputs["Base Color"].default_value = (0.25, 0.26, 0.28, 1); b.inputs["Roughness"].default_value = 0.8
fl.data.materials.append(m)

bpy.ops.object.light_add(type="SUN", location=(0, -6, 9), rotation=(0.7, 0.2, 0.4))
bpy.context.object.data.energy = 3.5
bpy.ops.object.light_add(type="AREA", location=(0, -8, 5), rotation=(1.0, 0, 0))
bpy.context.object.data.energy = 900
bpy.context.object.data.size = 12

bpy.ops.object.camera_add(location=(1.0, -20.0, 4.2))
cam = bpy.context.object
cam.data.lens = 30
# aim at (0.5, 0, 1.4)
import mathutils
d = mathutils.Vector((0.5, 0, 1.4)) - cam.location
cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
sc.camera = cam

sc.render.resolution_x = 1400
sc.render.resolution_y = 420
sc.render.engine = "BLENDER_EEVEE"
world = bpy.data.worlds.new("w"); sc.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.08, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
sc.render.filepath = OUTP
bpy.ops.render.render(write_still=True)
print("PREVIEW DONE")
