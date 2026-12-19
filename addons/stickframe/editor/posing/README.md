# posing

Posing tools (#12). Editor-only.

- `sf_pose_rig.gd`: `SFPoseRig`, the posing operations on a stickman `Skeleton3D`, without UI:
  - **Pivot-style drag:** every joint is a handle that turns the bone it ends (knee → thigh, ankle → shin, wrist → forearm; tips on the stump end and the top of the head). The bone turns about the view axis through its own joint, so its length and its depth along the view never change. The hips handle moves the whole figure; the neck handle bends the spine, spread over Spine/Chest/UpperChest.
  - **Pins:** a pinned hand or foot keeps its position and orientation; its elbow or knee keeps the plane it bends in, so it never flips, also after a full reach. Dragging the knee or elbow of a pinned limb swings the bend towards the cursor.
  - **3D rings:** `rotate_bone()` turns a bone about one of its own axes, never a camera axis.
  - `capture()` / `apply()` to and from `SFPose` (rotations on top of the rests, Root transform, pins), `mirror()`, `reset_bone()`, `put_on_ground()`, `snap_angle()`.
- `sf_grip_rig.gd`: `SFGripRig`, how the hands hold the weapon (#10). The weapon turns freely in the fist (drag the diamond on the weapon in a 2D view, or its rings in 3D; buttons for a 90° roll, a reverse grip, reset). It slides along its handle inside the grip zone the weapon marks ("Held at"). "Second hand on it" makes the other hand's fist follow the weapon at a point of the same zone; drag that hand to slide it along the handle. Stored in `SFPose.grip_rotations`, `grip_slides`, `grip_supports`. Green's claws have no zone: they stay fixed to the forearms. "Hand over" passes the weapon to the other hand without moving it (that hand is pinned on it; `SFPose.weapon_hands`). Weapons with grip rules stop the turn at their range. A weapon with stretch zones (#94) gets a length slider per zone: the change is stored per key in `SFPose.weapon_stretch` and blends between keys (the hand stays, the grip zone, mass and centre of mass follow).
- `sf_pose_statics.gd`: `SFPoseStatics`, gravity on a held pose (#19, #20): centre of mass with the weapon (weapon masses from the body metadata, body masses from `SFMassModel`), support area of the grounded feet, weight per foot, torque and effort (share of strength, `SFPhysicsTuning`: 1.8× gravity, ×3.3 strength) per joint, jump-height estimate from the current crouch, and **Balance** (moves the hips so the centre of mass is over the middle of the feet; feet stay). The workspace draws the centre of mass and its ground point (green inside the feet, red outside), the support outline, the % on each foot, joints coloured by effort, and a readout with the heaviest joints.
- The rig also has `twist_torso()` (a ring about a spine bone's up axis spreads the turn over hips and spine) and `put_feet_flat()` (feet near the ground go flat on it and get pinned). A pin out of reach shows a red dashed line to where it is.
- `sf_pose_reference.gd`: `SFPoseReference`, the reference photo (#42): any picture from disk, facing the current 2D view, standing on the ground through the stage centre; opacity, height in metres, offset on the view plane, flip, behind or in front of the character. Hidden in the 3D view. Workflow: match the joints to the photo, pin them.
- `sf_posing_settings.gd`: `SFPosingSettings`, the tunables (spine shares, bend hints for straight limbs, reach limit, angle snap).

- `sf_pose_workspace.gd`: `SFPoseWorkspace`, the Pose workspace shown in the Stickframe main screen: a stage with the character (lit clay, not the game look) and a side panel (character, view, pins, undo/redo, mirror, reset joint/pose, put on ground, save/load `SFPose` .tres).
  - Views: side, other side, front, back (orthographic, Pivot-style drags in that plane) and 3D (orbit; click a joint to get three rings in the axes of the bone it turns; a ring under the cursor wins over a joint behind it).
  - Mouse: left drag = pose, right click on a hand or foot = pin / unpin, middle drag = pan (2D) or orbit (3D), wheel = zoom, Ctrl while turning a ring = 5° steps. Ctrl+Z / Ctrl+Shift+Z.
  - A drag keeps going when the cursor leaves the stage. Joints that overlap on screen (left and right in the side view) go to the one nearer the camera.
  - The pose carries over when you switch the character or a body value changes the model.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
