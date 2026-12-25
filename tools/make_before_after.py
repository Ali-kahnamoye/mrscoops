"""Compose BEFORE (baseline v10) / AFTER (v11) comparison sheets from the two selftest screenshot sets."""
import os
from PIL import Image, ImageDraw, ImageFont

BASE = r"G:/mrscoops-enhanced/out/baseline_screens"
NEW = r"G:/mrscoops-enhanced/out/screens"
OUT = r"G:/mrscoops-enhanced/out/before_after"
os.makedirs(OUT, exist_ok=True)

PAIRS = [
    ("03_spawn", "01_spawn_first_person"),
    ("03b_third_person", "02_third_person_corridor"),
    ("04_scoops_closeup", "03_scoops_closeup"),
    ("04b_decoy_clone", "04_decoy_clone"),
    ("06_celebration", "05_celebration"),
    ("09_qc_eye", "06_qc_inspection"),
]

try:
    font = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 26)
    small = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 18)
except Exception:
    font = small = ImageFont.load_default()

for new_name, out_name in PAIRS:
    a = Image.open(os.path.join(BASE, new_name + ".png")).convert("RGB")
    b = Image.open(os.path.join(NEW, new_name + ".png")).convert("RGB")
    if a.size != b.size:
        b = b.resize(a.size)
    w, h = a.size
    bar = 44
    sheet = Image.new("RGB", (w * 2 + 12, h + bar), (12, 13, 18))
    sheet.paste(a, (0, bar))
    sheet.paste(b, (w + 12, bar))
    d = ImageDraw.Draw(sheet)
    d.rectangle([0, 0, w, bar], fill=(40, 22, 22))
    d.rectangle([w + 12, 0, w * 2 + 12, bar], fill=(20, 42, 30))
    d.text((14, 8), "BEFORE  -  v10", fill=(255, 190, 185), font=font)
    d.text((w + 26, 8), "AFTER  -  v11 graphics pass", fill=(170, 255, 200), font=font)
    d.line([(w + 6, 0), (w + 6, h + bar)], fill=(200, 200, 220), width=2)
    out = os.path.join(OUT, out_name + ".png")
    sheet.save(out)
    print("[cmp]", out, sheet.size)
print("=== COMPARE DONE ===")
