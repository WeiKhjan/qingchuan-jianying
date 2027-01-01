#!/bin/bash
# Puts this commit's time in project.godot as the build's version, for 检查更新 on the settings
# page. Every job that builds the same commit writes the same stamp, and a later one is greater.
set -e
cd "$(dirname "$0")/.."
V=$(TZ=UTC0 git log -1 --date=format-local:%Y.%m.%d.%H%M --format=%cd)
sed -i "s/^build=.*/build=\"$V\"/" project.godot
grep -A2 '^\[release\]' project.godot
