# Open questions

Undecided points. When Dawid decides one, move it to [DECISIONS.md](DECISIONS.md) with the date and update the affected docs.

## Ults
- ~~**Strategy and backgrounds** (to be discussed later, Dawid 2026-12-15). Pre-rendered per character (likely), live, or hybrid.~~ Decided 2026-12-20 (#39): hybrid, a cutscene cut into live play ([DECISIONS.md](DECISIONS.md)).
- ~~**How the cutscene part is made:** pre-rendered frames (then: one generic background or per-map backgrounds?) or played live in the engine on the real map.~~ Decided 2026-12-20: pre-rendered on a green screen, drawn over the current map ([ULTS.md](ULTS.md)).
- How the opponent appears in a pre-rendered cutscene (stand-in model in the opponent's colours? per matchup renders are too many).

## Rendering
- ~~Sprite cell size and pixel scale in game (reference sheets use 128×64 cells): final value per character body size?~~ Decided 2026-12-19 (#25): no fixed cell, each drawing is cropped tight with its own pivot; the pixel scale is the approved 39.1 px/m for every character.
- ~~Effects baked into sprite frames or as a separate layer by default (current proposal: separate).~~ Decided 2026-12-19 (#25): everything seen goes into the drawing ([DECISIONS.md](DECISIONS.md)).

## Sword weight vs wrist (from [PHYSICS_REFERENCES.md](PHYSICS_REFERENCES.md), 2026-12-15)
- ~~Keep 5 kg, superhuman wrist, or a real 1.5-2 kg sword?~~ Decided 2026-12-15: 5 kg, superhuman fighters with a per-character strength multiplier ([DECISIONS.md](DECISIONS.md)).
- Asymmetric wrist limits (lift 15, drop 27 N·m) and a separate "hold" (eccentric) limit: proposal.

## Motion sources
- Reference import: only video frames as ghosts, or also mocap files (BVH/FBX) and AI pose estimation from video?

## Animation docs (from the animation workflow and patterns, 2026-12-15)
- **Per-character move notes** in [animation/patterns/](animation/patterns/README.md) for blue, purple and green are reasoning from body and weapon, not decisions. Decided when their animation sets are made (Dawid, 2026-12-15).
- **Double jump:** which characters have one and how each pushes off the air (blue with the spear, green with the legs, ...): explored later (Dawid, 2026-12-15).

## Game integration
- ~~Who owns frame data (Stickframe or the game's data files)?~~ Decided 2026-12-19 (#123): the game owns damage, hitboxes and hurtboxes; Stickframe gives timing (`phase`, `cancel_window`). The exact `MoveData` mapping is #31.
- How the game pulls the plugin: decided 2026-12-20, installed as a plugin from `tools/package/make_addon.sh`; whether the plugin folder is committed to the game repo is still open (IP split: the plugin repo is not given to the university).

## Licences
- Yellow sprites: exact licence terms from https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (page not reachable from the build container).
- Licence of this repository and of exported data.
