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
Character facts (names, stats, personalities, move lists) live in the game repo; this repo only needs what the model and animation tools use.

## Per-character presets (starting points, tune in the tool)
| | height | build | mass |
|---|---|---|---|
| red | medium | medium, muscular | medium |
| blue | tall | thin | light-medium |
| purple | medium | fat | heavy |
| green | short | thin | light |
