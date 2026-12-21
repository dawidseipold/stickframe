# fx

Smear, impact-frame, fire and particle generators (seeded). Runtime-safe (the explosion needs a GPU rendering device).

- `sf_motion_history.gd`: `SFMotionHistory`, bone and item transforms per drawing; resets on jumps.
- `sf_smear_settings.gd`: `SFSmearSettings`, body smear and weapon trail controls.
- `sf_weapon_trail.gd`: `SFWeaponTrail`, the ribbon an item's edge swept.
- `sf_trail_style.gd`: `SFTrailStyle`, a trail's shader and flat colours (built in: wind; fire is simulated instead).
- `sf_fire_settings.gd`, `sf_fire_sim.gd`: `SFFireSettings`, `SFFireSim`, simulated fire on a held weapon.
- `sf_explosion_settings.gd`, `sf_explosion_sim.gd`: `SFExplosionSettings`, `SFExplosionSim`, a 3D GPU fluid explosion (particle bursts, burning, mushroom, smoke, pushed by the character) shaded into flat bands (#34, #174). Needs a GPU.
- `sf_spark_settings.gd`, `sf_spark_sim.gd`: `SFSparkSettings`, `SFSparkSim`, a seeded spark burst drawn as pixel streaks in flat colours (#180).
- `sf_ice_settings.gd`, `sf_ice_sim.gd`, `sf_ice_crystal.gd`: `SFIceSettings`, `SFIceSim`, `SFIceCrystal`, six ice attacks of faceted 3D blades that crack from the bottom into real Voronoi pieces, with mist, frost and powder, rasterised into flat bands (#208).
- `sf_water_settings.gd`, `sf_water_sim.gd`: `SFWaterSettings`, `SFWaterSim`, seeded 3D water drops (stream, geyser, wave, splash, orb) drawn as one smooth body in flat colours with foam (#184).
- `sf_wind_settings.gd`, `sf_wind_sim.gd`: `SFWindSettings`, `SFWindSim`, seeded wind streaks as a gust, tornado or shockwave ring, with dust from the ground (#186).
- `sf_lightning_settings.gd`, `sf_lightning_sim.gd`: `SFLightningSettings`, `SFLightningSim`, a lightning strike ported from ChatGPT's Fulgur_Soft: seeded 3D channels drawn as HDR glowing tubes with bloom in their own viewport, flat bands at bake (#213). Needs a renderer.
- `sf_fx_view.gd`: `SFFxView`, trails + character + body smear on top of an `SFPixelView`.
- `shaders/`: the composite (body smear), the trail styles, and the explosion's compute shaders (fluid and render).

Spec: [docs/FX.md](../../../../docs/FX.md). Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
