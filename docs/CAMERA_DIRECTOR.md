# Camera director

The **Direct** mode of the editor ([EDITOR_UI.md](EDITOR_UI.md)) works like standing on a film set inside the 3D world: you fly a free camera around the fighters, drop cameras where you want them, and cut between them on a timeline. It is used for **ults and for skills** that want a camera, and for choosing the angle a sprite bake is rendered from.

> Rule from the owner: camera shots are a creative decision. AI or code never adds shots, cuts or zooms on its own; it proposes them and waits ([CLAUDE.md](../CLAUDE.md)).

## 1. Free view
- Fly camera (WASD + mouse, speed on wheel, Shift fast), orbit around a selected fighter, focus on selection (F), snap to front / side / top.
- Free view is the work camera; it never renders into a bake unless "render from view" is pressed.
- Implemented in the Pose workspace's 3D view (#11, `SFFreeView`): middle drag orbits, Shift + middle drag pans, wheel zooms; hold the right button to look around and fly with W A S D (Q down, E up, Shift fast, wheel changes the fly speed); F frames the selected joint or the whole figure; numpad 1 / 3 / 7 snap to front / side / top (Ctrl = the opposite side), numpad 5 back to 3D. Ground grid every 0.5 m with the facing (+X, red) and right-side (+Z, blue) axes.
- "Pilot" a placed camera: look through it and move it with the same controls; changes are keyed if auto-key is on (built in #35, Direct workspace).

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

**Built (#35).** Data: `SFCameraData` in `SFScene.scene_cameras` (keys `SFCameraKey` on game ticks: transform, FOV, ortho size, fisheye, letterbox, rail place, ease smooth / linear / hold), `follow` and `look_at` (`SFCameraTarget`: actor, part feet / hips / chest / head / weapon, offset, lag in seconds, follow axis locks), `rail` (`Curve3D`), `shakes` (`SFCameraShake`: tick, move, turn, speed, fade, seed), pixel scale and focus distance (#24). `SFCameraSolver` (runtime) turns a camera into one `SFCameraState` per tick: keys (Catmull-Rom path, slerped turn), rail, follow (key = offset from the target; lag simulated tick by tick from tick 0, so it is deterministic), look-at (keeps the keyed roll), shakes (seeded sines, halving `fade` times a second). `SFCamera.apply_state()` shows a state; the fisheye is a canvas pass (`sf_fisheye.gdshader`), the letterbox is drawn over the image. Shakes from `camera` events and impacts: #36.

**Direct workspace (#35).** Third switch in the top bar (Pose · Weapon · Direct). Scene panel: actor cards (character, clip, place along the stage line, facing) and the camera list (select, look through 👁, pilot). Stage: free view with the Pose workspace's controls, or the view through a camera with its fisheye, letterbox and (Tab) the pixel look at the camera's own pixel scale. Pilot = look through and move the camera with the free-view controls (wheel = lens); **Key (K)** writes what it shows into a key on the playhead, **Auto key** keys every move, scrubbing drops a move that wasn't keyed. With Follow on, the key keeps the offset from the target. Inspector: the camera's card (Lens · Follow · Look at · Rail · Shake · Pixels folded). Lens sliders key their value on the playhead. The stage shows the distance between the first two actors (metres, feet to feet) and optional rule-of-thirds lines; click a camera on the stage to select it. Timeline: ruler in seconds and ticks, one lane per camera with its keys (drag to move) and shakes. Ctrl+Z / Ctrl+Shift+Z undo camera edits, Ctrl+S saves the scene (`res://stickframe/scenes/`). No camera, key or shot is ever added on its own.

## 3. Shot timeline
- A **camera track** shows shots as blocks: each block = one camera from tick A to tick B. A cut is the edge between blocks.
- Transitions: cut (default), blend (ticks + curve), whip (fast blur pan), smash to impact frame.
- Speed ramps: a **time track** can slow or speed the scene clock for a shot (slow-mo on the hit, stop on the smirk) independently of the animation keys.
- **Built (#36).** `SFScene.shots` (`SFShot`: start tick, camera id, transition cut / blend / whip / smash, transition length in ticks; scene v3) and `SFScene.time_spans` (`SFTimeSpan`: a speed span from tick to end tick at a speed with eased ends, or a hold that stops one tick for a number of shown ticks). Shots live in scene ticks, so they stay with the action when the time track slows it. `SFShotSolver` (runtime): the shot on at a scene time, the picture after its transition (blend = smoothstep of place, turn and lens; whip = quintic ease with a sideways smear; smash = hard cut opening on a flash), and the shown times (scene time of every shown tick, holds repeated, slow parts showing between ticks). In the Direct workspace: **Cut (C)** makes a shot of the selected camera from the playhead (on a shot's start it changes that shot's camera), **Slow-mo** and **Hold** add time spans; the timeline has a Shots lane (blocks in the camera's colour, drag a start to move the cut) and a Time lane; the selected shot and span have cards (camera chips, transition icons, length; speed presets, length, ease; hold length). **Program (P)** shows the edited picture on the stage; Play in Program runs the time track. The smear and flash are drawn by the lens post pass (`sf_fisheye.gdshader`).
- Shots can also be fired from gameplay: a skill's animation can contain a `camera` event that switches the in-game camera for a few ticks (zoom punch, shake) and hands control back.

## 4. Film and filters
A per-camera stack of post-process passes, each with keyable strength:
- pixelation and palette quantisation (always last-but-one in the stack, so the image stays in the house style),
- film grain, chromatic aberration (small), vignette, colour grade (LUT),
- negative / threshold (for impact frames, [FX.md](FX.md)),
- speed lines overlay, radial blur,
- outline (pixel outline pass).
The house style ([STYLE.md](STYLE.md)) limits what is allowed in a final bake: no soft blur on characters, flat colour bands only. Filters that break the style can be previewed but are flagged.

**Built (#37).** `SFCameraData.filters` (`SFFilter`: kind grain / vignette / grade (tint or LUT strip) / negative / threshold / chromatic / radial blur / speed lines, on/off, strength or keyed strength over scene ticks, tint, LUT, cut, seed, line colour). Grain, vignette, grade, chromatic and radial blur break the style (`SFFilter.breaks_style()`, `SFCameraData.style_warnings()`): their rows carry a **Preview only** flag with the reason. `SFFilm` (runtime) turns a camera's filters and the scene's shutter into the uniforms of `sf_film.gdshader`, a screen pass over the picture (order: chromatic, radial blur, grade, threshold, negative, speed lines, grain, vignette, shutter). In the Direct workspace the camera card has a **Film** group (+ menu, one row per filter with strength, key button, colour or cut); the stage draws the pass when looking through a camera or in Program, never in the free view. The pixel outline stays in the pixel look (#24).

## 5. Shutter
A camera-shutter close / open: iris or blade shape, number of blades, duration, easing, colour. Used as an ending (the owner's ult idea: "he stands, looks, and the shutter closes").

**Built (#37).** `SFScene.shutters` (`SFShutter`: tick, closing or opening, iris or blades, blade count, duration, ease, colour). A closing shutter stays closed after it; an opening one keeps the picture closed before it. **Shutter end** in the transport is the ending preset (closes on the last tick); shutters show on the Time lane and open a card (Close/Open, Iris/Blades, blades, length, ease, colour).

## 6. Framing helpers
- Rule-of-thirds and safe-area overlays; the game's screen size and HUD safe zones as a preset.
- Stage distance readout (metres between fighters) so a "20–40 m" wide shot is exact (built in #35).
- Silhouette check: a toggle that renders the fighters flat black to judge readability of the shot.

## 7. Output
- Pre-rendered: the camera track renders to an image sequence / video for ults ([ULTS.md](ULTS.md)).
- Live: the camera track is exported as a resource the game can play with its own camera (skills with camera moves).
- Sprite bake: one or more fixed cameras per character define the sprite angle ([RENDERING.md](RENDERING.md)).

**Built (#38).** **Render** in the Direct transport opens a small panel (size 352×200 / 640×360 / 1280×720, 60/s or on 2s, pixel look) and renders the program (shots, transitions, time spans, film, shutters, lens and bars burnt in) to `frame_0000.png…` plus an `SFCinematic` resource next to them (frames, ticks per frame, size, where each actor ends and which way it faces). It refuses a scene without shots and warns about filters that break the style. The renderer (`editor/director/sf_scene_renderer.gd`) shares the stage world with its own camera, so the gizmos and pixel twins never show. Runtime: `SFCinematicPlayer` (TextureRect) plays a rendered cinematic on game ticks; `SFCameraTrackPlayer` plays a scene's shots live on the game's own camera and reports the slow-mo speed for the game clock. Ults are hybrid (#39, decided 2026-12-20): a cutscene cut into live play, see [ULTS.md](ULTS.md); the cutscene part is rendered on a transparent background (**Transparent background** in the Render panel, on by default: no ground, grid or background colour) with each frame's camera stored, and `SFCinematicPlayer` moves the game's camera with it so the game's own map shows behind the frames (decided 2026-12-20); the in-game test lives in the game repo.
