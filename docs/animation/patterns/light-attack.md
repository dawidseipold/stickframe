# Light attack

A quick strike with short startup, used to poke and chain. It still follows "charge long, strike fast", only shorter.

![Charge long, strike fast](../img/charge_long_strike_fast.png)

![Spacing and arc of the sword tip](../img/spacing_and_arcs.png)

v44 clip: `attack1` (*Wypad*, forward lunge; 13 frames, 886 ms ≈ 53 ticks). Frame times: 93, 49, 83, 92, 46, **23, 34**, 87, 59, 62, 68, 79, 111 ms. The sword tip overshoots past the hit position on the frame after it (frame 7 beyond frame 6) before coming back: follow-through. Red's v44 clips have no light/heavy split ([../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)); this clip is the reference for the shape of a light ground attack.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 `attack1` |
|---|---|---|---|
| Stance | | | frame 0 |
| Anticipation | Pull back, weight onto the back foot, hips turn away | 6-12 | 1-4, ~16 |
| Strike | 1-2 drawings, widest spacing, smear allowed | 1-2 | 5, ~1 |
| Hit / active | Contact pose, arm and sword extended | 2-3 | 6, ~2 |
| Follow-through | Tip passes the hit, body keeps going, eased | 6-10 | 7-8, ~9 |
| Recovery | Back to stance; chainable before it ends | 12-20 | 9-12, ~19 |

Red's anticipation is about 4.7× the strike (270 ms vs 57 ms). How long a startup is depends on the move and the character; the one rule is that **a light attack starts faster than the heavy one** (Dawid, [../../DECISIONS.md](../../DECISIONS.md)). Exact frame data is set per move and lives on the event track ([../../EVENTS.md](../../EVENTS.md)).

## Key poses
Wind-up (sword back, body forward: [../img/centre_of_mass.png](../img/centre_of_mass.png) middle), hit (full extension, back leg stretched), follow-through extreme.

## Spacing
Anticipation eased (narrow), strike with no inbetweens or one (the 中無し "no inbetween" of Japanese practice), follow-through eased out. The tip path is an arc without kinks ([../MOTION_RULES.md §7](../MOTION_RULES.md#7-cinematics) last point).

## Weight and centre of mass
Hips lead: the hips move forward before the arm swings. Separation: shoulders and hips turn at different times ([Cascadeur](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation)). Back leg stretches behind to counterweight the sword.

## Weapon (red)
One hand (right). The motion ends **on** contact only if the body continues the gesture after it; "touches and pulls back" is the commonest note ([../MOTION_RULES.md §6](../MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)). Chaining must be possible before a full return to stance ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)).

## Characters
- **Blue:** a quick spear poke: short pull, long extension; the reach does the work, less body travel.
- **Purple:** even the light attack carries the hammer's weight: longer startup, shorter arc (a jab with the handle or a short swing; ask Dawid).
- **Green:** the fastest: very short anticipation, two blades can alternate for chains.

## Common mistakes
- Even spacing through the swing ("waves a fan").
- The arm swings, the body stands still ("stands and waves").
- Smears on held frames or covering the hit.
- Returning to the exact stance before any chain window.

## Sources
- Dong Chang, *Fisticuffs* (wind-up held, strike in 2 drawings, felt not seen) ([video](https://www.youtube.com/watch?v=-HXx1fK415I)).
- Mariel Cartwright, GDC *Fluid and Powerful Animation within Frame Restrictions* ([GDC Vault](https://gdcvault.com/play/1020575/Animation-Bootcamp-Fluid-and-Powerful)).
- [Frame data in fighting games](https://dev.to/wtschmidt/frame-data-in-fighting-games-40ie).
