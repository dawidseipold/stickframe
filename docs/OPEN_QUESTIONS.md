# Open questions

Undecided points. When Dawid decides one, move it to [DECISIONS.md](DECISIONS.md) with the date and update the affected docs.

## Ults
- **Strategy and backgrounds** (to be discussed later, Dawid 2026-12-15). Pre-rendered per character (likely), live, or hybrid (shots that touch the opponent/map live in engine, face close-ups and big FX pre-rendered). If pre-rendered: one generic ult background, or per-map pre-chosen backgrounds? ([ULTS.md](ULTS.md))
- How the opponent appears in a pre-rendered ult (stand-in model in the opponent's colours? per matchup renders are too many).

## Rendering
- Sprite cell size and pixel scale in game (reference sheets use 128×64 cells): final value per character body size?
- Effects baked into sprite frames or as a separate layer by default (current proposal: separate).

## Motion sources
- Reference import: only video frames as ghosts, or also mocap files (BVH/FBX) and AI pose estimation from video?

## Animation docs (from the animation workflow and patterns, 2026-12-15)
- **Overhead input:** red's ground overhead (wanted) sits on which of the 5 standing directions, or on a separate input?
- **Per-character move notes** in [animation/patterns/](animation/patterns/README.md) for blue, purple and green are reasoning from body and weapon, not decisions. Decided when their animation sets are made (Dawid, 2026-12-15).
- **Double jump:** which characters have one and how each pushes off the air (blue with the spear, green with the legs, ...): explored later (Dawid, 2026-12-15).

## Physics proposals (Claude, 2026-12-15, waiting for Dawid)
- **Effort map:** colour each joint by the share of its strength it uses on the current frame, so an overloaded shoulder is visible at once ([PHYSICS.md §3](PHYSICS.md#3-load-and-effort)).
- **Swing time check:** from strength and the weapon's inertia, compute the shortest physically possible time for a swing and warn when a strike is faster (with an explicit "anime cheat" override).
- **Weapon momentum drives follow-through:** a swung weapon keeps its angular momentum and pulls the body; the follow-through is simulated, not only keyed.
- **Strength per character:** a strength factor on the character model (purple stronger than green).
- **Dawid's own reference recordings** (e.g. the dumbbell test) as ghost layers next to the rig.
- **Blocks:** same rule as attacks assumed (3 ground / 5 air animations, the left side is the same animation seen from the other side); confirm.

## Game integration
- Exact mapping of events to The Destroyers' `MoveData` / `HitboxData` and who owns frame data (Stickframe or the game's data files).
- How the game pulls the plugin (git submodule vs copied addon) given the IP split (the plugin repo is not given to the university).

## Licences
- Yellow sprites: exact licence terms from https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (page not reachable from the build container).
- Licence of this repository and of exported data.
