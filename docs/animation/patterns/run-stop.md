# Run stop and brake

From full run to stance, or to a turn. Speed is lost through a slide with shrinking spacing; the body never stops in one frame.

![Red's run turn: the brake part](../img/patterns/run_turn.png)

There is no separate stop clip yet (the slot is 🔴 in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)). The brake part of v44 `runTurn` (frames 4-17, 14 frames, 340 ms ≈ 20 ticks) is the reference: the hips drop from 74 to 83 px height and the frame times grow 20 → 32 ms while the body slides.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 (brake in `runTurn`) |
|---|---|---|---|
| Last run step | Normal run, the stop is decided | | frames 0-3 |
| Plant | Front foot goes far ahead of the hips, heel first | 2-4 | |
| Slide / brake | Hips drop, body leans **back**, spacing shrinks | 12-20 | 4-17, ~20 |
| Overshoot | Torso keeps going a little past the feet | 3-6 | |
| Settle | Back to stance, sword back on the shoulder | 10-20 | |

## Spacing
Decreasing spacing on the hips across the slide (e.g. halves each drawing). The upper body moves on a little after the hips stop (follow-through), then comes back.

## Weight and centre of mass
The CoM moves from ahead of the feet (running) to behind the front foot (braking). Knees bend more the faster the run was.

## Weapon (red)
The dragged sword keeps going forward after the body brakes and arrives late; it ends back on the right shoulder in the settle.

## Characters
- **Blue:** long slide, tall body leans back far.
- **Purple:** the heaviest brake; the hammer may pull him one more step; long settle.
- **Green:** short skid, quick settle; may stop in one or two steps.

## Common mistakes
- Stopping the whole figure in one frame ("never stop the whole figure in one frame", [../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 8 says it for landings, the same applies here).
- Sliding feet that are meant to be planted (mark which frames are an intended slide).
- Leaning forward while braking.

## Sources
- Dawid's rule for turning while running: "lose speed in a slide" ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)).
- Spacing charts for decelerations: Dong Chang, *Spacing and timing* ([video](https://www.youtube.com/watch?v=vSJ5lT_ma-E)).
