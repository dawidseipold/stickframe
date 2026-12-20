# Physics and balance

Stickframe's physics is a **helper for the animator**, not a replacement. Keys stay the truth; the physics layer adds what hand-keying gets wrong or forgets (weight shift, balance, follow-through of heavy items) and can be turned up or down per moment. The same rig is also simulated fully at runtime as a ragdoll.

> Reading: [Cascadeur, centre of mass and balance](https://cascadeur.com/learn/physics/the_center_of_mass_and_balance), [fulcrum points](https://cascadeur.com/help/tools/physics_tools/fulcrum_points), [separation and compensation in strikes](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation). See also the pictures in [animation/PRINCIPLES.md](animation/PRINCIPLES.md).

## 1. Mass model
- Every body segment has a mass derived from the character's **weight** and **thickness** parameters ([CHARACTER_MODEL.md](CHARACTER_MODEL.md)), using standard human segment ratios (head ~8 %, trunk ~50 %, upper arm ~3 %, forearm+hand ~2 %, thigh ~10 %, shin+foot ~6 %; tunable table, not hard-coded).
- Every **item** (weapon, prop) has its own mass, its own centre of mass along its length and its moment of inertia. Red's slab sword is about **5 kg with the centre of mass towards the tip** (Dawid, 2026-12-15); green's two blades are light. Item mass is data on the weapon resource.
- The **combined centre of mass (CoM)** of body + items is computed every evaluated frame and drawn in the viewport (toggle): a dot, plus its projection on the ground.

![Centre of mass and counterbalance](animation/img/centre_of_mass.png)

## Engines (Dawid, 2026-12-15)
- **Editor:** MuJoCo through a GDExtension in `addons/stickframe/editor/` (articulated bodies in joint coordinates, motors with force limits = muscle strength, deterministic). Everything in §2-5 and the editor ragdoll (§8) run on it; results are baked into keys/sprites. Build, shipping and spike results: [native/stickframe_mujoco/README.md](../native/stickframe_mujoco/README.md).
- **Runtime:** Godot's Jolt for the live ragdoll and hit reactions (§8-9). Same masses, limits and strengths as the editor model, tuned until both look the same.

## 2. Muscle strength (Dawid, 2026-12-15)
The body is not a puppet: every joint is driven by muscles with a limited strength. Each humanoid joint (and axis where it matters) has a **maximum torque** in N·m. The starting table below is a rough guess for an adult man, to be tuned by eye and checked against measured data ([PHYSICS_REFERENCES.md §2](PHYSICS_REFERENCES.md#2-muscle-strength-adult-men): elbow and shoulder match; the wrist is ~15 N·m lifting the tip but ~27 N·m dropping it); it lives in a resource, scaled per character. The table is the **real-human base**; each character multiplies it by its **strength multiplier** (default ~3.3, see [DECISIONS.md](DECISIONS.md)). Masses and hit forces stay real.

| Joint | Relative strength | Starting max torque (N·m) |
|---|---|---|
| Wrist (holding a weapon at an angle) | very weak | 15 lifting the tip (radial, also sideways), 27 pushing it down (ulnar) |
| Elbow | weak | 60 |
| Shoulder | weak | 70 |
| Neck | weak | 30 |
| Spine / trunk | strong | 200 |
| Hip | strong | 200 |
| Knee | strong | 220 |
| Ankle | medium | 130 |

Two hands on one weapon share its load (each arm carries part of it, the wrist load drops a lot).

**Superhuman fighters (Dawid, 2026-12-15).** The table above is a real adult man. Every character has a **strength multiplier** on top of it (default ~3.3 = 5 kg / 1.5 kg): weapons keep their real mass and hit with it, but the fighters handle a 5 kg sword the way a person handles 1.5 kg. A weaker or stronger character just gets a different multiplier ([PHYSICS_REFERENCES.md §5](PHYSICS_REFERENCES.md#5-suggested-tuningjson-values)).

## 3. Load and effort
- **Load** on a joint = the torque needed to hold or move everything beyond it: gravity (mass × horizontal distance of each segment and item from the joint) plus the dynamic part (moment of inertia × angular acceleration, so a fast swing of a heavy, far tip needs a lot of torque).
- Example (Dawid's dumbbell test): arm straight forward with red's sword. The sword's centre of mass is about 1.1 m from the shoulder, so the shoulder needs roughly 5 kg × 9.81 × 1.1 ≈ 54 N·m for the sword plus about 10 N·m for the arm itself: close to its limit, and the wrist alone would need ~25 N·m (over its limit), so the blade dips or the second hand joins. Stepping forward and leaning lowers the load on the trunk and legs but **not** on the shoulder: it stays heavy.
- **Effort** = load / max torque, per joint per frame. Over 100 % means the pose or the speed is not possible for that body; the stabiliser (§4) reacts and `check_animation` reports it. The editor shows an **effort map**: joints coloured by effort.
- The dynamic part also limits **speed**: a heavy tip cannot be swung arbitrarily fast. The **swing time check** warns when a strike is faster than the strength allows, with an explicit "anime cheat" override.
- **Weapon momentum:** a swung weapon keeps its angular momentum and pulls the body; the follow-through is simulated on top of the keys, not only keyed. Stopping it is a damped settle (overshoot, then each swing back about 66 % of the previous one, i.e. a damping ratio around 0.13; tunable), limited by the strength of the wrist and shoulder; a surface it hits stops it with a bounce.
- **Built (#53), first version:**
  - *Anime cheat:* motion analysis already warns when a joint needs more than its strength (a strike too fast or too heavy, the **Strength** warnings). The Physics layer card's **Anime cheat** row (Forces tab) allows it between the keys around the playhead (`SFPhysicsLayer.strength_cheats`, start and end frame, the end frame counted whole): no strength warning there, the effort chart still shows the real number. Drawn as a pink band on top of the markers lane.
  - *Weapon follow-through:* in the physics layer (§6) the forearm and hand of an arm that holds a weapon follow their own spring, the **Weapon** row (share, speed, bounce). The default bounce 0.13 gives the 66 % swings above; the default speed (2 Hz) is for a weapon with `weapon_reference_inertia` (1.2 kg·m² about the wrist, red's sword); the editor measures each weapon's inertia (mass × distance from the wrist to its centre of mass², `SFPoseStatics.get_weapon_inertia`) and a heavier weapon follows slower (× √(reference / inertia)), a light one up to the arm's speed.
  - *Swing pulls the body:* what accelerates the weapon pushes the trunk the other way (Newton's third law). Each tick the weapon arm's spring acceleration × the weapon's inertia, turned to world space, is put on Spine, Chest and UpperChest (shared evenly) divided by `trunk_inertia` (3 kg·m²), scaled by `weapon_pull` (the card's **Swing pulls body**, 100 % = the real reaction). The spine springs bring the trunk back. With red's sword on a fast swing, each trunk bone turns about 2° (about 7° in all) and swings back as the blade settles.
  - *Wrist strength (`weapon_strength_limit`, on):* the forearm's and hand's spring can't turn the weapon faster than the elbow and wrist allow: their strength (`SFPhysicsTuning`, the wrist's weaker radial side, × the strength multiplier) / the weapon's inertia caps the turn's acceleration. A heavy blade runs on past the key and settles slower; a weaker wrist lets it run further. The card's **Wrist strength** switch, next to Swing pulls body.
  - *Floor stops the weapon (`weapon_hits_floor`, on; `blade_bounce` 0.3):* each tick the lowest end of every held weapon (butt or tip, `SFGripRig.get_weapon_ends`) is checked against the floor. When the follow-through would push it into the ground and the keys don't, the weapon arm's lag is taken back just enough (halving search) for the blade to rest on the floor, and its turn bounces back with `blade_bounce` of its speed. Keys that put it in the ground stay as they are. The card's **Floor stops weapon** row with Bounce.
  - Walls and other **plane contacts** (#118) placed in the clip stop it the same way: an end of the weapon counts as inside a plane when it is over the plane (within its size) and less than `SFPosingSettings.surface_depth` (20 cm) behind it, so the far side of a thin wall stays free.
  - Not yet: lines and points stopping the blade, the middle of the blade (only its two ends are checked), and the stop pushing back on the body.
- **Validation:** against measured data instead of our own recordings (Dawid, 2026-12-15: recording himself is a chore and dumbbells don't behave like blades): muscle strength, sword mass and balance, swing timing and an open sword-fighting mocap set with tracked blade tips are collected in [PHYSICS_REFERENCES.md](PHYSICS_REFERENCES.md). Reference clips can still be loaded as ghost layers ([AI_AND_MCP.md](AI_AND_MCP.md) `import_reference`).

## 4. Automatic stabilisation (Dawid, 2026-12-15)
The character tries to stay balanced and straighten itself, the way a person would, on top of the keys.
- Runs per evaluated frame in the physics layer (§6), so its strength is the blend % and keys at 0 % stay exact.
- Goals, in order: keep the centre of mass over the support (or moving into an intended fall, a lunge, a run); keep every joint's effort under 100 %; stay as close as possible to the keyed pose.
- Tools it may use, in an editable priority order: shift the hips and lean the torso against the weight; bend the knees to lower the centre of mass; widen the base; **step** (move a foot to a new contact, e.g. one foot forward when the sword goes forward on a straight arm); bring the free hand to the grip; pull the weapon closer to the body (shorter lever). Steps and grip changes are written as proposals the animator accepts or edits, never silently.
- Pinned contacts never slide; a step is a new contact with its own lift and placement, following the walk rules.
- Approach: a small per-frame optimisation over joint angles (stay near the key, penalise effort over the limit and a centre of mass outside the support), smoothed over time; steps planned when the centre of mass and its velocity would leave the support (capture point). Deterministic: same input, same result. Reference: Cascadeur's AutoPhysics does a similar correction ([fulcrum points](https://cascadeur.com/help/tools/physics_tools/fulcrum_points)).
- **Anticipation (Dawid, 2026-12-18):** people set their feet *before* a load comes in front; they don't wait to lose balance. Before a run, the stabiliser looks through the keys: when the upper body moves the centre of mass so far forward that the ankles would need more than a set share of their strength (default 10 %), and the foot opposite the loaded arm doesn't already lead, the run starts from a stance with that foot forward (default lead 0.24 m, red's guard), the loaded shoulder turns back and the free arm swings back and out as a counterweight as the load comes (Dawid 2026-12-18), and the step is written as a proposal to key before the move. Results with the defaults: a real person lifting a 5 kg sword from parallel feet: +11 % on the ankles, step; red (×3.3) with his 5 kg sword: +3 %, no step (and his guard already leads with the left foot); ×3.3 with a 20 kg weapon: +10-12 %, step. A step *taken during* the move (weight over one foot, then the step) is not done yet: the balance controller trips after about half of such steps; a planner like the get-up's could do it later.
- The older balance assist (§5) is the manual, one-frame version of the same solver.
- **Built (#54), first version in the editor (kinematic, on the real body):** **Stabilise clip** in the Physics layer card's Balance assist row. It checks every frame of the clip: where the figure stands on the ground, its centre of mass moves slower than `SFPosingSettings.stabilise_speed` (0.35 m/s; faster counts as an intended move such as a lunge or run, left alone) and is outside the feet, it keeps the balance assist's correction (§5: hips, free leg, torso, free arm, feet never slide) in the physics layer. That happens on the first and last frame of each such stretch and every `stabilise_spacing` (2) frames in between; each fades over the gap, so neighbours blend into each other. Corrections made by hand stay and count as one of them; a new run replaces the automatic ones (`SFBalanceAssist.auto`), and the trash removes them. Frames it can't balance without moving a foot are **step proposals**: named in the card's note and marked on the timeline's Markers lane as `step_left` / `step_right` (one marker per stretch; on one foot the raised foot, on two the one farther from the centre of mass). Moving frames (faster than `stabilise_speed`) are checked with the **capture point** (centre of mass + its ground speed × √(height / g), where it would come to rest if a foot were put there now): when it is more than `capture_tolerance` (3 cm) outside the feet the move is a fall in progress, and a step is proposed too. Each step marker keeps where the foot should land (`SFMarker.position`, marker v2): the capture point for a fall, under the centre of mass for a frame that can't be balanced; the viewport draws it as an orange ring with L/R on the ground around the marker's frames. Nothing is keyed by itself; a new run replaces the markers and the trash removes them. **Key the step** (the card's button, on a step marker) keys it: the pose on the marker's first frame, and `step_key_frames` (4) later (or at the marker's end) the named foot pinned on the ring, the other foot where it stands, the hips half way and `step_sink` (5 cm) lower; the marker goes away. The foot's lift and arc in between come from the step inbetweens (#102).
  - **Effort (#54):** the balance assist's last stage, `effort` in `assist_order`, also runs on a pose that is already balanced. When a joint needs more than `assist_effort_limit` (100 %) of its strength to hold the pose (gravity, `SFPoseStatics.get_over_effort`), it turns the weapon arm (shoulder, elbow, wrist; a shorter lever) in small steps that lower the effort over the limit most, never letting the balance margin drop. Stabilise clip corrects such too-heavy standing frames as well. Example: a fighter at ×0.8 strength holding the 7 kg spear straight out goes from 115 % to 97 % and stays balanced.
  - *Second hand (proposal):* when a weapon is still over the limit after the effort stage and the other hand is free (a one-handed hold of a weapon with a grip zone), Suggest's note and Stabilise clip's note propose putting the second hand on the grip on those frames. Nothing changes until the animator does it.
  - Not yet: a step key that follows every walk rule (the inbetweens give the lift, but no anticipation or weight shift before it), and the MuJoCo stabiliser (`SFStabiliser`, prototype body, with anticipation) on the real body.

### 4.1 Rest pose, tone and endurance (#75)
Asked by Dawid on 2026-12-15, after the first planned get-up ended with the head pulled back, the sword held out in front (wrist at 83 % effort) and the body wobbling.
- **Rest pose** (`SFRestPose`, on `SFCharacter.rest_pose`; prototype: `tuning.json` "rest" + `rest.py`): the pose the controller returns to and can hold **indefinitely**. Knees slightly bent (8-25°, solved from `knee_bend`), never locked or deeply bent; elbows never straight; wrists and neck near neutral. The stance legs may stretch to `leg_reach` (0.995) of their length, so the pelvis stays at the soft-knee height instead of sinking, and the controller holds a heading (the pelvis drifted 45° in 3 s without it).
- **Red:** his idle hold. The fist is in front of the chest, the slab blade leans back over the right shoulder and **lies on it** (contacts between the blade and the drawn chest and upper arm). The wrist is listed in `resting_on`: it gets no gravity feed-forward, so the shoulder carries the blade and the wrist rests (5 % effort instead of 83 %). The free arm hangs loose, slightly bent.
- **Blue, purple, green:** their rest pose is a relaxed version of the idle Dawid picks for them (decided 2026-12-18), built once their weapons exist in the MuJoCo model (#10).
- **Tone at rest** (`rest_tone`): multiplies stiffness and damping per group, not strength. Neck, trunk and legs 1 (hold firmly), shoulder and elbow 0.5, wrist 0.6 (loose: they swing and settle). The neck's base stiffness went from 60 to 120 N·m/rad: it halves the head wobble after a push; 250 cost two of the 12 balance pushes.
- **Endurance** (`fatigue_rate`, `recovery_rate`, `SFMuscleFatigue`): the three-compartment fatigue model (Xia & Frey-Law 2008) with joint-specific rates measured by Frey-Law, Looft & Heitsman 2012 (J Biomech 45:1803, Table 1). A group holding effort *f* fails after ln(1 − (1 − *f*)·R / (F·*f*)) / −R seconds; under R / (F + R), about 9 % of its strength, it never fails. Examples: the elbow at 50 % lasts ~2 min (matches the measured data), the wrist at 83 % ~21 s, the neck holding the head (~1-2 %) forever. A rest pose must keep **every** group under its sustainable level; `rest.py` checks it.

| Red, rest pose (prototype, MakeHuman body, #87) | neck | trunk | shoulder | elbow | wrist | hip | knee | ankle |
|---|---|---|---|---|---|---|---|---|
| Effort while resting | 2.7 % | 4.8 % | 2.6 % | 3.7 % | 4.0 % | 3.9 % | 1.8 % | 8.4 % |
| Sustainable forever | 8.6 % | 9 % | 8.5 % | 9.3 % | 6.1 % | 8.6 % | 9 % | 9 % |

- **Calves:** at rest the controller holds the centre of mass `com_ahead` (5 cm) in front of the ankles, as in quiet human standing, instead of over the middle of the feet; over mid-foot the ankles worked at ~10 %, above the sustainable level.

## 5. Balance check and assist
- **Support polygon**: the area between the feet (or hand + feet, foot + wall) that touch a surface this frame. Contacts come from foot/hand **pins** in the animation or from automatic ground detection.
- A pose is **balanced** when the CoM projection lies inside the support polygon, or when the character is visibly moving into the fall (a run, a lunge). The editor marks unbalanced static frames in orange on the timeline. It never fixes them silently.
- **Counterbalance**: when an item or limb swings far from the body, the rest of the body must shift to keep the CoM over the support. Classic example from the owner: swinging the sword far back makes the fighter **lift the front leg / lean forward** to stay balanced.


### Balance assist (tool, not automatic)
- *Suggest*: shows a ghost pose that would be balanced (hips moved, free leg lifted, torso leaned) with the smallest change to the keyed pose.
- *Apply*: writes the correction to the physics layer (not to the keys), so it can be dialled with the blend %.
- Priority order of corrections, editable: hips, free leg, torso lean, free arm, then effort (#54, §4). Feet that are pinned never slide.
- **Built (#20):** `SFPoseStatics.suggest_balance()` aims `assist_margin` (2 cm) inside the feet, in `SFPosingSettings.assist_order`. Hips: the smallest hip move with grounded feet pinned. Free leg: first a lift (hip and knee bent, the hips going over the standing foot), then small turns; the free leg is the foot in the air or the less loaded one. Torso: Spine, Chest, UpperChest. Free arm: the arm without a weapon. Each stage is a greedy search over small turns (`assist_step`, `assist_iterations`) that raise the margin most per radian (`assist_change_cost`). A foot on the ground never slides: a turn that moves it while it stays down is refused. Joint limits apply, so it can end "closer, not balanced".
  - Editor: the Physics layer card's **Balance assist** row in the Forces tab. *Suggest* draws the balanced pose as a ghost and says what changed; *Apply* keeps it as an `SFBalanceAssist` in the clip's physics layer (hips move, bone turns, held and lifted feet). It fades in and out over `fade` frames (4) around its frame. Its *Amount* is its own and not scaled by the blend curve, so one correction doesn't switch the springs on for the whole clip.
  - Leg lift with the sword far back: the assist tries the lift, but on parallel or staggered feet a static lift doesn't pay off yet. Standing on one foot needs the hips over that foot, and the hip limits stop that move short. On one foot (the other leg already up) the free leg and torso do counter the weight.

## 6. Physics layer and blend %
The evaluation stack ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md)) runs physics **after** inbetweens and **before** exaggeration.

| Control | Meaning |
|---|---|
| `physics_blend` 0–100 % (curve on the timeline) | 0 % = keys exactly as authored (must reproduce the pose bit-for-bit). 100 % = full physics correction. Animated per moment, e.g. 0 % on the impact key, 70 % during recovery. |
| Per-part weights | Separate % for spine, shoulders, free arm, legs, items. |
| Pins | Foot / hand locked to a world point for a frame range (contacts, wall, ledge). |
| Lag / overlap | Delay and damping for chains (spine, arms, item tip) so heavy things trail and settle. |
| Momentum carry | Root velocity carried from the previous clip so transitions don't reset speed (jump from run starts at run speed). |

**Built (#21), first version:**
- `SFPhysicsLayer` on the clip (`SFAnimation.physics`, clip v7): blend curve as points (frame, 0..1), linear between them, held before the first and after the last; no points = 0 %. Parts with their own share, speed and bounce: **spine** (Spine, Chest, UpperChest, Neck, Head), **arms** (shoulders to hands) and **pelvis**.
- `SFPhysicsPass` (core, deterministic): steps the clip at 60 ticks/s from its start. Spine and arm bones follow the keyed rotations through damped springs (speed = natural frequency in Hz, bounce = damping ratio), so they trail fast moves and swing on after a stop. The pelvis moves the centre of mass at least `balance_margin` inside the feet by the smallest hip move with the grounded feet pinned (`SFPoseStatics.balance_shift`), through its own spring; joint limits can stop it short. In the air it fades back.
- Mixing: the pass stores how far physics is from the keys per tick; the shown pose is the keyed pose plus that difference × blend × part share. 0 % returns the keyed pose object itself (bit-exact).
- Editor: the **Physics layer** card in the Forces tab (blend on the playhead's frame, remove the point, share / speed / bounce per part); the blend curve is drawn on the timeline's Markers lane. Key and every edit work on the keyed pose: the figure shows the keys again until the frame is shown.
- Not yet: items (weapon tip lag), legs, momentum carry between clips, the forces readout measuring the physics result, the sprite bake applying it, and the balance assist of §5 writing into this layer (#20).

The v45 prototype's physics only bent the spine and smears (owner's observation). The port must visibly affect the **support, pelvis position, shoulder lag, flight and braking**; compare the same phase with 0 % and 100 % to judge it.

## 7. Root motion and contacts
- Root motion is authored (curve) or extracted from pinned feet. A planted foot defines the world; the hips move relative to it ("the ankle stays where it pushed off until it leaves the ground").
- Intentional slides (braking, landing skid) are marked as **slide ranges** so the sliding-foot check ignores them.
- The editor has a "foot lock" diagnostic: draws each foot's world path; any drift during a contact is red.

## 8. Ragdoll (required)
- The same skeleton has a physical body set: capsules per segment, joint limits per humanoid joint, masses from §1. Built automatically from the character parameters.
- **Uses**: knockdown / poise break, KO, strong hits into ground or wall, wall bounce (rules in the game's GAME_DESIGN). Also partial ragdoll: hit reactions where only the upper body goes physical and blends back.
- **Blend in / out**: animation → ragdoll with initial velocities from the last animated frames (no pop); ragdoll → get-up by matching the closest authored get-up start pose (face up / face down) and blending over a set number of ticks.
- **Authoring**: in the editor a ragdoll can be triggered on any frame with an impulse (direction, force in N, point), simulated, then the result can be **baked into keys** and edited like any animation (for pre-rendered ults and sprite bakes).
- **Determinism**: fixed step (60 Hz or a multiple), fixed seed, same solver settings → same result. Baked sprites must be reproducible.
- Item on ragdoll: held (welded to hand with a breakable joint) or dropped, per character setting.
- **Built (#22), first version (editor only, MuJoCo):**
  - `SFRagdollSettings` on the clip (`SFAnimation.ragdoll`, clip v8): on/off, start frame, length (frames), hit (direction, force N, push time s, the bone it lands on), joint friction ("stiffness"), seed and handover spin (`jitter`), keep weapon.
  - `SFRagdoll` (editor/mujoco) builds the body from the rig's own skeleton. Each bone becomes a MuJoCo body at its rest place with a capsule to its child (head a sphere) and the segment masses of `SFPoseStatics`. The held weapon is its own capsule on the hand (along its mesh's longest side, 1-6 cm thick) with its own mass, so its long lever counts; it hits the floor but not the body it is held across (a weapon without a mesh stays welded into the hand as mass). Knees and elbows are hinges about the joint limits' bend axis within the bend range. Joints whose side range stays under 60° (spine, neck, head, collarbones, wrists, ankles) are three hinges, bend, side and twist, about the axes `SFJointLimits` measures them on, each within the rig's own range, so their twist is limited too. The shoulders and hips are balls within a cone (the larger of their bend and side ranges), because their bend passes 90° where three hinges lock up. Toes fold into the feet. The floor collides with the body, and with `self_collision` (on by default) the body with itself: arms against the trunk, leg against leg. Parts two or fewer steps apart in the skeleton, or touching at rest, are left out. Joint angles are the poses' bone rotations, so a simulated tick reads back into an `SFPose`.
  - Handover: the body starts from the shown pose (keys and physics layer) on the start frame, with the speed the clip had (`mj_differentiatePos` over one tick), plus a seeded small spin. The hit changes the body's speed by impulse / mass, and its turn by torque / the body's inertia about that axis (measured segment by segment). 60 ticks/s with 8 substeps; same clip, settings and seed give the same frames (state hash).
  - Editor: the **Ragdoll** card in the Forces tab has a switch "From this frame", the hit, length, stiffness, seed ("Try another"), **Bake to keys** (every simulated frame becomes a key, hold 1, and the ragdoll switches off) and **Key this frame**. The timeline shows an orange band on the Markers lane. Key and edits work on the keyed pose.
  - Not yet: twist limits on the shoulders and hips, the weapon hitting the body, a breakable weapon weld or dropping it, partial ragdoll (upper body only) and blending back, get-up matching, walls, frames past the clip's end before baking.

## 9. Hit reactions (live)
At runtime the game may ask the live fighter ([ARCHITECTURE.md](ARCHITECTURE.md), `SFLiveFighter`) for a procedural reaction: an additive impulse on the hit bone scaled by hit force, damped, on top of the current animation. Strength and duration are tunables per character. A full ragdoll is used only when the game says so (poise break, KO).

## 10. Prototype
[tools/physics_proto/](../tools/physics_proto/README.md) is a Python + MuJoCo prototype of sections 2-4, 8 and 9: muscles as torque-limited motors, balance with a step reflex, sword wobble in the wrist, knockdown ragdoll and get-up. Its `tuning.json` holds every number with the names the plugin should use, so they can move 1:1 into the plugin's tuning resource.

## 11. Units
1 unit = 1 m, mass in kg, force in N, time in ticks (60/s) at runtime. Gravity is about 1.8 × 9.81 m/s² (Dawid, 2026-12-15) and muscle strengths are scaled with it. Hit force in N also drives automatic impact frames ([FX.md](FX.md)).
