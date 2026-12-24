#!/usr/bin/env bash
# The two games export independently. Keep the same transparent sheet, eight to a row,
# and renderer in each project. Edit the renderer in godot/ and run this.
set -euo pipefail
cd "$(dirname "$0")/.."
# A transposed pair of tiles would pass a nonempty texture check in both games.
python3 - <<'PY'
from pathlib import Path
import re
import xml.etree.ElementTree as ET

svg = ET.parse("tools/combat_icons.svg")
groups = svg.findall("{http://www.w3.org/2000/svg}g")
renderer = Path("godot/scripts/combat_icons.gd").read_text(encoding="utf-8")
cells = dict(re.findall(r'"(\w+)": (\d+)', renderer))
if len(groups) != len(cells):
    raise SystemExit("The SVG and renderer have different numbers of icons")
for i, group in enumerate(groups):
    name = group.get("id")
    pos = f"translate({i % 8 * 100} {i // 8 * 100})"
    if cells.get(name) != str(i) or group.get("transform", "translate(0 0)") != pos:
        raise SystemExit(f"Check the atlas position for {name} at cell {i}")
PY

sheet=assets/ui/combat_icons.png
inkscape tools/combat_icons.svg --export-background-opacity=0 --export-filename="godot/$sheet"
cp "godot/$sheet" "godot2d/$sheet"
cp godot/scripts/combat_icons.gd godot2d/scripts/combat_icons.gd
