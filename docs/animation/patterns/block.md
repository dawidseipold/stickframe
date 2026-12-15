# Block

Raising a guard against an attack: quick to take position, then a readable brace and exit ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)). Ground has 5 directions, air 8.

![Red's ground block](../img/patterns/block.png)

v44 clips: `groundBlock` (30 frames, 987 ms ≈ 59 ticks), `groundBlockU1` (upward), `airBlock`. Measured: the raise uses 14-19 ms frames; the impact is held 68 ms on frame 16. The sword is held upright in front of the body.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 `groundBlock` |
|---|---|---|---|
| Raise | Fast: guard up in very few drawings | 2-5 | ~5 (frames 1-5) |
| Block hold | Guard held, weight set | loop / as long as held | 7 frames, ~9 |
| Impact | Push back from the hit, a held drawing | 4-8 | 4 frames, ~8 |
| Brace | Absorb: knees bend, slide back, body pushes against the guard | 15-26 | 12 frames, ~26 |
| Exit | Back to stance | 10-15 | ~15 |

In the game the hold is a loop and the impact/brace play when a hit arrives ([../../EVENTS.md](../../EVENTS.md)).

## Spacing and weight
Raise: tsume (very wide spacing, no ease out). Impact: the body is pushed back with shrinking spacing (a short slide). CoM lowers and moves toward the attacker to resist.

## Weapon (red)
Sword upright in front, right hand; the left hand may support the flat on heavy blocks (power move). Air block: motion continuous, the body keeps its trajectory. Facing left is the same animation seen from the other side ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)): the sword stays in the right hand on both sides.

## Characters
- **Blue:** spear shaft held across the body with both hands.
- **Purple:** hammer head raised as a shield; least push-back.
- **Green:** two blades crossed; most push-back (light body).

## Common mistakes
- Slow raise (the block looks late).
- Sword or guard covering the head and torso so the silhouette merges; let the legs and lean carry the read ([../12_PRINCIPLES.md §3](../12_PRINCIPLES.md#3-staging)).
- No reaction on impact.
