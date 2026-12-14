# Open questions

For the design session after the browser prototype is shared.

## Scope and platform
- Is the browser version the real editor, or a prototype before an editor inside Godot?
- Does the editor need to run offline / as a desktop app?
- Who besides The Destroyers should be able to use it (public tool, or team-only)?

## Rig
- Fixed bone set or configurable? 2D rig or 3D rig posed on a plane?
- How are different body sizes and proportions handled?
- One weapon per character, or swappable?

## Timing and inbetweens
- Reference frame rate for holds and how it maps to the game's 60 ticks. 24 fps is no longer a fixed rule (Dawid, 2026-12-14): motion should be smoother, with per-frame durations.
- Which spacing presets, and how a custom chart is edited.
- Can inbetweens be edited by hand, and do edits survive key changes?

## Smears
- Smear frames (stretched poses), trails, multiples: which ones, generated where (editor or runtime)?

## Effects and impact frames
- Are effects baked into the character's sprite frames (as in the browser prototype) or drawn as a separate layer in game (particles, shaders), so they can scale with the camera and carry their own hitboxes?
- Which impact-frame presets exist, and are they screen-wide in game or limited to the sprite frame?

## Move data and skills
- Which gameplay fields live in Stickframe and which stay in the game?
- How are hitboxes drawn and bound to bones?
- How much of the skill system (charges, cooldowns, types, statuses) belongs in the editor?

## Export and integration
- File format and versioning.
- Godot: import into the game's existing resources, or use a Stickframe runtime?
- How is the dependency referenced from the game repository (addon, submodule, package)?

## Ownership and license
- License of the repository and of exported data.
