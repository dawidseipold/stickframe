# Legacy import (#226)

Brings red's clips from the v44 browser prototype into the plugin. Mapping rules: [docs/legacy/V45.md](../../docs/legacy/V45.md) §10.

1. **Dump** (only when the prototype changes; needs Playwright with Chromium, pre-installed in cloud sessions):
   `NODE_PATH=$(npm root -g) node tools/legacy_import/dump_v44.js docs/legacy/Stickframe-44.html tools/legacy_import/v44_red.json`
2. **Import** (overwrites `animations/legacy_import/red/`, never `animations/ready/`):
   `godot --headless --path . --script res://tools/legacy_import/import_red.gd` (all clips) or `... -- idle attack1` (some). Prints per clip the keys and how far the sword ended up from v44's angle.
3. **Compare** (needs a GPU, or lavapipe under xvfb):
   `xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/legacy_import/render_compare.gd -- /tmp/cmp idle attack1`
   writes `/tmp/cmp/<clip>/p###.png`, framed like the v44 frames. Pair them with `tools/doc_images/dump.js`'s `c###.png` for a side-by-side sheet.

Tunables (pixels per metre, ground, head turn, back lean, limits, contacts) are variables of `SFLegacyImporter`.
