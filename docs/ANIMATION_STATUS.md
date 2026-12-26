# Animation status

Every animation slot of every character and where it stands. Update this file in the same PR that changes an animation.

| Mark | Meaning |
|---|---|
| 🔴 | Missing: not made yet. |
| 🟡 | Needs change: exists (e.g. v45 placeholder) but must be redone or fixed. |
| 🟢 | Done: approved by Dawid. |
| ⚪ | Not needed: this character doesn't have the move. |

Notes:
- Red has the browser-prototype clips. All 98 v44 clips are **imported into the plugin** as starting points (#226, `animations/legacy_import/red/<v44 name>.tres`); Dawid polishes them and saves the finished ones to `animations/ready/`. Until then they stay 🟡 ([legacy/V45.md](legacy/V45.md) §10).
- Blue: every basic slot has a pick in `animations/variants/blue/` (#231, [Blue's picks](#blues-picks)), each also as `_lewo`, facing left; it stays 🟡 until Dawid has polished it. The skills (10 or 11 variants each, 20 extra) and the 20 ults wait for his choice.
- Both characters' picks, joined by connections, can be played in the [playtest](../playtest/README.md) (#234): press F5 in this project.
- Purple and green: nothing exists yet. Which of their slots are ⚪ is decided when Dawid fills the roster sheet for them; until then every slot shows 🔴.
- The slot list follows the game's design: 5 standing directions served by 3 animations, 8 air directions served by 5 animations, light and heavy each; no back attacks. Facing left is the same animation seen from the other side (Dawid, 2026-12-15). Each row covers its light and heavy variant and both facings (e.g. "Up-forward" = up-right and up-left). If the game adds a slot, add a row.
- Phase breakdowns and per-character notes for each slot: [animation/patterns/](animation/patterns/README.md). Known issue in the placeholder `walkTurn` (v44 frame 13): the sword is drawn in front of the head, which red's turn rule forbids.
- Jumps and other state-driven moves are short reusable clips (start / rise loop / apex / fall loop / land), switched by the game's state machine.

| Slot | Red | Blue | Purple | Green | Notes (red) |
|---|---|---|---|---|---|
| **Locomotion** | | | | | |
| Idle / stance | 🟡 | 🟡 | 🔴 | 🔴 | v45 `idle`; Dawid took no. 5 `idle_05_na_barku`; every ground move starts and ends in it (#43) |
| Walk | 🟡 | 🟡 | 🔴 | 🔴 | v45 `walk`; Dawid took no. 6 `walk_06_na_karku` (#43) |
| Walk turn | 🟡 | 🟡 | 🔴 | 🔴 | v45 `walkTurn`; Dawid took no. 4 `walk_turn_04_zarzuca` (#43) |
| Run start | 🟡 | 🟡 | 🔴 | 🔴 | v45 `runStart`; Dawid took no. 10 `run_start_10_smuga` (#43) |
| Run | 🟡 | 🟡 | 🔴 | 🔴 | v45 `run`; Dawid took no. 8 `run_08_ramiona_w_tyl` (#43) |
| Run turn / brake | 🟡 | 🟡 | 🔴 | 🔴 | v45 `runTurn`; Dawid took no. 10 `run_turn_10_smuga` (#43) |
| Run stop | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 1 `run_stop_01_poslizg` (#43) |
| Ground dash | 🟡 | 🟡 | 🔴 | 🔴 | v45 `dash`; Dawid took no. 10 `dash_10_smuga` (#43) |
| Air dash | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 6 `air_dash_06_wybicie` (#43) |
| Crouch | 🟡 | 🟡 | 🔴 | 🔴 | v45 `crouch40`; Dawid took no. 3 `crouch_03_zaczajony` (#43) |
| Step back | 🟡 | 🟡 | 🔴 | 🔴 | v45 `misc402`; Dawid took no. 3 `step_back_03_odskok` (#43) |
| Ground dodge | 🟡 | 🟡 | 🔴 | 🔴 | v45 `misc403` (low dodge), short; Dawid took no. 8 `dodge_08_wybuch` (#43) |
| Air dodge | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 6 `air_dodge_06_smuga` (#43) |
| **Jumps** | | | | | |
| Jump up (start / rise / apex / fall / land) | 🟡 | 🟡 | 🔴 | 🔴 | v45 `jump`, split into state clips; Dawid took this old clip (#43) |
| Side jump | 🟡 | 🟡 | 🔴 | 🔴 | v45 `sideJump`; Dawid took this old clip (#43) |
| Walk jump | 🟡 | 🟡 | 🔴 | 🔴 | v45 `walkJump`; Dawid took this old clip, fitted to his walk: `jump_walk_01_stary` (#43) |
| Run jump | 🟡 | 🟡 | 🔴 | 🔴 | v45 `runJump`; Dawid took this old clip, fitted to his run: `jump_run_01_stary` (#43) |
| Double jump | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 7 `jump_double_07_sruba` (#43) |
| Fast fall | 🟡 | 🟡 | 🔴 | 🔴 | v45 `fastDrop`; Dawid took no. 2 `fast_fall_02_wbicie` (#43) |
| Landing light / heavy | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took light no. 1 `land_light_01_spokojnie`, heavy no. 3 `land_heavy_03_krater` (#43) |
| Drop through platform | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 1 `platform_drop_01_spokojnie` (#43) |
| **Wall and ledge** | | | | | |
| Walk / run up to wall | 🟡 | 🟡 | 🔴 | 🔴 | v45 `wallWalk`, `wallRun`; Dawid took no. 2 `wall_approach_02_dlon` and no. 3 `wall_run_in_03_bark`, without its explosion (#43) |
| Idle against wall | 🟡 | 🟡 | 🔴 | 🔴 | v45 `wallIdle`; Dawid took no. 2 `wall_idle_02_dlon` (#43) |
| Wall slide | 🟡 | ⚪ | 🔴 | 🔴 | v45 `wallSlide40`; Dawid took no. 2 `wall_slide_02_ostrze` (#43); blue stands on his spear stuck in the wall instead |
| Wall jump | ⚪ | 🟡 | 🔴 | 🔴 | red: no wall jump |
| Ledge hang | 🟡 | 🟡 | 🔴 | 🔴 | v45 `wallHang` (Z1); Dawid took this old hang (#43) |
| Ledge look (8 directions) | 🟡 | 🟡 | 🔴 | 🔴 | v45 `wallLook*` |
| Ledge climb | 🟡 | 🟡 | 🔴 | 🔴 | v45 `wallClimb` (W2); Dawid took no. 4 `ledge_climb_04_wybicie` (#43) |
| Ledge jump away | 🟡 | 🟡 | 🔴 | 🔴 | v45 J01–J10; candidates J03, J07, J10; Dawid took no. 10 `ledge_jump_10_smuga` (#43) |
| Ledge attack | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 8 `ledge_attack_08_smuga` (#43) |
| **Ground attacks (light + heavy each)** | | | | | |
| Forward | 🟡 | 🟡 | 🔴 | 🔴 | v45 `attack1` Wypad, `variant3` Przebicie (one clip each, no L/H split); light: `variants/red/attack_side_light_*`, eight new next to these two, Dawid took no. 4 `attack_side_light_04_obrot`; heavy: no. 7 `attack_side_heavy_07_szarza` (#43) |
| Up-forward | 🟡 | 🟡 | 🔴 | 🔴 | v45 `attack2` Podcięcie, `variant4` Skos; light: Dawid took no. 7 `attack_diag_light_07_kop`; heavy: no. 9 `attack_diag_heavy_09_fala` (#43) |
| Up | 🟡 | 🟡 | 🔴 | 🔴 | v45 `attack3` Wybicie, `variant5` Pion; light: Dawid took the old `attack3`; heavy: no. 8 `attack_up_heavy_08_smiglo` (#43) |
| Overhead | 🟡 | ⚪ | 🔴 | 🔴 | wanted for red (Dawid 2026-12-15); own input: down + attack; light no. 5 `attack_over_light_05_tupniecie`, heavy no. 6 `attack_over_heavy_06_wielkie_kolo` (#43) |
| Run attack | 🟡 | 🟡 | 🔴 | 🔴 | light no. 3 `attack_run_light_03_pchniecie`, heavy no. 5 `attack_run_heavy_05_szarza` (#43) |
| **Air attacks (light + heavy each)** | | | | | |
| Forward | 🟡 | 🟡 | 🔴 | 🔴 | v45 `air2`; light: the v44 clip; heavy: no. 5 `attack_air_side_heavy_05_dwa_salta` (#43) |
| Up | 🟡 | 🟡 | 🔴 | 🔴 | v45 `air1`; light: the v44 clip; heavy: no. 2 `attack_air_up_heavy_02_podrzut` (#43) |
| Down | 🟡 | 🟡 | 🔴 | 🔴 | v45 `air4`; light: no. 9 `attack_air_down_light_09_nurek`; heavy: the v44 clip (#43) |
| Down-forward | 🟡 | 🟡 | 🔴 | 🔴 | v45 `air3`; light: no. 5 `attack_air_diag_down_light_05_kop`; heavy: the v44 clip (#43) |
| Up-forward | 🟡 | 🟡 | 🔴 | 🔴 | v45 `air0`; light: the v44 clip; heavy: the v44 clip (#43) |
| **Block** | | | | | |
| Ground block (5 directions, 3 animations) | 🟡 | 🟡 | 🔴 | 🔴 | v45 `groundBlock*`; Dawid took no. 2 `block_<way>_02_twardy` (#43) |
| Air block (8 directions, 5 animations) | 🟡 | 🟡 | 🔴 | 🔴 | v45 `airBlock*`; Dawid took no. 2 `block_air_<way>_02_twardy` (#43) |
| **Reactions** | | | | | |
| Hit light / heavy (ground) | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took light no. 2 `hit_light_02_brzuch`, heavy no. 6 `hit_heavy_06_miecz_ciagnie` (#43) |
| Hit in air / hitstun | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 1 `hit_air_01_zgiety` (#43) |
| Poise break ground | 🟡 | 🟡 | 🔴 | 🔴 | v45 `groundBreak`; ragdoll in plugin; Dawid took no. 2 `guard_break_02_kolano`, the sword deeper in the ground (#43) |
| Poise break air | 🟡 | 🟡 | 🔴 | 🔴 | v45 `airBreak`; ragdoll in plugin; Dawid took no. 4 `guard_break_air_04_miecz_ciagnie` (#43) |
| Knockdown (ragdoll) | 🔴 | 🔴 | 🔴 | 🔴 | physics, see PHYSICS.md |
| Get up quick (poise left) | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 1 `get_up_01_sprezynka` (#43) |
| Get up slow (after ragdoll) | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 4 `get_up_slow_04_ogien` (#43) |
| Wall bounce | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 2 `wall_bounce_02_osuniecie` (#43) |
| KO | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 2 `knockout_02_kolana` (#43) |
| Fatigue / loss of balance | 🟡 | 🟡 | 🔴 | 🔴 | v45 `misc404`, `misc405`; Dawid took `tired_05_kolano` and `off_balance_02_do_tylu` (#43) |
| **Skills** | | | | | |
| Special 1 | 🟡 | 🟡 | 🔴 | 🔴 | v45 `skill1`; Dawid redesigns |
| Special 2 | 🟡 | 🟡 | 🔴 | 🔴 | v45 `skill2` S10; Dawid redesigns |
| Special 3 | 🟡 | 🟡 | 🔴 | 🔴 | v45 `skill3` + E-variants; Dawid redesigns |
| Ultimate | 🟡 | 🟡 | 🔴 | 🔴 | v45 U01–U10, Dec 2026 tests; all rejected as final |
| **Personality** | | | | | |
| Taunts (up to 4) | 🟡 | 🟡 | 🔴 | 🔴 | v45 `aura`…`aura4`; "come on" preferred; Dawid took no. 6 `taunt_06_chodz_tu` (#43) |
| Intro | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 4 `intro_04_wyrywa` (#43) |
| Victory | 🟡 | 🟡 | 🔴 | 🔴 | Dawid took no. 4 `victory_04_podrzut` (#43) |

## Blue's picks

What Dawid picked for blue (2026-12-22), accepted for now and to be polished by him in Stickframe. In `animations/variants/blue/`, each also as `<id>_lewo`, facing left. The 4 skills and the ult are not picked yet.

| Move | Clip |
|---|---|
| Standing | `idle_04_na_barku` |
| Shoulder to guard, back | `ready_04_krok`, `relax_04_krok` |
| Walk, turn | `walk_08_grozny`, `walk_turn_02_na_piecie` |
| Run: start, run, turn, stop | `run_start_02_blysk`, `run_02_nizej`, `run_turn_04_blysk`, `run_stop_01_poslizg` |
| Dash, air dash | `dash_02_blysk`, `air_dash_04_blysk` |
| Crouch, step back | `crouch_05_zaczajony`, `step_back_02_odskok` |
| Dodge, air dodge | `dodge_07_blysk`, `air_dodge_06_blysk` |
| Jumps: up, side, out of the walk, out of the run, second | `jump_up_04_blysk`, `jump_side_02_sus`, `jump_walk_02_dlugi_krok`, `jump_run_04_blysk`, `jump_double_03_sruba` |
| Fast fall, landings, platform | `fast_fall_08_dosiad`, `land_light_05_nisko`, `land_heavy_05_nisko`, `platform_drop_01_spokojnie` |
| At a wall: walk up, run in, stand | `wall_approach_02_dlon`, `wall_run_in_02_stopa`, `wall_idle_02_dlon` |
| On the spear in the wall, jump off | `wall_stand_02_oparty`, `wall_jump_03_sruba` |
| Ledge: grab, hang, looks, climb, jump, attack | `ledge_grab_01_reka`, `hang_01_spokojnie`, `hang_look_<direction>_01_glowa`, `ledge_climb_04_blysk`, `ledge_jump_04_blysk`, `ledge_attack_01_blysk` |
| Light attacks: ahead, diagonal, up, out of the run | `attack_side_light_05_mlynek`, `attack_diag_light_04_kolec`, `attack_up_light_08_kolano`, `attack_run_light_07c_kolo` |
| Heavy attacks: ahead, diagonal, up, out of the run | `attack_side_heavy_08_z_gory`, `attack_diag_heavy_09_kolec_i_kolano`, `attack_up_heavy_08_wir`, `attack_run_heavy_09f_las` |
| Light air attacks: ahead, up diagonal, up, down diagonal, down | `attack_air_side_light_04_wir`, `attack_air_diag_up_light_05_wir`, `attack_air_up_light_05_luk`, `attack_air_diag_down_light_10_smiglo`, `attack_air_down_light_05_salto` |
| Heavy air attacks, same order | `attack_air_side_heavy_01_wielki_wir`, `attack_air_diag_up_heavy_06_rozdarcie`, `attack_air_up_heavy_05_korona`, `attack_air_diag_down_heavy_07_grad`, `attack_air_down_heavy_02_grom` |
| Block, ground and air | `block_<way>_01_twardy`, `block_air_<way>_01_twardy` |
| Hits: light, heavy, air | `hit_light_01_glowa`, `hit_heavy_01_hamuje`, `hit_air_01_zgiety` |
| Guard break: ground, air | `guard_break_01_kolano`, `guard_break_air_01_kamien` |
| Getting up: quick, slow | `get_up_03_sprezynka`, `get_up_slow_02_reka` |
| Wall bounce, knockout | `wall_bounce_02_kolano`, `knockout_03_na_plecy` |
| Off balance, tired | `off_balance_02_do_tylu`, `tired_04_zwieszony` |
| Entrance, taunt, victory | `intro_01_piorun`, `taunt_01_oparty_plecami`, `victory_03_z_nieba` |

## Red's picks

What Dawid picked for red (2026-12-22 to 26, #43), out of pools with the v44 clips in them. In `animations/variants/red/`, each also as `<id>_lewo`, facing left, except the ones fitted from v44's own drawings (`attack_up_light_01_stary`, `jump_up_01_stary`, `jump_side_01_stary`); a name after "v44" is in `animations/legacy_2d/red/`. The skills and the ult are not picked.

| Move | Clip |
|---|---|
| Standing | `idle_05_na_barku` |
| Walk, turn | `walk_06_na_karku`, `walk_turn_04_zarzuca` |
| Run: start, run, turn, stop | `run_start_10_smuga`, `run_08_ramiona_w_tyl`, `run_turn_10_smuga`, `run_stop_01_poslizg` |
| Dash, air dash | `dash_10_smuga`, `air_dash_06_wybicie` |
| Crouch, step back | `crouch_03_zaczajony`, `step_back_03_odskok` |
| Dodge, air dodge | `dodge_08_wybuch`, `air_dodge_06_smuga` |
| Jumps: up, side, out of the walk, out of the run, second | `jump_up_01_stary`, `jump_side_01_stary`, `jump_walk_01_stary`, `jump_run_01_stary`, `jump_double_07_sruba` |
| Fast fall, landings, platform | `fast_fall_02_wbicie`, `land_light_01_spokojnie`, `land_heavy_03_krater`, `platform_drop_01_spokojnie` |
| At a wall: walk up, run in, stand, slide | `wall_approach_02_dlon`, `wall_run_in_03_bark`, `wall_idle_02_dlon`, `wall_slide_02_ostrze` |
| Ledge: hang, looks, climb, jump, attack | v44 `wallHang`, `wallLook*`, `wallBack*`, `ledge_climb_04_wybicie`, `ledge_jump_10_smuga`, `ledge_attack_08_smuga` |
| Light attacks: ahead, diagonal, up, overhead, out of the run | `attack_side_light_04_obrot`, `attack_diag_light_07_kop`, `attack_up_light_01_stary`, `attack_over_light_05_tupniecie`, `attack_run_light_03_pchniecie` |
| Heavy attacks, same order | `attack_side_heavy_07_szarza`, `attack_diag_heavy_09_fala`, `attack_up_heavy_08_smiglo`, `attack_over_heavy_06_wielkie_kolo`, `attack_run_heavy_05_szarza` |
| Light air attacks: ahead, up diagonal, up, down diagonal, down | v44 `air2`, `air0`, `air1`, `attack_air_diag_down_light_05_kop`, `attack_air_down_light_09_nurek` |
| Heavy air attacks: ahead, up; up diagonal, down diagonal, down | `attack_air_side_heavy_05_dwa_salta`, `attack_air_up_heavy_02_podrzut`, v44 `air0`, `air3`, `air4` |
| Block, ground and air | `block_<way>_02_twardy`, `block_air_<way>_02_twardy` |
| Hits: light, heavy, air | `hit_light_02_brzuch`, `hit_heavy_06_miecz_ciagnie`, `hit_air_01_zgiety` |
| Guard break: ground, air | `guard_break_02_kolano`, `guard_break_air_04_miecz_ciagnie` |
| Getting up: quick, slow | `get_up_01_sprezynka`, `get_up_slow_04_ogien` |
| Wall bounce, knockout | `wall_bounce_02_osuniecie`, `knockout_02_kolana` |
| Off balance, tired | `off_balance_02_do_tylu`, `tired_05_kolano` |
| Entrance, taunt, victory | `intro_04_wyrywa`, `taunt_06_chodz_tu`, `victory_04_podrzut` |
