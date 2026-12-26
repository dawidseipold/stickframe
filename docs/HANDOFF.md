# Handoff (2026-12-26)

Where the work stands, for whoever takes over. Read [CLAUDE.md](../CLAUDE.md), [README.md](../README.md) and [DECISIONS.md](DECISIONS.md) first; picks per move are in [ANIMATION_STATUS.md](ANIMATION_STATUS.md). Delete this file when it is out of date.

## Branches and order of merging
1. PR #233 `feature/43-red-missing-moves` to `main`: red's moves (#43). Waits for Dawid.
2. PR #235 `feature/234-playtest`, based on #233: the playtest (#234) and the fast effects (#236). After #233 is merged, point it at `main`.

Merge only when Dawid says so. He tests with `git pull` and F5, not with exported builds.

## Effects in real time (#236)
Dawid wants effects computed while the game runs: too much depends on the gameplay to bake every case, and ice used in the air must not have a flat base.

**Done**
- The pixel loops, ice grains and ice geometry run in C++ (`native/stickframe_fast/`, used through `SFFast`), with the same pixels as the GDScript loops, which stay as the fallback. `tests/test_stick.gd` compares five clips, `tools/playtest/compare_fast.gd` any.
- Connections, the only thing the playtest draws live, take under 3 ms on Dawid's computer (up to 23 before) and no picture was late in a test with blue. Not measured there with red.
- `tools/playtest/ice_pace.gd`: 195 of blue's 201 distinct ice effects keep up on one thread of a slow 4-core machine with a 12-tick head start. Late: `ice_glacier` 0.9 and 0.8, `ice_crown` 1.3 and 1.25, `ice_burst` 1.3 and 1.4. Not measured on Dawid's computer.

**Not started: the playtest still shows skills, ults and attacks from baked pictures** (`playtest/baked/`, not in git). The plan, not yet tried:
1. *Ground.* A small class with the scene's surfaces (from `PTStage`): the height under a point, and where the surface ends. Null = flat at 0, which must stay pixel for pixel as now.
2. *Ice on it* (`SFIceSim`, `parts_step` in `ice.cpp`): ground clusters stand at the ground's height at their x and none grow past an edge or into a wall; frost, cracks and mist likewise. Pieces and grains land on the real ground, or fall on and fade when there is none. The cut at `y < -0.01` and the floor at 0 are what makes the flat base in the air. The picture's bounds must reach down to the ground.
3. *Bolts and fire* (`SFStickSkills`, `SFStickBlaze`): strikes and ground fire use clip height 0 as the floor; use the ground's.
4. *In the game* (`pt_fighter.gd`): the figure with trails, bolts and fire drawn each tick as `_draw_live` does; every ice effect its own sprite, placed in the world where it started, computed ahead on its own thread. Prepare the geometry (50 to 180 ms) before the skill is used. A clip that is cut short leaves its ice running. `_touches` reads the pictures, so it must use the live ones.
5. The 3D `lightning` effect (23 uses) renders in a viewport and took 46 ms on average; it doesn't depend on the ground, so its pictures can be made once while loading.
6. Then `playtest/baked/` and the page code can go.

## Playtest
[playtest/README.md](../playtest/README.md). `perf_log.txt` shows late pictures per clip ("late", "drawn in"): judge stutter by those, not by frames per second. F9 is the speed test. After a clip changes, bake it again with `tools/playtest/bake_playtest.gd`; the result has to be copied to Dawid's folder, a pull doesn't bring it.

## Open besides that
- Red (#43): his answer on the knock-out (version 3, he falls forward) and on the looks while hanging from a ledge. No new skills or ult for red yet; the playtest uses his two v44 skills.
- Blue (#231): Dawid still has to pick 4 skills and the ult; all can be tried in the playtest.
