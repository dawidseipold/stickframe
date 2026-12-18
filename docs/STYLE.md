# Visual style

**The style is fixed. Do not change it.** New features and modules are welcome; a different look is not. Every bake, preview and cinematic must match this page.

## 1. The look in one paragraph
Stick figures with a round head and limbs as thick lines, rendered as low-resolution pixel art. Flat colour, an 8-step ramp per character with the light fixed to the character, no gradients and no anti-aliasing. Faces show only the eyes: flat shapes in one colour per character, no mouth. Motion is sold by jagged smears and by black-and-white impact frames. Backgrounds are simple and dark or flat, so the silhouette reads.

## 2. The inspiration: "Yellow"
The style comes from a set of yellow stickman sprites and an animation made by another artist, which inspired the whole project. They are someone else's work: **"Stickman Yellow Pixel Art" by sugiro-kimiami**, https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art, published as a free asset (check the page for the exact licence terms before shipping anything derived from it). The frames below are kept as style reference only, with credit; the project's own characters are original.

| | |
|---|---|
| ![Yellow stance](style/img/yellow_stance.png) | Stance: three flat tones, round head, thick limbs, readable silhouette. |
| ![Yellow close-up](style/img/yellow_closeup_face.png) | Close-up: the face is only flat shapes. No nose, no outlines, no detail. |
| ![Yellow smear](style/img/yellow_smear.png) | Smear: jagged, broken edges, not a soft blur. |
| ![Impact cross lines](style/img/impact_cross_lines.png) | Impact frame: flat field, inverted silhouette, cross / speed lines. |
| ![Impact radial](style/img/impact_radial.png) | Impact frame: black-and-white radial rays. |

## 3. Red (Dawid's character) in the prototype
Frames from the v45 browser prototype. The **look** is right (palette, proportions, sword on the right shoulder); the **motion** is placeholder and will be redone.

| | |
|---|---|
| ![Red idle](style/img/red_idle_v45.png) | Idle: heavy slab sword on the right shoulder. |
| ![Red run](style/img/red_run_v45.png) | Run: low, sword dragged behind. |
| ![Red skill S10](style/img/red_s10_v45.png) | Skill S10: smear and fire. |
| ![Red ult U01](style/img/red_ult_u01_v45.png) | Ult U01: cinematic framing in the prototype. |

## 4. Rules
- 8 flat steps of the character's ramp, light fixed to the character, item and eyes one flat colour each (Dawid, 2026-12-18; [RENDERING.md](RENDERING.md)). Fire uses its own ramp; red's fire is fire, not magma.
- Nearest-neighbour only; no blur, bloom or soft glow on characters. Glows are drawn as flat bands.
- Same pixel density for all characters in game. Close-ups can use finer pixels per camera, constant within a shot.
- Readable silhouette first: check every pose flat black.
- Smears jagged; no long even "hair" lines, no repeating identical strokes, no whole-body blur.
- Impact frames: flat fields (white, black, red), inverted silhouettes, lines; a sequence, not one flash.
- Faces: **eyes only, no mouth**. Eyes are flat shapes in one colour per character (white, or a character colour such as cyan or red), unaffected by shading so they read on a dark head. Shape: narrow, slanted slits or crescents; expression comes from the eye shape alone (narrowing, tilt, curve: a cocky look is narrowed, upward-curved eyes). No nose, mouth, outlines or other detail.
- Weapons keep their real size; don't change an item's length to fit the frame.
- Mirror-match palette: negative colours (game rule).

## 5. Character silhouettes (from the game's roster)
| Colour | Body | Weapon |
|---|---|---|
| Red | medium height, medium build | heavy hand-and-a-half slab sword, on the right shoulder |
| Blue | tall, thin | spear |
| Purple | medium height, fat | hammer |
| Green | short, thin | **two** knuckle-guard curved blades (Mantis-blade-like: big curved sabres with a knuckle-duster grip, holes in the blade, serrated back) |
Names are not chosen yet; colours are the IDs. Details live in the game repository's character docs.
