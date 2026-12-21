# Lightning

Read [README.md](README.md) first (process, light, softness, freedom, delivery).

## 1. Status (2026-12-21)
- **Strike in the plugin** (#213, Dawid: "dobra jest ok"): `SFLightningSim` / `SFLightningSettings` port `Fulgur_Soft`. Phases from the Blender scene: leader 56 ticks, strike 184 ticks re-striking every 4 ticks (white core r 0.06-0.16 m at Fulgur's emission 37 plus a fan of glow, mid and deep bolts landing on a ~1.8 m ring, each with branches), ground corona arcs, ion sparks, debris, fade 60 ticks; two-level glow. Settings: direction and depth, height, roughness, fan, branches, radii, scale, timing, extras, colour presets/custom, bloom, bands. Preview: `tools/fx/lightning_preview.gd` (modes fulgur, side, bake). Known gaps: glow a little weaker and less violet than Blender; dark debris doesn't show in the bake; the floor glow isn't baked (side view).
- **Base to build on: ChatGPT's `Fulgur_Soft`** (Blender, Dawid's first ChatGPT attempt, "FULGUR | Lightning attack"). Commit it to `fx_sources/lightning/Fulgur_Soft.blend` with its render settings. Dawid: if Claude's last round was weak, scrap it and use this one; it was (side by side: Claude's impact was blown out to white and its ground cracks looked like neon, Fulgur's bolts are soft and violet with a dark crater).
- Claude's eight rounds (CPU flat bands, Godot 3D, Blender with six methods) were all rejected. Their lessons are in section 5 so they are not repeated.

## 2. Dawid's requirements
Answers of 2026-12-20 21:20 and later feedback:
1. **Real 3D branching paths**, then shading, then the bake. Bolts are 3D, never a flat 2D plane facing the camera.
2. **Many attack types**, added over time. Start with: the strike (section 3), the orb (section 4), an aura on a weapon and an aura on the body ([auras_and_coatings.md](auras_and_coatings.md)).
3. **Look depends on the colour.** White-hot thin core, coloured wide glow, flicker. Default white-blue; presets (purple, violet, blue, yellow, red, green, white...) plus fully custom colours.
4. **Extras, all toggleable, on by default:** ground flash, scorch mark, sparks, smoke, debris.
5. **Style like TJ3qO20IZXM** (his favourite), but in many colours.
6. **Light and softness:** bolts are soft and part of the scene ("realnie te pioruny po lewo są soft"); they light the floor strongly near the impact with big contrast; the rest of the floor stays dark and neutral (not washed in colour); visible bloom; colour must survive (not everything white).
7. **Surroundings react:** debris, dust, smoke, particles, the floor lit by the flashes.

## 3. Attack 1: strike (main reference TJ3qO20IZXM, purple)
What happens in the reference (frames analysed 2026-12-20):
1. A thin, nearly straight beam comes down from the sky: white core, purple glow. It stays about 1.5 s.
2. Small jagged arcs crawl over the ground in a loose ring round the impact and keep flickering.
3. Big impact: a fan of 6 to 10 thick branching bolts slants down from above and converges on one point. The core blows out to white with a flash ball and a glowing shock ring on the ground; a dark scorched crater; black debris chunks thrown up; RGB split (chromatic aberration) on the bolts and ground distortion.
4. The bolts re-strike with new shapes almost every frame for about 3 s.
5. Fade to a dark scorch, with leftover crawling arcs and purple embers.
6. Bolts are jagged with small side branches and vary in thickness; the glow is wide.

Check Fulgur against this list (side by side, synced) and close the gaps: debris thrown up, the dark crater with black chunks, RGB split, re-strike rhythm, leftover arcs and embers at the end.

## 4. Attack 2: orb (Dawid 2026-12-20 21:54)
"A ball that flies forward, it rotates, and it produces lightning out of itself." A charge at the hand, a spinning ball with arcs over its surface, bolts thrown off it (some hitting the ground), its own moving light lighting the floor as it travels, a burst at the end. Same colour freedom and extras.

## 5. What was rejected (don't repeat)
- Thin straight beam, too few ground arcs, no light ball at impact; a fan that looked like a bush or tree (too thick, too many branches); tiny scorch.
- Flat-band rings and fake light quads on the stage ("tandetne"); hard bolts that look painted.
- Godot 3D ribbons with Environment glow: "nie wygląda to dobrze".
- Blender, too white and too hard; floor tinted purple everywhere instead of dark with a concentrated hotspot; bloom that is there but doesn't read.

## 6. References
- TJ3qO20IZXM "unity realtime vfx pack lightning attack": **main style** (section 3).
- 3ZMGD6yApLE "Lightning Smash VFX UE5" (blue-white): a soft charge flash on the raised weapon, a bolt from the sky hits the weapon and branches to the ground; after that the weapon stays charged with crackling arcs. **Weapon coating reference.**
- OHBVcaV8w5M "Blender 3.1 Lightning Along A Curve, Geometry Nodes" (technique): resample a curve, offset by noise times a parabola (-x²+x) so both ends stay fixed, branches as smaller curves at random points, curve to mesh with a tapering radius, emission and bloom.
- oy67wbtPC9A "Unity VFX Tutorial Lightning effects" (technique): a magic circle on the ground with an orb above it and arcs jumping from the orb to the ring; line or trail renderers with scrolling noise, flash billboards, beams and sparks.
- LvXAvcrSHf4 (portfolio with fire, ice, lightning attacks).
Dawid has the video files locally (`F:\Videos\Fire`, file names contain the ids).

## 7. Deliverables
1. Fulgur committed with a render script that takes colour (preset or custom RGB), seed and toggles.
2. Strike: side by side with TJ3q (synced), plus 5-6 colours.
3. Orb: render plus colours.
4. After Dawid's OK on the look: bake into Stickframe ([README.md](README.md) section 3), preview sheet, tests, [../FX.md](../FX.md) section.
