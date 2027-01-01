#!/usr/bin/env python3
"""Sammelt die Lizenztexte aller Bibliotheken, die in den Olo-Programmen stecken (MIT, Apache, BSD und MPL verlangen das).
Aufruf: lizenzen.py OLO-QUELLTEXT "programm1 programm2 ..." > LIZENZEN.txt"""
import json, os, re, subprocess, sys
src, want = os.path.abspath(sys.argv[1]), sys.argv[2].split()
m = json.loads(subprocess.run(["cargo", "metadata", "--locked", "--format-version", "1", "--filter-platform", "x86_64-unknown-linux-gnu"],
                              cwd=src, check=True, stdout=subprocess.PIPE).stdout)
pk = {p["id"]: p for p in m["packages"]}; deps = {n["id"]: n["deps"] for n in m["resolve"]["nodes"]}
todo = [i for i in m["workspace_members"] if pk[i]["name"] in want]
if len(todo) != len(set(want)): sys.exit("Programme fehlen: " + " ".join(set(want) - {pk[i]["name"] for i in todo}))
seen = set(todo)
while todo:
    for d in deps[todo.pop()]:
        if d["pkg"] not in seen and any(k["kind"] is None for k in d["dep_kinds"]): seen.add(d["pkg"]); todo.append(d["pkg"])
name = re.compile(r"(licen[sc]e|copying|copyright|notice|unlicense|patents)([-._].*)?$", re.I)
def texte(d):
    for r, ds, fs in os.walk(d):
        ds[:] = sorted(x for x in ds if x not in (".git", "target", "node_modules"))
        for f in sorted(fs):
            p = os.path.join(r, f)
            if name.match(f) and not f.endswith((".rs", ".py", ".html", ".json", ".toml")) and os.path.getsize(p) < 300000:
                yield open(p, encoding="utf-8", errors="replace").read().strip()
nr, liste = {}, []
for p in sorted((pk[i] for i in seen), key=lambda p: (p["name"], p["version"])):
    d = os.path.dirname(p["manifest_path"]); n = []
    for t in texte(d): n.append(nr.setdefault(t, len(nr) + 1))
    q = f"https://crates.io/crates/{p['name']}/{p['version']}" if p["source"] and "crates.io" in p["source"] else p["repository"] or "Teil von Olo"
    liste.append(f"{p['name']} {p['version']} | {p['license'] or 'siehe Text'} | {', '.join(p['authors']) or '-'} | {q}"
                 + (f" | Text {', '.join(map(str, sorted(set(n))))}" if n else ""))
print("Olo enthält diese Bibliotheken. Spalten: Name, Lizenz, Urheber, Quelltext, Nummer des Lizenztexts unten.\n"
      "Bibliotheken unter MPL-2.0 sind unverändert, ihr Quelltext liegt unter der angegebenen Adresse.\n")
print("\n".join(liste))
for t, n in nr.items(): print(f"\n{'=' * 30} Text {n} {'=' * 30}\n{t}")
