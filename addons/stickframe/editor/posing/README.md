# posing

Posing tools (#12). Editor-only.

- `sf_pose_rig.gd`: `SFPoseRig`, the posing operations on a stickman `Skeleton3D`, without UI:
  - **Pivot-style drag:** every joint is a handle that turns the bone it ends (knee → thigh, ankle → shin, wrist → forearm; tips on the stump end and the top of the head). The bone turns about the view axis through its own joint, so its length and its depth along the view never change. The hips handle moves the whole figure; the neck handle bends the spine, spread over Spine/Chest/UpperChest.
  - **Pins:** a pinned hand or foot keeps its position and orientation; its elbow or knee keeps the plane it bends in, so it never flips, also after a full reach. Dragging the knee or elbow of a pinned limb swings the bend towards the cursor.
  - **3D rings:** `rotate_bone()` turns a bone about one of its own axes, never a camera axis.
  - `capture()` / `apply()` to and from `SFPose` (rotations on top of the rests, Root transform, pins), `mirror()`, `reset_bone()`, `put_on_ground()`, `snap_angle()`.
- `sf_posing_settings.gd`: `SFPosingSettings`, the tunables (spine shares, bend hints for straight limbs, reach limit, angle snap).

Coming next: the Pose workspace in the main screen (2D views side / other side / front / back, 3D refinement, undo/redo).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
