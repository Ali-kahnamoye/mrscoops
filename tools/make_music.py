"""make_music.py — synthesises the villain-mode music loops (pure stdlib + ffmpeg).

Loops (22050 Hz WAV -> OGG Vorbis in project/assets/audio):
  mus_calm.ogg       28 s  patrol: Am-F-Dm-E pads, music-box bells, sub drone
  mus_suspicious.ogg 24 s  suspicious/search: tritone pad, ticking, low pulse
  mus_hunt.ogg       16 s  hunting: 150 BPM kick/hat/bass ostinato, dissonant stabs, riser
  mus_feast.ogg      20 s  feeding: Fm-Db pads, slow plucks, gulp sweeps

Run: python tools/make_music.py
"""
import math, random, wave, subprocess, os, struct

SR = 22050
OUT = r"G:\mrscoops-v12\project\assets\audio"
TMP = r"G:\mrscoops-v12\out"
TAU = math.pi * 2.0

def A(semi):            # semitones from A4 (440)
    return 440.0 * (2.0 ** (semi / 12.0))

def envelope(i, n, a=0.02, r=0.3):
    t = i / SR
    nt = n / SR
    e = 1.0
    if t < a:
        e = t / a
    if t > nt - r:
        e = min(e, max(0.0, (nt - t) / r))
    return e

class Buf:
    def __init__(self, dur):
        self.n = int(dur * SR)
        self.b = [0.0] * self.n
    def add(self, start, s, gain=1.0):
        i0 = int(start * SR)
        b = self.b; n = self.n
        for k in range(len(s)):
            j = i0 + k
            if 0 <= j < n:
                b[j] += s[k] * gain
    def write(self, path):
        peak = max(1e-6, max(abs(x) for x in self.b))
        sc = 0.86 / peak if peak > 0.86 else 1.0
        w = wave.open(path, "wb")
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        frames = bytearray()
        for x in self.b:
            v = int(max(-1.0, min(1.0, x * sc)) * 32000)
            frames += struct.pack("<hh", v, v)
        w.writeframes(bytes(frames)); w.close()

def pad(freq, dur, wob=0.15, harm=3):
    n = int(dur * SR); s = [0.0] * n
    ph = [0.0, 0.0, 0.0]
    det = [1.0, 1.006, 0.994]
    for i in range(n):
        t = i / SR
        v = 0.0
        for k in range(harm):
            ph[k] += freq * det[k] * (1.0 + 0.0015 * math.sin(TAU * 0.13 * t + k)) / SR
            p = ph[k] % 1.0
            v += math.sin(TAU * p) * (1.0 / (k + 1))
        trem = 1.0 - wob * (0.5 + 0.5 * math.sin(TAU * 0.11 * t + freq * 0.01))
        s[i] = v * trem * envelope(i, n, min(0.9, dur * 0.25), min(1.4, dur * 0.35)) / harm
    return s

def bell(freq, dur=1.8):
    n = int(dur * SR); s = [0.0] * n
    for i in range(n):
        t = i / SR
        e = math.exp(-t * 3.2)
        s[i] = (math.sin(TAU * freq * t) + 0.32 * math.sin(TAU * freq * 2.76 * t) * math.exp(-t * 5.0)) * e
    return s

def sawbass(freq, dur, drive=1.0, cutoff=0.22):
    n = int(dur * SR); s = [0.0] * n
    ph = 0.0; lp = 0.0
    for i in range(n):
        ph += freq / SR
        p = ph % 1.0
        raw = 2.0 * p - 1.0
        lp += cutoff * (raw - lp)          # one-pole lowpass
        s[i] = (lp * drive + math.sin(TAU * p) * 0.5) * envelope(i, n, 0.005, min(0.08, dur * 0.4))
    return s

def pluck(freq, dur=0.35):
    n = int(dur * SR); s = [0.0] * n
    ph = 0.0; lp = 0.0
    for i in range(n):
        t = i / SR
        ph += freq / SR
        raw = 2.0 * ((ph) % 1.0) - 1.0
        lp += 0.35 * (raw - lp)
        s[i] = lp * math.exp(-t * 7.0)
    return s

def kick(dur=0.22, f0=95.0, f1=38.0):
    n = int(dur * SR); s = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t * 22.0)
        ph += f / SR
        s[i] = math.sin(TAU * ph) * math.exp(-t * 11.0)
    return s

def hat(dur=0.05, seed=1):
    rng = random.Random(seed)
    n = int(dur * SR); s = [0.0] * n
    for i in range(n):
        t = i / SR
        s[i] = (rng.random() * 2.0 - 1.0) * math.exp(-t * 90.0)
    return s

def click(seed=2):
    rng = random.Random(seed)
    n = int(0.02 * SR); s = [0.0] * n
    for i in range(n):
        t = i / SR
        s[i] = (math.sin(TAU * 2300 * t) * 0.6 + (rng.random() - 0.5) * 0.4) * math.exp(-t * 220.0)
    return s

def stab(freqs, dur=0.5):
    n = int(dur * SR); s = [0.0] * n
    phs = [0.0] * len(freqs)
    lp = 0.0
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, f in enumerate(freqs):
            phs[k] += f / SR
            v += 2.0 * (phs[k] % 1.0) - 1.0
        lp += 0.30 * (v / len(freqs) - lp)
        s[i] = lp * math.exp(-t * 6.5)
    return s

def noise_riser(dur):
    rng = random.Random(9)
    n = int(dur * SR); s = [0.0] * n
    lp = 0.0
    for i in range(n):
        u = i / n
        lp += (0.02 + 0.5 * u) * ((rng.random() * 2.0 - 1.0) - lp)
        s[i] = lp * (u ** 2.2)
    return s

def gulp(dur=0.5):
    n = int(dur * SR); s = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = 70.0 * math.exp(-t * 3.5) + 26.0
        ph += f / SR
        s[i] = math.sin(TAU * ph) * math.exp(-t * 6.0) * envelope(i, n, 0.01, 0.12)
    return s

# ------------------------------------------------------------------ tracks
def make_calm():
    D = 28.0
    b = Buf(D)
    chords = [
        [-12, 7, 0, 3],     # Am: A2 E3 A3 C4  (semitones from A4: A2 = -24? careful)
    ]
    # semitone helper: A4=0; A2=-24, E3=-17, A3=-12, C4=-9, F2=-28, F3=-16, D3=-19, D4=-7, F4=-4, E2=-29, B2=-22, G#3=-13, C3=-21, D6=+14 etc.
    prog = [
        ([-24, -17, -12, -9], 0.0),      # Am
        ([-28, -21, -16, -9], 4.0),      # F
        ([-19, -12, -7, -4], 8.0),       # Dm
        ([-29, -22, -17, -13], 12.0),    # E
        ([-24, -17, -12, -9], 16.0),     # Am
        ([-28, -21, -16, -9], 20.0),     # F
        ([-19, -12, -7, -4], 24.0),      # Dm (ends on tension)
    ]
    for notes, t0 in prog:
        for k, s in enumerate(notes):
            b.add(t0, pad(A(s), 4.6, wob=0.22), 0.085 + 0.018 * (k == 0))
    # sub drone A1 (55 Hz) + E2
    for i in range(int(D / 7.0) + 1):
        b.add(i * 7.0, pad(55.0, 7.4, wob=0.05, harm=1), 0.10)
    # music-box bells from A minor pentatonic
    rng = random.Random(4)
    penta = [-12, -10, -8, -5, -3, 0, 2, 4, 7, 9]     # A C D E G A C D E G-ish (approx)
    t = 1.2
    while t < D - 1.5:
        s = rng.choice(penta) + 12
        b.add(t, bell(A(s)), 0.085)
        if rng.random() < 0.28:
            b.add(t + 0.16, bell(A(s + 3 if rng.random() < 0.5 else s - 2)), 0.05)
        t += rng.choice([0.8, 1.2, 1.6, 2.4])
    return b

def make_suspicious():
    D = 24.0
    b = Buf(D)
    # tritone drone (E + Bb) with wobble
    for t0 in range(0, int(D), 6):
        b.add(t0, pad(A(-17), 6.4, wob=0.35), 0.10)
        b.add(t0, pad(A(-11), 6.4, wob=0.35), 0.08)   # Bb3
        b.add(t0, pad(A(-29), 6.4, wob=0.1, harm=1), 0.10)  # E2 sub
    # ticking clock (1/3 s)
    t = 0.0; k = 0
    while t < D:
        b.add(t, click(k), 0.12 if k % 2 == 0 else 0.085)
        t += 0.3333; k += 1
    # low pulse every 2 s with growing strength then fading
    t = 0.0
    while t < D:
        g = 0.20 + 0.25 * (0.5 + 0.5 * math.sin(TAU * t / 12.0 - 1.2))
        b.add(t, kick(0.45, 70.0, 30.0), g)
        t += 2.0
    # sparse high warning notes
    for (tt, s) in [(3.0, 22), (9.5, 19), (15.0, 24), (20.5, 19)]:
        b.add(tt, bell(A(s), 2.2), 0.06)
    return b

def make_hunt():
    D = 16.0
    b = Buf(D)
    beat = 0.4                      # 150 BPM
    bars = int(D / (beat * 4))
    # drums
    for bar in range(bars):
        for q in range(4):
            t = bar * beat * 4 + q * beat
            b.add(t, kick(), 0.55)
            b.add(t + beat * 0.5, hat(q + bar), 0.10)
            b.add(t + beat * 0.25, hat(7 + q + bar), 0.05)
            b.add(t + beat * 0.75, hat(13 + q + bar), 0.05)
    # bass ostinato in 16ths (A1 with tritone jumps)
    pat = [0, 0, 0, 6, 0, 0, 1, 0, 0, 0, 0, 6, 0, 0, 3, 1]
    step = beat / 4
    n16 = int(D / step)
    for i in range(n16):
        s = -36 + pat[i % len(pat)]          # A1 = -36 semitones from A4 (55 Hz)
        b.add(i * step, sawbass(A(s), step * 0.95, drive=1.3), 0.42)
    # dissonant stabs every 2 bars
    for bar in range(2, bars, 2):
        t = bar * beat * 4
        b.add(t, stab([A(3), A(4)], 0.5), 0.16)      # C4 + C#4
        b.add(t + beat * 2, stab([A(9), A(10)], 0.45), 0.13)
    # sustained tension pad (A + Eb tritone)
    for t0 in range(0, int(D), 8):
        b.add(t0, pad(A(-12), 8.4, wob=0.4), 0.06)
        b.add(t0, pad(A(-6), 8.4, wob=0.4), 0.05)
    # risers into each 8 s boundary
    b.add(6.0, noise_riser(2.0), 0.20)
    b.add(14.0, noise_riser(2.0), 0.24)
    return b

def make_feast():
    D = 20.0
    b = Buf(D)
    prog = [
        ([-32, -16, -13, -9], 0.0),    # Fm: F2 Ab3 F4? (approx voicing)
        ([-30, -13, -9, -5], 5.0),     # Db
        ([-32, -16, -13, -9], 10.0),   # Fm
        ([-28, -15, -10, -6], 15.0),   # Ab/Eb flavour
    ]
    for notes, t0 in prog:
        for k, s in enumerate(notes):
            b.add(t0, pad(A(s), 5.4, wob=0.28), 0.085 + 0.02 * (k == 0))
    # sub
    for i in range(4):
        b.add(i * 5.0, pad(A(-36), 5.6, wob=0.06, harm=1), 0.14)   # F1-ish (A-relative)
    # slow satisfying plucks
    seq = [-16, -13, -9, -13, -16, -18, -13, -9]
    t = 0.6
    k = 0
    while t < D - 0.4:
        b.add(t, pluck(A(seq[k % len(seq)]), 0.5), 0.15)
        t += 0.55; k += 1
    # gulps
    for g in (2.2, 7.6, 13.1, 17.4):
        b.add(g, gulp(0.55), 0.30)
    return b

def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in [("mus_calm", make_calm), ("mus_suspicious", make_suspicious), ("mus_hunt", make_hunt), ("mus_feast", make_feast)]:
        buf = fn()
        wav = os.path.join(TMP, name + ".wav")
        buf.write(wav)
        ogg = os.path.join(OUT, name + ".ogg")
        r = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg], capture_output=True, text=True)
        print(name, round(buf.n / SR, 1), "s ->", r.returncode, os.path.getsize(ogg) // 1024, "KB", r.stderr[-120:])
        os.remove(wav)

if __name__ == "__main__":
    main()
