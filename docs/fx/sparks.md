# Sparks

Read [README.md](README.md) first.

## 1. Status (2026-12-20)
Merged and accepted by Dawid: `SFSparkSim` / `SFSparkSettings` (PR #181, #201, #203). A separate optional module reused by other effects (sword clashes, impacts). Dawid: "We're close, those look a bit better"; the method matters more than the count.

## 2. Dawid's requirements
- Direction follows the striking blade's motion, never random.
- Modes: impact (default) and scrape.
- The burst grows out of nothing: a small ragged bright dot, no cross or star flash (star kept as an option, off).
- Streaks start as a dot and stretch; long streaks mixed with short dots; gravity pulls them down a little.
- Blade on blade throws two sprays (second spray on by default, about 40 %); optional bounce off a struck surface (reflect the incoming direction); cooling with distance as well as age (white, orange, red).
- Count is a setting and can be zero; few sparks in an explosion.

## 3. Open
- Light: a clash spark should flash light on the blades and the character for a frame or two (general rule in [README.md](README.md)).

## 4. References
tQzVCR6froA (Blender geometry nodes sparks: dense spray reflecting off a surface, white-hot core, cooling by distance). Dawid's photos of a sword clash.
