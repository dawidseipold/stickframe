# director

Camera rigs, shots, cuts, filters (docs/CAMERA_DIRECTOR.md).

- `sf_direct_workspace.gd`: `SFDirectWorkspace`, the Direct workspace (#35): actors, cameras, pilot, keys, distance readout.
- `sf_actor_poser.gd`: `SFActorPoser`, an actor on the stage posed from its clip on a scene tick, and the points cameras aim at.
- `sf_camera_card.gd`: `SFCameraCard`, the selected camera's groups (Lens, Follow, Look at, Rail, Shake, Pixels).
- `sf_target_card.gd`: `SFTargetCard`, a follow / look-at target (actor chips, part icons, lag, axis locks).
- `sf_actor_card.gd`: `SFActorCard`, one actor (character, clip, place, facing).
- `sf_scene_timeline.gd`: `SFSceneTimeline`, ruler in seconds and ticks, a lane of keys and shakes per camera.
- `sf_shot_card.gd`, `sf_time_span_card.gd`: `SFShotCard` (camera chips, transition icons, length) and `SFTimeSpanCard` (speed presets, length, ease; hold length) (#36).
- `sf_filter_row.gd`, `sf_shutter_card.gd`: `SFFilterRow` (one film filter: strength, key, style flag) and `SFShutterCard` (#37).
- `sf_scene_renderer.gd`: `SFSceneRenderer`, renders the program of a Direct scene to PNG frames + an `SFCinematic` (#38); the Render button in the transport.
- `sf_camera_gizmo.gd`: `SFCameraGizmo`, a placed camera drawn on the stage.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
