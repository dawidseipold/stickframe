# Landing (light and heavy)

Turning downward speed into a standing pose. A light landing absorbs a normal jump; a heavy landing absorbs a fast or long fall.

![Light vs heavy landing](../img/patterns/landing.png)

v44 references: the end of `jump` (frames 48-70, light) and the end of `fastDrop` (heavy). Measured: `jump` lands from ≤936 px/s and absorbs in 6 frames (122 ms ≈ 7 ticks) before a 361 ms recovery; `fastDrop` lands at 1150-2325 px/s, absorbs over 222 ms (≈ 13 ticks) and holds the deepest pose 165 ms (≈ 10 ticks) before rising. There is no separate landing clip yet (🔴 in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)).

## Phases
| Phase | Light (ticks) | Heavy (ticks) | What happens |
|---|---|---|---|
| Contact prep | 2-4 | 1-2 | Front foot ahead of the hip, then down; back leg behind |
| Contact | 1 | 1 | First touch; heavy: both feet or foot + hand |
| Absorb | 5-10 | 10-16 | Hips drop, knees bend, torso keeps going, weapon arrives late |
| *Hold* | 0-2 | 6-12 | Deepest pose held (heavy only) |
| Recovery | 12-24 | 18-30 | Rise to stance |

## Spacing
Wide spacing into contact (falling fast), then quickly narrowing in the absorb. The deepest pose is eased into, never hit at full speed. At horizontal speed add a run-out or slide with shrinking spacing ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 8).

## Weight and centre of mass
CoM keeps moving down for several drawings after contact. The heavier the landing, the lower and wider the base.

## Weapon (red)
The sword arrives after the body: it lands or swings down one or two drawings after the hips stop. In a heavy landing the sword may touch or nearly touch the ground; it returns to the shoulder in the recovery.

## Characters
- **Blue:** long legs absorb more; a tall figure bends further.
- **Purple:** every landing is heavy; ground shake belongs to FX and camera, not to the base animation.
- **Green:** light landings, quick recovery, can roll out.

## Common mistakes
- Stopping the whole figure in one frame.
- Absorb with no delay on the weapon and the torso.
- Landing feet sliding (mark intended slides).
- Same landing for a short hop and a long fall.

## Sources
- [../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) points 7-8.
- [Pixel-art jump animation (ixill / Morita, Japanese)](https://note.com/ixill_morita/n/n2c68074660d9) (landing squash).
