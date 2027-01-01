#!/bin/bash
# Builds the browser version into ../build2d/site.
# usage: GODOT=/path/to/godot tools/web_build.sh      (run from the godot2d/ folder)
#
# Static hosts cap the size of one file (Cloudflare Pages: 25 MB), so the game
# data and the engine are gzipped and cut into 20 MB parts; tools/web_shim.js
# puts them back together in the browser.
set -e
G=${GODOT:-godot}
OUT=../build2d/site; TMP=../build2d/web_tmp
rm -rf $OUT $TMP; mkdir -p $OUT/d $TMP
$G --headless --path . --export-release Web $TMP/index.html > $TMP/export.log 2>&1 || { tail -30 $TMP/export.log; exit 1; }
MAN=""
for F in pck wasm; do
	SIZE=$(stat -c %s $TMP/index.$F)
	gzip -6 -c $TMP/index.$F | split -b 20M -d -a 2 - $OUT/d/$F.
	N=$(ls $OUT/d/$F.* | wc -l)
	V=$(cat $OUT/d/$F.* | md5sum | cut -c1-10)   # so that a browser never joins old parts with new ones
	MAN="$MAN\"$F\":{\"v\":\"$V\",\"n\":$N,\"size\":$SIZE},"
done
MAN="{${MAN%,}}"
cp $TMP/index.js $TMP/*.worklet.js $TMP/*.png $OUT/
sed -n 's/^build="\(.*\)"/\1/p' project.godot > $OUT/version.txt   # read by 检查更新 on the settings page
cp tools/web/og.jpg $OUT/   # the picture shown when the link is shared
cp tools/web/manifest.json tools/web/icon-192.png tools/web/icon-512.png $OUT/   # home-screen app: opens full screen
python3 - "$TMP/index.html" "$OUT/index.html" "$MAN" <<'PY'
import re, sys
src, dst, man = sys.argv[1:4]
h = open(src, encoding="utf-8").read()
shim = open("tools/web_shim.js", encoding="utf-8").read().replace("/*MANIFEST*/null", man)
assert '<script src="index.js"></script>' in h
h = h.replace('<script src="index.js"></script>', "<script>\n" + shim + "</script>\n\t\t<script src=\"index.js\"></script>")
assert "</title>" in h
h = h.replace("</title>", "</title>\n" + open("tools/web/head.html", encoding="utf-8").read().rstrip("\n"), 1)
h, n = re.subn(r'"fileSizes":\{[^}]*\}', '"fileSizes":window.__QC.sizes', h)
assert n == 1
open(dst, "w", encoding="utf-8").write(h)
PY
du -sh $OUT; ls -la $OUT/d
