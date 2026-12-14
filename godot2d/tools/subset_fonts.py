"""Cut the two Chinese fonts down to the characters the game uses.

usage: python3 tools/subset_fonts.py <dir with MaShanZheng.ttf and NotoSansSC-500.ttf>
Run it again after adding text to the game.
"""
import glob, os, sys
from fontTools import subset

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
src = sys.argv[1]
chars = set(chr(c) for c in range(32, 127))
chars |= set("，。、！？：；「」『』（）·…—～《》【】“”‘’　①②③④⑤⑥⑦⑧⑨⑩←→↑↓★☆●○■□◆◇♪✦✧")
files = glob.glob(os.path.join(root, "scripts", "*.gd")) + [os.path.join(root, "..", "web-version.html")]
for f in files:
    with open(f, encoding="utf-8") as fh:
        chars |= set(fh.read())
text = "".join(sorted(ch for ch in chars if ord(ch) >= 32))
for name, out in (("NotoSansSC-500.ttf", "NotoSansSC.ttf"), ("NotoSansSC-700.ttf", "NotoSansSC-Bold.ttf"), ("MaShanZheng.ttf", "MaShanZheng.ttf")):
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    font = subset.load_font(os.path.join(src, name), opts)
    s = subset.Subsetter(opts)
    s.populate(text=text)
    s.subset(font)
    subset.save_font(font, os.path.join(root, "fonts", out), opts)
    print(out, os.path.getsize(os.path.join(root, "fonts", out)))
