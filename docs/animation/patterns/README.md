# Motion patterns

One file per common move: its phases with typical timing, key poses, spacing, weight, weapon handling, per-character differences and common mistakes. Use a pattern as the **starting point** of a storyboard ([../WORKFLOW.md](../WORKFLOW.md) stage 2), never as a finished animation.

Before using a pattern, read [../PRINCIPLES.md](../PRINCIPLES.md) (with every image), [../12_PRINCIPLES.md](../12_PRINCIPLES.md) and [../MOTION_RULES.md](../MOTION_RULES.md). Dawid's rules in MOTION_RULES and his decisions in [../../DECISIONS.md](../../DECISIONS.md) win over anything here.

## How to read the numbers
- **Ticks** are game ticks at 60 per second, the unit the game and the event track use ([../../ANIMATION_SYSTEM.md](../../ANIMATION_SYSTEM.md)). Drawings and holds (1s/2s/3s) are chosen per clip on top of them. Milliseconds appear only because the v44 prototype stored them; never author in ms.
- **"Red v44"** columns are measured from Dawid's red clips in the prototype ([../../legacy/Stickframe-44.html](../../legacy/Stickframe-44.html)). The clips are placeholders that will be redone ([../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)), so they show the shape of a move (which phase is long, which is short), not final values.
- **"Start range"** is where to begin when you key a new version. It comes from red's clips and the cited sources. It is not frame data: the game's design owns startup / active / recovery, and the event track carries it ([../../EVENTS.md](../../EVENTS.md)).
- Phases in *italics* are optional.
- **Directions** are named relative to the facing (forward = the side the fighter faces). There is no back direction: the fighter turns to face the side he attacks. Facing left is the same animation seen from the other side ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)).

## Characters in one line
| Character | Body | Weapon | What changes in every pattern |
|---|---|---|---|
| Red | medium, technical all-rounder | heavy slab sword, **right** hand, rests on the **right** shoulder; left hand only for power moves; behind the head when turning | The reference. Sword lags in fast moves and lands late. |
| Blue | tall, thin, light-medium | spear (medium weight, long) | Longer limbs: longer strides and reach, so fewer steps and later contact. Spacing game: thrusts and pokes keep distance. |
| Purple | medium height, fat, heavy | hammer (very heavy) | Long anticipations, big counterbalance leans, heavy landings, slow recoveries. The hammer drives the body more than the body drives it. |
| Green | short, thin, light | **two** knuckle-guard curved blades, one per hand | Short fast steps, small anticipations, snappy holds. No free hand: both arms are armed, so "free hand" gestures become blade gestures. |

Sources for the bodies and weapons: [../../STYLE.md](../../STYLE.md), [../../CHARACTER_MODEL.md](../../CHARACTER_MODEL.md), [../../PHYSICS.md](../../PHYSICS.md). Per-character notes in the patterns are reasoning from these facts (mass, height, weapon), not decisions; Dawid confirms each character's moves when he fills the roster ([../../OPEN_QUESTIONS.md](../../OPEN_QUESTIONS.md)).

## Patterns
**Locomotion**
- [Idle and breathing](idle.md)
- [Walk](walk.md)
- [Run](run.md)
- [Run start](run-start.md)
- [Run stop and brake](run-stop.md)
- [Turn (walk and run)](turn.md)
- [Dash](dash.md)

**Jumps and landings**
- [Standing jump](standing-jump.md)
- [Run jump](run-jump.md)
- [Double jump](double-jump.md)
- [Landing (light and heavy)](landing.md)
- [Fast fall](fast-fall.md)

**Attacks**
- [Light attack](light-attack.md)
- [Heavy attack](heavy-attack.md)
- [Overhead](overhead.md)
- [Uppercut / rising slash](uppercut.md)
- [Thrust](thrust.md)
- [Spin attack](spin-attack.md)
- [Air attacks (each direction)](air-attacks.md)

**Defence and reactions**
- [Block](block.md)
- [Hit reaction (light and heavy)](hit-reaction.md)
- [Knockdown and get-up](knockdown-getup.md)

**Wall, ledge, personality**
- [Wall slide](wall-slide.md)
- [Ledge hang and climb](ledge.md)
- [Taunt](taunt.md)

## Pattern file layout
Every file has: what the move is for, the illustration (real frames of red, measured overlays) and the v44 clips used, a phase table, key poses, spacing, weight and centre of mass, weapon handling, per-character notes, common mistakes, sources. New patterns follow the same layout; make their images with the [make-doc-image skill](../../../.claude/skills/make-doc-image/SKILL.md).
