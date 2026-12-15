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
