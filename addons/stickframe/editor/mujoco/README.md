# mujoco

Editor-only MuJoCo physics for authoring (docs/PHYSICS.md "Engines", #56). `stickframe_mujoco.gdextension` loads only in the editor; an exported game never loads MuJoCo (the runtime uses `core/physics/` only). The extension's source and build steps: [native/stickframe_mujoco](../../../../native/stickframe_mujoco/README.md).

- `sf_mujoco_model_builder.gd`: `SFMujocoModelBuilder`, the MJCF humanoid of a character from `SFPhysicsTuning`, `SFBodyParams` and its weapon.
- `sf_ragdoll.gd`: `SFRagdoll`, the clip's ragdoll (#22): a body per bone of the rig, from a chosen frame with the animation's speed and an optional hit, deterministic, baked to keys. Settings: `core/physics/sf_ragdoll_settings.gd`.
- `sf_muscle_evaluator.gd`: `SFMuscleEvaluator`, load and effort per joint for keyed poses and motions (#53).
- `sf_stabiliser.gd`: `SFStabiliser`, automatic stabilisation prototype (#54): the balance controller keeps the centre of mass over the feet and proposes steps.
- `sf_body_stabiliser.gd`: `SFBodyStabiliser`, the same controller on the character's real body (#54): built from the rig's skeleton and `SFPoseStatics` masses with the prototype's joint names; `SFPose`s in and out.
- `bin/`: built libraries (Linux and Windows editor) and the MuJoCo licence.
- `models/`, `spike/`, `preview/`: the first spike's model and scenes, and preview scenes for effort and the stabiliser.

Tests: `tests/test_mujoco.gd`, `tests/test_muscles.gd`, `tests/test_stabiliser.gd` (run only when the extension is built).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
