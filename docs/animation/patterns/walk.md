# Walk

The basic locomotion cycle. One foot is always on the ground. Personality lives in the walk more than anywhere else.

![Red's walk cycle](../img/walk_cycle.png)

v44 clip: `walk` (24 frames, all 44 ms ≈ 2.6 ticks; one step = 12 frames ≈ 32 ticks, one cycle ≈ 63 ticks). Hips peak on frames 6 and 18, the head one frame later (7 and 19): the head follows the hips.

## Phases (one step; the second step mirrors it)
| Pose | What happens | Start range (ticks, per step) |
|---|---|---|
| Contact | Front heel touches, legs widest, arms opposite to legs | 0 |
| Down | Weight lands, body lowest, knee bends | ~1/4 of the step |
| Passing | Support leg straight under the body, other leg passes | ~1/2 |
| Up | Heel lifts, body highest, pushes into the next contact | ~3/4 |
| Contact | Other foot | 28-36 ticks after the first contact |

A normal step is about 0.5 s (12 frames at 24 fps ≈ 30 ticks). Japanese TV practice puts the four poses **on threes** (contact, down, passing, up = 4 strong drawings per step) instead of six weaker drawings on twos ([Dong Chang](https://www.youtube.com/watch?v=1ofF88NOwgk)). Red's walk is on 1s at ~23 drawings/s; the remake should try the 4-poses-on-3s version.

## Spacing
The hips travel almost evenly forward (no stop at contact) but bob up and down: lowest at down, highest at up. Feet: a planted foot stays still in world space until it lifts; a swinging foot eases out of the lift and into the contact.

## Weight and centre of mass
CoM moves forward continuously and falls just ahead of the support foot before each contact (a walk is a controlled fall). Shoulders twist opposite to hips.

## Weapon (red)
Cocky, relaxed walk: natural leg extension, low foot lift, soft contact; no marching, stomping or constant lean back ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)). The sword stays on the shoulder and the body moves under it; the free (left) hand swings.

## Characters
- **Blue:** longer legs: same step time, longer step; or fewer steps per second for a loping gait. Spear carried, its tip bobbing late.
- **Purple:** wider base, more side-to-side weight shift, heavier down pose, longer step; hammer counterbalanced by leaning away from it.
- **Green:** shorter, quicker steps (try on 2s), light contact, a little bounce; both arms carry blades, so the arm swing is small and close to the body.

## Common mistakes
- Feet sliding during contact (check with a fixed ground marker, [../MOTION_RULES.md §6](../MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first) "floats / slides").
- Arms and legs on the same side moving together.
- Even up-and-down with no down pose: the walk loses weight.
- Copy-pasted second step (no variation in the head or arms over a long walk; Dong Chang: break the repetition).

## Sources
- Dong Chang, *Japanese vs Western walk* ([video](https://www.youtube.com/watch?v=1ofF88NOwgk)); *How I animate a scene* ([video](https://www.youtube.com/watch?v=s1yY4Z27dHs)).
- [12 steps to a great walk cycle (Pluralsight)](https://www.pluralsight.com/blog/tutorials/12-steps-walk-cycle-animation).
- Tsinghua 运动规律 textbook chapter on walks ([PDF](https://www.tup.tsinghua.edu.cn/upload/books/yz/099768-01.pdf)).
