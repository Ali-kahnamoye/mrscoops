"""Cut character turnarounds from the reference sheets into RGBA sprite views (v2).

Segmentation: colour distance from the grey backdrop (median border colour),
thin guide lines removed by erosion, largest connected component per view,
hole filling, soft alpha edge.
"""
import os, json
import numpy as np
from PIL import Image, ImageFilter
from collections import deque

SRC = r"G:\mrscoops\docs\gemini_refs"
OUT = r"G:\mrscoops\project\assets\sprites"
PREV = r"C:\ProgramData\hermes\tmp\scoops_shots"
os.makedirs(OUT, exist_ok=True)
os.makedirs(PREV, exist_ok=True)

SHEETS = {"scoops": "ref_1.png", "volt": "ref_3.png", "cryo": "ref_4.png", "echo": "ref_5.png", "cocoa": "ref_6.png"}

def label_components(mask):
    H, W = mask.shape
    lab = np.zeros((H, W), np.int32)
    sizes = {}
    cur = 0
    for y in range(H):
        for x in range(W):
            if mask[y, x] and lab[y, x] == 0:
                cur += 1
                q = deque([(y, x)])
                lab[y, x] = cur
                n = 0
                while q:
                    cy, cx = q.popleft()
                    n += 1
                    if cy > 0 and mask[cy-1, cx] and lab[cy-1, cx] == 0:
                        lab[cy-1, cx] = cur; q.append((cy-1, cx))
                    if cy < H-1 and mask[cy+1, cx] and lab[cy+1, cx] == 0:
                        lab[cy+1, cx] = cur; q.append((cy+1, cx))
                    if cx > 0 and mask[cy, cx-1] and lab[cy, cx-1] == 0:
                        lab[cy, cx-1] = cur; q.append((cy, cx-1))
                    if cx < W-1 and mask[cy, cx+1] and lab[cy, cx+1] == 0:
                        lab[cy, cx+1] = cur; q.append((cy, cx+1))
                sizes[cur] = n
    return lab, sizes

def erode(m, r=1):
    out = m.copy()
    for _ in range(r):
        p = np.pad(out, 1, mode="constant", constant_values=False)
        out = p[1:-1, 1:-1] & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return out

def dilate(m, r=1):
    out = m.copy()
    for _ in range(r):
        p = np.pad(out, 1, mode="constant", constant_values=False)
        out = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return out

def fill_holes(m):
    """fill False regions not connected to border."""
    H, W = m.shape
    inv = ~m
    seen = np.zeros((H, W), bool)
    q = deque()
    for x in range(W):
        for y in (0, H-1):
            if inv[y, x] and not seen[y, x]: seen[y, x] = True; q.append((y, x))
    for y in range(H):
        for x in (0, W-1):
            if inv[y, x] and not seen[y, x]: seen[y, x] = True; q.append((y, x))
    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy-1, cx), (cy+1, cx), (cy, cx-1), (cy, cx+1)):
            if 0 <= ny < H and 0 <= nx < W and inv[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    return ~seen | m

def process(name, fn):
    im = Image.open(os.path.join(SRC, fn)).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    H, W = a.shape[:2]
    # border median = backdrop colour
    ring = np.concatenate([a[0:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, 0:8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
    bg = np.median(ring, axis=0)
    d = np.sqrt(((a - bg) ** 2).sum(axis=2))
    sat = a.max(axis=2) - a.min(axis=2)
    cand = d > 34.0
    core = erode(cand, 2)   # kill thin guide lines / text ticks
    # --- views = the 4 largest connected components, ordered left to right ---
    labs0, szs0 = label_components(core)
    # collect figure candidates; split blobs where two views touch (wide aspect)
    comps = []
    for cid, sz in szs0.items():
        if sz < 8000:
            continue
        mm = labs0 == cid
        ys, xs = np.where(mm)
        asp = (xs.max() - xs.min() + 1) / max(1, (ys.max() - ys.min() + 1))
        if asp > 1.25:
            continue  # ground shadow band / ruler strip
        if asp > 0.68:
            colc = mm.sum(axis=0)
            x0, x1 = xs.min(), xs.max()
            w = x1 - x0 + 1
            lo, hi = x0 + int(w * 0.32), x0 + int(w * 0.68)
            xc = lo + int(colc[lo:hi].argmin())
            mm2 = mm.copy()
            mm2[:, max(0, xc - 2):xc + 3] = False
            l2, s2 = label_components(mm2)
            parts = sorted(s2.items(), key=lambda kv: -kv[1])[:2]
            for pc, ps in parts:
                if ps > sz * 0.25:
                    comps.append(l2 == pc)
            continue
        comps.append(mm)
    comps = sorted(comps, key=lambda m: -int(m.sum()))[:4]
    views = []
    order = []
    for mm in comps:
        ys, xs = np.where(mm)
        order.append((float(xs.mean()), mm))
    order.sort(key=lambda p: p[0])
    for i, (_, mm) in enumerate(order):
        keep = mm
        keep = dilate(keep, 2)          # undo the 2px erosion
        keep = erode(keep, 2)           # small closing: fills tiny specks only (no big holes)
        ys, xs = np.where(keep)
        if len(ys) == 0: continue
        y0, y1 = ys.min(), ys.max() + 1
        bx0, bx1 = xs.min(), xs.max() + 1
        crop = a[y0:y1, bx0:bx1].astype(np.uint8)
        m = keep[y0:y1, bx0:bx1]
        # soft alpha: blur the mask a bit
        mask_img = Image.fromarray((m * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(1.2))
        alpha = np.array(mask_img)
        alpha[m] = 255  # keep interior solid
        rgba = np.dstack([crop, alpha])
        img = Image.fromarray(rgba, "RGBA")
        h = 512; w = max(1, int(img.width * h / img.height))
        img = img.resize((w, h), Image.LANCZOS)
        outname = f"{name}_{i}.png"
        img.save(os.path.join(OUT, outname))
        views.append({"idx": i, "file": outname, "w": w, "h": h, "src_box": [int(bx0), int(y0), int(bx1), int(y1)]})
    return views

if __name__ == "__main__":
    manifest = {}
    for name, fn in SHEETS.items():
        views = process(name, fn)
        manifest[name] = views
        print(name, fn, "->", len(views), "views:", [(v["w"], v["h"]) for v in views])
    with open(os.path.join(OUT, "views.json"), "w") as f:
        json.dump(manifest, f, indent=1)
    rows = []
    for name in SHEETS:
        ims = [Image.open(os.path.join(OUT, v["file"])) for v in manifest[name]]
        Wd = sum(i.width for i in ims) + 12 * (len(ims) + 1)
        row = Image.new("RGB", (Wd, 530), (255, 0, 255))
        x = 12
        for im in ims:
            row.paste(im, (x, 9), im)
            x += im.width + 12
        rows.append(row)
    maxW = max(r.width for r in rows)
    sheet = Image.new("RGB", (maxW, 530 * len(rows)), (40, 40, 40))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * 530))
    sheet.save(os.path.join(PREV, "cutouts_preview.png"))
    rh = 530
    for i, r in enumerate(rows):
        c = r.resize((min(maxW // 2, 300), 265))
        c.save(os.path.join(PREV, f"cutrow_{i+1}.png"))
    print("preview done")
