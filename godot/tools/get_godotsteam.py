#!/usr/bin/env python3
"""Put the GodotSteam GDExtension into godot/addons/godotsteam for the Steam build.

GodotSteam (https://codeberg.org/godotsteam/godotsteam, MIT) carries Valve's Steamworks
libraries, which may ship inside a game but are kept out of this public repository:
the Steam workflow fetches the plugin at build time instead.

    python3 godot/tools/get_godotsteam.py [zip URL]

With no URL it takes the newest Codeberg release that has a GDExtension plugin zip.
"""
import io, json, os, re, sys, urllib.request, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = "https://codeberg.org/api/v1/repos/godotsteam/godotsteam/releases?limit=50"


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "qingchuan-build"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def newest_plugin() -> str:
    for rel in json.loads(get(API)):
        if rel.get("draft") or rel.get("prerelease"):
            continue
        for a in rel.get("assets", []):
            n = a["name"].lower()
            if n.endswith(".zip") and "gdextension" in n and "plugin" in n:
                print(f"GodotSteam {rel['tag_name']}: {a['name']}")
                return a["browser_download_url"]
    sys.exit("No GodotSteam GDExtension plugin zip in the Codeberg releases; pass a URL.")


def main() -> None:
    url = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else newest_plugin()
    z = zipfile.ZipFile(io.BytesIO(get(url)))
    names = [n for n in z.namelist() if "addons/godotsteam/" in n]
    if not any(n.endswith(".gdextension") for n in names):
        sys.exit(f"{url} has no addons/godotsteam/*.gdextension")
    for n in names:
        rel = n[n.index("addons/godotsteam/"):]
        out = os.path.join(ROOT, rel)
        if n.endswith("/"):
            os.makedirs(out, exist_ok=True)
            continue
        os.makedirs(os.path.dirname(out), exist_ok=True)
        with open(out, "wb") as f:
            f.write(z.read(n))
    ext = next(n for n in names if n.endswith(".gdextension"))
    text = z.read(ext).decode("utf-8", "replace")
    m = re.search(r'compatibility_minimum\s*=\s*"?([0-9.]+)', text)
    print(f"Installed {len(names)} files; needs Godot {m.group(1) if m else '?'} or newer")
    for plat in ("windows", "linux", "macos"):
        if plat not in text:
            sys.exit(f"The plugin has no {plat} library")


if __name__ == "__main__":
    main()
