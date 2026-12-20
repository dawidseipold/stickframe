# Ice

Read [README.md](README.md) first.

## 1. Status (2026-12-20)
Merged (PR #209, issue #208) after 18 prototype rounds with Dawid: `SFIceSim`, `SFIceSettings`, `SFIceCrystal` (CPU raster, six attacks). The first take (#182/#183) was rejected. Accepted "for now"; open points in section 3.

## 2. Dawid's requirements (all rounds)
- Everything real 3D meshes, then shading, then bake. Ice must look fairly **realistic** (Fab references), anime-like **faceted crystalline blades**, not random trapezoids.
- Crystals **bigger than the character**, irregular in size, spacing, depth and timing (regular growth looked artificial), **leaning forward** (about 38° ± 10).
- Stacked, clustered formations: one big, a few medium, many small; never single spikes standing apart.
- **Rhythm is a setting:** continuous (tick tick tick) or stepped (tick, pause, tick).
- **Cyan palette is the default** (presets natural, glacier, cyan, dark teal, frost, cursed, plus custom).
- Extras (toggles, on): frost patch and ground cracks, snow powder, glowing chips that fly, land, lie and fade, mist rolling along the ground. It must feel COLD. The ground (frost, rubble) clears about 0.5 s after the break; resting pieces fade soon.
- **Breaking is physical:** 3D models split into pieces (Voronoi fracture); a small scratch first, then a sudden spread, **starting from the bottom**; pieces fall by gravity or are blown sideways (option); millions of tiny shards plus lingering powder. A 2D crack texture was rejected.
- Six attacks: wave, crown round the caster, wall (huge fan), ice rain from the sky (big and fast), barrage (many icicles at super speed), charged lance.
- **Lance:** charges high above the head (about 5 s in the test, a setting) with wind round it, strains in place, then boom and huge speed, flies far; it sticks in or shatters on impact, it does not spawn new crystals. Charge = variant 8: a growing core plus two layers of pieces that join into a whole while spinning ever faster; particles from varied places gather **in front of the tip**, condense more the closer to completion and orbit with it, then flow streamlined to the back (no cross or triangles at the tail). Tail flow variant 4 (spiral) **"for now, to be improved later"**.
- Shape notes from the references: clusters of many shards fused into a mass with a rocky base, fractured faces, a frost patch under every formation.

## 3. Open (next tasks)
1. **Light and material** (Dawid 2026-12-20): ice looks flat and hollow or watery inside. It needs reflections, highlights, inner depth (refraction, internal facets, a glow in the core), and the effect should light the surroundings with a cold tint. Show an unbaked Blender render first.
2. Improve the lance tail flow (variant 4 was accepted only for now).
3. Dawid asked for "all around" attacks that impress more.

## 4. References
_KdjKIpsW5Y (icicles from a hovering crystal, star frost cracks), CImS3UOGdF8 (lances, bouquet clusters, frost cracks), I2TjNA577fo (dense carpet, loose inspiration, too simple and symmetric), LvXAvcrSHf4 (portfolio: frost trail, encase and shatter, sea-urchin burst), Fab listings 0e49080b..., 5e0a860c... (cyan glassy crystals on frost patches), realism targets c23ac815..., e2d8fabf..., 7a231cc4..., particles 13db8392... (ice burst in stages, glowing chips). My Hero Academia Todoroki frames (shape of anime ice). Dawid's screenshots are in the project's shared files (`fx_refs/ice/`).
