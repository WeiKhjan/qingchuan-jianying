#!/bin/bash
# Builds the browser version into ../build/site.
# usage: GODOT=/path/to/godot tools/web_build.sh      (run from the godot/ folder)
#
# Static hosts cap the size of one file, so the game data is gzipped and cut
# into 20 MB parts; tools/web_shim.js puts them back together in the browser.
# Two data packs are made, one per texture format, and the browser picks the
# one its graphics chip can read (s3tc on computers, etc2 on phones).
set -e
G=${GODOT:-godot}
OUT=../build/site; TMP=../build/web_tmp
rm -rf $OUT $TMP; mkdir -p $OUT/d $TMP
cp export_presets.cfg $TMP/presets.bak
trap 'cp $TMP/presets.bak export_presets.cfg' EXIT
MAN=""
for FMT in s3tc etc2; do
	D=true; M=false; [ $FMT = etc2 ] && { D=false; M=true; }
	sed -i "s/^vram_texture_compression\/for_desktop=.*/vram_texture_compression\/for_desktop=$D/; s/^vram_texture_compression\/for_mobile=.*/vram_texture_compression\/for_mobile=$M/" export_presets.cfg
	mkdir -p $TMP/$FMT
	$G --headless --path . --export-release Web $TMP/$FMT/index.html > $TMP/$FMT.log 2>&1
	SIZE=$(stat -c %s $TMP/$FMT/index.pck)
	gzip -6 -c $TMP/$FMT/index.pck | split -b 20M -d -a 2 - $OUT/d/pck-$FMT.
	N=$(ls $OUT/d/pck-$FMT.* | wc -l)
	GZ=$(cat $OUT/d/pck-$FMT.* | wc -c)
	V=$(cat $OUT/d/pck-$FMT.* | md5sum | cut -c1-10)   # so that a browser never joins old parts with new ones
	MAN="$MAN\"$FMT\":{\"v\":\"$V\",\"n\":$N,\"size\":$SIZE,\"gz\":$GZ},"
done
SIZE=$(stat -c %s $TMP/s3tc/index.wasm)
gzip -6 -c $TMP/s3tc/index.wasm | split -b 20M -d -a 2 - $OUT/d/wasm.
N=$(ls $OUT/d/wasm.* | wc -l)
GZ=$(cat $OUT/d/wasm.* | wc -c)
V=$(cat $OUT/d/wasm.* | md5sum | cut -c1-10)
MAN="{$MAN\"wasm\":{\"v\":\"$V\",\"n\":$N,\"size\":$SIZE,\"gz\":$GZ}}"
cp $TMP/s3tc/index.js $TMP/s3tc/*.worklet.js $TMP/s3tc/*.png $OUT/
sed -n 's/^build="\(.*\)"/\1/p' project.godot > $OUT/version.txt   # read by 检查更新 on the settings page
cp tools/web/og.jpg $OUT/   # the picture shown when the link is shared
python3 - "$TMP/s3tc/index.html" "$OUT/index.html" "$MAN" <<'PY'
import re, sys
src, dst, man = sys.argv[1:4]
h = open(src, encoding="utf-8").read()
shim = open("tools/web_shim.js", encoding="utf-8").read().replace("/*MANIFEST*/null", man)
assert '<script src="index.js"></script>' in h
h = h.replace('<script src="index.js"></script>', "<script>\n" + shim + "</script>\n\t\t<script src=\"index.js\"></script>")
assert "</title>" in h
h = h.replace("</title>", "</title>\n" + open("tools/web/head.html", encoding="utf-8").read().rstrip("\n"), 1)
# The loading screen: picture, percent, download size and a line of advice.
mark = '<div id="status-notice"></div>'
assert mark in h
h = h.replace(mark, mark + "\n" + open("tools/web/loader.html", encoding="utf-8").read().rstrip("\n"), 1)
h, n = re.subn(r'"fileSizes":\{[^}]*\}', '"fileSizes":window.__QC.sizes', h)
assert n == 1
open(dst, "w", encoding="utf-8").write(h)
PY
du -sh $OUT; ls $OUT/d | wc -l
