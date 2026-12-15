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
- Extra bones: `Weapon` (attached to a hand socket, switchable), `WeaponTip`, optional `Weapon2` (green's second blade).
- Markers the game needs: feet soles, hands/grips, weapon tip, look target, centre of mass (computed).

## Weapons (current roster)
| Character | Weapon | Mass feel |
|---|---|---|
| red | heavy hand-and-a-half slab sword, carried on the right shoulder | heavy |
| blue | spear | medium, long |
| purple | hammer | very heavy |
| green | **two** knuckle-guard curved blades (one per hand) | light, fast |
## Weapon creator (proposal)
Dawid asked for weapon types and a creator (2026-12-15). Decided: drawn outline with thickness, weight with mass distribution, own animations per weapon ([DECISIONS.md](DECISIONS.md)). The rest is a proposal until Dawid confirms it.

- **Shape (decided):** drawn in the editor as a flat outline (polygon with pixel snap) plus a thickness, extruded into the 3D weapon mesh. This keeps the solid dark silhouette of [STYLE.md](STYLE.md). Parts (blade, guard, handle, head) can use different densities.
- **Weight and mass distribution** (Dawid, 2026-12-15): set the total weight, then where it sits: a balance point slider along the weapon (towards the tip or the hand) and/or a density brush painted on the shape (heavier tip, counterweight pommel). The creator shows the centre of mass and the sweet spot (centre of percussion). Tip-heavy hits harder but is slower to start and stop; weight near the hand is faster and easier to control. The physics uses the real distribution.
- **Points placed on the shape:** grip A (leading hand), grip B (second hand, optional), tip(s), edge segments (hitbox and trail source), carry point (shoulder, back, hip).
- **Handling:** `one_handed`, `two_handed` (both hands required, A and B), `hand_and_a_half` (B optional, power moves add the second hand). Throwable / detachable flag.
- **Physics, computed from the shape:** mass (area × thickness × density, overridable), centre of mass, moment of inertia. These feed the muscle strength load, the swing time check and the weapon momentum follow-through ([PHYSICS.md](PHYSICS.md)), so a heavier head is felt without hand tuning.
- **Grip rules (Dawid, 2026-12-15):** each weapon says how a hand may hold it, so it is never held "from underneath". A grip is a hand orientation on the handle: which way the blade leaves the fist (thumb side or little-finger side), the neutral angle between forearm and blade, and the wrist range around it (tip towards the little finger / towards the thumb, sideways). Allowed grips per weapon, e.g. a sword: `hammer` (blade on the thumb side, pommel at the little finger) only; a dagger: `hammer` and `reverse` (ice-pick, blade on the little-finger side); a spear: `hammer` with either end forward. Allowed combinations for two hands (which hand leads, which grips may pair). The rig refuses a pose that breaks the rules (the wrist stops at its range), and a grip change is an explicit key, not something the wrist slides into. The physics prototype uses this for the sword (`sword.grip` in tools/physics_proto/tuning.json: hammer, neutral 100 deg, 35 deg towards the little finger, 20 deg towards the thumb).
- **Hands as slots:** each hand has its own slot (`right_hand`, `left_hand`), as in v44 where an item was attached to a hand. A two-handed weapon takes slot A and pins the other hand to grip B. Dual wield is simply one weapon per slot (green's two blades). Hand-over and detach keep the weapon's world position (v44 *Przełóż* / *Odłącz*).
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
