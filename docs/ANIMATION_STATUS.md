# Animation status

Every animation slot of every character and where it stands. Update this file in the same PR that changes an animation.

| Mark | Meaning |
|---|---|
| 🔴 | Missing: not made yet. |
| 🟡 | Needs change: exists (e.g. v45 placeholder) but must be redone or fixed. |
| 🟢 | Done: approved by Dawid. |
| ⚪ | Not needed: this character doesn't have the move. |

Notes:
- Only red has animations so far: the v45 browser-prototype clips. They are **placeholders** that will be replaced in the plugin, so all of them are 🟡. They are references, not a backlog to recreate ([legacy/V45.md](legacy/V45.md)).
- Blue, purple and green: nothing exists yet. Which of their slots are ⚪ is decided when Dawid fills the roster sheet for them; until then every slot shows 🔴.
- The slot list follows the game's design (directions: 5 standing, 8 in the air, light and heavy each; blocks 5 ground / 8 air; left and right are separate animations, not mirrors). Each row covers its light and heavy variant and both facings (e.g. "Up-forward" = up-right and up-left). If the game adds a slot, add a row.
- Phase breakdowns and per-character notes for each slot: [animation/patterns/](animation/patterns/README.md). Known issue in the placeholder `walkTurn` (v44 frame 13): the sword is drawn in front of the head, which red's turn rule forbids.
- Jumps and other state-driven moves are short reusable clips (start / rise loop / apex / fall loop / land), switched by the game's state machine.

| Slot | Red | Blue | Purple | Green | Notes (red) |
|---|---|---|---|---|---|
| **Locomotion** | | | | | |
| Idle / stance | 🟡 | 🔴 | 🔴 | 🔴 | v45 `idle` |
| Walk | 🟡 | 🔴 | 🔴 | 🔴 | v45 `walk` |
| Walk turn | 🟡 | 🔴 | 🔴 | 🔴 | v45 `walkTurn` |
| Run start | 🟡 | 🔴 | 🔴 | 🔴 | v45 `runStart` |
| Run | 🟡 | 🔴 | 🔴 | 🔴 | v45 `run` |
| Run turn / brake | 🟡 | 🔴 | 🔴 | 🔴 | v45 `runTurn` |
| Run stop | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Ground dash | 🟡 | 🔴 | 🔴 | 🔴 | v45 `dash` |
| Air dash | ⚪ | 🔴 | 🔴 | 🔴 | red has no air dash |
| Crouch | 🟡 | 🔴 | 🔴 | 🔴 | v45 `crouch40` |
| Step back | 🟡 | 🔴 | 🔴 | 🔴 | v45 `misc402` |
| Ground dodge | 🟡 | 🔴 | 🔴 | 🔴 | v45 `misc403` (low dodge), short |
| Air dodge | ⚪ | 🔴 | 🔴 | 🔴 | red: air block only |
| **Jumps** | | | | | |
| Jump up (start / rise / apex / fall / land) | 🟡 | 🔴 | 🔴 | 🔴 | v45 `jump`; split into state clips |
| Side jump | 🟡 | 🔴 | 🔴 | 🔴 | v45 `sideJump` |
| Walk jump | 🟡 | 🔴 | 🔴 | 🔴 | v45 `walkJump` |
| Run jump | 🟡 | 🔴 | 🔴 | 🔴 | v45 `runJump` |
| Double jump | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Fast fall | 🟡 | 🔴 | 🔴 | 🔴 | v45 `fastDrop` |
| Landing light / heavy | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Drop through platform | 🔴 | 🔴 | 🔴 | 🔴 |  |
| **Wall and ledge** | | | | | |
| Walk / run up to wall | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallWalk`, `wallRun` |
| Idle against wall | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallIdle` |
| Wall slide | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallSlide40` |
| Wall jump | ⚪ | 🔴 | 🔴 | 🔴 | red: no wall jump |
| Ledge hang | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallHang` (Z1) |
| Ledge look (8 directions) | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallLook*` |
| Ledge climb | 🟡 | 🔴 | 🔴 | 🔴 | v45 `wallClimb` (W2) |
| Ledge jump away | 🟡 | 🔴 | 🔴 | 🔴 | v45 J01–J10; candidates J03, J07, J10 |
| Ledge attack | 🔴 | 🔴 | 🔴 | 🔴 |  |
| **Ground attacks (light + heavy each)** | | | | | |
| Forward | 🟡 | 🔴 | 🔴 | 🔴 | v45 `attack1` Wypad, `variant3` Przebicie (one clip each, no L/H split) |
| Up-forward | 🟡 | 🔴 | 🔴 | 🔴 | v45 `attack2` Podcięcie, `variant4` Skos |
| Up | 🟡 | 🔴 | 🔴 | 🔴 | v45 `attack3` Wybicie, `variant5` Pion |
| Overhead | 🔴 | 🔴 | 🔴 | 🔴 | wanted for red (Dawid 2026-12-15); input direction open |
| Run attack | 🔴 | 🔴 | 🔴 | 🔴 |  |
| **Air attacks (light + heavy each)** | | | | | |
| Forward | 🟡 | 🔴 | 🔴 | 🔴 | v45 `air2` |
| Back | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Up | 🟡 | 🔴 | 🔴 | 🔴 | v45 `air1` |
| Down | 🟡 | 🔴 | 🔴 | 🔴 | v45 `air4` |
| Down-forward | 🟡 | 🔴 | 🔴 | 🔴 | v45 `air3` |
| Up-forward | 🔴 | 🔴 | 🔴 | 🔴 | 8 air directions for everyone (Dawid 2026-12-15); v45 `air0` exists as reference |
| Up-back | 🔴 | 🔴 | 🔴 | 🔴 | 8 air directions for everyone (Dawid 2026-12-15) |
| Down-back | 🔴 | 🔴 | 🔴 | 🔴 | 8 air directions for everyone (Dawid 2026-12-15) |
| **Block** | | | | | |
| Ground block (5 directions) | 🟡 | 🔴 | 🔴 | 🔴 | v45 `groundBlock*` |
| Air block (8 directions) | 🟡 | 🔴 | 🔴 | 🔴 | v45 `airBlock*` |
| **Reactions** | | | | | |
| Hit light / heavy (ground) | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Hit in air / hitstun | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Poise break ground | 🟡 | 🔴 | 🔴 | 🔴 | v45 `groundBreak`; ragdoll in plugin |
| Poise break air | 🟡 | 🔴 | 🔴 | 🔴 | v45 `airBreak`; ragdoll in plugin |
| Knockdown (ragdoll) | 🔴 | 🔴 | 🔴 | 🔴 | physics, see PHYSICS.md |
| Get up quick (poise left) | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Get up slow (after ragdoll) | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Wall bounce | 🔴 | 🔴 | 🔴 | 🔴 |  |
| KO | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Fatigue / loss of balance | 🟡 | 🔴 | 🔴 | 🔴 | v45 `misc404`, `misc405` |
| **Skills** | | | | | |
| Special 1 | 🟡 | 🔴 | 🔴 | 🔴 | v45 `skill1`; Dawid redesigns |
| Special 2 | 🟡 | 🔴 | 🔴 | 🔴 | v45 `skill2` S10; Dawid redesigns |
| Special 3 | 🟡 | 🔴 | 🔴 | 🔴 | v45 `skill3` + E-variants; Dawid redesigns |
| Ultimate | 🟡 | 🔴 | 🔴 | 🔴 | v45 U01–U10, Dec 2026 tests; all rejected as final |
| **Personality** | | | | | |
| Taunts (up to 4) | 🟡 | 🔴 | 🔴 | 🔴 | v45 `aura`…`aura4`; "come on" preferred |
| Intro | 🔴 | 🔴 | 🔴 | 🔴 |  |
| Victory | 🔴 | 🔴 | 🔴 | 🔴 |  |
