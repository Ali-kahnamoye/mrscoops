"""Rigging + animation helpers for Mr. Scoops characters (Blender 5.3 headless).

Conventions (Blender): Z up, character FRONT = +Y (-> Godot -Z after glTF).
Bone local axes (roll 0): X = pitch (downward limb: +X swings forward; spine/head: +X leans back),
Z ~ sideways lean, Y = twist along the bone.
"""
import bpy, math
from mathutils import Vector, Euler

TAU = math.tau


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough=0.6, metal=0.0, emit=None, es=1.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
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


def sphere(loc, r, m=None, scale=(1, 1, 1), seg=16, rings=10, rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    ob = bpy.context.object
    ob.scale = scale
    if rot:
        ob.rotation_euler = rot
    return _fin(ob, m, True)


def cyl(loc, r, depth, m=None, r2=None, verts=14, rot=None, scale=None):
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


def limb(a, b, r1, r2, m=None, verts=14):
    """Tapered cylinder from point a to point b (world)."""
    a = Vector(a); b = Vector(b)
    d = b - a
    L = d.length
    mid = (a + b) * 0.5
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=L, location=mid)
    ob = bpy.context.object
    q = d.normalized().to_track_quat("Z", "Y")
    ob.rotation_euler = q.to_euler()
    return _fin(ob, m, True)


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


def torus(loc, r_maj, r_min, m=None, rot=None, scale=None):
    bpy.ops.mesh.primitive_torus_add(location=loc, major_radius=r_maj, minor_radius=r_min,
                                     major_segments=18, minor_segments=8)
    ob = bpy.context.object
    if rot:
        ob.rotation_euler = rot
    if scale:
        ob.scale = scale
    return _fin(ob, m, True)


# ------------------------------------------------------------------ Builder
class Builder:
    def __init__(self):
        self.parts = []

    def rigid(self, ob, bone):
        self.parts.append((ob, bone, None))
        return ob

    def soft(self, ob, bones=None):
        self.parts.append((ob, None, bones))
        return ob


def collect_all():
    """Everything currently a MESH object that is not yet claimed."""
    return []


def seg_dist(p, a, b):
    ab = b - a
    L2 = ab.length_squared
    if L2 < 1e-9:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / L2))
    return (a + ab * t - p).length


def build_armature(name, bones_def, root_name=None):
    """bones_def: list of (name, head, tail, parent, radius). Returns armature object."""
    arm = bpy.data.armatures.new(name + "_data")
    ob = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for (bn, head, tail, parent, rad) in bones_def:
        eb = arm.edit_bones.new(bn)
        eb.head = head
        eb.tail = tail
        eb.roll = 0.0
        if parent:
            eb.parent = arm.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ob.pose.bones:
        pb.rotation_mode = "XYZ"
    return ob


def skin(builder, arm_ob, bones_def, name="Body", extra_rigid=None):
    """Assign vertex groups then join all parts into one mesh parented to the armature."""
    bgeo = [(bn, Vector(head), Vector(tail), rad) for (bn, head, tail, parent, rad) in bones_def
            if not bn.startswith("Root")]
    for (ob, bone, cand) in builder.parts:
        bpy.context.view_layer.update()
        mw = ob.matrix_world.copy()
        if bone is not None:
            vg = ob.vertex_groups.new(name=bone)
            vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        else:
            use = bgeo
            if cand:
                cs = set(cand)
                use = [b for b in bgeo if b[0] in cs]
            vgs = {b[0]: ob.vertex_groups.new(name=b[0]) for b in use}
            for v in ob.data.vertices:
                p = mw @ v.co
                ws = []
                for (bn, h, t, rad) in use:
                    d = seg_dist(p, h, t)
                    e = math.exp(-(d / rad) ** 2 * 1.55)
                    ws.append((e, bn))
                ws.sort(reverse=True)
                ws = ws[:3]
                tot = sum(w for w, _ in ws) or 1e-9
                for w, bn in ws:
                    if w / tot > 0.02:
                        vgs[bn].add([v.index], w / tot, "REPLACE")
    # apply modifiers (bevels) before join
    for (ob, bone, cand) in builder.parts:
        if len(ob.modifiers):
            bpy.context.view_layer.objects.active = ob
            for o in bpy.context.selected_objects:
                o.select_set(False)
            ob.select_set(True)
            for md in list(ob.modifiers):
                bpy.ops.object.modifier_apply(modifier=md.name)
    # join
    for o in bpy.context.selected_objects:
        o.select_set(False)
    base = builder.parts[0][0]
    for (ob, bone, cand) in builder.parts:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = name
    body.data.name = name
    body.parent = arm_ob
    md = body.modifiers.new("Armature", "ARMATURE")
    md.object = arm_ob
    return body


# ------------------------------------------------------------------ Animation
def _reset_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)


def make_action(arm, name, frames, fn, loop=True, fps=24):
    """fn(pose, phase) sets rotations: pose(bone, rx=..., ry=..., rz=...), plus pose.root(x,y,z) for hips offset.
    frames = number of frames in one cycle; loop adds the duplicate end frame."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    n = frames + (1 if loop else 0)
    for i in range(n):
        f = i + 1
        ph = i / frames if loop else (i / max(1, frames - 1))
        _reset_pose(arm)

        def pose(bone, rx=0.0, ry=0.0, rz=0.0):
            pb = arm.pose.bones.get(bone)
            if pb is not None:
                pb.rotation_euler = (rx, ry, rz)
                return pb
            return None

        def hips(x=0.0, y=0.0, z=0.0):
            # Hips bone local axes: X=world X, Y=up, Z=back (-world Y)
            pb = arm.pose.bones.get("Hips")
            if pb is not None:
                pb.location = (x, y, z)

        fn(pose, hips, ph, f)
        for pb in arm.pose.bones:
            pb.keyframe_insert("rotation_euler", frame=f)
        hb = arm.pose.bones.get("Hips")
        if hb is not None:
            hb.keyframe_insert("location", frame=f)
    try:
        act.frame_range = (1, n)
    except Exception:
        pass
    try:
        act.use_frame_range = True
        act.frame_start = 1
        act.frame_end = n
    except Exception:
        pass
    arm.animation_data.action = None
    return act


def export_glb(name, out_dir, arm_obj=None):
    """Export everything in the scene as a GLB with all actions."""
    for ob in bpy.data.objects:
        if ob.type == "MESH" and len(ob.modifiers):
            bpy.context.view_layer.objects.active = ob
            for o in bpy.context.selected_objects:
                o.select_set(False)
            ob.select_set(True)
            for md in list(ob.modifiers):
                if md.type != "ARMATURE":
                    bpy.ops.object.modifier_apply(modifier=md.name)
    tris = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            ob.data.calc_loop_triangles()
            tris += len(ob.data.loop_triangles)
    kw = dict(filepath=out_dir + "/" + name + ".glb", export_format="GLB",
              export_animations=True, export_animation_mode="ACTIONS",
              export_skins=True, export_morph=True,
              export_optimize_animation_size=False,
              export_anim_single_armature=True,
              export_force_sampling=True,
              export_bake_animation=False,
              export_yup=True, export_apply=False)
    if arm_obj is not None:
        arm_obj.animation_data_create()
        arm_obj.animation_data.action = None
    try:
        bpy.ops.export_scene.gltf(**kw)
    except TypeError as e:
        print("[export] retry without some kwargs:", e)
        kw.pop("export_bake_animation", None)
        kw.pop("export_force_sampling", None)
        bpy.ops.export_scene.gltf(**kw)
    print("[MODEL] %s tris=%d objs=%d actions=%d" % (name, tris,
          len([o for o in bpy.data.objects if o.type == "MESH"]), len(bpy.data.actions)))


# ------------------------------------------------------------------ pose library
# Common humanoid cycle formulas (radians). Limb bones point DOWN (X+ = forward).
def anim_idle(pose, hips, ph, f):
    t = ph * TAU
    br = math.sin(t)
    pose("Spine", rx=-0.015 + 0.02 * br, rz=0.012 * math.sin(t * 0.5))
    pose("Chest", rx=0.02 * br, ry=0.03 * math.sin(t * 0.5))
    pose("Neck", rx=0.02)
    pose("Head", rx=-0.03 - 0.02 * br, rz=0.05 * math.sin(t * 0.5 + 0.6), ry=0.03 * math.sin(t * 0.33))
    pose("Hips", ry=0.02 * math.sin(t * 0.5))
    for s, sx in (("L", 1), ("R", -1)):
        pose("UpperArm." + s, rx=0.06 + 0.02 * br, rz=-0.10 * sx)
        pose("Forearm." + s, rx=0.22 + 0.02 * br)
        pose("Hand." + s, rx=0.05)
        pose("Thigh." + s, rx=-0.02, rz=-0.035 * sx)
        pose("Shin." + s, rx=0.04)
        pose("Foot." + s, rx=0.0)
    hips(y=0.006 * br)


def _walk_pose(pose, hips, ph, amp=1.0, run=False):
    t = ph * TAU
    s = math.sin(t)
    c = math.cos(t)
    k = 1.0 if not run else 1.5
    lean = 0.11 if not run else 0.36
    pose("Hips", ry=-0.14 * k * s * 0.5 if not run else -0.16 * s, rz=0.04 * s)
    pose("Spine", rx=-lean * 0.45, ry=0.14 * k * 0.5 * s if not run else 0.16 * s)
    pose("Chest", rx=-lean * 0.55, ry=0.12 * s, rz=-0.03 * s)
    pose("Neck", rx=lean * 0.45)
    pose("Head", rx=lean * 0.35 - (0.12 if run else 0.02), rz=0.03 * s)
    for s_, sx in (("L", 1), ("R", -1)):
        p = t if sx > 0 else t + math.pi
        sp = math.sin(p)
        cp = math.cos(p)
        # leg
        th = (0.80 if not run else 1.12) * sp - (0.06 if not run else 0.10)
        pose("Thigh." + s_, rx=th, rz=-0.02 * sx)
        # knee flexes while leg swings forward (mid swing) and just after toe-off
        flex = max(0.0, math.sin(p + 0.9))
        kn = (0.15 + 1.30 * flex) if not run else (0.30 + 1.75 * flex)
        pose("Shin." + s_, rx=-kn)
        # foot: toe-off (point down) at back swing, heel strike (toe up) at front contact
        ft = (0.22 * sp - 0.10) if not run else (0.30 * sp - 0.12)
        pose("Foot." + s_, rx=ft)
        # arm opposite to leg
        arm_sw = -sp
        ax = (0.75 if not run else 1.25) * arm_sw
        pose("UpperArm." + s_, rx=ax + (0.05 if not run else 0.18), rz=-0.08 * sx)
        bend = (0.30 + 0.35 * max(0.0, arm_sw)) if not run else (1.25 + 0.35 * max(0.0, arm_sw))
        pose("Forearm." + s_, rx=bend)
        pose("Hand." + s_, rx=0.05)
    bob = (0.035 if not run else 0.07) * abs(math.cos(t))
    hips(y=bob - (0.0 if not run else 0.04))


def anim_walk(pose, hips, ph, f):
    _walk_pose(pose, hips, ph, run=False)


def anim_run(pose, hips, ph, f):
    _walk_pose(pose, hips, ph, run=True)


def anim_start(pose, hips, ph, f):
    # idle -> first step lean
    e = ph * ph * (3 - 2 * ph)
    pose("Spine", rx=-0.10 * e)
    pose("Chest", rx=-0.14 * e)
    pose("Head", rx=-0.06 * e)
    pose("Thigh.L", rx=0.45 * e, rz=-0.02)
    pose("Shin.L", rx=-0.55 * e)
    pose("Thigh.R", rx=-0.18 * e, rz=0.02)
    pose("Shin.R", rx=-0.10 * e)
    pose("UpperArm.R", rx=0.45 * e, rz=0.08)
    pose("Forearm.R", rx=0.5 * e)
    pose("UpperArm.L", rx=-0.25 * e, rz=-0.08)
    pose("Forearm.L", rx=0.35)
    hips(y=-0.02 * e)


def anim_stop(pose, hips, ph, f):
    e = 1.0 - ph * ph * (3 - 2 * ph)
    pose("Spine", rx=-0.08 * e)
    pose("Chest", rx=-0.12 * e, ry=0.12 * e)
    pose("Head", rx=-0.02)
    pose("Thigh.L", rx=0.30 * e, rz=-0.02)
    pose("Shin.L", rx=-0.35 * e)
    pose("Thigh.R", rx=-0.20 * e, rz=0.03)
    pose("Shin.R", rx=-0.20 * e)
    pose("UpperArm.L", rx=0.22 * e, rz=-0.12)
    pose("Forearm.L", rx=0.4)
    pose("UpperArm.R", rx=-0.12 * e, rz=0.12)
    pose("Forearm.R", rx=0.3)
    hips(y=-0.025 * e)


def anim_turn(pose, hips, ph, f):
    e = math.sin(ph * math.pi)
    sgn = 1.0
    pose("Hips", ry=0.30 * e)
    pose("Spine", ry=-0.18 * e, rz=0.05 * e)
    pose("Chest", ry=-0.22 * e, rz=0.04 * e)
    pose("Head", ry=-0.30 * e)
    pose("Thigh.L", rx=0.12 * e, rz=-0.05)
    pose("Shin.L", rx=-0.20 * e)
    pose("Thigh.R", rx=-0.10 * e, rz=0.04)
    pose("Shin.R", rx=-0.15 * e)
    pose("UpperArm.L", rx=0.20 * e, rz=-0.16)
    pose("UpperArm.R", rx=-0.15 * e, rz=0.14)
    pose("Forearm.L", rx=0.45)
    pose("Forearm.R", rx=0.35)
    hips(y=-0.01 * e)


def anim_interact(pose, hips, ph, f):
    # reach forward with the right hand, press, return
    if ph < 0.35:
        e = ph / 0.35
    elif ph < 0.65:
        e = 1.0
    else:
        e = 1.0 - (ph - 0.65) / 0.35
    e = e * e * (3 - 2 * e)
    pose("Spine", rx=-0.10 * e)
    pose("Chest", rx=-0.16 * e, ry=-0.14 * e)
    pose("Head", rx=-0.10 * e, ry=0.12 * e)
    pose("UpperArm.R", rx=1.15 * e, rz=0.12 * e)
    pose("Forearm.R", rx=0.35 + 0.2 * e)
    pose("Hand.R", rx=-0.2 * e)
    pose("UpperArm.L", rx=0.10 * e, rz=-0.10)
    pose("Forearm.L", rx=0.35)
    pose("Thigh.L", rx=-0.06 * e, rz=-0.03)
    pose("Thigh.R", rx=0.08 * e, rz=0.03)
    pose("Shin.R", rx=-0.10 * e)
    hips(y=-0.01 * e)


def anim_hit(pose, hips, ph, f):
    e = math.sin(ph * math.pi) ** 0.7
    pose("Spine", rx=0.20 * e, rz=0.10 * e)
    pose("Chest", rx=0.22 * e, ry=0.20 * e, rz=0.08 * e)
    pose("Head", rx=0.15 * e, rz=-0.12 * e)
    pose("UpperArm.L", rx=-0.35 * e, rz=-0.35 * e)
    pose("Forearm.L", rx=0.7 * e)
    pose("UpperArm.R", rx=-0.20 * e, rz=0.30 * e)
    pose("Forearm.R", rx=0.6 * e)
    pose("Thigh.L", rx=-0.18 * e, rz=-0.06)
    pose("Shin.L", rx=-0.25 * e)
    pose("Thigh.R", rx=0.22 * e, rz=0.06)
    pose("Shin.R", rx=-0.35 * e)
    hips(y=-0.04 * e, z=0.03 * e)


STANDARD_ACTIONS = [
    ("Idle", 60, anim_idle, True, 0),
    ("Walk", 18, anim_walk, True, 0),
    ("Run", 14, anim_run, True, 0),
    ("Start", 10, anim_start, False, 0),
    ("Stop", 12, anim_stop, False, 0),
    ("Turn", 16, anim_turn, False, 0),
    ("Interact", 24, anim_interact, False, 0),
    ("Hit", 14, anim_hit, False, 0),
]


def human_bones(hip_h=0.96, knee_h=0.52, ankle_h=0.09, shoulder_z=1.46, elbow_z=1.14, wrist_z=0.86,
                neck_z=1.56, head_top=1.86, hip_x=0.10, sh_x=0.205, el_x=0.255, wr_x=0.27):
    def V(x, y, z):
        return (x, y, z)
    B = [
        ("Root", V(0, 0, 0), V(0, 0, 0.12), None, 0.05),
        ("Hips", V(0, 0, hip_h), V(0, 0, hip_h + 0.12), "Root", 0.20),
        ("Spine", V(0, 0, hip_h + 0.12), V(0, 0, 1.26), "Hips", 0.19),
        ("Chest", V(0, 0, 1.26), V(0, 0, neck_z), "Spine", 0.23),
        ("Neck", V(0, 0, neck_z), V(0, 0, neck_z + 0.08), "Chest", 0.07),
        ("Head", V(0, 0, neck_z + 0.08), V(0, 0, head_top), "Neck", 0.17),
    ]
    for s, sx in (("L", 1), ("R", -1)):
        B += [
            ("Thigh." + s, V(sx * hip_x, 0, hip_h), V(sx * (hip_x + 0.01), 0, knee_h), "Hips", 0.115),
            ("Shin." + s, V(sx * (hip_x + 0.01), 0, knee_h), V(sx * (hip_x + 0.01), 0, ankle_h), "Thigh." + s, 0.085),
            ("Foot." + s, V(sx * (hip_x + 0.01), 0, ankle_h), V(sx * (hip_x + 0.01), 0.14, 0.03), "Shin." + s, 0.075),
            ("UpperArm." + s, V(sx * sh_x, 0, shoulder_z), V(sx * el_x, 0, elbow_z), "Chest", 0.085),
            ("Forearm." + s, V(sx * el_x, 0, elbow_z), V(sx * wr_x, 0.01, wrist_z), "UpperArm." + s, 0.07),
            ("Hand." + s, V(sx * wr_x, 0.01, wrist_z), V(sx * wr_x, 0.015, wrist_z - 0.11), "Forearm." + s, 0.065),
        ]
    return B
