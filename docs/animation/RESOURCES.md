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
| Tsinghua University Press animation textbooks on 运动规律 (laws of motion), e.g. [sample chapter PDF (Chinese)](https://www.tup.tsinghua.edu.cn/upload/books/yz/099768-01.pdf) | Chinese curriculum: laws of motion for walks, runs, jumps, with key and inbetween charts. |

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
| [Sakugabooru](https://www.sakugabooru.com/) | Archive of standout anime animation clips; search tags like `effects`, `fighting`, `smears`, `impact_frames` for frame-by-frame study. |

## How to use these as an AI
- Don't paraphrase a whole source into the docs. Take the rule, write it in one line, link the source.
- Videos can't be watched by an AI: rely on the written versions (write-ups, transcripts, articles) and on the pictures in [img/](img/).
