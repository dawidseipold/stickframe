# Architecture (planned)

A first sketch to fix the vocabulary. Formats and technology are decided in the design session.

## Building blocks
```
┌────────────────────────── Stickframe editor ──────────────────────────┐
│  Rig + pose editor   Timeline (keys, holds, spacing)   Move / skill   │
│                      Inbetween + smear generator       data panels    │
│                      Preview player                                   │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ export
                                ▼
                    Project files (versioned data)
                                │ import
                                ▼
┌──────────────────── Engine integration (Godot first) ──────────────────┐
│  Importer → engine resources      Runtime player (stepped timing,      │
│  (animations, move data)          inbetweens, smears) used by the game │
└────────────────────────────────────────────────────────────────────────┘
```

## Data
- **Project**: characters, shared settings (reference fps, game tick rate).
- **Character**: rig proportions, weapon, list of moves.
- **Animation**: keys (pose + hold + spacing to the next key), generated / overridden inbetweens, smear settings.
- **Move**: an animation plus frame data, hitboxes / hurtboxes, movement, flow (chains, cancels) and, for skills, the skill rules.
- Files are plain text (e.g. JSON) so they diff and merge well in git. The format is versioned.

## Principles
- **One source of truth** for a move: animation and frame data together.
- **Engine-agnostic core**: the editor and file format don't depend on Godot; the Godot part is an adapter.
- **Gameplay stays in the game**: Stickframe describes moves, the game decides what they do.
- **Deterministic timing**: everything is expressed in keys and ticks, never in wall-clock time, so playback matches at any frame rate.

## Using it from a game
- The game references Stickframe (addon / submodule / package) and imports exported files.
- The Destroyers currently keeps move data in its own Godot resources (`MoveData`, `CharacterData`); the importer will map to those, or the game will switch to Stickframe's runtime. To be decided.
