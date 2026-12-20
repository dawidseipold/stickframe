# physics

Authoring physics shared by editor and runtime (docs/PHYSICS.md). Runtime-safe, deterministic.

- `sf_physics_tuning.gd`: `SFPhysicsTuning`, masses, strengths and the other tunables (from the MuJoCo prototype).
- `sf_mass_model.gd`: `SFMassModel`, segment masses and lengths of a character.
- `sf_physics_layer.gd`: `SFPhysicsLayer`, a clip's physics layer: blend curve, per-part share, speed and bounce, weapon follow-through, balance assists.
- `sf_physics_pass.gd`: `SFPhysicsPass`, runs the layer tick by tick and puts it on sampled poses (the editor's `SFPhysicsRunner` builds it for the workspace and the bake).
- `sf_balance_assist.gd`: `SFBalanceAssist`, one balance correction kept in the layer.
- `sf_ragdoll_settings.gd`: `SFRagdollSettings`, a clip's ragdoll (start frame, hit, seed); simulated by `editor/mujoco/sf_ragdoll.gd`.
- `sf_muscle_fatigue.gd`: `SFMuscleFatigue`, endurance per muscle group (#75).
- `sf_rest_pose.gd`: `SFRestPose`, the pose a character returns to and can hold (#75).
- `sf_weapon_swing.gd`: `SFWeaponSwing`, the weapon creator's test swing.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
