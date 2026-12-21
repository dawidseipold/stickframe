# Stick model and Simple workspace (#228)

Dawid (2026-12-21): the plugin got too hard to use, the first version was easy. So the **original v44 stickman** is back as the default model, with a **Simple** workspace to animate it. The 3D body (CHARACTER_MODEL.md) and every advanced workspace stay as options.

## 1. The model
A pose (`SFStickPose`, `core/stick/`) is v44's 11 points plus its weapon, with **depth** added:
- Points are stick pixels in clip space: **X** forward on the side view, **Y down** (as in v44), ground at **Y 0**, **Z** towards the viewer of the side view. Indices as v44 ([legacy/V45.md](legacy/V45.md) §2): 0 head, 1 upper torso, 2 hips (root), 3-4 left elbow/hand, 5-6 right elbow/hand, 7-8 and 9-10 the legs. Parents in `SFStickRig.PARENT`.
- **Weapon:** kind (v44 `w`), angle on the side view (v44 `a`), **pitch** towards the viewer (new: shortens it on the side view, so foreshortening comes from turning it in 3D, not from another sprite), size, holding hand (6, 4 or free), both hands, draw layer.
- v44's flat details stay as fields: back bow (`bend`), gaze and look up/down, body turn (`turnDepth`), toe angles, mirrored feet, airborne feet.
- Seen from the side, Z is ignored and the pose **is** the v44 frame. Turn the view to pose a leg or the weapon in depth.

A clip (`SFStickClip`) holds keys (`SFStickKey`: frame, hold, pose) on a grid of `rate` drawings per second (60 = one per game tick), markers (`SFMarker`), the figure's colour and whether it loops.

## 2. Timing (`SFStickTiming`)
A key shows its pose for `hold` frames. From the end of the hold to the next key the bones turn from one pose to the next (each bone's direction slerps, lengths blend, the hips move straight, eased in and out). A key that holds until the next key never inbetweens, which is how imported clips play exactly like v44.

## 3. Drawing: the old v44 way (`SFStickRaster`)
A port of the body part of v44's `pixels()`: thick lines with round ends, a round head with the eyes cut out by gaze, the far arm and leg in the darker shade (×0.73), the weapon in black, flat colours, no anti-aliasing. Order as in v44: far leg, far arm, near leg, body, head, near arm, gripping hands; the weapon at its layer. Which arm and leg is near comes from depth, so turning the view swaps them. Effects (smears, fire, impact frames, auras) are not drawn here: effects are added on top later.

Check: drawn with v44's own code, **1383 of 1395** sampled frames of red's clips are identical pixel for pixel; the rest are v44 impact frames (effects). `tests/test_stick.gd` keeps 12 such reference frames (`tests/data/stick_v44/`, made by `tools/legacy_import/dump_v44_pixels.js`).

`SFStickView` turns the model by a yaw (0 side, 180 the other side, 90 front) and moves it so a clip point lands on a canvas pixel (rounded to whole pixels). Flat details are scaled by the cosine of the yaw, so they mirror on the other side and vanish from the front.

## 4. Bake (`SFStickBaker`, editor)
CPU only, no GPU. Plays the clip tick by tick, draws each facing with `SFStickRaster` (right = side view, left = the other side, so near and far limbs swap: never a mirrored sprite), and writes the same game format as the 3D bake: PNG sheet + `SFGameAnimation` (frame ticks, pivots between the feet, both facings, `RightHand/grip` and `/tip` item points, root motion at 39.1 px per metre, loop from frame 0 for looping clips). Same clip, same bytes. Output: `res://baked/<character>/<clip>`.

## 5. Import 1:1 (`SFStickImporter`, editor)
`tools/legacy_import/import_red_stick.gd` writes red's 98 clips to `animations/legacy_2d/red/`. One key per v44 frame with v44's points and weapon unchanged, timed like the 3D import (#226: running sum of v44's frame times at 60 drawings/s, each key held until the next). Depth: the arm and leg v44 draws in front get Z +3, the others Z −3; the weapon's layer comes from `behind24` / `frontProp`. The clip starts at a whole-pixel X, so v44's sub-pixel positions (and pixels) stay. Effects, camera and gameplay data are left out; v44's wall comes along and touching hands and feet are pinned. The 3D imports of #226 stay in `animations/legacy_import/red/`.

## 6. The Simple workspace (`editor/simple/`)
The first tab of the main screen. Only the basics:
- **Clips** (left): every stick clip under `res://animations` and the library folder, search, **New**, **Save** (imported clips and new ones go to `animations/ready/<name>.tres`; the name field sets the name), **Bake**.
- **Stage:** the figure in big pixels with a handle on every joint and on the weapon's tip. Drag a hand or foot and the limb reaches (bone lengths stay); drag any other joint and it turns about its parent, taking what hangs from it along; drag the hips to move everything; Shift turns the end segment only; drag the weapon's tip to turn the weapon; drag the square handle in the middle of the back to bow the spine. Right-drag turns the view, wheel zooms, middle-drag pans. Onion skin shows the key before (blue) and after (green). **Depth colours** (on by default, N; Dawid 2026-12-21): forearms, shins and feet are blue, upper arms and thighs keep the body colour, and every part in front of the body's plane is light, behind it dark (the weapon: grey in front, black behind). It works the same from the side, front, back and top, so it is clear which limb is where. Only while animating: playing and the bake draw normal colours.
- **View cube** (top-right of the stage): click a face to look from the Side (the game's view), Other side, Front, Back, Top or Bottom; right-drag turns and tilts the view freely. Keys 1 side, 2 front, 3 other side, 4 back, 5 top.
- **Effects window** (Effects button or E, docked right of the stage): click an effect (weapon trail, body smear, sparks, lightning, explosion, fire, ice, water, wind) to put it on the playhead's frame; the clip's effects are listed with a card for the picked one (start, length, what it hangs from, follow motion or a fixed angle, colour, size, seed). Effects show as a ring and an arrow on the stage and as bars under the keys (drag to move, click to pick). `SFStickEffect` in `SFStickClip.effects`. Weapon trail and body smear are drawn in the preview (while playing, or with depth colours off) and in the bake by `SFStickFx` (core), a port of v44's own `fieldInput` / `curve18` / `cpuFlow` / `filter18` ribbons with its ink thresholds and of `edge17`'s body smears, fed by the last 400 ms of the clip's poses projected through the current view. Checked against v44's full render of red's lunge (`tests/data/stick_v44_fx/`): 179 and 466 of 28672 pixels differ. The other effects are not drawn yet.
- **Contacts** (Dawid 2026-12-21): a hand or foot dragged within 3 px of the floor, the wall or the wall's top edge sticks to it (orange ring) and comes off when dragged away; P over a hand or foot sticks or frees it where it is. Stuck hands and feet stay put while the rest is posed (they reach back after every drag), and a point stuck at the same place in two keys stays there in between, so feet don't slide. The wall button (or W) adds a wall in front of the figure with a top edge, or removes it; drag its square handles to move it and set its height. Pins live in `SFStickPose.pinned`, the wall in `SFStickClip.wall_x` / `wall_top`. The import pins hands and feet that touch the floor or v44's wall, and brings v44's wall (`wall31`, `lip31`) along.
- **Keys:** the stage and the keys row take the keyboard while the mouse is over them, so arrows and Space never reach Godot's editor.
- **Camera follow** (on by default, F): the camera keeps the hips in the middle while playing and scrubbing; off pins it, so the figure's travel shows. While a handle is dragged the camera stays put.
- **Bar:** first / previous key / previous frame / play / next frame / next key, loop, frame readout (◆ = key here), Key, delete key, copy / paste pose, Effects, hold − / +, follow, onion, depth colours, undo / redo.
- **Keys row:** each key is a block as long as its hold, a thin line marks inbetweens to the next key, small ticks are markers. Click or drag to scrub, drag a key to move it, drag its right edge to change its hold.
- **Auto key:** posing a frame without a key makes one there and splits the hold of the drawing it was in, so the timing stays.
- Shortcuts: Space, ←/→, Shift+←/→, Home, K, Delete, Ctrl+C/V, −/+, 1-5 views, F, O, N, E, P, W, Ctrl+Z / Ctrl+Shift+Z (or Ctrl+Y), Ctrl+S. Not while typing.

## 7. Not yet (later PRs of #228)
Grip module (second hand following the weapon), events, Chain, A/B compare, Problems, and drawing the particle and skill effects (sparks, lightning, explosion, fire, ice, water, wind) on the stick model. MuJoCo physics, ragdoll, balance and Direct cameras stay with the 3D body for now.
