# Stickframe

**Stickframe** is a Godot 4.8 plugin for authoring the animations, cinematics and gameplay events of stickman fighters. You pose a parametric **3D stickman** on keyframes, time it like hand-drawn anime, let curves, a balance/physics layer and an effects system fill in the rest, direct cameras like a film set, and **bake** the result into pixel-art sprites in a fixed 2D style together with a game animation whose timeline carries the move's timing markers (phases, cancel windows, sounds, effects, custom events; damage and hitboxes stay in the game). At runtime the same rig can also be simulated live (ragdoll, hit reactions) and rendered in the same style.

The first (and for now only) game using it is *The Destroyers*, a local 1v1 2.5D fighter (repository `dawidseipold/the-destroyers`).

> **Status: early development, editor first.** The plugin enables in Godot 4.8 and has four workspaces in its main screen:
> - **Pose:** the parametric stickman and MakeHuman bodies, 2D views and 3D rings, IK pins, joint limits, contacts on floors, walls and bars, weapon grips, a timeline with keys, holds, spacing charts, inbetween modes per body part, ballistic jumps, walk / run / jump between keys, exaggeration, a physics layer (springs, balance, weapon follow-through, effort, balance assist, Stabilise clip with step proposals), a MuJoCo ragdoll baked to keys, event lanes and the event editor, the Problems list, A/B compare and the transitions tester (Chain tab, recipes). The inspector is split into tabs by task: Pose, Timing, Motion, Physics, Events, Chain.
> - **Weapon:** the weapon creator (shape, grips, weight and balance, stretch zones).
> - **Direct:** cameras as objects (follow, look-at, rail, shake, fisheye), shots and cuts, slow-mo and holds, film filters and shutters, and Render to frames plus an `SFCinematic`.
> - **Bake:** pick clips, edit the character's bake profile, bake sprite sheets and `SFGameAnimation`s (both facings, optional smooth frames) and preview them.
>
> Effects: weapon and body smears, simulated fire, a 3D GPU explosion, sparks, ice, water, wind, and impact frames from the game's hit context. Runtime: sprite player, event bus, frame data and debug overlay, impact frames, cinematic and camera-track players.
>
> Not built yet: MCP, the live ragdoll fighter in the game (`SFLiveFighter`, postponed), the ult strategy (#39, needs a decision), the pre-rendered vs live ult test in The Destroyers, and other model kinds (Stage 10). Progress by stage is in the [ROADMAP](docs/ROADMAP.md). A browser prototype (Stickframe v45, built with another AI) proved the ideas and the visual style; it is archived as a reference in [`docs/legacy/`](docs/legacy/).

## Working on the plugin
Open this folder in Godot 4.8 (`project.godot` at the root is a development project with the plugin enabled), then click the **Stickframe** tab at the top. Headless checks: [tests/README.md](tests/README.md).

The same project holds the [playtest](playtest/README.md): press F5 to play blue against red with the picked animations and their connections.

## Using it in a game
Stickframe goes into a game as an ordinary Godot plugin (Dawid, 2026-12-20): `tools/package/make_addon.sh` packs `addons/stickframe/` into `build/stickframe-<version>.zip`; unzip it into the game's project folder and enable **Stickframe** in Project Settings > Plugins. The game uses only `runtime/` and `core/` at runtime (`SFSpritePlayer`, `SFGameAnimation`, `SFEventBus`, `SFFrameData`, `SFDebugOverlay`, `SFImpactDirector`, `SFCinematicPlayer`, `SFCameraTrackPlayer`); the editor part stays in the editor. How a baked move maps onto The Destroyers: [DATA_FORMATS.md](docs/DATA_FORMATS.md#mapping-to-the-destroyers).

## Read in this order
| Doc | What it answers |
|---|---|
| [Vision](docs/VISION.md) | What Stickframe is, the pipeline in one page, what "done" feels like. |
| [Handoff](docs/HANDOFF.md) | Where the work stands now (2026-12-26) and what comes next. |
| [Decisions](docs/DECISIONS.md) | Every decision the owner made, with dates. Wins over anything older. |
| [Architecture](docs/ARCHITECTURE.md) | Modules, plugin layout, editor vs runtime, how the game consumes it. |
| [Editor and UI](docs/EDITOR_UI.md) | Screens, workflows, UI quality bar, feature list. |
| [Stick model and Simple workspace](docs/STICK_MODEL.md) | The default model (v44's stickman with depth), the old way of drawing and baking it, the 1:1 import and the easy workspace. |
| [Character model](docs/CHARACTER_MODEL.md) | The parametric stickman (height, limbs, thickness, weight) and its rig. |
| [Animation system](docs/ANIMATION_SYSTEM.md) | Keys, timing on 1s/2s/3s, spacing curves, inbetweens, exaggeration, layers. |
| [Physics and balance](docs/PHYSICS.md) | Centre of mass, counterbalance, item weight, secondary motion, ragdoll, blend %. |
| [Physics references](docs/PHYSICS_REFERENCES.md) | Real measured data for tuning: muscle strength, sword mass and balance, swing timing, open mocap with licences. |
| [Gameplay events](docs/EVENTS.md) | The event framework: timing markers (phases, cancel windows, effects, sounds), custom types and variables. |
| [Camera director](docs/CAMERA_DIRECTOR.md) | Free-view set, cameras on the timeline, follow / look-at, FOV, fisheye, filters, shutter. |
| [Effects](docs/FX.md) | Smears from motion, impact frames from hit force, fire, particles, shaders. |
| [Rendering and baking](docs/RENDERING.md) | 3D to pixel art, per-camera pixelation, palettes, sprite baking, live rendering. |
| [Ultimates](docs/ULTS.md) | Cinematic ults: pre-rendered vs live, backgrounds, the opponent. |
| [Data formats](docs/DATA_FORMATS.md) | Resources and files, versioning, what the game imports. |
| [AI and MCP](docs/AI_AND_MCP.md) | How an AI drives the plugin through MCP and which rules it must follow. |
| [Animation principles](docs/animation/PRINCIPLES.md) | Best practices with pictures. **Mandatory reading before animating.** |
| [Motion rules](docs/animation/MOTION_RULES.md) | Concrete rules from the owner's reviews (jumps, weight, weapons, diagnostics). |
| [The 12 principles](docs/animation/12_PRINCIPLES.md) | Each classic principle applied to a stickman fighter, with mistakes and pictures. |
| [Animation workflow](docs/animation/WORKFLOW.md) | The Japanese-studio process from script to bake, with stage checklists and approval gates. |
| [Impact frames](docs/animation/IMPACT_FRAMES.md) | Impact frame shapes, palettes and timing, studied from the new One Piece, with references. |
| [Motion patterns](docs/animation/patterns/README.md) | One page per common move (walk, run, jump, attacks, block...): phases, timing, weight, per-character notes. |
| [Learning resources](docs/animation/RESOURCES.md) | Real tutorials, books, talks and Japanese/Chinese sources on animation, grouped by topic. |
| [Visual style](docs/STYLE.md) | The 2D look every bake must match, with reference images. |
| [Animation status](docs/ANIMATION_STATUS.md) | Every animation of every character and its state. |
| [Roadmap](docs/ROADMAP.md) | Stages and milestones; issues live on GitHub. |
| [Open questions](docs/OPEN_QUESTIONS.md) | What is still undecided. |
| [Legacy v45](docs/legacy/V45.md) | What the browser prototype did, and what to keep from it. |

Claude Code skills for animating, reviewing, planning cinematics and making doc images are in [`.claude/skills/`](.claude/skills/) (see [CLAUDE.md](CLAUDE.md#skills)).

## Repository rules
- Code, comments, commits and docs in English. The owner (Dawid) talks in Polish.
- Solo project: Dawid is the only director and the main animator.
- Branches off `main`, merged through pull requests, only after the owner says OK. Conventional Commits (`feat:`, `fix:`, `docs:` ...).
- Issues use the same label scheme as the game: `area:*`, `type:*`, `priority:*`, `status:*`.
