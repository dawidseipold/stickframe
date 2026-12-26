# Architecture

Godot **4.8**, **GDScript**, static typing. Units follow the game: **1 unit = 1 m**, gameplay time in **ticks (60 per second)**, Y up, the fighter faces **+X**.

## Big picture
```
addons/stickframe/
├─ plugin.cfg / plugin.gd        EditorPlugin: registers the main screen
├─ editor/                       EDITOR ONLY (never loaded by an exported game)
│  ├─ ui/                        main screen (Simple · Pose · Weapon · Direct · Bake), theme, UI kit, fold cards,
│  │                             library, pin and part figures, Problems list (see EDITOR_UI.md)
│  ├─ simple/                    Simple workspace: stick clips, stage with joint handles, keys row (STICK_MODEL.md)
│  ├─ stage/                     free-view camera and ground grid of the 3D "set"
│  ├─ posing/                    Pose workspace and its inspector panes (panes/), pose rig, joint limits, grips, contacts, statics,
│  │                             physics runner (the layer's builder, shared with the bake), reference photo
│  ├─ timeline/                  timeline, motion analysis, inspector cards (spacing, exaggeration,
│  │                             physics, ragdoll, walk/run, events) and the Chain tab (transitions tester)
│  ├─ locomotion/                walk / run cycle generator and measuring, travel solver (walk or run between keys)
│  ├─ mujoco/                    MuJoCo GDExtension: ragdoll, muscle evaluator, stabiliser prototype
│  ├─ weapons/                   weapon creator: draw parts, grips, tips, edges, weight and balance, stretch zones
│  ├─ director/                  Direct workspace: actors, cameras, shots, time spans, filters, shutter,
│  │                             scene timeline, scene renderer (CAMERA_DIRECTOR.md)
│  ├─ bake/                      sprite baker, stick baker (#228) and the Bake workspace (RENDERING.md)
│  ├─ mcp/                       local bridge for AI agents (AI_AND_MCP.md), empty for now
│  └─ legacy_import/             SFLegacyImporter: v44 clips → SFAnimation (#226); SFStickImporter: v44 → SFStickClip 1:1 (#228)
├─ core/                         SHARED by editor and runtime, no editor APIs
│  ├─ stick/                     the v44 stick model with depth: pose, clip, rig, timing, view, v44 raster (#228)
│  ├─ model/                     parametric stickman and MakeHuman bodies, presets, weapons (mesh, mass,
│  │                             mount in the hands), rest poses, locomotion presets
│  ├─ anim/                      evaluation: clip timing, spacing, inbetweens per body part, foot steps,
│  │                             flights, gait cycles, recipe timing
│  ├─ physics/                   mass model, physics layer and pass, balance assist, muscle fatigue,
│  │                             weapon swing, ragdoll settings, tuning
│  ├─ deform/                    2D exaggeration (bone stretch per frame)
│  ├─ fx/                        smear and weapon trail, fire, explosion, sparks, ice, water, wind (seeded)
│  ├─ fast/                      SFFast: the effects' pixel loops in C++ (native/stickframe_fast), optional (#236)
│  ├─ render/                    pixel look (palette, light, pixelation), cameras with their own pixel
│  │                             scale, camera and shot solvers, fisheye and film passes
│  ├─ events/                    event tracks, built-in and custom types, variables, editing helpers
│  ├─ data/                      versioned resources (SFCharacter, SFAnimation, SFPose, SFScene,
│  │                             SFBakeProfile, SFRecipe ...) and SFData load/save
│  └─ time/                      SFClock (60 ticks/s, fixed step, hitstop, pause) and SFRandom (seeded streams)
└─ runtime/                      what the game uses
   ├─ stickframe.gd              Stickframe: version constant
   ├─ sf_game_animation.gd       SFGameAnimation: baked move (frames per facing, ticks, pivots, events, loop)
   ├─ sf_game_event.gd           SFGameEvent: one event (tick or range) of a baked move
   ├─ sf_event_resolver.gd       authored event lanes → tick-timed SFGameEvents (bake and live)
   ├─ sf_sprite_player.gd        plays a baked animation (sprites + events) on ticks
   ├─ sf_smooth_frames.gd        SFSmoothFrames: optional smooth inbetween frames of a baked move
   ├─ sf_frame_data.gd           SFFrameData: startup/active/recovery from phase events
   ├─ sf_debug_overlay.gd        SFDebugOverlay: frame data bar and event labels over a fighter
   ├─ sf_event_bus.gd            delivers timeline events to game code
   ├─ impact/                    impact frames from the game's hit context (FX.md)
   ├─ sf_cinematic_player.gd     SFCinematicPlayer: plays a rendered SFCinematic on game ticks
   └─ sf_camera_track_player.gd  SFCameraTrackPlayer: plays a scene's shots live on the game's Camera3D
```
`sf_live_fighter.gd` (live 3D stickman for ragdoll and hit reactions, rendered in style) is postponed (#26). Each folder has a `README.md` listing its files.

## Repository layout
- `addons/stickframe/`: the plugin, the only part a game copies.
- `project.godot` (root): a development project with the plugin enabled, so this repository opens directly in Godot. `docs/` and `tools/` carry a `.gdignore` so Godot doesn't import the doc images.
- `tests/`: headless checks and the runtime-only export test (`export_presets.cfg`, preset "Runtime only (test)"); see [tests/README.md](../tests/README.md).

## Editor vs runtime
- The **editor** part is an `EditorPlugin` with a **main screen** (a tab next to 2D / 3D / Script) so it gets the whole window. The main screen switches between five workspaces: Simple (the default, #228), Pose, Weapon, Direct and Bake. Everything that needs `EditorInterface` lives under `editor/`.
- The **runtime** part has no editor dependencies. The game can export with only `core/` and `runtime/`.
- **Evaluation is shared.** The same `core/anim` code that previews a pose in the editor evaluates it at bake time and, for live parts, in the game. What you see in the editor is what the game gets.

## Main data flow
```
CharacterModel (params)  ─┐
SFAnimation (keys, curves, layers, events, cameras, fx) ─┼─► Evaluator(t) ─► Pose3D + FX state + camera
                           │                                     │
                           │                     ┌───────────────┴───────────────┐
                           │                     ▼                               ▼
                           │              Stylised renderer               Event timeline
                           │              (per camera, pixelated)         (ticks)
                           │                     │                               │
                           ▼                     ▼                               ▼
                       Bake ───────► SpriteSheet + SFGameAnimation (frames ↔ ticks ↔ events)
```

## How the game consumes it
- The game repo includes Stickframe as an addon (git submodule or copied release under `addons/stickframe/`). The IP stays in this repository.
- **Baked moves:** a `SFGameAnimation` resource per move: sprite frames, per-frame duration in ticks, per-frame pivot and weapon points, root motion per tick, and the event list (hitboxes, hurtboxes and damage stay in the game, Dawid 2026-12-19). `SFSpritePlayer` plays it on the fighter's tick clock (gameplay never depends on render FPS). The game calls `advance(ticks)` only on gameplay ticks, so its hitstop and pause hold the animation; when several ticks pass at once every event in between fires in order. `seek()` scrubs without firing. Facing: one authored animation serves both sides (the character turned 180°, seen from the other side, Dawid 2026-12-15). The bake renders it from both sides, so an `SFGameAnimation` carries right and left frames with shared ticks and events; `SFSpritePlayer.facing` picks the side. Nothing is flipped as a 2D sprite.
- **Mapping to the game's contracts.** The Destroyers already has `CharacterData`, `MoveData`, `HitboxData` and an `Events` autoload (see the game's `docs/ARCHITECTURE.md`). A `MoveData` references a `SFGameAnimation`; the game's logic decides when it plays and keeps its own hitboxes, so combat code keeps working. Exact mapping is decided in the integration milestone and documented in both repos.
- **Live parts (postponed, #26):** `SFLiveFighter` would host the 3D stickman for ragdoll and physical reactions and render it through the same style pipeline into the fighter's sprite slot, so live and baked frames look identical.

## Determinism
- Fixed evaluation step for physics and FX during bakes; seeded random generators stored in the animation; no dependence on editor frame rate.
- **`SFClock`** (`core/time/`) counts ticks at 60/s in fixed frames. `advance_frame()` is one fixed frame (the game calls it per physics frame, or lets its own `GameClock` decide); `advance_seconds(delta)` turns editor render time into fixed frames. `hitstop(ticks)` freezes exactly that many frames (overlaps keep the longer, like the game's `GameClock`), `pause()` / `resume()` stop ticks and the hitstop timer. It never reads the system time.
- **`SFRandom`** gives named streams (`stream(&"fire")`) seeded from one base seed with a stable hash, so streams don't disturb each other and adding one changes nothing else. `snapshot()` / `restore()` rewind them for scrubbing.
- Scrubbing the timeline never fires gameplay logic; it only re-evaluates poses. FX that depend on history (smears, fire) rebuild the needed history window or use cached state.

## UI technology
- **Decision so far:** native Godot UI in a main-screen plugin with a fully custom `Theme` (own fonts, spacing, colours, icons), not the default editor look. Godot's Control nodes can look modern if designed on purpose.
- **Alternative considered:** a browser UI controlling Godot. Possible in two ways: (a) embed a web view inside Godot through a GDExtension such as GDCEF (Chromium) or godot-wry; (b) the plugin runs a local WebSocket/HTTP server and a separate browser tab is the UI. Both add a second tech stack, state sync and platform risks. Decided 2026-12-15: native UI; revisit only if it becomes annoying to use ([DECISIONS.md](DECISIONS.md)).

## Performance targets (initial)
- Editor preview at 60 fps for one character with FX at bake resolution.
- Bake of a 3 s move from all needed angles in under a minute.
- Live fighter (ragdoll + stylised render) cheap enough for two fighters at 60 fps on a mid-range Windows PC.
