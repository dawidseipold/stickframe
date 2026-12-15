# Learning resources

Real tutorials, books and talks on how to animate well. Read or watch the **core** ones before animating anything big; use the rest when working on a specific topic. Short versions of the ideas, with pictures, are in [PRINCIPLES.md](PRINCIPLES.md).

When you learn something from one of these that changes how Stickframe should work, write it into PRINCIPLES.md or MOTION_RULES.md (short, in your own words, with a link back here).

## Core (start here)
| Resource | Why |
|---|---|
| Richard Williams, *The Animator's Survival Kit* (book) ([about](https://en.wikipedia.org/wiki/The_Animator%27s_Survival_Kit)) | The standard reference: timing, spacing, charts, walks, runs, weight, anticipation, takes. Our 1/2, 1/4, 1/8 spacing language comes from here. |
| Alan Becker Tutorials, *12 Principles of Animation* (full video series) ([video](https://www.youtube.com/watch?v=uDqjIdI4bF4), [course listing](https://classcentral.com/course/youtube-12-principles-of-animation-the-complete-series-120719)) | Each principle shown with **stick figures**, so it maps directly onto our characters. |
| [12 principles for game animation](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation) and [The 12 principles of animation in video games](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games) | How the classic principles change when the player controls the timing (responsiveness vs anticipation). |
| Jonathan Cooper, *Game Anim* (book and site, [gameanim.com](https://www.gameanim.com/)) | Game animation practice: readability, responsiveness, combat moves, cycles, transitions. |

## Japanese and Chinese sources (anime practice)
Japanese TV and game animation is the model for our timing. Read these with a translator if needed; the summaries say what to take from each.

| Resource | What to take from it |
|---|---|
| [ツメ (tsume) and タメ (tame), anime production wiki](https://w.atwiki.jp/aniken/pages/38.html) and [中割り (inbetweens)](https://w.atwiki.jp/aniken/pages/45.html) | Tame/tsume = contrast between slow and fast parts, stronger in Japanese animation than in Western. Spacing narrow where slow, wide where fast; fast parts may skip inbetweens (中無し) or use motion lines / ghosts (オバケ); the tsume gauge on the key drawing tells the inbetweener the spacing. |
| [Hayao Miyazaki on running (Animation Obsessive)](https://animationobsessive.substack.com/p/hayao-miyazaki-on-running) | Stride length in frames decides the feel: 6-frame stride on twos without air = heavy and powerful; 8-frame with air = light, loses gravity. The compressed "spring" pose sells weight. Patterns without observation become dull. |
| Takashi Hashimoto (橋本敬史), effects animation talk at CEDEC 2011 ([GIGAZINE report, Japanese](https://www.gigazine.net/news/20111019_anime_effect_cedec2011/)) | Effects as silhouettes that change every frame; vary density and scale; break loops; mix timing curves; draw the climax first; show or skip the contact frame to change how a hit feels; keep effects off the eyes. |
| 吉邉尚希 (Naoki Yoshibe), *ショートアニメーション メイキング講座* (Gijutsu-Hyoron-sha), excerpt: [running in anime, CLIP STUDIO](https://www.clipstudio.net/oekaki/archives/151955) | Anime dash: 4 drawings per step on 2s/3s, no airborne drawing, minimal vertical motion; the landing dip doubles as the charge pose. |
| [Inbetweening basics (CLIP STUDIO TIPS, Japanese/English)](https://tips.clip-studio.com/en-us/articles/954) | How inbetweens are placed between keys, with charts. |
| [Pixel-art jump animation (ixill / Morita, Japanese)](https://note.com/ixill_morita/n/n2c68074660d9) | Jump phases for sprites: base, crouch (squash), launch (stretch), air, fall, landing squash; the base→crouch transition is the one that needs an extra frame. |
| [P.A.WORKS for animators: key planning (Japanese)](https://www.pa-works.jp/for-animator/tobibako/782/) | Weight changes where keys go; put more keys in the settle; question every key; tsume notes only where needed. |
| [Real explosion effects drawing (CLIP STUDIO, Japanese)](https://www.clipstudio.net/oekaki/archives/168095) | Explosion shapes and stages for action scenes. |
| [Framerate modulation (Wave Motion Cannon)](https://wavemotioncannon.com/2016/12/31/an-introduction-to-framerate-modulation/) and [Animation and subjectivity (Animetudes)](https://animetudes.com/2020/05/17/animation-and-subjectivity-towards-a-theory-of-framerate-modulation/) | How anime switches between 1s, 2s and 3s inside one cut, and why. |
| [Anime production pipeline (Kyoto Prefecture, Japanese)](https://www.pref.kyoto.jp/sangyo-sien/mediastudy002.html) and [roles: 第二原画, 動画, 撮影 (gamebiz, Japanese)](https://gamebiz.jp/news/427905) | The fixed stages and checks of a studio, which [WORKFLOW.md](WORKFLOW.md) follows. |
| [如何掌握动画制作的12项原则 (CLIP STUDIO, Chinese)](https://www.clipstudio.net/sc/animation/12-principles/) | The 12 principles with the Chinese terms (挤压与拉伸, 预备动作, 跟随动作与重叠动作, 慢入与慢出 ...), used in [12_PRINCIPLES.md](12_PRINCIPLES.md). |
| [WCAG 2.3.1 Three Flashes or Below Threshold](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html) | The international version of the flash guideline (best effort for us) (with the Japanese "Pokémon check" above). |
| Tsinghua University Press animation textbooks on 运动规律 (laws of motion), e.g. [sample chapter PDF (Chinese)](https://www.tup.tsinghua.edu.cn/upload/books/yz/099768-01.pdf) | Chinese curriculum: laws of motion for walks, runs, jumps, with key and inbetween charts. |

## Dong Chang (Japanese TV anime practice)
Dong Chang ([YouTube @DongChang](https://www.youtube.com/@DongChang)) works as an animator on Japanese TV anime and explains the studio process step by step. Summaries below were made from the videos' transcripts (December 2026), in our own words; what each one means for Stickframe is in **bold**.

| Video | What to take from it |
|---|---|
| [How I Animate a Scene from Beginning to End](https://youtu.be/s1yY4Z27dHs) | Full genga process on one cut: read the storyboard, act the scene out, build a 3D layout, rough loosely, add an anticipation drawing, time it on 3s in the time sheet (a walk at about 18 frames per step with 2 keys per step), break repetition (vary the head angle between steps), delay secondary parts (hair) and move them opposite to the body, note camera moves in the time sheet, then director check → clean genga → inbetweens. **The stage order of [WORKFLOW.md](WORKFLOW.md).** |
| [3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ) | Decide breakdowns (中割り) before inbetweens; time with a stopwatch or by filming yourself instead of "vibe timing"; hold the first pose, ease out, ease in; slow parts on 3s, fast parts on 2s. **Timing is planned, not found by adding frames.** |
| [Spacing and timing](https://www.youtube.com/watch?v=vSJ5lT_ma-E) | Spacing and timing are separate; the spacing chart goes on the end drawing; even spacing looks mechanical; 1/8 and 1/16 add weight; removing early inbetweens gives a snappy start; mixing 1s, 2s and 3s in one move changes its force. **Our spacing presets and mixed exposures.** |
| [Fisticuffs: action and fight scenes](https://www.youtube.com/watch?v=-HXx1fK415I) | Most of a punch is the wind-up, held long with the fist lagging; the strike is two drawings far apart ("felt, not seen"); the follow-through is clear and eased; in a spin kick shoulders and head lead, the kicking leg is straight; strong poses have a clear line of action. **[patterns/light-attack.md](patterns/light-attack.md), [patterns/spin-attack.md](patterns/spin-attack.md).** |
| [Sakuga with a hand-animated camera](https://www.youtube.com/watch?v=AtJ38axsaTo) | Plan the shot first; animate body structure before details; slow part on 3s, speeding to 2s, no inbetweens at the climax, back to 2s; add breakdowns where gaps are too big. **[WORKFLOW.md](WORKFLOW.md) stages 2-7.** |
| [Smears in Japanese animation](https://www.youtube.com/watch?v=5VgnF3QxTqM) | Smear types (elongation, after-images, zig-zag "seismograph" lines, parallel speed lines); Japanese smears are subdued; only on drawings held 1-2 frames; keep part of the original shape readable; more frames (60 fps interpolation) is not better. **Our smear rules in [PRINCIPLES.md §8](PRINCIPLES.md#8-smears-and-impact-frames).** |
| [Hammer swing exercise](https://www.youtube.com/watch?v=14_zMyCk_Es) | Heavy weapon: lean away to counterbalance, shoulders and pelvis go opposite in the anticipation, the lift can raise a foot, the impact is the lowest and most forward extreme, the hammer bounces; holds of ~6 frames at both ends, the drawing next to the impact on 1s. **Purple, [patterns/heavy-attack.md](patterns/heavy-attack.md).** |
| [Fixing stiff poses](https://www.youtube.com/watch?v=gYsIgBFkaAg) | Stiff poses and bad balance are the two commonest director notes; draw the whole body even when off-frame to check balance; avoid strange leans; pick arm positions that read in silhouette. **Silhouette-first review.** |
| [25 Ways to Animate a Run](https://www.youtube.com/watch?v=0mThqFczLyk) | Four poses per step; 8 frames per step on 2s (Western), Japanese TV on 3s without the airborne pose (9 frames), sprint 6, power run on 1s; elbows lead; straight contact leg = stronger silhouette. **[patterns/run.md](patterns/run.md).** |
| [5 Common Mistakes](https://www.youtube.com/watch?v=1C1LdBntphM) | Perspective must match the layout; label drawings and charts; too many keys cause flicker; default to 3s, 4s already feels like a slideshow; don't copy-paste drawings. **Keys only where needed.** |
| [Japanese animation terms](https://www.youtube.com/watch?v=Q7mq-ZwtxVw) | Glossary: e-konte, layout, genga, douga, nakawari, time sheet, koma, sakuga kantoku, enshutsu, rush, retake, satsuei, mawarikomi, atari. **Terms used in [WORKFLOW.md](WORKFLOW.md).** |
| [How to animate explosions](https://www.youtube.com/watch?v=LUeELkfGR-I) | Shock wave lines first, then a spiky burst growing upward, then smoke balls that slow down (edges slower than the core), debris; burst on 2s with one drawing on 1s, smoke with more inbetweens. **[PRINCIPLES.md §9](PRINCIPLES.md#9-effects-develop-over-time).** |
| [Japanese vs Western walk](https://www.youtube.com/watch?v=1ofF88NOwgk) | Four poses per step (contact, down, passing, up), about 12 frames per step; Japanese practice keeps the four strong poses on 3s, Western on 2s splits them into weaker drawings. **[patterns/walk.md](patterns/walk.md).** |
| [Hair and secondary action](https://www.youtube.com/watch?v=eIgIaHXnG8U) | Secondary parts swing out in a rotation and trail, keep their volume, overlap past the body's stop and compress before settling; the key animator draws the hard in-between angle himself. **Physics layer, follow-through.** |
| [3D in anime: good, bad, uncanny](https://www.youtube.com/watch?v=KdrP5H6Ut1g) | Stepping a 3D render on 2s/3s does not by itself feel 2D; strong 2D-style poses and timing do; 3D is best for layouts and hard objects. **Why Stickframe is pose-to-pose with stepped timing and exaggeration.** |
| [The Pokémon check](https://www.youtube.com/watch?v=vZTH-oNk9KY) | Japanese broadcast rule after 1997: no more than 3 flashes per second (especially red and high contrast), short flashing sections, avoid large stripes and swirls; fixes: fewer or longer flashes, transparency. **Our best-effort flash-safety guideline, [PRINCIPLES.md](PRINCIPLES.md#flash-safety-photosensitivity).** |

Not summarised yet (useful next): *Timesheets* parts [1](https://www.youtube.com/watch?v=cob2P5UJ5B4), [2](https://www.youtube.com/watch?v=t6zFMZL2y3M), [3](https://www.youtube.com/watch?v=BIH76p-5aXg); [Run cycle on 7's](https://www.youtube.com/watch?v=K6xomE1DvfQ); [What is genga](https://www.youtube.com/watch?v=iOB7t6KtIFE); [2nd key animation](https://www.youtube.com/watch?v=2Gklh2Z3p78); [How anime is made](https://www.youtube.com/watch?v=D0tux0QoeUE); [Reading a Japanese storyboard](https://www.youtube.com/watch?v=ckE80C1Q0JY); [Subtle camera move](https://www.youtube.com/watch?v=R_hzO01GYiA); [Stopwatch timing](https://www.youtube.com/watch?v=JSHtt624Wjg); [Always be attacking](https://www.youtube.com/watch?v=gZC3rky3mqQ); [All about pans](https://www.youtube.com/watch?v=ZiXIX-CQerg); [Mawarikomi](https://www.youtube.com/watch?v=8xBewfuDjR0).

## Fighting-game and combat animation
| Resource | Why |
|---|---|
| Mariel Cartwright (Skullgirls), GDC *Fluid and Powerful Animation within Frame Restrictions* ([GDC Vault](https://gdcvault.com/play/1020575/Animation-Bootcamp-Fluid-and-Powerful), [write-up](https://80.lv/articles/tips-on-making-fluid-and-powerful-animations), [summary](https://www.siliconera.com/fluid-powerful-animations-skullgirls-achieved/)) | Exactly our problem: few frames, strong anticipation, smears and follow-through that read at game speed. **Must watch.** |
| [Animating a Guilty Gear-inspired combo in Maya (80.lv)](https://80.lv/articles/animating-guilty-gear-inspired-fighting-game-combo-in-maya/) | 3D animated to look like 2D anime fighting: held poses, stepped timing. |
| [Separation and compensation principle in strikes (Cascadeur)](https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation) | Why a strike looks weak when the whole body moves together. |
| [Animating sword fights and battle sequences (Animation Mentor)](https://www.animationmentor.com/blog/tutorial-animate-sword-fights-battle-sequences/) | Sword choreography, weight of the weapon, contact. |
| [Sword melee animation guide (MocapOnline)](https://mocaponline.com/blogs/mocap-news/sword-melee-animation-guide) | Phases of a sword attack and common mistakes. |
| [Anatomy of an enemy attack in Dark Souls 3](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3) | Wind-up, active, recovery as readable phases for the opponent. |
| [Pixelblog 9: melee attacks (Slynyrd)](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks) | Melee attacks in pixel art: few frames, strong arcs, smear shapes. |
| [Creating fluid weapon effects, Aztez style (IndieDB)](https://www.indiedb.com/games/aztez/tutorials/creating-fluid-weapon-effects-aztez-style) | Weapon trails and smears for a stylised combat game. |
| [Juicing up your game attacks (GDQuest, Godot)](https://www.gdquest.com/library/juicy_attack) | Hitstop, shake, flashes and FX in **Godot**. |
| [Frame data in fighting games](https://dev.to/wtschmidt/frame-data-in-fighting-games-40ie) | Startup / active / recovery, the numbers behind our event ranges. |

## Weight, balance and physics
| Resource | Why |
|---|---|
| [Cascadeur: centre of mass and balance](https://cascadeur.com/learn/physics/the_center_of_mass_and_balance) | The idea behind our CoM / balance tools. |
| [Cascadeur: AutoPhysics basics](https://cascadeur.com/learn/physics/autophysics_the_basics), [fulcrum points](https://cascadeur.com/learn/physics/autophysics_fulcrum_points), [secondary motion](https://cascadeur.com/learn/physics/secondary_motion) | How a physics layer corrects keyed animation without replacing it. |
| [Cascadeur: keys and interpolation](https://cascadeur.com/learn/how_to_begin/keys_and_interpolation_frames), [all tutorials](https://cascadeur.com/learn/tutorials) | Keyframe workflow in a 3D tool built for action animation. |

## Timing, spacing, cycles
| Resource | Why |
|---|---|
| [Character animation fundamentals: timing and spacing (Pluralsight)](https://www.pluralsight.com/resources/blog/software-development/character-animation-fundamentals-timing-spacing) | Clear explanation with charts. |
| [Spacing charts (Foundry Modo docs)](https://learn.foundry.com/modo/content/help/pages/animation/tools/spacing_chart.html) | How a 3D tool exposes spacing charts; model for our UI. |
| [12 steps to a great walk cycle (Pluralsight)](https://www.pluralsight.com/blog/tutorials/12-steps-walk-cycle-animation) | Walk cycle step by step (contact, down, passing, up). |
| [Walk cycle reference list (School of Motion)](https://schoolofmotion.com/blog/walk-cycle-reference-ultimate-list-for-animators) | Many walk references with different personalities. |

## Smears and effects (sakuga)
| Resource | Why |
|---|---|
| [Smear frame (Wikipedia)](https://en.wikipedia.org/wiki/Smear_frame) and [The art of smear frames (Bloop)](https://www.bloopanimation.com/the-art-of-smear-frames/) | Types of smears and when to use them. |
| [How to animate explosion effects (Envato Tuts+)](https://design.tutsplus.com/tutorials/how-to-animate-explosion-effects--cms-30960) | Explosion stages frame by frame. |
| [How to draw explosions, smoke and fire (Anime Outline)](https://www.animeoutline.com/how-to-draw-explosions-smoke-fire-step-by-step/) | Anime-style shapes for fire and smoke. |
| [Anime-style explosion effects in Blender (80.lv)](https://80.lv/articles/impressive-anime-style-explosion-effects-created-using-blender) and [anime explosions with EmberGen (80.lv)](https://80.lv/articles/making-anime-inspired-stylized-3d-explosions-with-jangafx-s-embergen) | Stylised 2D-looking FX made in 3D, which is our pipeline. |
| [Impact frames study](IMPACT_FRAMES.md) | Our frame-by-frame study of impact frames in the new *One Piece*, with Sakugabooru links per clip and time code. |
| [Sakugabooru](https://www.sakugabooru.com/) | Archive of standout anime animation clips; search tags like `effects`, `fighting`, `smears`, `impact_frames` for frame-by-frame study. |

## How to use these as an AI
- Don't paraphrase a whole source into the docs. Take the rule, write it in one line, link the source.
- Videos can't be watched by an AI: rely on the written versions (write-ups, transcripts, articles), the summaries above and the pictures in [img/](img/). The YouTube summaries above were made from transcripts read in the browser.
