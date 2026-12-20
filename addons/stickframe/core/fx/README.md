# fx

Smear, impact-frame, fire and particle generators (seeded). Runtime-safe.

- `sf_motion_history.gd`: `SFMotionHistory`, bone and item transforms per drawing; resets on jumps.
- `sf_smear_settings.gd`: `SFSmearSettings`, body smear and weapon trail controls.
- `sf_weapon_trail.gd`: `SFWeaponTrail`, the ribbon an item's edge swept.
- `sf_trail_style.gd`: `SFTrailStyle`, a trail's shader and flat colours (built in: wind; fire is simulated instead).
- `sf_fire_settings.gd`, `sf_fire_sim.gd`: `SFFireSettings`, `SFFireSim`, simulated fire on a held weapon.
- `sf_explosion_settings.gd`, `sf_explosion_sim.gd`: `SFExplosionSettings`, `SFExplosionSim`, a simulated explosion (masses, tongues, ground wave, smoke) shaded into flat bands (#34).
- `sf_fx_view.gd`: `SFFxView`, trails + character + body smear on top of an `SFPixelView`.
- `shaders/`: the composite (body smear) and the trail styles.

Spec: [docs/FX.md](../../../../docs/FX.md). Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
