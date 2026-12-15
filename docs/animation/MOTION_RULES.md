# Motion rules

Concrete rules collected from Dawid's reviews of the prototype animations (v44/v45 and December 2026 tests). They are more specific than [PRINCIPLES.md](PRINCIPLES.md) and win over generic advice. Newer decisions in [../DECISIONS.md](../DECISIONS.md) win over this file.

## 1. General
- Realistic animation on stickmen, not goofy or cardboard. Every frame flows into the next; no abrupt pose jumps.
- Long reading of a pose and the distance between poses matter more than frame count.
- Useful order inside a move: clear entry pose → gather weight → tension → sudden change → pass the contact point → reaction of the rest of the body → regain balance. Not every clip needs every step; in a sequence the next gesture can take over the energy before returning to stance.
- Impact = multi-frame anime impact sequence, not one flash ([../FX.md](../FX.md)).
- Effects are simulated and move every frame. Smoke may cover the fighter briefly while he stands up at the end of a big explosion, never during impact frames.

## 2. Skeleton, back and items
- Hips lead the weight. The torso works when breathing, starting, swinging, braking and landing. A rigid back in motion is as suspicious as an over-arched automatic correction.
- On a full swing the arm extends. A shorter on-screen reach is perspective; don't scale limbs or the weapon to fit the frame.
- The right side is anatomical, independent of camera direction. Moving left, the sword may disappear behind the head. In a turn, draw order depends on the phase; a hilt visible at the wrong moment turns a rotation into a visual jump.
- Grip changes are explicit: leading hand, support hand, free item, re-attachment all need continuous positions. The fighter keeps the item while climbing.
- At small scale, gaze reads from the head shadow; in close-up only the eyes show (one flat colour per character, no mouth); expression comes from the eye shape. No realistic face outline, nose or detail that changes the character.

## 3. Red (sword)
- Sword lives in the **right** hand, resting on the **right** shoulder. Heavy hand-and-a-half slab sword, swung fast; body motion gives it momentum.
- The left hand joins only for power moves that need support (e.g. an overhead plunge).
- The sword is **tip-heavy** (~5 kg, centre of mass towards the tip). From the shoulder a swing lifts it **up and forward** and lets the tip fall into the strike; never bring it to the front and then back. The further the tip is from the body, the more the body must react: step, lean, widen the base, add the second hand. A strike must not look like the sword weighs nothing (Dawid, 2026-12-15).
- **The sword can't stop dead.** After the hit it keeps travelling, then the arm brakes it in a few swings back and forth, each smaller than the last (roughly two thirds of the previous), in the direction of the swing. No dead stop and no slow, "acted" drag after a stop (Dawid, 2026-12-15).
- Ledges: he hangs and climbs by the **left** hand; the sword stays in the right.
- When he turns or rotates, the sword stays behind his head.
- Stance: confident, legs not too wide. Walk: a cocky, relaxed walk (natural leg extension, low foot lift, soft contact; no marching, stomping or constant lean back). Run: low, long leg motion, strong front-leg drive, sword dragged behind the body, small head/back motion, aggressive, not sneaking.
- Start: increasingly long steps. Turn while running: lose speed in a slide, pass through visible foreshortening, then run the other way. Turn while walking: quick.
- Dash: far, aggressive, readable flight and braking; no default attack and no automatic turn at the end.
- Fast fall: brief hang, ignition, very fast descent, hard contact, delay before standing. No damage; distinct from the air down attack.

## 4. The jump rule
1. **Start state.** A jump from a walk starts in the walk, from a run in the run, from a hang in the hang. Don't reset velocity or insert a stance between.
2. **Compression.** From a run, lengthen the second-to-last step, lower the hips, prepare the support leg. Limbs must not swap places suddenly before take-off.
3. **Extension.** Record the world contact point of the foot. Until take-off the ankle stays there and the hips move away. Same on a wall, in the wall's local frame.
4. **Rise.** The trailing leg stays on the push-off side and stays long for a while. Later tucking may prepare a rotation. Avoid the same symmetric zig-zag leg pose through the whole flight.
5. **Body line.** A diagonal from the extended leg through hip and chest to the reaching hand reads well. The other leg works independently.
6. **Flight.** Keep horizontal momentum. The weapon may stay behind, load a rotation, or take over a delayed motion; it does not pull the whole body like a magnet without a cause. Magical acceleration needs a visible source.
7. **Contact prep.** The front foot first goes ahead of the hip in the direction of flight, then down to the ground. The back leg stays behind. Base width matches speed.
8. **Absorption.** Continued torso motion, dropping hips, bending knees and a late-arriving weapon sell weight. At speed keep a run-out or slide with decreasing spacing. Never stop the whole figure in one frame.
9. **Test.** Compare: foot before extension, last support frame, first three after take-off, apex, two before contact, first absorption frames. Only then judge with camera and FX.

## 5. Attacks
- Directions: **5 standing** (right, up-right, up, up-left, left) and **8 in the air**, served by **3 ground animations** (side, up-side, up) and **5 air animations** (side, up-side, down-side, up, down). There are **no attacks to the back**: the fighter faces the side he attacks. Each has light and heavy. Facing left is the **same animation** with the 3D character turned 180° and seen from the other side, not a mirrored sprite; red's sword then sits on the far side, so check draw order where it passes the head or a limb (Dawid, 2026-12-15).
- Lunges and thrusts show an earlier pull-back, torso transfer and extension. An upward diagonal comes from below. An overhead holds the top position readably.
- Chaining must be possible before a full return to stance.
- Blocks: 5 directions on the ground, 8 in the air (assumed 3 / 5 animations like attacks, see [../OPEN_QUESTIONS.md](../OPEN_QUESTIONS.md)). Quick to take position, then a readable brace and exit. In the air keep motion continuous.
- Poise break has its own timing: on the ground the fighter really goes down (knees, support, delayed get-up); in the air loses control, keeps horizontal velocity, falls limp. In the plugin this is the ragdoll ([../PHYSICS.md](../PHYSICS.md)).
- Taunts build personality. Red's most promising: "come on" with the free hand while the sword stays in the dominant hand.

## 6. Diagnostics: what Dawid sees → what to check first
| Dawid says | Check first |
|---|---|
| "Stands and waves" | Hip path, steps, shoulder twist and back vs the hand path. Watch the silhouette only. |
| "Touches and pulls back" | Does the motion end exactly on contact? Do arm and torso continue the gesture in the next frames? |
| "Waves a fan" | Direction changes without preparation, weight transfer or heavy-item lag. |
| "Floats" / "slides" | Mark a fixed ground point, remove camera motion, compare support foot and root. Separate intended slides. |
| "Suddenly flips" | IK side change, hilt layer, passing through profile, angle normalisation near ±180°. |
| "Everything is the same" | Compare clips without FX: do steps, axis, weight distribution, event order and ending differ? |
| "Can't see anything" | Turn off flash, smears, camera, fire. Turn them on one by one. Peak brightness must not hide the whole action. |
| "Too short" and "too slow" at once | Build the sequence out with readable events and pauses; keep the fast parts fast; don't stretch time linearly. |
| "Goofy" / "cardboard" | Too few frames on transitions, abrupt pose jumps, weapon swinging forward then back, over-arched body. |
| "Inhuman" | Evenly spaced motion, no weight shift, no lag; use reference and physics. |

## 7. Cinematics
- One sentence for the scene, then a storyboard; every shot follows from the previous.
- Don't add shots Dawid didn't ask for.
- See [../ULTS.md](../ULTS.md) and [../CAMERA_DIRECTOR.md](../CAMERA_DIRECTOR.md).
