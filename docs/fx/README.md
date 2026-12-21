# Effects made by ChatGPT: rules, process and briefs

Owner: Dawid. Written 2026-12-20.

**Decision (Dawid 2026-12-20 23:53):** from now on every visual effect (lightning, fire, ice, water, wind, plasma, auras, weapon coatings...) is made by **ChatGPT**. Claude no longer designs effect looks. Claude writes every requirement into the GitHub issues and these docs, and gives Dawid a short prompt for each issue. The trigger: ChatGPT's first lightning attempt (`Fulgur_Soft`) was closer to the main reference than Claude's eight rounds ([lightning.md](lightning.md)).

This folder is the single source of truth for effect work. Each effect has its own brief. Everything Dawid said about an effect is in its brief, with his words where they matter. If Dawid says something new, add it to the brief in the same PR as the work.

| Brief | Status (2026-12-20) | Issue |
|---|---|---|
| [lightning.md](lightning.md) | Strike ported from `Fulgur_Soft` into `SFLightningSim` (#213), Dawid OK; orb and auras to do | #214 strike, #215 orb, #213 pipeline |
| [fire.md](fire.md) | Explosion merged (#179), Dawid happy; needs more emitted light | #217 light |
| [sparks.md](sparks.md) | Merged (#181, #201, #203), Dawid OK | #217 light |
| [ice.md](ice.md) | Merged (#209), accepted for now; needs light, reflections, inner depth; lance tail to improve | #218 material and light, #219 lance tail |
| [water.md](water.md) | First take (#185) rejected; redo from scratch | #220 |
| [wind.md](wind.md) | First take (#187) rejected; redo from scratch | #221 |
| [plasma.md](plasma.md) | Not started | #222 |
| [auras_and_coatings.md](auras_and_coatings.md) | Not started (weapon coating, body aura) | #216 |

## 1. The process (hard rule)

Dawid was upset every time this order was skipped. Follow it for every effect.

1. **Read the references first.** Dawid gives them as files (YouTube and fab.com links are in each brief; he downloads the videos into a local folder such as `F:\Videos\Fire`). Write down what you see, phase by phase, before making anything. Say plainly when you can't open a reference.
2. **Build the effect in real 3D in Blender** (real geometry, curves, particles, volumes, simulations). No 2D textures except shading. "Wszystko ma być w 3D, wszystko ma być na partiklach, wszystko ma dostawać dopiero shader, dopiero wtedy bejkujemy."
3. **Show a beautiful unbaked render first**: full quality, real light and glow, next to the reference. Get Dawid's OK on the look. Never show a pixelated or flat-band version before the look is approved.
4. **Only then bake** it into Stickframe's pixel look ([STYLE.md](../STYLE.md)): flat palette bands, nearest-neighbour, optional pixel outline, no dithering.
5. **Comparisons, always.** Dawid wants side by side: reference vs new vs variants, synced in time, as a GIF or MP4 plus a still sheet. Never a single picture.
6. Give him **several variants** when unsure (he often asks for 4, 6 or 8) and let him pick by number.

## 2. Rules for every effect

- **Light.** Dawid's big point (2026-12-20): "brakuje glowu… nie ma tego światła… gra świateł u nas jest słaba". Every effect that glows (lightning, fire, plasma, magic) must **emit real light that lights the floor, the character and the smoke around it**: strong contrast, the light concentrated near the source, a dark neutral floor elsewhere (not the whole floor tinted). Bloom must be visible. Ice needs reflections, highlights and inner depth (it must not look hollow or watery inside).
- **Soft, not hard.** "Twoje rzeczy są zbyt hard, a jego są soft." Bolts, flames and glows blend into the scene: thin white core, wide coloured glow, never a solid white blob, never a "painted" hard edge.
- **No fake flat light planes.** Flat rings or light quads laid on the stage looked "tandetne" (cheap). Use real lights.
- **Environment reacts.** Particles, debris, dust, scorch marks, frost, cracks. Stickframe makes it possible; the game does the in-game part.
- **Total freedom for the developer.** Colour presets (natural ones first) plus fully custom colours, for every effect. Shape, size, direction, timing, counts, toggles for every extra (sparks, smoke, debris...). Nothing hard-coded.
- **Many attack types per element**, built step by step (Dawid adds more over time).
- **Size.** Big attacks are bigger than the character (about 1.7 m tall in Stickframe) or they don't read.
- **Readability.** Keep a readable outline of the fighter even on a bright background; smoke or fire never covers the fighter during impact frames.
- **Deterministic.** Same seed gives the same result; fixed time step (the game runs gameplay at 60 ticks/s; animation drawn on twos at 24 fps is common).
- **Style reference** for the final pixel look: Little Fighter 2 sprites (reference only, no copied pixels).
- Stickframe owns visuals only. Damage, hitboxes and status effects belong to the game.

## 3. How a finished effect gets into Stickframe

**Decided (Dawid 2026-12-21 00:26): option B, port to Godot.** The look may be made in Blender, but the effect ships as a GDScript effect with live settings (direction, colour...) in `core/fx`. Example: lightning ([lightning.md](lightning.md)).

- **A. Blender renders, Stickframe imports (replaced, see [pipeline.md](pipeline.md)).** The `.blend` plus a Python render script with parameters (attack, colour preset or custom colour, seed, size, toggles) renders image sequences with alpha (and an optional light pass). Stickframe gets one import path: an effect resource that points to a rendered sequence, is started by an `fx` event like today's effects, and is quantised into flat bands at bake. Spec: [pipeline.md](pipeline.md).
- **B. Port to Godot (chosen).** Each effect is rewritten as a GDScript simulation in `addons/stickframe/core/fx/` like the existing ones (`SFIceSim`, `SFSparkSim`...). Contract below.

Either way: Blender sources live in the repo under `fx_sources/<effect>/` (the `.blend`, the render script and a README with how to render), so anyone can re-render.

### Contract of an in-plugin effect (option B, and what the existing effects do)
- A settings resource `SF<Name>Settings` (`core/fx/`, every tunable exported, colour presets plus custom colours, `rng_seed`, `in_front`, `length_ticks`).
- A simulation `SF<Name>Sim` with `_init(settings, ...)`, `reset()`, `run_to(tick)`, `step()`, `is_alive()`, `render(image_size, pixel_size, origin, facing, view) -> Image`, static `shown_tick(t, settings)` and `get_bounds(settings, pixel)`, `set_body(capsules)` and `free_gpu()` (both may do nothing).
- The baker (`editor/bake/sf_sprite_baker.gd`, `_effect_events`, `_start_explosions`, `_effect_shown`, `_effect_bounds`) starts one sim per `fx` event whose `effect` payload is the settings, at the event's tick, at its `anchor_bone` / `anchor_point`.
- A preview script in `tools/fx/<name>_preview.gd` that writes a variant sheet or GIF, a test suite in `tests/`, and a section in [../FX.md](../FX.md).
- Godot 4.8, GDScript with static typing, no magic numbers, runtime code must not need editor code. Tests: `tests/run.sh`.

## 4. Repo rules for ChatGPT (same as for every contributor)

- Read [../../README.md](../../README.md), [../DECISIONS.md](../DECISIONS.md), [../STYLE.md](../STYLE.md), [../FX.md](../FX.md) and this folder first.
- Code, comments, commits, issues and docs in English. Talk to Dawid in Polish.
- Work on a GitHub issue; assign `dawidseipold`, add `status:in-progress`. Branch `feature/<issue>-<name>` off `main`. Merge through a pull request after `tests/run.sh` passes and Dawid agrees.
- Commits and PRs carry Dawid as author (`dawidseipold <67937816+dawidseipold@users.noreply.github.com>`), no AI attribution lines.
- Don't touch posing, timeline, editor panels or physics without asking Dawid.

## 5. Prompt template (for Dawid to paste into ChatGPT)

> Repo github.com/dawidseipold/stickframe. Do issue #N. Read docs/fx/README.md and docs/fx/&lt;effect&gt;.md first, follow the process in section 1 (Blender render first, my OK, then bake). Show me a side-by-side with the reference before anything else.

Each effect issue ends with its own ready prompt.
