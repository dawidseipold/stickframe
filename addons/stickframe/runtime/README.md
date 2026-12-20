# runtime

What the game uses. No editor dependencies: a game exports with only `core/` and `runtime/`.

- `stickframe.gd`: `Stickframe`, version constant and the home for shared runtime entry points.
- `sf_game_animation.gd`, `sf_game_event.gd`: the baked move the game plays and its events.
- `sf_sprite_player.gd`: `SFSpritePlayer`, plays an `SFGameAnimation` on gameplay ticks into a Sprite2D/Sprite3D, from the right or the left side (`facing`).
- `sf_event_resolver.gd`: `SFEventResolver`, authored event lanes → tick-timed `SFGameEvent`s.
- `sf_event_bus.gd`: `SFEventBus`, signals and per-type handlers for animation events.
- `sf_frame_data.gd`: `SFFrameData`, startup/active/recovery ticks and cancel windows of a baked move from its `phase` and `cancel_window` events.
- `sf_debug_overlay.gd`: `SFDebugOverlay`, a Control that draws the frame data bar, the counts and fired events over a fighter (game or preview).
- `impact/`: impact frames (#33): `SFImpactContext` (the game's facts about a hit), `SFImpactRules` and `SFImpactBand` (strength and bands, tunable), `SFImpactDirector` (→ `SFImpactPlan`: frames, hitstop, shake), `SFImpactView` (draws the frames flat in `SFImpactPalette`).
- `sf_smooth_frames.gd`: `SFSmoothFrames`, the optional smooth inbetween frames of a baked move in their own sheet (#138); `SFSpritePlayer.smooth` shows them.
- Postponed: `sf_live_fighter.gd` (#26, only for a ragdoll later).

Layout and rules: [docs/ARCHITECTURE.md](../../../docs/ARCHITECTURE.md).
