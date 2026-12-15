#!/usr/bin/env python3
"""Download CC0 assets from Poly Haven (https://polyhaven.com) listed in
godot/tools/polyhaven_manifest.json into godot/assets/polyhaven/.
Missing ids are skipped and reported. Also writes the full catalog of ids
to godot/assets/polyhaven/_catalog/ so the manifest can be refined.
All Poly Haven assets are CC0 (https://polyhaven.com/license)."""
import json, os, sys, time, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "polyhaven")
API = "https://api.polyhaven.com"
MAX_MODEL_BYTES = 30 * 1048576
UA = {"User-Agent": "qingchuan-jianying-build/1.0"}

def get(url, binary=False):
    for i in range(4):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=120) as r:
                data = r.read()
            return data if binary else json.loads(data)
        except Exception as e:
            print("retry", url, e); time.sleep(2 + i * 3)
    raise RuntimeError("failed " + url)

def save(url, path):
    if os.path.exists(path) and os.path.getsize(path) > 0:
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(get(url, True))

def main():
    man = json.load(open(os.path.join(ROOT, "tools", "polyhaven_manifest.json")))
    os.makedirs(os.path.join(OUT, "_catalog"), exist_ok=True)
    for t in ("textures", "models", "hdris"):
        cat = get(f"{API}/assets?t={t}")
        lines = []
        for k, v in sorted(cat.items()):
            lines.append(f"{k}\t{','.join(v.get('categories', []))}\t{','.join(v.get('tags', []))[:160]}")
        open(os.path.join(OUT, "_catalog", f"{t}.tsv"), "w").write("\n".join(lines) + "\n")
    got, missing = [], []
    for item in man["textures"]:
        aid, res = item["id"], item.get("res", "1k")
        try:
            f = get(f"{API}/files/{aid}")
        except Exception:
            missing.append(aid); continue
        maps = {"Diffuse": "diff", "nor_gl": "nor", "arm": "arm"}
        ok = True
        for key, short in maps.items():
            try:
                u = f[key][res]["jpg"]["url"]
            except KeyError:
                try:
                    u = f[key][res]["png"]["url"]
                except KeyError:
                    print("no map", aid, key); ok = False; continue
            ext = u.rsplit(".", 1)[-1]
            save(u, os.path.join(OUT, "textures", aid, f"{short}.{ext}"))
        if ok: got.append(aid)
        else: missing.append(aid + " (partial)")
    for item in man["models"]:
        aid, res = item["id"], item.get("res", "1k")
        try:
            f = get(f"{API}/files/{aid}")
            g = f["gltf"][res]["gltf"]
        except Exception:
            missing.append(aid); continue
        total = g.get("size", 0) + sum(i.get("size", 0) for i in g.get("include", {}).values())
        if total > MAX_MODEL_BYTES:
            missing.append(f"{aid} (too big: {total // 1048576} MB)"); continue
        d = os.path.join(OUT, "models", aid)
        save(g["url"], os.path.join(d, os.path.basename(g["url"])))
        for rel, inc in g.get("include", {}).items():
            save(inc["url"], os.path.join(d, rel))
        got.append(aid)
    for item in man["hdris"]:
        aid, res = item["id"], item.get("res", "2k")
        try:
            f = get(f"{API}/files/{aid}")
            u = f["hdri"][res]["hdr"]["url"]
        except Exception:
            missing.append(aid); continue
        save(u, os.path.join(OUT, "hdris", f"{aid}_{res}.hdr"))
        got.append(aid)
    lic = ["# Poly Haven assets", "",
           "All files in this folder come from Poly Haven (https://polyhaven.com) and are",
           "CC0 1.0 public domain (https://polyhaven.com/license). No attribution required;",
           "credited here anyway.", ""] + [f"- {a}: https://polyhaven.com/a/{a}" for a in sorted(set(got))]
    open(os.path.join(OUT, "LICENSE.md"), "w").write("\n".join(lic) + "\n")
    print("GOT", len(got), got)
    print("MISSING", missing)
    open(os.path.join(OUT, "_catalog", "last_fetch.txt"), "w").write("got: %s\nmissing: %s\n" % (got, missing))

if __name__ == "__main__":
    main()
