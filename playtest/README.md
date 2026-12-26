# Playtest

A small game to feel blue's and red's picked clips and how they connect (#234). It is a testing tool, not The Destroyers and not part of the plugin; nothing in `addons/` needs it.

Run the project (F5), or build it: `godot --headless --path . --export-release "Playtest (Windows)" build/playtest/StickframePlaytest.exe`. F1 in the game lists every key.

## What it shows
- **Every planned connection** of both characters: walking, running, turning, jumps, landings, attacks on the ground, out of the run and in the air, blocks, walls, ledges, hits, getting up, KO, entrance, taunt, victory. **Tab > Connections** plays each one by itself; **Clips** plays one clip; **Skills** picks which skill or ult candidate a button gives (they are not chosen yet).
- The clip, its tick and, during a connection, how far it is, under each health bar. Slow motion (F4), pause (P) and one tick at a time (N).

## How a connection works
A new clip starts at once, so nothing is slower to answer. For its first 3 to 7 ticks (9 when only the feet change place) the figure is drawn between the pose on the screen and the clip: joints turn along the shortest way, a change of side turns through the front, feet step one after the other. It always ends 2 ticks before a strike lands. Trails and fire go on through it, and effects a cut clip left behind play to their end. No clip is changed for this. Code: `pt_fighter.gd` (`_start_link`, `show_tick`) and `pt_pose.gd`.

## Files
| File | What |
|---|---|
| `data/pt_moves.gd` | which clip each move of each character uses; change a pick here |
| `data/pt_links.gd` | the list of connections, as what a player presses |
| `pt_fighter.gd` | rules of a character: what follows what, movement, hits |
| `pt_stage.gd`, `pt_input.gd`, `pt_dummy.gd` | stage, keys and pads, the second character without a player |
| `pt_bake.gd`, `pt_clip.gd` | clips drawn ahead of time |

## Baked pictures
Ice, lightning and fire are too slow to draw while playing, so `playtest/baked/` (not in git) holds every tick as a picture. All of them are read when the game starts. The moves and the picked skills and ult lie on the graphics card as pages, so showing a tick is only choosing a part of a texture; so do the skills and ults before and after them in the list, so the next choice is ready too. Every page is drawn once while loading, with the shaders the game uses, so nothing is prepared at a first use. This takes about 2.5 GB on the card. Only connections are drawn live, on other threads (every picture shows one tick late, all alike), with the C++ loops of [native/stickframe_fast](../native/stickframe_fast/README.md): under 3 ms each, a tick has 16.7. **F9** measures frame times on the computer it runs on: standing against each picked skill and the ult. While playing, `perf_log.txt` in this folder (not in git; `user://` in an exported game) keeps the computer's details, every slow frame and a table per clip (`pt_perf.gd`). **A `git pull` does not bring this folder.** Without it the game still runs, but draws those clips live, stutters and says so in red. To make it (a few seconds per clip on a graphics card, long without one; only changed clips are done again):

```
godot --path . --script res://tools/playtest/bake_playtest.gd
```

Test: `tests/test_playtest.gd` plays every connection for both characters.
