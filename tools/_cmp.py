
from PIL import Image, ImageDraw
import os
B = r"G:\mrscoops\out\screens_before_v7"; A = r"G:\mrscoops\out\screens"
O = r"C:\Users\nightmare`\Desktop\MrScoops\before_after"
os.makedirs(O, exist_ok=True)
names = {"03_spawn.png": "1_spawn_first_person.png", "03b_third_person.png": "2_third_person_corridor.png", "09_qc_eye.png": "3_qc_inspection.png"}
for n, out in names.items():
    b = Image.open(os.path.join(B, n)).convert("RGB").resize((640, 360))
    a = Image.open(os.path.join(A, n)).convert("RGB").resize((640, 360))
    c = Image.new("RGB", (640, 740), (16, 16, 16)); c.paste(b, (0, 10)); c.paste(a, (0, 380))
    d = ImageDraw.Draw(c); d.rectangle([0, 10, 70, 24], fill="black"); d.text((3, 12), "BEFORE", fill=(255, 230, 80))
    d.rectangle([0, 380, 70, 394], fill="black"); d.text((3, 382), "AFTER", fill=(120, 255, 120))
    c.save(os.path.join(O, out))
print("cmp saved", os.listdir(O))
