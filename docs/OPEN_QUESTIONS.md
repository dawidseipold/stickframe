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
- **Flash safety:** adopt the Japanese broadcast "Pokémon check" / WCAG 2.3.1 limit (no more than 3 full-screen or strong red/contrast flashes per second, short flashing sections) as a review rule and a `check_animation` diagnostic? Proposed in [animation/WORKFLOW.md](animation/WORKFLOW.md) stage 10.
- **Startup lengths:** red's v44 attacks wind up about 4× longer than they strike (anticipation ~16-28 ticks). Is that the target feel for light attacks too, or should lights start much faster and keep "charge long" for heavies? Linked to frame data ownership below.
- **Per-character move notes** in [animation/patterns/](animation/patterns/README.md) for blue, purple and green are reasoning from body and weapon, not decisions. To confirm when the roster is filled; in particular: how blue holds the spear (one or two hands), whether purple carries or drags the hammer, how green climbs a ledge and hangs with no free hand.
- **Double jump:** which characters have one, and what visibly powers it (a kick off nothing, a flip, an effect burst)?
- **Ground overhead for red:** v44 has none (`variant5` is an upward vertical). Wanted, and in which slot?
- **Ledge grip for red:** which hand holds the ledge, and does the sword ever leave the right hand while climbing?
- **Light / heavy split for red's ground attacks:** v44 has one clip per direction. Which clip becomes the light and which the heavy, or are both redone?

## Game integration
- Exact mapping of events to The Destroyers' `MoveData` / `HitboxData` and who owns frame data (Stickframe or the game's data files).
- How the game pulls the plugin (git submodule vs copied addon) given the IP split (the plugin repo is not given to the university).

## Licences
- Yellow sprites: exact licence terms from https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (page not reachable from the build container).
- Licence of this repository and of exported data.
