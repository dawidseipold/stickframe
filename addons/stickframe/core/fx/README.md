# fx

Smear, impact-frame, fire and particle generators (seeded). Runtime-safe (the explosion needs a GPU rendering device).

- `sf_motion_history.gd`: `SFMotionHistory`, bone and item transforms per drawing; resets on jumps.
- `sf_smear_settings.gd`: `SFSmearSettings`, body smear and weapon trail controls.
- `sf_weapon_trail.gd`: `SFWeaponTrail`, the ribbon an item's edge swept.
- `sf_trail_style.gd`: `SFTrailStyle`, a trail's shader and flat colours (built in: wind; fire is simulated instead).
- `sf_fire_settings.gd`, `sf_fire_sim.gd`: `SFFireSettings`, `SFFireSim`, simulated fire on a held weapon.
- `sf_explosion_settings.gd`, `sf_explosion_sim.gd`: `SFExplosionSettings`, `SFExplosionSim`, a 3D GPU fluid explosion (particle bursts, burning, mushroom, smoke, pushed by the character) shaded into flat bands (#34, #174). Needs a GPU.
- `sf_fx_view.gd`: `SFFxView`, trails + character + body smear on top of an `SFPixelView`.
- `shaders/`: the composite (body smear), the trail styles, and the explosion's compute shaders (fluid and render).

Spec: [docs/FX.md](../../../../docs/FX.md). Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
