# Open questions

Undecided points. When Dawid decides one, move it to [DECISIONS.md](DECISIONS.md) with the date and update the affected docs.

## Ults
- **Strategy and backgrounds** (to be discussed later, Dawid 2026-12-15). Pre-rendered per character (likely), live, or hybrid (shots that touch the opponent/map live in engine, face close-ups and big FX pre-rendered). If pre-rendered: one generic ult background, or per-map pre-chosen backgrounds? ([ULTS.md](ULTS.md))
- How the opponent appears in a pre-rendered ult (stand-in model in the opponent's colours? per matchup renders are too many).

## Rendering
- Sprite cell size and pixel scale in game (reference sheets use 128×64 cells): final value per character body size?
- Directions: mirror with dominant-hand correction for every animation, or bake both sides for some moves?
- Effects baked into sprite frames or as a separate layer by default (current proposal: separate).

## Motion sources
- Reference import: only video frames as ghosts, or also mocap files (BVH/FBX) and AI pose estimation from video?

## Animation docs (from the animation workflow and patterns, 2026-12-15)
- **Ground attack directions:** Dawid said (2026-12-15) every character has 8 directions in the air and 5 standing. [animation/MOTION_RULES.md §5](animation/MOTION_RULES.md#5-attacks) lists 3 ground attack directions (forward, up-forward, up; back = turn) and 5 ground block directions. Are ground attacks 5 directions too, and if so which (with the new overhead)?
- **Impact sequence vs flash safety:** the impact sequence in [FX.md](FX.md) alternates full-screen white, black and red fields within a fraction of a second, and speed lines are stripes. Under the flash rule, should impact fields stay smaller than the screen, lower their contrast, count against the 3-per-second limit, or switch to a reduced version through an accessibility option?
- **Per-character move notes** in [animation/patterns/](animation/patterns/README.md) for blue, purple and green are reasoning from body and weapon, not decisions. Decided when their animation sets are made (Dawid, 2026-12-15).
- **Double jump:** which characters have one (later), and what makes the second push believable: a visible gather-and-kick of the legs, a flip, an effect burst under the feet, or a mix.

## Game integration
- Exact mapping of events to The Destroyers' `MoveData` / `HitboxData` and who owns frame data (Stickframe or the game's data files).
- How the game pulls the plugin (git submodule vs copied addon) given the IP split (the plugin repo is not given to the university).

## Licences
- Yellow sprites: exact licence terms from https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (page not reachable from the build container).
- Licence of this repository and of exported data.
