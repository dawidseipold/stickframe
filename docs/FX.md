# Effects

> **Effects are made by ChatGPT from 2026-12-20.** Rules, process and one brief per effect: [fx/README.md](fx/README.md). This file describes what is in the plugin today.

Effects in Stickframe are **smart and simulated**. They react to what the body and the weapon actually do (speed, acceleration, hit force) instead of being pasted presets, and every automatic result can be overridden by hand.

## 1. Who owns an effect
Owning layer matters more than particle count (lesson from v45):

| Layer | Anchor and lifetime |
|---|---|
| Body smear | Trailing edges of the body parts that are moving now. Variable width and length, many short gaps. |
| Item trail | Samples of the same item's motion (weapon tip and edge). Smooth arc, pixel edge kept. |
| Fire / power | Source tied to the fighter or item. After emission: inertia, fading, own shape change. |
| Cut / scar / ground mark | Placed in the world (or on a moving surface) at contact. Does not follow the actor. |
| Released projectile FX | Born at the blade's position at release, then its own path. |
| Character impact | Hit reaction on the target; being hit must not trigger your own weapon's FX by itself. |
| Item / contact impact | Separate settings and anchor at the contact point. |
| Screen / camera | Flash, negative, shake, zoom, framing. Timing data stored separately from transparent graphics. |

## 2. Smears from motion (automatic)
- Every frame the evaluator knows each bone's and item point's **velocity and acceleration** (from the motion history up to now).
- A smear is generated when speed or acceleration passes a threshold. Its type follows the motion:

![Smears and impact frames](animation/img/smears.png)

| Type | When |
|---|---|
| Stretch (elongated inbetween) | Fast limb or body move, 1–2 frames. |
| Multiples | Very fast swings, e.g. 2–3 ghost copies of the weapon. |
| Arc / trail | Weapon swing: filled arc between the previous and current edge positions. |
| Jagged smear | The house look (see [STYLE.md](STYLE.md)): broken, saw-tooth edges, not a smooth gradient. |

- Controls (per character, per animation, per range): threshold, lifetime, curvature, thickness, pulse, gaps, how many pixels may cut into the silhouette and how many may be added outside it.
- Rejected looks: long even "hair" lines, repeating identical strokes, blurring the whole character.
- History resets on camera cuts, teleports and scrubbing jumps; a loop is continuous motion, not a jump.
- Manual: any smear frame can be edited, disabled or replaced with a hand-made pose on the exaggeration layer.

### How it is built (#32, Dawid 2026-12-19)
Body smears and weapon trails are **separate systems** with their own look; nothing is ported 1:1 from v44 ([DECISIONS.md](DECISIONS.md)). Code: `addons/stickframe/core/fx/`, runtime-safe.

- **Motion history** (`SFMotionHistory`): one sample per drawing (bone and held-item world transforms), so a hold is not motion. Resets on a jump back in time, a cut (`continuous = false`) or a teleport.
- **Body smear** (v44 `edge17`, rebuilt as a gather pass in `core/fx/shaders/sf_fx_composite.gdshader`; Dawid 2026-12-19: the v44 streaks worked, a light-pass stretch looked like lava): each body pixel on the trailing edge of the silhouette (the pixel behind it along the motion axis is empty) leaves a short streak of its own colour behind it, ending in the darkest shade, and may cut a dark notch into the body. The motion is the nearest joint's speed on the art grid since the previous drawing (world travel included, so a dash smears with a following camera); streak lengths follow wavy bands across the motion. Settings: `body_threshold`, `body_full_speed`, `body_tail`, `body_cut`, `body_wave`, per-joint `body_weights`. Rejected: v1 nearest-segment streaks in the composite, v3 vertex stretch in the light pass.
- **Weapon smear shape** (hard rules in [DECISIONS.md](DECISIONS.md), Dawid 2026-12-19): at the blade the smear covers the whole blade, hilt to tip, at the blade's height; point f of the blade (0 base, 1 tip) trails for f^(1/`trail_taper`) of the span, so the band runs from f = age^`trail_taper` to the tip and the tip's trail is the longest. The smear belongs to the drawing on screen: it spans `trail_span` drawings back (1 = previous pose to this one), shows for at most `trail_hold` ticks of a held drawing and vanishes with it (no drift, no fade). Measured relative to the character's anchor (hips): only the swing smears the weapon; a still weapon on a travelling character gets the body's streaks.
- **Weapon trail** (`SFWeaponTrail`): the ribbon swept by the item's first edge (`SFWeapon.edge_points`), between drawings along a Catmull-Rom path with a slerped turn (a swing on twos still leaves a round arc). Strength comes from the tip speed (art px per tick).
- **Trail styles** (`SFTrailStyle`): one shader per power, flat colours only, stepped clock. `wind` for plain steel (white, grey towards a brush-like broken old end). Poison, lightning and others come as more styles. Fire is not a ribbon style any more (see below).
- **Fire power** (`SFFireSettings`, `SFFireSim`, Dawid 2026-12-19): simulated flames per held weapon, one step per tick, seeded. Swing flames are laid along the in-between path, mostly from the tip (`tip_bias`), keep a little of the blade's speed (`inherit`), are drawn smeared along the swing (`streak_ticks`), rise (`buoyancy`), swirl (divergence-free field, `turbulence`) and cool (`cooling`; near the hilt `hilt_cooling` times faster, so the fire band follows the smear's shape). Idle licks at rest (`idle_rate`). The flames are splatted into a heat grid (2 cells per art pixel), softened, and the composite maps heat to the fire colours on twos (`step_ticks`). The heated blade: item pixels on the outline take `rim_colours`, the core stays the item colour. `SFFxView.get_heat()` is the value the game reads.
- **`SFFxView`** puts it together on top of an `SFPixelView`: trails behind, the character on top, the body smear from its pixels. `effects_on = false` shows the clean character for the check without effects.
- Settings: `SFSmearSettings` (speeds in art px per tick, lengths in px or ticks). Manual render: `tests/manual/render_smears.gd`; previews in project files `stickframe-preview/fx/`.
- Next: per-frame hand control (Dawid 2026-12-19): force a smear where the motion is too slow (blue twirling his staff), make it bigger or smaller, bend it, turn it off; after Lez's smear rig: a thin mesh on a bone chain that follows the weapon with growing influence and can be pulled into shape.

## 3. Impact frames
Design vocabulary and references (the new One Piece as the main reference): [animation/IMPACT_FRAMES.md](animation/IMPACT_FRAMES.md).

An impact is a **sequence** of several short frames that complement each other, as in anime, not one flash. Example sequence: white field with black silhouette and speed lines, black field with white silhouette, red field with the blast shape in white, inverted blast, then the first colour frame of the effect.

![Impact frame: cross lines](style/img/impact_cross_lines.png) ![Impact frame: radial](style/img/impact_radial.png)

**How it is built (#33, Dawid 2026-12-20).** The game decides that a hit happened and what it was; Stickframe turns that into impact frames and suggestions, and the game applies them:
- `SFImpactContext` (runtime): what the game knows about the hit: damage, combo length, strong attack or not, force (N), speed of the striking part (m/s), distance (m), or a forced strength / preset from an `impact` event, and a seed per hit.
- `SFImpactRules` (resource, every value tunable): strength = Σ weight × min(fact / full, 1) + strong-attack bonus, clamped to 0-1; bands (`SFImpactBand`) turn strength into a frame count, the blocks to pick from (a flash as opener), ticks per frame (2-3, on ones) and the suggested hitstop and shake; named presets are hand-built sequences.
- `SFImpactDirector.plan(context, rules)` → `SFImpactPlan`: frames (block, ticks, seed), hitstop and shake. Seeded: the same hit and seed give the same plan, another seed gives other frames.
- `SFImpactView` (Node2D in the game's art-pixel viewport): plays a plan, drawn live with flat polygons in `SFImpactPalette` (black, cream, the character's hot colour and a deep shade), the fighters as flat silhouettes (or outlines on the ink frame) from their current sprites, shapes from the contact point leaning in the hit's direction. Blocks: black, white, white_lines, black_spikes, palette, cone, disc, rings, lightning, split, ink, hatch, tint. The game calls `advance()` per tick it wants the sequence to move (during its hitstop or not) and applies the hitstop and shake itself.
- Impact frames are not baked into sprites: they cover the whole screen and depend on the hit. An `impact` event in a clip only carries strength and preset for the game. Preview sheet: `tools/impact/preview.gd`.

- **Automatic**: on a hit the impact strength comes from the hit force in **N** (from the physics contact, or an `impact` event's strength). Force bands map to presets (light: none or 1 frame; medium: 2–3 frames; heavy: full sequence + hitstop + shake). Bands are tunable.
- **Manual**: an `impact` event can force a preset or a hand-built sequence anywhere.
- Each frame holds for a short editable time (about 2 frames at 24 fps ≈ 5 ticks).
- Combined with hitstop (freeze before the sequence) and screen shake that decays after it.
- Smoke or fire must never cover the fighter during impact frames.

## 4. Simulated effects (fire, explosions, debris)

![Explosion development: 0.5 s, 1.5 s, 3 s, 5 s, 6.5 s, 8 s of the default explosion, real output of SFExplosionSim at the bake grid](animation/img/explosion_development.png)

**How it is built (#34, #174, Dawid 2026-12-20: "realistic fire, then bake it").** `SFExplosionSim` (`core/fx`) is a 3D fluid on the GPU (RenderingDevice compute, `shaders/explosion_fluid.glsl`): stable fluids on a collocated grid with MacCormack advection, a Jacobi pressure projection (open sides and top, closed ground), buoyancy, vorticity confinement and seeded turbulence, carrying heat, fuel and soot. Two bursts of fast particles leave the emitter (a flat disc or a sphere, tilted and offset as set) and write their velocity, heat and fuel into the gas: this gives the violent growth and the mushroom, as with Mantaflow's particle flow source with initial velocity. Fuel burns where it is hot, heats the gas and leaves soot, so the fire lasts about 6 s and the soot wraps it and stays as smoke. A character's side silhouette (capsules along its bones) pushes the gas with the body's speed over the whole depth. `render()` (`shaders/explosion_render.glsl`) casts one ray per art pixel along the view: hot gas glows through a fire ramp, soot absorbs and is lit by one light with a shadow march, and the result is shaded into 8 flat fire colours (by glow) and 3 smoke colours (by the light the smoke gets). The bake draws it on twos (`shown_tick`). All tunables, including every smoke control and the flame colour (natural presets or custom), are in `SFExplosionSettings`. It needs a GPU (Forward+ or Mobile); `is_supported()` tells. Preview: `tools/fx/explosion_preview.gd` (`draft` = the cheap grid).
- **Baked:** an `fx` event whose effect is an `SFExplosionSettings` starts the explosion at the event's tick, on the ground under its `anchor_bone` (between the feet without one), its `seed` (if not 0) varying it. `SFBakeProfile.draft_effects` uses the cheap preview grid; the character in the clip pushes the gas. The bake runs until the explosion's `length_ticks` are over (holding the clip's last drawing), draws it **behind** the character (who stays readable) and grows those frames to hold it, on both facings and on smooth frames.

**Sparks (#180).** `SFSparkSim` (`core/fx`, CPU, runtime-safe) throws seeded ballistic sparks from a point (count, burst ticks, direction, cone, speed, gravity, air drag, life, a bounce on the ground) and draws each as a one-pixel streak along its motion, cooling through 4 flat colours (presets: hot steel, blue, green, violet, or custom), with a flat four-pointed flash at the point for the first ticks. All tunables are in `SFSparkSettings`. Baked from an `fx` event whose effect is an `SFSparkSettings`, at its `anchor_point` (a weapon point such as `RightHand/tip`), else its `anchor_bone`, else the chest; in front of the character unless `in_front` is off; on ones by default. Its own module: not part of explosions (Dawid 2026-12-20). Preview: `tools/fx/spark_preview.gd` (variants side by side). **Direction and start (#200, Dawid 2026-12-20 with photo refs of sword clashes: "the direction isn't random", "it should come out of nothing").** Sparks fly where the striking edge moves: in a bake the aim is the motion of the event's anchor point over the ticks before the clash (`follow_motion`; the set angle when it barely moves). Two modes: impact (a wide fan, all on one side of the contact) and scrape (a narrow spray bunched along the slide). The burst starts from a small ragged glow (the old four-pointed star is an option, off by default); each streak starts as a dot at the point and stretches as it flies, with a mix of long streaks and short dots (`streak_spread`). Review GIF of random clashes: `tools/fx/spark_fight_gif.gd`. **Method (#202, from Dawid's reference: a Blender sparks-on-impact simulation, "we're close, those look a bit better").** A blade-on-blade clash throws a second, slower spray the opposite way (`second_spray`, `second_speed`; 0 = one spray). Striking a surface (`reflect`, its normal in `surface_degrees`) mirrors the motion on it and nothing flies into it. Sparks cool by age or by the distance flown, whichever is cooler (`cool_distance`), so the spray is white near the point and red at its edges.

**Ice (#208, redone with Dawid over 18 prototype rounds on 2026-12-20; the first take #182 was rejected).** `SFIceSim` (`core/fx`, CPU, runtime-safe, deterministic) builds real 3D ice and rasterises it at art resolution. Geometry is in `SFIceCrystal`: a crystal is a convex set of planes, a sharp faceted blade like anime ice (4 to 6 tapered sides, tip facets converging on an offset point, sometimes a chisel cut; icicles are pointed at both ends).
- **Attacks** (`attack`): *wave*, ever bigger clusters heading forward and spreading sideways, irregular in size, spacing, depth and timing, leaning forward (`lean_degrees`, 38° by default); *crown*, rings of huge blades round the caster, biggest nearest, leaning out; *wall*, one huge fan of blades; *rain*, a dense fast rain of icicles that stick in; *lance*, one big icicle charging high above the head, then flying far and shattering on impact; *barrage*, many small icicles fired one after another at great speed. The biggest crystals are two to three times the character (`world_scale` 0.6 fits the stickman to the size approved in the prototypes). `size`, `reach` and `density` scale any attack; `rhythm` is continuous ("tick tick tick") or stepped ("tick, pause").
- **Breaking** (`ending` shatter): real 3D fracture. Each crystal splits into Voronoi cells; a crack starts at the bottom of the main crystal and spreads ever faster (`r = r0·e^(t/τ)`, a small scratch first, then suddenly everywhere), opening hairline gaps that show white fracture faces; the base gives way and the pieces fall with gravity and tumble. A hard landing shatters a piece into tiny shards and powder; resting pieces fade soon. `push` side sends a shock front out from the caster that shoves the pieces forward. `ending` melt sinks the ice instead.
- **Lance charge:** the lance assembles from Voronoi pieces in two layers round a growing bright core, spinning ever faster (Dawid's pick, variant 8); frost gathers in front of the tip from all around, flows back along the lance in a slow spiral and leaves the back as a trail that narrows to a point (flow variant 4, "for now, to be improved later"); near the end it condenses into a cloak spinning with the lance. Then a boom blown backwards, a flight of 5 ticks, and an impact with a flash, a shockwave of powder and mist along the ground and chunks thrown forward (`impact_strength`). The game may add camera shake on that hit (Stickframe owns no camera shake in effects).
- **Cold surroundings** (toggles): frost patches, dark ground cracks round big clusters, rubble and chips, mist rolling along the ground and pouring off the ice (`mist` amount), drifting powder, glints. The ground clears soon after the break (`clear_ticks`).
- **Look:** every pixel gets one of six bands from a light fixed to the camera (diffuse, rim, a little height darkening and a bright foot at the ground), a seventh glint band where a face mirrors the light, white on fracture faces; particles are flat squares; mist is two flat tones with stepped thickness; a one-pixel outline in the darkest colour round the big pieces only (dust stays dust). No dither. Palettes: cyan (default), natural, glacier, dark teal, frost, cursed, or custom (seven colours).
- Baked from an `fx` event whose effect is an `SFIceSettings`, from the ground under its `anchor_bone` (between the feet without one), behind the character unless `in_front` is on, on twos. `length_ticks` comes from the plan (where and when everything appears and breaks), which is cheap. Preview: `tools/fx/ice_preview.gd` (frames of one attack).

**Water (#184, left to Claude: "basic variants first, feedback later").** `SFWaterSim` (`core/fx`, CPU, runtime-safe) throws seeded 3D drops with gravity, air drag and a splash on the ground (they bounce a little and slide). Shapes: a stream from the anchor point (a water whip), a geyser bursting up from the ground, a breaking wave rolling forward along the ground (higher drops run further, so the crest curls over), a splash in every direction, or an orb that swirls at the point and then bursts. `render()` joins the drops into one smooth body of water at art resolution (a metaball surface, smoothed), takes its normal from the slope, and shades it into flat colours: shade, body and light by the fixed light, a highlight where the surface mirrors it, white foam where the water is fast, and a one-pixel outline in the darkest colour. Colour presets: water, sea, clear, poison, or custom. All tunables are in `SFWaterSettings`. Baked from an `fx` event whose effect is an `SFWaterSettings`: a geyser or wave starts on the ground under its `anchor_bone`, the others at its `anchor_point` like sparks; behind the character unless `in_front` is on. Preview: `tools/fx/water_preview.gd`.

**Air and wind (#186, left to Claude: "basic variants first, feedback later").** `SFWindSim` (`core/fx`, CPU, runtime-safe) draws moving air as seeded streaks (speed lines), each on a closed-form 3D path, so any tick is drawn directly. Shapes: a gust (a crescent wind blade of streaks flying forward from the anchor point), a tornado (a funnel of streaks spinning and rising on the ground under the anchor, wider at the top, growing from the ground and drifting forward) or a ring (a shockwave of arcs spreading round the anchor point and easing out). Each streak is a line along its last ticks of motion in the near, middle or far colour (by depth for a tornado, so its front side reads brighter than its back). Dust puffs in two tones rise from the ground under the wind when it reaches the ground. Colour presets: wind, storm, nature, dark, or custom. All tunables are in `SFWindSettings`. Baked from an `fx` event whose effect is an `SFWindSettings`: a tornado starts on the ground under its `anchor_bone`, a gust or ring at its `anchor_point` like sparks; behind the character unless `in_front` is on. Preview: `tools/fx/wind_preview.gd`.

- Large effects (explosions, fire, lightning, shockwaves, debris) are **simulated**: particles / grid with fixed seed and fixed time step, then shaded into a few flat colour bands so they read as pixel art.
- Same seed → same result, so a bake is reproducible.
- Effects must move and evolve on every frame. A preset that just scales up reads as static (known weak point of v45).
- Explosion anatomy: a source, a violent growth, readable masses of fire, a wave, break-up into a few forms, slower smoke. Smoke may reach further than the bright part, and may briefly cover a fighter who is standing up at the end of a big explosion.
- Rejected: realistic random wildfire; a ball that vanishes instantly.
- Keep a readable outline of the fighter even on a bright background.
- Frame size for a bake is computed from the whole trajectory and particle travel, so nothing is clipped (lesson from the 2026-12 ult tests).
- Each character gets its own effect family on the same core (red: fire and explosions; others e.g. lightning). Red's palette: fire, not magma.

## 5. Shaders
- Effects render through the same pixel pipeline as characters ([RENDERING.md](RENDERING.md)): quantised palette, nearest-neighbour, optional pixel outline.
- Community shaders are allowed if their licence permits; record source and licence in `addons/stickframe/THIRD_PARTY.md`.

## 6. Baked vs live
- In sprite bakes, effects can be baked into the character frames or exported as a separate FX sprite layer (so the game can scale them with the camera and give them hitboxes). Default: separate layer; choice per effect.
- Live: the same simulation runs in game with the same seed when deterministic replay is needed.
