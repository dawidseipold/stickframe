# model

The parametric stickman (docs/CHARACTER_MODEL.md).

- `sf_stickman_builder.gd`: `SFStickmanBuilder`, Skeleton3D with SkeletonProfileHumanoid bone names and round meshes per segment from an `SFCharacter`.
- `sf_stickman.gd`: `SFStickman`, a node that shows a character and rebuilds live when its parameters change.
- `presets/`: starting characters (red, blue, purple, green). Each points at a ready-made body in `bodies/` through `SFCharacter.model`; without one, `SFStickman` generates the capsule stickman from the body parameters.
- `bodies/`: the MakeHuman level-2 bodies (stump hands, weapon in hand) as scenes: `Skeleton` with humanoid bone names, a three-segment spine, rests without rotation, facing +X. Made by `tools/bodies/convert_pose_editor_json.gd`; they carry `pose_tips`, `sole_height`, `height`, `grips` (handle axis, grip zone, second-hand place per weapon hand) and `fists` (fist centre per hand) as metadata for the pose and grip rigs. Weapons hang under `<Hand>/Grip/Weapon`. Temporary until the base body generator (#66) builds them in the plugin.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
