# Turn (walk and run)

Changing facing direction. A walk turn is quick; a run turn loses speed in a slide, passes through visible foreshortening, then runs the other way ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)).

![Red's run turn](../img/patterns/run_turn.png)

![Red's walk turn](../img/patterns/walk_turn.png)

v44 clips: `runTurn` (53 frames, 1211 ms) and `walkTurn` (27 frames, 842 ms). Measured in `runTurn`: hips drop 74 → 83 px during the brake, the slide frames grow from 20 to 32 ms, the turn frames 16 ms. In `walkTurn`, frame 13 draws the sword **in front of the head**, which red's rule forbids: the remake must keep it behind.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Run (or walk) | Keep the cycle until the turn starts | | `runTurn` 0-3 |
| Brake (run only) | Slide with shrinking spacing, hips down, lean back | 12-20 | 4-17, ~20 |
| Turn | Body rotates through profile → foreshortened → profile; feet repositioned | run 8-12, walk 10-20 | run 18-27, ~11; walk 6-20, ~19 |
| Accelerate | First steps the other way, growing (see [run-start.md](run-start.md)) | 8-14 | 28-33, ~9 |
| Run / walk | Cycle in the new direction | | 34-52 |

## Key poses
- **Foreshortened middle:** the body faces the camera (or away) for at least one drawing, so the eye sees a rotation and not a flip.
- **Pivot foot:** stays planted while the body rotates around it.

## Spacing
Slow into the middle of the brake, then fast through the turn (tsume), then accelerating out.

## Weight and centre of mass
CoM stays over the pivot foot during the rotation; it leaves it only when the first step in the new direction starts.

## Weapon (red)
**The sword stays behind the head** when he turns. Draw order of the sword depends on the phase: a hilt visible at the wrong moment turns the rotation into a visual jump ([../MOTION_RULES.md §2](../MOTION_RULES.md#2-skeleton-back-and-items)). Facing left is the same animation seen from the other side, not a mirror: the sword stays in the anatomical right hand ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)).

## Characters
- **Blue:** the spear's length makes the rotation wide: keep its tip clear of the head and readable.
- **Purple:** slower turn; the hammer's inertia keeps it swinging after the body has turned.
- **Green:** very quick turn, maybe a hop; both blades stay with their hands.

## Common mistakes
- Instant flip (no foreshortened drawing) ([../MOTION_RULES.md §6](../MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first), "suddenly flips": IK side change, hilt layer, angle normalisation near ±180°).
- Sword drawn in front of the head (v44 `walkTurn` frame 13).
- Sword swapping hands because the sprite was mirrored.
- A run turn without a brake (the speed vanishes).

## Sources
- Dawid's rules in [../MOTION_RULES.md §2-3](../MOTION_RULES.md#3-red-sword).
- Dong Chang, *Mawarikomi* (rotating around a figure, reading rotation) ([video](https://www.youtube.com/watch?v=8xBewfuDjR0)).
