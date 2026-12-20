# Fire and explosions

Read [README.md](README.md) first. Full history, video analysis and technique notes: [fire_history.md](fire_history.md).

## 1. Status (2026-12-20)
- **Explosion merged** (PR #179, issue #174): a 3D GPU fluid (`SFExplosionSim`, `SFExplosionSettings`, `core/fx/shaders/explosion_*.glsl`) shaded into 8 fire and 3 smoke bands, baked from `fx` events. Dawid: "No i to jest kurwa wybuch." Keep its motion.
- **Sword fire** (`SFFireSim`) accepted earlier.
- **Open:** Dawid's general point that fire must emit far more light (lighting the floor, the character and the smoke around it) and look less flat. More fire attacks (auras on the weapon and the body) come later ([auras_and_coatings.md](auras_and_coatings.md)).

## 2. Dawid's requirements (all still valid)
- Realistic fire, not "a realistic fluid", not plasma, not hot metal, not "a tree pouring". Combine techniques: fluid for motion, volume and shading for the look, particles only for sparks.
- Phases: contact point, ignition, the air spreads the fire, things burn, smoke appears. **Fire burns about 6-7 s before smoke covers it** (ref NKJvcVM6jvE from 0:16).
- The bright fire stays inside and keeps brightening; smoke wraps it from outside, it never punches through.
- A small mushroom: fire and smoke rise, roll under themselves and spread sideways.
- Smoke lasts long; all smoke parameters exposed (amount, hang time, rise, spread, thickening, fade).
- Real fire is redder than the washed-out reference films.
- Not every explosion goes up: sideways, all around etc. (emitter shape, tilt, offset are settings).
- A character moving through pushes the gas (its side silhouette over the whole depth), never by moving particles directly.
- Colour is free: natural presets (red-orange, yellow, white, blue, green, violet) plus custom.
- Sparks are a separate optional module ([sparks.md](sparks.md)), not many sparks in an explosion.
- Cheap editor preview is fine; the final bake must look as good as possible.
- Live flames reacting to the other player in game: postponed.

## 3. Next tasks
1. Light pass: the explosion lights its surroundings (floor hotspot with strong falloff, light on the character and on the smoke from inside), visible bloom in the unbaked render, then carried into the bands at bake. Show before/after side by side.
2. Fire auras (weapon, body): see [auras_and_coatings.md](auras_and_coatings.md).

## 4. References
NKJvcVM6jvE (real depot explosion, the ideal timing), xSyUkV5lm5U (Blender Mantaflow, best made but thin), mh9tyFnzSUw, fExWG2UbPqo, ySGnLmqvj8c (Godot), godotshaders "improved fireball", LF2 FX sheet (style). Analysis in [fire_history.md](fire_history.md) section 3.
