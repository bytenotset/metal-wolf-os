#!/usr/bin/env python3
"""Lädt die Quelltexte zu einem gebauten ISO und packt sie in Archive unter 2 GB (Grenze von GitHub Releases).
Die GPL verlangt, dass es den Quelltext am selben Ort gibt wie das fertige ISO. Nicht freie Pakete (Firmware, NVIDIA) haben keinen.
Aufruf: quelltexte.py quellpakete.txt ZIELORDNER [--nur-zeigen]"""
import concurrent.futures as cf, hashlib, lzma, os, re, sys, tarfile, time, urllib.parse, urllib.request
here = os.path.dirname(os.path.abspath(__file__))
conf = dict(re.findall(r'^(\w+)="(.*?)"', open(f"{here}/os.conf").read(), re.M))
M, S, B, L = (conf[k] for k in ("MIRROR", "SECURITY", "BASE_SUITE", "LEGACY_SUITE"))
MAX = 1900 * 2**20
def get(u, n=4):
    for i in range(n):
        try: return urllib.request.urlopen(u, timeout=120).read()
        except Exception as e:
            if getattr(e, "code", 0) == 404 or i == n - 1: raise
            time.sleep(5 * 2**i)
want = {tuple(l.split()) for l in open(sys.argv[1]) if l.strip()}
have, frei = {}, set()
for base, suite in [(M, B), (M, f"{B}-updates"), (S, f"{B}-security"), (M, L)]:
    for comp in ("main", "contrib", "non-free", "non-free-firmware"):
        for st in lzma.decompress(get(f"{base}/dists/{suite}/{comp}/source/Sources.xz")).decode().split("\n\n"):
            f = dict(re.findall(r"^([\w-]+):[ \n]?((?:.*)(?:\n .*)*)", st, re.M))
            k = (f.get("Package"), f.get("Version"))
            if k not in want: continue
            if comp.startswith("non-free"): frei.add(k); continue
            have.setdefault(k, [(f"{base}/{f['Directory'].strip()}/{n}", h, int(s)) for h, s, n in
                                (x.split() for x in f["Checksums-Sha256"].strip().splitlines())])
fehlt = sorted(want - have.keys() - frei)
for p, v in fehlt:  # inzwischen abgelöste Fassungen liegen im Debian-Archiv snapshot.debian.org
    if "--nur-zeigen" in sys.argv: print("nur bei snapshot.debian.org:", p, v); continue
    import json
    q = f"https://snapshot.debian.org/mr/package/{p}/{urllib.parse.quote(v)}/srcfiles?fileinfo=1"
    info = json.loads(get(q))["fileinfo"]
    have[(p, v)] = [(f"https://snapshot.debian.org/file/{h}", h, i[0]["size"], i[0]["name"]) for h, i in info.items()]
files = {}
for k, l in have.items():
    for u, h, s, *n in l: files[n[0] if n else u.rsplit("/", 1)[1]] = (u, h, s)
pnt = re.search(r"PocketNT-([0-9.]+)-", open(f"{here}/pocketnt/SHA256SUMS").read())[1]
print(f"{len(want)} Quellpakete, davon {len(frei)} nicht frei; {len(files)} Dateien, {sum(f[2] for f in files.values())/1e9:.1f} GB")
if "--nur-zeigen" in sys.argv: sys.exit()
out = sys.argv[2]; os.makedirs(f"{out}/roh", exist_ok=True)
def lade(n):
    u, h, s = files[n]; d = get(u)
    if len(d) != s or hashlib.new("sha1" if len(h) == 40 else "sha256", d).hexdigest() != h: raise SystemExit(f"Prüfsumme falsch: {n}")
    open(f"{out}/roh/{n}", "wb").write(d)
with cf.ThreadPoolExecutor(6) as ex: list(ex.map(lade, files))
n = f"PocketNT-{pnt}-quelltext.tar.gz"; d = get(f"https://github.com/everettjf/PocketNT/archive/refs/tags/v{pnt}.tar.gz")
open(f"{out}/roh/{n}", "wb").write(d); files[n] = ("", "", len(d))
nr, voll, tar = 0, MAX, None
for n in sorted(files):
    if voll + files[n][2] + 2048 > MAX:
        if tar: tar.close()
        nr += 1; voll = 0; tar = tarfile.open(f"{out}/{conf['OS_ID']}-{conf['OS_VERSION']}-quelltexte-{nr}.tar", "w")
    tar.add(f"{out}/roh/{n}", n); voll += files[n][2] + 2048; os.remove(f"{out}/roh/{n}")
tar.close(); os.rmdir(f"{out}/roh")
