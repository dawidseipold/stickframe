# Roadmap

Stages, not dates. Each stage is a GitHub milestone; its work is in issues with `area:*`, `type:*` and `priority:*` labels. Stages run roughly in order, but anything that only depends on finished stages can start early.

## Where we are (2026-12-20)
| Stage | State | Still open |
|---|---|---|
| 0 Foundation | Done | |
| 1 Stickman and posing | Mostly done (MakeHuman bodies, posing, joint limits, contacts, weapons) | base body generator #66, anatomical feet #67 |
| 2 Timing and inbetweens | Done (timeline, spacing charts, per-part inbetweens, playback, A/B, exaggeration, transitions tester) | |
| 3 Physics | Mostly done (physics layer, balance assist, weapon follow-through and effort, Stabilise clip, step proposals, MuJoCo ragdoll) | muscle model #53, stabilisation #54, storyboard keys #55 (partly built, issues still open) |
| 4 Render and bake | Done for sprites (pixel look, per-camera pixels, bake with physics and exaggeration, smooth frames, Bake workspace) | live fighter #26 (postponed) |
| 5 Events and game integration | Event editor and runtime done | custom types #28 (types load from files and fire; the UI to make one is missing), integration with The Destroyers #31 |
| 6 FX | Done (smears, fire, explosion, sparks, ice, water, wind, impact frames) | shader FX #115, shader studio #143, impact frame creator #147 (no stage) |
| 7 Camera director and cinematics | Cameras, shots, filters, shutter and render done | rest of #38 waits on the ult strategy #39 |
| 8 AI and MCP | Not started | #40, #41, #42 |
| 9 Animating the roster | Not started (red's v45 clips are placeholders) | #43, #44 |
| 10 Other model types | Planned | #165-#170 |

Issues without a stage: locomotion follow-ups #195, rest pose per character #75, preset animations #114, Pose workspace UI rebuild #196.

**Stage 0: Foundation**
- Plugin skeleton (`addons/stickframe/`, EditorPlugin, main screen, empty runtime), the game repo pulls it in (submodule or addon copy).
- Custom editor Theme and UI kit (panels, timeline widget, icons) so every later screen looks the same.
- Data resources with `format_version` and migrations; project folder layout.
- Deterministic clock (ticks, fixed step, seeded RNG) shared by editor and runtime.

**Stage 1: Stickman and posing**
- Parametric stickman generator (height, limb lengths, thickness, weight) with the humanoid skeleton, weapon attachments, presets for red / blue / purple / green.
- 3D stage viewport with free view; select and rotate bones, IK for limbs, pins (feet/hands).
- Pose tools: copy / paste / mirror (for symmetric poses; the other facing is the same animation seen from the other side), onion skin, CoM display.

**Stage 2: Timing and inbetweens**
- Timeline with keys on authoring frames, holds on 1s/2s/3s, phase markers.
- Spacing charts (1/2, 1/4, 1/8, custom) and the inbetween generator; breakdown keys; overrides.
- Playback at game speed, tick stepping, loop range, A/B compare.
- Exaggeration layer (per-frame stretch, scale, offset).

**Stage 3: Physics**
- Mass model, balance check and balance assist, item weights (tip-heavy weapons).
- Muscle strength model (torque limit per joint), load and effort per frame.
- Automatic stabilisation (lean, step, widen the base, second hand) as a physics layer.
- Storyboard keys with between-notes and motion inference between keys (jump, step, turn, fall).
- Physics layer with blend % curve and per-part weights; lag/overlap chains.
- Ragdoll (body set, blend in/out, impulses, bake to keys).

**Stage 4: Render and bake**
- Toon 3-band shader, palettes, per-camera pixelation, pixel outline.
- Sprite bake (sheet + `SFGameAnimation` + pivots + item points), both facings baked from the same animation (model turned 180°).
- Live fighter render (`SFLiveFighter`) matching the bake.

**Stage 5: Events and game integration**
- Event tracks, built-in event types, custom event types / variables / handlers.
- Runtime: `SFSpritePlayer`, `SFLiveFighter`, `SFEventBus`; frame data view.
- The Destroyers importer: first real red move in the game.

**Stage 6: FX**
- Motion-driven smears (stretch, multiples, arcs, jagged), controls and overrides.
- Impact frame sequences (automatic from hit force, manual), hitstop and shake.
- Simulated fire / explosion / debris core, per-character effect families.

**Stage 7: Camera director and cinematics**
- Cameras as objects (FOV, ortho, fisheye, follow, look-at, rails, shake), shot timeline, time track.
- Film/filter stack, shutter, letterbox, framing helpers.
- Cinematic render (frames/video) and ult integration per the chosen ult strategy.

**Stage 8: AI and MCP**
- MCP server with pose/timing/event/check/render/bake tools.
- Diagnostics (foot slide, CoM, arc reversals, angle wraps).
- Reference import (video frames as ghost layer); later pose estimation.

**Stage 9: Animating the roster**
- Red first, then blue, purple, green, following [ANIMATION_STATUS.md](ANIMATION_STATUS.md).

**Stage 10: Other model types** (later, epic [#170](https://github.com/dawidseipold/stickframe/issues/170))
- Decide the model kinds besides the stickman (rigged 3D import, 2D cut-out from turnaround drawings).
- Model interface so every tool works on any humanoid model; import of stylised characters.
- Render style per model: bake without pixelation (cel/ink, flat); the stickman keeps the pixel look.
- Editor UI for several models: model library, per-kind panels, style preview.
