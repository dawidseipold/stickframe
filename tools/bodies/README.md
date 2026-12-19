# bodies

`convert_pose_editor_json.gd` turns the MakeHuman level-2 characters (exported as JSON for the browser pose sketch, kept in the project files under `stickframe-preview/pose_editor_v3/`) into `addons/stickframe/core/model/bodies/<name>.scn`:

- MakeHuman bones → SkeletonProfileHumanoid names; the upper spine bone is split into Chest + UpperChest by height, so the spine has three segments.
- Axes: MakeHuman faces +Z with the left side on +X; the plugin faces +X with the right side on +Z.
- The exporter's separate stump shells are dropped; each hand is grown from the forearm's open end (rings of the forearm's width ending in a round cap), so arm and hand are one surface. The skin turns from forearm to hand over ±3.5 cm around the wrist.
- Toe joint: `LeftToes`/`RightToes` sit at the ball of the foot (72 % from the heel to the toe tip); the skin in front of it goes to the toes over ±2 cm.
- The weapon is a rigid mesh on the hand bone (green: claw variant A on both forearms).
- Metadata for the pose rig: `pose_tips` (stump ends, top of the head, toe tips), `sole_height`, `height`.

```bash
godot --headless --path . --script res://tools/bodies/convert_pose_editor_json.gd -- <dir with red.json ...> [red,blue]
```
