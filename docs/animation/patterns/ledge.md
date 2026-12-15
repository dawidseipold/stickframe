# Ledge hang and climb

Grabbing a ledge, hanging, and climbing up. The fighter keeps the item while climbing ([../MOTION_RULES.md §2](../MOTION_RULES.md#2-skeleton-back-and-items)).

![Red's ledge grab, hang and climb](../img/patterns/ledge.png)

v44 clips: `wallClimb` (101 frames, 2306 ms ≈ 138 ticks), `wallHang` (hang loop, 40 frames at 42 ms). Related: `wallLook*` (8 directions), jump-away candidates J03, J07, J10. In the hang, the sword hangs along the wall.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 `wallClimb` |
|---|---|---|---|
| Run in / take-off | Run or jump to the ledge, legs extend before leaving the ground | 6-12 | frames 0-7, ~14 |
| Reach and grab | Arms reach, hand catches, body swings in | 2-6 | ~2 |
| Hang | Body hangs, swing dies down, a readable hold | loop, 30-45 | ~44 (incl. one 270 ms ≈ 16-tick hold) |
| Pull, knee over, crawl | Arms pull, a knee over the edge, a low crawl | 40-60 | ~57 |
| Rise | Stand up from the crawl into stance | 15-22 | ~22 |

## Weight
Hanging: CoM straight under the hand. Pulling up: arms bend first, chest over the ledge, then a knee takes the weight, CoM moves over it, the legs push.

## Weapon (red)
The sword is never dropped: it hangs vertically along the wall during the hang and comes back to the shoulder in the rise. Which hand holds the ledge is not readable in v44; in the remake the grip must be explicit and continuous (the left hand is the free one; if he needs both hands, Dawid decides where the sword goes, see [../../OPEN_QUESTIONS.md](../../OPEN_QUESTIONS.md)).

## Characters
- **Blue:** the spear makes one-handed climbing natural; long reach.
- **Purple:** slow, heavy pull, legs scrabble.
- **Green:** no free hand: hooks the ledge with a blade's knuckle guard or forearm (ask Dawid).

## Common mistakes
- Hand slipping along the ledge.
- Instant pull-up with no weight shift.
- Item vanishing or switching hands.
