import bpy, math
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
arm = bpy.data.armatures.new("A"); ob = bpy.data.objects.new("Arm", arm); bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; bpy.ops.object.mode_set(mode='EDIT')
def bone(n,h,t,p=None):
    b = arm.edit_bones.new(n); b.head = h; b.tail = t
    if p: b.parent = arm.edit_bones[p]
    return b
bone("Hips",(0,0,0.95),(0,0,1.06))
bone("Thigh.L",(0.11,0,0.95),(0.12,0,0.52),"Hips")
bone("Shin.L",(0.12,0,0.52),(0.12,0,0.10),"Thigh.L")
bone("Foot.L",(0.12,0,0.10),(0.12,0.16,0.03),"Shin.L")
bone("Chest",(0,0,1.24),(0,0,1.48),"Hips")
bone("UpperArm.L",(0.24,0,1.44),(0.27,0,1.14),"Chest")
bone("Forearm.L",(0.27,0,1.14),(0.28,0.02,0.88),"UpperArm.L")
bone("Head",(0,0,1.60),(0,0,1.86),"Chest")
bpy.ops.object.mode_set(mode='POSE')
for pb in ob.pose.bones: pb.rotation_mode='XYZ'
def tst(name, axis, ang):
    pb = ob.pose.bones[name]; pb.rotation_euler = (0,0,0)
    setattr(pb.rotation_euler, axis, ang)
    bpy.context.view_layer.update()
    tail = ob.matrix_world @ pb.tail
    print("PROBE", name, axis, ang, "tail=(%.2f,%.2f,%.2f)" % tuple(tail))
    pb.rotation_euler=(0,0,0)
tst("Thigh.L","x",0.6); tst("Shin.L","x",0.6); tst("Foot.L","x",0.5)
tst("UpperArm.L","x",0.6); tst("Forearm.L","x",0.8); tst("Chest","x",0.3); tst("Head","x",0.3)
tst("Chest","z",0.3); tst("Hips","z",0.3); tst("Thigh.L","z",0.4); tst("UpperArm.L","y",0.6); tst("UpperArm.L","z",0.6)
