"""Fetch only the Windows export template from the Godot .tpz using HTTP range requests."""
import io
import os
import sys
import time
import requests
import zipfile

URL = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
DEST = os.path.expandvars(r"%APPDATA%\Godot\export_templates\4.8.stable")


class RangeFile(io.RawIOBase):
    def __init__(self, url, sess):
        self.s = sess
        r = self.s.get(url, stream=True, allow_redirects=True, timeout=60)
        self.final = r.url
        cl = r.headers.get("Content-Length")
        self.size = int(cl) if cl else None
        r.close()
        self.pos = 0
        self.calls = 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def seek(self, o, w=0):
        if w == 0:
            self.pos = o
        elif w == 1:
            self.pos += o
        else:
            self.pos = self.size + o
        return self.pos

    def tell(self):
        return self.pos

    def readinto(self, b):
        data = self.read(len(b))
        n = len(data)
        b[:n] = data
        return n

    def read(self, n=-1):
        if n is None or n < 0:
            n = self.size - self.pos
        if n == 0 or self.pos >= self.size:
            return b""
        end = min(self.pos + n, self.size) - 1
        for attempt in range(5):
            try:
                r = self.s.get(self.final, headers={"Range": f"bytes={self.pos}-{end}"}, timeout=120)
                data = r.content
                self.pos += len(data)
                self.calls += 1
                return data
            except Exception as e:
                print("retry read:", e)
                time.sleep(3)
        raise IOError("range read failed")


def main():
    s = requests.Session()
    rf = RangeFile(URL, s)
    print("total size:", rf.size)
    zf = zipfile.ZipFile(io.BufferedReader(rf, buffer_size=1024 * 512))
    names = zf.namelist()
    print("entries:", len(names))
    targets = [n for n in names if "windows" in n.lower() and ("release" in n.lower() or "debug" in n.lower())]
    for n in targets:
        print("  candidate:", n, zf.getinfo(n).file_size // 1024 // 1024, "MB")

    os.makedirs(DEST, exist_ok=True)
    wanted = []
    for n in names:
        base = os.path.basename(n)
        if base in ("windows_release_x86_64.exe", "windows_debug_x86_64.exe", "version.txt"):
            wanted.append(n)
    print("wanted:", wanted)

    for n in wanted:
        base = os.path.basename(n)
        out = os.path.join(DEST, base)
        if os.path.exists(out) and os.path.getsize(out) == zf.getinfo(n).file_size:
            print("already have", base)
            continue
        t0 = time.time()
        with zf.open(n) as src, open(out, "wb") as dst:
            while True:
                chunk = src.read(1024 * 1024)
                if not chunk:
                    break
                dst.write(chunk)
        print("wrote", out, os.path.getsize(out), "bytes in %.1fs" % (time.time() - t0))

    # ensure version.txt exists
    vtxt = os.path.join(DEST, "version.txt")
    if not os.path.exists(vtxt):
        with open(vtxt, "w") as f:
            f.write("4.8.stable\n")
    print("DEST content:", os.listdir(DEST))
    print("DONE")


if __name__ == "__main__":
    main()
