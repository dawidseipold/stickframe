# Effects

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
- **Weapon smear shape** (Dawid 2026-12-19): a crescent along the tip's path, not a fan over the whole blade. The tip moves fastest and carries the mass, so the band is widest there and reaches only part of the way to the hilt (`trail_inner`), narrowing towards its old end (`trail_taper`) and where the swing is slow. It is measured relative to the character's anchor (hips): only the swing smears the weapon; when the whole character travels with a still weapon, the weapon gets the body's streaks instead.
- **Weapon trail** (`SFWeaponTrail`): a ribbon swept by the item's first edge (`SFWeapon.edge_points`), between drawings along a Catmull-Rom path with a slerped turn, so a swing on twos still leaves a round arc. Strength comes from the tip speed (art px per tick), each piece lives `trail_life` ticks.
- **Trail styles** (`SFTrailStyle`): one shader per power, flat colours only, stepped clock. Built in: `wind` (a broad painted arc, bright behind the blade, grey towards a toothed old end with dry-brush gaps, darker rim on the tip side), `fire` (hot core, tongues that taper, tear and rise). v1 hair-thin streaks were rejected as flat sprites. Poison, lightning and others come as more styles.
- **`SFFxView`** puts it together on top of an `SFPixelView`: trails behind, the character on top, the body smear from its pixels. `effects_on = false` shows the clean character for the check without effects.
- Settings: `SFSmearSettings` (speeds in art px per tick, lengths in px or ticks). Manual render: `tests/manual/render_smears.gd`; previews in project files `stickframe-preview/fx/`.
- Next: per-frame hand control (Dawid 2026-12-19): force a smear where the motion is too slow (blue twirling his staff), make it bigger or smaller, bend it, turn it off; after Lez's smear rig: a thin mesh on a bone chain that follows the weapon with growing influence and can be pulled into shape.

## 3. Impact frames
Design vocabulary and references (the new One Piece as the main reference): [animation/IMPACT_FRAMES.md](animation/IMPACT_FRAMES.md).

An impact is a **sequence** of several short frames that complement each other, as in anime, not one flash. Example sequence: white field with black silhouette and speed lines, black field with white silhouette, red field with the blast shape in white, inverted blast, then the first colour frame of the effect.

![Impact frame: cross lines](style/img/impact_cross_lines.png) ![Impact frame: radial](style/img/impact_radial.png)

- **Automatic**: on a hit the impact strength comes from the hit force in **N** (from the `hitbox` event or the physics contact). Force bands map to presets (light: none or 1 frame; medium: 2–3 frames; heavy: full sequence + hitstop + shake). Bands are tunable.
- **Manual**: an `impact` event can force a preset or a hand-built sequence anywhere.
- Each frame holds for a short editable time (about 2 frames at 24 fps ≈ 5 ticks).
- Combined with hitstop (freeze before the sequence) and screen shake that decays after it.
- Smoke or fire must never cover the fighter during impact frames.

## 4. Simulated effects (fire, explosions, debris)

![Explosion development](animation/img/explosion_development.png)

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
