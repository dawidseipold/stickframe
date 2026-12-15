# runtime

What the game uses. No editor dependencies: a game exports with only `core/` and `runtime/`.

- `stickframe.gd`: `Stickframe`, version constant and the home for shared runtime entry points.
- `sf_game_animation.gd`, `sf_game_event.gd`: the baked move the game plays and its events.
- `sf_sprite_player.gd`: `SFSpritePlayer`, plays an `SFGameAnimation` on gameplay ticks into a Sprite2D/Sprite3D, from the right or the left side (`facing`).
- `sf_event_resolver.gd`: `SFEventResolver`, authored event lanes → tick-timed `SFGameEvent`s.
- `sf_event_bus.gd`: `SFEventBus`, signals and per-type handlers for animation events.
- Planned: `sf_live_fighter.gd` (#26).

Layout and rules: [docs/ARCHITECTURE.md](../../../docs/ARCHITECTURE.md).
