# Physics references: real data for swords, swings and muscle strength

Measured data to tune the physics model ([PHYSICS.md](PHYSICS.md), prototype `tools/physics_proto/tuning.json`) instead of guessing or recording ourselves. Collected 2026-12-15. Every source has a link and its licence; numbers are copied from the source, converted to SI and rounded. Lines marked **(estimate)** are our own arithmetic on top of the sources, not measurements.

Dawid would rather not record himself with dumbbells (setup is a chore, and a dumbbell does not behave like a blade), so these sources replace the reference clips planned in [PHYSICS.md §3](PHYSICS.md#3-load-and-effort) for now.

## 1. Ranked list

| # | Source | What it gives us | Licence / use |
|---|---|---|---|
| 1 | [Peleg et al. 2025, *Isokinetic Strength Profile of the Wrist Muscles*](https://pmc.ncbi.nlm.nih.gov/articles/PMC12551099/) (J. Funct. Morphol. Kinesiol. 10(4):377) | Wrist torque **per direction** (flexion, extension, radial and ulnar deviation), men and women, concentric and eccentric. The radial/ulnar numbers are exactly the axis that lifts and drops a blade held in a hammer grip. | CC BY 4.0 |
| 2 | [Touché sword-fighting dataset, University of Bath](https://researchdata.bath.ac.uk/754) ([paper, CHI 2020](https://core.ac.uk/download/286712949.pdf)) | ~15 min of real **sword attacks and blocks at different angles**, Vicon mocap, 30 fps, 24-joint skeleton **plus the tip position of both swords**. The only open mocap we found that tracks the blade. Good for checking swing arcs and tip follow-through against the simulation. | CC BY 4.0 (data and code) |
| 3 | [Thorsten Renk, *Cutting mechanics*](https://science-and-fiction.org/swordfighting/cuts.html) ([his slow-motion videos](https://science-and-fiction.org/swordfighting/videos.html)) | Longsword cuts filmed at 100 fps and measured: duration, acceleration arc, peak angular speed. Closest thing to "HEMA video with measurable timing". | Personal site, all rights reserved: cite, don't copy |
| 4 | [myArmoury.com reviews of Albion swords](https://myarmoury.com/review_alb_liecht.php) | Mass, length, **point of balance** and **centre of percussion** for accurate reproductions of historical swords. | All rights reserved: numbers only |
| 5 | [ARMA, *What did historical swords weigh?*](https://thearma.org/essays/weights.htm) and [H. Föll, *Iron, Steel and Swords*](https://www.tf.uni-kiel.de/matwis/amat/iss/kap_c/backbone/rc_4_2.html) | Weight ranges of original swords by type; how to measure balance, inertia and percussion point ([Föll, quantifying a sword](https://www.tf.uni-kiel.de/matwis/amat/iss/kap_c/advanced/ac_3_2.html)). | All rights reserved: numbers only |
| 6 | [Toyama-ryu dojo, katana measurements](https://toyamaryu.org/SwordMeasurements.htm) | Weight, length and balance point (from the tsuba) of ~50 modern functional katana. | All rights reserved: numbers only |
| 7 | [Harbo et al. 2012, 178 healthy subjects](https://link.springer.com/doi/10.1007/s00421-011-1975-3) (Eur. J. Appl. Physiol.) and [Frey-Law et al. 2012, elbow strength surfaces](https://pmc.ncbi.nlm.nih.gov/articles/PMC7050840) (J. Appl. Biomech.) | Isometric shoulder, elbow, wrist torque for men and women; elbow torque by joint angle. | Paywalled (Harbo); PMC author manuscript (Frey-Law): cite numbers |
| 8 | [Behrens et al. 2019, wrist flexors vs joint angle](https://pmc.ncbi.nlm.nih.gov/articles/PMC6713036) | Isometric wrist flexion torque at -30°, 0°, +30°: strength changes with angle. | PMC (open access) |
| 9 | Kendo biomechanics: [Murase et al. 2017](https://www.jstage.jst.go.jp/article/ijshs/15/0/15_201611/_article/-char/en) (IJSHS, free access), [Murase et al. 2020, 8th-dan players](https://commons.nmu.edu/isbs/vol38/iss1/135) (ISBS), [Gifu Univ. katana aerodynamics leaflet (Japanese)](https://www1.gifu-u.ac.jp/~unelab/study/leaflet/Japanese_Sword.pdf) | Mostly qualitative (what shortens a *men* strike: the step drives the upswing, the shinai speeds up in the downswing); the Gifu leaflet gives a tip speed. | Free access, copyright of the journals |
| 10 | [Mixamo](https://www.mixamo.com/) (sword packs) | Many ready sword animations. Free, allowed in commercial games, no attribution; **raw files may not be redistributed** (so not in this repo) and **not used to train ML models** ([Adobe FAQ post](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775)). Animation, not measurement: visual reference only. | Adobe terms |
| 11 | [Bandai Namco Research Motiondataset](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset) | BVH mocap incl. fighting moves in 15 styles; no weapons. | **CC BY-NC 4.0**: study only, never ship or bake into game content |
| 12 | [CMU Graphics Lab mocap](https://mocap.cs.cmu.edu/) ([terms as mirrored by 4TU](https://data.4tu.nl/datasets/0448aab2-3332-449f-a8e2-d208cb58c7df/1)) | Large general library; may be used in commercial products, not resold. No sword clips confirmed. | CMU notice |
| - | Not useful for us: [AMASS](https://amass.is.tue.mpg.de/license.html) (non-commercial research only), [KIT motion database](https://motion-database.humanoids.kit.edu/faq/) (no licence stated, general motions), [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) (CC0, but stylised keyframed game animation, not data). | | |

## 2. Muscle strength (adult men)

| Joint / direction | Measured | Source | Our table now |
|---|---|---|---|
| Wrist **radial deviation** (thumb side up = lifts the tip in a hammer grip) | 14.9 ± 3.4 N·m concentric, 18.9 ± 3.9 eccentric (women 8.5 / 10.7) | Peleg 2025, isokinetic 90°/s | wrist 15 |
| Wrist **ulnar deviation** (drops the tip, the "chop" direction) | 26.5 ± 6.6 concentric, 30.3 ± 7.1 eccentric (women 20.0 / 20.7) | Peleg 2025 | wrist 15 |
| Wrist flexion | 17.0 conc., 20.0 ecc. (Peleg); 16-19 isometric depending on angle (Behrens); 24.7 isometric (Harbo) | | wrist 15 |
| Wrist extension | 8.8 conc., 11.5 ecc. | Peleg 2025 | wrist 15 |
| Elbow flexion | 56-63 isometric, strongest at 40-65° (Frey-Law, men 24 y); 50.9 (Harbo) | | elbow 60 |
| Elbow extension | 40-53 isometric, strongest at 40-90° | Frey-Law 2012 | elbow 60 |
| Shoulder abduction | 61.1 isometric (women 38.0) | Harbo 2012 | shoulder 70 |

What this means:
- **Elbow 60 and shoulder 70 already match real data.** Keep them.
- **The wrist is not one number.** Lifting the tip (radial deviation) is about half as strong as dropping it (ulnar deviation): ~15 vs ~27 N·m. MuJoCo's `forcerange` can be asymmetric, so the prototype's sagittal wrist hinge (`wr_y`) can get `-27 15` (sign depends on the axis direction) instead of `-15 15`.
- **Holding is stronger than lifting**: eccentric (resisting a falling blade) is 15-30 % above concentric. A later refinement could give the motors a separate "hold" limit; not needed now.
- Isokinetic numbers (measured while moving) are lower than isometric (holding still); for a game, the isokinetic ones are the safer limits during a swing.
- Gap: we found no good open source for forearm rotation (pronation/supination, the prototype's `wr_z`).

## 3. Sword mass and balance

Point of balance (PoB) and centre of percussion (CoP) are measured from the guard (cross-guard / tsuba) towards the tip.

| Sword | Mass | Overall length | PoB | CoP | Source |
|---|---|---|---|---|---|
| Arming sword (Albion Knight) | 1.19 kg | 0.97 m | 8.9 cm | ~53 cm | [myArmoury](https://myarmoury.com/review_alb_knight.html) |
| Longsword (Albion Liechtenauer) | 1.53 kg | 1.20 m | 9.2 cm | ~56 cm | [myArmoury](https://myarmoury.com/review_alb_liecht.php) |
| 13th-c. great sword (Albion) | 1.64 kg | 1.17 m | 15.2 cm | ~64 cm | [myArmoury](https://myarmoury.com/review_alb_13th.php) |
| Original type XVIII (Royal Armouries IX.949) | 1.25 kg | 1.10 m | - | - | [myArmoury spotlight](https://myarmoury.com/feature_spotxviii.php) |
| Original hand-and-a-half, 1480-1500 | 0.82 kg | 1.05 m | - | - | [Föll](https://www.tf.uni-kiel.de/matwis/amat/iss/kap_c/backbone/rc_4_2.html) |
| Katana (typical of ~50 measured) | 1.0-1.2 kg | ~1.0 m | 11-13 cm | - | [Toyama-ryu](https://toyamaryu.org/SwordMeasurements.htm) |
| Nodachi (one measured) | 2.0 kg | 1.44 m | 9.4 cm | - | [Toyama-ryu](https://toyamaryu.org/SwordMeasurements.htm) |
| Typical ranges, originals | arming 1.1-1.6 kg; longsword avg ~1.8, rarely > 2.0; two-hander ~2-3 kg; rapier 0.9-1.1 | | | | [ARMA](https://thearma.org/essays/weights.htm) |

Real swords are light and balanced close to the hand: the PoB is under 15 cm from the guard even on great swords. A "tip-heavy" real sword still has its centre of mass in the first sixth of the blade.

### Our 5 kg sword compared (estimate)
Distance from the wrist axis to the sword's centre of mass = PoB + ~5 cm guard to hand + ~7 cm hand to wrist axis. Static torque = mass × 9.81 × distance, blade horizontal, 1 g (with `scale_strength_with_gravity` the ratio is the same at 1.8 g).

| Sword | CoM from wrist | Torque to hold it level | Share of a real wrist (~15 N·m radial) |
|---|---|---|---|
| Arming sword | 0.21 m | 2.4 N·m | 16 % |
| Longsword | 0.21 m | 3.2 N·m | 21 % |
| Great sword | 0.27 m | 4.4 N·m | 29 % |
| Katana | 0.24 m | 2.6 N·m | 17 % |
| **Prototype sword** (5 kg, 1 m blade, `tip_heavy_share` 0.65) | **0.67 m** | **32.9 N·m** | **220 %** |

The prototype sword is ~3× the mass of a real one with its centre of mass ~3× further out, so it needs ~10× the wrist torque, and its moment of inertia about the wrist (~2.8 kg·m²) is roughly 13× a longsword's (estimate ~0.2 kg·m²). **No human wrist can lift it alone**, so the knocked blade not coming back with a 15 N·m wrist is correct physics, not a bug. Real people with a weapon that heavy lift it with the elbow and shoulder, use both hands (the two hands act as a lever, so the wrists barely work), or carry it upright or on the shoulder (as red does).

**Decision (Dawid, 2026-12-15):** the sword keeps its 5 kg and hits like 5 kg; the stickmen are superhuman and feel it like a person feels about 1.5 kg. See the strength multiplier in §5.

Two-hand grip (estimate): with the hands 18 cm apart and the centre of mass 0.6 m in front of the front hand, the rear hand pulls down ~160 N and the front hand pushes up ~210 N. That load goes to the elbows and shoulders (~60 N·m at the shoulder with a bent arm), which is at their limit: two hands make the 5 kg blade holdable, not easy.

## 4. Swing timing and speed

| Quantity | Value | In ticks (60/s) | Source |
|---|---|---|---|
| Explosive longsword cut, start to target | 250-350 ms | 15-21 | Renk, 100 fps video |
| Normal (non-explosive) cut | ~600 ms or more | ~36 | Renk |
| Thrust-like "point in line" cut vs through cut | 25-35 ms later, 10-20 % slower | +2 | Renk |
| Acceleration phase | first 30-40° of the arc, close to constant acceleration | | Renk |
| Peak angular speed of the sword | 1000-2000 °/s | 17-33 °/tick | Renk |
| Fast part near impact | ~70° in under 50 ms | ≤ 3 | Renk |
| Katana tip speed, skilled swordsman | ~18 m/s | 0.3 m/tick | Gifu Univ. leaflet |
| Human reaction time | ~250 ms | 15 | Renk |
| Kendo *men* strike from the "tame" to the push of the rear leg | 0.3-0.5 s | 18-30 | [Suzuki et al. 2020 (Japanese)](https://www.tsuruoka-nct.ac.jp/wp-content/uploads/2020/03/kiyou54_04.pdf) |

What this means:
- A real 1.5 kg sword goes from rest to the target in **15-21 ticks** when thrown hard. A 5 kg tip-heavy blade with real muscles will be slower; that is what the planned swing time check ([PHYSICS.md §3](PHYSICS.md#3-load-and-effort)) should flag, with the "anime cheat" override.
- The speed is built in the first third of the arc and the last ~70° pass in 2-3 ticks: matches our "felt, not seen" strike frames ([patterns/heavy-attack.md](animation/patterns/heavy-attack.md)).
- Kendo studies agree that the **legs and the step start the swing**, not the arms (Murase 2017): the upswing gets shorter when the front foot lifts early and the rear leg pushes.

## 5. Suggested tuning.json values (proposal, not applied)

| Key | Now | Suggested | Why |
|---|---|---|---|
| `strength.*` | human-ish guesses | **real-human base table**: wrist split lift 15 / drop 27 (asymmetric `forcerange` on `wr_y`; **applied 2026-12-18**, `strength.wrist_ulnar` / `SFPhysicsTuning.wrist_ulnar_strength`), elbow 60 (or flex 60 / extend 48), shoulder 70, rest as now | Peleg 2025, Frey-Law 2012, Harbo 2012 |
| `body.strength_multiplier` (new, per character) | - | **3.3** (= 5 kg / 1.5 kg), multiplies every group | Dawid 2026-12-15 |
| `sword.mass`, `tip_heavy_share` | 5.0, 0.65 | **keep** (Dawid 2026-12-15) | |
| strike time check | - | warn when a cut is faster than ~15 ticks for a real-weight sword | Renk |
| `wobble.damping_ratio` | 0.13 | keep; no measured follow-through damping found. Check against the sword-tip tracks in the Touché dataset | gap |

### What the multiplier gives (estimate)
With 3.3 × the base table, a stickman's wrist lifts with ~50 N·m and drops with ~90 N·m; elbow ~200, shoulder ~230 N·m. Holding the 5 kg prototype sword level from the wrist alone then costs ~33 / 50 = **66 % effort**, exactly what a 1.5 kg sword of the same shape costs a real person (9.9 / 15 N·m). So the blade is liftable, a fast swing still strains the wrist, and the shoulder and two hands are still needed for big swings: heavy, but in control. Effort scales linearly: 2.5 feels like ~2 kg, 4 like ~1.25 kg.
- The multiplier works on top of `scale_strength_with_gravity` (1.8 g), so the feel stays the same at game gravity.
- It also makes balance and get-ups stronger (legs ×3.3). Knockback distance comes from the hit impulse (5 kg × tip speed) and the hit-reaction tuning, not from strength, so strong fighters can still fly across the map; if they start shrugging hits off, the legs may need a lower multiplier than the arms (later, if it shows up in tests).

## 6. How to use the data
- **Touché (CC BY 4.0)**: download `animation_data.zip`, plot the sword-tip paths of attacks and blocks, and compare tip speed and follow-through with the prototype. Credit the dataset if anything derived from it ships.
- **Bandai Namco (CC BY-NC)** and **Mixamo**: look, don't ship. Never commit their files to this repo.
- **Papers**: copy numbers with the link, not text or figures.
- Videos that are blocked in the cloud container (YouTube) can be opened in the browser on Dawid's PC.
