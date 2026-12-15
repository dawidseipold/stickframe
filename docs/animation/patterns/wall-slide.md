# Wall slide

Sliding down a wall while touching it. Same jump rules apply in the wall's local frame ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 3).

![Red's wall slide](../img/patterns/wall_slide.png)

v44 clip: `wallSlide40` (144 frames, 6447 ms; the slide loop is 112 frames at 47 ms). Related: `wallIdle`, `wallWalk`, `wallRun`.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Arrive | From the jump, reach for the wall | 20-35 | rise ~34 |
| Contact | Feet (and hand) touch, a short absorb | 4-8 | ~6 |
| Slide loop | Body against the wall, slow even descent, friction | loop | 47 ms frames |
| Ground contact | Feet reach the floor, absorb | 8-12 | ~11 |
| Recovery | Step away from the wall to stance | 20-30 | ~29 |

## Rules
- Contact points stay on the wall's surface; the body never sinks into it.
- The slide loop needs life: small hand or foot adjustments, the head checking down.
- Red has no wall jump (⚪ in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)).

## Weapon (red)
Sword in the right hand, away from the wall when possible; it must not clip into the wall.

## Characters
- **Blue:** long body, wide contact.
- **Purple:** fast slide (heavy), weak grip.
- **Green:** may use the blades to brake (sparks are FX), if Dawid wants it.

## Common mistakes
- Body floating off the wall or inside it.
- Frozen slide pose.
- Landing from the slide with no absorb.
