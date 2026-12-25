"""publish_github.py - sync the current project to the public GitHub repo and cut a release.

Usage:
  python tools/publish_github.py --version v15.0.0 --notes "what changed" [--exe out/MrScoops.exe]

Steps: mirror project/ + tools/ + docs into the gh working copy (G:/mrscoops-v12/gh/mrscoops),
commit, push, tag, create a GitHub release with the Windows zip.
Requires: gh logged in (Ali-kahnamoye) and git credential helper pointing at gh.exe.
English-only content rule applies (no Persian files in the repo).
"""
import argparse, os, shutil, subprocess, sys, zipfile

V = r"G:\mrscoops-v12"
GH = os.path.join(V, "gh", "mrscoops")

def run(cmd, cwd=GH):
    print(">", " ".join(cmd))
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    print(r.stdout[-800:], r.stderr[-400:])
    if r.returncode != 0:
        sys.exit("failed: " + " ".join(cmd))
    return r

ap = argparse.ArgumentParser()
ap.add_argument("--version", required=True)
ap.add_argument("--notes", default="")
ap.add_argument("--exe", default=os.path.join(V, "out", "MrScoops.exe"))
a = ap.parse_args()

# 1) mirror project + tools + screenshots
for sub, ig in [("project", (".godot", "*.tmp")), ("tools", ("__pycache__", "*.pyc"))]:
    dst = os.path.join(GH, sub)
    if os.path.isdir(dst): shutil.rmtree(dst)
    shutil.copytree(os.path.join(V, sub), dst, ignore=shutil.ignore_patterns(*ig))
os.makedirs(os.path.join(GH, "docs", "screenshots"), exist_ok=True)
for f in os.listdir(os.path.join(V, "out", "screens_v14" if os.path.isdir(os.path.join(V, "out", "screens_v14")) else "screens_v13")):
    pass
# 2) commit + push
run(["git", "add", "-A"])
st = subprocess.run(["git", "status", "--porcelain"], cwd=GH, capture_output=True, text=True).stdout.strip()
if st:
    run(["git", "-c", "user.name=Ali-kahnamoye", "-c", "user.email=alikmsa2@gmail.com", "commit", "-m", a.version + ": " + (a.notes or "update")])
run(["git", "push"])
run(["git", "tag", a.version])
run(["git", "push", "origin", a.version])
# 3) zip the exe + release
z = os.path.join(V, "out", "MrScoops-%s-win64.zip" % a.version)
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(a.exe, "MrScoops.exe")
    zf.writestr("README.txt", "MR. SCOOPS: THE LAST SCOOP %s\nRun MrScoops.exe. Source: https://github.com/Ali-kahnamoye/mrscoops\n" % a.version)
run(["gh", "release", "create", a.version, z, os.path.join(GH, "docs", "factory_render.png"), "--title", "Mr. Scoops " + a.version, "--notes", a.notes or a.version])
print("published", a.version)
