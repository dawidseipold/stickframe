# Air attacks (each direction)

Attacks during a jump. The air has 8 directions served by 5 animations (forward, up-forward, down-forward, up, down), each light and heavy; there are no back attacks ([../MOTION_RULES.md §5](../MOTION_RULES.md#5-attacks)). Every direction keeps the same law: a held wind-up in the air, a one- or two-drawing strike, a readable follow-through, then a real landing.

![Red's air attacks by direction](../img/patterns/air_attacks.png)

v44 clips: `air1` (up), `air2` (forward), `air3` (down-forward), `air4` (down), `air0` (up-forward, reference only: the slot was empty for red in v45). Each clip contains its own jump and landing; **the take-offs in these clips were not reviewed** against the jump rule, use [standing-jump.md](standing-jump.md) for those.

## Measured phases (red v44, ticks ≈ ms × 0.06)
| Direction | Anticipation | Strike + hit | Follow-through | Landing absorb | Notes |
|---|---|---|---|---|---|
| Up `air1` | ~10 (wind-up hold 72 ms) | ~3 | ~18 (held) | ~12 | Sword straight up, body stretched |
| Forward `air2` | ~11 | ~2 | ~13 | ~9 | Body almost horizontal on the hit |
| Down-forward `air3` | ~20 | dive ~16 | | slide ~23 | Whole body dives with the sword; the landing is part of the attack |
| Down `air4` | ~24 | plunge ~10 | | ~27 | Sword down, plunge, hard contact |

## Phases (start ranges)
| Phase | Light (ticks) | Heavy (ticks) | What happens |
|---|---|---|---|
| From the jump | | | Starts in the current air pose, keeps horizontal velocity |
| Wind-up | 4-8 | 10-24 | Body gathers against the strike direction; held (tame) |
| Strike | 1-2 | 1-2 | Widest spacing, smear allowed |
| Hit | 1-3 | 2-4 | |
| Follow-through | 6-12 | 12-20 | Body rotates with the swing, keeps flying |
| Landing | see [landing.md](landing.md) | | Down / down-forward: commit, heavy landing |

## Weight and centre of mass
No ground to push from: the counter-motion comes from the body itself. A strike forward pulls the legs back; a strike down tucks the legs; a strike up stretches the whole body (the legs hang). Horizontal momentum stays ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 6).

## Weapon (red)
Right hand for all light directions; the **down plunge is a power move**, the left hand joins ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)). Fast fall and down attack must look different ([fast-fall.md](fast-fall.md)).

## Characters
- **Blue:** air pokes in each direction; the spear is long, so a down attack is a stab, not a plunge.
- **Purple:** air hammer swings with huge wind-ups; down = falling slam.
- **Green:** many short air hits, spins; two blades can strike in two directions at once.

## Common mistakes
- The sword pulls the body like a magnet without a cause.
- Losing horizontal speed at the strike.
- Landing that ignores the attack pose (snapping back to a jump pose before contact).
- Air block and air attack sharing the same wind-up.

## Sources
- [../MOTION_RULES.md §4-5](../MOTION_RULES.md#5-attacks); Dong Chang, *Fisticuffs* ([video](https://www.youtube.com/watch?v=-HXx1fK415I)).
