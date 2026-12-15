# Open questions

Undecided points. When Dawid decides one, move it to [DECISIONS.md](DECISIONS.md) with the date and update the affected docs.

## Ults
- **Strategy and backgrounds.** Pre-rendered per character (likely), live, or hybrid (shots that touch the opponent/map live in engine, face close-ups and big FX pre-rendered). If pre-rendered: one generic ult background, or per-map pre-chosen backgrounds? ([ULTS.md](ULTS.md))
- How the opponent appears in a pre-rendered ult (stand-in model in the opponent's colours? per matchup renders are too many).

## Editor UI
- **Browser UI controlling Godot.** Possible: embed a web view in the editor (GDCEF https://www.godotengine.org/asset-library/asset/2508, godot-wry https://awesome.ecosyste.ms/projects/github.com%2Fdoceazedo%2Fgodot_wry) or run a local web UI that talks to the editor over a socket. Recommendation: native Godot main screen with a custom Theme (no extra runtime, works offline, direct access to the 3D viewport); a web UI only if the native one can't reach the quality bar. Decision needed before Stage 0 UI work. ([ARCHITECTURE.md](ARCHITECTURE.md))

## Rendering
- Sprite cell size and pixel scale in game (reference sheets use 128×64 cells): final value per character body size?
- Directions: mirror with dominant-hand correction for every animation, or bake both sides for some moves?
- Effects baked into sprite frames or as a separate layer by default (current proposal: separate).

## Motion sources
- Reference import: only video frames as ghosts, or also mocap files (BVH/FBX) and AI pose estimation from video?

## Game integration
- Exact mapping of events to The Destroyers' `MoveData` / `HitboxData` and who owns frame data (Stickframe or the game's data files).
- How the game pulls the plugin (git submodule vs copied addon) given the IP split (the plugin repo is not given to the university).

## Licences
- Yellow sprites: link to the original and its licence text (Dawid has it). Needed for the credit in [STYLE.md](STYLE.md).
- Licence of this repository and of exported data.
