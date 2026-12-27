
import bpy, math, sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="G:/mrscoops-v12/out/scoops_v22.glb")
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 48
sc.render.resolution_x = 760; sc.render.resolution_y = 760
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.06, 0.07, 0.09, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
def light(loc, e, col=(1,0.9,0.8)):
    d = bpy.data.lights.new("L", 'AREA'); d.energy = e; d.size = 3.0; d.color = col
    o = bpy.data.objects.new("L", d); o.location = loc; sc.collection.objects.link(o)
    o.rotation_euler = (Vector((0,0,1.3)) - Vector(loc)).to_track_quat('-Z','Y').to_euler()
light((2.6, -3.2, 3.4), 900, (1.0,0.86,0.7)); light((-3.0, -2.4, 2.6), 350, (0.55,0.75,1.0)); light((0, 3.2, 3.0), 250, (1,1,1))
cam_d = bpy.data.cameras.new("C"); cam_d.lens = 42
cam = bpy.data.objects.new("C", cam_d); sc.collection.objects.link(cam); sc.camera = cam
for i,(ang,out) in enumerate(((-28, "G:/mrscoops-v12/out/scoops_v22_front.png"), (55, "G:/mrscoops-v12/out/scoops_v22_side.png"))):
    a = math.radians(ang)
    cam.location = (math.sin(a)*4.6, math.cos(a)*4.6, 1.5)
    cam.rotation_euler = (Vector((0,0,1.32)) - Vector(cam.location)).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
print("rendered")
