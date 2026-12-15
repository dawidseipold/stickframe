# Standing jump

A jump from stance. In the game it is split into short state clips (start / rise / apex / fall / land) switched by the state machine ([../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)); animate it as one move first, then cut.

![Red's standing jump](../img/jump_phases.png)

![Body length through the jump](../img/principles/squash_stretch.png)

v44 clip: `jump` (71 frames, 1373 ms ≈ 82 ticks). Measured body length: stance 100 %, crouch 82 %, extension 113 % **while the feet are still on the ground**, apex 111 %, landing absorb 66 %.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Stance | | | ~6 |
| Anticipation | Crouch: hips down, arms back | 4-8 | ~5 |
| *Hold (tame)* | Held crouch, the spring loaded | 2-6 | ~5 |
| Extension | **Legs straighten while the feet are planted** | 4-8 | 6 frames, ~7 |
| Take-off | Last support frame, legs long | 1 | ~1 |
| Rise | Fast at first, slowing into the apex | 10-16 | 14 frames, ~12 |
| Apex | Short hang, closest spacing | 3-6 | ~4 |
| Fall | Speeding up; legs reach for the ground | 10-14 | 13 frames, ~11 |
| Contact | Front foot first | 1 | ~1 |
| Absorb | Hips drop, knees bend, sword arrives late | 5-10 | 6 frames, ~7 |
| Recovery | Rise back to stance | 15-25 | ~22 |

## Key poses
Crouch, full extension (feet still down), apex, contact, deepest absorb. These five are the keys ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 9 lists the frames to compare).

## Spacing
Rise: wide → narrow (slow into the apex). Fall: narrow → wide. Absorb: wide first, then easing into the deepest pose. Rise and fall are not mirror images: the fall is usually a bit shorter and ends harder.

## Weight and centre of mass
CoM straight above the feet at take-off for a vertical jump; any offset makes it drift. On landing, the CoM keeps moving down after contact (the absorb), then up.

## Weapon (red)
The sword stays in the right hand. It can stay on the shoulder, lag behind on the rise and arrive late on the landing; it must not pull the body without a cause ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 6).

## Characters
- **Blue:** higher apex in body heights is not required; longer legs make a longer extension.
- **Purple:** deep crouch, longer hold, low jump, hard landing with a long absorb.
- **Green:** short crouch, quick extension, high jump relative to size, light landing.

## Common mistakes
- **Leaving the ground with bent legs** or bending the legs in the frame before take-off (Dawid's top jump rule).
- Even spacing on the rise and fall (floaty, no gravity).
- Landing frozen in one frame.
- Symmetric zig-zag leg pose for the whole flight.

## Sources
- [../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule), [../PRINCIPLES.md §6](../PRINCIPLES.md#6-jumps).
- [Pixel-art jump animation (ixill / Morita, Japanese)](https://note.com/ixill_morita/n/n2c68074660d9).
- Dong Chang, *Fixing stiff poses* (spread arms before a jump = anticipation) ([video](https://www.youtube.com/watch?v=gYsIgBFkaAg)).
