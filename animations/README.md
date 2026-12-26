# Animations

Clips (`SFAnimation`, `.tres`) of the development project, by state:

| Folder | What is in it |
|---|---|
| `legacy_import/red/` | Red's 98 clips imported from the v44 browser prototype (#226), named as in v44 (`idle`, `attack1`, `walkTurn`...). Starting points: proportions, depth and limits were adapted automatically, so every clip needs a check and fixes in the Pose workspace. Re-running the importer overwrites this folder. |
| `variants/blue/` | Blue's animation set (#231): the picked basic moves and all variants of the skills and ults, stick model clips named `<move>_<number>_<name>`. Written by `tools/variants/make_variants.gd` from the key lists next to it; re-running it overwrites this folder, so save a clip you changed by hand to `ready/`. |
| `variants/red/` | Red's moves gone through again (#43): new variants next to his v44 clips, about ten per move, until Dawid picks. Written by the same tool; save a clip you changed by hand to `ready/`. |
| `ready/` | Clips Dawid has checked and finished. Save a clip here (Save as) once it is done; the importer never touches this folder. |

Open a clip in the Stickframe tab: Pose → the Open (folder) button in the toolbar. How the import works: [docs/legacy/V45.md](../docs/legacy/V45.md) §10. Status per move: [docs/ANIMATION_STATUS.md](../docs/ANIMATION_STATUS.md).
