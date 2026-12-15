# Dash

A short, fast burst along the ground: far, aggressive, readable flight and braking. No default attack and no automatic turn at the end ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)).

![Red's dash](../img/patterns/dash.png)

v44 clip: `dash` (22 frames, 523 ms ≈ 31 ticks). Measured: the flight covers ~9.6 px per frame at 17-22 ms frames; in the brake the hip step shrinks 7 → 6 → 5 → 4 px while the frame time grows 23 → 42 ms.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Compress | Quick dip, weight onto the push leg | 2-4 | ~3 |
| Push | Leg extends, foot stays planted until it is long | 3-5 | ~4 |
| Flight | Low, long, body stretched forward, almost even fast spacing | 8-14 | frames 6-15, ~11 |
| Brake | Front foot plants, slide with shrinking spacing | 6-10 | 16-20, ~8 |
| Settle | Into stance or the next action | 2-6 | ~3 |

Anticipation is short here on purpose (red: 51 ms of compress against 83 ms of travel start, ratio 0.6): locomotion keeps anticipation short so the player feels control ([../12_PRINCIPLES.md §2](../12_PRINCIPLES.md#2-anticipation)).

## Spacing
Wide from the first flight drawing (tsume), roughly even through the flight, then halving in the brake. The anime dash puts little vertical motion in it ([Yoshibe, CLIP STUDIO](https://www.clipstudio.net/oekaki/archives/151955)).

## Weight and centre of mass
CoM low and forward during flight; it moves behind the front foot in the brake.

## Weapon (red)
Sword dragged behind like in the run; it arrives late in the brake and settles on the shoulder only if the dash ends in stance.

## Characters
- **Blue:** longer flight, upright-ish spear held level.
- **Purple:** shorter, heavier dash with a long brake (or a shoulder charge; ask Dawid).
- **Green:** the longest and fastest dash relative to body size; very short compress.

## Common mistakes
- Attack or turn baked into the end of the dash.
- Uniform spacing including the brake (no slow down).
- Flight hopping up and down.

## Sources
- Dawid's dash rule ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)).
- [Running in anime (Yoshibe, CLIP STUDIO, Japanese)](https://www.clipstudio.net/oekaki/archives/151955).
