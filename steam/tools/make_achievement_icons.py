#!/usr/bin/env python3
"""Draw the Steam achievement icons from godot/data/achievements.json.

Each achievement gets a round seal with its character in Ma Shan Zheng brush script:
steam/achievements/<ID>.png (earned, in colour) and <ID>_locked.png (grey), 256x256,
plus steam/achievements.csv with every name and description,
the size Steamworks asks for. Run from anywhere:

    python3 steam/tools/make_achievement_icons.py
"""
import csv, json, math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "steam", "achievements")
FONT = os.path.join(ROOT, "godot", "assets", "fonts", "MaShanZheng-Regular.ttf")
S = 256
# group: (seal, ring, glyph)
COL = {
    "path": ((46, 104, 88), (214, 190, 120), (250, 240, 214)),   # jade: progress
    "boss": ((150, 34, 30), (226, 188, 110), (252, 236, 206)),   # cinnabar: bosses
    "end": ((40, 34, 30), (232, 196, 104), (240, 206, 120)),     # ink and gold: endings
    "title": ((52, 58, 118), (214, 196, 140), (246, 238, 220)),  # indigo: titles
}


def group(a: dict) -> str:
    r = a["rule"]
    return "boss" if "kc" in r else "end" if "end" in r else "title" if "title" in r else "path"


def icon(a: dict, locked: bool) -> Image.Image:
    seal, ring, ink = COL[group(a)]
    if locked:
        seal, ring, ink = (58, 58, 60), (104, 104, 108), (128, 128, 132)
    img = Image.new("RGB", (S, S), (22, 20, 19))
    d = ImageDraw.Draw(img)
    # a soft glow behind the seal
    glow = Image.new("L", (S, S), 0)
    ImageDraw.Draw(glow).ellipse((18, 18, S - 18, S - 18), fill=90 if not locked else 30)
    glow = glow.filter(ImageFilter.GaussianBlur(14))
    img.paste(Image.new("RGB", (S, S), ring), (0, 0), glow)
    d.ellipse((22, 22, S - 22, S - 22), fill=ring)
    d.ellipse((30, 30, S - 30, S - 30), fill=seal)
    d.ellipse((40, 40, S - 40, S - 40), outline=ring, width=3)
    # eight small studs on the ring, like a sword guard
    for i in range(8):
        t = i * math.pi / 4 + math.pi / 8
        x, y = S / 2 + math.cos(t) * (S / 2 - 26), S / 2 + math.sin(t) * (S / 2 - 26)
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=seal)
    f = ImageFont.truetype(FONT, 132)
    d.text((S / 2, S / 2 + 4), a["icon"], font=f, fill=ink, anchor="mm")
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    A = json.load(open(os.path.join(ROOT, "godot", "data", "achievements.json"), encoding="utf-8"))
    for a in A:
        icon(a, False).save(os.path.join(OUT, a["id"] + ".png"))
        icon(a, True).save(os.path.join(OUT, a["id"] + "_locked.png"))
    # one sheet to look them over
    cols = 9
    rows = math.ceil(len(A) / cols)
    sheet = Image.new("RGB", (cols * 136, rows * 136), (16, 15, 14))
    for i, a in enumerate(A):
        sheet.paste(icon(a, False).resize((128, 128), Image.LANCZOS), ((i % cols) * 136 + 4, (i // cols) * 136 + 4))
    sheet.save(os.path.join(OUT, "_sheet.png"))
    # the list to type into Steamworks
    with open(os.path.join(ROOT, "steam", "achievements.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(["id", "name_en", "description_en", "name_zh", "description_zh", "hidden", "icon", "icon_locked"])
        for a in A:
            w.writerow([a["id"], a["en"], a["den"], a["zh"], a["dzh"], "yes" if a["hidden"] else "no",
                        f"achievements/{a['id']}.png", f"achievements/{a['id']}_locked.png"])
    print(f"{len(A) * 2} icons in {OUT}")


if __name__ == "__main__":
    main()
