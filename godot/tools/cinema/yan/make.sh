#!/bin/bash
# Makes the film of Yan Wuxiang (assets/cinema/film_wuxiang.ogv, .ogg). Needs Godot, ffmpeg with
# libtheora, and a Python that has Blender (pip install bpy). Rendering takes over an hour on
# four processor cores; run it again to go on where it stopped.
# usage: GODOT=... PYTHON=... YAN=/a/working/folder tools/cinema/yan/make.sh   (from the godot/ folder)
set -e
H=tools/cinema/yan; export YAN; mkdir -p "$YAN"
if [ ! -f "$YAN/yan.blend" ]; then
	$PYTHON $H/act.py
	xvfb-run -a $GODOT --path . --rendering-method gl_compatibility --resolution 160x90 --audio-driver Dummy res://$H/export.tscn -- --out="$YAN"
	$PYTHON $H/scene.py --sim
fi
$PYTHON $H/go.py --frames $(seq -s, 40 287) --spp 12 --res 960x408 --out full --keep
$PYTHON $H/sound.py "$YAN/film.wav"
ffmpeg -v error -y -framerate 24 -start_number 40 -i "$YAN/full/f%03d.png" -vf "tpad=stop_mode=clone:stop_duration=0.8" -c:v libtheora -q:v 8 -g 24 -pix_fmt yuv420p assets/cinema/film_wuxiang.ogv
ffmpeg -v error -y -i "$YAN/film.wav" -c:a libvorbis -q:a 5 assets/cinema/film_wuxiang.ogg
