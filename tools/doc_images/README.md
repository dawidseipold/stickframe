# Doc image scripts

Reproduce the pictures in `docs/animation/img/` from Dawid's red clips in the v44 prototype.

1. Copy `docs/legacy/Stickframe-44.html` to `/tmp/sf/sf.html` (paths are hard-coded to `/tmp/sf` and `/tmp/sfc`; copy this folder to `/tmp/sfc`).
2. `node dump.js idle walk run jump runJump attack1 attack3 skill2` dumps clean (`c###.png`, body only, `pixels()`) and full (`f###.png`, with FX, `dynamicPixels()`) frames plus `meta.json` (points `p`, sword angle `a`, frame `ms`) into `/tmp/sfc/clean/<clip>/`.
3. Run the `*_img.py` scripts (Pillow). Output goes to `/tmp/sfc/out/`.

`cs.py <clip> c|f <cols>` makes a quick contact sheet for choosing frames. `exag.js` renders a frame with modified points (exaggeration experiments).
Needs Playwright + Chromium and Pillow.
