# bodies

`convert_pose_editor_json.gd` turns the MakeHuman level-2 characters (exported as JSON for the browser pose sketch, kept in the project files under `stickframe-preview/pose_editor_v3/`) into `addons/stickframe/core/model/bodies/<name>.scn`:

- MakeHuman bones → SkeletonProfileHumanoid names; the upper spine bone is split into Chest + UpperChest by height, so the spine has three segments.
- Axes: MakeHuman faces +Z with the left side on +X; the plugin faces +X with the right side on +Z.
- The weapon is a rigid mesh on the hand bone (green: claw variant A on both forearms).
- Metadata for the pose rig: `pose_tips` (stump ends, top of the head), `sole_height`, `height`.

```bash
godot --headless --path . --script res://tools/bodies/convert_pose_editor_json.gd -- <dir with red.json ...> [red,blue]
```
