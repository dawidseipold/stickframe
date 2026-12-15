# Animation production workflow (humans and AI)

How one animation goes from an idea to a baked sprite and game animation in Stickframe. It follows the way a Japanese TV anime studio moves a cut through production, adapted to our **3D in, 2D out** pipeline: poses on a 3D stickman, anime timing, generated inbetweens, physics and effects, then a bake to pixel art in the fixed style.

Read before using it: [PRINCIPLES.md](PRINCIPLES.md) (with every image), [12_PRINCIPLES.md](12_PRINCIPLES.md), [MOTION_RULES.md](MOTION_RULES.md), and the pattern for your move in [patterns/](patterns/README.md). Dawid's decisions in [../DECISIONS.md](../DECISIONS.md) win over this page.

## 0. The studio model and who does what
In a Japanese studio a cut passes through fixed hands, each with a check before the next ([pipeline overview, Kyoto prefecture](https://www.pref.kyoto.jp/sangyo-sien/mediastudy002.html); [roles, gamebiz](https://gamebiz.jp/news/427905); Dong Chang, [How I Animate a Scene from Beginning to End](https://youtu.be/s1yY4Z27dHs) and [Explaining all the Japanese animation terms](https://www.youtube.com/watch?v=Q7mq-ZwtxVw)):

脚本 script → 絵コンテ storyboard → レイアウト layout → 原画 key animation (rough, then clean "tie-down") → 演出 / 作画監督 checks → 動画 inbetweens and clean-up (following the key animator's time sheet and spacing charts) → 仕上げ colour → 撮影 compositing and camera → ラッシュ / リテイク review and retakes.

| Studio role | In Stickframe |
|---|---|
| 監督 / 演出 director, episode director (acting, staging, technical checks) | **Dawid**. Approves at the gates below. |
| 作画監督 animation director (keeps drawings on model) | **Dawid**, helped by the style rules ([../STYLE.md](../STYLE.md)) and the character model, which keeps every pose on model by construction. |
| 原画 key animator (keys, timing, spacing, time sheet) | The animator: Dawid or an AI through MCP ([../AI_AND_MCP.md](../AI_AND_MCP.md)). |
| 動画 inbetweener | The spacing / breakdown generator, overridden by hand where needed. |
| 撮影 compositing, camera | FX system, camera director, renderer ([../FX.md](../FX.md), [../CAMERA_DIRECTOR.md](../CAMERA_DIRECTOR.md), [../RENDERING.md](../RENDERING.md)). |
| ラッシュ / リテイク review | The review stage and its checklist (§13). |

**Gates.** Dawid approves at three gates. The animator stops and waits at each one.
- **Gate A, plan:** script and storyboard (stages 1-2). Mandatory for anything bigger than a single move ([../../CLAUDE.md](../../CLAUDE.md)). For a single move a one-line storyboard in the message is enough, but it is still shown before keys are made.
- **Gate B, motion:** key poses and timing played back without effects (stages 4-6). The studio equivalent is the rough genga check.
- **Gate C, final:** the full review without and then with effects (stage 13), before the bake.

Small fixes on an approved animation skip straight to the stage they touch and then Gate C.

## Stage overview
| # | Stage | Studio term | Output | Gate |
|---|---|---|---|---|
| 1 | Script | 脚本 | one sentence + beats | A |
| 2 | Storyboard / thumbnails | 絵コンテ | one line + one sketch per shot or phase | A |
| 3 | Layout | レイアウト | camera, distances, ground, contacts | (A for cinematics) |
| 4 | Key poses / extremes | 原画 | keys in the clip | B |
| 5 | Timing | タイムシート | holds, tame/tsume, exposure | B |
| 6 | Breakdowns | 中割り参考 | breakdown keys | B |
| 7 | Inbetweens | 動画 / 中割り | spacing per transition | |
| 8 | Physics pass | | CoM, balance, lag, contacts | |
| 9 | Exaggeration and smears | | exaggeration lane, smear tuning | |
| 10 | Effects and impact frames | 撮影 (effects) | FX lanes, impact sequence | |
| 11 | Events | | damage, hitboxes, launch, custom | |
| 12 | Camera (only if asked) | 撮影 (camera) | shots on the timeline | |
| 13 | Review | ラッシュ | problem list with frame numbers | C |
| 14 | Bake | | sprite sheet + game animation | |

Events are not in the classic anime pipeline; they are placed after the motion is approved because they bind to keys and named moments ([../EVENTS.md](../EVENTS.md)).

---

## 1. Script (脚本)
**What.** One sentence that says what happens and why it matters, then the beats in order.
Example: *"Red lunges and cuts the opponent who just whiffed; it should feel like a punishment."* Beats: stance → gather weight → pull back → lunge and cut → sword carries through → recover to the shoulder.

- **Entry:** a request from Dawid or a GitHub issue, the character, the slot in [../ANIMATION_STATUS.md](../ANIMATION_STATUS.md).
- **Exit:** one sentence, the beats, the matching pattern file, the game constraints if any (startup/active/recovery frames from the game design, cancel windows).
- **Editor / MCP:** Notes tab on the clip (the sentence and beats live there). MCP: `list_characters`, `list_animations`, `get_animation` to see what exists.
- **Checklist**
  - [ ] One sentence, not a paragraph.
  - [ ] Every beat is something the viewer **sees**.
  - [ ] The matching pattern in [patterns/](patterns/README.md) is named, and its per-character notes are read.
  - [ ] Nothing in the beats Dawid did not ask for (extra shots, extra effects, a different style).

## 2. Storyboard / thumbnails (絵コンテ)
**What.** One line per shot (cinematics) or per phase (a move), each with one sketch. Each line answers three questions: **what the viewer learns**, **where the weight is**, **what drives the motion**. Japanese animators act the move out (mirror, video, stopwatch) before drawing (Dong Chang, [How I Animate a Scene](https://youtu.be/s1yY4Z27dHs), [3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ)).

Example for red's forward lunge:
```
1 stance        learns: he is relaxed        weight: centred           drive: breathing
2 pull back     learns: a big cut is coming  weight: onto the back leg drive: hips turn away, sword leaves shoulder
3 lunge + cut   learns: it is fast and heavy weight: onto the front leg drive: back leg pushes, hips lead, sword lags then snaps
4 carry through learns: it connected         weight: front edge, hips drop drive: sword momentum
5 recover       learns: he is back in control weight: centred         drive: hips pull back, sword returns to the shoulder
```
- **Sketch** = a thumbnail. Best: a rough pose in the plugin captured with `render_contact_sheet`; acceptable: a frame from a v44 clip or a reference video frame (ghost layer via `import_reference`). Never a hand-drawn stickman in a different style.
- **Entry:** Gate-A script.
- **Exit:** Dawid's OK (Gate A). For a single move, the storyboard goes in the message to Dawid and work stops until he answers.
- **Editor / MCP:** Library (new clip from current pose), pose library, Notes; `import_reference` for reference video; `render_contact_sheet` for thumbnails.
- **Checklist**
  - [ ] One line + one sketch per shot or phase.
  - [ ] Every line names learns / weight / drive.
  - [ ] Every shot follows from the previous one ([MOTION_RULES.md §7](MOTION_RULES.md#7-cinematics)).
  - [ ] No shot, effect or camera move that Dawid did not ask for.
  - [ ] Reference attached for anything you have not animated before (video, a v44 clip, a pattern image).

## 3. Layout (レイアウト)
**What.** Where things are in space: camera (game camera for moves; a shot camera only for cinematics), distances to the opponent, the ground plane, walls, contact points (which foot is planted where, where the blade meets the target), start and end positions of the root. In a studio the layout fixes placement and camera notes before animation starts.

- **Entry:** Gate-A storyboard.
- **Exit:** a clip with the set: ground, opponent stand-in or hit target marker, start and end root positions, contacts marked on the frames where they happen.
- **Editor / MCP:** Viewport free view; markers (in/out, root motion) and support state per key ([../EDITOR_UI.md](../EDITOR_UI.md)); Direct mode only for cinematics. MCP: `set_pose` (root, pins), `get_pose`.
- **Checklist**
  - [ ] Ground fixed; the camera is not moving while you judge motion.
  - [ ] Distances match gameplay (reach of the move vs the hitbox the game expects).
  - [ ] Every planted foot and every two-handed grip is a pin, not "close enough".
  - [ ] Root motion separated from body sway ([../PHYSICS.md](../PHYSICS.md#7-root-motion-and-contacts)).
  - [ ] Cinematics: Dawid approved the shot list (part of Gate A).

## 4. Key poses / extremes (原画)
**What.** The poses that tell the story: start, extremes (the furthest point of each action: deepest crouch, furthest pull-back, contact, follow-through extreme), end. Work rough first and get the motion right before the details (Dong Chang works "fast and loose" and puts the drawing on model later).

- **Entry:** layout.
- **Exit:** one key per storyboard beat plus every extreme, each balanced and readable in silhouette.
- **Editor / MCP:** Animate mode, Pose tab (IK drag, hips-first posing, spine bend, mirror (for symmetric poses; the other facing is the same animation seen from the other side, [../RENDERING.md §5](../RENDERING.md#5-sprite-baking)), pose library), weapon grip A/B, layers (draw order: sword behind the head when turning). MCP: `add_key`, `set_pose`, `get_pose`.
- **Checklist**
  - [ ] Hips posed first, then chest, limbs, head, weapon ([PRINCIPLES.md §4](PRINCIPLES.md#4-weight-centre-of-mass-counterbalance)).
  - [ ] Silhouette test flat black on every key ([12_PRINCIPLES.md §3](12_PRINCIPLES.md#3-staging)).
  - [ ] Static keys balanced (CoM over the support); off-balance keys only where the body moves into them.
  - [ ] Clear line of action; no twinning ([12_PRINCIPLES.md §11](12_PRINCIPLES.md#11-solid-drawing)).
  - [ ] Weapon rules of the character (red: sword in the right hand on the right shoulder, left hand only for power moves, sword behind the head when turning).
  - [ ] Jumps: a key where the legs are straight **with the feet still on the ground** ([MOTION_RULES.md §4](MOTION_RULES.md#4-the-jump-rule)).
  - [ ] As few keys as tell the story; everything else is breakdowns or inbetweens.

## 5. Timing (タイムシート)
**What.** How long each key and hold stays on screen, written like an exposure sheet: holds on 1s / 2s / 3s, the tame (held, slow) parts and the tsume (snap) parts. Plan it, don't "vibe time" it: act it out with a stopwatch or film yourself and read the timecode (Dong Chang, [3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ)). Typical ranges per move are in the pattern files.

- **Entry:** keys.
- **Exit:** every key placed in drawings at the clip's authoring rate, holds set, a playback with linear or stepped inbetweens that already feels right.
- **Editor / MCP:** Timeline (keys with hold length, drawings + game ticks shown together, ms only as read-out), transport (step, loop, speed). MCP: `move_key`, `set_hold`.
- **Checklist**
  - [ ] Charge long, strike fast: wind-up several times longer than the strike ([12_PRINCIPLES.md §2](12_PRINCIPLES.md#2-anticipation)).
  - [ ] Strike and smear frames on 1s; normal motion on 2s; held poses longer and alive.
  - [ ] No holds on fours or longer except deliberate slow motion or a held pose that keeps living.
  - [ ] Matches the game's frame data for startup / active / recovery (ask Dawid if the design and the feel disagree).
  - [ ] Inbetween count chosen for meaning: none = violent, one = struck, two = twitch, more = deliberate ([PRINCIPLES.md §1](PRINCIPLES.md#1-timing-and-spacing-タイミング--ツメ)).

**→ Gate B** is after stage 6: show keys + breakdowns + timing, played without effects.

## 6. Breakdowns (中割り参考)
**What.** Extra poses between keys that shape **how** the motion gets from one key to the next: the arc, which part leads, a blink in a head turn. Add one wherever a move is too big for the inbetweener to bridge (Dong Chang marks them with a triangle on the drawing number).

- **Entry:** keys + timing.
- **Exit:** every big transition has a breakdown on the intended arc; no inbetween passes through the body.
- **Editor / MCP:** key type "breakdown", trajectory display of any joint and the weapon tip, onion skin. MCP: `add_key` (breakdown), `set_pose`.
- **Checklist**
  - [ ] Weapon tip and hand paths are arcs without unintended kinks or reversals.
  - [ ] Turns pass through readable intermediate poses (foreshortening, sword behind the head).
  - [ ] The leading part is right (hips lead a lunge, shoulder and head lead a spin kick, [Fisticuffs](https://www.youtube.com/watch?v=-HXx1fK415I)).

**→ Gate B: Dawid approves keys, breakdowns and timing.**

## 7. Inbetweens (動画 / 中割り) and spacing charts
**What.** The frames between keys, generated from a spacing chart per transition (Japanese ツメ指示 on the end drawing: ticks close = slow). Spacing changes meaning, not just smoothness.

- **Entry:** Gate B.
- **Exit:** every transition has a chosen preset or curve; hand overrides only where the generator is wrong.
- **Editor / MCP:** spacing presets (even, slow-in/out, favour A/B, halves 1/2-1/4-1/8, snap) and Bezier curve, chart shown as ticks next to the curve, inbetween overrides. MCP: `set_spacing`, `generate_inbetweens`.
- **Checklist**
  - [ ] No even spacing on a body unless intended ([12_PRINCIPLES.md §6](12_PRINCIPLES.md#6-slow-in-and-slow-out)).
  - [ ] Contacts preserved: planted feet do not slide, two-handed grips stay on the weapon.
  - [ ] Rotations go the intended way round (no ±180° flip).
  - [ ] Strikes: snappy start (few or no early inbetweens), ease only into the end pose or the absorb.

## 8. Physics pass
**What.** Balance and weight on top of the keyed motion: CoM correction on static frames, counterbalance for heavy items, item lag and overshoot, secondary motion, physics strength in % per moment.

- **Entry:** inbetweens.
- **Exit:** physics layer blended in, every static frame balanced, item lag reads.
- **Editor / MCP:** Physics tab (blend 0-200 %, instability, mass and inertia per character), balance assist, CoM display, item weight ([../PHYSICS.md](../PHYSICS.md)). MCP: `apply_balance`, `check_animation` (CoM outside support on static frames).
- **Checklist**
  - [ ] CoM over the support on every held frame; edge-of-support only while moving into it.
  - [ ] Heavy items lag at the start and overshoot at the end; light items follow the hand.
  - [ ] Follow-through: one overshoot and a settle, not a spring ([12_PRINCIPLES.md §5](12_PRINCIPLES.md#5-follow-through-and-overlapping-action)).
  - [ ] Physics does not fight the keys (A/B the layer on and off).

## 9. Exaggeration and smears
**What.** 2D cheats on the 3D rig for the fastest 1-3 frames: stretch, squash, a longer neck or arm; smears generated from velocity and acceleration, tuned or overridden.

- **Entry:** physics pass.
- **Exit:** exaggeration only where it sells force, invisible at normal speed; smears only on fast frames.
- **Editor / MCP:** exaggeration lane per bone ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)), FX tab smear settings ([../FX.md](../FX.md#2-smears-from-motion-automatic)). MCP: `set_pose` on the exaggeration channel (when exposed), `render_contact_sheet`.
- **Checklist**
  - [ ] Exaggeration on 1-3 frames, returns to rest, unnoticeable at speed ([12_PRINCIPLES.md §10](12_PRINCIPLES.md#10-exaggeration)).
  - [ ] Weapon length never changed.
  - [ ] Smears only on drawings held 1-2 frames; a smear on a frame held 3 is better replaced by one more inbetween (Dong Chang, [smears in Japanese animation](https://www.youtube.com/watch?v=5VgnF3QxTqM)).
  - [ ] Smears jagged, following the real path of the blade, never covering the impact ([../STYLE.md](../STYLE.md#4-rules)).

## 10. Effects and impact frames
**What.** Impact sequences (multi-frame, from hit force or manual), simulated fire, debris, smoke. Effects develop over time and change shape every frame ([PRINCIPLES.md §9](PRINCIPLES.md#9-effects-develop-over-time)).

- **Entry:** motion final.
- **Exit:** FX lanes set; impact sequence on the hit; nothing hides the action.
- **Editor / MCP:** FX tab and lanes (impact frames, shake, flash, fire, particles), reset history at cuts ([../FX.md](../FX.md)). MCP: none dedicated yet; use `get_animation` and `render_contact_sheet` to review.
- **Checklist**
  - [ ] Impact is a sequence, not one flash; shapes and timing follow [IMPACT_FRAMES.md](IMPACT_FRAMES.md).
  - [ ] Effects never on the character's eyes; smoke may cover the fighter only while he stands up at the end of a big explosion, never during impact frames ([MOTION_RULES.md §1](MOTION_RULES.md#1-general)).
  - [ ] Explosions start from the contact point, grow violently, break up, slow smoke takes over; each smoke mass moves at its own speed and none pops in or out (Dong Chang, [How to animate explosions](https://www.youtube.com/watch?v=LUeELkfGR-I)).
  - [ ] **Flash safety, best effort ([PRINCIPLES.md](PRINCIPLES.md#flash-safety-photosensitivity)):** aim for no more than 3 flashes per second (red and strong contrast above all), short flashing sections, no large high-contrast stripes or swirls; impact frames may exceed it. Following the Japanese broadcast "Pokémon check" and WCAG 2.3.1 (Dong Chang, [The Pokemon Check](https://www.youtube.com/watch?v=vZTH-oNk9KY); [WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)).

## 11. Events
**What.** Gameplay events bound to keys or named moments: damage, hitboxes, launch, custom variables and functions ([../EVENTS.md](../EVENTS.md)).

- **Entry:** motion approved at Gate B (events move with keys, so they come after the motion is stable).
- **Exit:** every event bound to a key or marker, hitboxes match the blade on the active frames, cancel windows set.
- **Editor / MCP:** event lanes, debug view. MCP: `add_event`, `check_animation` (events not bound to keys).
- **Checklist**
  - [ ] Active frames = the frames where the blade actually passes the target.
  - [ ] Launch and damage fire on the hit frame, not on the wind-up.
  - [ ] Cancel windows allow chaining before a full return to stance ([MOTION_RULES.md §5](MOTION_RULES.md#5-attacks)).

## 12. Camera (only if asked)
**What.** Shots on the timeline for ults and the skills that use a camera (e.g. a side zoom). In a studio, camera work is noted in the time sheet's camera column and done by compositing; Japanese action scenes sometimes hand-animate it (作画 T.U./T.B.).

- **Entry:** Dawid asked for a camera in this animation, and the shot list was approved at Gate A.
- **Exit:** only the approved shots.
- **Editor / MCP:** Direct mode, cameras as objects, follow / look-at, FOV, fisheye, filters, shutter, per-camera pixelation ([../CAMERA_DIRECTOR.md](../CAMERA_DIRECTOR.md)). MCP: none yet.
- **Checklist**
  - [ ] No shot nobody asked for.
  - [ ] Every shot follows from the previous one; the action stays readable in each.
  - [ ] Judge the motion without the camera first (stage 13).

## 13. Review (ラッシュ / リテイク)
Two passes, in this order. Use the **review-animation** skill ([../../.claude/skills/review-animation/SKILL.md](../../.claude/skills/review-animation/SKILL.md)). Output: a list of problems with frame numbers, each with the rule it breaks.

**Pass 1: silhouette, no effects, no camera.** Fixed ground, game camera, FX and camera off, flat or styled render.
1. Run `check_animation` (foot sliding, CoM outside support on static frames, weapon arc reversals, sudden side swaps, ±180° wraps, events not bound to keys).
2. `render_contact_sheet` without FX and camera; look at every frame.
3. Walk through the [PRINCIPLES.md §11 checklist](PRINCIPLES.md#11-checklist-before-showing-an-animation) and the pattern's common mistakes.
4. Left/right pair: check the other facing as its own animation (weapon in the anatomical hand, correct draw order) ([MOTION_RULES.md §5](MOTION_RULES.md#5-attacks)).
5. Jumps: compare the frames in [MOTION_RULES.md §4.9](MOTION_RULES.md#4-the-jump-rule) (foot before extension, last support frame, first three after take-off, apex, two before contact, first absorption frames).

**Pass 2: with effects, then camera.** Turn FX on one layer at a time, then the camera.
- Nothing hides the impact; peak brightness does not hide the whole action; flashes within the flash-safety guideline where reasonable.

**Diagnostics: what Dawid says → what to check first** (from [MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)):

| Dawid says | Check first | Usually fixed in stage |
|---|---|---|
| "Stands and waves" | Hip path, steps, shoulder twist and back vs the hand path; silhouette only. | 4, 6 |
| "Touches and pulls back" | Does the motion end exactly on contact? Do arm and torso continue the gesture? | 6, 8 |
| "Waves a fan" | Direction changes without preparation, weight transfer or heavy-item lag. | 4, 5, 8 |
| "Floats" / "slides" | Fixed ground point, camera off, compare support foot and root; separate intended slides. | 3, 7 |
| "Suddenly flips" | IK side change, hilt layer, passing through profile, ±180° wrap. | 6, 7 |
| "Everything is the same" | Compare clips without FX: steps, axis, weight distribution, event order, ending. | 2, 4 |
| "Can't see anything" | Turn off flash, smears, camera, fire; turn them on one by one. | 9, 10, 12 |
| "Too short" and "too slow" at once | Build the sequence out with readable events and pauses; keep fast parts fast. | 2, 5 |
| "Goofy" / "cardboard" | Too few frames on transitions, abrupt pose jumps, weapon forward-then-back, over-arched body. | 5, 6, 7 |
| "Inhuman" | Even spacing, no weight shift, no lag; use reference and physics. | 7, 8 |

**→ Gate C: Dawid approves the reviewed animation.** Report what you checked, not only what you changed ([../AI_AND_MCP.md §1](../AI_AND_MCP.md#1-rules-for-any-ai-working-on-animation)).

## 14. Bake
**What.** Render the approved animation to sprites in the house style and export the game animation with its events.

- **Entry:** Gate C.
- **Exit:** sprite sheet + timing + game animation with events, directions as decided ([../RENDERING.md](../RENDERING.md), [../DATA_FORMATS.md](../DATA_FORMATS.md)); [../ANIMATION_STATUS.md](../ANIMATION_STATUS.md) updated in the same PR.
- **Editor / MCP:** Bake mode (outputs, resolution, palette, preview of the sheet and the game animation). MCP: `bake`.
- **Checklist**
  - [ ] The baked sheet matches the style: three flat tones, nearest neighbour, eyes only, jagged smears ([../STYLE.md](../STYLE.md)).
  - [ ] Key-to-key timing survives at the game's 60 ticks (stepped holds preserved).
  - [ ] Events and phase boundaries survive the bake.
  - [ ] Both facings baked from the same animation; the left bake checked for draw order (weapon passing the head or a limb).
  - [ ] Status table updated; Dawid marks 🟢 only after he approves.

---

## Quick reference: the order inside one move
From [MOTION_RULES.md §1](MOTION_RULES.md#1-general): clear entry pose → gather weight → tension → sudden change → pass the contact point → reaction of the rest of the body → regain balance. Stages 4-6 build exactly this chain; stages 7-10 make it flow.

## Sources
- Dong Chang (key animator in Japanese TV anime), summarised in [RESOURCES.md](RESOURCES.md#dong-chang-japanese-tv-anime-practice): [How I Animate a Scene from Beginning to End](https://youtu.be/s1yY4Z27dHs), [3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ), [spacing and timing](https://www.youtube.com/watch?v=vSJ5lT_ma-E), [Animation Crash Course #1: The Hammer Swing](https://www.youtube.com/watch?v=14_zMyCk_Es), [Animating Dynamically and the Sakuga TU/TB](https://www.youtube.com/watch?v=AtJ38axsaTo), [Explaining all the Japanese animation terms](https://www.youtube.com/watch?v=Q7mq-ZwtxVw), [The Pokemon Check](https://www.youtube.com/watch?v=vZTH-oNk9KY)
- Anime production stages (Kyoto prefecture, Japanese): https://www.pref.kyoto.jp/sangyo-sien/mediastudy002.html
- 第二原画・動画・撮影 roles (gamebiz, Japanese): https://gamebiz.jp/news/427905
- P.A.WORKS, key planning for animators (Japanese): https://www.pa-works.jp/for-animator/tobibako/782/
- ツメ / タメ and 中割り (Japanese anime wiki): https://w.atwiki.jp/aniken/pages/38.html, https://w.atwiki.jp/aniken/pages/45.html
- WCAG 2.3.1 Three Flashes or Below Threshold: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
