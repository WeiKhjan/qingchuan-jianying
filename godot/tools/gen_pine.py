"""Draws the needle and blade textures: assets/gen/pine.png (a cloud of needle fans, for
the flat pads of a painter's pine), assets/gen/fir.png (one bough, root at the bottom,
for tiered firs and spruces) and assets/gen/bamboo.png (sprays of long hanging leaves). Greys lean green; each map tints them. Needs Pillow."""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "gen"
S = 2           # drawn twice as large, then reduced


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


DEEP, MID, LIT = (52, 74, 50), (104, 136, 82), (182, 205, 128)


def fan(d, x, y, r, face, spread, lit, rnd, n=30):
    """Needles springing from one point."""
    for i in range(n):
        a = face + (i / (n - 1) - 0.5) * spread + rnd.uniform(-0.06, 0.06)
        ln = r * rnd.uniform(0.72, 1.0)
        ex, ey = x + math.cos(a) * ln, y - math.sin(a) * ln
        mx, my = x + math.cos(a) * ln * 0.55, y - math.sin(a) * ln * 0.55
        up = max(0.0, math.sin(a)) * 0.35
        c0, c1 = mix(DEEP, MID, lit), mix(MID, LIT, min(1.0, lit * 0.75 + up))
        d.line([(x, y), (mx, my)], fill=c0 + (255,), width=5 * S)
        d.line([(mx, my), (ex, ey)], fill=c1 + (255,), width=3 * S)


def pine():
    rnd = random.Random(7)
    w = 512 * S
    im = Image.new("RGBA", (w, w), (70, 96, 60, 0))
    d = ImageDraw.Draw(im)
    fans = []
    for i in range(125):
        a, q = rnd.uniform(0, math.tau), math.sqrt(rnd.random())
        # A cloud, flatter below than above.
        x, y = math.cos(a) * q * 0.36, math.sin(a) * q * (0.30 if math.sin(a) > 0 else 0.2)
        fans.append((x, y, q))
    fans.sort(key=lambda f: -f[2] + f[1] * 0.4)      # the rim behind, the crown in front
    for x, y, q in fans:
        face = math.atan2(y + 0.22, x * 1.25)
        lit = min(1.0, max(0.0, 0.42 + y * 1.35 + rnd.uniform(-0.12, 0.12)))
        fan(d, w * (0.5 + x), w * (0.53 - y), w * rnd.uniform(0.085, 0.125), face, 2.5, lit, rnd)
    im.resize((512, 512), Image.LANCZOS).save(OUT / "pine.png", optimize=True)


def fir():
    rnd = random.Random(11)
    w, h = 256 * S, 512 * S
    im = Image.new("RGBA", (w, h), (70, 96, 60, 0))
    d = ImageDraw.Draw(im)

    def twig(x, y, a, ln, r, lit):
        """A twig with needles down both sides, drawn from the root to the tip."""
        steps = max(4, int(ln / (7 * S)))
        for i in range(steps + 1):
            t = i / steps
            px, py = x + math.cos(a) * ln * t, y - math.sin(a) * ln * t
            nr = r * (1.0 - 0.55 * t)
            for s in (-1, 1):
                na = a + s * rnd.uniform(0.65, 0.95)
                c = mix(mix(DEEP, MID, lit), LIT, t * 0.5 * lit + (0.12 if s > 0 else 0))
                d.line([(px, py), (px + math.cos(na) * nr, py - math.sin(na) * nr)], fill=c + (255,), width=4 * S)
        d.line([(x, y), (x + math.cos(a) * ln, y - math.sin(a) * ln)], fill=(92, 74, 52, 255), width=2 * S)

    n = 15
    for i in range(n):
        t = i / (n - 1)
        y = h * (0.97 - 0.72 * t)
        ln = w * (0.40 * math.sin(math.pi * (0.22 + 0.62 * (1 - t))) + 0.05)
        for s in (-1, 1):
            a = math.pi / 2 - s * rnd.uniform(0.85, 1.05)
            twig(w * 0.5, y, a, ln, 24 * S, 0.45 + 0.5 * t)
    twig(w * 0.5, h * 0.99, math.pi / 2, h * 0.9, 26 * S, 0.8)
    im.resize((256, 512), Image.LANCZOS).save(OUT / "fir.png", optimize=True)


def bamboo():
    rnd = random.Random(23)
    w = 512 * S
    im = Image.new("RGBA", (w, w), (74, 104, 58, 0))
    d = ImageDraw.Draw(im)

    def leaf(x, y, a, ln, lit):
        """A slim blade, widest a third of the way along, with a paler half."""
        ux, uy = math.cos(a), -math.sin(a)
        nx, ny = -uy, ux
        wd = ln * 0.085
        rim = [(0.0, 0.1), (0.14, 0.75), (0.34, 1.0), (0.62, 0.72), (0.85, 0.32), (1.0, 0.0)]
        left = [(x + ux * ln * t + nx * wd * k, y + uy * ln * t + ny * wd * k) for t, k in rim]
        right = [(x + ux * ln * t - nx * wd * k, y + uy * ln * t - ny * wd * k) for t, k in rim]
        mid = [(x + ux * ln * t, y + uy * ln * t) for t, _ in rim]
        c = mix(DEEP, MID, min(1.0, lit * 1.3)) if lit < 0.6 else mix(MID, LIT, (lit - 0.6) * 1.6)
        d.polygon(left + mid[::-1], fill=mix(c, LIT, 0.16) + (255,))
        d.polygon(right + mid[::-1], fill=mix(c, DEEP, 0.18) + (255,))

    sprays = []
    for _ in range(27):
        a, q = rnd.uniform(0, math.tau), math.sqrt(rnd.random())
        sprays.append((0.5 + math.cos(a) * q * 0.33, 0.42 - math.sin(a) * q * 0.29, q))
    sprays.sort(key=lambda s: -s[2])
    for x, y, q in sprays:
        out = 1 if x > 0.5 else -1
        d.line([(w * (x - out * 0.07), w * (y - 0.035)), (w * x, w * y)], fill=(96, 112, 58, 255), width=3 * S)
        lit = 0.95 - 0.8 * y + rnd.uniform(-0.12, 0.12) + 0.12 * (1 - q)
        for i in range(6):
            a = -math.pi / 2 + out * (0.95 - 0.36 * i) + rnd.uniform(-0.12, 0.12)
            leaf(w * x, w * y, a, w * rnd.uniform(0.12, 0.19), max(0.1, min(1.0, lit + rnd.uniform(-0.1, 0.1))))
    im.resize((512, 512), Image.LANCZOS).save(OUT / "bamboo.png", optimize=True)


if __name__ == "__main__":
    pine()
    fir()
    bamboo()
