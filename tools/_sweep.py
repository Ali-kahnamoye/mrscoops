
import numpy as np
from PIL import Image

def flood_border(mask):
    from collections import deque
    H, W = mask.shape
    seen = np.zeros((H, W), bool); q = deque()
    for x in range(W):
        for y in (0, H-1):
            if mask[y,x] and not seen[y,x]: seen[y,x]=True; q.append((y,x))
    for y in range(H):
        for x in (0, W-1):
            if mask[y,x] and not seen[y,x]: seen[y,x]=True; q.append((y,x))
    while q:
        cy,cx=q.popleft()
        for ny,nx in ((cy-1,cx),(cy+1,cx),(cy,cx-1),(cy,cx+1)):
            if 0<=ny<H and 0<=nx<W and mask[ny,nx] and not seen[ny,nx]:
                seen[ny,nx]=True; q.append((ny,nx))
    return seen

SRC=r"G:\mrscoops\docs\gemini_refs"
for fn in ["ref_1.png","ref_3.png","ref_4.png","ref_5.png","ref_6.png"]:
    im = Image.open(SRC+"\\"+fn).convert("RGB")
    a = np.asarray(im).astype(np.int16)
    sat = a.max(axis=2)-a.min(axis=2); val = a.mean(axis=2)
    print("==", fn)
    for st, vt in [(28,148),(12,105),(10,110),(14,120),(8,120)]:
        paper = (sat<st)&(val>vt)
        out = flood_border(paper)
        fg = ~out
        n = fg.sum()
        susp = (fg & (sat<=14) & (val>150)).sum()
        print(f"  st={st:2d} vt={vt:3d} fg%={100*n/fg.size:5.2f} suspicious%={100*susp/max(n,1):5.2f}")
