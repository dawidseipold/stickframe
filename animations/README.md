# Animations

Clips (`SFAnimation`, `.tres`) of the development project, by state:

| Folder | What is in it |
|---|---|
| `legacy_import/red/` | Red's 98 clips imported from the v44 browser prototype (#226), named as in v44 (`idle`, `attack1`, `walkTurn`...). Starting points: proportions, depth and limits were adapted automatically, so every clip needs a check and fixes in the Pose workspace. Re-running the importer overwrites this folder. |
| `ready/` | Clips Dawid has checked and finished. Save a clip here (Save as) once it is done; the importer never touches this folder. |

Open a clip in the Stickframe tab: Pose → the Open (folder) button in the toolbar. How the import works: [docs/legacy/V45.md](../docs/legacy/V45.md) §10. Status per move: [docs/ANIMATION_STATUS.md](../docs/ANIMATION_STATUS.md).
