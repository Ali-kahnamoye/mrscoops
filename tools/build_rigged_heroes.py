"""Build RIGGED + ANIMATED hero characters (GLB with 8 actions) for Mr. Scoops.
Run: blender.exe -b --python build_rigged_heroes.py
"""
import bpy, math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig_lib as R
from rig_lib import sphere, cyl, limb, box, torus, mat, Builder, build_armature, skin, make_action, export_glb

OUT = r"G:/mrscoops/project/assets/models"
V = lambda x, y, z: (x, y, z)


def face(b, skin_m, eye_m, hair_m, z=1.73, y=0.012, face=True):
    """Head + neck + facial features (soft-skinned around the head bone)."""
    head_bones = ["Head", "Neck", "Chest"]
    # skull + jaw
    b.soft(sphere(V(0, y, z), 0.108, skin_m, (0.92, 1.0, 1.1)), head_bones)
    b.soft(sphere(V(0, y + 0.03, z - 0.06), 0.082, skin_m, (0.86, 0.9, 0.82)), head_bones)
    # neck
    b.soft(cyl(V(0, 0, z - 0.16), 0.052, 0.12, skin_m, r2=0.058), ["Neck", "Head", "Chest"])
    if not face:
        return
    # ears
    for sx in (-1, 1):
        b.soft(sphere(V(sx * 0.098, y - 0.01, z - 0.005), 0.032, skin_m, (0.45, 0.8, 1.0)), head_bones)
    # nose
    b.soft(sphere(V(0, y + 0.108, z - 0.015), 0.024, skin_m, (0.8, 1.25, 1.1)), head_bones)
    # eyes: white + dark iris, set in sockets
    for sx in (-1, 1):
        b.soft(sphere(V(sx * 0.042, y + 0.088, z + 0.022), 0.026, eye_m, (1.0, 0.85, 0.9)), head_bones)
        b.soft(sphere(V(sx * 0.042, y + 0.108, z + 0.022), 0.0125, mat("iris_dark", (0.07, 0.055, 0.045), 0.3), (1, 0.5, 1)), head_bones)
        # eyebrows
        br = box(V(sx * 0.043, y + 0.096, z + 0.056), (0.052, 0.016, 0.011), hair_m)
        br.rotation_euler = (0, sx * 0.18, 0)
        b.soft(br, head_bones)
        # cheekbones
        b.soft(sphere(V(sx * 0.06, y + 0.062, z - 0.028), 0.038, skin_m, (1.0, 0.8, 0.8)), head_bones)
    # mouth (slightly downturned, tense)
    mth = box(V(0, y + 0.092, z - 0.068), (0.05, 0.016, 0.01), mat("lip", (0.45, 0.2, 0.19), 0.55))
    b.soft(mth, head_bones)
    # stubble/shadow under jaw
    b.soft(sphere(V(0, y + 0.02, z - 0.098), 0.06, mat("stubble", (0.32, 0.24, 0.19), 0.8), (1.0, 0.85, 0.5)), head_bones)
    # hair cap
    b.soft(sphere(V(0, y - 0.022, z + 0.036), 0.112, hair_m, (0.97, 1.0, 0.86)), head_bones)
    b.soft(sphere(V(0, y - 0.06, z - 0.02), 0.098, hair_m, (0.95, 0.7, 0.9)), head_bones)


def hand(b, sx, wrist, glove_m, skin_m, forearm_dir_y=0.01):
    wx, wy, wz = wrist  # wrist centre (end of forearm)
    # palm
    b.soft(box(V(wx, wy + 0.01, wz - 0.052), (0.062, 0.092, 0.105), glove_m, bevel=0.018), ["Hand.L" if sx > 0 else "Hand.R", "Forearm.L" if sx > 0 else "Forearm.R"])
    bn = "Hand.L" if sx > 0 else "Hand.R"
    # fingers (4) + thumb
    for i in range(4):
        off = -0.033 + i * 0.022
        f = cyl(V(wx + off * 0.1, wy + 0.012 + (i - 1.5) * 0.004, wz - 0.125), 0.0125, 0.075, glove_m, r2=0.010, verts=8)
        f.rotation_euler = (0.18, 0, 0)
        b.rigid(f, bn)
    th = cyl(V(wx - sx * 0.03, wy + 0.04, wz - 0.06), 0.014, 0.06, glove_m, r2=0.011, verts=8)
    th.rotation_euler = (0.7, sx * 0.6, 0)
    b.rigid(th, bn)


def boot(b, sx, boot_m, sole_m, ankle_z=0.10):
    x = sx * 0.108
    b.soft(sphere(V(x, 0.03, 0.075), 0.085, boot_m, (0.95, 1.35, 0.9)), ["Foot.L" if sx > 0 else "Foot.R", "Shin.L" if sx > 0 else "Shin.R"])
    b.soft(sphere(V(x, 0.115, 0.055), 0.062, boot_m, (1.0, 1.25, 0.78)), ["Foot.L" if sx > 0 else "Foot.R"])
    b.soft(box(V(x, 0.045, 0.022), (0.125, 0.29, 0.045), sole_m, bevel=0.012), ["Foot.L" if sx > 0 else "Foot.R"])
    # boot cuff
    b.soft(cyl(V(x, 0.0, ankle_z + 0.045), 0.062, 0.09, boot_m, r2=0.068), ["Shin.L" if sx > 0 else "Shin.R", "Foot.L" if sx > 0 else "Foot.R"])
    # laces
    for i in range(3):
        b.rigid(box(V(x, 0.075 + i * 0.022, 0.105 - i * 0.014), (0.055, 0.013, 0.012), mat("lace", (0.08, 0.07, 0.06), 0.7)),
                "Foot.L" if sx > 0 else "Foot.R")


def legs(b, pants_m, boot_m, sole_m, r_thigh=0.088):
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        cands = ["Thigh." + s, "Shin." + s, "Foot." + s, "Hips"]
        b.soft(limb(V(sx * 0.10, 0, 0.97), V(sx * 0.108, 0, 0.54), r_thigh, r_thigh * 0.8, pants_m), cands)
        b.soft(limb(V(sx * 0.108, 0, 0.54), V(sx * 0.108, 0, 0.13), r_thigh * 0.78, 0.056, pants_m), cands)
        b.soft(sphere(V(sx * 0.108, 0.01, 0.54), r_thigh * 0.86, pants_m, (1.0, 1.05, 0.95)), ["Shin." + s, "Thigh." + s])
        # cargo pocket
        b.soft(box(V(sx * 0.155, 0.02, 0.70), (0.045, 0.11, 0.14), pants_m, bevel=0.012), ["Thigh." + s])
        boot(b, sx, boot_m, sole_m)


def hips_torso(b, hips_m, top_m, chest_m, belly_r=0.175, shoulder_scale=1.0):
    b.soft(sphere(V(0, 0, 0.98), belly_r, hips_m, (1.06, 0.80, 0.78)), ["Hips", "Spine", "Thigh.L", "Thigh.R"])
    b.soft(sphere(V(0, 0.005, 1.13), belly_r * 1.06, top_m, (1.04, 0.80, 0.95)), ["Spine", "Hips", "Chest"])
    b.soft(sphere(V(0, 0.01, 1.32), belly_r * 1.18 * shoulder_scale, chest_m, (1.10, 0.74, 1.0)), ["Chest", "Spine"])
    b.soft(sphere(V(0, 0.0, 1.44), belly_r * 1.12 * shoulder_scale, chest_m, (1.28, 0.70, 0.52)), ["Chest", "UpperArm.L", "UpperArm.R"])


def arms(b, sleeve_m, glove_m, skin_m, cuff_m=None, roll_forearm=False):
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        cands = ["UpperArm." + s, "Forearm." + s, "Hand." + s, "Chest"]
        # shoulder cap
        b.soft(sphere(V(sx * 0.205, 0.0, 1.44), 0.078, sleeve_m), ["UpperArm." + s, "Chest"])
        b.soft(limb(V(sx * 0.205, 0, 1.44), V(sx * 0.255, 0, 1.15), 0.066, 0.056, sleeve_m), cands)
        b.soft(sphere(V(sx * 0.255, 0.0, 1.15), 0.06, sleeve_m), ["Forearm." + s, "UpperArm." + s])
        if roll_forearm:
            b.soft(limb(V(sx * 0.255, 0, 1.15), V(sx * 0.268, 0.01, 1.03), 0.054, 0.05, cuff_m or sleeve_m), cands)
            b.soft(limb(V(sx * 0.268, 0.01, 1.03), V(sx * 0.272, 0.01, 0.88), 0.048, 0.042, skin_m), cands)
        else:
            b.soft(limb(V(sx * 0.255, 0, 1.15), V(sx * 0.27, 0.01, 0.90), 0.056, 0.046, sleeve_m), cands)
            if cuff_m:
                b.soft(cyl(V(sx * 0.271, 0.01, 0.915), 0.052, 0.05, cuff_m), ["Forearm." + s, "Hand." + s])
        hand(b, sx, (sx * 0.272, 0.01, 0.885), glove_m, skin_m)


def finish_parts(arm, body_builder, bones):
    skin(body_builder, arm, bones)
    return body_builder


def add_belt(b, belt_m, buckle_m, z=0.965, r=0.185, scale_y=0.78):
    t = torus(V(0, 0, z), r, 0.026, belt_m, scale=(1.0, scale_y, 1.4))
    b.soft(t, ["Hips", "Spine"])
    b.soft(box(V(0, 0.145, z), (0.07, 0.03, 0.055), buckle_m, bevel=0.008), ["Hips"])
    for sx in (-1, 1):
        b.soft(box(V(sx * 0.135, 0.06, z - 0.012), (0.055, 0.07, 0.095), belt_m, bevel=0.012), ["Hips", "Thigh.L" if sx > 0 else "Thigh.R"])


def make_hero(name, build_fn):
    R.reset()
    bones = R.human_bones()
    arm = build_armature(name + "_rig", bones)
    b = Builder()
    build_fn(b, bones)
    skin(b, arm, bones, name="Body")
    for (an, frames, fn, loop, _off) in R.STANDARD_ACTIONS:
        make_action(arm, an, frames, fn, loop=loop)
    export_glb(name, OUT, arm)


# ------------------------------------------------------------------ VOLT-TECH
def build_volt(b, bones):
    suit = mat("v_suit", (0.145, 0.155, 0.185), 0.72)
    suit_d = mat("v_suit_d", (0.095, 0.10, 0.12), 0.7)
    orange = mat("v_orange", (1.0, 0.42, 0.08), 0.45, emit=(1.0, 0.42, 0.08), es=0.22)
    helm = mat("v_helm", (0.085, 0.09, 0.11), 0.38)
    visor = mat("v_visor", (0.30, 0.75, 1.0), 0.15, emit=(0.35, 0.8, 1.0), es=1.6)
    metal = mat("v_metal", (0.36, 0.37, 0.4), 0.35, metal=0.8)
    boots = mat("v_boots", (0.075, 0.075, 0.085), 0.55)
    sole = mat("v_sole", (0.03, 0.03, 0.035), 0.85)
    glove = mat("v_glove", (0.095, 0.095, 0.105), 0.6)
    skin = mat("skin1", (0.93, 0.79, 0.66), 0.55)
    hair = mat("v_hair", (0.1, 0.09, 0.08), 0.75)

    legs(b, suit, boots, sole, r_thigh=0.09)
    hips_torso(b, suit_d, suit, suit, belly_r=0.175)
    arms(b, suit, glove, skin, cuff_m=orange)
    add_belt(b, suit_d, metal, z=0.965, r=0.188)

    # chest rig panel (emissive orange) + harness straps
    b.rigid(box(V(0, 0.152, 1.34), (0.20, 0.035, 0.16), suit_d, bevel=0.02), "Chest")
    b.rigid(box(V(0.035, 0.175, 1.355), (0.085, 0.02, 0.05), orange, bevel=0.008), "Chest")
    b.rigid(box(V(-0.045, 0.175, 1.32), (0.035, 0.02, 0.02), metal), "Chest")
    for sx in (-1, 1):
        st = box(V(sx * 0.10, 0.095, 1.37), (0.045, 0.03, 0.28), suit_d, bevel=0.01)
        st.rotation_euler = (0.12, sx * 0.22, 0)
        b.rigid(st, "Chest")
    # waist orange stripe
    b.soft(torus(V(0, 0, 1.09), 0.185, 0.018, orange, scale=(1.0, 0.80, 1.0)), ["Spine", "Chest", "Hips"])

    # knee pads
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        b.soft(sphere(V(sx * 0.108, 0.062, 0.54), 0.068, suit_d, (1.0, 0.75, 1.15)), ["Shin." + s, "Thigh." + s])
        b.rigid(box(V(sx * 0.108, 0.118, 0.54), (0.085, 0.025, 0.085), metal, bevel=0.015), "Shin." + s)
    # shoulder pads
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        b.rigid(sphere(V(sx * 0.225, 0.0, 1.47), 0.088, suit_d, (1.15, 0.9, 0.55)), "UpperArm." + s)
        b.rigid(box(V(sx * 0.235, 0.0, 1.50), (0.06, 0.09, 0.02), orange), "UpperArm." + s)

    # helmet + visor + headset
    face(b, skin, mat("eyew", (0.9, 0.9, 0.88), 0.3), hair, z=1.74, face=False)
    b.rigid(sphere(V(0, 0.0, 1.76), 0.132, helm, (1.0, 1.06, 1.06)), "Head")
    b.rigid(sphere(V(0, 0.028, 1.725), 0.128, helm, (1.0, 1.02, 0.72)), "Head")
    vis = box(V(0, 0.135, 1.755), (0.20, 0.045, 0.072), visor, bevel=0.018)
    b.rigid(vis, "Head")
    # visor frame
    b.rigid(box(V(0, 0.126, 1.80), (0.225, 0.05, 0.018), metal, bevel=0.006), "Head")
    b.rigid(box(V(0, 0.126, 1.71), (0.225, 0.05, 0.018), metal, bevel=0.006), "Head")
    for sx in (-1, 1):
        b.rigid(cyl(V(sx * 0.128, 0.0, 1.75), 0.042, 0.05, metal, rot=(0, math.pi / 2, 0)), "Head")
        b.rigid(cyl(V(sx * 0.150, 0.03, 1.73), 0.016, 0.05, orange, rot=(0, math.pi / 2, 0)), "Head")
    # breather
    b.rigid(cyl(V(0, 0.125, 1.70), 0.05, 0.06, suit_d, rot=(math.pi / 2, 0, 0)), "Head")
    b.rigid(cyl(V(0, 0.16, 1.70), 0.036, 0.03, metal, rot=(math.pi / 2, 0, 0)), "Head")
    b.rigid(cyl(V(0.10, 0.0, 1.90), 0.008, 0.22, metal), "Head")

    # backpack with tool arms
    b.rigid(box(V(0, -0.155, 1.33), (0.28, 0.13, 0.34), suit_d, bevel=0.03), "Chest")
    b.rigid(box(V(0, -0.225, 1.36), (0.10, 0.02, 0.10), orange, bevel=0.01), "Chest")
    for sx in (-1, 1):
        b.rigid(cyl(V(sx * 0.09, -0.225, 1.22), 0.03, 0.22, metal), "Chest")
        b.rigid(cyl(V(sx * 0.09, -0.225, 1.10), 0.022, 0.04, orange), "Chest")
    # belt tool: wrench + pouch
    b.rigid(cyl(V(0.16, 0.10, 0.90), 0.014, 0.22, metal), "Hips")
    b.rigid(box(V(0.165, 0.10, 1.0), (0.05, 0.03, 0.05), metal), "Hips")


# ------------------------------------------------------------------ CRYO-SEER
def build_cryo(b, bones):
    coat = mat("c_coat", (0.255, 0.36, 0.47), 0.78)
    coat_d = mat("c_coat_d", (0.19, 0.27, 0.36), 0.78)
    fur = mat("c_fur", (0.88, 0.85, 0.76), 0.95)
    scarf = mat("c_scarf", (0.14, 0.15, 0.18), 0.85)
    hair = mat("c_hair", (0.11, 0.085, 0.07), 0.7)
    skin = mat("skin2", (0.94, 0.80, 0.67), 0.55)
    boots = mat("c_boots", (0.22, 0.16, 0.11), 0.55)
    sole = mat("c_sole", (0.06, 0.05, 0.04), 0.85)
    pants = mat("c_pants", (0.155, 0.175, 0.215), 0.75)
    glove = mat("c_glove", (0.14, 0.14, 0.16), 0.6)
    brass = mat("c_brass", (0.75, 0.58, 0.26), 0.35, metal=0.85)
    vial = mat("c_vial", (0.45, 0.8, 1.0), 0.2, emit=(0.45, 0.8, 1.0), es=0.9)

    # legs visible below the coat hem
    legs(b, pants, boots, sole, r_thigh=0.085)
    hips_torso(b, coat_d, coat, coat, belly_r=0.178)
    arms(b, coat, glove, skin, cuff_m=coat_d)
    add_belt(b, mat("c_belt", (0.16, 0.12, 0.09), 0.6), brass, z=0.975, r=0.192)

    # long greatcoat skirt: flaps over the thighs (soft-skinned to leg+hips so they swing naturally)
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        # front flap
        f = limb(V(sx * 0.085, 0.09, 1.02), V(sx * 0.10, 0.115, 0.52), 0.11, 0.13, coat)
        b.soft(f, ["Hips", "Thigh." + s, "Spine"])
        # side flap
        f2 = limb(V(sx * 0.15, 0.0, 1.02), V(sx * 0.185, 0.0, 0.50), 0.10, 0.115, coat_d)
        b.soft(f2, ["Hips", "Thigh." + s])
        # back flap
        f3 = limb(V(sx * 0.085, -0.10, 1.02), V(sx * 0.10, -0.135, 0.48), 0.115, 0.135, coat_d)
        b.soft(f3, ["Hips", "Thigh." + s, "Spine"])
    # coat front seam + buttons
    for i in range(4):
        b.rigid(sphere(V(0.045, 0.155 - i * 0.012, 1.36 - i * 0.115), 0.017, brass), "Spine" if i < 2 else "Hips")
        b.rigid(sphere(V(-0.045, 0.155 - i * 0.012, 1.36 - i * 0.115), 0.017, brass), "Spine" if i < 2 else "Hips")
    # shearling collar (big soft torus around neck and shoulders)
    b.soft(torus(V(0, -0.01, 1.55), 0.165, 0.062, fur, rot=(0.12, 0, 0), scale=(1.05, 0.95, 1.0)), ["Chest", "Neck", "Head"])
    b.soft(sphere(V(0, -0.10, 1.56), 0.13, fur, (1.15, 0.75, 0.55)), ["Chest", "Neck"])
    for sx in (-1, 1):
        b.soft(sphere(V(sx * 0.135, 0.06, 1.54), 0.07, fur, (0.8, 0.9, 0.8)), ["Chest", "Neck"])
    # scarf tails
    b.soft(box(V(0, 0.15, 1.46), (0.16, 0.05, 0.13), scarf, bevel=0.03), ["Chest", "Neck"])
    b.soft(limb(V(0.07, 0.16, 1.44), V(0.10, 0.175, 1.18), 0.045, 0.05, scarf), ["Chest", "Spine"])
    # shoulder capelet
    for sx in (-1, 1):
        b.soft(sphere(V(sx * 0.19, 0.0, 1.47), 0.115, coat_d, (1.0, 1.05, 0.62)), ["Chest", "UpperArm.L" if sx > 0 else "UpperArm.R"])
    # head
    face(b, skin, mat("eyew", (0.9, 0.9, 0.88), 0.3), hair, z=1.74)
    # longer hair: side locks + bun at back
    for sx in (-1, 1):
        b.soft(sphere(V(sx * 0.095, -0.03, 1.66), 0.062, hair, (0.7, 0.9, 1.7)), ["Head", "Neck"])
    b.soft(sphere(V(0, -0.135, 1.70), 0.07, hair), ["Head"])
    b.soft(cyl(V(0, -0.13, 1.78), 0.055, 0.10, fur, rot=(math.pi / 2, 0, 0)), ["Head"])  # fur hat roll
    # belt vials (glowing) + lantern
    for i, x in enumerate((0.10, 0.16, -0.16)):
        b.rigid(cyl(V(x, 0.135, 0.93), 0.022, 0.11, vial), "Hips")
        b.rigid(cyl(V(x, 0.135, 0.99), 0.026, 0.02, brass), "Hips")
    b.rigid(cyl(V(-0.20, 0.10, 0.86), 0.05, 0.14, brass), "Hips")
    b.rigid(torus(V(-0.20, 0.10, 0.955), 0.035, 0.008, brass), "Hips")
    b.rigid(sphere(V(-0.20, 0.10, 0.845), 0.035, mat("c_lampglow", (1.0, 0.72, 0.32), 0.3, emit=(1.0, 0.7, 0.3), es=1.2)), "Hips")


# ------------------------------------------------------------------ ECHO-SCOUT
def build_echo(b, bones):
    shirt = mat("e_shirt", (0.62, 0.58, 0.42), 0.8)
    shirt_d = mat("e_shirt_d", (0.5, 0.46, 0.33), 0.8)
    vest = mat("e_vest", (0.34, 0.35, 0.22), 0.75)
    pants = mat("e_pants", (0.34, 0.31, 0.22), 0.8)
    boots = mat("e_boots", (0.13, 0.10, 0.075), 0.6)
    sole = mat("e_sole", (0.04, 0.035, 0.03), 0.85)
    skin = mat("skin3", (0.92, 0.78, 0.64), 0.55)
    metal = mat("e_metal", (0.55, 0.56, 0.60), 0.32, metal=0.85)
    gold = mat("e_gold", (0.95, 0.78, 0.3), 0.3, metal=0.9, emit=(1.0, 0.8, 0.3), es=0.3)
    hair = mat("e_hair", (0.15, 0.12, 0.09), 0.7)
    glove = mat("e_glove", (0.24, 0.22, 0.19), 0.6)
    leather = mat("e_leather", (0.24, 0.17, 0.11), 0.65)

    legs(b, pants, boots, sole, r_thigh=0.088)
    hips_torso(b, pants, shirt, shirt, belly_r=0.175)
    arms(b, shirt, glove, skin, cuff_m=shirt_d)
    add_belt(b, leather, gold, z=0.97, r=0.19)

    # vest (front + back panels, soft on chest)
    b.soft(sphere(V(0, 0.02, 1.30), 0.20, vest, (1.10, 0.76, 1.02)), ["Chest", "Spine"])
    b.soft(sphere(V(0, 0.0, 1.14), 0.185, vest, (1.06, 0.80, 0.7)), ["Spine", "Hips", "Chest"])
    # vest pockets + radio
    for sx in (-1, 1):
        b.rigid(box(V(sx * 0.09, 0.168, 1.16), (0.10, 0.03, 0.11), shirt_d, bevel=0.012), "Spine")
        b.rigid(box(V(sx * 0.09, 0.185, 1.205), (0.10, 0.02, 0.03), vest), "Spine")
    b.rigid(box(V(0.135, 0.145, 1.36), (0.055, 0.045, 0.11), mat("e_radio", (0.09, 0.1, 0.11), 0.5), bevel=0.01), "Chest")
    b.rigid(cyl(V(0.15, 0.14, 1.46), 0.007, 0.13, metal), "Chest")
    b.rigid(box(V(0.135, 0.17, 1.39), (0.03, 0.01, 0.02), mat("e_led", (1.0, 0.25, 0.2), 0.3, emit=(1, 0.2, 0.15), es=1.5)), "Chest")
    # bandolier of bells across the chest
    for i in range(5):
        t = i / 4.0
        x = -0.16 + t * 0.32
        z = 1.44 - t * 0.30
        b.rigid(box(V(x, 0.155, z), (0.34, 0.02, 0.05), leather, rot=(0, -0.72, 0)), "Chest")
    for i in range(4):
        t = i / 3.0
        x = -0.12 + t * 0.24
        z = 1.40 - t * 0.24
        b.rigid(sphere(V(x, 0.18, z - 0.03), 0.03, gold), "Chest")
    # backpack (frame + rolled blanket + coil of wire)
    b.rigid(box(V(0, -0.17, 1.30), (0.27, 0.14, 0.32), mat("e_pack", (0.28, 0.25, 0.18), 0.75), bevel=0.03), "Chest")
    b.rigid(cyl(V(0, -0.18, 1.49), 0.062, 0.30, shirt_d, rot=(0, math.pi / 2, 0)), "Chest")
    b.rigid(torus(V(0, -0.25, 1.28), 0.09, 0.022, metal), "Chest")
    # knees
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        b.soft(sphere(V(sx * 0.108, 0.058, 0.54), 0.062, pants, (1.0, 0.8, 1.1)), ["Shin." + s, "Thigh." + s])
    # head + helmet with twin horn speakers
    face(b, skin, mat("eyew", (0.9, 0.9, 0.88), 0.3), hair, z=1.74)
    b.rigid(sphere(V(0, -0.005, 1.79), 0.126, vest, (1.0, 1.02, 0.9)), "Head")
    b.rigid(torus(V(0, 0.0, 1.775), 0.122, 0.02, leather), "Head")
    b.rigid(box(V(0, 0.115, 1.80), (0.16, 0.05, 0.03), vest, bevel=0.01), "Head")  # brim
    for sx in (-1, 1):
        h = cyl(V(sx * 0.185, 0.0, 1.82), 0.028, 0.24, metal, r2=0.115)
        h.rotation_euler = (0, sx * (math.pi / 2 - 0.35), 0)
        b.rigid(h, "Head")
        b.rigid(torus(V(sx * 0.29, 0.0, 1.86), 0.05, 0.014, metal, rot=(0, math.pi / 2, 0)), "Head")
        b.rigid(cyl(V(sx * 0.075, 0.0, 1.80), 0.016, 0.06, metal, rot=(0, math.pi / 2, 0)), "Head")
    # earpiece
    b.rigid(cyl(V(0.115, 0.01, 1.72), 0.035, 0.03, metal, rot=(0, math.pi / 2, 0)), "Head")


# ------------------------------------------------------------------ COCOA-MEDIC
def build_cocoa(b, bones):
    cream = mat("k_cream", (0.90, 0.86, 0.76), 0.8)
    cream_d = mat("k_cream_d", (0.82, 0.77, 0.66), 0.8)
    white = mat("k_white", (0.95, 0.93, 0.87), 0.75)
    maroon = mat("k_maroon", (0.5, 0.15, 0.18), 0.65)
    copper = mat("k_copper", (0.72, 0.42, 0.22), 0.32, metal=0.85)
    brass = mat("k_brass", (0.8, 0.62, 0.28), 0.3, metal=0.9)
    skin = mat("skin4", (0.94, 0.80, 0.66), 0.55)
    boots = mat("k_boots", (0.28, 0.20, 0.13), 0.55)
    sole = mat("k_sole", (0.06, 0.045, 0.03), 0.85)
    pants = mat("k_pants", (0.40, 0.34, 0.25), 0.78)
    glove = mat("k_glove", (0.3, 0.25, 0.2), 0.6)
    hair = mat("k_hair", (0.2, 0.13, 0.08), 0.7)

    legs(b, pants, boots, sole, r_thigh=0.086)
    hips_torso(b, pants, cream, cream, belly_r=0.178, shoulder_scale=0.98)
    arms(b, cream, glove, skin, cuff_m=cream_d, roll_forearm=True)
    add_belt(b, mat("k_belt", (0.3, 0.2, 0.14), 0.6), brass, z=0.97, r=0.19)

    # apron: bib on the chest, skirt hanging over the thighs
    b.soft(box(V(0, 0.172, 1.30), (0.20, 0.03, 0.30), white, bevel=0.012), ["Chest", "Spine"])
    b.soft(limb(V(0, 0.13, 1.02), V(0, 0.17, 0.56), 0.155, 0.175, white, verts=4), ["Hips", "Thigh.L", "Thigh.R", "Spine"])
    b.soft(box(V(0, 0.196, 1.40), (0.19, 0.035, 0.045), maroon), ["Chest"])
    b.rigid(box(V(0, 0.19, 1.30), (0.085, 0.02, 0.03), maroon), "Chest")
    b.rigid(box(V(0, 0.19, 1.30), (0.03, 0.02, 0.085), maroon), "Chest")
    # apron waist tie
    b.soft(torus(V(0, 0, 1.05), 0.188, 0.018, maroon, scale=(1.0, 0.80, 1.0)), ["Spine", "Hips"])
    # hip pouches (medical)
    for sx in (-1, 1):
        b.rigid(box(V(sx * 0.175, 0.075, 0.94), (0.07, 0.10, 0.13), maroon, bevel=0.02), "Hips")
        b.rigid(box(V(sx * 0.175, 0.128, 0.975), (0.06, 0.015, 0.04), white), "Hips")
    # chest pin + name tag
    b.rigid(box(V(-0.10, 0.185, 1.38), (0.07, 0.012, 0.03), brass), "Chest")
    # head + nurse cap
    face(b, skin, mat("eyew", (0.9, 0.9, 0.88), 0.3), hair, z=1.74)
    # hair bun
    b.rigid(sphere(V(0, -0.125, 1.72), 0.065, hair), "Head")
    # cap: tilted cylinder + brim + red cross
    b.rigid(cyl(V(0, -0.005, 1.865), 0.118, 0.085, white, r2=0.100), "Head")
    br = box(V(0, 0.115, 1.845), (0.20, 0.095, 0.02), white, bevel=0.01)
    br.rotation_euler = (0.28, 0, 0)
    b.rigid(br, "Head")
    b.rigid(box(V(0, 0.092, 1.905), (0.07, 0.015, 0.022), maroon), "Head")
    b.rigid(box(V(0, 0.092, 1.905), (0.022, 0.015, 0.07), maroon), "Head")
    b.rigid(torus(V(0, -0.005, 1.83), 0.112, 0.014, maroon), "Head")
    # copper tank on the back with gauge + hose
    b.rigid(cyl(V(0, -0.20, 1.26), 0.115, 0.46, copper, verts=18), "Chest")
    b.rigid(sphere(V(0, -0.20, 1.49), 0.115, copper, (1, 1, 0.55)), "Chest")
    b.rigid(sphere(V(0, -0.20, 1.03), 0.115, copper, (1, 1, 0.55)), "Chest")
    b.rigid(cyl(V(0, -0.20, 1.56), 0.035, 0.07, brass), "Chest")
    b.rigid(torus(V(0, -0.20, 1.50), 0.125, 0.016, maroon), "Chest")
    b.rigid(torus(V(0, -0.20, 1.12), 0.125, 0.016, maroon), "Chest")
    b.rigid(cyl(V(0.07, -0.30, 1.42), 0.04, 0.03, brass, rot=(math.pi / 2, 0, 0)), "Chest")
    # hose from tank to the right hand side
    hose = limb(V(0.10, -0.22, 1.10), V(0.22, 0.02, 1.02), 0.022, 0.02, mat("k_hose", (0.18, 0.12, 0.1), 0.6))
    b.soft(hose, ["Chest", "Spine", "UpperArm.R"])
    # shoulder straps
    for sx in (-1, 1):
        st = box(V(sx * 0.10, 0.04, 1.42), (0.05, 0.30, 0.03), maroon, bevel=0.008)
        st.rotation_euler = (0.12, 0, 0)
        b.rigid(st, "Chest")
    # rolled sleeve cuffs
    for sx in (-1, 1):
        s = "L" if sx > 0 else "R"
        b.soft(torus(V(sx * 0.262, 0.005, 1.06), 0.052, 0.02, white), ["Forearm." + s, "UpperArm." + s])


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    jobs = [("volt", build_volt), ("cryo", build_cryo), ("echo", build_echo), ("cocoa", build_cocoa)]
    for nm, fn in jobs:
        if which and nm not in which:
            continue
        make_hero(nm, fn)
    print("RIGGED HEROES DONE")
