#!/usr/bin/env python3
"""Leave unused Poly Haven assets out of the exported game.

Scans the GDScript files for asset ids (quoted words) and writes an
exclude_filter into every preset of export_presets.cfg that skips texture
and model folders no script names, plus the HDRIs and catalogs.
Run from the godot/ folder before exporting.
"""
import os, re, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PH = os.path.join(ROOT, "assets", "polyhaven")
words = set()
for f in glob.glob(os.path.join(ROOT, "scripts", "*.gd")):
    words |= set(re.findall(r'"([A-Za-z0-9_]+)"', open(f, encoding="utf-8").read()))
skip = ["tools/*", "assets/polyhaven/_catalog/*", "assets/polyhaven/hdris/*", "*.md"]
for kind in ("textures", "models"):
    d = os.path.join(PH, kind)
    if not os.path.isdir(d):
        continue
    for name in sorted(os.listdir(d)):
        if name not in words:
            skip.append(f"assets/polyhaven/{kind}/{name}/*")
line = 'exclude_filter="' + ", ".join(skip) + '"'
p = os.path.join(ROOT, "export_presets.cfg")
s = open(p, encoding="utf-8").read()
s = re.sub(r'^exclude_filter=".*"$', line.replace("\\", "\\\\"), s, flags=re.M)
open(p, "w", encoding="utf-8").write(s)
print(f"excluded {len(skip)} patterns")
