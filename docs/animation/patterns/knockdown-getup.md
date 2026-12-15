# Knockdown and get-up

The fighter really goes down (knees, support, delayed get-up), then stands up ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)). In the plugin the fall itself is the **ragdoll** ([../../PHYSICS.md](../../PHYSICS.md)); the hit before it and the get-up after it are animated.

![Red's ground poise break and get-up](../img/patterns/knockdown.png)

v44 clip: `groundBreak` (79 frames, 2902 ms ≈ 174 ticks). Related: `airBreak` (in the air: loses control, keeps horizontal velocity, falls limp), `misc404`/`misc405` (fatigue, loss of balance).

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Hit | Impact, body snaps | 3-5 | ~4 |
| Stagger | Steps back, balance lost, knees give | 10-18 | 14 frames, ~16 |
| Fall | To knees, then down; support hand if any | 8-12 (ragdoll in the plugin) | ~10 |
| Down | Lying, a held pose with small motion | 40-90 | 28 frames, ~86 |
| Get-up | Roll or push up, knees under the body, stand | 20-36 | 18 frames, ~36 |
| Recovery | Into stance | 8-12 | ~11 |

Quick get-up (poise left) and slow get-up (after ragdoll) are separate slots in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md). The get-up must start from whatever pose the ragdoll ended in.

## Weight
Going down: knees first, then hips, then torso. Getting up: a support (hand, knee) takes the weight before the legs extend; CoM over the support at each stage.

## Weapon (red)
He keeps the sword (items stay in the hand unless the design drops them). Effects may cover him briefly while he stands up at the end of a big explosion, never during impact frames ([../MOTION_RULES.md §1](../MOTION_RULES.md#1-general)).

## Characters
- **Blue:** long fall, long limbs to gather on the get-up.
- **Purple:** heavy thud; slow get-up using the hammer as support (ask Dawid).
- **Green:** quick kip-up or roll.

## Common mistakes
- Falling stiff like a plank.
- Standing up with no support pose (levitating).
- Get-up that ignores the ragdoll's end pose.
