# The 12 principles of animation, for Stickframe

The twelve principles come from Disney animators Ollie Johnston and Frank Thomas (*The Illusion of Life*, 1981). Every animation school teaches them, in the West, in Japan and in China (for example the Chinese CLIP STUDIO guide 如何掌握动画制作的12项原则, linked at the end). This page explains each one **for our case**: a stickman fighter posed in 3D, timed like Japanese TV action animation, and baked to pixel art in the fixed house style ([../STYLE.md](../STYLE.md)).

Read [PRINCIPLES.md](PRINCIPLES.md) first (the short version with the core pictures) and [MOTION_RULES.md](MOTION_RULES.md) (Dawid's concrete rules, which win over this page). How the principles turn into a production process is in [WORKFLOW.md](WORKFLOW.md); ready-made phase breakdowns per move are in [patterns/](patterns/README.md).

**About the pictures.** Every figure is a real frame of Dawid's red character rendered by the v44 prototype ([../legacy/Stickframe-44.html](../legacy/Stickframe-44.html)) in the house style, with the frame times he set. Dots, lines, bars and gauges are **measured** from the clip data (joint positions, sword angle, frame times) by the scripts in [`tools/doc_images/`](../../tools/doc_images/README.md). The clips are placeholders that will be redone in the plugin: use them for the principle, not as final motion.

**Japanese terms used here:** 原画 *genga* (key drawings), 中割り *nakawari* (inbetweens; a 中割り参考 / breakdown helps the inbetweener), 動画 *douga* (clean inbetweens), タイムシート (time sheet / exposure sheet), ツメ *tsume* and タメ *tame* (snap and hold back), コマ *koma* (frames a drawing is held: 3コマ = on threes). Chinese textbooks call the whole subject 运动规律 (laws of motion).

## Contents
1. [Squash and stretch](#1-squash-and-stretch)
2. [Anticipation](#2-anticipation)
3. [Staging](#3-staging)
4. [Straight ahead and pose to pose](#4-straight-ahead-and-pose-to-pose)
5. [Follow-through and overlapping action](#5-follow-through-and-overlapping-action)
6. [Slow in and slow out](#6-slow-in-and-slow-out)
7. [Arcs](#7-arcs)
8. [Secondary action](#8-secondary-action)
9. [Timing](#9-timing)
10. [Exaggeration](#10-exaggeration)
11. [Solid drawing](#11-solid-drawing)
12. [Appeal](#12-appeal)

---

## 1. Squash and stretch
**What it is.** A body compresses when force pushes on it (landing, crouching, being hit) and lengthens when it moves fast or extends (jump, lunge). Volume stays the same: what gets shorter gets wider. It is the principle that sells weight and elasticity.

**In Stickframe.** Our stickman has rigid bones, so the **main** squash and stretch is done by the joints: a crouch folds the body to ~80 %, a full extension unfolds it beyond the stance height. Real 2D deformation (a stretched arm, a squashed torso, a longer neck) lives on the exaggeration layer ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)) for 1-3 frames and never in the base keys.

![Body length through red's jump](img/principles/squash_stretch.png)

Measured on red's standing jump: stance 100 %, crouch 82 %, extension 113 % *while the feet are still on the ground*, apex 111 %, landing absorb 66 %. The stretch happens before take-off, which is exactly the jump rule in [MOTION_RULES.md §4](MOTION_RULES.md#4-the-jump-rule).

**Common mistakes**
- Leaving the ground with bent legs (no stretch before the take-off). Dawid's rule: legs straighten while the feet are still planted.
- Squash with no recovery: the body lands and freezes in the crouch. Absorb over several frames, then rise.
- Changing the weapon's length to "stretch" it. Items keep their real size ([../STYLE.md §4](../STYLE.md#4-rules)).
- Deforming on held frames. Squash and stretch belong to fast or impact frames; a stretched limb held for 6 frames reads as a broken rig.

## 2. Anticipation
**What it is.** A preparation in the opposite direction before the action: crouch before a jump, pull back before a swing. It tells the viewer what is coming and stores the energy the action releases. In Japanese practice this is the **tame** (タメ): hold back so the following **tsume** (ツメ) snaps.

**In Stickframe.** Our rule is *charge long, strike fast* ([PRINCIPLES.md §3](PRINCIPLES.md#3-charge-long-strike-fast)). In a fighting game the anticipation is also gameplay: it is the move's startup, which the opponent must be able to read, and which the player must not find sluggish. So attacks get long, readable wind-ups and one- or two-frame strikes, while locomotion keeps the preparation short.

![Anticipation vs action in red's clips](img/principles/anticipation.png)

Red's attacks prepare about four times longer than they strike (forward attack 270 ms vs 57 ms, thrust 384 vs 93, spin slam 408 vs 106); the jump and the dash keep it short (161 vs 142, 51 vs 83).

**Common mistakes**
- Five nearly equal frames for the whole gesture: no tame, no tsume, the move "waves a fan" ([MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)).
- A wind-up that goes the wrong way (sword pulled forward before a forward cut) or that is just a pause with no pull-back.
- A dead hold in the wind-up. A held anticipation must still live: the body sinks a little, the sword settles ([PRINCIPLES.md §2](PRINCIPLES.md#2-holds-and-exposure-1s-2s-3s)).
- Anticipation on everything. A hit reaction, a block or a dash start must react fast; their preparation is a frame or two at most.
- Startup longer than the game design allows. The move's frame data is set in the game ([../EVENTS.md](../EVENTS.md)); talk to Dawid before stretching a wind-up.

Dong Chang (Japanese TV key animator) sells the wind-up of a punch by keeping the fist behind the body for most of the shot while the body already moves forward, then covering the distance in two drawings ([Fisticuffs](https://www.youtube.com/watch?v=-HXx1fK415I)).

## 3. Staging
**What it is.** Present one idea at a time so it is unmistakable: the pose, the camera and the timing all point at the action that matters.

**In Stickframe.** The game camera is fixed to the side and the sprite is small, so staging is mostly **the silhouette**. Every key pose must read when rendered flat black ([../STYLE.md](../STYLE.md#4-rules)). For cinematics the camera director stages shots, but only shots Dawid asked for ([MOTION_RULES.md §7](MOTION_RULES.md#7-cinematics)).

![Silhouette test of red's poses](img/principles/staging_silhouette.png)

The wind-up, lunge, thrust and run read instantly because the sword and limbs stick out of the body shape. The block brace and the walk turn are the hard cases: the sword lies over the torso and head and merges with them. There the legs and the lean must carry the read. (The walk-turn frame also draws the sword in front of the head, which red's rule forbids; see [patterns/turn.md](patterns/turn.md).)

**Common mistakes**
- Two things happening at once (a big free-hand gesture during the strike). One action, then the next.
- Weapon over the torso on the key pose, so the silhouette loses the weapon.
- Effects hiding the action: flashes, smoke or a smear over the impact. Flashes follow the [flash-safety guideline](PRINCIPLES.md#flash-safety-photosensitivity) where reasonable. Check without FX first ([PRINCIPLES.md §11](PRINCIPLES.md#11-checklist-before-showing-an-animation)).
- Extra camera moves "for drama" that nobody asked for.

## 4. Straight ahead and pose to pose
**What it is.** *Straight ahead*: draw frame 1, 2, 3 ... in order; lively but hard to control. *Pose to pose*: plan the key poses first, then breakdowns, then inbetweens; controlled timing and staging. Japanese production is pose to pose by structure: the key animator (原画) draws keys and marks the spacing, the inbetweener (動画) fills them.

**In Stickframe.** The animator (human or AI) works **pose to pose**: keys and breakdowns by hand, inbetweens generated from spacing charts. The straight-ahead parts are simulated on top: physics layer, secondary motion, smears, fire and debris ([../PHYSICS.md](../PHYSICS.md), [../FX.md](../FX.md)).

![Keys, breakdowns and inbetweens in red's forward attack](img/principles/pose_to_pose.png)

Five keys tell red's forward attack (stance, end of wind-up, hit, follow-through extreme, back on the shoulder); two breakdowns shape the arc; the rest are inbetweens. The gauge underneath is the distance travelled by the sword tip: half of it is covered in the two drawings 4→5→6.

**Common mistakes**
- Every drawing a key. Dong Chang calls this one of the commonest beginner mistakes: it costs time and makes the motion flicker ([5 Common Mistakes](https://www.youtube.com/watch?v=1C1LdBntphM)). In Stickframe it also blocks the spacing tools from doing their job.
- Keys without breakdowns on big moves: the generator interpolates straight through the body or in a straight line instead of an arc. Add a breakdown where the move is "too big for one inbetween".
- "Vibe timing": adding inbetweens until it looks right instead of planning the timing ([3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ)).
- Hand-keying what physics should do (sword lag, hair-like overlap): it fights the physics layer.

## 5. Follow-through and overlapping action
**What it is.** *Follow-through*: when the body stops, loose parts and momentum keep going, then settle. *Overlapping action*: different parts move at different times; the hips lead, the rest arrives later.

**In Stickframe.** The sword does not stop on the target; it carries past and the body absorbs it. Heavy items lag at the start and overshoot at the end ([PRINCIPLES.md §4](PRINCIPLES.md#4-weight-centre-of-mass-counterbalance)). The physics layer produces most of the overlap (item lag, secondary motion, blend %); the animator checks it and adjusts the blend.

![Follow-through and overlap measured on red's clips](img/principles/follow_overlap.png)

In red's forward attack the sword tip passes the hit position (frame 6) and goes further (frame 7) before settling back. In his walk the hips peak first (frames 6 and 18) and the head one frame later (7 and 19).

**Common mistakes**
- The whole figure stops on one frame ("touches and pulls back", [MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)).
- Every part reaching its pose on the same frame: mechanical, "inhuman".
- Follow-through that swings back and forth several times like a spring. One overshoot and a settle is enough for a heavy sword.
- Overlap on the wrong side: the secondary motion should trail **opposite** to the primary direction (Dong Chang, on hair: [How to animate hair and secondary action](https://www.youtube.com/watch?v=eIgIaHXnG8U)).

## 6. Slow in and slow out
**What it is.** Motion leaves a pose slowly, speeds up through the middle and slows into the next pose. On paper it is drawn as a **spacing chart** on the end drawing (Japanese ツメ指示: ticks close together = slow, far apart = fast).

**In Stickframe.** Every transition has a spacing preset or a curve ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)): favour A, favour B, halves (1/2, 1/4, 1/8), even only when it is mechanical on purpose.

![Real spacing of red's moves as tsume gauges](img/principles/slow_in_out.png)

The jump slows into the apex; the dash slows out of the push and slows into the stop; the fast fall is a slow out of the hang into a violent fall.

**Common mistakes**
- Even spacing on a body: flat and boring. Dong Chang shows the same two drawings with 1/8 and 1/16 inbetweens added at the ends gaining weight each time ([spacing and timing](https://www.youtube.com/watch?v=vSJ5lT_ma-E)).
- Slow in **and** out on everything. Strikes often have no slow out at all ("unbalanced moves look better"): remove the early inbetweens to start snappy and keep only the ease into the end pose.
- Easing into a contact. A foot or a blade hitting something arrives fast; the ease comes after the contact, in the absorb.

## 7. Arcs
**What it is.** Living things move along curved paths; a joint or a weapon tip traces a continuous arc. Very fast or mechanical motion may be straighter.

**In Stickframe.** Rotations interpolate along arcs; the editor draws the path of any joint and the weapon tip and flags kinks ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md)). Red's sword keeps the rotation direction of the body, and the only reversals are the deliberate wind-up and the return to the shoulder ([PRINCIPLES.md §5](PRINCIPLES.md#5-arcs-and-weapon-continuity)).

![Arc and spacing of the sword tip](img/spacing_and_arcs.png)

**Common mistakes**
- Swinging forward and then back for no reason ("waves a fan").
- A straight-line inbetween between two keys on opposite sides of the body: the sword passes through the torso. Add a breakdown on the arc.
- Angle wrap near ±180° making the blade spin the long way round for one frame ([MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first), "suddenly flips").
- The head path zig-zagging in a run: the run goes forward, not up and down.

## 8. Secondary action
**What it is.** A smaller action that supports the main one and adds character: the free hand, the head, breathing, a glance. It must never compete with the main action.

**In Stickframe.** Red's primary action in the walk is the legs and hips; the free hand swings, the head bobs a little and the sword rides on the shoulder. On held poses, secondary action is what keeps the hold alive (breathing, small drift, the gaze). Taunts are mostly secondary action ([patterns/taunt.md](patterns/taunt.md)).

![What moves besides the walk](img/principles/secondary_action.png)

**Common mistakes**
- A secondary action as big as the main one (a waving free hand during a swing).
- No secondary action at all on a long hold: a dead freeze reads as a bug.
- The weapon doing "its own" secondary motion on red: the sword stays on the shoulder and follows the body, it does not bob on its own.
- Hand-keyed jiggle that ignores the physics layer.

## 9. Timing
**What it is.** How many frames an action takes, and how long each drawing stays on screen. Timing gives weight, mood and readability. Japanese animation writes it on the time sheet; most TV animation runs **on threes**, switching to twos or ones where the motion needs it, and mixing exposures inside one move ([framerate modulation](https://wavemotioncannon.com/2016/12/31/an-introduction-to-framerate-modulation/)).

**In Stickframe.** Timing is set per key in drawings at the clip's authoring rate (holds on 1s, 2s, 3s), shown with the matching game ticks; milliseconds are only a read-out ([../ANIMATION_SYSTEM.md](../ANIMATION_SYSTEM.md#time-model), Dawid: "milliseconds are treacherous"). 24 fps is not a rule.

![Holds and exposure](img/holds_and_exposure.png)

![Charge long, strike fast](img/charge_long_strike_fast.png)

**Common mistakes**
- Timing everything on one exposure (all ones looks floaty and video-like, all threes everywhere can look choppy on a fast spin).
- Holds on fours or longer outside extreme slow motion: it starts to feel like a slide show (Dong Chang, [5 Common Mistakes](https://www.youtube.com/watch?v=1C1LdBntphM)).
- Stretching a clip linearly to make it "longer": build it out with readable events and pauses, keep the fast parts fast ([MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)).
- Believing stepped timing alone makes 3D look like 2D. Dong Chang's criticism of anime CG: 3D put on twos and threes still looks rigid when the poses are not strong ([3D in Anime](https://www.youtube.com/watch?v=KdrP5H6Ut1g)). Strong keys, exaggeration and the stylised render do the work; the holds support them.

## 10. Exaggeration
**What it is.** Push the pose, the timing or the shape beyond reality so the idea reads stronger, while keeping it believable.

**In Stickframe.** Exaggerate **poses** first (deeper crouch, longer reach, stronger lean), then **timing** (longer tame, shorter tsume), and only then **shapes** on the exaggeration layer: a longer neck on an uppercut hit, a stretched arm at the end of a lunge, a squashed body on a heavy landing, for 1-3 frames.

![Exaggeration layer experiments on red's frames](img/principles/exaggeration.png)

**Common mistakes**
- Noticing it at normal speed: it is too much ([PRINCIPLES.md §9](PRINCIPLES.md#exaggeration-2d-tricks-on-a-3d-rig)).
- Exaggerating everything equally: then nothing stands out. Pick the one frame that sells the move.
- Exaggeration that changes the character's look (a different head shape, a nose, a mouth). The style is fixed ([../STYLE.md](../STYLE.md)).
- Goofy instead of strong: Dawid wants realistic motion on stickmen, not cartoon physics ([MOTION_RULES.md §1](MOTION_RULES.md#1-general)).

## 11. Solid drawing
**What it is.** Forms have volume, weight and balance in 3D space; poses have a clear line of action and avoid "twinning" (both arms or both legs doing the same thing).

**In Stickframe.** The 3D rig gives volume for free, but the pose still has to read **from the chosen camera angle**, be balanced (centre of mass over the support on static frames, [PRINCIPLES.md §4](PRINCIPLES.md#4-weight-centre-of-mass-counterbalance)) and have a clear line of action.

![Line of action through red's poses](img/principles/solid_drawing.png)

**Common mistakes**
- Stiff poses: a neutral, symmetrical pose where the move needs commitment. Dong Chang's two commonest director notes in Japan are "too stiff" and "the balance is off" ([Fixing Stiff Poses](https://www.youtube.com/watch?v=gYsIgBFkaAg)).
- Odd leans and randomly bent legs on a standing pose.
- Twinning: both legs bent the same way, both arms parallel.
- A pose that only works from one angle in 3D: rotate the free-view camera and look again before baking.
- Ignoring perspective in cinematics: the character must sit in the set's perspective (Dong Chang's "cardboard box-man" check, [5 Common Mistakes](https://www.youtube.com/watch?v=1C1LdBntphM)).

## 12. Appeal
**What it is.** The audience wants to watch the character: clear design, readable personality, pleasing movement. Villains have appeal too.

**In Stickframe.** Appeal is personality per character, kept consistent across every move. Red is confident and cocky: relaxed stance, sword resting on the right shoulder, a walk that lets the body move under it, a free-hand "come on" taunt, total commitment when he attacks. Blue, purple and green must each move like **themselves** (see the per-character notes in every pattern file).

![Red's personality in his poses](img/principles/appeal.png)

**Common mistakes**
- Every character sharing the same animation with a different colour ("everything is the same", [MOTION_RULES.md §6](MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)).
- Over-designed faces or details that break the style: eyes only, no mouth ([../STYLE.md](../STYLE.md)).
- Personality only in the idle. It has to survive into runs, attacks and reactions.

---

## Sources
- Ollie Johnston and Frank Thomas, *The Illusion of Life: Disney Animation* (1981): https://en.wikipedia.org/wiki/Twelve_basic_principles_of_animation
- CLIP STUDIO, 如何掌握动画制作的12项原则 (Chinese): https://www.clipstudio.net/sc/animation/12-principles/
- Alan Becker, *12 Principles of Animation* (stick figures): https://www.youtube.com/watch?v=uDqjIdI4bF4
- The 12 principles in video games: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games and https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation
- ツメ / タメ (Japanese anime production wiki): https://w.atwiki.jp/aniken/pages/38.html, 中割り: https://w.atwiki.jp/aniken/pages/45.html
- Dong Chang (animator working in Japanese TV anime, YouTube channel [@DongChang](https://www.youtube.com/@DongChang)), videos summarised in [RESOURCES.md](RESOURCES.md#dong-chang-japanese-tv-anime-practice): [How I Animate a Scene from Beginning to End](https://youtu.be/s1yY4Z27dHs), [spacing and timing](https://www.youtube.com/watch?v=vSJ5lT_ma-E), [3 Easy Ways to Master Animation Timing](https://www.youtube.com/watch?v=13QIh7vsCpQ), [Fisticuffs](https://www.youtube.com/watch?v=-HXx1fK415I), [Fixing Stiff Poses](https://www.youtube.com/watch?v=gYsIgBFkaAg), [5 Common Mistakes](https://www.youtube.com/watch?v=1C1LdBntphM), [hair and secondary action](https://www.youtube.com/watch?v=eIgIaHXnG8U), [3D in Anime](https://www.youtube.com/watch?v=KdrP5H6Ut1g)
- Framerate modulation: https://wavemotioncannon.com/2016/12/31/an-introduction-to-framerate-modulation/
- Separation and compensation (Cascadeur): https://cascadeur.com/blog/general/separation-and-compensation-principle-in-strikes-animation
- Mariel Cartwright, *Fluid and Powerful Animation within Frame Restrictions* (Skullgirls, GDC): https://gdcvault.com/play/1020575/Animation-Bootcamp-Fluid-and-Powerful
