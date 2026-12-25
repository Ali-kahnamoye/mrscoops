"""Environment kit + item models + rigged first-person tool for Mr. Scoops (Blender 5.3 headless).

Run:  blender.exe -b --python tools/build_env_kit.py -- [items] [kit] [fp]
Units: metres. Blender Z up. Convention: prop FRONT = +Y  (-> Godot -Z after glTF).
Wall props: origin on the wall plane, body extends toward +Y (Godot -Z).
"""
import sys
import os
import math

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402
import blender_models as BM  # noqa: E402
import rig_lib as R  # noqa: E402

OUT = r"G:/mrscoops-enhanced/project/assets/models"
BM.OUT = OUT
mat, reset, export = BM.mat, BM.reset, BM.export
box, cyl, sphere, cone, torus = BM.box, BM.cyl, BM.sphere, BM.cone, BM.torus
PI = math.pi


# ------------------------------------------------------------------ palette
def m_steel():
    return mat("steel", (0.40, 0.43, 0.46), 0.42, 0.85)


def m_dsteel():
    return mat("dark_steel", (0.11, 0.12, 0.14), 0.50, 0.75)


def m_chrome():
    return mat("chrome", (0.82, 0.85, 0.88), 0.16, 1.0)


def m_cream():
    return mat("cream", (0.94, 0.91, 0.84), 0.48)


def m_red():
    return mat("brand_red", (0.80, 0.10, 0.12), 0.42)


def m_teal():
    return mat("door_teal", (0.12, 0.22, 0.22), 0.55, 0.15)


def m_grey():
    return mat("paint_grey", (0.46, 0.49, 0.52), 0.60, 0.2)


def m_black():
    return mat("rubber_black", (0.035, 0.036, 0.04), 0.88)


def m_gold():
    return mat("gold", (0.95, 0.72, 0.24), 0.24, 1.0)


def m_copper():
    return mat("copper", (0.60, 0.32, 0.18), 0.38, 0.9)


def m_card():
    return mat("cardboard", (0.58, 0.44, 0.27), 0.90)


def m_yellow():
    return mat("hazard_yellow", (0.86, 0.64, 0.08), 0.55)


def m_glow(name, rgb, es):
    return mat(name, rgb, 0.35, 0.0, emit=rgb, es=es)


# ------------------------------------------------------------------ ITEMS
def item_chillbite():
    reset()
    cream, red, pink = m_cream(), m_red(), mat("straw", (0.95, 0.55, 0.62), 0.4)
    cyl((0, 0, 0.07), 0.056, 0.14, cream, r2=0.080, verts=20)          # cup body
    cyl((0, 0, 0.075), 0.0815, 0.055, red, verts=20)                   # wrap band
    cyl((0, 0, 0.075), 0.0825, 0.014, cream, verts=20)                 # band stripe
    torus((0, 0, 0.142), 0.083, 0.008, cream)                          # rim
    sphere((0, 0, 0.172), 0.072, cream, scale=(1, 1, 0.80))            # scoop 1
    sphere((0, 0, 0.222), 0.055, pink, scale=(1, 1, 0.82))             # scoop 2
    sphere((0.012, 0.006, 0.264), 0.036, cream, scale=(1, 1, 0.85))    # scoop 3
    cone((0.02, 0.01, 0.302), 0.020, 0.002, 0.05, cream)               # curl tip
    sphere((0.05, 0.03, 0.218), 0.022, red)                            # cherry
    cyl((0.052, 0.032, 0.252), 0.004, 0.05, m_dsteel(), rot=(0.3, 0.2, 0))
    # drips
    sphere((0.07, -0.02, 0.115), 0.016, pink, scale=(1, 1, 1.8))
    sphere((-0.06, 0.03, 0.125), 0.014, cream, scale=(1, 1, 2.0))
    export("item_chillbite")


def item_chocmilk():
    reset()
    brown = mat("choc", (0.26, 0.14, 0.08), 0.55)
    cream = m_cream()
    box((0, 0, 0.085), (0.086, 0.062, 0.17), brown, bevel=0.006)
    box((0, 0, 0.10), (0.090, 0.066, 0.07), cream)
    box((0, 0, 0.10), (0.092, 0.068, 0.016), m_red())
    cone((0, 0, 0.203), 0.062, 0.004, 0.066, brown, verts=4)           # gable top
    cyl((0.022, 0, 0.238), 0.014, 0.022, cream)                        # cap
    # straw sticking out
    cyl((-0.02, 0.012, 0.255), 0.007, 0.09, m_red(), rot=(0.25, 0.0, 0.0))
    export("item_chocmilk")


def item_book():
    reset()
    cover = mat("book_cover", (0.36, 0.08, 0.08), 0.55)
    cream = m_cream()
    box((0, 0, 0.028), (0.235, 0.30, 0.052), cover, bevel=0.004)
    box((0.008, 0, 0.028), (0.232, 0.292, 0.040), cream)               # page block peeking out
    cyl((0, 0.085, 0.056), 0.055, 0.006, m_gold())                     # emblem disc
    cyl((0, 0.085, 0.061), 0.030, 0.006, cover)
    box((0, -0.140, 0.056), (0.23, 0.022, 0.008), m_gold())            # spine band
    box((-0.118, 0, 0.028), (0.014, 0.302, 0.056), cream)              # spine pages
    export("item_book")


def item_fuse():
    reset()
    cer = mat("ceramic", (0.86, 0.83, 0.72), 0.28)
    box((0, 0, 0.006), (0.058, 0.058, 0.012), m_dsteel())
    cyl((0, 0, 0.058), 0.024, 0.085, cer, verts=18)
    cyl((0, 0, 0.018), 0.027, 0.024, m_chrome(), verts=18)
    cyl((0, 0, 0.098), 0.027, 0.024, m_chrome(), verts=18)
    for sx in (-1, 1):
        box((sx * 0.030, 0, 0.106), (0.026, 0.022, 0.006), m_copper())
    export("item_fuse")


def item_core():
    reset()
    glow = m_glow("core_glow", (0.35, 0.90, 1.0), 1.6)
    cyl((0, 0, 0.155), 0.048, 0.21, glow, verts=18)
    for zz in (0.055, 0.155, 0.255):
        torus((0, 0, zz), 0.062, 0.010, m_steel())
    for k in range(4):
        a = k * PI * 0.5 + 0.3
        box((math.cos(a) * 0.062, math.sin(a) * 0.062, 0.155), (0.012, 0.012, 0.22), m_steel())
    cyl((0, 0, 0.022), 0.070, 0.044, m_dsteel(), verts=18)
    cyl((0, 0, 0.288), 0.070, 0.044, m_dsteel(), verts=18)
    cyl((0, 0, 0.318), 0.022, 0.030, m_copper(), verts=12)
    export("item_core")


def item_golden_scoop():
    reset()
    gold = m_gold()
    cyl((0, 0, 0.014), 0.075, 0.028, m_dsteel(), verts=18)
    cyl((0, 0, 0.060), 0.022, 0.070, gold, verts=14)
    cyl((0, 0, 0.150), 0.026, 0.130, gold, r2=0.078, verts=18)
    sphere((0, 0, 0.245), 0.078, gold, scale=(1, 1, 0.95))
    sphere((0.022, 0.02, 0.30), 0.036, mat("gold_hi", (1.0, 0.86, 0.40), 0.2, 1.0), scale=(1, 1, 0.85))
    torus((0, 0, 0.196), 0.080, 0.010, gold)
    export("item_golden_scoop")


def item_bell():
    reset()
    chr_ = m_chrome()
    cyl((0, 0, 0.014), 0.095, 0.028, m_dsteel(), verts=20)
    sphere((0, 0, 0.030), 0.088, chr_, scale=(1, 1, 0.72))
    cyl((0, 0, 0.100), 0.016, 0.034, chr_, verts=12)
    cyl((0, 0, 0.120), 0.024, 0.014, m_dsteel(), verts=14)
    cyl((0, 0, 0.130), 0.014, 0.008, m_red(), verts=12)
    torus((0, 0, 0.030), 0.090, 0.008, m_gold())
    export("item_bell")


def item_lever():
    reset()
    dsteel, red = m_dsteel(), m_red()
    box((0, 0, 0.55), (0.30, 0.07, 0.95), m_steel(), bevel=0.01)
    box((0, 0.045, 0.30), (0.20, 0.02, 0.10), m_dsteel())
    box((0, 0.045, 0.86), (0.20, 0.02, 0.06), m_dsteel())
    for i in range(4):
        box((-0.105 + i * 0.07, 0.045, 0.10), (0.035, 0.022, 0.09), m_yellow() if i % 2 == 0 else m_black())
    box((0, 0.08, 0.52), (0.17, 0.13, 0.17), dsteel, bevel=0.012)      # pivot
    cyl((0, 0.12, 0.52), 0.05, 0.09, m_chrome(), rot=(PI / 2, 0, 0))    # pivot pin
    # arm leaning forward (+Y) and knurled red knob
    ang = 0.30
    cx = 0.0
    cy = 0.09 + math.sin(ang) * 0.36
    cz = 0.52 + math.cos(ang) * 0.36
    cyl((cx, cy, cz), 0.026, 0.72, m_chrome(), rot=(-ang, 0, 0))
    sphere((cx, cy + math.sin(ang) * 0.36, cz + math.cos(ang) * 0.36), 0.055, red)
    box((0, 0.045, 0.95), (0.30, 0.03, 0.04), red)
    export("item_lever")


def item_milk():
    reset()
    glass = mat("milk_glass", (0.92, 0.94, 0.98), 0.22)
    cyl((0, 0, 0.095), 0.055, 0.19, glass, verts=18)
    cone((0, 0, 0.215), 0.055, 0.026, 0.050, glass, verts=18)
    cyl((0, 0, 0.258), 0.026, 0.046, glass, verts=14)
    cyl((0, 0, 0.288), 0.029, 0.020, mat("cap_blue", (0.22, 0.40, 0.72), 0.45), verts=14)
    cyl((0, 0, 0.100), 0.057, 0.070, m_cream(), verts=18)
    cyl((0, 0, 0.100), 0.058, 0.018, m_red(), verts=18)
    export("item_milk")


def item_choc():
    reset()
    choc = mat("choc", (0.26, 0.14, 0.08), 0.55)
    for i in range(3):
        box((0, 0, 0.022 + i * 0.040), (0.16, 0.085, 0.036), choc, bevel=0.005)
    # grooved top
    for ix in range(3):
        for iy in range(2):
            box((-0.05 + ix * 0.05, -0.02 + iy * 0.04, 0.102), (0.040, 0.030, 0.008), choc)
    # torn wrapper around the base
    box((0, 0, 0.030), (0.168, 0.093, 0.055), m_red())
    box((0, 0, 0.058), (0.170, 0.095, 0.008), m_cream())
    export("item_choc")


def item_console():
    reset()
    grey, dsteel = m_grey(), m_dsteel()
    box((0, 0, 0.45), (0.74, 0.40, 0.90), grey, bevel=0.015)
    box((0, 0.02, 0.055), (0.78, 0.44, 0.11), dsteel)
    # sloped control head
    box((0, 0, 0.93), (0.76, 0.50, 0.13), dsteel, rot=(-0.30, 0, 0), bevel=0.01)
    scr = m_glow("console_screen", (0.35, 0.95, 0.62), 1.1)
    box((0, -0.075, 0.945), (0.42, 0.24, 0.020), scr, rot=(-0.30, 0, 0))
    for i in range(3):
        box((0.24 + (i % 2) * 0.07, -0.06 + (i // 2) * 0.07, 0.995), (0.05, 0.05, 0.02),
            [m_red(), m_yellow(), mat("btn_green", (0.3, 0.8, 0.4), 0.4)][i], rot=(-0.30, 0, 0))
    box((0, 0.185, 0.47), (0.50, 0.03, 0.30), m_steel())                # service door
    box((0, 0.205, 0.47), (0.04, 0.02, 0.10), dsteel)
    box((0, 0.20, 0.83), (0.56, 0.02, 0.06), m_yellow())
    for sx in (-1, 1):
        cyl((sx * 0.30, 0, 1.06), 0.022, 0.22, m_steel())               # side posts
    export("item_console")


def item_hatch():
    reset()
    dsteel, red = m_dsteel(), m_red()
    for sx in (-1, 1):
        box((sx * 0.36, 0.04, 0.38), (0.08, 0.12, 0.84), m_steel(), bevel=0.01)
    box((0, 0.04, 0.80), (0.80, 0.12, 0.08), m_steel(), bevel=0.01)
    box((0, 0.04, -0.04), (0.80, 0.12, 0.08), m_steel(), bevel=0.01)
    cyl((0, 0.03, 0.38), 0.30, 0.06, red, rot=(PI / 2, 0, 0), verts=22)  # round hatch door
    cyl((0, 0.075, 0.38), 0.075, 0.05, dsteel, rot=(PI / 2, 0, 0), verts=16)
    for k in range(4):
        a = k * PI * 0.5 + PI * 0.25
        box((math.cos(a) * 0.19, 0.075, 0.38 + math.sin(a) * 0.19), (0.26, 0.025, 0.03), dsteel,
            rot=(0, -a, 0))
    torus((0, 0.085, 0.38), 0.30, 0.018, dsteel, rot=(PI / 2, 0, 0))
    export("item_hatch")


def item_checklist():
    reset()
    board = mat("clipboard", (0.30, 0.20, 0.12), 0.7)
    box((0, 0, 0.17), (0.24, 0.02, 0.33), board, bevel=0.006)
    box((0, 0.012, 0.175), (0.205, 0.006, 0.27), m_cream())
    box((0, 0.016, 0.315), (0.085, 0.02, 0.035), m_chrome())
    for i in range(5):
        box((-0.01, 0.017, 0.27 - i * 0.045), (0.15 - (i % 2) * 0.05, 0.004, 0.008), mat("ink", (0.12, 0.12, 0.14), 0.8))
    for i in range(3):
        box((-0.082, 0.018, 0.272 - i * 0.045), (0.022, 0.004, 0.022), m_red())
    export("item_checklist")


# ------------------------------------------------------------------ ENV KIT
def kit_lamp():
    reset()
    dsteel = m_dsteel()
    box((0, 0, -0.045), (0.95, 0.30, 0.07), dsteel, bevel=0.012)
    box((0, 0, -0.085), (0.99, 0.34, 0.02), m_steel())
    tube = m_glow("lamp_tube", (1.0, 0.94, 0.82), 3.2)
    for sy in (-0.075, 0.075):
        cyl((0, sy, -0.118), 0.026, 0.86, tube, rot=(0, PI / 2, 0), verts=10)
    for sx in (-0.45, 0.45):
        box((sx, 0, -0.112), (0.04, 0.21, 0.05), dsteel)
    for sy in (-0.075, 0.075):
        cyl((0, sy, -0.055), 0.032, 0.02, m_steel(), rot=(0, PI / 2, 0), verts=10)  # clips
    for sx in (-0.3, 0.3):
        cyl((sx, 0, 0.0), 0.008, 0.06, dsteel)                           # rods up to ceiling
    export("kit_lamp")


def kit_column():
    reset()
    conc = mat("concrete", (0.34, 0.35, 0.35), 0.92)
    box((0, 0, 1.80), (0.30, 0.30, 3.60), conc)
    box((0, 0, 0.20), (0.40, 0.40, 0.40), mat("concrete_dark", (0.22, 0.23, 0.23), 0.92), bevel=0.012)
    box((0, 0, 3.46), (0.38, 0.38, 0.28), mat("concrete_dark", (0.22, 0.23, 0.23), 0.92), bevel=0.012)
    box((0, 0, 1.05), (0.315, 0.315, 0.16), m_yellow())
    box((0, 0, 1.05), (0.318, 0.318, 0.05), m_black())
    for k in range(4):
        a = k * PI * 0.5
        box((math.cos(a) * 0.165, math.sin(a) * 0.165, 0.45), (0.05, 0.05, 0.10), m_steel())
    export("kit_column")


def kit_door():
    reset()
    dsteel, teal = m_dsteel(), m_teal()
    for sx in (-1, 1):
        box((sx * 0.525, 0, 1.12), (0.10, 0.17, 2.24), dsteel, bevel=0.01)
    box((0, 0, 2.20), (1.15, 0.17, 0.10), dsteel, bevel=0.01)
    box((0, 0, 1.06), (0.94, 0.055, 2.07), teal, bevel=0.008)          # slab
    box((0, 0.012, 1.55), (0.27, 0.03, 0.42), m_glow("door_glass", (0.55, 0.72, 0.78), 0.35))
    box((0, 0.022, 1.55), (0.31, 0.02, 0.045), dsteel)
    box((0, 0.022, 1.55), (0.045, 0.02, 0.46), dsteel)
    box((0, 0.022, 1.76), (0.31, 0.02, 0.04), dsteel)
    box((0, 0.022, 1.34), (0.31, 0.02, 0.04), dsteel)
    box((0, 0.035, 1.15), (0.22, 0.015, 0.36), m_steel())              # push plate
    box((0.36, 0.045, 1.05), (0.035, 0.05, 0.13), m_chrome())           # handle plate
    cyl((0.36, 0.085, 1.07), 0.016, 0.14, m_chrome(), rot=(0, PI / 2, 0))
    box((0, 0.032, 0.20), (0.92, 0.015, 0.26), dsteel)                  # kick plate
    box((0, 0.034, 1.92), (0.17, 0.015, 0.09), m_cream())              # room number plate
    for zz in (0.35, 1.05, 1.75):
        box((-0.475, 0.03, zz), (0.04, 0.03, 0.14), m_steel())
    export("kit_door")


def kit_panel():
    reset()
    grey = m_grey()
    box((0, 0.095, 0), (0.56, 0.19, 0.78), grey, bevel=0.012)
    box((0, 0.20, 0), (0.48, 0.022, 0.68), mat("panel_door", (0.56, 0.59, 0.62), 0.5, 0.3), bevel=0.008)
    box((0.175, 0.218, 0.04), (0.035, 0.02, 0.15), m_chrome())
    for zz in (-0.26, 0.26):
        box((-0.25, 0.212, zz), (0.035, 0.025, 0.07), m_steel())
    box((0, 0.214, 0.22), (0.20, 0.012, 0.13), m_yellow())
    box((0, 0.222, 0.22), (0.05, 0.006, 0.05), m_black())
    box((0, 0.214, -0.18), (0.26, 0.012, 0.16), m_cream())
    for xx, rr in ((-0.16, 0.024), (0.0, 0.024), (0.16, 0.030)):
        cyl((xx, 0.055, 0.62), rr, 0.48, m_steel(), verts=10)           # conduits up
        cyl((xx, 0.055, 0.385), rr * 1.35, 0.03, m_dsteel(), verts=10)
    box((0.16, 0.055, 0.86), (0.13, 0.11, 0.10), m_dsteel())
    export("kit_panel")


def kit_vent():
    reset()
    dsteel = m_dsteel()
    box((0, 0.02, 0.24), (0.74, 0.05, 0.05), m_steel())
    box((0, 0.02, -0.24), (0.74, 0.05, 0.05), m_steel())
    for sx in (-0.35, 0.35):
        box((sx, 0.02, 0), (0.05, 0.05, 0.46), m_steel())
    for i in range(7):
        box((0, 0.045, -0.19 + i * 0.065), (0.66, 0.05, 0.018), dsteel, rot=(-0.55, 0, 0))
    box((0, 0.005, 0), (0.68, 0.01, 0.40), m_black())
    for sx in (-0.34, 0.34):
        for sz in (-0.235, 0.235):
            cyl((sx, 0.05, sz), 0.012, 0.02, m_chrome(), rot=(PI / 2, 0, 0), verts=8)
    export("kit_vent")


def kit_shelf():
    reset()
    dsteel, steel, card = m_dsteel(), m_steel(), m_card()
    for sx in (-0.68, 0.68):
        for sy in (-0.2, 0.2):
            box((sx, sy, 1.0), (0.045, 0.045, 2.0), dsteel)
    for zz in (0.12, 0.60, 1.08, 1.56, 1.99):
        box((0, 0, zz), (1.40, 0.44, 0.03), steel)
    box((0, -0.205, 1.0), (1.36, 0.02, 1.86), mat("shelf_back", (0.28, 0.30, 0.32), 0.6, 0.5))
    # stock
    box((-0.40, 0.02, 0.75), (0.44, 0.34, 0.26), card)
    box((-0.40, 0.02, 1.00), (0.38, 0.30, 0.22), mat("card_dark", (0.50, 0.37, 0.22), 0.9))
    box((-0.44, 0.0, 1.23), (0.36, 0.30, 0.26), card)
    box((0.30, 0.0, 0.78), (0.50, 0.34, 0.30), m_cream())
    box((0.30, 0.0, 1.06), (0.44, 0.28, 0.24), m_red())
    for i in range(3):
        cyl((0.18 + i * 0.16, 0.02, 1.24), 0.055, 0.22, m_steel(), verts=12)
    box((0.30, 0.0, 1.70), (0.52, 0.32, 0.24), card)
    box((-0.25, 0.0, 1.70), (0.30, 0.30, 0.26), mat("card_blue", (0.30, 0.38, 0.50), 0.9))
    export("kit_shelf")


def kit_lockers():
    reset()
    body = mat("locker_paint", (0.24, 0.33, 0.31), 0.55, 0.25)
    box((0, 0.25, 0.95), (1.26, 0.50, 1.90), body, bevel=0.012)
    for i in range(3):
        x = -0.42 + i * 0.42
        box((x, 0.515, 0.95), (0.38, 0.03, 1.82), mat("locker_door", (0.28, 0.38, 0.36), 0.5, 0.3), bevel=0.01)
        box((x + 0.14, 0.545, 1.0), (0.03, 0.03, 0.14), m_chrome())
        box((x, 0.535, 1.62), (0.20, 0.012, 0.16), m_cream())
        for k in range(4):
            box((x, 0.535, 1.72 - k * 0.045), (0.24, 0.012, 0.018), m_black())
        for k in range(3):
            box((x, 0.535, 0.30 + k * 0.05), (0.24, 0.012, 0.018), m_black())
        for zz in (0.3, 0.95, 1.6):
            box((x - 0.18, 0.535, zz), (0.03, 0.03, 0.10), m_steel())
    export("kit_lockers")


def kit_pipes():
    reset()
    # origin at floor-wall point; pipes run along X, offset 0.10-0.14 from the wall (+Y)
    specs = [(1.78, 0.058, m_steel(), 0.12), (1.56, 0.042, m_copper(), 0.13), (1.37, 0.032, m_dsteel(), 0.12)]
    for zz, rr, mm, yy in specs:
        cyl((0, yy, zz), rr, 2.40, mm, rot=(0, PI / 2, 0), verts=14)
        for xx in (-1.2, -0.4, 0.4, 1.2):
            cyl((xx, yy, zz), rr * 1.45, 0.035, m_dsteel(), rot=(0, PI / 2, 0), verts=14)
    for xx in (-0.9, 0.0, 0.9):
        box((xx, 0.06, 1.55), (0.05, 0.14, 0.55), m_dsteel())
    # valve wheel on the copper line
    cyl((0.62, 0.13, 1.56), 0.05, 0.10, m_steel())
    torus((0.62, 0.20, 1.56), 0.12, 0.018, m_red(), rot=(PI / 2, 0, 0))
    for k in range(3):
        a = k * PI / 3
        box((0.62, 0.20, 1.56), (0.24, 0.02, 0.02), m_red(), rot=(0, a, 0))
    # elbow down at the end
    cyl((-1.2, 0.12, 1.62), 0.058, 0.32, m_steel())
    box((-1.2, 0.10, 1.24), (0.30, 0.26, 0.16), m_grey())
    export("kit_pipes")


def kit_duct():
    reset()
    dsteel = m_dsteel()
    box((0, 0, -0.30), (2.50, 0.46, 0.34), mat("duct", (0.40, 0.43, 0.46), 0.5, 0.7), bevel=0.012)
    for xx in (-1.22, 0.0, 1.22):
        box((xx, 0, -0.30), (0.05, 0.52, 0.40), dsteel)
    for xx in (-0.8, 0.8):
        box((xx, 0, -0.08), (0.04, 0.05, 0.18), dsteel)
    for xx in (-0.41, 0.41):
        box((xx, 0, -0.492), (0.46, 0.34, 0.03), dsteel)
        box((xx, 0, -0.510), (0.40, 0.28, 0.012), m_black())
    export("kit_duct")


def kit_caution():
    reset()
    yel, blk = m_yellow(), m_black()
    for sy, rx in ((0.09, 0.28), (-0.09, -0.28)):
        box((0, sy, 0.27), (0.30, 0.012, 0.56), yel, rot=(rx, 0, 0))
        box((0, sy * 1.03, 0.33), (0.305, 0.016, 0.10), blk, rot=(rx, 0, 0))
    box((0, 0, 0.55), (0.31, 0.04, 0.03), blk)
    export("kit_caution")


def kit_extinguisher():
    reset()
    red = m_red()
    cyl((0, 0.10, -0.22), 0.075, 0.42, red, verts=16)
    cone((0, 0.10, 0.0), 0.075, 0.03, 0.06, red, verts=16)
    box((0, 0.10, 0.045), (0.06, 0.06, 0.05), m_dsteel())
    box((0.035, 0.10, 0.12), (0.12, 0.03, 0.025), m_black(), rot=(0, 0.5, 0))
    cyl((0, 0.10, 0.10), 0.022, 0.03, m_chrome(), verts=10)
    cyl((0.0, 0.045, -0.05), 0.014, 0.44, m_black(), rot=(0.1, 0, 0), verts=8)  # hose
    box((0, 0.03, -0.02), (0.20, 0.03, 0.05), m_dsteel())
    box((0, 0.10, -0.18), (0.152, 0.05, 0.16), m_cream())
    export("kit_extinguisher")


# ------------------------------------------------------------------ FIRST-PERSON TOOL (rigged)
def gb(x, y, z):
    """Godot camera-space (x right, y up, z back) -> Blender (x, -z, y)."""
    return (x, -z, y)


def fp_cryo_scan():
    R.reset()
    arm = None
    # bones: all point +Y (Blender forward) with roll 0 -> pose rotation = world axes
    def bone(name, head_g, parent):
        hx, hy, hz = gb(*head_g)
        return (name, (hx, hy, hz), (hx, hy + 0.10, hz), parent, 0.05)

    bones = [
        ("Root", (0, 0, 0), (0, 0, 0.02), None, 0.02),
        bone("Forearm.R", (0.40, -0.50, -0.02), "Root"),
        bone("Hand.R", (0.225, -0.30, -0.245), "Forearm.R"),
        bone("Forearm.L", (-0.04, -0.52, 0.00), "Root"),
        bone("Hand.L", (0.155, -0.245, -0.47), "Forearm.L"),
    ]
    arm = R.build_armature("fp_rig", bones)
    b = R.Builder()

    acc = mat("fp_accent", (1.0, 0.55, 0.15), 0.4, 0.1, emit=(1.0, 0.5, 0.12), es=0.35)
    gm = mat("fp_gunmetal", (0.17, 0.18, 0.21), 0.42, 0.65)
    dk = mat("fp_dark", (0.065, 0.068, 0.075), 0.6, 0.3)
    steel = m_steel()
    glove = mat("fp_glove", (0.13, 0.125, 0.115), 0.85)
    sleeve = mat("fp_sleeve", (0.20, 0.22, 0.26), 0.8)
    skin = mat("fp_skin", (0.80, 0.62, 0.50), 0.6)
    lensm = m_glow("fp_lens", (0.70, 0.92, 1.0), 2.2)
    scr = m_glow("fp_screen", (0.35, 0.95, 0.72), 1.2)

    def bx(pos, size, m, bone_name, rot=None, bevel=0.006):
        ob = R.box(gb(*pos), size, m, rot=rot, bevel=bevel)
        b.rigid(ob, bone_name)
        return ob

    def lm(a, bpt, r1, r2, m, bone_name, verts=12):
        ob = R.limb(gb(*a), gb(*bpt), r1, r2, m, verts=verts)
        b.rigid(ob, bone_name)
        return ob

    # ---- tool body (moves with the right hand)
    bx((0.205, -0.175, -0.43), (0.078, 0.086, 0.25), gm, "Hand.R")
    bx((0.205, -0.127, -0.44), (0.036, 0.016, 0.17), dk, "Hand.R")                 # top rail
    bx((0.205, -0.128, -0.33), (0.052, 0.028, 0.03), dk, "Hand.R")                 # rear sight
    bx((0.205, -0.132, -0.555), (0.02, 0.022, 0.02), dk, "Hand.R")                 # front sight
    # cooling ribs
    for i in range(4):
        bx((0.205, -0.175, -0.345 - i * 0.038), (0.084, 0.070, 0.010), dk, "Hand.R")
    # grip (tilted) + trigger guard
    gp = R.box(gb(0.205, -0.255, -0.335), (0.050, 0.125, 0.060), dk, rot=(0.24, 0, 0), bevel=0.012)
    b.rigid(gp, "Hand.R")
    bx((0.205, -0.203, -0.375), (0.030, 0.012, 0.075), dk, "Hand.R")
    bx((0.205, -0.228, -0.398), (0.012, 0.040, 0.012), steel, "Hand.R")
    # barrel, muzzle, lens
    lm((0.205, -0.175, -0.555), (0.205, -0.175, -0.665), 0.028, 0.026, gm, "Hand.R", verts=14)
    lm((0.205, -0.175, -0.665), (0.205, -0.175, -0.692), 0.034, 0.034, gm, "Hand.R", verts=14)
    lm((0.205, -0.175, -0.692), (0.205, -0.175, -0.698), 0.023, 0.023, lensm, "Hand.R", verts=14)
    # accent band + status screen
    bx((0.205, -0.175, -0.46), (0.082, 0.090, 0.030), acc, "Hand.R")
    bx((0.205, -0.130, -0.385), (0.046, 0.004, 0.036), scr, "Hand.R")
    # side vents (thin dark slots)
    for i in range(3):
        bx((0.205, -0.175, -0.425 - i * 0.03), (0.082, 0.050, 0.008), dk, "Hand.R")

    # ---- right hand: glove palm + fingers around the grip + forearm
    bx((0.222, -0.258, -0.325), (0.062, 0.092, 0.070), glove, "Hand.R", rot=(0.24, 0, 0), bevel=0.016)
    for i in range(4):
        fz = -0.295 - i * 0.022
        f = R.box(gb(0.252, -0.270 - i * 0.003, fz), (0.024, 0.052, 0.024), glove, rot=(0.35, 0, 0), bevel=0.008)
        b.rigid(f, "Hand.R")
    th = R.box(gb(0.182, -0.238, -0.300), (0.026, 0.060, 0.026), glove, rot=(0.5, 0.3, 0), bevel=0.008)
    b.rigid(th, "Hand.R")
    # wrist + forearm (sleeve) tapering back to bottom-right of the frame
    lm((0.232, -0.300, -0.290), (0.300, -0.390, -0.120), 0.050, 0.058, sleeve, "Forearm.R")
    lm((0.300, -0.390, -0.120), (0.400, -0.520, 0.050), 0.058, 0.066, sleeve, "Forearm.R")
    lm((0.236, -0.318, -0.272), (0.258, -0.352, -0.205), 0.050, 0.052, acc, "Forearm.R", verts=12)  # cuff trim

    # ---- left hand: supporting the barrel shroud + left forearm from bottom-left
    bx((0.170, -0.218, -0.520), (0.070, 0.034, 0.085), glove, "Hand.L", rot=(0.05, 0, 0), bevel=0.014)
    for i in range(4):
        fx = 0.142 + i * 0.021
        f = R.box(gb(fx, -0.185, -0.545), (0.019, 0.060, 0.022), glove, rot=(-0.15, 0, 0), bevel=0.007)
        b.rigid(f, "Hand.L")
    lm((0.155, -0.245, -0.470), (0.075, -0.360, -0.310), 0.048, 0.056, sleeve, "Forearm.L")
    lm((0.075, -0.360, -0.310), (-0.040, -0.520, 0.000), 0.056, 0.066, sleeve, "Forearm.L")
    lm((0.163, -0.236, -0.488), (0.138, -0.276, -0.428), 0.048, 0.050, acc, "Forearm.L", verts=12)   # cuff trim

    R.skin(b, arm, bones, name="FPArms")

    # ---- actions
    def fp_action(name, frames, fn, loop=True, fps=24):
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = act
        n = frames + (1 if loop else 0)
        for i in range(n):
            f = i + 1
            ph = i / frames if loop else i / max(1, frames - 1)
            for pb in arm.pose.bones:
                pb.rotation_mode = "XYZ"
                pb.rotation_euler = (0, 0, 0)
                pb.location = (0, 0, 0)
            fn(ph)
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_euler", frame=f)
                pb.keyframe_insert("location", frame=f)
        try:
            act.use_frame_range = True
            act.frame_start = 1
            act.frame_end = n
        except Exception:
            pass
        arm.animation_data.action = None
        return act

    def pset(name, rx=0.0, ry=0.0, rz=0.0, loc=None):
        pb = arm.pose.bones.get(name)
        if pb is None:
            return
        pb.rotation_euler = (rx, ry, rz)
        if loc is not None:
            pb.location = loc

    def f_idle(ph):
        t = ph * math.tau
        s = math.sin(t)
        pset("Root", loc=(0.0, 0.0, 0.004 * s))
        pset("Hand.R", rx=0.012 * s, rz=0.008 * math.sin(t + 0.7))
        pset("Forearm.R", rx=0.008 * math.sin(t + 0.5))
        pset("Hand.L", rx=0.010 * math.sin(t + 1.1), rz=-0.008 * math.sin(t + 0.5))

    def f_walk(ph):
        t = ph * math.tau
        pset("Root", loc=(0.012 * math.sin(t), 0.0, 0.010 * math.cos(2 * t)))
        pset("Hand.R", rx=0.030 * math.sin(2 * t), rz=0.022 * math.sin(t), ry=0.012 * math.sin(t))
        pset("Forearm.R", rx=0.018 * math.sin(2 * t + 0.6))
        pset("Hand.L", rx=-0.026 * math.sin(2 * t), rz=-0.024 * math.sin(t))
        pset("Forearm.L", rx=-0.014 * math.sin(2 * t + 0.6))

    def f_run(ph):
        t = ph * math.tau
        pset("Root", loc=(0.022 * math.sin(t), 0.0, 0.020 * math.cos(2 * t) - 0.010), rx=-0.030, ry=0.02 * math.sin(t))
        pset("Hand.R", rx=0.055 * math.sin(2 * t), rz=0.045 * math.sin(t), ry=0.03 * math.sin(t))
        pset("Forearm.R", rx=0.035 * math.sin(2 * t + 0.6))
        pset("Hand.L", rx=-0.050 * math.sin(2 * t), rz=-0.045 * math.sin(t))
        pset("Forearm.L", rx=-0.030 * math.sin(2 * t + 0.6))

    def f_interact(ph):
        e = math.sin(ph * math.pi) ** 0.8
        pset("Root", loc=(0.0, 0.035 * e, -0.014 * e), rx=-0.03 * e)
        pset("Hand.R", rx=-0.10 * e, rz=-0.02 * e)
        pset("Forearm.R", rx=0.06 * e)
        pset("Hand.L", rx=-0.09 * e, rz=0.03 * e)

    def f_scan(ph):
        e = math.sin(ph * math.pi) ** 0.8
        pset("Root", rx=0.09 * e, loc=(0.0, 0.0, 0.018 * e))
        pset("Hand.R", rx=-0.03 * e)
        pset("Hand.L", rx=0.10 * e, rz=0.06 * e)
        pset("Forearm.L", rx=0.04 * e)

    fp_action("Idle", 48, f_idle, True)
    fp_action("Walk", 24, f_walk, True)
    fp_action("Run", 16, f_run, True)
    fp_action("Interact", 14, f_interact, False)
    fp_action("Scan", 24, f_scan, False)

    R.export_glb("fp_cryo_scan", OUT, arm)


# ------------------------------------------------------------------ main
GROUPS = {
    "items": [item_chillbite, item_chocmilk, item_book, item_fuse, item_core, item_golden_scoop,
              item_bell, item_lever, item_milk, item_choc, item_console, item_hatch, item_checklist],
    "kit": [kit_lamp, kit_column, kit_door, kit_panel, kit_vent, kit_shelf, kit_lockers,
            kit_pipes, kit_duct, kit_caution, kit_extinguisher],
    "fp": [fp_cryo_scan],
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    want = args if args else ["items", "kit", "fp"]
    for g in want:
        for fn in GROUPS[g]:
            try:
                fn()
            except Exception as e:
                import traceback
                traceback.print_exc()
                print("[FAIL]", fn.__name__, e)
    print("=== ENV KIT BUILD DONE ===")
