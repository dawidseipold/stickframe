# Spin attack

A full-body rotation that carries the weapon around. The head and shoulders lead, the weapon lags, the legs pivot.

![Red's spin attack](../img/patterns/spin_attack.png)

v44 clip: `skill2` (74 frames, 3280 ms ≈ 197 ticks, includes a long recovery and an aftermath). Measured: crouch hold 100 ms, spin frames speeding up 46 → 19 ms.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Anticipation | Wind against the spin direction, crouch held | 12-24 | ~24 |
| Spin | Rotation accelerating, 1 or more turns; foreshortened drawings every half-turn | 15-45 | 22 frames, ~45 |
| Impact | | 2-4 | ~3 |
| Absorb | Rotation dies down, weight settles | 12-30 | ~30 |
| Recovery | | 20-40 | (v44 holds ~84) |

## Spacing
Accelerating spin (frame times shrink), then eased stop. Every half-turn needs a readable drawing (profile, front, profile, back) or the rotation flips.

## Weight and centre of mass
Pivot foot stays planted; CoM over it. Shoulders and head lead each turn ([Dong Chang, spin kick in *Fisticuffs*](https://www.youtube.com/watch?v=-HXx1fK415I)); the weapon arm is extended (straight = max force).

## Weapon (red)
Sword stays in the right hand and behind the head when passing it ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)). Draw order changes with the phase of the rotation.

## Characters
- **Blue:** wide sweep; spear length makes a large circle.
- **Purple:** hammer spin like a hammer throw: the hammer drags the body, body leans back against it.
- **Green:** fast multi-turn spin, both blades out.

## Common mistakes
- Flipping instead of rotating (no foreshortened drawings, angle wrap near ±180°).
- Even speed for the whole spin.
- The weapon leading the shoulders.
