# Fire and explosion: full history and technique notes

> **2026-12-20 update:** the explosion was then merged (PR #179) and Dawid was happy with it. This file is kept as the full history and technique notes; the current brief is [fire.md](fire.md). Image paths below (`refs/`, `frames/`, `stickframe/...`) are in the project's shared files, not in the repo.

Original status: Written 2026-12-20 so that any person or AI (Claude or ChatGPT) can pick up the work with no history. Everything Dawid asked for, every reference he sent, what was tried, why he rejected it, and where the code is.

Repo: `github.com/dawidseipold/stickframe` (Godot 4.8 GDScript editor plugin, `addons/stickframe/`). Read `README.md`, `docs/DECISIONS.md`, `docs/STYLE.md` and `docs/FX.md` first. The game that uses the result: `github.com/dawidseipold/the-destroyers` (1v1 2.5D fighter, side view).

---

## 1. Goal in one paragraph

A **realistic fire explosion** (red's power) that is simulated in **3D** (fluid simulation + particles + shading + lights), then **baked into pixel-art sprite frames** by Stickframe's bake. It must read as real fire, not as "a realistic fluid", not plasma, not hot metal, not "a tree pouring", not "a weird thing". The editor preview may be cheap; the **final bake must look as good as possible** (bake time is not a constraint).

## 2. Dawid's requirements (all of them, with his words)

Quotes are Dawid's own (Polish), translated where helpful.

### 2.1 Process (hard rule)
1. Build the effect **in 3D first** (real geometry/particles in a real simulation).
2. Then shader / light on those 3D things.
3. Only then bake to sprites.
- "Nie rób nic na teksturach 2D, oprócz samego cieniowania… Wszystko ma być w 3D, wszystko ma być na partiklach, wszystko ma dostawać dopiero shader… dopiero wtedy bejkujemy." (No 2D texture work except shading; everything in 3D, on particles, then shader, then bake.)
- An explosion = a core plus smaller billows around it plus particles, moved by a **fluid simulation**. "Ogólnie chodzi o symulację fluidów i połączona z velocity."
- "To ma być realistyczny ogień, a nie realistyczny fluid… masz połączyć po prostu techniki." (Combine techniques: fluid for motion, particles/volumes and shading for the fire look.)
- A 2D side-view fluid was rejected: "wygląda bardziej jak… plazma, jakiś rozgrzany metal". "I też na fraktalach to bazujesz" (looks procedural / fbm-noise based, lacks "that something").
- He can make textures with ChatGPT if truly needed: ask him with an exact list.

### 2.2 Look and timeline
- Real phases (his description, 04:35): a contact point → ignition → the air spreads the fire → things start burning → smoke appears.
- **Fire burns ~6-7 s before smoke covers it** (his ref video NKJvcVM6jvE from 0:16). "Wybuch jest za szybko przykrywany dymem, przez to wybuchu prawie, że nie ma."
- The bright fire stays **inside**, keeps brightening; smoke **wraps around it from outside**, it does not punch through the fire. "Wybuch powinien… być w środku, on się powinien rozjaśniać… ten dym powinien… zacząć otaczać wybuch."
- **Small mushroom:** fire and smoke rise, **roll under themselves**, spread **sideways**. "Ten ogień powinien… bardziej wylecieć w powietrze, on się tu powinien zawijać wokół siebie, powinien się zacząć rozprzestrzeniać na boki." Earlier versions "expanded upward instead of sideways too, which was weak".
- Smoke lasts long (the LF2 reference only fades fast because it has few frames).
- **All smoke parameters exposed**: amount, how long it hangs, rise speed, spread, thickening, fade.
- Dense: of his favourite video (xSyUkV5lm5U) he says "najlepiej zrobiony wybuch, tylko mało gęsty" (best made, but not dense enough).

### 2.3 Interaction
- A character running/flying through **pushes the fluid** (injects its velocity), smoke follows and curls behind. Moving particles directly by the body "looked like moving 3D objects… worse than nothing".
- Side view: the character affects **everything inside its 2D silhouette**, regardless of depth ("on poruszy wszystko z perspektywy 2D").
- The environment should react to effects (game side; Stickframe must make it possible).

### 2.4 Style reference
- **Little Fighter 2** sprites (FX sheet: `refs/lf2_fx_sheet.png`, fire explosion crop `refs/lf2_fire_explosion_crop.png`). LF2 has few frames but reads well because it is fast. Dawid: "nie bójmy się po prostu kraść z takich sprite'ów". Proposed by Claude, not confirmed: use as reference, do not copy pixels.
- The house pixel look of Stickframe must not change (`docs/STYLE.md`): flat palette, nearest-neighbour, pixel outline optional.
- He wants **many side-by-side comparisons** (current vs new vs variants), never a single image.

### 2.5 Scope rules
- Stickframe owns visuals only (no damage/hitbox logic). Deterministic: fixed step (60 ticks/s), seeded randomness, same seed → same bake.
- Runtime part (`addons/stickframe/runtime/`) must not need editor code. The heavy 3D sim/render can be editor-only (it is baked).
- After fire: ice (3D generated crystals → shader → sprite) and other effects.

## 3. References

Status column is honest: what has actually been looked at.

| Reference | What Dawid says | Viewed? |
|---|---|---|
| Photo of a real fireball (`refs/real_explosion_photo.png`) | "compare how far your results are from this" | Yes |
| LF2 FX sheet (`refs/lf2_fx_sheet.png`) | style target, "see how fires are made" | Yes |
| youtu.be/NKJvcVM6jvE from 0:16 | ideal explosion: 6-7 s of fire before smoke, mushroom roll-up | Yes (file, 12-20), see 3.1 |
| youtube.com/watch?v=xSyUkV5lm5U | best made explosion, but not dense | Yes (file, 12-20), see 3.1 |
| youtube.com/watch?v=mh9tyFnzSUw | explosion ref | Yes (file, 12-20), see 3.1 |
| youtube.com/watch?v=fExWG2UbPqo | "też nieźle" (also good) | Yes (file, 12-20), see 3.1 |
| youtube.com/watch?v=ySGnLmqvj8c | Godot, ~1 h video (technique) | Yes (file, 12-20), see 3.1 |
| YouTube playlist PL7syQF2Ks9NImGi8iZNzVHD66WscQwE8p | VFX playlist, video 3 shows a full explosion | **No** |
| godotshaders.com "improved fireball" | shader look ref | Yes (page) |
| youtube.com/watch?v=74XywaLGO5Q | for OTHER effects later, not fire | No |
| spriters-resource LF2 page | sprite source | No (blocked), Dawid sent the sheet |

Lesson: every iteration before 12-20 07:10 was made **without seeing the videos**. Dawid now downloads videos to `F:\Videos\Fire`; Claude stages them and cuts frames with ffmpeg. Contact sheets: project files `stickframe/fire_docs/frames/`. That is the main reason it failed. Whoever continues must watch them frame by frame first and write down, per video, timings and shapes (section 6 template).

The photo shows: one dense mass of many small rounded billows (cauliflower), white-yellow core low in the middle where the fuel source is, orange body, dark red/brown cooler pockets in the gaps between billows, almost no black smoke yet, sharp silhouette against black, billows ~1/10 of the ball's width.

The LF2 fire explosion row: ~10 frames. Frame 1-3 a small white-yellow flash grows fast into a round, lumpy ball with bright yellow core and orange/red rim; 4-5 the ball is largest, orange with red cracks; 6-7 red-brown with dark spots, top flattens; 8-10 brown smoke that drips and thins. Few colours, hard edges, big shapes.

### 3.1 Video analysis (frames in `fire_docs/frames/`)

**NKJvcVM6jvE** (real ammunition depot, 30 fps; times are video time). Sheets `nk_ignite.png` (16.6-19.0 s at 10 fps), `nk_16_24.png`, `nk_24_36.png`, still `nk_18.png`.
- 16.9 s ignition: a wide, flat, almost white dome hugging the ground, wider than tall, glowing haze around it. Small dark debris dots fly out of it.
- 17.0-17.6 s: dome swells, still mostly white-yellow; first dark soot pockets appear on its left side.
- 17.8-19 s: becomes a round cauliflower ball sitting on the ground. Dark brown/black soot is already **inside the creases between** bright billows (not a shell outside). Bright parts: white-yellow core, orange rims. Orange glow lights the surrounding haze.
- 19-22 s: thousands of glowing orange sparks/embers burst out in a wide cone and drift down; the ball rises and grows.
- 20-23 s: lower half turns to dark smoke (the stem), fire stays on the upper billows, more and more covered by dark smoke from below/inside. Fire visible for roughly 6-7 s total.
- Second camera (24-36 s, a later moment): grey mushroom, narrow stem, big cauliflower cap; a fire patch still burns on one side of the cap and fades by ~27.5 s. Cap keeps rolling and rising slowly.

**xSyUkV5lm5U** (Blender, "best made, not dense"). Sheets `xs_open.png`, `xs_grow.png`, `xs_340.png`, settings `xs_emit.png`, `xs_part.png`, `xs_dom.png`, `xs_shade.png`.
- Look: a luminous, translucent orange-white volume with fine wispy detail and cauliflower billows; a mushroom cap on a stem of rising fire streaks; a low wide **skirt of grey smoke rolling out along the ground**; then the cap turns to grey/black smoke from the outside and bottom in.
- Recipe: emitter = flat cylinder (scale 6×6×1). Particle system A: 20,000 particles emitted in 6 frames (60-66), lifetime 12 ±100%, normal velocity 85 m/s (a central jet). System B: 10,000 in 14 frames (62-76), lifetime 20 ±100%, normal 55 m/s, randomize 2 (spray). Particles are the Mantaflow **flow source** (smoke, initial temperature 1, density 1, size 2) **with Initial Velocity on** (source 2.0): particles inject their velocity into the fluid. Without initial velocity the result is a cone; with it, a mushroom (`xs_dom.png` comparison).
- Domain: gas, resolution 256, adaptive time steps CFL 4, buoyancy density 1, heat 1, vorticity 0.2, noise upres 2, strength 1, scale 10.
- Shading: Principled Volume; density ×4; temperature → narrow colour ramp → ×8 → blackbody intensity (fire glow); smoke dark and absorbing.

**mh9tyFnzSUw** (Blender fire tutorial): sphere flow source with a noise texture on emission, domain resolution choices 32/64/128/246 by PC strength, same blackbody volume shading; result is a rising flame column, not an explosion.

**fExWG2UbPqo** (Blender Eevee real-time): uses a pre-rendered explosion **flipbook** (image sequence) on a camera-facing plane, mixed in the shader (alpha blend, emission), composited over footage.

**ySGnLmqvj8c** (Godot 4.4, 1 h): real-time explosion in Godot with GPUParticles3D billboards using pre-simulated 5×5 flipbook textures (3840²): a smoke/lighting texture, a **heat** texture (temperature per pixel) mapped to fire colours in the shader, normal maps for lighting the smoke; plus spark particles. The flipbooks come from an offline volume sim.

**Conclusion.** Every good reference starts from a volumetric fluid simulation driven by an **impulsive velocity source** (fast particles or a burst), and the fire look comes from **temperature rendered as emissive volume** (blackbody) with **absorbing soot** mixed into the creases. Particles alone (discrete spheres) are never the visible fire; they are drivers or sparks.

## 4. What was tried (in order) and why it was rejected

All images are in project files `stickframe/` (Library). Scripts in `stickframe/prototypes/` (not in the repo).

| Round | What | Result images | Dawid's verdict |
|---|---|---|---|
| #34 merged (PR #146, #149) | 2D grid fluid (stable fluids) with fuel/heat/soot, shaded into 4 flat colours, baked via `fx` events | `explosion_fluid_preview.png`, `refs/first_particle_explosion_rejected.png` | looks weak, "not natural fire" |
| A-E | A current fluid, B fluid+shading, C 3D billow cluster, D C+flash/sparks/embers, E mushroom | `explosion_compare*.png/.gif` | none look like LF2; fluid ones "look like a tree pouring"; E closest; A's fluid motion wanted |
| G/H/I (round 2) | CPU 3D grid fluid moving ~2000 lit sphere-impostor particles with a temperature emission shader, OmniLight at core, pixel pass | `explosion3d_*.png/.gif` | better; likes H ("bigger"); smoke punches through the fire; smoke vanishes too fast |
| P/Q/R/S (round 3) | shell cooling (rim becomes smoke first), smoke params, vorticity, body drags smoke | `explosion3d_r3_*` | fire covered by smoke too fast; body doesn't push all particles; needs small mushroom |
| U/V/T/W (round 4) | longer burn (2-4 s visible), mushroom cap, body pushes everything in silhouette | `explosion3d_r4_*` | pushing particles by the body looks fake; must be fluid + velocity |
| 2D Pavel port | GDScript port of PavelDoGreat WebGL-Fluid-Simulation (MIT) + heat/buoyancy/fire→soot/body velocity | `smoke_fluid2d.gif` | "plazma / rozgrzany metal", not fire; must be 3D |
| GPU 3D | Godot RenderingDevice compute fluid 64×96×64, particles advected by it, body velocity injected into grid | `explosion_gpu_fluid_r5.png` | works technically, smoke = dark lumpy blobs; "to nie jest wybuch, to jest dziwne coś" |

### Diagnosis (Claude's own, for the next person)
- **Particles drawn as discrete lit spheres** never read as fire: they read as balls, blobs or lumps. Real fire is a continuous emissive volume with soft, self-luminous interior and sharp-ish silhouette.
- **Too coarse grid** (15 cm cells on CPU, 64×96×64 on GPU) cannot produce the small cauliflower billows that make the photo read as fire. The billow scale in the photo is ~1/10 of the ball.
- **Smoke modelled as dark particles** turned into lumps and specks in front of the fire.
- **The colour ramp** was flat; the photo's brightness comes from optical depth (thick hot gas glows white-yellow, thin edges orange/red) and from a bright low core.
- No timing reference was used (videos unseen), so phases and durations were guessed.

### Current approach: GPU volume prototype (rounds r1-r3, 2026-12-20) - the best so far
Files: `stickframe/prototypes/vol/` (vol.gd, vol.glsl, volume.gdshader, spark.gdshader, project.godot); on Dawid's PC `F:\Stickframe\Effects\Fire\godot`.
Run: `godot --path <dir> --script vol.gd -- <tag> key=value ...` (Vulkan; ~30 s for 420 ticks at 192x320x192 on an RX 9070 XT; lavapipe works at low res). Output: `<out>/<tag>/<tick>.png`.
- Fluid: collocated stable fluids in RenderingDevice compute: particle splat (atomics) -> injection/combustion/buoyancy/turbulence -> vorticity confinement -> Jacobi pressure (open sides/top, closed ground) -> MacCormack advection of velocity, temperature, soot, fuel.
- Source: two particle bursts from a flat disc (xSyUkV5lm5U recipe), particles carry velocity into the grid (gives the mushroom). Emitter shape/direction are parameters: `em_shape=disc|sphere`, `em_tilt` (degrees from up), `em_x`, `em_y`, `em_side`, `p_kill_ground`.
- Combustion: fuel burns where T > ignite, adds heat (`burn_heat`) and soot (`soot_rate`). `burn`, `inj_fuel`, `cool` set the burn length (R3: burn=0.0025 inj_fuel=3 cool=0.996 -> ~6 s of fire).
- Render: ray-marched volume, emission from temperature through a fire ramp (`ramp=2` = redder ramp, `core` scales temperature for a whiter core), soot absorbs with a shadow march. Tonemap `tm` (Godot enum: 2 Filmic, 3 ACES, 4 AgX) and `sat`.
- Sparks: CPU ballistic embers (`sp_*`), drawn as additive streaks dimmed by the soot between spark and camera.
- K4 base parameters: `nx=192 ny=256 nz=192 h=0.05 p_size=3.2 iters=60 em_h=0.04 em_r=1.0 a_speed=12 a_life=24 b_speed=8.5 b_life=36 emis_temp=1 inj_soot=0.3 light=0.5 smoke=0.03 flight=0 amb=0.1 turb=0.05 ignite=0.2 cool=0.995 burn=0.004 burn_heat=3 inj_fuel=2 emis_pow=2.5 fire=16 soot_rate=4`.
- Dawid on r2: "zaczyna to jakoś wyglądać", the MOVEMENT is good (keep it). The reference film's colours are washed out; real fire is much redder, so don't match the film's colour. Not every explosion goes up: sideways, all around etc. must be possible.
- r3 (images `r3_colour_burn_variants.png`, `r3_sideways.png`, `r3_all_around.png`, `explosion_godot_r3.gif`): R1 red ramp ACES, R2 Filmic + sat 1.35, R3 longer burn, R4 whiter core; R5 sideways works; R6 all-around is still weak (falls down, too thin). Open: cap leaves the frame after ~5 s (taller domain), ground flame line, pixel pass, bake integration, character pushing fluid, exposing smoke parameters.
- Blender 1:1 reference of xSyUkV5lm5U (`F:\Stickframe\Effects\Fire\blender_ref\build.py`) failed twice: no fire glow (temperature attribute not picked up in Blender 5.3) and smoke filled the domain (`blender_ref2_failed.png`). Dropped in favour of Godot.

### In the plugin (merged 2026-12-20, stickframe PR #179, issue #174)
`addons/stickframe/core/fx/sf_explosion_sim.gd` + `sf_explosion_settings.gd` (v2) + `shaders/explosion_fluid.glsl`, `explosion_render.glsl`: the R4 prototype ported 1:1, rendered by a compute ray-march straight into flat bands (8 fire, 3 smoke). Flame presets (red-orange, yellow, white, blue, green, violet, custom). Bake: `fx` event with an `SFExplosionSettings` payload; character capsules push the gas; `SFBakeProfile.draft_effects` = preview grid. Preview tool `tools/fx/explosion_preview.gd`. Known: the preview grid (0.15 m) loses the fire after ~3 s (numerical diffusion); a small flame line at the ground remains; sparks are a separate module still to do.

## 5. Recommended technique (not yet built)

What production fire uses (Houdini/EmberGen/Blender Mantaflow, GPU Gems 3 ch. 30) and what Dawid's "combine techniques" points at:

1. **Sim:** 3D Eulerian fluid on the GPU (Godot `RenderingDevice` compute), fields: velocity, temperature, fuel, density (soot), optionally divergence/expansion from burning. Fine grid for the bake (≥ 128×192×128, MacCormack/BFECC advection to keep detail), coarse for the preview. Combustion model: fuel burns above ignition temp → heat + expansion + soot. Vorticity confinement for curls. Ground as a wall. Body = moving obstacle that writes its velocity into the grid over its 2D silhouette across the whole depth.
2. **Detail:** add wavelet/curl-noise turbulence upres at render time only (keeps sim cheap, gives the cauliflower billows).
3. **Render the volume, not spheres:** ray-march the 3D textures (density + temperature) in a Godot shader: emission from temperature via a blackbody ramp scaled by fuel/heat, absorption from soot, self-shadowing from a light, **scatter of the fire's light onto the smoke**. Particles only for sparks/embers/debris on top.
4. **Pixel pass:** supersample, area average, alpha cut, snap to a small fire+smoke palette (Stickframe look), drawn on twos.
5. **Timing from the references:** measure per video when the flash peaks, how long fire stays visible, when smoke wraps, when the cap forms.

Open-source starting points (licences checked): PavelDoGreat WebGL-Fluid-Simulation (MIT, 2D), Bixio999/3d-fluid-simulation (MIT, 3D smoke with temperature, obstacles, MacCormack, ray-march), GPU Gems 3 ch. 30 (NVIDIA, text + demo), software-twins godot-eulerian-flame (MIT, Godot 2D CPU).

## 6. Reference analysis template (fill per video before any iteration)

```
Video: <id>  Segment: <from-to>
0.0 s  flash: size, colour
...    growth speed, shape (ball / column / dome)
...    when the core peaks (brightest)
...    when the top starts rolling under (mushroom), cap width vs stem
...    when smoke first appears, where (edge / top / gaps)
...    when fire is half covered, fully covered
Colours seen (core → rim → smoke)
Billow scale vs total size
What Dawid likes here
```

## 7. Code map

In the repo (merged):
- `addons/stickframe/core/fx/sf_explosion_settings.gd`: `SFExplosionSettings` resource (grid, source, burning, motion, cooling, look).
- `addons/stickframe/core/fx/sf_explosion_sim.gd`: `SFExplosionSim`, 2D stable fluid, `render()` to flat colours, `shown_tick()` for twos.
- `addons/stickframe/editor/bake/sf_sprite_baker.gd`: `_start_explosions`, `_add_explosions`: an `fx` event whose effect is `SFExplosionSettings` starts the explosion at the event tick under `anchor_bone`, drawn behind the character, bake extends to `length_ticks`.
- `tools/fx/explosion_preview.gd`: preview sheet.
- `addons/stickframe/core/fx/sf_fire_sim.gd`: sword fire (different effect, accepted).

Prototypes (project files `stickframe/prototypes/`, not in repo):
- `boom3d.gd` + `puff.gdshader`: CPU 3D fluid + particles + Godot 3D render + pixel pass. `key=value` args override params.
- `boom_gpu.gd` + `fluid3d.glsl`: same with the fluid on GPU compute (modes: sources/buoyancy/body, curl, vorticity, divergence, Jacobi, gradient, advect, heat splat).
- `fluid2d.gd`: 2D Pavel port.
- `compare.gd`, `compose.py`, `r3.py`, `r4.py`, `r5.py`: comparison sheets/GIFs.

Running headless in a Linux container: Godot 4.8 from `github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip`, `apt-get install mesa-vulkan-drivers`, then `xvfb-run -a godot --path <stickframe> --rendering-driver vulkan --script <script>`. Tests: `GODOT=<bin> tests/run.sh`.

Pixel scale: `SFPixelLook.pixels_per_metre` ≈ 39.1 (112 px per 2.8645 m). Gameplay 60 ticks/s; the game runs 30/60/120 fps.

## 8. Working rules with Dawid
- Talk to him in Polish; everything in the repo in English.
- Ask every ambiguity before starting, with a suggested answer per question.
- Commits authored `dawidseipold <67937816+dawidseipold@users.noreply.github.com>`, no AI co-author lines.
- Show variants side by side next to the references, and say plainly what is still wrong.
- If a reference can't be opened, say so immediately, before iterating.
