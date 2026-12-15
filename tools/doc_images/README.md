# Doc image scripts

Reproduce the pictures in `docs/animation/img/` from Dawid's red clips in the v44 prototype. Every figure is a real rendered frame; overlays are measured from the clip data. Never hand-draw a stickman (see the [make-doc-image skill](../../.claude/skills/make-doc-image/SKILL.md)).

## Setup
1. Copy `docs/legacy/Stickframe-44.html` to `/tmp/sf/sf.html` and copy this folder to `/tmp/sfc` (paths are hard-coded to `/tmp/sf` and `/tmp/sfc`).
2. Needs Playwright + Chromium (run node with `NODE_PATH=$(npm root -g)` if Playwright is installed globally) and Pillow.

## Frames
- `node dump.js idle walk run jump runJump attack1 attack3 skill2 ...` dumps clean (`c###.png`, body only, `pixels()`) and full (`f###.png`, with FX, `dynamicPixels()`) frames plus `meta.json` (points `p`, sword angle `a`, frame `ms`) into `/tmp/sfc/clean/<clip>/`. Point indices: 0 head, 1 neck/chest, 2 hips, 3-4 free elbow/hand, 5-6 sword elbow/hand, 7-8 and 9-10 knee/foot.
- `node exag.js <clip> <frame>` renders one frame as keyed and with edited points (exaggeration experiments) to `/tmp/sfc/exag_{orig,neck,arm,squash}.png`; move them into `/tmp/sfc/exag/<clip>_<frame>/` before the next run.
- `python3 cs.py <clip> c|f <cols>` or `python3 cs2.py <clip> ...` (compact, into `/tmp/sfc/cs/`) make contact sheets for choosing frames.

## Pictures
| Script | Makes | Output |
|---|---|---|
| `*_img.py` (`attack_img`, `com_img`, `cycle_img`, `expl_img`, `holds_img`, `jump_img`, `runjump_img`, `smear_img`) | The core images of `PRINCIPLES.md` | `/tmp/sfc/out/` → `docs/animation/img/` |
| `princ.py [squash anticipation staging pose follow slow secondary exag solid appeal]` | The images of `12_PRINCIPLES.md`. `exag` needs `exag.js` run first for `attack3 7`, `attack1 7` and `jump 56`. | `/tmp/sfc/out/principles/` → `docs/animation/img/principles/` |
| `pat_all.py [run_start run_turn walk_turn dash fast_fall uppercut thrust heavy_attack spin_attack block knockdown wall_slide ledge taunt]` | Single-clip pattern strips | `/tmp/sfc/out/patterns/` → `docs/animation/img/patterns/` |
| `pat_rows.py [air landing]` | Multi-clip pattern comparisons | `/tmp/sfc/out/patterns/` |
| `impact_img.py` | Impact frame blocks on red's `attack1` hit frame and the GIF with two seeded sequences (needs `attack1` dumped) | `/tmp/sfc/out/impact/` → `docs/animation/img/impact/` |

With no arguments, `princ.py`, `pat_all.py` and `pat_rows.py` make all their pictures.

Helpers: `lib.py` (shared drawing), `strip.py` (`strip()`: picked frames cropped around the hips with the ground fixed, an optional world-space panel, and a timing bar coloured by phase), `rows.py` (`rows()`: several clips in rows with a common scale and per-row timing bars). Add a new picture as an entry in `pat_all.py` / `pat_rows.py` / `princ.py` rather than a one-off script.

After rendering, open each PNG and check it against the rule it illustrates before copying it into `docs/`.
