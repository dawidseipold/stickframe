# Idle and breathing

The pose a fighter returns to and holds between actions. It is on screen more than any other clip, so it carries the character's personality and must never look frozen.

![Red's idle and frame times](../img/holds_and_exposure.png)

v44 clip: `idle` (23 frames, 1750 ms ≈ 105 ticks, one breath). Top row of the picture: the body rises and sinks under the sword; the bar chart shows the frame times easing from ~98 ms at the ends of the breath to ~52 ms in the middle.

## Phases
| Phase | What happens | Start range (ticks) | Red v44 |
|---|---|---|---|
| Inhale | Chest and shoulders rise, hips stay | 45-75 | frames 0-11, ~52 ticks |
| Exhale | Chest settles, slight drop of the hips | 45-75 | frames 11-22, ~52 ticks |
| *Variation* | A weight shift, a grip adjustment or a glance, every few cycles | 20-40 | none |

A full breath of 1.5-2.5 s reads calm; under 1 s reads tired or nervous (use that for fatigue, [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md) `misc404`).

## Key poses
- **Stance:** confident, legs not too wide (red, [../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)). Centre of mass over the middle of the feet ([../img/centre_of_mass.png](../img/centre_of_mass.png), left).
- **Top of breath:** chest up 1-2 px at bake scale, shoulders up, sword rides up with the shoulder.
- **Bottom of breath:** the reverse; knees soften a little.

## Spacing
Slow in and slow out at both extremes: the ends of the breath are long, the middle is quick (exactly red's frame-time curve). Even spacing makes the idle look mechanical. In Stickframe set the spacing chart on the keys rather than changing frame times: 1/3, 2/3 ease on both sides works.

## Weight and centre of mass
The feet never slide. Hips move least, chest most, head follows the chest with a small delay. Keep the CoM inside the support (green bar in the CoM picture) on every frame.

## Weapon (red)
Sword stays on the right shoulder and moves with it; its tip lags the shoulder by 1-2 drawings (follow-through on a heavy item). Left hand relaxed at the side.

## Characters
- **Blue:** taller, the breath shows more in the long torso; spear upright or resting, its tip lagging.
- **Purple:** slower and deeper breath, belly moves (`belly` parameter in [../../CHARACTER_MODEL.md](../../CHARACTER_MODEL.md)); the hammer's weight pulls the stance wider.
- **Green:** quicker, springy idle (light, "cracked"), small bounce allowed; both blades ready, no free hand.

## Common mistakes
- A perfectly still hold, or a loop where the whole body scales up and down.
- Breathing that moves the feet or the hips as much as the chest.
- A loop with a visible jump at the seam (first and last frame not matching).
- Making the idle so busy that the opponent can't read when an attack starts.

## Sources
- Living holds, *moving hold*: [../12_PRINCIPLES.md §8](../12_PRINCIPLES.md#8-secondary-action), Richard Williams, *The Animator's Survival Kit*.
- Ease charts for slow parts: Dong Chang, *3 Easy Ways to Master Animation Timing* ([video](https://www.youtube.com/watch?v=13QIh7vsCpQ)).
