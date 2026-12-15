# Animation principles (read before animating)

Tutorials, books and talks to learn from are in [RESOURCES.md](RESOURCES.md).

This is the mandatory reading for anyone, human or AI, who makes or edits an animation in Stickframe. Look at every picture. The concrete rules from Dawid's reviews are in [MOTION_RULES.md](MOTION_RULES.md); the look is in [../STYLE.md](../STYLE.md).

**Target:** realistic motion on stickmen, timed like Japanese action animation. Not goofy, not cardboard. Every frame flows into the next.

---

## 1. Timing and spacing
**Timing** = how long something takes (number of frames between keys, how long a pose holds).
**Spacing** = how far the body moves between two consecutive frames. Same timing, different spacing → completely different feel.

![Spacing charts](img/spacing_charts.png)

- *Even* spacing = mechanical, constant speed. Almost never right for a body.
- *Slow in / slow out* (frames bunched near the keys) = natural start and stop.
- *Favour start* (1/2, 1/4, 1/8 toward the start) = eases out of a pose, then accelerates: wind-up into strike.
- *Favour end* = arrives fast and settles: landing, block.
- Stickframe spacing charts are written as halves: 1/2 puts the inbetween halfway, 1/4 a quarter, 1/8 an eighth. Dawid thinks in these, not in milliseconds.

## 2. Holds on 1s, 2s, 3s
A drawing held for 1 frame (on ones), 2 frames (on twos) or 3 (on threes). Anime mixes them: fast action on ones, normal motion on twos, held poses longer.

![Holds on ones, twos, threes](img/holds_ones_twos_threes.png)

- The game runs at any FPS; key-to-key timing is preserved, so the stepped feel survives.
- 24 fps is **not** a rule (Dawid). Use as many frames as smoothness needs.
- A held pose must **keep living**: tiny drift, breathing, growing glow. A dead freeze reads as a bug.

## 3. Charge long, strike fast
The anticipation (wind-up) gets many frames; the strike gets very few; then follow-through and recovery.

![Charge long, strike fast](img/charge_long_strike_fast.png)

- The long, living hold builds tension; the jump to the strike sells speed.
- Five nearly equal frames for a fast gesture **slow it down** visually. Add frames where readability is missing (bend → extension), leave a fast jump through the middle of the arc.
- Before a fast swing, put 2–3 **accelerating** frames (favour-start spacing) so the swing doesn't pop.
- Wind-up pose before a strike: body fairly straight, weapon raised straight and ready to hit, not held in front, not over-arched.

## 4. Weight, centre of mass, balance
Every pose has a centre of mass (CoM). If it is not above the support (feet on ground), the body must be falling or moving into the step.

![Centre of mass over the support](img/centre_of_mass.png)

- Hips carry the weight. Move the hips first, the rest follows.
- A static pose with the CoM outside the feet looks wrong even if the viewer can't say why.
- Stickframe shows the CoM and flags unbalanced static frames ([../PHYSICS.md](../PHYSICS.md)).

## 5. Counterbalance with a heavy weapon
A heavy item far from the body pulls the CoM. The body compensates: lean, step, lift the opposite leg.

![Counterbalance](img/counterbalance_heavy_weapon.png)

- Swinging red's heavy sword far back → lean forward / lift the front leg (Dawid's example).
- Heavy items **lag**: they start later than the hand and overshoot at the end (overlapping action). Light items (green's blades) follow the hand closely.
- Separation and compensation in strikes: the body part that strikes separates from the body, the rest compensates in the opposite direction ([Cascadeur article](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation)).

## 6. Arcs and weapon continuity
Living things move in arcs. Weapons trace continuous arcs.

![Weapon arcs](img/weapon_arcs.png)

- **Never** swing forward and then back for no reason. The blade keeps the rotation direction of the body spin; it reverses only as a deliberate wind-up.
- Check the path of the weapon tip over the whole move (Stickframe can draw it). Kinks and reversals in the path are errors unless intended.
- Angle wrap around ±180° causes sudden flips; the evaluator unwraps angles, but check it.

## 7. Jumps: phases
A jump is a chain of phases; each phase has its own timing.

![Jump phases](img/jump_phases.png)

anticipation (compression) → push (foot stays planted until it leaves) → rise (trailing leg stays long) → apex (short hang) → fall → contact prep (front foot leads) → landing absorption (hips drop, knees bend, item settles late) → recovery. Full rule in [MOTION_RULES.md](MOTION_RULES.md#4-the-jump-rule).

## 8. Smears
Smear frames fake motion blur in 2D: a stretched or multiplied shape for 1–2 frames during very fast motion.

![Smear types](img/smear_types.png)

- Stickframe generates them from velocity/acceleration ([../FX.md](../FX.md)); you tune or override them.
- Smears live on fast frames only; never on holds; never covering the impact.
- The house style uses jagged smears (see [../STYLE.md](../STYLE.md)).

## 9. Exaggeration (2D tricks on a 3D rig)
2D animators stretch anatomy for one or two frames to sell force: a longer neck on an uppercut, a stretched arm on a punch, a squashed body on landing, a longer nose on the hit face.

![Exaggeration](img/exaggeration.png)

- Done on the **exaggeration layer** per frame, never in the base keys ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)).
- Lasts 1–3 frames, then returns. If you can notice it at normal speed, it's too much.
- Don't change an item's real length to fit the frame. Foreshortening is perspective, not scaling.

## 10. The 12 principles, short
| Principle | In Stickframe terms |
|---|---|
| Squash and stretch | Exaggeration layer on landings and impacts; stickman limbs stretch 1–2 frames. |
| Anticipation | Long, living wind-up holds. |
| Staging | One clear action at a time; check the silhouette (render flat black). |
| Straight ahead / pose to pose | Pose to pose with keys; physics adds the straight-ahead parts. |
| Follow-through and overlapping | Item lag, spine and arms settle after the stop; physics layer. |
| Slow in / slow out | Spacing charts. |
| Arcs | Tip paths, no reversals. |
| Secondary action | Free hand, head, breathing on holds. |
| Timing | Holds on 1s/2s/3s, charge long / strike fast. |
| Exaggeration | Exaggeration layer, impact frames. |
| Solid drawing | 3D rig: poses read from the chosen camera angle; avoid twinning (both limbs identical). |
| Appeal | Personality per character (red: confident, cocky). |

## 11. Checklist before showing an animation
1. Watch it with FX and camera **off**. Silhouette only. Is the action readable?
2. Feet: do planted feet stay planted (except marked slides)?
3. CoM: any unbalanced static frame?
4. Weapon tip path: any unintended reversal or jump?
5. Holds: are they alive?
6. Timing: is the wind-up long and the strike short?
7. Then turn FX on, one layer at a time. Nothing hides the impact.
8. Render a contact sheet and look at it.

## Sources
Full list of tutorials, books and talks: **[RESOURCES.md](RESOURCES.md)**. Sources used for this page:

- The 12 principles in games: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- Separation and compensation in strikes (Cascadeur): https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation
- Centre of mass and balance (Cascadeur): https://cascadeur.com/learn/physics/the_center_of_mass_and_balance
- Fulcrum points (Cascadeur): https://cascadeur.com/help/tools/physics_tools/fulcrum_points
- Melee attacks in pixel art: https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks
- Anatomy of an enemy attack (Dark Souls 3): https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3
- Smear frames: https://en.wikipedia.org/wiki/Smear_frame and https://www.bloopanimation.com/the-art-of-smear-frames/
- Timing and spacing: https://www.pluralsight.com/resources/blog/software-development/character-animation-fundamentals-timing-spacing
- Spacing charts: https://learn.foundry.com/modo/content/help/pages/animation/tools/spacing_chart.html
- Fighting-game combo animation (Guilty Gear style): https://80.lv/articles/animating-guilty-gear-inspired-fighting-game-combo-in-maya/

All pictures in `img/` were drawn for this repository.
