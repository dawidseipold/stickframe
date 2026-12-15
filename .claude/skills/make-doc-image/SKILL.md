---
name: make-doc-image
description: Make an illustration for the Stickframe docs from REAL frames of Dawid's red character (v44 prototype) with measured overlays. Use whenever a doc needs a picture of a pose, a phase strip, timing or spacing. Never hand-draw stickmen.
---

# Make a doc image

Every picture in `docs/animation/img/` is made of **real frames** of red rendered by the v44 prototype in the house style, with dots, paths, bars and labels **measured** from the clip data. Hand-drawn stickmen (Pillow lines and circles) were rejected as ugly and off-style: never draw a figure yourself.

## 1. Set up
Follow [tools/doc_images/README.md](../../../tools/doc_images/README.md): copy the prototype to `/tmp/sf/sf.html` and the scripts to `/tmp/sfc`. Needs Playwright with Chromium (pre-installed in cloud sessions; don't reinstall) and Pillow.

## 2. Find the frames
1. Find the clip name in [docs/ANIMATION_STATUS.md](../../../docs/ANIMATION_STATUS.md) (red notes column) or the pattern file.
2. `node dump.js <clip>` writes clean and full frames plus `meta.json` (points `p`, sword angle `a`, frame `ms`).
3. `python3 cs2.py <clip>` (or `cs.py`) makes a contact sheet. **Open it** and pick the frames that show the idea.

## 3. Build the picture
- Reuse the helpers: `strip.py` (phase strip with timing bar), `rows.py` (several clips in rows), and look at `pat_all.py`, `pat_rows.py`, `princ.py` for worked examples. Add a new entry there rather than a one-off script.
- Overlays only from data: joint points from `meta.json`, sword tip from `a` and the sword length, timing from `ms`. Label clip names and frame numbers.
- Keep the docs' look: dark background, the existing colours and fonts of the other images.

## 4. Check (mandatory)
Open the PNG and check it against the rule it illustrates before calling it done. Examples: in a jump the legs straighten while the feet are on the ground; red's sword is in the right hand and behind the head in turns; captions only state what you measured. If the clip itself breaks a rule, say so in the caption (e.g. `walkTurn` frame 13). Fix and re-render until text and picture agree.

## 5. Ship
Copy the PNG into `docs/animation/img/<topic>/`, the script changes into `tools/doc_images/`, link the image from the doc with the v44 clip names, and update the tools README if you added a script.
