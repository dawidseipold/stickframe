# anim

Evaluation: keys, spacing, inbetweens, layers, final pose.

- `sf_clip_timing.gd` (SFClipTiming): frames ↔ ticks, clip length, which keys a frame sits
  between, held drawings (1s/2s/3s), the pose at any frame (stepped or smooth).
- `sf_pose_blend.gd` (SFPoseBlend): the inbetween of two poses (slerp along the short arc, pins
  that both keys share glide so planted feet stay planted, weapon grip blended too).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
