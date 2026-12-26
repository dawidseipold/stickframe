#!/usr/bin/env bash
# Runs every Stickframe check headless. Works in Git Bash on Windows too.
#   GODOT=/path/to/Godot_v4.8-stable tests/run.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

echo "== import"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

for suite in test_plugin test_data test_time test_runtime test_events test_event_editor test_transitions test_custom_events test_model test_posing test_pose_workspace test_joint_limits test_bodies test_grips test_balance test_timeline test_inbetweens test_locomotion test_travel test_render test_stage test_weapons test_weapon_workspace test_rest test_flight test_steps test_contacts test_legacy_import test_stick test_fx test_editor_ui test_bake test_bake_workspace test_debug_view test_impact test_cameras test_shots test_film test_cinematic test_playtest; do
  echo "== $suite"
  "$GODOT" --headless --path . --script "res://tests/$suite.gd"
done

# MuJoCo spike (#56): needs the built extension (native/stickframe_mujoco/README.md).
if ls addons/stickframe/editor/mujoco/bin/libstickframe_mujoco.* >/dev/null 2>&1; then
  echo "== test_mujoco"
  "$GODOT" --headless --path . --script "res://tests/test_mujoco.gd"
  echo "== test_muscles"
  "$GODOT" --headless --path . --script "res://tests/test_muscles.gd"
  echo "== test_stabiliser"
  "$GODOT" --headless --path . --script "res://tests/test_stabiliser.gd"
else
  echo "== test_mujoco, test_muscles and test_stabiliser skipped: extension not built"
fi

echo "== export with only core/ and runtime/"
mkdir -p build
"$GODOT" --headless --path . --export-pack "Runtime only (test)" build/runtime_only.pck >/dev/null 2>&1
run_dir="$(mktemp -d)"
(cd "$run_dir" && "$GODOT" --headless --main-pack "$OLDPWD/build/runtime_only.pck" res://tests/export/runtime_smoke.tscn)
rm -rf "$run_dir"
echo "== all good"
