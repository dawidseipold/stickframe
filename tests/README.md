# Tests

Headless checks, no add-ons needed. Godot **4.8**.

```bash
GODOT=/path/to/Godot_v4.8-stable_win64_console.exe tests/run.sh   # Git Bash on Windows
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64 tests/run.sh
```

| Step | What it proves |
|---|---|
| `test_plugin.gd` | `plugin.cfg` is valid, the folder layout matches [ARCHITECTURE.md](../docs/ARCHITECTURE.md), nothing in `core/` or `runtime/` references `editor/` or an editor API, the main screen scene loads. |
| `test_data.gd` | Every data resource saves as `.tres` and loads back without loss; an old file (`data/fake_v1.tres`) is upgraded through two migrations, nested resources included, unknown fields are kept; a file from a newer plugin is refused. The `ERROR`/`WARNING` lines about `fake_*` files are expected. |
| `test_time.gd` | `SFClock`: 60 ticks/s, exact hitstop (overlaps keep the longer), pause freezes ticks and hitstop, uneven render deltas give the right tick count, same inputs give the same trace. `SFRandom`: streams are independent, snapshot/restore rewinds, golden values stay the same. |
| `test_runtime.gd` | `SFSpritePlayer`: frames held for their ticks, skipped ticks fire every event in order, hitstop holds frames and events, cancel ends open ranges (except `persist`), loops replay events, `seek` fires nothing, Sprite2D/Sprite3D regions and pivots, facing left/right shows that side's frames with the same events. `SFEventBus` handlers by type. |
| `test_events.gd` | 24 fps frames → 60 Hz ticks without drift, the 12 built-in types, events follow their key when it moves or keys are inserted, frame anchors stay, sorting, payload defaults, muted lanes, reported errors, resolved events playing in `SFSpritePlayer`. |
| `test_custom_events.gd` | Custom types load from a folder (`data/event_types/`) next to the built-ins and can't replace them; `$name` variables (character < animation < game override) are filled in when events fire; the game's handler method is called by name; a script in a payload is refused. |
| `test_model.gd` | Stickman generator: every bone is a SkeletonProfileHumanoid name, the presets stand exactly at their height on the ground facing +X, blue tall / green short / purple fat, and changing a body or colour value rebuilds the model live. |
| `test_posing.gd` | Posing core (#12): dragging a joint turns the bone it ends in the view plane (length and depth kept, side and front views), the stump tip turns the hand, the neck bend is spread over the spine, pinned feet stay put and flat while the hips squat with knees bending forward, an elbow keeps its bend side through a full reach, dragging a pinned knee swings it, rings turn about the bone's own axis, mirror twice is the identity, a pose saves and loads with its pins, put on ground. |
| `test_pose_workspace.gd` | Pose workspace (#12) driven by simulated mouse events: a knee drag in the side view follows the cursor with depth and length kept, a drag keeps working after the cursor leaves the stage, right click pins a foot (and ticks its box) and the foot stays while the hips move, an empty click deselects, a joint click in 3D shows rings and the X ring turns the bone about its own X axis, undo/redo, the reference photo (loads from disk, faces the side and front views, height in metres on the ground, behind or in front, offsets, flip, hidden in 3D), the pose carries over to another character. |
| `test_bodies.gd` | Ready-made MakeHuman bodies used by the presets: humanoid names, three-segment spine, unrotated rests, facing +X with the right side on +Z, on the ground at the stated height, skin weights add up to 1, tips and sole height present, weapon in hand; red squats with pinned feet and knees bending forward. |
| `test_grips.gd` | Weapon grip (#10): sliding puts a zone point into the fist without moving the fist and stays inside the zone, turning pivots about the fist, the left fist reaches its place on the handle and follows when the body moves, the grip saves and loads with the pose, green's claws are fixed, blue and purple take a second hand, dragging the weapon handle in the workspace turns it and undo restores it. |
| `test_mujoco.gd` | MuJoCo spike (#56), runs only when the extension is built ([native/stickframe_mujoco](../native/stickframe_mujoco/README.md)): red's model compiles with 85.8 kg, z-up maps to y-up, two worlds and a reset-and-replay give bit-identical states for 300 frames, muscle forces stay within their limits. Prints the step cost and the final state hash to compare OSes. |
| `test_muscles.gd` | Muscle strength (#53), also only with the extension: standard mass table adds up to 100 % and body params override it, strength = table × 3.3 × gravity, the shoulder load with the sword held forward equals the gravity moment computed by hand (±1 %), both feet carry the body, a stance hip works harder on one leg, the swing time check flags a 2-tick swing and the anime cheat allows it. Prints the efforts of a human and of a stickman. |
| `test_stabiliser.gd` | Automatic stabilisation (#54), also only with the extension: a quiet guard stance takes no steps and a planted foot moves less than 2 mm, the same keys give the same state hash, pushes back and to the free side are caught with a step proposal (from/to, the right foot). Prints four pushes and a fast thrust. |
| Export `Runtime only (test)` | The preset in `export_presets.cfg` packs only `core/`, `runtime/` and `tests/export/` (no export templates needed for a `.pck`). |
| `tests/export/runtime_smoke.tscn` | Runs from that pack in an empty folder: the runtime loads and no editor file leaked in. |

Every line prints `ok` or `FAIL`; the script stops with a non-zero exit code on the first failing step.

Manual: `manual/render_pose_workspace.gd` (renders the Pose workspace in three views; see its header), `manual/stickman_preview.tscn` (open it, select *Red*, change the preset's values in the Inspector) and `manual/render_presets.gd` (renders the presets into PNGs; see its header).
