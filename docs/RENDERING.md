# Rendering and baking

Stickframe turns a 3D stickman into the fixed 2D pixel-art look described in [STYLE.md](STYLE.md). The same render pipeline serves three outputs: **baked sprites**, **pre-rendered cinematics** and **live rendering** in game.

## 1. Pipeline
```
3D scene (stickman + items + FX)
  -> light pass: light fixed to the character, written as a value (4x the art resolution)
  -> pixel pass: one art pixel per 4x4 block (majority coverage, mean light)
  -> palette quantisation: 8 steps of the character's ramp, nearest-neighbour
  -> pixel outline pass (optional per style)
  -> impact / film passes (negative, threshold, speed lines)
  -> output: PNG frames, sprite sheet, video, or screen
```

## 2. Shading
Implemented in `core/render/` (#23): `SFPixelView` renders one character, `SFPixelLook` holds the settings, `SFPalette` the colours. The defaults are the look Dawid approved for red on 2026-12-18 (it replaced the earlier "3 bands" plan):
- **Light fixed to the character**, not to the world or the camera: a key light from in front of him, from above and a little from his right (`fill 0.12 + 0.6 · smoothstep(-0.45, 0.95, n·key) + 0.28 · form`), plus a soft form light from the viewer's upper left. Turning him 180° shows the other side in shadow, which tells which way he faces.
- **8 colour steps** of the character's ramp after "less light" (`light^1.15 × 0.88`). 16 steps were rejected. No outlines, no third light tone on top.
- Each mesh gets a twin on a render layer only the pixel camera sees (layer 20 by default), so the editor's clay view and the pixel view show the same posed skeleton at once. Other cameras should leave that layer out.
- Held items (anything under `Grip` or named `Weapon`) are one flat item colour (red's sword: near black). Eyes are one flat colour.
- Face: no realistic eyes or nose. Direction of gaze reads from the **head shadow shape**; the face shows only the **eyes**, as flat shapes in one colour per character (white or another colour); **no mouth**; eyes are unlit, they keep their colour in shadow (see the Yellow close-up in [STYLE.md](STYLE.md)).
- Items use their own palette entries (red's sword: steel greys + heat glow).

## 3. Pixelation
- The light pass renders at 4× the art resolution; each art pixel is one 4×4 block: empty unless at least half is covered, an item or eye pixel wins when it covers more than half of the covered part, otherwise the mean light picks a ramp step. Edges come out as clean stair steps, never anti-aliased. Show the result upscaled with nearest filtering only.
- Pixel density: **39.1 art pixels per metre** at the character (`SFPixelLook.pixels_per_metre`, the v44/v45 cell: 112 pixels for 2.86 m). Red is about 56 pixels tall in his hunched idle.
- **Per camera** (#24): each camera has its own pixel scale. A close-up renders the face with finer pixels than a wide shot; within one shot the scale is constant. `SFCamera.pixels_per_metre` (0 = the look's 39.1) sets it, measured at `focus_distance` for perspective cameras; `SFPixelView.fit_to_camera` sizes the render from it (view height × scale, width from the viewport's aspect, capped by `max_fit_height`). The bake's camera takes `SFBakeProfile.pixels_per_metre`.
- **Outline** (#24): optional one-pixel outline around the silhouette (`SFPixelLook.outline_enabled`, colour or the darkest ramp colour). Off in the approved look.
- **Same pixel density for all characters** in game (from the game's design notes). Stages are pixelated too, at a higher resolution for readability.
- Pixel snapping: camera and character root snap to the pixel grid in orthographic views to avoid shimmering.

## 4. Palettes
- `SFPalette`: a five-colour ramp at stops 0, 0.35, 0.62, 0.85, 1 made from the character's colour (0.27, 0.58, 0.86 and 1.0 of it, then 30 % towards white), plus the item and eye colours. The mirror-match palette (negative colours, game rule) is `negative()`: every colour inverted.
- Quantisation maps every pixel to the nearest palette entry; FX can have their own extended palette (fire ramp).

## 5. Sprite baking
Implemented in `editor/bake/` (#25): `SFSpriteBaker` bakes a clip, `SFBakeProfile` (`core/data/`, kept on the character as `SFCharacter.bake`) holds the settings. Start it with the **Bake** button of the Pose workspace or headless with `tools/bake/bake.gd` (needs a renderer: a GPU, or lavapipe under xvfb).
- **Bake profile** per character: camera turn and tilt (the game's slight angle is set here, Dawid 2026-12-19; default straight from the side, horizon level), the pixel look and palette (default: the approved look, no outline), mirror-match negative, the canvas rendered around the character, effects on/off with smear and fire settings, sheet margin and width, both facings, output folder (default `res://baked/<character>/<clip>.png` and `.tres`).
- **What is drawn:** everything seen on screen goes into the drawing (body, weapon, smears, fire; Dawid 2026-12-19), exactly as the editor's pixel look shows it. No hitboxes or hurtboxes: the game owns them.
- **How it is played:** tick by tick (60/s) on the character, with the workspace's evaluation (held drawings, flights, foot steps, grips, weapon lengths), the physics layer with its springs, balance, weapon follow-through and assists, #173, and the exaggeration layer's 2D cheats, #164). The physics layer runs once over the clip through the same builder as the workspace (`SFPhysicsRunner`); a held drawing holds the physics of its drawn frame and smooth frames take it at their fractional frame. A ragdoll is baked only once it is baked to keys (#22). A cheat is part of the drawing: a held drawing keeps the stretch of its drawn frame (the workspace's stepped playback shows it the same way), smooth frames take it at their fractional frame, and it never moves the origin, root motion or events; weapon points follow the stretched arm. Ticks whose picture, pivot and weapon points don't change join one frame with a longer duration, so a hold is one frame; a smear that leaves a held drawing after a few ticks splits it into two frames. A picture used twice is stored once. Each facing is rendered on its own and frames start where either facing changes, so both share ticks and events.
- **Origin and root motion:** the fighter's origin is the point on the ground between the feet of the drawing on screen. When it moves less than one art pixel the whole clip, the camera stays put and `root_motion` is empty; otherwise the camera follows it, every frame's pivot is that point, and `root_motion` holds its forward travel per tick (metres, +X forward, stepped with the drawings; up and down stay in the drawing). On a loop, the loop's first tick carries the way back from the last drawing plus the cycle's travel.
- **Sheet:** each drawing is cropped to its pixels (plus a margin) and packed in rows, tallest first. Pivots and weapon points are in pixels of the frame (`<Hand>/tip`, `/grip`, `/grip_2`, `/sweet_spot`).
- **Directions** (Dawid, 2026-12-15): facing left is the **same animation** with the 3D model turned 180° and rendered from the other side, never a mirrored sprite. The dominant hand stays anatomical: red's sword stays in the right hand and ends up behind his head and body. Both sides are baked; the left bake is checked for draw order (weapon passing the head or a limb).
- **Frame selection**: the bake follows the animation's timing ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md)): one sprite per unique drawing; holds are durations, not duplicated images. Output also includes the per-frame duration list in ticks.
- **Anchors**: per frame the root/feet pivot is stored so the game places the sprite on the ground; item points (weapon tip) are stored per frame as data; hitboxes stay in the game.
- Output: sprite sheet PNG + `SFGameAnimation` resource ([DATA_FORMATS.md](DATA_FORMATS.md)) with frames, durations, anchors and events.
- **Smooth inbetween frames** (#138, Dawid 2026-12-20): with `SFBakeProfile.smooth_steps_per_tick` (0 = off, 2 = 120/s) the bake also renders the motion without held drawings that many times per tick, both facings, into `<clip>_smooth.png` (`SFGameAnimation.smooth`, `SFSmoothFrames`). The stepped frames stay the default and keep the anime timing; the player picks smooth motion in the game's settings (`SFSpritePlayer.smooth`, fed the render's interpolation fraction with `set_fraction`). Each smooth frame keeps the stepped origin of its tick, so root motion, ticks and events are shared and the first smooth frame equals the first drawing. Smears stay: `SFFxView.steps_per_tick` measures speeds and holds in steps, so a smear shows on the same fast motion, and a weapon smear reaches back as far in time as on the stepped drawing of that tick. Fire still simulates once per tick. No frames are drawn live.
- Deterministic: same inputs → byte-identical PNGs and `.tres` (fixed seeds, fixed render size, no time-based noise, fixed resource ids in the file). Checked by `tests/test_bake.gd` under a renderer.

## 6. Live rendering
> **Postponed** (Dawid 2026-12-20, #26): baked sprites with optional smooth inbetweens cover the moves, and hit reactions are their own baked animations. Live rendering comes back only for a real ragdoll (knockback flights that can't be baked), when the game is ported onto Stickframe.
- In game, a fighter can be the live 3D stickman rendered through the same shader stack into its own viewport (`SFLiveFighter`), shown as a sprite in the 2.5D world. Used for ragdoll, procedural hit reactions and any moment that a baked sheet cannot cover.
- Switching between baked sprites and live rendering must not pop: same camera angle, same palette, same pixel scale, same pivot.
- Performance target: two live fighters + FX at 60 fps on a mid-range Windows PC (game target). Viewport size per fighter is small, so cost is low.

## 7. References
- BUKKBEEK Godot Pixel Renderer (3D to pixel art with quantisation, outlines, dithering, PNG sequence export): https://github.com/bukkbeek/GodotPixelRenderer
- GDQuest pixel art setup in Godot 4: https://www.gdquest.com/library/pixel_art_setup_godot4/
- 3D pixel-art outline post-process shader: https://godotshaders.com/shader/3d-pixel-art-outline-highlight-post-processing-shader/
Check licences before copying code; record anything used in `addons/stickframe/THIRD_PARTY.md`.
