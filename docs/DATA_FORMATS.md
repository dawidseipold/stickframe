# Data formats

All Stickframe data is Godot resources saved as text (`.tres`) so it diffs well in git. Every resource carries `format_version: int`; loaders upgrade older versions in place (one migration function per version step, never silent data loss).

How versioning works (code in `addons/stickframe/core/data/`):
- Every resource extends `SFVersionedResource` and declares its version in `get_current_version()`. `format_version` is always written to the file.
- Load with `SFData.load_resource(path)`. It upgrades the resource and every versioned resource inside it, one `_migrate_step(from)` per version (`from` → `from + 1`).
- A field the class no longer declares is kept in `legacy_properties`: a migration reads it with `take_legacy()`, anything left over is reported as a warning and written back on save, so nothing is lost.
- A file newer than the plugin is refused with an error instead of being half-read.
- Structures not designed yet (curves, layers, cameras, shots) are typed dictionaries for now; their issues replace them with resources and add a migration.

## 1. Project layout (inside a game repo)
```
stickframe/                        # authoring data (not needed at runtime)
  characters/<id>/
    character.tres                 # SFCharacter: model parameters, palette, weapons, bake profile
  clips/<anim_id>.tres             # SFAnimation: keys, timing, curves, layers, events; names its character
  poses/<pose_id>.tres             # SFPose saved from the editor; names its character
  recipes/<recipe_id>.tres         # SFRecipe: clips in a row (paths), repeats, transitions (#18)
    scenes/<scene_id>.tres         # SFScene: cinematic (ult/skill) with cameras and actors
  event_types/<type>.tres          # SFEventType (custom events, see EVENTS.md)
  fx/<fx_id>.tres                  # SFEffect presets (simulated, seeded)
  shared/palettes, spacing presets, impact presets
assets/stickframe_baked/           # generated, consumed by the game at runtime
  <character>/<anim_id>.png        # sprite sheet
  <character>/<anim_id>.tres       # SFGameAnimation
  <character>/ults/<ult_id>.ogv    # pre-rendered cinematic (+ .tres with events)
```
Baked output is regenerated from authoring data; it is committed so the game builds without running the editor.

## 2. Authoring resources
| Resource | Key fields |
|---|---|
| `SFCharacter` | id, display name, model params (`SFBodyParams`: height, limb lengths, thickness, weight), palette (colour, shadow colour, eye colour), weapons: `right_hand` / `left_hand` slots with their stretch lengths (`right_hand_lengths` / `left_hand_lengths`: zone name → m) plus a `weapons` library (`SFWeapon`: id, handling, colour, `SFWeaponPart`s (outline, thickness, density factor), weight, material density, balance point, grip zone, grip A/B, tips, edges, stretch zones (`SFWeaponStretch`: name, from/to along X, shortest/longest length); baked mesh, mass, CoM, inertia, sweet spot), physics tunables, bake profile, variables |
| `SFAnimation` | id, character (id of its `SFCharacter`, shown in the library), authoring rate, keys (`SFKey`: stable id, frame, kind key/breakdown/override, `SFPose`, hold, spacing to next (whole pose) and per body part, when the second hand lets go or grabs on the way to the next key, `airborne` and `flight_mode` for flights (#89, key format v2), step mode and arc (#102, v3), `pose_lost` (#111, v4: set when a clip older than format v4 had a key with no bone rotation; the clip's migration gives it the pose of the key before it, else the next one, and the editor warns on it until it is keyed again. From clip v4 on an empty pose is a rest pose keyed on purpose), `attach_off` (#118, v5: hands and feet that must not attach to a contact on this key), `spacing_chart` (#15, v6: where each drawn inbetween sits to the next key, 0..1, used when spacing is `chart`)), contacts (`SFContact`, clip v5, #118), exaggeration layer (`SFExaggeration` marks: frame, bone → stretch along its length, settle frames, keep volume; `use_exaggeration`; clip v6, #17), physics layer (`SFPhysicsLayer`: blend points (frame, 0..1), part shares spine/arms/pelvis/weapon, spring speed and bounce per part, balance margin, balance assists `SFBalanceAssist` (frame, hips move, bone turns, held/lifted feet, amount, fade, `auto` = made by Stabilise clip (#54); layer v2, #20), weapon spring (`weapon_frequency`, `weapon_damping`, `weapon_reference_inertia`, its pull on the trunk `weapon_pull`, `trunk_inertia`, `weapon_strength_limit`, `weapon_hits_floor`, `blade_bounce`) and anime cheat ranges `strength_cheats` (start, end frame; layer v3, #53); clip v7, #21), ragdoll (`SFRagdollSettings`: enabled, start frame, length, hit direction/force/time/bone, damping, seed, jitter, keep weapon; clip v8, #22), travels (`SFTravel`: from/to key ids, gait override, extra-time choice, arm overrides, `balance` (balance pass on/off), proposed breakdown drawings with their swinging feet, the result's gait/speed/steps/warnings and a signature of the two keys; clip v9, #105), curves (root, item angles, physics blend, exaggeration), layers, event tracks (`event_lanes`: `SFEventTrack` → `SFEvent` with key-bound `SFEventAnchor`s), phase markers (IN/OUT, air cut, return, loop; step proposals `step_left`/`step_right` with a ground `position`, marker v2, #54), notes |
| `SFPose` | character (id it was made for; still applies to others), bone rotations (quaternions), root transform, item attachments (hand A/B), weapon grip (turn, slide, second hand, hand-over), weapon stretch (`weapon_stretch`: `"<hand>/<zone>"` → metres added to the character's length), pins (foot/hand contacts) |
| `SFRecipe` | id, character, steps (`SFRecipeStep`: `clip_path`, `repeats` ≥ 1, `transition` = drawings into the next step, 0 = cut), notes. References clips by path, never copies them (#18) |
| `SFContact` | kind (point, line, plane), label, transform (a line runs along local X, a plane is local XZ with normal +Y), size (line length; plane width and depth; 0 = endless), catches (hand and foot bone names; empty = all four), hold (auto / flat / grip, v2, #124) |
| `SFScene` | actors (`SFActor`: character + animation + transform), cameras `scene_cameras` (`SFCameraData`: id, label, projection, keys `SFCameraKey` (tick, transform, fov, size, fisheye, letterbox, rail_t, ease), `follow` / `look_at` `SFCameraTarget` (enabled, actor, part, offset, damping, lock_x/y/z), `rail` Curve3D, `shakes` `SFCameraShake` (tick, amplitude, turn, frequency, decay, rng_seed), pixels_per_metre, focus_distance, near, far; scene v2, #35; v1 placeholder `cameras` are dropped with a warning), `length_ticks` (0 = longest clip), `shots` (`SFShot`: tick, camera id, transition, transition_ticks; scene v3, #36), `time_spans` (`SFTimeSpan`: kind speed/hold, tick, end_tick, speed, ramp, hold_ticks; v2 placeholders `shot_track`/`time_track` dropped with a warning), `shutters` (`SFShutter`: tick, closing, shape, blades, duration, ease, colour; #37), FX, audio cues. Each camera also holds `filters` (`SFFilter`: kind, enabled, strength, keys (tick, strength), tint, lut, cut, rng_seed, colour; #37). |
| `SFCinematic` | a rendered scene (#38): scene_id, frame_paths (relative to the resource), ticks_per_frame, size, pixel_look, end_positions / end_facings per actor; v2 (green screen): `transparent`, and per frame `camera_transforms`, `camera_fovs` (0 = orthographic) and `camera_sizes`. Played by `SFCinematicPlayer`. |
| `SFEventType` | name, colour, icon, params (`SFEventParam`, typed), range flag, handler name |
| `SFEffect` | simulation type, seed, parameters, palette ramp |

Keys store **rotations, not positions**, so a pose survives changing the character's proportions. IK targets and pins are stored as world/local targets and re-solved.

## 3. Game resources (runtime)
| Resource | Key fields |
|---|---|
| `SFGameAnimation` | sheet texture, frame rects, per-frame duration in ticks, per-frame pivot, per-frame item points, events with tick times, loop info, root motion per tick, optional `smooth` (`SFSmoothFrames`, #138: steps per tick, own sheet, rects, pivots and item points per facing per step) |
| `SFLiveClip` | the same animation as bone tracks for the live 3D fighter (Godot `Animation` + event track) |
| `SFCinematic` | video/frames, duration in ticks, events, start/end anchors for both fighters |

### 3.1 Plain JSON copy (`<clip>.json`, #31)
The bake also writes the game animation as JSON next to the sheet (`SFBakeProfile.write_json`, on by default), so a game can play it without Stickframe installed (The Destroyers keeps the plugin out of its repository, Dawid 2026-12-20). Keys are sorted; a re-bake writes the same bytes.
```
{ "format": "stickframe-game-animation", "version": 1, "id": "red_walk", "sheet": "red_walk.png",
  "ticks_per_second": 60, "loop_from_frame": 0,
  "frames": [ { "ticks": 3,
                "right": { "rect": [x, y, w, h], "pivot": [px, py], "points": { "RightHand/tip": [x, y] } },
                "left":  { ... } } ],
  "root_motion_x": [metres per tick, ...],
  "events": [ { "type": "phase", "tick": 8, "end_tick": -1, "persist": false, "handler": "phase",
                "payload": { "phase": "active" } } ],
  "variables": { },
  "smooth": { "steps_per_tick": 2, "sheet": "red_walk_smooth.png",
              "frames": [ { "right": { "rect": [...], "pivot": [...], "points": { } }, "left": { ... } } ] } }
```
`smooth` is there only when the bake made smooth inbetween frames (#138): one frame per step, `length in ticks × steps_per_tick` of them; frame `tick × steps_per_tick + floor(fraction × steps_per_tick)` is shown at `fraction` (0-1) of the way from that tick to the next. Ticks, events and root motion stay those of the stepped frames.
Pixels are sheet pixels (rect) and frame pixels (pivot, points, top-left origin). Vectors are arrays, resources their `res://` path. `end_tick` -1 = a marker; otherwise the range's last tick.

### Mapping to The Destroyers
Decided 2026-12-20 (#31, Dawid: "as you think", based on the earlier decisions):
- **The game owns gameplay.** Damage, hitstun, knockback, hitboxes, hurtboxes and status effects stay in `MoveData` / `HitboxData`; the game's logic decides which animation plays when (#123). Stickframe gives pictures and timing.
- `MoveData.animation_name` → `SFGameAnimation.id`. The game plays it with `SFSpritePlayer.play()` and calls `advance()` once per gameplay tick (60/s), so hitstop and pause hold it.
- **Frame data:** `SFFrameData.from_animation()` reads startup / active / recovery from the `phase` events. It is a hint, not the source: a tool may warn when it differs from `MoveData.startup_ticks` / `active_ticks` / `recovery_ticks`, but the game's values win.
- **Cancel windows** (`cancel_window` events) can feed `MoveData.chain_into` timing when the game is ported; until then they are informational.
- **Events** reach the game through `SFEventBus` (`event_fired` / `range_ended`, or a handler per type); `sound`, `fx`, `impact`, `camera`, `projectile` are cues the game may act on. `Events.hit_landed` / `hit_blocked` stay game-side.
- **Facing:** the game sets `SFSpritePlayer.facing`; left frames are their own renders (never a flipped sprite).
- **Pixels:** baked sprites are already pixel art at 39.1 px/m; the game shows them 1:1 with nearest filtering and does not run them through its per-character pixelation viewport.
- **Root motion** (when the move travels): metres per tick in facing space; the game's controller decides whether it applies it.
- **Characters:** red, blue, purple and green are The Destroyers' characters; they live in Stickframe only for testing and will move out. Stickframe's own base character is the grey stickman. Their clips and bakes belong to the game project.
- **When:** the game's current fighter code is scaffolding for testing mechanics; porting it onto Stickframe is a later stage. Until then the game only has a dev preview of baked moves, so nobody writes gameplay code against an API that may still change.

## 4. Time units
- Authoring: keys sit on **frames of the authoring rate** (default 24, per animation) and holds are counted in frames (1s / 2s / 3s). Milliseconds are display-only.
- Runtime: **ticks at 60/s**. Conversion is done once at bake, rounding to the nearest tick, with the error spread so the total length stays exact.

## 5. Legacy import
A one-way importer reads the v45 localStorage JSON (`stickframe-v45`) and turns 2D 11-point poses into rough `SFPose` keys (as reference ghosts, not finished animations). Field meanings are in [legacy/V45.md](legacy/V45.md).
