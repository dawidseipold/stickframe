# Character model

One parametric 3D stickman, built from numbers, based on **red** (the most developed character). Every character is the same model with different parameters, so they always share one look; each still gets its own animations because a fat character moves differently from a thin one.

## Look (must match the 2D style)
- Round head, solid torso mass, simple limbs with rounded joints, feet and hands readable as shapes. No face detail: the face shows only the **eyes**, as flat shapes in one colour per character (white or another colour); **no mouth** ([STYLE.md](STYLE.md)).
- Thin neck. Do not thicken it, especially on red and purple.
- Flat character colour, darker far-side limbs, weapon as a solid dark silhouette.

## Parameters
| Parameter | Unit | Notes |
|---|---|---|
| `height` | m | Total standing height. A normal stickman is ~1.8 m in the game. |
| `head_radius` | m | |
| `neck_length`, `neck_thickness` | m | Keep thin. |
| `torso_length`, `torso_width`, `torso_depth` | m | Width/depth give the "mass" of the body. |
| `shoulder_width`, `hip_width` | m | |
| `upper_arm`, `forearm`, `hand` | m | Lengths. |
| `thigh`, `shin`, `foot` | m | Lengths. |
| `limb_thickness` (per segment) | m | Thin, normal, thick bodies. |
| `belly` | 0-1 | Extra torso volume (purple). |
| `mass` | kg | Total; distributed to segments by a standard table (head ~8 %, torso ~50 %, arms ~5 % each, legs ~16 % each), adjustable. |
| `colour`, `shadow_colour` | colour | Shadow defaults to the colour × 0.73. |
| `dominant_hand` | left/right | Red: right. |
| `strength` | table | Maximum torque per joint ([PHYSICS.md §2](PHYSICS.md#2-muscle-strength-dawid-2026-12-15)); plus one overall strength factor per character (purple stronger than green). |
| `weapon` | resource | Mesh, mass, grip points A/B, tip marker, centre of mass, moment of inertia. Red's sword: ~5 kg, centre of mass towards the tip. |

Changing a parameter rebuilds the skeleton and meshes live; existing animations retarget by bone name (lengths change, rotations stay), with the balance layer fixing feet and centre of mass.

## Generator (code, #9)
- `SFStickmanBuilder` (`addons/stickframe/core/model/`) builds a `Skeleton3D` plus one round mesh per segment (sphere head and hands, capsule limbs, a rounded block torso, flat eye slits) from an `SFCharacter`. The figure faces **+X** with its right side on **+Z** (ARCHITECTURE.md), Y up; bone rests have no rotation.
- **Lengths are proportions:** the body is scaled so the standing height (ankle height + shin + thigh + torso + neck + head) equals `height`, so the height slider scales everything and the other sliders change proportions.
- `SFStickman` is a node that shows a character and rebuilds when any body or colour parameter changes, so Inspector sliders change the model live (`tests/manual/stickman_preview.tscn`). The generated nodes are never saved into the scene.
- Presets: `core/model/presets/{red,blue,purple,green}.tres`, measured from red's v45 sprites (head, torso and limb thickness) and red's MuJoCo model (limb lengths); the others follow the table below. Colours are the v45 ones (#ff394b, #46caff, #bc75ff, #50fba4).
- **Eyes only up close** (Dawid, 2026-12-15): at game distance no character shows eyes; close-ups turn them on (`SFStickman.show_eyes`, later per camera/shot). Red's eyes are black; the others' eye colours are open.
- Until the toon shader (#23), materials are flat unshaded colours and the left side uses the shadow tone.

## Skeleton
- Godot `Skeleton3D` using names compatible with Godot's humanoid `SkeletonProfileHumanoid` (Hips, Spine, Chest, Neck, Head, LeftUpperArm ...), so tools and any later retargeting work.
- Extra bones: `Weapon` (attached to a hand socket), `WeaponTip`, optional `Weapon2` (green's second blade).
- Markers the game needs: feet soles, hands/grips, weapon tip, look target, centre of mass (computed).

### Joint limits (#93, #107)
- Each joint's turn is split into bend (side view), side and twist, with adult ranges of motion (`SFJointLimits.make_default()`); the left side mirrors the right.
- A joint counts as outside only when it is more than `SFPoseRig.LIMIT_TOLERANCE` (0.25°) past a limit, so a joint put on its limit by **Fix joints** or a stopped drag still moves.
- Knees and elbows are hinges: dragging the foot or hand in a 2D view turns the thigh or upper arm about its own length until the hinge lines up, then only bends the knee or elbow. The end still follows the cursor in the view plane, also when the leg is turned out.
- In a 2D view a drag stops where a joint reaches its limit, so nothing leaves the view plane. A 3D ring or body-axis turn clamps the joint it turns onto its limit and goes on with the rest of the turn. A joint the edit only moves on the side (a pinned limb) still stops it.
- A knee or elbow already outside its limit (a pose made with limits off) is solved as it bends now, not snapped onto its hinge, so dragging such a pose doesn't freeze; **Fix joints** lines it up.
- **3D rings** (#109): a click on a joint in 3D shows rings centred on that joint; they turn the bone that starts there (the knee's rings bend the shin), like Blender. The hip joints get handles in 3D only, for the thighs. The neck's rings turn the back, a tip's (stump end, top of the head, toe tip) its own bone, the weapon's turn it in the fist. The status line says what the rings turn. 2D drags still turn the bone that ends at the joint.
- **Whole figure** (#108): in 3D, the hips rings turn the whole body about the hips (the Root bone, pins go along), so the figure can lie on its back, side or front; no joint changes and turning back restores the pose. In **Hips only** mode the rings tilt the pelvis within the back's limits.

**Limit view (#110).** *Show limits* (Pose tab, next to Joint limits) draws, for the selected joint, its bend range (green) and side range (blue) as fans of where the bone's end can go, with the other angles as they are, and a gauge of bend, side and twist: the allowed range, a needle at the angle, green inside, amber in the last few degrees, red at the end. Joints outside their limits get a red ring. The numbers are `SFPoseRig.get_joint_angles()`, the same decomposition the limits use, read live from the limits resource. When a drag or a ring stops at a limit, the stopping joint gets a red ring while dragging and the status line names it, the axis and the range (`SFPoseRig.last_stop`).

## Weapons (current roster)
Shapes chosen by Dawid on 2026-12-18 from three variants each (previews in the project files, `stickframe-preview/weapons/`).

| Character | Weapon | Type | Handling | Mass |
|---|---|---|---|---|
| red | heavy slab sword, carried on the right shoulder | heavy blade | hand-and-a-half | 5 kg |
| blue | all-metal spear, about 1.1 x his height: big leaf blade on one end, collar under it, short butt spike | polearm | two-handed (may let go with one hand on thrusts) | 6-8 kg |
| purple | huge "blacksmith" sledgehammer: block head with flared striking faces and a pinched middle | heavy head | two-handed, always (too heavy for one) | about 50 kg (purple weighs about 180 kg; may be lowered after tests) |
| green | **two tonfa blades**, one per forearm (Dawid, 2026-12-18 22:14, replaces the claw): a round sleeve on the forearm and one long straight blade standing off the little-finger side, from behind the elbow to just past the fist; nothing on the thumb side | forearm / fist | one per hand | light, fast |

**Readability at game scale** (Dawid, 2026-12-18): about 1 px = 2.6 cm in the game view, so a part thinner than 2 px disappears. Shafts and handles are at least 2 px thick (a 5-6 cm spear shaft), blades stand off the body so they read as a weapon from the side and the front, and weapons get an interesting outline, not a plain stick or box. Thickness does not set the weight: the weight is set separately (below).

## Weapon types (Dawid, 2026-12-18)
Two layers: a **type** is a template (allowed grips, number of hands, weight range, defaults), and each **weapon** is its own resource made from a type and balanced on its own, with its own animations. Under the types the engine only needs four kinds: rigid weapon in the hand, long shaft with a sliding grip, jointed weapon (chain), weapon fixed to the fist or forearm.

Priority:
1. **Now:** the four roster weapons above (heavy blade, polearm, heavy head, forearm/fist).
2. **Next:** other normal weapons: one-handed swords, daggers, axes, maces, shields.
3. **Later:** chains and flexible weapons (nunchaku, flail, whip, kusarigama), bows and other ranged weapons, magic weapons that are held (staffs, rods, small wands, fans, more to come).

Bare-hand magic (e.g. black flames on the hands) is a separate kind of attack, not a held weapon; it belongs to effects ([FX.md](FX.md)).

**A weapon never leaves the hand in the game:** no sheathing, no switching weapons, no disarm, no throw for these weapons. The holding pose is the character's idle. When the fighter's poise breaks, the fighter falls; the weapon stays in the hand, also in a ragdoll.

**Balance:** the physics gives the base damage and knockback (mass and speed at the sweet spot), and every weapon has a manual multiplier for game balance.

## Weapon creator
Dawid asked for weapon types and a creator (2026-12-15). Decided: drawn outline with thickness, weight with mass distribution, own animations per weapon ([DECISIONS.md](DECISIONS.md)).

**Built (#10, 2026-12-18):** the **Weapon** tab of the Stickframe main screen (`editor/weapons/`). The drawing shows the weapon from the character's right side: X along the handle towards the tip (claws: along the forearm to the stump), Y up, thickness towards the camera, so the outline is the game silhouette. Parts are outlines with their own thickness and density factor, flat or **round** (each slice a circle as wide as the outline: shafts, handles); overlapping parts count once at the thickest. A **density brush** paints heavier or lighter spots. Tools: Shape, Grip zone, Grip A, Grip B, Tip, Edge, Balance, Density; pixel snap (default half a game pixel, 1.3 cm, so a 4.5 cm handle fits). Weight: a set total, or material density × volume; the balance point shifts the density linearly along the weapon. Readout: weight, length, centre of mass and sweet spot (centre of percussion for a swing about grip A) from grip A, swing inertia. Preview: the weapon in a character's right, left or both hands, with the effort to hold it level at rest and a **test swing** (straight arm 180° and wrist 90° at full strength: time and sweet-spot speed, played in the preview); "Give to this character" writes it into the preset's hand slot. Mesh and mass come from `SFWeaponBuilder` and the hand layout from `SFWeaponMount` (both in `core/model/`, so the game can use them). The roster weapons live in `core/model/weapons/` (made by `tools/weapons/make_roster_weapons.gd`); green holds `green_tonfa_blade` in both hands; red, blue and purple keep their bodies' own weapons until one is given to them.

**Grip rules:** off by default (free grip). When a weapon limits the wrist, its turn in the hand in the drawing plane stops at the range set (towards the little finger / the thumb), optionally also around the reverse grip; rolls about the handle stay free. **Hand-over** (Pose workspace, "Hand over"): the weapon goes to the other hand without moving, that hand goes to it and is pinned; the pose stores it (`SFPose.weapon_hands`).

**Stretch zones (#94, Dawid 2026-12-19):** the **Stretch** tool marks stretches along the weapon whose length may change (a handle, a shaft, a blade), each with a name and a shortest/longest length (a new zone may go from half to twice its drawn length). Only the zone stretches; the drawing beyond it keeps its shape and moves out with it, away from grip A, so the hand never moves. A zone around grip A grows both ways from the hand. Tips, edges, grip zone, grip B, balance point and density paint move the same way; the material keeps its density, so a longer weapon is heavier and its centre of mass, inertia and sweet spot follow (a set total weight scales with the volume). Lengths are set **per character** in the preview column ("Lengths on this character", saved by "Give to this character" into `SFCharacter.right_hand_lengths` / `left_hand_lengths`), and **per key** in the Pose workspace's weapon panel (`SFPose.weapon_stretch`, metres added to the character's length, blended between keys) for special attacks. Code: `SFWeaponStretch`, `SFWeaponBuilder.stretched()`, `SFWeaponMount.set_lengths()`, `SFGripRig.set_length()`. Red's sword has `Handle` and `Blade` zones, blue's spear a `Shaft` zone; the drawn lengths are unchanged.

The list below is the original spec.

- **Shape (decided):** drawn in the editor as a flat outline (polygon with pixel snap) plus a thickness, extruded into the 3D weapon mesh. This keeps the solid dark silhouette of [STYLE.md](STYLE.md). Parts (blade, guard, handle, head) can use different densities.
- **Weight and mass distribution** (Dawid, 2026-12-15): set the total weight, then where it sits: a balance point slider along the weapon (towards the tip or the hand) and/or a density brush painted on the shape (heavier tip, counterweight pommel). The creator shows the centre of mass and the sweet spot (centre of percussion). Tip-heavy hits harder but is slower to start and stop; weight near the hand is faster and easier to control. The physics uses the real distribution.
- **Points placed on the shape:** grip zone(s) where a hand may hold (Dawid, 2026-12-18: the hand slides along the zone, shown on the model), grip A (leading hand, default spot), grip B (second hand, optional, in the same zone), tip(s), edge segments (hitbox and trail source). No carry point: weapons are never put away.
- **Handling:** `one_handed`, `two_handed` (both hands required, A and B), `hand_and_a_half` (B optional, power moves add the second hand), `fist_mounted` (fixed to the fist or forearm, like green's blades).
- **Physics, computed from the shape:** mass (area × thickness × density, overridable), centre of mass, moment of inertia. These feed the muscle strength load, the swing time check and the weapon momentum follow-through ([PHYSICS.md](PHYSICS.md)), so a heavier head is felt without hand tuning.
- **Hands are stumps (Dawid, 2026-12-18):** no fingers; the hand is a rounded stump that continues the forearm at the same thickness. It is one surface with the forearm (Dawid, 2026-12-18 evening: the separate stump turned about its middle and stuck out of the arm when bent): the bodies grow it from the forearm's open end and the skin turns from forearm to hand over a band around the wrist, like an elbow.
- **Toes bend (Dawid, 2026-12-18):** the foot has a toe joint at the ball (72 % of the way from the heel to the toe tip), so a pointed foot can stay flat at the toes instead of looking like ballet. In the pose editor the ball is a handle that turns the foot and the toe tip one that bends the toes. A weapon may be held in many orientations (from the side, from behind, from the front, reversed), so the allowed grips below are wide; a fixed grip made natural poses impossible.
- **Grip rules (Dawid, 2026-12-15):** each weapon says how a hand may hold it, so it is never held "from underneath". A grip is a hand orientation on the handle: which way the blade leaves the fist (thumb side or little-finger side), the neutral angle between forearm and blade, and the wrist range around it (tip towards the little finger / towards the thumb, sideways). Allowed grips per weapon, e.g. a sword: `hammer` (blade on the thumb side, pommel at the little finger) only; a dagger: `hammer` and `reverse` (ice-pick, blade on the little-finger side); a spear: `hammer` with either end forward. Allowed combinations for two hands (which hand leads, which grips may pair). The rig refuses a pose that breaks the rules (the wrist stops at its range), and a grip change is an explicit key, not something the wrist slides into. The physics prototype uses this for the sword (`sword.grip` in tools/physics_proto/tuning.json: hammer, neutral 100 deg, 35 deg towards the little finger, 20 deg towards the thumb).
- **Hands as slots:** each hand has its own slot (`right_hand`, `left_hand`), as in v44 where an item was attached to a hand. A two-handed weapon takes slot A and pins the other hand to grip B. Dual wield is simply one weapon per slot (green's two blades). Hand-over between the hands keeps the weapon's world position (v44 *Przełóż*); it is an authoring tool. In the game a weapon is never detached.
- **Library:** weapons are their own resources (`SFWeapon`); a character lists its loadout per hand. Animations are made per weapon and are not shared between weapons (Dawid, 2026-12-15).
- **Preview:** the creator shows the weapon in the character's hand with the effort map and a test swing, so the weight can be judged before animating.

Character facts (names, stats, personalities, move lists) live in the game repo; this repo only needs what the model and animation tools use.

## Per-character presets (starting points, tune in the tool)
| | height | build | mass |
|---|---|---|---|
| red | medium | medium, muscular | medium |
| blue | tall | thin | light-medium |
| purple | medium | fat | heavy |
| green | short | thin | light |
