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
| `SFAnimation` | id, character (id of its `SFCharacter`, shown in the library), authoring rate, keys (`SFKey`: stable id, frame, kind key/breakdown/override, `SFPose`, hold, spacing to next (whole pose) and per body part, when the second hand lets go or grabs on the way to the next key, `airborne` and `flight_mode` for flights (#89, key format v2), step mode and arc (#102, v3), `pose_lost` (#111, v4: set when a clip older than format v4 had a key with no bone rotation; the clip's migration gives it the pose of the key before it, else the next one, and the editor warns on it until it is keyed again. From clip v4 on an empty pose is a rest pose keyed on purpose), `attach_off` (#118, v5: hands and feet that must not attach to a contact on this key), `spacing_chart` (#15, v6: where each drawn inbetween sits to the next key, 0..1, used when spacing is `chart`)), contacts (`SFContact`, clip v5, #118), exaggeration layer (`SFExaggeration` marks: frame, bone → stretch along its length, settle frames, keep volume; `use_exaggeration`; clip v6, #17), curves (root, item angles, physics blend, exaggeration), layers, event tracks (`event_lanes`: `SFEventTrack` → `SFEvent` with key-bound `SFEventAnchor`s), phase markers (IN/OUT, air cut, return, loop), notes |
| `SFPose` | character (id it was made for; still applies to others), bone rotations (quaternions), root transform, item attachments (hand A/B), weapon grip (turn, slide, second hand, hand-over), weapon stretch (`weapon_stretch`: `"<hand>/<zone>"` → metres added to the character's length), pins (foot/hand contacts) |
| `SFContact` | kind (point, line, plane), label, transform (a line runs along local X, a plane is local XZ with normal +Y), size (line length; plane width and depth; 0 = endless), catches (hand and foot bone names; empty = all four), hold (auto / flat / grip, v2, #124) |
| `SFScene` | actors (`SFActor`: character + animation + transform), cameras (`SFCamera` data), shot track, time track, FX, audio cues |
| `SFEventType` | name, colour, icon, params (`SFEventParam`, typed), range flag, handler name |
| `SFEffect` | simulation type, seed, parameters, palette ramp |

Keys store **rotations, not positions**, so a pose survives changing the character's proportions. IK targets and pins are stored as world/local targets and re-solved.

## 3. Game resources (runtime)
| Resource | Key fields |
|---|---|
| `SFGameAnimation` | sheet texture, frame rects, per-frame duration in ticks, per-frame pivot, per-frame item points, events with tick times, loop info, root motion per tick |
| `SFLiveClip` | the same animation as bone tracks for the live 3D fighter (Godot `Animation` + event track) |
| `SFCinematic` | video/frames, duration in ticks, events, start/end anchors for both fighters |

### Mapping to The Destroyers
- `MoveData.animation_name` → `SFGameAnimation` id.
- ~~`HitboxData` (shape, offset, active_from/to) is generated from `hitbox` events; the game may keep hand-tuned overrides.~~ Hitboxes, hurtboxes and damage stay in the game (Dawid 2026-12-19, [#123](https://github.com/dawidseipold/stickframe/issues/123)); the game reads timing from `phase` events (startup, active, recovery).
- `Events.hit_landed` / `hit_blocked` stay game-side; `SFEventBus` only forwards animation events.
- Exact mapping is decided when the importer is built (tracked in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md)).

## 4. Time units
- Authoring: keys sit on **frames of the authoring rate** (default 24, per animation) and holds are counted in frames (1s / 2s / 3s). Milliseconds are display-only.
- Runtime: **ticks at 60/s**. Conversion is done once at bake, rounding to the nearest tick, with the error spread so the total length stays exact.

## 5. Legacy import
A one-way importer reads the v45 localStorage JSON (`stickframe-v45`) and turns 2D 11-point poses into rough `SFPose` keys (as reference ghosts, not finished animations). Field meanings are in [legacy/V45.md](legacy/V45.md).
