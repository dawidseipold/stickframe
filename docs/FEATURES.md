# Planned features

High level only. Each area will get a detailed spec after the design session.

## Rig
- Stick figure skeleton with a small fixed set of bones; body size / proportions per character.
- A weapon attached to a hand, with a tip point (for smears and hitboxes).
- Several characters per project, sharing one rig layout.

## Posing and keyframes
- Pose the rig per keyframe (rotate bones, move the root).
- Copy / paste / mirror poses; onion skin of the previous and next key.
- Facing: author facing right; left is mirrored.

## Timing
- Hold per key: on 1s, 2s or 3s (at a reference frame rate such as 24 fps).
- Key-to-key timing is kept exactly, whatever frame rate the game runs at.
- Timeline in game ticks too (60 per second), so frame data lines up with the animation.

## Inbetweens and spacing
- Generated inbetweens between two keys.
- Spacing chart per transition: even, favour start, favour end (1/2, 1/4, 1/8 ...), custom.
- Option to replace a generated inbetween with a hand-made pose.

## Smears and effects
- Smear frames and trails from bone / weapon-tip velocity above a threshold.
- Simple per-move effects markers (hit spark, dust, sound cue) on the timeline.

## Move data
- Startup / active / recovery shown as coloured ranges on the timeline.
- Hitboxes and hurtboxes drawn on the pose, with their active ticks.
- Damage, poise damage, hitstun, hitstop, knockback, launcher flag.
- Movement of the fighter during the move (curves).

## Combos and skills
- Chains: which moves can follow which, on hit or block.
- Cancels: e.g. a normal into a special after contact, with a window.
- Specials and ult: input (special + direction), where usable (ground / air), charges, cooldown, cooldown on hit, HP / gauge cost.
- Later: skill types (charged, channelled, toggle), armor / invulnerability frames, projectiles, status effects, buffs.
- A combo / move-list view of a character.

## Preview
- Play a move at game speed, step tick by tick, loop a range.
- Preview with pixelation on, to see it like in game.
- Later: preview two characters to check ranges and combos.

## Export and engine integration
- Export a character (rig, animations, moves, skills) to versioned data files.
- Godot: importer + small runtime that plays the animation with the same stepped timing and gives the game the move data.
- The game keeps its own gameplay code; Stickframe only provides data and playback.
