#!/usr/bin/env python3
"""Make the Steam store and library images from game screenshots.

    python3 steam/tools/make_capsules.py KEY_ART WIDE_ART

KEY_ART is a 1920x1080 screenshot with the hero in the middle (the "hero" review view);
WIDE_ART a scenic 1920x1080 screenshot for the library background (no text allowed
there). Writes steam/capsules/ in every size Steamworks asks for; each name says which
upload slot it is for.
"""
import os, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "steam", "capsules")
FONTS = os.path.join(ROOT, "godot", "assets", "fonts")
BRUSH = os.path.join(FONTS, "MaShanZheng-Regular.ttf")
SERIF = os.path.join(FONTS, "Caladea-Regular.ttf")
CREAM = (250, 238, 210)
INK = (18, 14, 12)
SEAL = (168, 30, 26)


def cover(img: Image.Image, w: int, h: int, cx: float = 0.5, cy: float = 0.5, zoom: float = 1.0) -> Image.Image:
    """Scale to fill w x h (times zoom) and crop around (cx, cy), fractions of the source."""
    s = max(w / img.width, h / img.height) * zoom
    im = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
    x = min(max(0, round(im.width * cx - w / 2)), im.width - w)
    y = min(max(0, round(im.height * cy - h / 2)), im.height - h)
    return im.crop((x, y, x + w, y + h))


def grade(im: Image.Image) -> Image.Image:
    """A warmer, slightly richer look than the raw render."""
    im = ImageEnhance.Color(im).enhance(1.12)
    return ImageEnhance.Contrast(im).enhance(1.06)


def shade(im: Image.Image, side: str, strength: float = 0.8, reach: float = 0.62) -> Image.Image:
    """Darken towards one edge so the logo reads on top."""
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    n = w if side in ("left", "right") else h
    for i in range(n):
        t = max(0.0, 1.0 - i / (n * reach))
        a = int(255 * strength * t ** 1.6)
        if side == "left":
            d.line([(i, 0), (i, h)], fill=a)
        elif side == "right":
            d.line([(w - 1 - i, 0), (w - 1 - i, h)], fill=a)
        else:
            d.line([(0, h - 1 - i), (w, h - 1 - i)], fill=a)
    return Image.composite(Image.new("RGB", (w, h), INK), im, m)


def logo(width: int, latin: bool = True) -> Image.Image:
    """The title on a transparent background, `width` pixels wide."""
    W = 2000
    big = ImageFont.truetype(BRUSH, 430)
    t = "青川剑影"
    tb = ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), t, font=big)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    H = th + (260 if latin else 120)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    x0 = (W - tw) // 2 - tb[0]
    y0 = 40 - tb[1]
    # ink shadow, then the cream letters
    sh = Image.new("L", (W, H), 0)
    ImageDraw.Draw(sh).text((x0 + 10, y0 + 14), t, font=big, fill=230)
    sh = sh.filter(ImageFilter.GaussianBlur(16))
    img.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), sh)
    d = ImageDraw.Draw(img)
    d.text((x0, y0), t, font=big, fill=CREAM + (255,), stroke_width=6, stroke_fill=INK + (255,))
    # a red seal stamped at the end of the title
    sx, sy, ss = x0 + tb[2] + 24, y0 + tb[1] + th - 170, 150
    d.rounded_rectangle((sx, sy, sx + ss, sy + ss), radius=14, fill=SEAL + (255,))
    d.text((sx + ss / 2, sy + ss / 2 + 4), "剑", font=ImageFont.truetype(BRUSH, 118), fill=CREAM + (255,), anchor="mm")
    if latin:
        f = ImageFont.truetype(SERIF, 96)
        sub = "QINGCHUAN · SHADOW OF THE SWORD"
        spaced = " ".join(sub)
        while d.textlength(spaced, font=f) > W - 80:
            f = ImageFont.truetype(SERIF, f.size - 4)
        y = 40 + th + 70
        d.text((W / 2 + 4, y + 5), spaced, font=f, fill=INK + (220,), anchor="ma")
        d.text((W / 2, y), spaced, font=f, fill=CREAM + (255,), anchor="ma")
    img = img.crop(img.getbbox())
    return img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)


def put(base: Image.Image, mark: Image.Image, x: int, y: int) -> Image.Image:
    base = base.convert("RGBA")
    base.alpha_composite(mark, (x, y))
    return base.convert("RGB")


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    key = grade(Image.open(sys.argv[1]).convert("RGB"))
    wide = grade(Image.open(sys.argv[2]).convert("RGB"))
    os.makedirs(OUT, exist_ok=True)
    hx = 0.51  # the hero's place across the key art

    def landscape(w: int, h: int, name: str, lw: float, at: float, keep_latin=True) -> None:
        # zoom in, and crop so the hero stands at `at` of the width, clear of the title
        zoom = 1.45
        iw = key.width * max(w / key.width, h / key.height) * zoom
        cx = hx - (at - 0.5) * w / iw
        im = shade(cover(key, w, h, cx, 0.5, zoom), "left", 0.86, 0.7)
        lg = logo(round(w * lw), keep_latin)
        im = put(im, lg, round(w * 0.04), (h - lg.height) // 2)
        im.save(os.path.join(OUT, name))

    # The hero stands right of centre; the title sits in the darkened left part.
    landscape(920, 430, "header_capsule_920x430.png", 0.5, 0.74)
    landscape(1232, 706, "main_capsule_1232x706.png", 0.48, 0.72)
    landscape(462, 174, "small_capsule_462x174.png", 0.6, 0.8, False)

    def portrait(w: int, h: int, name: str) -> None:
        im = shade(cover(key, w, h, hx, 0.46, 1.15), "bottom", 0.9, 0.5)
        lg = logo(round(w * 0.86))
        im = put(im, lg, (w - lg.width) // 2, h - lg.height - round(h * 0.05))
        im.save(os.path.join(OUT, name))

    portrait(748, 896, "vertical_capsule_748x896.png")
    portrait(600, 900, "library_capsule_600x900.png")
    # the library background has no text on it
    cover(wide, 3840, 1240, 0.55, 0.6).save(os.path.join(OUT, "library_hero_3840x1240.jpg"), quality=92)
    lg = logo(1280)
    canvas = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
    canvas.alpha_composite(lg, (0, (720 - lg.height) // 2))
    canvas.save(os.path.join(OUT, "library_logo_1280x720.png"))
    shade(cover(wide, 1438, 810, 0.5, 0.45), "bottom", 0.5, 1.0).save(os.path.join(OUT, "page_background_1438x810.jpg"), quality=92)
    # icons from the game's own icon
    ic = Image.open(os.path.join(ROOT, "godot", "icon.png")).convert("RGBA")
    ic.resize((184, 184), Image.LANCZOS).convert("RGB").save(os.path.join(OUT, "community_icon_184x184.jpg"), quality=95)
    ic.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, "client_icon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (256, 256)])
    ic.resize((32, 32), Image.LANCZOS).save(os.path.join(OUT, "client_icon_32x32.tga"))
    print("capsules in", OUT)


if __name__ == "__main__":
    main()
