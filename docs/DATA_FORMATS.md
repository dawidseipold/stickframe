# Data formats

All Stickframe data is Godot resources saved as text (`.tres`) so it diffs well in git. Every resource carries `format_version: int`; loaders upgrade older versions in place (one migration function per version step, never silent data loss).

## 1. Project layout (inside a game repo)
```
stickframe/                        # authoring data (not needed at runtime)
  characters/<id>/
    character.tres                 # SFCharacter: model parameters, palette, weapons, bake profile
    animations/<anim_id>.tres      # SFAnimation: keys, timing, curves, layers, events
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
| `SFCharacter` | id, display name, model params (height, limb lengths, thickness, weight), palette, weapons (mesh, mass, CoM, grip points, tip points), physics tunables, bake profile, variables |
| `SFAnimation` | id, authoring rate, keys (pose per bone + root, hold, spacing to next, breakdown flags), curves (root, item angles, physics blend, exaggeration), layers, event tracks, phase markers (IN/OUT, air cut, return, loop), notes |
| `SFPose` | bone rotations (quaternions), root transform, item attachments (hand A/B, detached), pins (foot/hand contacts) |
| `SFScene` | actors (character + animation + transform per actor), cameras (`SFCamera` data), shot track, time track, FX, audio cues |
| `SFEventType` | name, colour, icon, params (typed), range flag, handler name |
| `SFEffect` | simulation type, seed, parameters, palette ramp |

Keys store **rotations, not positions**, so a pose survives changing the character's proportions. IK targets and pins are stored as world/local targets and re-solved.

## 3. Game resources (runtime)
| Resource | Key fields |
|---|---|
| `SFGameAnimation` | sheet texture, frame rects, per-frame duration in ticks, per-frame pivot, per-frame item points, per-frame hitboxes/hurtboxes, events with tick times, loop info, root motion per tick |
| `SFLiveClip` | the same animation as bone tracks for the live 3D fighter (Godot `Animation` + event track) |
| `SFCinematic` | video/frames, duration in ticks, events, start/end anchors for both fighters |

### Mapping to The Destroyers
- `MoveData.animation_name` → `SFGameAnimation` id.
- `HitboxData` (shape, offset, active_from/to) is generated from `hitbox` events; the game may keep hand-tuned overrides.
- `Events.hit_landed` / `hit_blocked` stay game-side; `SFEventBus` only forwards animation events.
- Exact mapping is decided when the importer is built (tracked in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md)).

## 4. Time units
- Authoring: keys sit on **frames of the authoring rate** (default 24, per animation) and holds are counted in frames (1s / 2s / 3s). Milliseconds are display-only.
- Runtime: **ticks at 60/s**. Conversion is done once at bake, rounding to the nearest tick, with the error spread so the total length stays exact.

## 5. Legacy import
A one-way importer reads the v45 localStorage JSON (`stickframe-v45`) and turns 2D 11-point poses into rough `SFPose` keys (as reference ghosts, not finished animations). Field meanings are in [legacy/V45.md](legacy/V45.md).
