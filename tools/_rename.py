
import json, os, shutil
OUT = r"G:\mrscoops\project\assets\sprites"
man = json.load(open(os.path.join(OUT, "views.json")))
ORDER = {
 "scoops": ["front","side","back","tq"],
 "volt":   ["front","tq","side","back"],
 "cryo":   ["front","side","back","tq"],
 "echo":   ["front","side","back","tq"],
 "cocoa":  ["front","tq","side","back"],
}
out2 = {}
for name, views in man.items():
    out2[name] = {}
    for v, label in zip(views, ORDER[name]):
        src = os.path.join(OUT, v["file"])
        dst = os.path.join(OUT, f"{name}_{label}.png")
        shutil.copyfile(src, dst)
        out2[name][label] = f"{name}_{label}.png"
json.dump(out2, open(os.path.join(OUT, "sprites.json"), "w"), indent=1)
print("ok", json.dumps(out2)[:300])
print(sorted(f for f in os.listdir(OUT) if f.endswith(".png"))[:40])
