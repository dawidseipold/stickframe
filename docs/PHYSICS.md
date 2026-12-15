# Physics and balance

Stickframe's physics is a **helper for the animator**, not a replacement. Keys stay the truth; the physics layer adds what hand-keying gets wrong or forgets (weight shift, balance, follow-through of heavy items) and can be turned up or down per moment. The same rig is also simulated fully at runtime as a ragdoll.

> Reading: [Cascadeur, centre of mass and balance](https://cascadeur.com/learn/physics/the_center_of_mass_and_balance), [fulcrum points](https://cascadeur.com/help/tools/physics_tools/fulcrum_points), [separation and compensation in strikes](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation). See also the pictures in [animation/PRINCIPLES.md](animation/PRINCIPLES.md).

## 1. Mass model
- Every body segment has a mass derived from the character's **weight** and **thickness** parameters ([CHARACTER_MODEL.md](CHARACTER_MODEL.md)), using standard human segment ratios (head ~8 %, trunk ~50 %, upper arm ~3 %, forearm+hand ~2 %, thigh ~10 %, shin+foot ~6 %; tunable table, not hard-coded).
- Every **item** (weapon, prop) has its own mass and its own centre of mass along its length. Red's slab sword is heavy; green's two blades are light. Item mass is data on the weapon resource.
- The **combined centre of mass (CoM)** of body + items is computed every evaluated frame and drawn in the viewport (toggle): a dot, plus its projection on the ground.

![Centre of mass over the support](animation/img/centre_of_mass.png)

## 2. Balance
- **Support polygon**: the area between the feet (or hand + feet, foot + wall) that touch a surface this frame. Contacts come from foot/hand **pins** in the animation or from automatic ground detection.
- A pose is **balanced** when the CoM projection lies inside the support polygon, or when the character is visibly moving into the fall (a run, a lunge). The editor marks unbalanced static frames in orange on the timeline. It never fixes them silently.
- **Counterbalance**: when an item or limb swings far from the body, the rest of the body must shift to keep the CoM over the support. Classic example from the owner: swinging the sword far back makes the fighter **lift the front leg / lean forward** to stay balanced.

![Counterbalance with a heavy weapon](animation/img/counterbalance_heavy_weapon.png)

### Balance assist (tool, not automatic)
- *Suggest*: shows a ghost pose that would be balanced (hips moved, free leg lifted, torso leaned) with the smallest change to the keyed pose.
- *Apply*: writes the correction to the physics layer (not to the keys), so it can be dialled with the blend %.
- Priority order of corrections, editable: hips, free leg, torso lean, free arm. Feet that are pinned never slide.

## 3. Physics layer and blend %
The evaluation stack ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md)) runs physics **after** inbetweens and **before** exaggeration.

| Control | Meaning |
|---|---|
| `physics_blend` 0–100 % (curve on the timeline) | 0 % = keys exactly as authored (must reproduce the pose bit-for-bit). 100 % = full physics correction. Animated per moment, e.g. 0 % on the impact key, 70 % during recovery. |
| Per-part weights | Separate % for spine, shoulders, free arm, legs, items. |
| Pins | Foot / hand locked to a world point for a frame range (contacts, wall, ledge). |
| Lag / overlap | Delay and damping for chains (spine, arms, item tip) so heavy things trail and settle. |
| Momentum carry | Root velocity carried from the previous clip so transitions don't reset speed (jump from run starts at run speed). |

The v45 prototype's physics only bent the spine and smears (owner's observation). The port must visibly affect the **support, pelvis position, shoulder lag, flight and braking**; compare the same phase with 0 % and 100 % to judge it.

## 4. Root motion and contacts
- Root motion is authored (curve) or extracted from pinned feet. A planted foot defines the world; the hips move relative to it ("the ankle stays where it pushed off until it leaves the ground").
- Intentional slides (braking, landing skid) are marked as **slide ranges** so the sliding-foot check ignores them.
- The editor has a "foot lock" diagnostic: draws each foot's world path; any drift during a contact is red.

## 5. Ragdoll (required)
- The same skeleton has a physical body set: capsules per segment, joint limits per humanoid joint, masses from §1. Built automatically from the character parameters.
- **Uses**: knockdown / poise break, KO, strong hits into ground or wall, wall bounce (rules in the game's GAME_DESIGN). Also partial ragdoll: hit reactions where only the upper body goes physical and blends back.
- **Blend in / out**: animation → ragdoll with initial velocities from the last animated frames (no pop); ragdoll → get-up by matching the closest authored get-up start pose (face up / face down) and blending over a set number of ticks.
- **Authoring**: in the editor a ragdoll can be triggered on any frame with an impulse (direction, force in N, point), simulated, then the result can be **baked into keys** and edited like any animation (for pre-rendered ults and sprite bakes).
- **Determinism**: fixed step (60 Hz or a multiple), fixed seed, same solver settings → same result. Baked sprites must be reproducible.
- Item on ragdoll: held (welded to hand with a breakable joint) or dropped, per character setting.

## 6. Hit reactions (live)
At runtime the game may ask the live fighter ([ARCHITECTURE.md](ARCHITECTURE.md), `SFLiveFighter`) for a procedural reaction: an additive impulse on the hit bone scaled by hit force, damped, on top of the current animation. Strength and duration are tunables per character. A full ragdoll is used only when the game says so (poise break, KO).

## 7. Units
1 unit = 1 m, mass in kg, force in N, time in ticks (60/s) at runtime. Hit force in N also drives automatic impact frames ([FX.md](FX.md)).
