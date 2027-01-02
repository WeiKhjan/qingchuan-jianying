#!/usr/bin/env bash
# Import once before running. Every scene receives fresh user data.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=${GODOT:-godot}
work=$(mktemp -d "${TMPDIR:-/tmp}/qingchuan2d.XXXXXXXX")
echo "2D test logs in $work"
export QC2D_DISPOSABLE=1
check() {
    local scene=$1 marker=$2
    shift 2
    local log="$work/$scene.log"
    mkdir "$work/$scene"
    if ! XDG_DATA_HOME="$work/$scene" timeout 600 "$@" --path . --fixed-fps 60 "res://tests/$scene.tscn" >"$log" 2>&1 ||
       grep -Eq 'ERROR:|leaked at exit|Orphan StringName' "$log" ||
       ! grep -Eq "$marker" "$log"; then
        head -30 "$log"
        tail -20 "$log"
        exit 1
    fi
    tail -1 "$log"
}

check production '^PRODUCTION 2D DONE: [1-9][0-9]+ checks, 0 failures$' "$engine" --headless --quit-after 1200
check test_moves '^DONE fails=0$' "$engine" --headless --quit-after 12000
check test_all '^DONE$' "$engine" --headless --quit-after 36000
check pvp_arts '^PVP ARTS PASSED \(0 failed\)$' "$engine" --headless --quit-after 12000
check test_ways '^DONE fails=0$' "$engine" --headless --quit-after 30000
check test_bow '^BOW PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_flow '^FLOW PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_loot '^LOOT PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_depth '^DEPTH PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_guide '^GUIDE PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_dummy '^DUMMY PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_wield '^WIELD PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_beats '^BEATS2D DONE, 0 of [1-9][0-9]+ failed$' "$engine" --headless --quit-after 30000
check test_boss '^DONE fails=0$' "$engine" --headless --quit-after 30000
check test_update '^UPDATE PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
check test_wilds '^WILDS PASSED: [1-9][0-9]+ checks, 0 failed$' "$engine" --headless --quit-after 30000
for kind in art wep enemy; do
    printf '%s runs: ' "$kind"
    grep -c "^$kind " "$work/test_all.log"
done

if [[ ${1:-} == --shots ]]; then
    export QC2D_SHOTS="${QC2D_SHOTS:-$work/frames}"
    mkdir -p "$QC2D_SHOTS"
    check review2d '^REVIEW DONE$' xvfb-run -a -s "-screen 0 1366x1050x24" "$engine" \
        --resolution 1280x720 --audio-driver Dummy --quit-after 600
    python3 -B - "$QC2D_SHOTS" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, "../godot/tools")
from check_shots import verify
root = Path(sys.argv[1])
for name in ("title", "town", "hotbar", "drills", "arts", "settings", "dock", "kunlun", "arc", "slam", "claws", "portrait"):
    image = root / (name + ".png")
    verify(image)
    size = tuple(int.from_bytes(image.read_bytes()[i:i+4], "big") for i in (16, 20))
    if size != ((540, 960) if name == "portrait" else (1280, 720)):
        sys.exit("Unexpected viewport size for " + name)
print("Verified twelve PNG captures in", root)
PY
fi
