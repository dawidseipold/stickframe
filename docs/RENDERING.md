# Rendering and baking

Stickframe turns a 3D stickman into the fixed 2D pixel-art look described in [STYLE.md](STYLE.md). The same render pipeline serves three outputs: **baked sprites**, **pre-rendered cinematics** and **live rendering** in game.

## 1. Pipeline
```
3D scene (stickman + items + FX)
  -> flat shading: 3 tone bands (light / base / shadow), no gradients
  -> low-resolution render target (per camera, nearest-neighbour)
  -> palette quantisation to the character's palette
  -> pixel outline pass (optional per style)
  -> impact / film passes (negative, threshold, speed lines)
  -> output: PNG frames, sprite sheet, video, or screen
```

## 2. Shading
- Toon shader with exactly **3 bands** per material (house style). Band thresholds and light direction are per-scene settings, so a sheet stays consistent.
- Face: no realistic eyes or nose. Direction of gaze reads from the **head shadow shape**; the face shows only the **eyes**, as flat shapes in one colour per character (white or another colour); **no mouth**; eyes are unlit, they keep their colour in shadow (see the Yellow close-up in [STYLE.md](STYLE.md)).
- Items use their own palette entries (red's sword: steel greys + heat glow).

## 3. Pixelation
- Rendering happens into a small viewport (e.g. a character cell of 128×64 in game, the ratio used by the reference sheets), then upscaled with nearest filtering. Never filtered or anti-aliased.
- **Per camera**: each camera has its own pixel scale. A close-up renders the face with finer pixels than a wide shot; within one shot the scale is constant.
- **Same pixel density for all characters** in game (from the game's design notes). Stages are pixelated too, at a higher resolution for readability.
- Pixel snapping: camera and character root snap to the pixel grid in orthographic views to avoid shimmering.

## 4. Palettes
- Each character has a palette resource (3 body tones + item tones + FX tones). The mirror-match palette (negative colours, game rule) is a generated palette.
- Quantisation maps every pixel to the nearest palette entry; FX can have their own extended palette (fire ramp).

## 5. Sprite baking
- **Bake profile** per character: cell size, pixel scale, camera (angle, projection), palette, outline, which layers (body, item, FX) go to which sheet.
- **Directions** (Dawid, 2026-12-15): left and right are **separate animations**, never a mirrored sprite. Facing left is the 3D model turned around, so the dominant hand stays anatomical: red's sword stays in the right hand and ends up behind his head and body. Each side is baked and checked on its own; the animator can adjust the left-facing keys where the weapon or the silhouette needs it. Mirror tools in the editor are only a starting point for the other side.
- **Frame selection**: the bake follows the animation's timing ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md)): one sprite per unique drawing; holds are durations, not duplicated images. Output also includes the per-frame duration list in ticks.
- **Anchors**: per frame the root/feet pivot is stored so the game places the sprite on the ground; item points (weapon tip) and hitboxes are stored per frame as data.
- Output: sprite sheet PNG + `SFGameAnimation` resource ([DATA_FORMATS.md](DATA_FORMATS.md)) with frames, durations, anchors and events.
- Deterministic: same inputs → byte-identical PNGs (fixed seeds, fixed render size, no time-based noise).

## 6. Live rendering
- In game, a fighter can be the live 3D stickman rendered through the same shader stack into its own viewport (`SFLiveFighter`), shown as a sprite in the 2.5D world. Used for ragdoll, procedural hit reactions and any moment that a baked sheet cannot cover.
- Switching between baked sprites and live rendering must not pop: same camera angle, same palette, same pixel scale, same pivot.
- Performance target: two live fighters + FX at 60 fps on a mid-range Windows PC (game target). Viewport size per fighter is small, so cost is low.

## 7. References
- BUKKBEEK Godot Pixel Renderer (3D to pixel art with quantisation, outlines, dithering, PNG sequence export): https://github.com/bukkbeek/GodotPixelRenderer
- GDQuest pixel art setup in Godot 4: https://www.gdquest.com/library/pixel_art_setup_godot4/
- 3D pixel-art outline post-process shader: https://godotshaders.com/shader/3d-pixel-art-outline-highlight-post-processing-shader/
Check licences before copying code; record anything used in `addons/stickframe/THIRD_PARTY.md`.
