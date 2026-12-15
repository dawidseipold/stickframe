# Open questions

Undecided points. When Dawid decides one, move it to [DECISIONS.md](DECISIONS.md) with the date and update the affected docs.

## Ults
- **Strategy and backgrounds** (to be discussed later, Dawid 2026-12-15). Pre-rendered per character (likely), live, or hybrid (shots that touch the opponent/map live in engine, face close-ups and big FX pre-rendered). If pre-rendered: one generic ult background, or per-map pre-chosen backgrounds? ([ULTS.md](ULTS.md))
- How the opponent appears in a pre-rendered ult (stand-in model in the opponent's colours? per matchup renders are too many).

## Rendering
- Sprite cell size and pixel scale in game (reference sheets use 128×64 cells): final value per character body size?
- Effects baked into sprite frames or as a separate layer by default (current proposal: separate).

## Sword weight vs wrist (from [PHYSICS_REFERENCES.md](PHYSICS_REFERENCES.md), 2026-12-15)
- The 5 kg tip-heavy sword needs ~33 N·m to hold level from the wrist; a real wrist gives ~15 N·m lifting the tip. Options: keep 5 kg and let elbow/shoulder/two hands do the lifting (realistic, heavy), make the wrist superhuman (~35 N·m), or a real 1.5-2 kg sword. Dawid decides.
- Asymmetric wrist limits (lift 15, drop 27 N·m) and a separate "hold" (eccentric) limit: proposal.

## Motion sources
- Reference import: only video frames as ghosts, or also mocap files (BVH/FBX) and AI pose estimation from video?

## Animation docs (from the animation workflow and patterns, 2026-12-15)
- **Per-character move notes** in [animation/patterns/](animation/patterns/README.md) for blue, purple and green are reasoning from body and weapon, not decisions. Decided when their animation sets are made (Dawid, 2026-12-15).
- **Double jump:** which characters have one and how each pushes off the air (blue with the spear, green with the legs, ...): explored later (Dawid, 2026-12-15).

## Game integration
- Exact mapping of events to The Destroyers' `MoveData` / `HitboxData` and who owns frame data (Stickframe or the game's data files).
- How the game pulls the plugin (git submodule vs copied addon) given the IP split (the plugin repo is not given to the university).

## Licences
- Yellow sprites: exact licence terms from https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (page not reachable from the build container).
- Licence of this repository and of exported data.
