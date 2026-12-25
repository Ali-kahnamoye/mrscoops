"""make_intro.py — builds the Mr. Scoops story intro video (1280x720, 30 fps).

Outputs: out/intro_story.mp4 (H.264 + AAC), out/intro_story.ogv (Theora + Vorbis for Godot),
         out/intro_audio.wav (ffmpeg-synthesised bed).
Frames are composited with PIL (Ken Burns zoom + fades + text overlays) and piped to ffmpeg.
Run:  python tools/make_intro.py   (needs Pillow + ffmpeg in PATH)
"""
import os, subprocess, math, sys
from PIL import Image, ImageDraw, ImageFont, ImageEnhance, ImageFilter

V = r"G:\mrscoops-v12"
OUT = os.path.join(V, "out")
PROJ = os.path.join(V, "project")
SHOTS = os.path.join(OUT, "screens_v15")
W, H, FPS = 1280, 720, 20
FONTS = r"C:\Windows\Fonts"

def F(size, kind="head"):
    name = {"head": "bahnschrift.ttf", "impact": "impact.ttf", "body": "segoeui.ttf", "mono": "consola.ttf", "bold": "arialbd.ttf"}[kind]
    try:
        return ImageFont.truetype(os.path.join(FONTS, name), size)
    except Exception:
        return ImageFont.load_default()

CREAM = (255, 236, 200); AMBER = (255, 196, 96); RED = (232, 70, 60); BLUE = (150, 200, 245)
WHITE = (238, 240, 246); MUTED = (150, 160, 178); GREEN = (150, 235, 170)

def wrap(draw, text, font, maxw):
    words = text.split(); lines = []; cur = ""
    for w in words:
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=font) <= maxw:
            cur = t
        else:
            if cur: lines.append(cur)
            cur = w
    if cur: lines.append(cur)
    return lines

def bottom_grad(alpha0=0, alpha1=225, y0=330):
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for y in range(y0, H):
        a = int(alpha0 + (alpha1 - alpha0) * ((y - y0) / (H - y0)) ** 1.35)
        d.line([(0, y), (W, y)], fill=(4, 5, 8, a))
    return ov

def overlay(kicker, title, body, footnote=None, title_color=CREAM, kicker_color=AMBER, body_color=WHITE, title_size=66):
    ov = bottom_grad()
    d = ImageDraw.Draw(ov)
    x = 72; y = 400
    if kicker:
        fk = F(24, "mono")
        d.text((x, y), kicker.upper(), font=fk, fill=kicker_color)
        y += 40
    if title:
        ft = F(title_size, "head")
        for ln in wrap(d, title, ft, W - 2 * x):
            d.text((x, y), ln, font=ft, fill=title_color)
            y += title_size + 8
        y += 6
    fb = F(29, "body")
    for b in body:
        col = body_color
        if isinstance(b, tuple): b, col = b
        for ln in wrap(d, b, fb, W - 2 * x):
            d.text((x, y), ln, font=fb, fill=col)
            y += 40
        y += 6
    if footnote:
        ff = F(18, "mono")
        d.text((x, H - 42), footnote, font=ff, fill=MUTED)
    return ov

def character_card():
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 20))
    d = ImageDraw.Draw(ov)
    ov2 = bottom_grad(60, 235, 120); ov.alpha_composite(ov2); d = ImageDraw.Draw(ov)
    d.text((72, 70), "TONIGHT — A NEW CREW GOES IN", font=F(26, "mono"), fill=AMBER)
    d.text((72, 110), "FOUR SPECIALISTS. ONE SHIFT.", font=F(56, "head"), fill=CREAM)
    crew = [("volt", "VOLT-TECH", "Decoy Clone", (120, 200, 255)), ("cryo", "CRYO-SEER", "Spirit Blade", (170, 230, 255)),
            ("echo", "ECHO-SCOUT", "Ghost Veil", (190, 160, 255)), ("cocoa", "COCOA-MEDIC", "Alarm Clock", (255, 180, 130))]
    tw = 270; th = 300; gap = 24; x0 = (W - (4 * tw + 3 * gap)) // 2; y0 = 215
    for i, (cid, name, ability, col) in enumerate(crew):
        x = x0 + i * (tw + gap)
        d.rounded_rectangle([x, y0, x + tw, y0 + th], radius=14, fill=(16, 18, 24, 235), outline=(60, 66, 82, 255), width=2)
        pp = os.path.join(PROJ, "assets", "portraits", cid + ".png")
        if os.path.exists(pp):
            im = Image.open(pp).convert("RGBA").resize((200, 200), Image.LANCZOS)
            ov.paste(im, (x + (tw - 200) // 2, y0 + 16), im)
        d = ImageDraw.Draw(ov)
        d.rectangle([x + 24, y0 + 226, x + tw - 24, y0 + 229], fill=col)
        d.text((x + 22, y0 + 238), name, font=F(30, "head"), fill=CREAM)
        d.text((x + 22, y0 + 272), "Q — " + ability, font=F(20, "mono"), fill=col)
    d.text((72, H - 44), "1-4 PLAYERS  ·  LAN CO-OP", font=F(20, "mono"), fill=MUTED)
    return ov

def plan_card():
    ov = bottom_grad(40, 235, 90)
    d = ImageDraw.Draw(ov)
    d.text((72, 60), "THE PLAN", font=F(26, "mono"), fill=AMBER)
    d.text((72, 96), "MAKE THE PLANT RUN AGAIN — AND END HIM", font=F(46, "head"), fill=CREAM)
    steps = [("1", "Find the CHILLBITE formula book", "STORAGE"),
             ("2", "Gather SPECIAL MILK · THICK CHOCOLATE · COOLING CORE", "STORAGE · PANTRY · COOLER"),
             ("3", "Restart the line: pipes · fuse · MAIN POWER · cooling unit", ""),
             ("4", "Set the machine to STANDBY", "PRODUCTION HALL"),
             ("5", "Open the intake HATCH → ring the ice-cream BELL → pull the LEVER", "PRODUCTION HALL")]
    y = 178; fs = F(27, "body"); fn = F(21, "mono")
    for num, txt, where in steps:
        d.ellipse([72, y + 2, 112, y + 42], outline=AMBER, width=3)
        d.text((86, y + 6), num, font=F(26, "head"), fill=AMBER)
        d.text((130, y), txt, font=fs, fill=WHITE)
        if where:
            d.text((130, y + 34), where, font=fn, fill=MUTED)
            y += 74
        else:
            y += 46
    d.line([(130, y + 6), (W - 72, y + 6)], fill=(90, 70, 50, 255), width=2)
    d.text((130, y + 18), "LURE MR. SCOOPS INTO THE HOPPER.", font=F(40, "head"), fill=RED)
    d.text((130, y + 70), "The hatch and bell only work while he is close — and hungry.", font=fs, fill=WHITE)
    return ov

# ---------------------------------------------------------------- slide list
def build_slides():
    R = os.path.join(PROJ, "docs")  # not used
    fr = os.path.join(OUT, "factory_render.png")
    S = []
    S.append(dict(bg=fr, dim=0.62, zoom=1.06, dur=7.0, ov=overlay(
        "CHILLBITE ICE CREAM CO. — EMPLOYEE ORIENTATION TAPE 1987",
        "One scoop. One smile. Every day.",
        ["ROUTE 9, MILLBROOK. The plant that fed the whole town —",
         "and MR. SCOOPS, the mascot who met every kid at the gate."], "PROPERTY OF CHILLBITE — DO NOT DUPLICATE")))
    S.append(dict(bg=os.path.join(SHOTS, "04_scoops_closeup.png"), dim=0.82, zoom=1.07, dur=7.0, ov=overlay(
        "FOR THIRTY YEARS",
        "He walked the floor. He waved at the kids.",
        ["Every night the line ran clean, the freezers sang,",
         "and Mr. Scoops closed the shift with a smile."])))
    S.append(dict(bg=os.path.join(SHOTS, "03b_third_person.png"), dim=0.72, zoom=1.06, dur=8.0, ov=overlay(
        "NIGHT SHIFT — BATCH 13 · “THE LAST SCOOP”",
        "The crew clocked out at 22:00.",
        ["The line never stopped.", "Something new was in the mix — something that learned."])))
    S.append(dict(bg=os.path.join(SHOTS, "10_qc_alarm.png"), dim=0.78, zoom=1.08, dur=8.0, ov=overlay(
        "03:12 — THE FREEZERS WENT SILENT",
        "By morning the plant was empty.",
        ["The morning crew never arrived. Their cars were still in the lot.",
         "And Mr. Scoops was still walking the floor — looking for the next one."], title_color=(255, 150, 130))))
    S.append(dict(bg=fr, dim=0.55, zoom=1.05, dur=6.0, ov=overlay(
        "NOBODY RANG THE BELL",
        "Nobody pulled the lever.",
        ["CHILLBITE shut its gates for good — twelve years ago.",
         "The town moved on. The plant did not."], title_color=(230, 200, 170))))
    S.append(dict(bg=None, dim=1.0, zoom=1.0, dur=8.0, ov=character_card()))
    S.append(dict(bg=os.path.join(SHOTS, "05_ending_complete.png"), dim=0.50, zoom=1.05, dur=11.0, ov=plan_card()))
    S.append(dict(bg=os.path.join(SHOTS, "03b_third_person.png"), dim=0.62, zoom=1.07, dur=7.0, ov=overlay(
        "THE RULES",
        "He hears footsteps. He follows noise.",
        ["Walk quiet. Crouch to move silent. Sprint only when it is already too late.",
         "Lures work. The Spirit Blade stuns him — once. The bell wakes the whole hall."],
        title_color=(255, 210, 170))))
    S.append(dict(bg=os.path.join(SHOTS, "00_safe_room.png"), dim=0.80, zoom=1.05, dur=7.0, ov=overlay(
        "YOU START AT THE LOADING DOCK — OUTSIDE THE PLANT",
        "He cannot reach you out there.",
        ["Nothing works from the safe room. The red gate is the point of no return —",
         "open it [E] when you are ready. That is when the shift begins… and he starts listening."],
        title_color=(190, 230, 255))))
    S.append(dict(bg=None, dim=1.0, zoom=1.0, dur=6.0, ov=None))
    return S

def end_card():
    ov = Image.new("RGBA", (W, H), (4, 5, 8, 255))
    d = ImageDraw.Draw(ov)
    d.rectangle([0, 0, W, 8], fill=RED); d.rectangle([0, H - 8, W, H], fill=RED)
    t1 = "MR. SCOOPS"; f1 = F(140, "impact")
    w1 = d.textlength(t1, font=f1); d.text(((W - w1) / 2, 220), t1, font=f1, fill=CREAM)
    t2 = "THE LAST SCOOP"; f2 = F(46, "head")
    w2 = d.textlength(t2, font=f2); d.text(((W - w2) / 2, 385), t2, font=f2, fill=RED)
    t3 = "GOOD LUCK ON YOUR SHIFT."; f3 = F(24, "mono")
    w3 = d.textlength(t3, font=f3); d.text(((W - w3) / 2, 480), t3, font=f3, fill=MUTED)
    return ov

def make_audio(total):
    wav = os.path.join(OUT, "intro_audio.wav")
    fc = (
        "[0:a]volume=0.32,tremolo=f=0.12:d=0.55[a0];"
        "[1:a]volume=0.17,tremolo=f=0.1:d=0.6[a1];"
        "[2:a]lowpass=f=240,volume=0.55,tremolo=f=0.1:d=0.6[a2];"
        "[3:a]volume=0.42,tremolo=f=0.92:d=0.88,lowpass=f=170[a3];"
        "[a0][a1][a2][a3]amix=inputs=4:normalize=0,volume=0.85,afade=t=in:st=0:d=2.5,"
        f"afade=t=out:st={total - 4.5:.1f}:d=4.2[m];"
        "[4:a]volume=0.35,aecho=0.8:0.75:70|210:0.45|0.25,adelay=35500|35500[b];"
        "[5:a]volume=0.30,aecho=0.8:0.75:70|210:0.45|0.25,adelay=64000|64000[c];"
        "[m][b][c]amix=inputs=3:normalize=0,alimiter=limit=0.92[out]"
    )
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
           "-f", "lavfi", "-i", f"sine=frequency=47:duration={total}:sample_rate=48000",
           "-f", "lavfi", "-i", f"sine=frequency=70.5:duration={total}:sample_rate=48000",
           "-f", "lavfi", "-i", f"anoisesrc=color=brown:amplitude=0.35:duration={total}:sample_rate=48000:seed=7",
           "-f", "lavfi", "-i", f"sine=frequency=52:duration={total}:sample_rate=48000",
           "-f", "lavfi", "-i", "sine=frequency=740:duration=1.4:sample_rate=48000",
           "-f", "lavfi", "-i", "sine=frequency=660:duration=1.6:sample_rate=48000",
           "-filter_complex", fc, "-map", "[out]", "-ac", "2", "-ar", "48000", wav]
    r = subprocess.run(cmd, capture_output=True)
    if r.returncode != 0:
        print("AUDIO FAILED", r.stderr.decode()[:500]); return None
    return wav

def main():
    slides = build_slides()
    total = sum(s["dur"] for s in slides)
    end_ov = end_card()
    print(f"intro: {len(slides)} slides, {total:.1f} s")
    audio = make_audio(total)
    mp4 = os.path.join(OUT, "intro_story.mp4")
    ff = subprocess.Popen(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
                           "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "pipe:0",
                           "-i", audio, "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p",
                           "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", mp4],
                          stdin=subprocess.PIPE)
    nframes = int(total * FPS)
    BLK = Image.new("RGB", (W, H), (4, 5, 8))
    for s in slides:
        if s["bg"]:
            im = Image.open(s["bg"]).convert("RGB")
            s["im"] = im.resize((W, H), Image.LANCZOS)
        else:
            s["im"] = None
        ov = s["ov"]
        if ov is None:
            s["ov_rgb"] = None; s["ov_a"] = None
        else:
            s["ov_rgb"] = ov.convert("RGB"); s["ov_a"] = ov.split()[3]
    end_rgb = None; end_a = None
    t = 0
    for idx, s in enumerate(slides):
        n = int(s["dur"] * FPS)
        last = (idx == len(slides) - 1)
        if last:
            end_rgb = Image.alpha_composite(Image.new("RGBA", (W, H), (4, 5, 8, 255)), end_ov)
            end_a = end_rgb.split()[3]; end_rgb = end_rgb.convert("RGB")
        for i in range(n):
            u = i / max(n - 1, 1)
            if s["im"] is not None:
                z = 1.0 + (s["zoom"] - 1.0) * u
                cw, ch = int(W / z), int(H / z)
                x0 = (W - cw) // 2; y0 = int((H - ch) * (0.42 + 0.16 * u))
                fr_ = s["im"].crop((x0, y0, x0 + cw, y0 + ch)).resize((W, H), Image.BILINEAR)
                if s["dim"] != 1.0:
                    fr_ = ImageEnhance.Brightness(fr_).enhance(s["dim"])
            else:
                fr_ = BLK.copy()
            if s["ov_rgb"] is not None:
                fr_.paste(s["ov_rgb"], (0, 0), s["ov_a"])
            if last:
                fr_.paste(end_rgb, (0, 0), end_a)
            tt = i / FPS
            k = 1.0
            fi = 0.35; fo = 0.30
            if tt < fi: k = tt / fi
            if (s["dur"] - tt) < fo: k = min(k, max(0.0, (s["dur"] - tt) / fo))
            if k < 1.0:
                fr_ = Image.blend(BLK, fr_, max(0.0, k))
            ff.stdin.write(fr_.tobytes())
            t += 1
    ff.stdin.close()
    rc = ff.wait()
    print("mp4 rc", rc, os.path.getsize(mp4) // 1024, "KB", "frames", t)
    # Theora for Godot VideoStreamPlayer
    ogv = os.path.join(OUT, "intro_story.ogv")
    r = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", mp4,
                        "-c:v", "libtheora", "-qscale:v", "5", "-c:a", "libvorbis", "-q:a", "4", ogv], capture_output=True)
    print("ogv rc", r.returncode, os.path.getsize(ogv) // 1024 if os.path.exists(ogv) else -1, "KB", r.stderr.decode()[:300])

if __name__ == "__main__":
    main()
