# Hit reaction (light and heavy)

What the body does when it gets hit without going down. **No clip exists yet** for red (hit light/heavy and hit in air are 🔴 in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)). Nearest references: the first frames of v44 `groundBreak` (the start of a poise break) and `misc405` (loss of balance), see [knockdown-getup.md](knockdown-getup.md).

## Phases
| Phase | Light (ticks) | Heavy (ticks) | What happens |
|---|---|---|---|
| Impact | 1-2 | 2-4 | Struck part moves first, away from the hit; held during hitstop ([../../FX.md](../../FX.md)) |
| Recoil | 4-8 | 8-14 | The rest of the body follows: head and chest snap, hips shift, a step back |
| Hold | 0-4 | 4-10 | The hurt pose, readable |
| Recover | 8-14 | 12-24 | Back to stance or guard |

Hitstun length is game data; the animation must loop or hold until the game releases it.

## Rules
- The hit direction drives the reaction: a high hit snaps the head and chest back, a low hit bends the body over, a hit from behind pushes forward.
- The struck point leads, the rest follows (overlap); the weapon lags last.
- Heavy: feet slide back with shrinking spacing, maybe a stumble step.
- In the air: keep horizontal velocity, the body loses shape, arms and legs trail.
- "Whether you show the contact frame or skip it changes how painful a hit feels" (Hashimoto, [CEDEC 2011](https://www.gigazine.net/news/20111019_anime_effect_cedec2011/)).

## Weapon (red)
He keeps the sword in the right hand; it swings away from the body and returns late.

## Characters
- **Blue:** tall: big head travel, long stumble.
- **Purple:** small recoil, body absorbs; belly jiggle is secondary action.
- **Green:** light: large knock-back, quick recovery.

## Common mistakes
- Whole body moving as one block.
- Recoil away from the wrong side.
- Same reaction for every hit direction.
