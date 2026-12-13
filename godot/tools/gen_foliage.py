#!/usr/bin/env python3
"""Paint the foliage card textures (original art, no outside assets).

blossom.png  plum/cherry blossom clusters on twigs, pinks and whites
leaves.png   broadleaf clusters, several greens with light veins
willow.png   hanging willow strands for the town's weeping willows
Writes 1024x1024 RGBA PNGs to godot/assets/gen/. Run with python3 -I.
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "gen")
S = 1024
SS = 2  # supersample


def canvas():
    return Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0))


def finish(img, name, bg):
    img = img.resize((S, S), Image.LANCZOS)
    # Bleed colour into transparent pixels so mipmaps don't darken edges.
    r, g, b, a = img.split()
    rgb = Image.merge("RGB", (r, g, b))
    base = Image.new("RGB", img.size, bg)
    mask = a.point(lambda v: 255 if v > 8 else 0)
    blurred = rgb.filter(ImageFilter.GaussianBlur(6))
    filled = Image.composite(rgb, Image.composite(blurred, base, a.filter(ImageFilter.MaxFilter(15)).point(lambda v: 255 if v else 0)), mask)
    out = Image.merge("RGBA", (*filled.split(), a))
    out.save(os.path.join(OUT, name))
    print("wrote", name)


def twig(d, x0, y0, ang, length, w, col, rnd, depth=0):
    pts = [(x0, y0)]
    x, y = x0, y0
    segs = 8
    for i in range(segs):
        ang += rnd.uniform(-0.25, 0.25)
        x += math.cos(ang) * length / segs
        y += math.sin(ang) * length / segs
        pts.append((x, y))
    for i in range(len(pts) - 1):
        ww = max(1, int(w * (1 - i / len(pts) * 0.7)))
        d.line([pts[i], pts[i + 1]], fill=col, width=ww)
    ends = [pts[-1]]
    if depth < 2:
        for k in range(rnd.randint(1, 3)):
            j = rnd.randint(3, len(pts) - 2)
            a2 = ang + rnd.choice([-1, 1]) * rnd.uniform(0.4, 1.0)
            ends += twig(d, pts[j][0], pts[j][1], a2, length * rnd.uniform(0.4, 0.65), w * 0.6, col, rnd, depth + 1)
    return ends + pts[2::2]


def flower(d, cx, cy, r, base, rnd):
    rot = rnd.uniform(0, math.tau)
    for k in range(5):
        a = rot + k * math.tau / 5
        px, py = cx + math.cos(a) * r * 0.55, cy + math.sin(a) * r * 0.55
        shade = rnd.uniform(0.88, 1.05)
        c = tuple(min(255, int(v * shade)) for v in base) + (255,)
        d.ellipse([px - r * 0.52, py - r * 0.52, px + r * 0.52, py + r * 0.52], fill=c)
    # deeper pink centre and stamens
    d.ellipse([cx - r * 0.28, cy - r * 0.28, cx + r * 0.28, cy + r * 0.28], fill=(196, 70, 104, 255))
    for k in range(7):
        a = rnd.uniform(0, math.tau)
        sx, sy = cx + math.cos(a) * r * 0.42, cy + math.sin(a) * r * 0.42
        d.line([(cx, cy), (sx, sy)], fill=(238, 214, 150, 255), width=max(1, int(r * 0.06)))
        d.ellipse([sx - r * 0.06, sy - r * 0.06, sx + r * 0.06, sy + r * 0.06], fill=(250, 226, 120, 255))


def blossom():
    rnd = random.Random(3)
    img = canvas()
    d = ImageDraw.Draw(img)
    W = S * SS
    pinks = [(250, 214, 226), (246, 190, 208), (255, 232, 238), (238, 170, 196), (252, 204, 220)]
    for cl in range(9):
        cx, cy = rnd.uniform(0.2, 0.8) * W, rnd.uniform(0.25, 0.85) * W
        ends = twig(d, cx, cy, rnd.uniform(0, math.tau), W * 0.32, 14, (62, 40, 34, 255), rnd)
        for (x, y) in ends:
            for k in range(rnd.randint(3, 7)):
                fx, fy = x + rnd.gauss(0, W * 0.025), y + rnd.gauss(0, W * 0.025)
                if 30 < fx < W - 30 and 30 < fy < W - 30:
                    if rnd.random() < 0.15:
                        d.ellipse([fx - 9, fy - 12, fx + 9, fy + 12], fill=(214, 92, 128, 255))   # bud
                    else:
                        flower(d, fx, fy, rnd.uniform(16, 26), rnd.choice(pinks), rnd)
    finish(img, "blossom.png", (240, 190, 205))


def leaf(d, x, y, ang, L, Wd, col, vein):
    pts = []
    for i in range(13):
        t = i / 12
        w = math.sin(t * math.pi) ** 0.8 * Wd
        pts.append((t, w))
    ca, sa = math.cos(ang), math.sin(ang)
    poly = [(x + ca * t * L - sa * w, y + sa * t * L + ca * w) for t, w in pts]
    poly += [(x + ca * t * L + sa * w, y + sa * t * L - ca * w) for t, w in reversed(pts)]
    d.polygon(poly, fill=col)
    # lit half
    lit = tuple(min(255, int(c * 1.12)) for c in col[:3]) + (255,)
    half = [(x + ca * t * L, y + sa * t * L) for t, w in pts] + [(x + ca * t * L + sa * w * 0.9, y + sa * t * L - ca * w * 0.9) for t, w in reversed(pts)]
    d.polygon(half, fill=lit)
    d.line([(x, y), (x + ca * L * 0.95, y + sa * L * 0.95)], fill=vein, width=2)


def leaves():
    rnd = random.Random(5)
    img = canvas()
    d = ImageDraw.Draw(img)
    W = S * SS
    greens = [(58, 92, 38), (74, 110, 44), (48, 80, 36), (88, 120, 52), (66, 98, 46), (100, 128, 60)]
    for cl in range(16):
        cx, cy = rnd.uniform(0.15, 0.85) * W, rnd.uniform(0.15, 0.85) * W
        ends = twig(d, cx, cy, rnd.uniform(0, math.tau), W * 0.3, 10, (58, 44, 32, 255), rnd)
        for (x, y) in ends:
            for k in range(rnd.randint(4, 8)):
                a = rnd.uniform(0, math.tau)
                L = rnd.uniform(50, 85)
                g = rnd.choice(greens)
                if 60 < x < W - 60 and 60 < y < W - 60:
                    leaf(d, x, y, a, L, L * 0.32, g + (255,), (140, 160, 90, 255))
    finish(img, "leaves.png", (70, 100, 45))


def willow():
    rnd = random.Random(7)
    img = canvas()
    d = ImageDraw.Draw(img)
    W = S * SS
    greens = [(120, 150, 60), (98, 134, 52), (140, 166, 72), (86, 120, 48)]
    for s in range(26):
        x = rnd.uniform(0.04, 0.96) * W
        y = 0
        sway = rnd.uniform(-0.15, 0.15)
        length = rnd.uniform(0.7, 1.0) * W
        steps = 60
        for i in range(steps):
            t = i / steps
            nx = x + math.sin(t * 3 + s) * 6 + sway * t * t * 120
            ny = y + length / steps
            d.line([(x, y), (nx, ny)], fill=(92, 80, 46, 255), width=3)
            if i > 2:
                for side in (-1, 1):
                    if rnd.random() < 0.8:
                        a = math.pi / 2 + side * rnd.uniform(0.25, 0.6)
                        leaf(d, nx, ny, a, rnd.uniform(34, 52), 7, rnd.choice(greens) + (255,), (170, 190, 110, 255))
            x, y = nx, ny
    finish(img, "willow.png", (110, 140, 56))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    blossom()
    leaves()
    willow()
