import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"G:/mrscoops/project/assets/models/volt.glb")
arm = [o for o in bpy.data.objects if o.type=="ARMATURE"][0]
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
pb = arm.pose.bones["Hips"]
for ax in range(3):
    pb.location = (0,0,0); pb.location[ax] = 0.2
    bpy.context.view_layer.update()
    w = arm.matrix_world @ pb.head
    print("HIPS loc axis", ax, "-> head world (%.2f %.2f %.2f)" % (w.x, w.y, w.z))
pb.location=(0,0,0)
# bone axes
for n in ("Hips","Thigh.L","Spine","UpperArm.L"):
    b = arm.data.bones[n]
    m = b.matrix_local.to_3x3()
    print(n, "X", ["%.2f"%v for v in m.col[0]], "Y", ["%.2f"%v for v in m.col[1]], "Z", ["%.2f"%v for v in m.col[2]])
