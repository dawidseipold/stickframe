# locomotion

Walk and run cycles per character, and filling the way between two keys with a walk, run or jump
(#105; the jump's arc is `core/anim/sf_flight.gd`). Decisions: docs/ANIMATION_SYSTEM.md "Locomotion".

- `sf_gait_generator.gd` (SFGaitGenerator): one cycle from `SFGaitParams` on the character's body:
  footprints, foot arcs with heel strike and roll over the ball, hip bob, pelvis/chest twist,
  lean, arms that swing or hold. Every drawing is a key; standing feet are pinned.
- `sf_gait_measure.gd` (SFGaitMeasure): measures any cycle clip (generated or hand-made): speed,
  step length, ticks per cycle, duty, foot lift, hip bob, airborne, and how far a standing foot
  slides.

- `sf_travel_solver.gd` (SFTravelSolver): fills the way from one key to the next with a walk or
  run (#105 part 3): gait by speed, footstep plan landing on the goal feet, hips over the support,
  proposed drawings in an `SFTravel` (core/data). The Motion tab's `SFTravelCard` drives it.

Presets: `tools/locomotion/make_presets.gd` writes `core/model/locomotion/<id>*.tres`;
`tests/test_locomotion.gd` fails when they no longer match the generator.
