# anim

Evaluation: keys, spacing, inbetweens, layers, final pose.

- `sf_clip_timing.gd` (SFClipTiming): frames ↔ ticks, clip length, which keys a frame sits
  between, held drawings (1s/2s/3s), the pose at any frame (stepped or smooth).
- `sf_pose_blend.gd` (SFPoseBlend): the inbetween of two poses (slerp along the short arc, pins
  that both keys share glide so planted feet stay planted, weapon grip blended too), each body
  part on its own eased t; the second hand lets go or grabs between keys.
- `sf_spacing.gd` (SFSpacing): spacing charts (#15): where each drawn inbetween sits between two
  keys, halving presets and custom charts.
- `sf_easing.gd` (SFEasing): inbetween modes (even, smooth, ease in, ease out) and the body parts
  they can be set for (#96).
- `sf_flight.gd` (SFFlight): flights between airborne keys keep their momentum (ballistic arc of
  the centre of mass, or aimed at the landing spot, or exaggerated through the keys), and moving
  the landing key to where the arc lands (#89).
- `sf_gait_params.gd` (SFGaitParams), `sf_gait_cycle.gd` (SFGaitCycle), `sf_locomotion_set.gd`
  (SFLocomotionSet): a character's locomotion library (#105): how a walk or run cycle moves, the
  cycle clip with what it measures, and picking cycles by speed. The generator and the measuring
  live in `editor/locomotion/`.
- `sf_foot_step.gd` (SFFootStep) + `sf_step_settings.gd` (SFStepSettings): a foot on the ground in
  two keys at different places lifts and steps on an arc instead of sliding; both feet step one
  after the other; per-key Auto / Custom / Slide (#102).
- `sf_recipe_timing.gd` (SFRecipeTiming): plays a recipe ([SFRecipe], #18): clips between IN and
  OUT, repeats, transitions, each clip placed where the one before left the figure.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
