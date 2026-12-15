# Animation principles (read before animating)

Tutorials, books and talks to learn from are in [RESOURCES.md](RESOURCES.md).

**Next reads:** each of the 12 principles in depth, with pictures: [12_PRINCIPLES.md](12_PRINCIPLES.md). The step-by-step process from script to bake: [WORKFLOW.md](WORKFLOW.md). Phase breakdowns per move (walk, run, jumps, attacks, block, reactions...): [patterns/](patterns/README.md).

This is the mandatory reading for anyone, human or AI, who makes or edits an animation in Stickframe. Look at every picture. The concrete rules from Dawid's reviews are in [MOTION_RULES.md](MOTION_RULES.md); the look is in [../STYLE.md](../STYLE.md).

**About the pictures.** Every figure here is a real frame of Dawid's red character, rendered by the prototype in the house style, with the frame times as he set them. They are the reference for how our stickman looks and moves. Diagrams on top (dots, lines, timing bars) were measured from those frames, not drawn by hand. (Clips are from the v44 prototype; the motion is the reference, the plugin will redo them in 3D.)

**Target:** realistic motion on stickmen, timed like Japanese action animation. Not goofy, not cardboard. Every frame flows into the next.

---

## 1. Timing and spacing (タイミング / ツメ)
**Timing** = how long each drawing stays on screen. **Spacing** = how far things move between two drawings. Same timing, different spacing → completely different feel.

Japanese animators call the contrast between slow and fast parts **tame and tsume** (タメ・ツメ): hold back (tame) and then snap (tsume). The key animator marks it on the key drawing with a small gauge (ツメ指示, Richard Williams calls it a "chart"), e.g. `├┼┼─┼───┼───────┤`: close marks = slow, wide marks = fast. Our spacing charts (1/2, 1/4, 1/8) are the same idea.

![Spacing and arc of the sword tip](img/spacing_and_arcs.png)

- *Even* spacing = mechanical. Almost never right for a body.
- Slow out of a pose (close spacing), fast through the middle (wide), slow into the next pose (close).
- Wide spacing on very few frames reads as power; close spacing on many frames reads as weight or caution.
- Adding inbetweens changes meaning, not just smoothness: none = a violent hit, one = struck, two = a twitch, more = a deliberate move.

## 2. Holds and exposure (1s, 2s, 3s)
A drawing can be held for 1 frame (on ones), 2 (on twos) or 3 (on threes). Anime mixes them: the strike on ones, normal motion on twos, held poses longer.

![Holds and exposure](img/holds_and_exposure.png)

- The game runs at any FPS; key-to-key timing is preserved, so the stepped feel survives.
- 24 fps is **not** a rule (Dawid). Use as many frames as smoothness needs; Dawid's clips run at 15-100 ms per frame depending on the moment.
- A held pose must **keep living**: breathing, small drift, growing glow. Red's idle eases its frame times in and out like a breath. A dead freeze reads as a bug.

## 3. Charge long, strike fast
The wind-up (anticipation, tame) gets most of the time; the strike gets one or two frames (tsume); then follow-through and recovery.

![Charge long, strike fast](img/charge_long_strike_fast.png)

- In red's forward attack the wind-up is about 270 ms and the swing plus hit about 57 ms.
- Five nearly equal frames for a fast gesture **slow it down** visually. Add frames where readability is missing (the bend before the extension), keep a fast jump through the middle of the arc.
- The swing frame carries the smear; the hit frame can be an impact frame.
- Wind-up pose before a strike: body fairly straight, weapon raised straight and ready to hit, not held in front, not over-arched.

## 4. Weight, centre of mass, counterbalance
Every pose has a centre of mass (CoM). A held pose is balanced when the CoM is above the support (between the feet). A heavy item far from the body pulls the CoM, so the body compensates.

![Centre of mass and counterbalance](img/centre_of_mass.png)

- Hips carry the weight. Move the hips first, the rest follows.
- Sword far back → hips and chest go forward. Sword far forward → back leg stretches behind, hips drop. (Dawid's rule: a heavy swing makes the body rebalance, e.g. lift or plant a leg.)
- A pose with the CoM at the edge of the support is only OK while the body is moving into it (a lunge, a run).
- Heavy items **lag**: they start later than the hand and overshoot at the end. Light items (green's blades) follow the hand closely.
- Separation and compensation: the striking part separates from the body, the rest compensates in the opposite direction ([Cascadeur](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation)).

## 5. Arcs and weapon continuity
Living things move in arcs; a weapon tip traces one continuous path (see the sword-tip path in §1).

- **Never** swing forward and then back for no reason. The only reversal is the deliberate wind-up before the strike, and the recovery back to the shoulder after it.
- The blade keeps the rotation direction of the body spin.
- Check the tip path over the whole move (Stickframe draws it). Kinks are errors unless intended.

## 6. Jumps
A jump is a chain of phases with very different timing. Study red's standing jump frame by frame:

![Standing jump](img/jump_phases.png)

- **The spring rule:** the body crouches (anticipation, often a held crouch = tame), then the **legs straighten while the feet are still on the ground** (extension). Only when the legs are long do the feet leave the ground. A character must never leave the ground with bent legs, and must never bend the legs suddenly in the frame before take-off.
- Rise slows into the apex (close spacing at the top, a short hang), the fall speeds up.
- Before contact the legs reach for the ground; contact is absorbed over several frames (hips drop, knees bend, the sword arrives late), then a longer recovery.

A jump from a run keeps the run's momentum:

![Jump from a run](img/run_jump.png)

- It starts **in** the run, no stance in between. The last step is longer and lower, then the legs extend while the foot pushes.
- Horizontal speed is kept through the flight; the landing turns it into a slide with shrinking spacing before standing up.
- Full rule list: [MOTION_RULES.md §4](MOTION_RULES.md#4-the-jump-rule).

## 7. Runs and walks
Each character runs and walks differently, but the principles stay the same.

![Run cycle](img/run_cycle.png)

- A run has a **down** pose right after contact (the body compresses like a spring), then a push and a short airborne pose. Keep the up-and-down small: a run goes forward, not up.
- Miyazaki's rule of thumb: a 6-frame stride on twos with no airborne frame feels heavy and powerful; adding an airborne frame makes it lighter; very long strides with long air time lose the sense of gravity ([Animation Obsessive](https://animationobsessive.substack.com/p/hayao-miyazaki-on-running)). Choose per character.
- Red's run: low, long legs, forward lean, sword dragged behind.

![Walk cycle](img/walk_cycle.png)

- A walk always has one foot on the ground. Contact and passing poses, a small regular bob of the hips.
- Personality lives in the walk: red is relaxed and cocky, the sword stays on the shoulder and the body moves under it.

## 8. Smears and impact frames
Smears fake motion blur in 2D: one jagged shape for the path of a fast sword or limb, for 1-2 frames. Impact frames are one or a few frames of an inverted or flat look on the hit.

![Smears and impact frames](img/smears.png)

- Stickframe generates smears from velocity and acceleration ([../FX.md](../FX.md)); you tune or override them.
- Smears only on fast frames, never on holds, never covering the impact.
- Impact frame shapes, palettes and timing, studied frame by frame from the new *One Piece*: [IMPACT_FRAMES.md](IMPACT_FRAMES.md).
- Takashi Hashimoto (effects animator): whether you show the contact frame or skip it changes how painful a hit feels; sell force with a displaced or blurred frame and a reaction hold.

## 9. Effects develop over time
Big effects grow, break up and fade; every frame changes shape.

![Explosion development](img/explosion_development.png)

- Source → violent growth → readable fire masses → break-up → slower smoke.
- Hashimoto's rules: design effects as silhouettes that change clearly every frame, vary density and scale, break repetition, draw the climax frame first and build towards it, keep effects off the character's eyes.

### Flash safety (photosensitivity)
Dawid's decision (2026-12-15): we follow the broadcast standard **as far as we reasonably can**, to be friendly to photosensitive players. It is the rule Japanese TV adopted after the 1997 Pokémon incident and the one in WCAG 2.3.1. It is best effort, not a hard limit: the game shows an epilepsy warning at start, and we don't go absurd (no slowing impacts down or adding motion blur just to pass it). Impact frames ([IMPACT_FRAMES.md](IMPACT_FRAMES.md)) may exceed it when the hit needs it.
- **No more than 3 flashes in any one second.** A flash is a strong change of brightness and back (white↔black, dark↔bright), counted over the whole screen. Saturated **red** flashes are the most dangerous; avoid them most.
- **Keep flashing sections short** (a burst, not seconds of strobing).
- **No large high-contrast regular patterns:** stripes, swirls, checkerboards or concentric rings over a large part of the screen, moving or still.
- Ways to stay inside the limit: fewer flashes, hold each flash longer, make it smaller than the screen, lower its contrast, blend it (transparency, after-image) instead of a hard cut.
- `check_animation` should report it as a warning, not an error ([../AI_AND_MCP.md](../AI_AND_MCP.md)); until then check it by eye in the review ([WORKFLOW.md](WORKFLOW.md) stages 10 and 13) and fix it where it costs nothing.

Sources: Dong Chang, [The Pokémon check](https://www.youtube.com/watch?v=vZTH-oNk9KY); [WCAG 2.3.1 Three Flashes or Below Threshold](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html).

### Exaggeration (2D tricks on a 3D rig)
2D animators stretch anatomy for 1-3 frames to sell force: a longer neck on an uppercut, a stretched arm on a punch, a squashed body on landing. In Stickframe this lives on the exaggeration layer ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)), never in the base keys. If you notice it at normal speed, it's too much. Don't change an item's real length to fit the frame. (No picture yet: the prototype's 2D rig can't show it well; add one from the plugin once it exists.)

## 10. The 12 principles, short
One line each; the full version with mistakes and pictures is [12_PRINCIPLES.md](12_PRINCIPLES.md).

| Principle | In Stickframe terms |
|---|---|
| Squash and stretch | Exaggeration layer on landings and impacts; stickman limbs stretch 1–3 frames. |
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
7. Then turn FX on, one layer at a time. Nothing hides the impact. Flashes within the [flash-safety](#flash-safety-photosensitivity) guideline where reasonable.
8. Render a contact sheet and look at it.

The full review order, with the diagnostics mapped to the stage that fixes them, is [WORKFLOW.md §13](WORKFLOW.md) and the [review-animation skill](../../.claude/skills/review-animation/SKILL.md).

## Sources
Full list of tutorials, books and talks: **[RESOURCES.md](RESOURCES.md)**. Sources used for this page:

- Tame / tsume and the tsume gauge (Japanese): https://w.atwiki.jp/aniken/pages/38.html
- Hayao Miyazaki on running: https://animationobsessive.substack.com/p/hayao-miyazaki-on-running
- Takashi Hashimoto, effects animation talk (CEDEC 2011, Japanese): https://www.gigazine.net/news/20111019_anime_effect_cedec2011/
- Timing and spacing in anime (Full Frontal): https://fullfrontal.moe/animation-fundamentals-timing-and-spacing/
- Pixel-art jump phases (ixill, Japanese): https://note.com/ixill_morita/n/n2c68074660d9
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

All pictures in `img/` are frames of Dawid's red character from the prototype, with measurements added for this repository.
