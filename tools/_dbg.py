
import numpy as np
from PIL import Image
import importlib.util
spec = importlib.util.spec_from_file_location("cut", r"G:\mrscoops\tools\cutouts.py")
cut = importlib.util.module_from_spec(spec); spec.loader.exec_module(cut)

for fn in ["ref_1.png","ref_3.png","ref_4.png","ref_5.png","ref_6.png"]:
    im = Image.open(r"G:\mrscoops\docs\gemini_refs"+"\\"+fn).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    ring = np.concatenate([a[0:8].reshape(-1,3), a[-8:].reshape(-1,3), a[:,0:8].reshape(-1,3), a[:,-8:].reshape(-1,3)])
    bg = np.median(ring, axis=0)
    d = np.sqrt(((a-bg)**2).sum(axis=2))
    cand = d > 34.0
    out=[]
    for r in (2,3,4):
        core = cut.erode(cand, r)
        labs, szs = cut.label_components(core)
        big = [(c,s) for c,s in szs.items() if s>10000]
        big.sort(key=lambda kv:-kv[1])
        asp=[]
        for c,s in big[:6]:
            ys, xs = np.where(labs==c)
            asp.append((s, round((xs.max()-xs.min()+1)/(ys.max()-ys.min()+1),2), int(xs.mean())))
        out.append((r, asp))
    print("==", fn)
    for r, asp in out: print("  r",r, asp)
