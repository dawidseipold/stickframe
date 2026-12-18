# Camera director

The **Direct** mode of the editor ([EDITOR_UI.md](EDITOR_UI.md)) works like standing on a film set inside the 3D world: you fly a free camera around the fighters, drop cameras where you want them, and cut between them on a timeline. It is used for **ults and for skills** that want a camera, and for choosing the angle a sprite bake is rendered from.

> Rule from the owner: camera shots are a creative decision. AI or code never adds shots, cuts or zooms on its own; it proposes them and waits ([CLAUDE.md](../CLAUDE.md)).

## 1. Free view
- Fly camera (WASD + mouse, speed on wheel, Shift fast), orbit around a selected fighter, focus on selection (F), snap to front / side / top.
- Free view is the work camera; it never renders into a bake unless "render from view" is pressed.
- Implemented in the Pose workspace's 3D view (#11, `SFFreeView`): middle drag orbits, Shift + middle drag pans, wheel zooms; hold the right button to look around and fly with W A S D (Q down, E up, Shift fast, wheel changes the fly speed); F frames the selected joint or the whole figure; numpad 1 / 3 / 7 snap to front / side / top (Ctrl = the opposite side), numpad 5 back to 3D. Ground grid every 0.5 m with the facing (+X, red) and right-side (+Z, blue) axes.
- "Pilot" a placed camera: look through it and move it with the same controls; changes are keyed if auto-key is on.

## 2. Cameras as objects
Each placed camera is an `SFCamera` node in the scene with:

| Property | Notes |
|---|---|
| transform | Position / rotation, keyable. |
| projection | Perspective (FOV, keyable) or orthographic (size). |
| fisheye | Strength 0–1 (barrel distortion as a post pass), keyable. Used for the "far fisheye, fighters 20–40 m apart" type of shot. |
| follow | Target (fighter, bone, item point), offset, damping, axis locks. |
| look-at | Target, damping, up-vector, roll. |
| dolly / rail | Optional path curve the camera rides (0–1 parameter keyed). |
| shake | Procedural shake: amplitude, frequency, decay; triggered by `camera` events or impacts. |
| pixelation | Per-camera pixel scale and target resolution (close-up = finer pixels, wide = coarser). See [RENDERING.md](RENDERING.md). |
| film / filters | Stack of post passes (§4). |
| shutter | Open/close transition (§5). |
| letterbox | Bars amount (v45 `cinema40.bar`). |

## 3. Shot timeline
- A **camera track** shows shots as blocks: each block = one camera from tick A to tick B. A cut is the edge between blocks.
- Transitions: cut (default), blend (ticks + curve), whip (fast blur pan), smash to impact frame.
- Speed ramps: a **time track** can slow or speed the scene clock for a shot (slow-mo on the hit, stop on the smirk) independently of the animation keys.
- Shots can also be fired from gameplay: a skill's animation can contain a `camera` event that switches the in-game camera for a few ticks (zoom punch, shake) and hands control back.

## 4. Film and filters
A per-camera stack of post-process passes, each with keyable strength:
- pixelation and palette quantisation (always last-but-one in the stack, so the image stays in the house style),
- film grain, chromatic aberration (small), vignette, colour grade (LUT),
- negative / threshold (for impact frames, [FX.md](FX.md)),
- speed lines overlay, radial blur,
- outline (pixel outline pass).
The house style ([STYLE.md](STYLE.md)) limits what is allowed in a final bake: no soft blur on characters, flat colour bands only. Filters that break the style can be previewed but are flagged.

## 5. Shutter
A camera-shutter close / open: iris or blade shape, number of blades, duration, easing, colour. Used as an ending (the owner's ult idea: "he stands, looks, and the shutter closes").

## 6. Framing helpers
- Rule-of-thirds and safe-area overlays; the game's screen size and HUD safe zones as a preset.
- Stage distance readout (metres between fighters) so a "20–40 m" wide shot is exact.
- Silhouette check: a toggle that renders the fighters flat black to judge readability of the shot.

## 7. Output
- Pre-rendered: the camera track renders to an image sequence / video for ults ([ULTS.md](ULTS.md)).
- Live: the camera track is exported as a resource the game can play with its own camera (skills with camera moves).
- Sprite bake: one or more fixed cameras per character define the sprite angle ([RENDERING.md](RENDERING.md)).
