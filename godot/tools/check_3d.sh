#!/usr/bin/env bash
# Run after importing the Godot 4.6 project. Each scene writes its own save.
set -euo pipefail
if [[ $(uname -s) != Linux ]]; then
    echo "Run on Linux so XDG_DATA_HOME isolates the tests from player saves." >&2
    exit 1
fi
cd "$(dirname "$0")/.."
run_dir=$(mktemp -d "${TMPDIR:-/tmp}/qingchuan-tests.XXXXXXXX")
echo "3D logs and isolated saves in $run_dir"

run_scene() {
    local scene=$1 marker=$2 log="$run_dir/$1.log"
    mkdir -p "$run_dir/$scene"
    XDG_DATA_HOME="$run_dir/$scene" "${GODOT:-godot}" --headless --fixed-fps 60 \
        --quit-after 9000 --path . "res://${3:-tests}/$scene.tscn" 2>&1 | tee "$log"
    # Some engine failures and frame-limit exits return zero.
    if grep -Eq 'ERROR:|ObjectDB instances leaked' "$log" || ! grep -Eq "$marker" "$log"; then
        echo "Failed $scene. Check $log" >&2
        exit 1
    fi
}

QC_DISPOSABLE_TEST=1 run_scene protection3d '^PROTECTION DONE: [1-9][0-9]* checks, 0 failures$'
QC_DISPOSABLE_TEST=1 run_scene reach3d '^REACH DONE: 32 checks, 0 failures$' tools
QC_DISPOSABLE_TEST=1 run_scene aim3d '^AIM DONE: [1-9][0-9]* checks, 0 failures$'
run_scene duel3d '^DUEL DONE: [1-9][0-9]* checks, 0 failures$'
run_scene weapons3d '^WEAPONS DONE: [1-9][0-9]* checks, 0 failures$'
run_scene areas3d '^AREAS DONE: [1-9][0-9]*$'
run_scene bamboo3d '^BAMBOO DONE: [1-9][0-9]* checks, 0 failures$'
QC_DISPOSABLE_TEST=1 run_scene boss3d '^BOSS DONE: [1-9][0-9]* checks, 0 failures$'
run_scene combat3d '^SMOKE DONE$'
run_scene steam3d '^STEAM DONE: [1-9][0-9]* checks, 0 failures$'
QC_DISPOSABLE_TEST=1 run_scene coop_reward3d '^COOP REWARD DONE: [1-9][0-9]* checks, 0 failures$'
QC_DISPOSABLE_TEST=1 run_scene coop_aid3d '^COOP AID DONE: [1-9][0-9]* checks, 0 failures$'
QC_DISPOSABLE_TEST=1 run_scene ways3d '^WAYS DONE: [1-9][0-9]* checks, 0 failures$'

# The martial arts walkthrough uses the live game's input and lesson flow.
mkdir "$run_dir/arts"
QC_DISPOSABLE_TEST=1 XDG_DATA_HOME="$run_dir/arts" "${GODOT:-godot}" --headless --fixed-fps 60 \
    --quit-after 15000 --path . -- --quality=0 --run=res://tests/arts_t.gd 2>&1 | tee "$run_dir/arts.log"
if grep -Eq 'ERROR:|ObjectDB instances leaked|^FAIL ' "$run_dir/arts.log" ||
   ! grep -qx 'DONE fails=0' "$run_dir/arts.log"; then
    echo "Failed martial arts walkthrough. Check $run_dir/arts.log" >&2
    exit 1
fi

# 门派争锋's sect-only arts, each cast at a foe.
mkdir "$run_dir/pvp_arts"
QC_DISPOSABLE_TEST=1 XDG_DATA_HOME="$run_dir/pvp_arts" "${GODOT:-godot}" --headless --fixed-fps 60 \
    --quit-after 9000 --path . -- --quality=0 --run=res://tests/pvp_arts_t.gd 2>&1 | tee "$run_dir/pvp_arts.log"
if grep -Eq 'ERROR:|ObjectDB instances leaked|^FAIL ' "$run_dir/pvp_arts.log" || ! grep -qx 'DONE fails=0' "$run_dir/pvp_arts.log"; then
    echo "Failed 门派争锋 arts. Check $run_dir/pvp_arts.log" >&2
    exit 1
fi

# 神箭山庄: the bow, its arrows and arts, the master's lessons, and the weight in a run.
mkdir "$run_dir/bow"
QC_DISPOSABLE_TEST=1 XDG_DATA_HOME="$run_dir/bow" "${GODOT:-godot}" --headless --fixed-fps 60 \
    --quit-after 15000 --path . -- --quality=0 --run=res://tests/bow_t.gd 2>&1 | tee "$run_dir/bow.log"
if grep -Eq 'ERROR:|ObjectDB instances leaked|^FAIL ' "$run_dir/bow.log" || ! grep -qx 'DONE fails=0' "$run_dir/bow.log"; then
    echo "Failed the bow. Check $run_dir/bow.log" >&2
    exit 1
fi

# 气势, 战评 and the pace on an empty road.
mkdir "$run_dir/flow"
QC_DISPOSABLE_TEST=1 XDG_DATA_HOME="$run_dir/flow" "${GODOT:-godot}" --headless --fixed-fps 60 \
    --quit-after 9000 --path . -- --quality=0 --run=res://tests/flow_t.gd 2>&1 | tee "$run_dir/flow.log"
if grep -Eq 'ERROR:|ObjectDB instances leaked|^FAIL ' "$run_dir/flow.log" || ! grep -qx 'DONE fails=0' "$run_dir/flow.log"; then
    echo "Failed momentum, fight grades or travel pace. Check $run_dir/flow.log" >&2
    exit 1
fi

# Loot and 淬炼, the floors of 试剑洞 and 自动寻路. They do not depend on each other: side by side.
run_part() {
    local name=$1 script=$2 part=${3:-}
    mkdir "$run_dir/$name"
    QC_DISPOSABLE_TEST=1 QC_GUIDE_PART="$part" XDG_DATA_HOME="$run_dir/$name" "${GODOT:-godot}" --headless --fixed-fps 60 \
        --quit-after 90000 --path . -- --quality=0 --run="res://tests/$script.gd" > "$run_dir/$name.log" 2>&1
}
parts=(loot depth wilds guide_play guide_stories guide_maps dummy wield stock update beats)
pids=()
run_part loot loot_t & pids+=($!)
run_part depth depth_t & pids+=($!)
run_part wilds wilds_t & pids+=($!)
run_part guide_play guide_t play & pids+=($!)
run_part guide_stories guide_t stories & pids+=($!)
run_part guide_maps guide_t maps & pids+=($!)
run_part dummy dummy_t & pids+=($!)
for pid in "${pids[@]}"; do wait "$pid" || true; done        # the logs are what is judged
pids=()
run_part wield wield_t & pids+=($!)
run_part stock stock_t & pids+=($!)
run_part update update_t & pids+=($!)
run_part beats beats_t & pids+=($!)
for pid in "${pids[@]}"; do wait "$pid" || true; done
for name in "${parts[@]}"; do
    cat "$run_dir/$name.log"
    if grep -Eq 'ERROR:|ObjectDB instances leaked|^FAIL ' "$run_dir/$name.log" || ! grep -Eqx '([A-Z]+ )?DONE fails=0' "$run_dir/$name.log"; then
        echo "Failed $name. Check $run_dir/$name.log" >&2
        exit 1
    fi
done

mkdir "$run_dir/clearance"
QC_DISPOSABLE_TEST=1 XDG_DATA_HOME="$run_dir/clearance" "${GODOT:-godot}" --headless --fixed-fps 60 \
    --quit-after 4500 --path . -- --quality=2 --run=res://tests/clearance_t.gd 2>&1 | tee "$run_dir/clearance.log"
if grep -Eq 'ERROR:|ObjectDB instances leaked' "$run_dir/clearance.log" || ! grep -qx 'CLEARANCE DONE fails=0' "$run_dir/clearance.log"; then
    echo "Weapon clearance failed. Check $run_dir/clearance.log" >&2
    exit 1
fi
