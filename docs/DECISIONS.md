# Decisions

Owner: Dawid. Newest first. A newer line wins over an older one and over everything in [legacy/](legacy/). Add a line whenever Dawid decides something; never rewrite history, strike it through instead.

## 2026-12-22: red's animation set (#43)
- **All of red's moves are gone through again, one kind at a time, about ten versions each** (Dawid 2026-12-22): the moves he already has go into the same numbered pool as the new ones, and Dawid picks by number, as with blue.
- **Red gets new fire effects with these moves, made by Claude** (Dawid 2026-12-22). For red's fire this wins over "visual effects are made by ChatGPT" (2026-12-20).
- **Light attack ahead** (Dawid 2026-12-22): no. 4 *Obrót* (`attack_side_light_04_obrot`). No. 8 *Fala* and 10 *Taran* suit the diagonal, so they are in that pool too; still to be seen.
- **Light attack diagonally up** (Dawid 2026-12-22): no. 7 *Kop* (`attack_diag_light_07_kop`). **Straight up:** no. 1, his own old *Wybicie* (v44 `attack3`).
- **Heavy ground attacks** (Dawid 2026-12-22): ahead no. 7 *Szarża* (`attack_side_heavy_07_szarza`), diagonally up no. 9 *Fala* (`attack_diag_heavy_09_fala`), up no. 8 *Śmigło* (`attack_up_heavy_08_smiglo`).
- **Overhead and run attacks** (Dawid 2026-12-25): overhead light no. 5 *Tupnięcie* (`attack_over_light_05_tupniecie`), heavy no. 6 *Wielkie koło* (`attack_over_heavy_06_wielkie_kolo`); out of the run light no. 3 *Pchnięcie* (`attack_run_light_03_pchniecie`), heavy no. 5 *Szarża* (`attack_run_heavy_05_szarza`).
- **Air attacks** (Dawid 2026-12-25), light: ahead v44 `air2`, up and ahead v44 `air0`, up v44 `air1`, down and ahead no. 5 *Kop* (`attack_air_diag_down_light_05_kop`), down no. 9 *Nurek* (`attack_air_down_light_09_nurek`). Heavy: ahead no. 5 *Dwa salta* (`attack_air_side_heavy_05_dwa_salta`), up and ahead v44 `air0` (the same clip as the light one), up no. 2 *Podrzut* (`attack_air_up_heavy_02_podrzut`), down and ahead v44 `air3`, down v44 `air4`. The v44 clips contain the whole jump and still have to be cut for the game.
- **Run and walk** (Dawid 2026-12-25): run no. 8 *Ramiona w tył* (`run_08_ramiona_w_tyl`), walk no. 6 *Na karku* (`walk_06_na_karku`). The picked run attacks start in that run.
- **Into, out of and round in the run and the walk** (Dawid 2026-12-25): run start no. 10 *Smuga* (`run_start_10_smuga`), run stop no. 1 *Poślizg* (`run_stop_01_poslizg`), run turn no. 10 *Smuga* (`run_turn_10_smuga`), walk turn no. 4 *Nad głową* (`walk_turn_04_zarzuca`). When the sword lies on the neck or the shoulder in one hand, the free arm hangs down; it does not rest on the sword.

## 2026-12-22: blue's animation set (#231)
- **Blue gets a full animation set in variants** (Dawid, 2026-12-21/22): 10 variants of each of his 3 skills, 20 ults, 5 variants of every other move in [ANIMATION_STATUS.md](ANIMATION_STATUS.md). He approved the storyboards and the full list of moves.
- **Blue's powers are ice and lightning, red's are fire** (Dawid 2026-12-22).
- **It is a fast game** (Dawid 2026-12-22, review of skill 1): short wind-ups, quick strikes and swings. An effect must visibly come out of the weapon or the move, never out of nowhere, and nothing needless follows once the ice is up.
- **Review of skills 2 and 3** (Dawid 2026-12-22): a take on the thrust series with twenty thrusts (skill 2, no. 11); a forest of icicles that he flies through, breaking them together with the opponent (skill 3, no. 3); plain bow-and-shoot and hopping variants were dull and are reworked.
- **An ult must feel like an ult, not a skill** (Dawid 2026-12-22, about the first twenty): 5 to 10 seconds, ice and lightning together, interesting choreography, the opponent thrown into the air and played with. The first twenty stay as extra skills (`skill_x01` to `skill_x20`); twenty new ults are made from scratch, with the opponent as a second clip on the same clock. Then light and heavy attacks, ground first, then air; the other basic moves are chosen later, in the game.
- **Ults, after the first three new ones** (Dawid 2026-12-22): the direction is right, make all twenty like them, but **longer** (made 9 to 11 seconds, with more phases of the fight, not more standing). **Lightning always comes from the sky**, never from nowhere, so every strike's path starts far above the picture. **Ice in the air is not flat:** it is a crystal with depth (the `ice_crystal` effect), not a shelf made of ground ice.
- **Light attacks from standing, made again** (Dawid 2026-12-22): the first five per direction were weak, not dynamic enough. Blue's style is very dynamic and very fast. Ten variants each of straight, diagonally up and up, and the same from the other side with the **weapon staying in the same hand**. Light and heavy attacks use ice and lightning too, but lighter and not always. Ults are picked and polished later; attacks come first.
- **Picked light attacks** (Dawid 2026-12-22): straight = no. 5 *Młynek* (`attack_side_light_05_mlynek`), diagonally up = no. 4 *Kolec* (`attack_diag_light_04_kolec`). None of the first ten for straight up: he should **attack from his knees and straighten up**; made again that way, and from those he picked no. 8 *Kolano* (`attack_up_light_08_kolano`): one leg straightens, the other knee drives up.
- **Picked heavy ground attacks** (Dawid 2026-12-22): straight = no. 8 *Z góry* (`attack_side_heavy_08_z_gory`), diagonally up = no. 9 *Kolec i kolano* (`attack_diag_heavy_09_kolec_i_kolano`), up = no. 8 *Wir* (`attack_up_heavy_08_wir`). Attacks in the air come next, light ones first.
- **Picked light air attacks** (Dawid 2026-12-22): straight = no. 4 *Wir* with a little ice added at the point (`attack_air_side_light_04_wir`), diagonally up = no. 5 *Wir* (`attack_air_diag_up_light_05_wir`), up = no. 5 *Łuk* (`attack_air_up_light_05_luk`), diagonally down = no. 10 *Śmigło* (`attack_air_diag_down_light_10_smiglo`), down = no. 5 *Salto* for now (`attack_air_down_light_05_salto`).
- **Picked heavy air attacks** (Dawid 2026-12-22): straight = no. 1 *Wielki wir* (`attack_air_side_heavy_01_wielki_wir`), diagonally up = no. 6 *Rozdarcie* (`attack_air_diag_up_heavy_06_rozdarcie`), up = no. 5 *Korona* (`attack_air_up_heavy_05_korona`), diagonally down = no. 7 *Grad* (`attack_air_diag_down_heavy_07_grad`), down = no. 2 *Grom* (`attack_air_down_heavy_02_grom`). All picked attacks are **accepted for now and polished later**.
- **Picked running attacks** (Dawid 2026-12-22): light = no. 7 *Nożyce* (`attack_run_light_07_nozyce`), heavy = no. 9 *Dwa błyski* (`attack_run_heavy_09_dwa_blyski`).
- **Blue has no blow from above the head**: the ground overhead (down + attack) was decided for red only and Dawid did not ask for it for blue (2026-12-22); its clips went out with the other variants.
- **Blue's attacks** (Dawid 2026-12-22): standing light and heavy in 3 directions, in the air light and heavy in 5, out of the sprint light and heavy, **4 skills** and an ult. The dash is a move of its own, without an attack.
- **Picked dashes and dodges, to be polished later** (Dawid 2026-12-22): dash = no. 2 *Błysk* (`dash_02_blysk`), air dash = no. 4 *Błysk* (`air_dash_04_blysk`), dodge = no. 7 *Błysk* (`dodge_07_blysk`), air dodge = no. 6 *Błysk* (`air_dodge_06_blysk`).
- **The first runs rejected** (Dawid 2026-12-22): "none looks good, I don't feel speed in any of them, nor that he is a real threat". He has to run **quite low**, because the run goes over into other moves. References: two anime polearm fights. New take (left to Claude): the back almost level, low hips, a short stance and a long flight with the legs split wide, the blade drawn behind or held low; six of them. Once one is picked, the attacks out of the run have to begin in its pose.
- **The whole body runs** (Dawid 2026-12-22, on the second runs): "only his legs move, it looks like a cartoon; in red's run everything moves: head, arms, torso". So in every run the body is pressed down over the landing leg and thrown open by the push, the head follows late, and the arms and the spear swing against the legs. Red's run (`animations/legacy_2d/red/run.tres`) is the measure.
- **Long bounds, straight legs** (Dawid 2026-12-22, on the third runs): the steps were short, the legs never straightened and turned over too fast, the head sat oddly. Base = no. 3's spear (both hands, the point low ahead) with no. 4's long flights. Four runs made that way: the pushing leg straight until it is behind him in the air, the other thrown out straight ahead, longer in the air, the head in line with the back.
- **Flatter, faster, looser** (Dawid 2026-12-22, on those four): the longest bound was the best, but he was still too upright, the motion stiff and too slow. Three runs made from it: the back nearly level all the time, 10 to 13 ticks a step instead of 18, and one wave from the hips through the back and the head to the point of the spear, each part a little late, on smooth curves.
- **Not crawling, more drawings of the legs** (Dawid 2026-12-22, on those three): too low now. The hips are higher (about 19 to 28 px) and the legs go through every phase of a run. Part of the crawl and of the stiffness was a mistake in the build: a foot in the air, given as a place on the ground, pulled the hips down in the middle of the flight.
- **The back rounded, never hollow** (Dawid 2026-12-22, frame by frame on the quick one, the best of those three): with a level or hollow back over the bent leg his backside sticks out, and he looks stiff. The hips stay under the shoulders, the back is rounded in every drawing, the crouch is shallower. One run left from there. Runs are shown to Dawid as a 60 fps video beside slow motion with the number of the drawing.
- **Four versions of that run** (Dawid 2026-12-22, "better"): as it is (`run_01_szybki`), a little lower (`run_02_nizej`), the spear higher (`run_03_wlocznia_wyzej`), very long low steps like a penultimate step (`run_04_dlugie_kroki`).
- **Picked run: no. 2, lower** (`run_02_nizej`, Dawid 2026-12-22, "we keep 2 for now"). The picked attacks out of the run (light 07, heavy 09) begin in its first drawing and go on at its speed (12.5 px per tick); the light one ends in the same drawing, so he runs on.
- **Attacks out of the run, round two** (Dawid 2026-12-22): *light*: a wave of lightning follows the blade in the first quick cut up and in the cuts after it, and the last blow is a thrust that flies forward into the run; he must not stop oddly and run on. *Heavy*: the first stab stays; in the second he flies forward with a little ice on the point, turns about his own spear, and ice appears behind him. Light: Dawid picked no. 3, `attack_run_light_07c_kolo` (the wheel); the other three are gone. Heavy: he turned all four down, because the ice behind him has to be big, sharp-pointed spikes coming up, not tiny lumps; of four new ones he picked no. 2, `attack_run_heavy_09f_las` (forest of spikes) (`tools/variants/blue_running_picked.gd`), with the new ice skill `ice_great_spikes` (left to Claude: their size, 1 to 2 times the figure). The wave is a new lightning skill, `bolt_swing`; left to Claude: its look.
- **Into, out of and round in the run** (Dawid 2026-12-22, picked out of four each, for now): start no. 2 `run_start_02_blysk` (flash), stop no. 1 `run_stop_01_poslizg` (slide), turn no. 4 `run_turn_04_blysk` (flash). `tools/variants/blue_run_changes.gd`; they join the picked run in its pose and at its speed.
- **Jumps** (Dawid 2026-12-22, picked out of four each, for now): standing no. 4 `jump_up_04_blysk` (flash), out of the run no. 4 `jump_run_04_blysk` (flash, lands in the run), second jump no. 3 `jump_double_03_sruba` (screw). `tools/variants/blue_jumps.gd`.
- **Walls and ledges** (Dawid 2026-12-22): blue has **no wall slide**; he drives the spear into the wall and stands on it. There he farms aura: still, straight, heavy, looking down at the opponent (the first poses were turned down as dainty: knees together, seat out, a hand at the hip). Picked no. 2 of four, leaning (`wall_stand_02_oparty`), with more lean: the shoulders on the wall, one foot out towards the end of the shaft, the other a little off the wall, not on it. Jump off: from the spear, not from the wall (he stands on it, so the wall kick made no sense): the shaft gives under him and throws him off, and only when he is in the air the spear tears itself out and flies to him. Picked no. 3 of four, the screw (`wall_jump_03_sruba`). **Never a hollow back** (he said it several times): the back is straight or rounded; the generator had bowed it the wrong way whenever he turned round, fixed in all clips. Ledge: grab no. 1 with one foot on the wall and the spear upright (`ledge_grab_01_reka`), climb no. 4 and jump off no. 4 (`ledge_climb_04_blysk`, `ledge_jump_04_blysk`), both starting in the pose of the grab. `tools/variants/blue_quick_walls.gd`.
- **Block** (#231, Dawid 2026-12-22): no. 1 of four, hard, on the ground and in the air: the shaft across the blow, driven back low, then shoved away with the whole body (`block_<way>_01_twardy`, `block_air_<way>_01_twardy`, every direction of the game). No parry: the game has only the block. `tools/variants/blue_blocks.gd`.
- **Taking a hit** (#231, Dawid 2026-12-22): no. 1 of four each: light, the head snaps back (`hit_light_01_glowa`); heavy, folded and braking on the point (`hit_heavy_01_hamuje`); in the air, folded (`hit_air_01_zgiety`). For blue's defence he picks the plain, heavy versions, not the spins. `tools/variants/blue_hits.gd`.
- **Guard break and getting up** (#231, Dawid 2026-12-22): no. 1 on the ground, down on one knee holding on to the spear, one second long as in the game (`guard_break_01_kolano`); no. 1 in the air, straight down onto his back (`guard_break_air_01_kamien`); getting up no. 3, the kip (`get_up_03_sprezynka`). `tools/variants/blue_broken.gd`.
- **Standing, walking, landing** (#231, Dawid 2026-12-22): he stands with the spear on his shoulder (`idle_04_na_barku`), walks slowly and heavily in that pose (`walk_08_grozny`; smooth, no pumping legs) and lands calm and low (`land_light_05_nisko`, `land_heavy_05_nisko`). `tools/variants/blue_stance.gd`.
- **Shoulder and guard, crouch, platform drop** (#231, Dawid 2026-12-22): the spear comes off the shoulder with one heavy step and goes back with a slow one (`ready_04_krok`, `relax_04_krok`); the crouch has the legs and body of the lunge with the spear drawn back, the point at the enemy (`crouch_05_zaczajony`); he sinks calmly through a platform (`platform_drop_01_spokojnie`). `tools/variants/blue_stance.gd`, `tools/variants/blue_drops.gd`.
- **Fast fall** (#231, Dawid 2026-12-22): it has to be fast: the point goes straight down and he rides the spear into the ground, both feet on the shaft (`fast_fall_08_dosiad`). Left to Claude: the spear sticks in the ground, he comes down low beside it as in his landing and pulls it out into the guard. `tools/variants/blue_drops.gd`.
- **Walk turn, step back, wall bounce, knockout** (#231, Dawid 2026-12-22): he stops and snaps round on the heel (`walk_turn_02_na_piecie`), hops back low (`step_back_02_odskok`), drops off the wall onto one knee held up by the spear (`wall_bounce_02_kolano`), and is knocked onto his back, the spear flying off (`knockout_03_na_plecy`). Lying means really flat: head, back, legs and arms in one line on the ground. Left to Claude: the guard broken in the air and getting up use the same flat pose. `tools/variants/blue_steps.gd`, `tools/variants/blue_downed.gd`.
- **Off balance, tired, slow getting up, ledge attack** (#231, Dawid 2026-12-22): he tips over his heels and the back foot stops it (`off_balance_02_do_tylu`), stands with the arms and the head hanging (`tired_04_zwieszony`), gets up over one hand and one knee (`get_up_slow_02_reka`), and attacks off the ledge in a flash with a long thrust (`ledge_attack_01_blysk`). `tools/variants/blue_worn.gd`, `tools/variants/blue_ledge_attacks.gd`.
- **At a wall** (#231, Dawid 2026-12-22): no. 2 of four each: walking up to it, a hand on it (`wall_approach_02_dlon`); running into it, the sole up on it (`wall_run_in_02_stopa`); standing at it, a hand on it (`wall_idle_02_dlon`). Looking round out of the hang moves **only the head**, the body stays still (`hang_look_<direction>_01_glowa`, eight directions). `tools/variants/blue_at_wall.gd`.
- **Jump to the side and out of the walk** (#231, Dawid 2026-12-22): no. 2 of four each: the long flat leap, with current running over him and the spear (`jump_side_02_sus`), and the long step through the air, with a flash (`jump_walk_02_dlugi_krok`; it starts and ends in the picked walk). `tools/variants/blue_low_jumps.gd`.
- **Hanging on a ledge: both soles on the wall**, the second one lower, so that it makes sense (Dawid 2026-12-22, on looking round). Left to Claude: this is the one hang pose, so the grab, the climb, the jump off and the attack out of the hang join it too. The head moves only a little when he looks round (Dawid 2026-12-22).
- **Entrance** (#231, Dawid 2026-12-22): no. 1 of four, he comes down with a bolt onto the point (`intro_01_piorun`). **Taunt**: only the one with the point driven into the ground, and he has to lean on the spear; no. 1 of two, his back on the shaft, arms folded (`taunt_01_oparty_plecami`). **Victory**: the first four were weak, only the one on the spear was a little interesting; of four stronger ones he picked no. 3, out of the sky with a bolt, standing on the end of the spear, spikes on both sides (`victory_03_z_nieba`). With that every basic move of blue has a pick; left to choose are the 4 skills and the ult. `tools/variants/blue_presence.gd`.
- **The variants he turned down leave the repository** (Dawid 2026-12-22): only the picks ([ANIMATION_STATUS.md](ANIMATION_STATUS.md#blues-picks)) and all skills and ults stay; the rest is kept as a zip outside the repository.
- Previews carry the name of the move at the top (Dawid 2026-12-22).
- Left to Claude: the dash and the dodge (ground and air) are fast and have whole turns, ten each, both sides. A dash has no attack and no turn at its end, as in red's rule.
- Left to Claude: the running attacks and the blows from above the head are made again in the manner of the picked attacks, ten light and ten heavy each, both sides (Dawid asked for the rest of the animations without naming an order). A light running attack ends in the next stride, so he runs on; a heavy one brakes into the guard.
- Left to Claude: the heavy air attacks build on those turns, arcs, spinning spears and rolls, ten per direction, both sides. A bolt that strikes in the air comes from the sky and ends at the spear's point (new effect *Bolt onto a point*), because the clip doesn't know where the ground is.
- Left to Claude: the light air attacks follow the picked ground ones (butt end and blade taking turns, knees driven into the blow, whole turns), ten in each of the five air directions, both sides. The clip stays at one height and has no ice on the ground, because the game decides how high he is.
- Left to Claude: the attacks facing left are clips of their own (`<id>_lewo`, the body turned round, the spear behind it), so each can be polished on its own; most light ones take about half a second.
- Part of the approved storyboards: his elements are **ice and lightning**, no fire (his old water theme waits until the water effect is finished); ults are one continuous stage action, cutscenes come later for the ones Dawid picks.

## 2026-12-21: back to the original stickman, Simple workspace (#228)
- **The plugin got too hard to use** (Dawid 2026-12-21 00:53: "the first version was easy, the more we added the less I know what's going on"). A **very simple animation mode** comes first: the Simple workspace, the first tab ([STICK_MODEL.md](STICK_MODEL.md)). Everything else stays as the advanced workspaces.
- **The original v44 stickman is the default model** ("the stickman from the original was better than what we have now"), so the prototype's animations move over **1:1**; the 3D body stays only as an option. **2D and 3D:** the side view is v44, every point has depth, so a leg can be posed from a better angle and the weapon foreshortens by turning in 3D, without another sprite (Dawid 01:06, confirmed 01:11).
- **Back to the old way of baking characters** (Dawid 00:59): the stick model bakes as v44 drew it.
- **Red's animations are moved again, 1:1, without effects** (01:00); effects are added on top. The existing modules (weapon grip, size, contacts, timing, events...) must work on the stick model too; they follow in later PRs.
- **The camera follows the character** in the Simple workspace (on by default, can be pinned).
- Left to Claude (Dawid took Claude's proposals): what Simple shows, auto key, inbetweens by turning bones, `animations/legacy_2d/red/` for the import, the 3D imports of #226 kept, same game format for the bake, the Pose workspace untouched (another chat's area).

## 2026-12-21: red's v44 animations are imported (#226)
- **Red's prototype clips are brought into the plugin as starting points** (Dawid 2026-12-21 01:20: "port the animations from the original Stickframe, I'll polish them later in the current Stickframe"). This replaces "the v45 clip list is not a backlog" and "v45 clips are references only" for red: every one of the 98 v44 clips is imported. Dawid checks them and saves the finished ones as ready.
- **Where:** a separate animations folder: imports land in `animations/legacy_import/red/`, finished clips go to `animations/ready/` (Dawid 01:26).
- **What carries over:** body, sword, facing, travel, timing, markers, walls; **not** effects. Proportions differ from v44 (red's 3D body), so the importer adapts as well as it can and the automatic systems plus Dawid's own posing do the rest. Fitted to the plugin's timeline: one key per v44 frame, held for that frame's v44 time (60 drawings/s, since v44 frames are often 12-25 ms). How: [legacy/V45.md](legacy/V45.md) §10.

## 2026-12-21: lightning ported to Godot (#213)
- **Effects made in Blender are ported to Godot as real Stickframe effects with live settings** (Dawid 2026-12-21 00:26: "I want to choose the direction etc. in Stickframe"; this replaces the 2026-12-20 23:03 choice of importing rendered frames). ChatGPT may make the look in Blender; the port lives in `core/fx` like every other effect.
- **Lightning is ChatGPT's `Fulgur_Soft` ported** (`SFLightningSim`, `SFLightningSettings`): direction (lean and depth), colour presets or custom, size, timing, fan, branches, extras; HDR glow rendered in its own viewport, flat bands at bake. Dawid: "dobra jest ok".

## 2026-12-20: effects are made by ChatGPT
- **From now on every visual effect is made by ChatGPT** (Dawid 2026-12-20 23:53, after ChatGPT's first lightning attempt `Fulgur_Soft` beat Claude's eight rounds). Claude writes every requirement into the GitHub issues and the briefs in [fx/](fx/README.md) and gives Dawid a short prompt per issue. Everything about an effect must be described exactly in its issue and brief.
- **Lightning:** Claude's version is scrapped; ChatGPT's `Fulgur_Soft` is the base ([fx/lightning.md](fx/lightning.md)).
- ~~**Effects reach the plugin as Blender renders** (Dawid 2026-12-20 23:03, option A): ChatGPT delivers a `.blend` plus a render script; Stickframe imports the rendered frames, starts them from an `fx` event and quantises them into flat bands at bake ([fx/pipeline.md](fx/pipeline.md), #213). Effects are not re-implemented in GDScript.~~ Replaced on 2026-12-21: ported to Godot.

## 2026-12-20: ult cutscenes on a green screen (#38)
- **The cutscene is pre-rendered with a transparent background** (Dawid 2026-12-20 20:52: "best would be a green screen, and the game renders it onto the map you're on"). The game draws the frames over the current map; the render stores each frame's camera so the game camera shows the map from the same place ([ULTS.md](ULTS.md#1-strategy-hybrid-dawid-2026-12-20)).

## 2026-12-20: ult strategy, hip abduction, test characters (#39, #75, #165)
- **Ults are hybrid: the fight stays on the stage, a cutscene is cut into the action** (Dawid 2026-12-20 20:23, #39). Example: red hits the opponent with a powerful attack and the opponent flies up in game; then a cutscene: red jumping up seen close, then from above over the opponent while he charges the sword and strikes down; the cutscene ends and the game shows red falling and hitting the ground. Gameplay before and after the cutscene is the real game (real map, real opponent); the cutscene hands back to play at its end positions ([ULTS.md](ULTS.md#1-strategy-hybrid-dawid-2026-12-20)).
- **Hip abduction limit raised from 100° to 120°** (Dawid 2026-12-20: not tested yet; lower it again if it looks wrong).
- **Red, blue, purple and green are only test characters for Stickframe.** They belong to The Destroyers; Stickframe's default is a single grey stickman. So no rest poses or idles for blue, purple and green in Stickframe (#75 rescoped to red, the test character that already has one).
- **Other model kinds (#165-#170) wait until the very end.**

## 2026-12-20: ice redone (#208)
- From Dawid's answers and 18 prototype rounds: everything real 3D, then shading, then the bake; flat bands (6 shades + glint + outline), no dither. Crystals are faceted anime-like blades, bigger than the character, irregular, leaning forward. Breaking is physical: 3D models split into pieces, a small scratch first then a sudden spread, starting from the bottom; pieces fall or are shoved sideways; melt stays as an option. Cold surroundings (mist, frost, powder, glints); the ground clears soon. Cyan is the default palette, with presets and custom colours. Rhythm continuous or stepped.
- Six attacks: wave, crown, wall, ice rain, charged lance, barrage. The lance: charges high above the head (5 s in the test, a setting), assembles from pieces in two layers round a core while spinning up, frost gathers in front and flows back in a spiral narrowing behind (variant 4 "for now, to be improved later"), then a boom, a far fast flight and a shattering impact with big momentum; it spawns no new crystals.
- Left to Claude: CPU rasteriser (deterministic, no GPU, same baker interface as the other effects) instead of the prototype's GPU renderer; camera shake on the lance's impact is left to the game.

## 2026-12-20: effects queue
- **Order:** sparks, ice, then lightning, plasma, other magic, weapon coatings; also water and air (wind, whirlwinds). Claude makes basic variants on its own first; Dawid gives feedback and sends references when something is off. A list of ability ideas for the characters is wanted too.

## 2026-12-20: spark method (#202)
- Dawid confirmed that clashing blades throw sparks two ways; from his Blender reference: a second spray on clashes (on by default, 40 %), an optional bounce off a struck surface, and cooling with distance as well as age. "We're close, those look a bit better": the method matters more than the count.

## 2026-12-20: spark direction (#200)
- Dawid: sparks look fine, but their direction must follow the striking blade, not be random, and the burst must grow out of nothing instead of a cross. Agreed (his answers 2, 3, 4 "spoko"): impact and scrape modes; a small ragged glow instead of the star (star kept as an option, off); streaks start as a dot and stretch; long streaks mixed with short dots, falling a little. Aim comes from the anchor point's motion in the bake.
- Dawid: the first takes on ice, water and wind (#182, #184, #186) are wrong; each is redone from scratch, one by one, starting from his references.

## 2026-12-20: air and wind (#186)
- Left to Claude: wind is seeded speed-line streaks on closed-form 3D paths, one pixel wide by default, in near/middle/far flat colours, plus optional two-tone dust from the ground; CPU and deterministic. Shapes: gust (wind blade), tornado (whirlwind), ring (shockwave); colour presets wind, storm, nature, dark, or custom. Behind the character by default. Dawid gives feedback on the variants later.

## 2026-12-20: water (#184)
- Left to Claude: water is seeded 3D drops (gravity, drag, splash on the ground) drawn as one smooth metaball surface at art resolution in flat colours (shade, body, light, highlight, foam, outline), CPU and deterministic. Shapes: stream, geyser, wave, splash, orb; colour presets water, sea, clear, poison, or custom. Behind the character by default. Dawid gives feedback on the variants later.

## 2026-12-20: ice (#182)
- ~~Left to Claude: ice is real 3D geometry (seeded pointed prisms) rasterised on the CPU into flat facet colours with a glint and an outline, so it is deterministic and needs no GPU. Layouts: spike wave, cluster, ring (prison); endings: shatter or melt; colour presets ice, frost, deep, dark ice, or custom. Behind the character by default.~~ Replaced by #208.

## 2026-12-20: 3D explosion (#174)
- **The explosion is a 3D fluid simulation on the GPU**, the look Dawid picked after five rounds of prototypes (round R4): two bursts of fast particles from an emitter carry velocity, heat and fuel into the gas (which gives the mushroom), the fuel burns for about 6 s, soot wraps the fire and stays as smoke. The 2D grid explosion of #34 is removed ("it was terrible").
- **Not every explosion goes up:** the emitter's shape (disc or sphere), tilt and offset are settings, so a blast can go sideways or all around.
- **Fire colour is free:** natural flame presets (red-orange, yellow, white, blue, green, violet; hotter ones glow brighter) or fully custom colours. The same freedom will apply to lightning and the other effects.
- **Flat bands:** the volume is shaded into 8 fire colours and 3 smoke colours, no dithering, drawn on twos (docs/STYLE.md).
- **The character pushes the gas:** its side silhouette pushes with its own speed over the whole depth, on by default with a strength setting.
- **Cheap preview, full bake:** a coarse grid for checking (`SFBakeProfile.draft_effects`), the full grid in the bake (about 20 s for an 8 s explosion on an RX 9070 XT).
- **GPU only:** the simulation needs the Forward+ or Mobile renderer; there is no CPU fallback. Only the editor needs it; the game gets sprites.
- **Sparks are a separate optional module** (#180): they fit e.g. two swords clashing, but not an explosion in large numbers. Left to Claude: CPU streaks in 4 flat colours with colour presets, a flash at the point, in front of the character by default, on ones.
- **Live flames in the game (reacting to the other player) are postponed**; Stickframe first. Idea for later: an extra layer under the main animation.

## 2026-12-20: other model kinds (#170), later
- **Later, other models than the stickman:** Dawid wants to animate other kinds of models too, e.g. stylised drawn characters ([reference turnaround](references/models/stylized_turnaround_02.png)), baked in their own look instead of the pixelated bake, with the editor UI rebuilt for several models. Planned as epic [#170](https://github.com/dawidseipold/stickframe/issues/170) (Stage 10), not started; the model kind is decided first (#165). The stickman's pixel look stays as it is.

## 2026-12-20: impact frames (#33), shader studio (#143)
- **The game asks, Stickframe answers:** the game passes what it knows about a hit (combo, damage, strong attack, velocity, distance, force) and Stickframe generates the impact frames from it: more or fewer, more or less aggressive, different every hit. Hitstop and screen shake are suggested by Stickframe and decided by the game.
- **Shader studio later:** after #115, our own FX shaders built from the approved ones, in a studio next to the weapon creator (#143).
- Left to Claude: impact frames are drawn live in the game (they cover the screen and depend on the hit), not baked; an `impact` event only carries strength and preset; default bands light 0-1 frames, medium 2-3, heavy 4-6 with a flash first.

## 2026-12-20: smooth inbetweens and live rendering (#138, #26)
- **Smooth inbetween frames are a player's choice:** the bake can fill the gaps between drawings with the smooth motion (e.g. 120/s); the game lets each player pick stepped (anime timing, default) or smooth. They are baked into their own sheet so the game loads them only when needed.
- **Smears stay on the smooth frames** (important for the style); they show on the same fast motion as on the stepped drawings. Fire stays too.
- **Live rendering (#26) is postponed:** the inbetweens cover the frame rates and hit reactions are separate baked animations. It comes back only for a real ragdoll, when the game is ported onto Stickframe. If it does: a live fighter plays a clip on a tick (same sampler as the bake) or takes bones set from outside (ragdoll); camera, palette and scale come from the character's bake profile; a test compares bake and live frames pixel for pixel; Dawid checks 60 fps on his PC.
- Left to Claude: smooth frames keep the stepped origin of their tick (shared root motion), 0 = off by default in the bake profile, the game reads them in a later small PR.

## 2026-12-20: integration with The Destroyers (#31)
- **Stickframe is installed in the game as a plugin** (`addons/stickframe`), not copied in as loose code.
- **Red, blue, purple and green are the game's characters.** They are in Stickframe only for testing animations on different bodies and will be removed; Stickframe's base character is the grey stickman. Animations of the game's characters live in the game project.
- **The game will be ported onto Stickframe later.** Its current mechanics were written to test gameplay; nobody should write game code for Stickframe before the API settles. For now the game gets only a dev preview of baked moves.
- **Frame rates:** the game runs at 30, 60 or 120 fps with gameplay on 60 ticks. Moves keep their stepped 24 fps timing; the bake will optionally add smooth inbetween frames (e.g. 120/s) the game may use or not ([#138](https://github.com/dawidseipold/stickframe/issues/138)). No frames are drawn live.
- Left to Claude: the MoveData mapping ([DATA_FORMATS.md](DATA_FORMATS.md#mapping-to-the-destroyers)).

## 2026-12-19: debug view (#30)
- **Runtime only for now:** the frame data overlay works in the game and over baked previews; the Pose workspace doesn't show it yet (that area belongs to the other line of work).

## 2026-12-19: sprite bake (#25)
- **The game decides when animations play; Stickframe says when things happen inside them.** Damage, hitstun, knockback, hitboxes and hurtboxes stay in the game (`MoveData` / `HitboxData`); hits and damage reactions are separate animations the game's logic starts. The bake writes no boxes. Removing the damage/hitbox event types is [#123](https://github.com/dawidseipold/stickframe/issues/123): `hitbox`, `hurtbox_override`, `launch`, `status` and `move` are gone (Dawid 2026-12-20: a visual fire stays baked through `fx`/`smear`, `status` was only the game mechanic); old events are reported and skipped; `SFGameAnimation.boxes` is gone. Stickframe may later build dynamic combos (transitions between one hit or combo and the next).
- **Everything seen on screen goes into the drawing:** body, weapon, smears, fire; they are part of the animation on the sprite.
- **The game's camera angle is set at bake time** (`SFBakeProfile` yaw and pitch); the default is straight from the side, horizon level, at the approved 39.1 px/m.
- **Bake from the approved pixel look (#23) without an outline** while #24 is open; the per-camera pixel scale comes with #24.
- Left to Claude (Dawid: "as you think"): drawings cropped tight and packed into one sheet per move with both facings, identical pictures stored once; root motion only when the point between the feet moves; output `res://baked/<character>/<clip>.png` + `.tres` from a Bake button and a headless script. Weapon points are taken from the weapon's own points (tip, grips, sweet spot), stretch included.

## 2026-12-19: automatic walk, run and jump (#105)
- **Key the start and the goal, the editor fills the way:** a library of walk/run/jump cycles per character, picked and blended by the speed the keys ask for, steps fitted so the last one lands on the goal key ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md#locomotion-walk-run-jump-between-keys)).
- **Presets for every character first**, hand-made cycles later if needed. Red and blue are real characters of The Destroyers; they are made here because testing is easier, and move to the game repo later.
- **Walk/run thresholds automatic** from the leg (Froude number).
- **Too much time for the distance: the animator chooses** (slower walk, walk then stand, stand then walk). **Too little: anime cheat** plus a warning.
- **Arms depend on the character and the move:** a hand holding something doesn't swing.
- **Jump vs step up is computed from the body** (height, leg length, strength, balance), not a fixed height.
- **Editor only** for now; the game may take its physics from Stickframe later.
- Left to tests (Claude's first choice): the result is a proposal that becomes ordinary keys; cadence from real gravity, game gravity only in flights.
- Warnings (forces, balance, flight) should live in one readable place with links to frames and keys ([#106](https://github.com/dawidseipold/stickframe/issues/106)).

## 2026-12-19: editor layout (#6)
- **Layout from the approved mockup:** top bar with Pose/Weapon and the tools, library on the left, inspector on the right, timeline under them across the full width ([EDITOR_UI.md](EDITOR_UI.md#layout-main-screen)). Panels are docked, not floating. Dark theme stays.
- **Library = Clips and Poses as flat lists**, each item tagged with its character; no per-character folders, because characters will be made from scratch. A new clip or pose gets the character on the stage, and it can be changed later.
- **Less text, more icons**, tooltips kept for every control; bigger padding and spacing; rare timeline actions in dropdowns.
- **Ultrawide uses the space:** wider panels, and Forces becomes a column of its own next to the inspector.

## 2026-12-19: effects (smears, impact frames, auras)
- **Nothing from v44/v45 is ported 1:1.** Its fire and aura shaders were ugly. Every effect is written anew as Godot shaders, made to look like hand-drawn 2D animation, through many quick iterations.
- **Body smears and weapon trails are separate systems.** A body smear distorts the body itself into wind streaks (as v44 did); a weapon trail is computed from the item's motion (velocity) and comes in many kinds.
- **Each power gets its own trail shader:** white wind streaks for plain steel, fire for a fire weapon, dripping poison (falls off the weapon like water), and more later. The look differs per power; the system is shared.
- **Hand control over smears:** reference is Lez's smear rig (a thin mesh on bones following the weapon with growing influence, reshaped by hand): automatic trails must stay editable per frame.
- **Weapon and body powers are a Stickframe feature, not a character rule:** any character can carry a power in its weapon and its body (e.g. a fire spell that makes the sword burn and glow hot). Red's fire is one use of it. Heat is a look in Stickframe with a `heat` value the game can read.
- **Weapon smear shape (hard rules, Dawid 2026-12-19 after many wrong tries; follow his drawing, never guess):**
  - At the blade the smear covers the **whole blade, hilt to tip, exactly at the blade's height**: nothing above the tip, nothing starting mid-blade.
  - Each point of the blade trails **longer the nearer it is to the tip** (the tip moves fastest and carries the mass): the hilt side ends soon behind the blade, the tip side runs on and curves with the swing. Not a fan of equal width, not a narrow crescent at the tip only. References: Lez's smear rig, the knight `17-Sword_Attacks` smear frames, the Rigmatik sword trail asset.
  - A smear **exists only on the drawings of a fast move**: it spans from the previous pose to the current one and disappears with that drawing. No lingering, drifting or fading-away animation.
  - A weapon smear comes **only from the swing** (motion relative to the character). When the whole character travels with a still weapon, the weapon gets the same streaks as the body. No dust or smoke on the legs: nothing goofy or cartoony.
  - Broken, brush-like ends (not one flat colour) are liked.
- **Body smear = the v44 streaks** (short pixel streaks behind the trailing edge of the silhouette). The light-pass stretch ("lava") and nearest-segment streaks were rejected.
- **Fire is simulated, not drawn as stripes:** real fire on the blade (flames born on the blade, mostly at the tip, rising, swirling, cooling), turned into pixel fire only at the end. A swing leaves a dense burning band hugging the blade's path that breaks into embers; at rest the blade only licks. A heated blade has a dark core and a red-orange rim. References: Dawid's Kling clips of red with the fire sword.
- **Impact frames** follow [animation/IMPACT_FRAMES.md](animation/IMPACT_FRAMES.md). Automatic force bands get starting values from Claude, editable; hitstop and shake come with them.

## 2026-12-19: stretchable weapon parts (#94)
- **Weapons have stretch zones** (Dawid 2026-12-19, 03:18 Warsaw): the weapon creator marks the parts that may change length (e.g. a sword's handle). A similar weapon with a longer or shorter handle is the same weapon with another length, not a new drawing (blue's longer spear).
- Only the zone stretches; the drawing outside it keeps its shape and moves with it, away from the hand (tips, edges, grip zone, sweet spot follow). Limits (shortest/longest) per zone, set in the creator.
- Same material density: a longer weapon is heavier; mass, centre of mass, inertia and sweet spot are recomputed. A set total weight scales with the volume.
- Lengths per character (loadout) and per key (special attacks stretch a blade for the visual effect), blended between keys. The game gets baked frames; nothing stretches at runtime in the game itself.

## 2026-12-18: anticipatory stance
- **People set their feet before a load in front:** lifting with the right arm, the left foot goes forward first, the right shoulder turns back and the free left arm swings back as a counterweight. The stabiliser does this from the physics (extra ankle effort over a threshold, set per character through its strength), not as a fixed style rule: it starts the run from that stance and proposes the step to the animator ([PHYSICS.md §4](PHYSICS.md#4-automatic-stabilisation-dawid-2026-12-15)). A step taken mid-move waits for a better step planner.

## 2026-12-18: physics on the MakeHuman bodies (#87)
- **Physics runs on the characters' MakeHuman bodies** (Dawid 2026-12-18, 19:06 and 21:4x): previews on the old generic body hide the real effect of a change. The prototype builds its MuJoCo model from `core/model/bodies` (real proportions and masses), and its previews are played on the skinned body and drawn in the game's pixel look, not the old stick renderer.

## 2026-12-18: rest pose, muscle tone and endurance (asked 2026-12-15, #75)
- **Every character has a rest pose** the balance controller returns to (after a get-up, after a hit) and can hold indefinitely ([PHYSICS.md §4.1](PHYSICS.md#41-rest-pose-tone-and-endurance-75)). Relaxed: knees slightly bent, never locked or deeply bent; arms and wrists slightly bent and loose, never hyperextended or tense.
- **Per-body-part stiffness and endurance:** the neck holds the head 24/7 (strong, stiff); arms can't hold a load like that. Endurance is measured, not guessed: joint-specific muscle fatigue (Frey-Law et al. 2012).
- Red's rest pose is his idle hold: the sword lies on his right shoulder, so the shoulder carries it, not the wrist.
- ~~**Blue, purple and green** (Dawid 2026-12-18 19:03): their rest pose is a relaxed version of the idle Dawid picks for them, like red's.~~ Dropped 2026-12-20: they are only test characters; Stickframe's default is a grey stickman.

## 2026-12-18: asymmetric wrist
- **The wrist is stronger towards the little finger:** lifting the blade's tip (radial, towards the thumb) 15 N·m, pushing it down (ulnar) 27 N·m, real-human base before the strength multiplier ([PHYSICS_REFERENCES.md §5](PHYSICS_REFERENCES.md#5-suggested-tuningjson-values)). Holding the blade up stays as hard as before; chops and braking a swing get stronger. Sideways stays 15.

## 2026-12-18: the pixel look (red approved)
- **The pixel look replaces "3 tone bands":** light fixed to the character (front, above, a little from his right), 8 colour steps of the character's ramp, the "less light" curve, no outlines and no third light tone; 1× v45 pixels (39.1 px per metre); edges as clean stair steps from a 4× render. Approved on red in the look rounds; implemented in `core/render/` (#23), see [RENDERING.md](RENDERING.md).

## 2026-12-18: weapon types and the roster weapons
- **Weapon types:** a type is a template, each weapon is its own resource balanced on its own. Priority: the four roster weapons now, other normal weapons (swords, daggers, axes, maces, shields) next; chains and whips, bows and held magic weapons (staffs, wands, fans) later. Bare-hand magic is an attack kind, not a weapon ([CHARACTER_MODEL.md](CHARACTER_MODEL.md#weapon-types-dawid-2026-12-18)).
- **Weapons never leave the hand:** no sheathing, no switching, no disarm or throw. The holding pose is the idle. A broken poise makes the fighter fall; the weapon stays in the hand.
- **Balance:** physics gives the base damage and knockback, plus a manual multiplier per weapon.
- **Roster weapons:** blue: all-metal spear, about 1.1 x his height, blade on one end, two-handed, 6-8 kg, "leaf" shape. Purple: huge hammer, always two-handed, about 50 kg (he weighs about 180 kg himself; may be lowered after tests), "blacksmith" shape. Green: two "claw" blades along the forearms, standing off the arm, past the elbow and past the knuckles.
- **Readable at game scale:** a 1 px weapon part can't be seen; shafts at least 2 px, blades stand off the body, interesting outlines.
- **Hands are stumps:** no fingers; the hand is a rounded stump continuing the forearm at the same thickness (no narrowing).
- **Free grip:** a weapon can be turned in the hand (from the side, from behind, from the front, reversed) and slid along a **grip zone** marked on each weapon; the second hand uses the same zone. Green's claws stay fixed to the forearms.
- **Green's blades (update, 2026-12-18 22:14):** the claw is dropped. Green has a **tonfa blade** on each forearm: a round sleeve and one long straight blade on the little-finger side, from behind the elbow to just past the fist. "Blades on both sides" had meant a cover for the inner side of the fist; after seeing it, Dawid chose no inner part.
- **Posing happens in the Godot plugin, not in a browser tool:** 2D posing like Pivot (side, front, back), 3D only for refinement, pins, reference photo, balance helpers ([#12](https://github.com/dawidseipold/stickframe/issues/12), [#42](https://github.com/dawidseipold/stickframe/issues/42), [#19](https://github.com/dawidseipold/stickframe/issues/19), [#20](https://github.com/dawidseipold/stickframe/issues/20)).

## 2026-12-15: stickman generator (answers on PR #63)
- **Red's generated look is right** (big round head, solid block torso, thick limbs).
- **Eyes only in close-ups:** from a distance no character has eyes; up close red's eyes are **black**. Other characters' eye colours are not decided.
- **Blue, purple and green presets:** Dawid tunes them himself in the generator.

## 2026-12-15: superhuman stickmen (answer on PR #61)
- **Weapons keep their real mass; the fighters are stronger than humans.** Red's sword stays 5 kg and hits like 5 kg (big knockback, a hit can send a fighter across half the map), but the stickmen's muscles are stronger, so they wield it the way a person wields about 1.5 kg. Strength is a **per-character multiplier** over a real-human base table; it changes how each character handles a weapon. Goal: epic, dynamic gameplay ([PHYSICS_REFERENCES.md §5](PHYSICS_REFERENCES.md#5-suggested-tuningjson-values)).

## 2026-12-15: physics feel (feedback on the physics previews)
- **Weapons define how they may be held:** the grip (thumb side towards the blade, little finger towards the pommel for a sword), the wrist range around it and the allowed grip combinations. A sword is never held from underneath ([CHARACTER_MODEL.md](CHARACTER_MODEL.md#weapon-creator-proposal)).
- **Getting up uses a wide stance:** people spread their feet to find balance, even with the sword in front as a counterweight.
- **Game gravity is about 1.8× real**, so falls and jumps don't look like slow motion. Muscle strengths are scaled by the same factor, so the effort a pose needs stays what it would be in real life (to be checked against Dawid's recordings).
- **Wobble after a hit lives in the wrist:** one long follow-through, then a few progressively shorter swings. Never a fast spring.
- **In a fall the sword lies flat** on the ground; the weak wrist can't hold it up.
- **Getting up is natural, using the hands and elbows,** not only the abs (no sit-up straight to standing).
- **Characters are generic for now;** red comes later. ~~Dawid will provide dumbbell recordings later for tuning strength and wobble.~~ Tuning uses measured data instead ([PHYSICS_REFERENCES.md](PHYSICS_REFERENCES.md)).

## 2026-12-15: focus on general animation tooling and weapons
- **Blocks follow the same direction rule as attacks:** 3 ground animations for 5 directions, 5 air animations for 8 directions, the left side is the same animation seen from the other side.
- **Weapon shape: a drawn flat outline with a thickness.** No 3D mesh import; the result is 2D anyway.
- **Weapon weight is set in the creator, including the mass distribution** (e.g. a sword heavier at the tip so it hits harder); the physics uses it.
- **Every weapon gets its own animations.** No sharing animations between weapons of one kind: weight and length differ, and each character has its own personality.
- **Red's ground overhead has its own input (down + attack),** not one of the 5 standing directions.
- **Red is a later character.** Work now goes into general animation tooling, not red's move set.
- **Weapon types and a weapon creator** (requested): draw the weapon's shape, set its properties (one-handed, two-handed, ...); each hand has its own weapon slot, so a character can carry two weapons, like attaching an item to a hand in v44. Design in [CHARACTER_MODEL.md](CHARACTER_MODEL.md#weapon-creator-proposal).

## 2026-12-15: review of red's attack storyboards
- **Physics engines: hybrid.** Authoring physics (muscle strength, stabilisation, motion inference, editor ragdoll) uses **MuJoCo** inside the Godot editor through a GDExtension; the game's live ragdoll and hit reactions use Godot's built-in **Jolt**. Masses and strengths are tuned to match in both. The editor stays a Godot plugin, not a browser app (Dawid chose this over a web editor). MuJoCo is editor-only, so the runtime part never needs it. Prototypes of the model (Python + MuJoCo / pymunk) live outside the repo for now.
- **Left and right are the same animation.** Facing left, the 3D character is turned 180° and performs exactly the same animation, seen from the other side; it is not a mirrored sprite and not a second authored clip. The only thing to check on the left side is draw order: which side the sword is on when it passes the head or a limb (red's sword is in the right hand, so facing left it is on the far side). Both sides are still baked.
- **No attacks to the back.** Directions are absolute (screen) directions; the fighter turns to face the side he attacks. So the **air** has **5 animations** for 8 directions (side, up-side, down-side, up, down) and the **ground** has **3 animations** for 5 directions (side, up-side, up). Each in light and heavy.
- **Weapons have real weight, mostly at the tip.** Red's sword weighs about 5 kg with its centre of mass towards the tip; the further it is from the body, the bigger the load. From the shoulder, a swing lifts the sword up and forward and lets the heavy tip fall into the strike; it is never brought to the front and then back. The body must visibly react to the weight (feet, lean, balance); a strike that looks like the sword weighs 20 g is wrong. Red's overhead in the first storyboard struck too fast for the weight.
- **Muscle strength model** (requested): a skeleton whose muscles have a strength per joint (the shoulder is weak, the elbow side weaker still, hips and legs strong); load comes from mass × distance. Example: arm straight forward with the sword → a person steps one foot forward and leans; it is still heavy, because each muscle has a limit ([PHYSICS.md §2-3](PHYSICS.md#2-muscle-strength-dawid-2026-12-15)).
- **Automatic stabilisation** (requested): the character tries to balance and straighten itself automatically against that load ([PHYSICS.md §4](PHYSICS.md#4-automatic-stabilisation-dawid-2026-12-15)).
- **Accepted proposals:** an **effort map** (joints coloured by the share of their strength in use), a **swing time check** (warn when a strike is faster than strength and the weapon's inertia allow, with an explicit "anime cheat" override), **weapon momentum drives the follow-through** (a swung weapon keeps its angular momentum and pulls the body), a **strength factor per character** (purple stronger than green), and **Dawid's own reference recordings** (e.g. a dumbbell test) as ghost layers; he records them later, when we compare the simulation against reality.
- **Motion between keys from the storyboard** (requested): from two keys and a note about what happens between them, the tool works out the physical motion (e.g. crouched with a hand on the ground → in the air = a jump). A storyboard in the app is keys with a note on what happens until the next key; the note is the hint for the AI or the user ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md#storyboard-keys-and-motion-between-keys)).

## 2026-12-15: answers on the animation docs (PR #46), second round
- ~~**Directions: 8 in the air, 5 standing** (right, up-right, up, up-left, left). Up-right and up-left are the same move facing the other way, **but they are separate animations**: the character is a 3D model with an anatomical dominant hand, so facing left is the model turned around, not a mirrored sprite. Red's sword stays in the right hand; facing left it ends up behind the head and body (e.g. on the shoulder). Every left/right pair is checked on its own. (The v45 prototype had this but never enforced or checked it.)~~ Clarified the same day: one animation, seen from the other side; 5 air / 3 ground animations, see above.
- **Flash safety is best effort, not a hard limit.** The game shows an epilepsy warning at start. We stay within the standard where we reasonably can, but don't go absurd: no slowing impacts down or adding motion blur just to pass it. Impact frames may exceed it.
- **Impact frames:** take the new One Piece TV anime as the main reference for impact frames (interesting shapes); research many examples and document them with references ([animation/IMPACT_FRAMES.md](animation/IMPACT_FRAMES.md)).
- **Impact frame blocks approved as a direction** ("jest ok", "jest spoko"): the blocks rendered on red in [animation/IMPACT_FRAMES.md](animation/IMPACT_FRAMES.md), with more types welcome.
- **Double jump:** the character simply pushes off the air (it's a game). How depends on the character (e.g. blue pushes off with the spear, green kicks off with the legs). Explored later.

## 2026-12-15: answers on the animation docs (PR #46)
- ~~**Flash safety follows the broadcast standard.** The game should be as friendly as possible to photosensitive players: no more than 3 flashes in any one second (especially saturated red and strong light/dark contrast), short flashing sections, no large high-contrast stripes, swirls or concentric patterns. Written into the principles ([animation/PRINCIPLES.md §9](animation/PRINCIPLES.md#flash-safety-photosensitivity)).~~ Softened the same night to best effort, see above.
- **Attack speed depends on the animation and the character.** As a rule a light attack is faster (shorter startup) than a heavy one. No fixed ratio.
- **Red hangs from ledges by the left hand** (the free one); the sword stays in the right hand and, when he stands, rests on the right shoulder.
- **Red gets a ground overhead** (a strike over the head).
- **Other characters' weapon handling and who has a double jump** are decided later, when their animation sets are made.
- **The pattern docs are the base for all animations.** Light/heavy versions and per-move details are adjusted together as animations are added; the v44 clips don't need to be mapped to light/heavy now.

## 2026-12-15: direction for the real tool
- **Editor UI is native** (Godot main screen with a custom Theme). A browser UI is only reconsidered if the native one turns out annoying to use.
- **Ult strategy and backgrounds: discussed later.** Not blocking current work.
- **Yellow reference:** "Stickman Yellow Pixel Art" by sugiro-kimiami, https://sugiro-kimiami.itch.io/stickman-yellow-pixel-art (free asset).
- ~~**Faces:** eyes are plain black shapes, the mouth is a black shape; teeth are white, only when shown.~~ Superseded the same night:
- **Faces: eyes only, no mouth.** Eyes are flat shapes in one colour per character (white for some, another colour for others). Style references for the eyes (not for the stickman): glowing narrow slanted slits / crescents.
- **The browser prototype (v45) is frozen.** No more work on it. It stays as a reference for ideas, style and data; its clips are placeholders.
- **Stickframe becomes a Godot 4.8 plugin, written in GDScript**, used inside the game project. Reason: animations carry gameplay mechanics (a launching kick must fire the launch event, damage values, custom variables), so authoring inside the game avoids a second tool and an export step for logic.
- **3D in, 2D out.** Animations are authored on a 3D stickman in the plugin, then **baked into 2D pixel-art sprites** in the house style, together with a game animation whose timeline holds the scripted events.
- **Live too.** Some things are generated live in the game (ragdoll, hit reactions): the runtime also processes the 3D stickman live and renders it in the same style. Hybrid: sprites for repeatable actions, live rig where it must react.
- **Authoring = keyframes + timing.** The animator sets keyframes and places them on the timeline. Bezier/spacing curves generate inbetweens. Timing must be thought of in animation terms (holds on 1s/2s/3s, spacing 1/2, 1/4, 1/8), not raw milliseconds ("milliseconds are treacherous").
- **2D exaggeration on top of 3D:** per-frame deformation (longer neck on an uppercut, longer nose when hit, squash and stretch), smears, weapon effects, all controllable.
- **Physics in the authoring:** centre of mass, balance (swing a heavy sword back, a leg lifts to rebalance), item weights, physics strength as a percentage per moment so it is fun rather than fully realistic. **Ragdoll is required.**
- **Parametric character model** based on the red stickman: editable height, limb lengths, thickness, weight. Always the same look. Each character still gets its own animations (a fat character runs differently).
- **Camera director:** free-view camera, cameras on the timeline, follow, look-at, FOV, fisheye, film filters, shutter, pixelation per camera. Used for ults **and** some skills (e.g. a side zoom).
- **UI quality is a top requirement.** The v45 UI is hard to search and click. Godot UI must not make it worse.
- **Smart effects:** smears from acceleration (as in v45), impact frames added automatically from hit force (e.g. newtons) and also manually.
- **AI via MCP:** an AI can create keyframes from references and add inbetweens following documented best practices. The docs must contain the practices **with images** so an AI sees them every time.
- **Ults:** probably pre-rendered per character, because some shots can't be done live; the background is the problem (generic background, or per-map backgrounds chosen in advance). A hybrid (engine for shots touching the opponent, pre-rendered close-ups and FX) is possible. Not final, see [ULTS.md](ULTS.md).
- **Characters:** only red has animations (from v45, placeholders, to be replaced). An animation status table per character is kept ([ANIMATION_STATUS.md](ANIMATION_STATUS.md)). Green wields **two** knuckle-guard curved blades (a bit like Cyberpunk mantis blades); the v45 half-moons are dropped. Green is meant to be "cracked".
- ~~The v45 clip list is **not** a backlog to recreate.~~ Red's clips are imported as starting points (2026-12-21, #226).
- Solo project: teammates don't work on Stickframe. No onboarding docs.
- Yellow's original sprite sheets (the inspiration) are someone else's work under a free licence (link to be added to the credits); red is Dawid's. Sample frames may be committed as references.

## 2026-12-14
- Stickframe lives in its own repository (IP reasons), the game only references it.
- Impact = multi-frame anime sequence, not one flash. Effects are simulated and move every frame; presets that only scale read as static. Charge long, strike fast. 24 fps is not a rule.
- Red: sword in the right hand on the right shoulder; the left hand joins only for power moves; while turning, the sword stays behind the head.
