# stage

The 3D set: SubViewport, free-view camera, gizmos, onion skin.

- `sf_free_view.gd`: `SFFreeView`, orbit / pan / zoom / fly / focus / snap state of the work camera (#11).
- `sf_stage_grid.gd`: `SFStageGrid`, ground grid with the +X (facing) and +Z (right side) axes.

The stage itself still lives in the Pose workspace (`editor/posing/sf_pose_workspace.gd`) until the main-screen layout (#6) splits it out.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
