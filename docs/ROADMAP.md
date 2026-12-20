# Roadmap

Stages, not dates. Each stage is a GitHub milestone; its work is in issues with `area:*`, `type:*` and `priority:*` labels. Stages run roughly in order, but anything that only depends on finished stages can start early.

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
