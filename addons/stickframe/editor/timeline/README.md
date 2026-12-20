# timeline

Keys, holds, spacing curves, tracks, markers, event lanes.

- `sf_timeline.gd` (SFTimeline): the timeline Control under the Pose workspace's stage (#14).
  Lanes: ruler (authoring frames + game ticks), keys (diamond = key, dot = breakdown, strokes =
  new drawings, so 1s/2s/3s read at a glance, a purple dot = events are bound to the key),
  markers, one lane per event track, charts of forces over ticks, warnings. Click/drag = playhead,
  drag a key = move it (bound events follow), wheel = scroll, Ctrl+wheel = zoom. Milliseconds only
  in tooltips.
- `sf_motion_analysis.gd` (SFMotionAnalysis): plays the smooth motion tick by tick on the pose rig
  and measures load in g, ground force (takeoff, landing), weapon tip speed and hit force, joint
  effort including the force that accelerates each part, and balance in motion (zero-moment point
  against the feet). Problems become warnings over tick ranges: tipping over, a joint over its
  strength, feet that slip or would pull the floor, moving in the air without support.
  Tunables: `SFPosingSettings` group "Motion".

- `sf_travel_card.gd` (SFTravelCard): the Motion tab card for walks and runs between keys (#105).
- `sf_transitions_panel.gd` (SFTransitionsPanel): the Chain tab, the transitions tester (#18): clips
  with repeats and transitions played on the stage, reversed, saved as an `SFRecipe`.

The Pose workspace wires both in: Key / Breakdown keep the stage's pose on the playhead's frame,
editing the pose on a key updates the key, Space plays on the holds, arrows step frames
(Shift = keys), K = key, Delete = delete key. Clips save as `SFAnimation` (.tres).

Not yet: spacing presets and curves (#15, inbetweens are even), undo for timeline edits, editing
events from the timeline (#27 lanes are shown, not edited), video reference synced to the timeline
(#42), leg-lift assist (#20).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
