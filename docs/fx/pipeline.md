# Blender to Stickframe pipeline (option A, chosen)

Status: **replaced 2026-12-21.** Dawid wants live settings in Stickframe, so effects made in Blender are ported to Godot instead (see [../DECISIONS.md](../DECISIONS.md)). Kept only as a record.

## Idea
The look is made in Blender, so the plugin should play exactly what Blender rendered instead of re-simulating it. Blender is the source; Stickframe imports the frames, places them with an `fx` event, and turns them into the house pixel look at bake.

## Blender side (per effect, in `fx_sources/<effect>/`)
- `<effect>.blend`: the scene, 3D and procedural (curves, geometry nodes, particles, volumes), real lights, compositor bloom.
- `render.py`: run as `blender -b <effect>.blend -P render.py -- attack=<name> colour=<preset|r,g,b> seed=<n> size=<m> fps=<n> out=<dir> [toggles]`. Deterministic (fixed seeds).
- Output per variant: a PNG (or EXR) sequence with straight alpha on a transparent background, from the side camera Stickframe uses (orthographic or the same lens; the camera is documented in the README), plus `meta.json`: fps, frame count, metres per pixel, the anchor point in pixels (where the effect touches the ground or the hand), and whether it goes in front of or behind the character.
- Optional passes: a light pass (how much the effect lights the floor and the character per frame and its colour), so the bake can tint the character.
- `README.md`: how to render, which parameters exist, which variants are committed.

## Stickframe side (one module, written once)
- `SFFxClipSettings` resource (runtime-safe): the sequence folder or a packed `SpriteFrames`/texture atlas, the `meta.json` data, a scale, flip with facing, `in_front`, flat-band count and palette (taken from the frames or set), outline on or off, a light tint strength.
- `SFFxClipSim` with the same API as the other effect sims (`reset`, `run_to`, `render`, `shown_tick`, `get_bounds`...), so the baker treats it like any effect: an `fx` event with this resource starts it at the event's tick at `anchor_bone` / `anchor_point`.
- At bake: the frames are scaled to the art resolution (area average), alpha-cut, and snapped to flat bands (no dithering) as [../STYLE.md](../STYLE.md) asks; drawn on twos unless set otherwise.
- Preview in the editor: the same frames, unquantised or quantised (toggle).
- Tests: placement, facing, timing on twos, bounds, determinism of the quantisation.

## Costs
- New colours or variants need a re-render in Blender (scripted, so cheap, but not live in the editor).
- Frames take disk space; atlases per variant are packed at import.
