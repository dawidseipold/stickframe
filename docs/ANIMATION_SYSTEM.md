# Animation system

How a pose becomes motion. The goal is 2D anime feel on a 3D body: keys and timing are chosen by the animator, everything between them is generated and can be overridden.

Read [animation/PRINCIPLES.md](animation/PRINCIPLES.md) for the *why*; this file is the *how*.

## Evaluation stack (per frame)
```
1. Keys            poses the animator set (or the AI proposed)
2. Timing          where each key sits; holds; stepped playback rate per section
3. Spacing         curve between two keys (presets + Bezier) → generated inbetweens
4. Breakdowns      optional extra poses that shape an arc between keys
5. Physics layer   balance / CoM correction, weight drag, secondary motion (blend %)
6. Exaggeration    2D cheats: stretch, squash, limb/neck/head scale per frame
7. Overrides       hand-fixed inbetween poses win over generated ones
8. Root motion     world displacement extracted or authored separately
→ final pose → FX (from motion) → camera → stylised render
```
Every layer can be muted to compare (A/B), and every layer is deterministic.

## Time model
- The **authoring rate** is chosen per clip (e.g. 24 or 30 "drawings" per second). Keys and inbetweens live on that grid; holds are counted in drawings: **on 1s, 2s, 3s**.
- The **game rate** is 60 ticks/s. The timeline shows both: drawings and ticks (and ms as a read-only helper; ms is never the main unit).
- **Stepped playback:** the bake holds each drawing for its ticks, so the game looks stepped like anime at any render FPS. Sections can switch to 1s for very fast actions and back.
- Inserting inbetweens shifts later keys; events are bound to **keys or named moments**, not to raw frame numbers, so they move with the motion.

## Keys
- A key stores the full pose: root transform, bone rotations, IK targets (hands, feet, weapon), gaze target, weapon grip state, support state (which feet are planted), per-bone exaggeration.
- Key types: **key** (story pose), **breakdown** (shapes the arc), **inbetween override**.
- Copy, paste, mirror (respecting the dominant hand; only a starting point for the other facing, which is a separate animation), pose library.

## Spacing and inbetweens
- Per transition: preset chart or custom Bezier. Presets: even, slow-in/slow-out, favour A, favour B with halving (1/2, 1/4, 1/8 ...), snap (almost all motion in the last drawing).
- Charts are shown the classic way (a line with ticks) next to the curve.
- Rotations interpolate along arcs (quaternion slerp with a chosen direction), never through the body; the weapon angle keeps its rotation direction unless the animator reverses it on purpose.
- Contacts are preserved: a planted foot stays at its world position through inbetweens; hands on a two-handed grip stay on the weapon.
- **Arc check:** the editor can draw the path of any joint or the weapon tip; spikes and zig-zags are flagged.

## Exaggeration (2D layer)
- Per frame and per bone: scale/stretch along the bone, squash/stretch of torso and head, temporary longer neck or limb, small offsets. Examples: neck stretch on an uppercut hit, squash on a heavy landing, arm stretch at the end of a fast punch.
- Limits per character to keep the look consistent; defaults return to rest within a few frames.
- Applied after physics so physics never fights it; shown as its own lane on the timeline.

## Layers and channels
- Body, weapon, face shadows (close-ups), gaze, draw order (front/back limb, weapon behind head when turning), FX lanes, events, cameras.
- A clip can borrow another clip's layer (e.g. reuse a run's legs with a different upper body) for prototyping.

## Clips, sequences and recipes
- A clip is one move or state. Sequences (combos, transitions, ult scenes) are **recipes** that reference clips with repeats, blend lengths and markers; editing a clip updates every recipe that uses it.
- Clips have markers: in, out, air cut, return, cancel windows, apex, contacts (see [EDITOR_UI.md](EDITOR_UI.md)).

## Game-driven playback
For moves whose length depends on the game (jumps of different heights, falls), the clip is split into **phases** (take-off, rise loop, apex, fall loop, land) and the game chooses the phase by state, as in the game's existing design. The bake keeps phase boundaries and their events.
