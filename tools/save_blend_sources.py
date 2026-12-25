"""Save an editable .blend source for every asset in project/assets/models (import GLB -> .blend).
Run: blender.exe -b --python save_blend_sources.py
"""
import bpy
import os

GLB = r"G:/mrscoops-enhanced/project/assets/models"
OUT = r"G:/mrscoops-enhanced/project/assets/blend"
os.makedirs(OUT, exist_ok=True)

NAMES = [
    "scoops", "volt", "cryo", "echo", "cocoa", "vending_machine", "crate", "barrel", "cone_sign", "lamp_fixture",
    "item_chillbite", "item_chocmilk", "item_book", "item_fuse", "item_core", "item_golden_scoop", "item_bell",
    "item_lever", "item_milk", "item_choc", "item_console", "item_hatch", "item_checklist",
    "kit_lamp", "kit_column", "kit_door", "kit_panel", "kit_vent", "kit_shelf", "kit_lockers", "kit_pipes",
    "kit_duct", "kit_caution", "kit_extinguisher", "fp_cryo_scan",
]

for n in NAMES:
    src = GLB + "/" + n + ".glb"
    if not os.path.exists(src):
        print("[BLEND] missing", src)
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    bpy.ops.wm.save_as_mainfile(filepath=OUT + "/" + n + ".blend")
    print("[BLEND]", n)
print("=== BLEND SOURCES DONE ===")
