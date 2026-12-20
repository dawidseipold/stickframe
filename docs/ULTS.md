# Ultimates (cinematics)

An ult is a short film: its own cameras, perspective, close-ups of faces, its own FX. Ults are kept separate from skills: a skill is gameplay with an optional camera nudge; an ult is a directed scene.

## 1. Strategy: hybrid (Dawid, 2026-12-20)
The action happens on the stage, in the game. A cutscene is cut into it, and after the cutscene the game simply goes on.

Dawid's example for red:
1. **In game:** red hits the opponent with a powerful attack; the opponent flies up into the air.
2. **Cutscene:** red jumping up, seen close; then from above, over the opponent, red charges the sword and strikes down.
3. **In game again:** the cutscene ends and we see red falling down in the game and hitting the ground.

So an ult is three parts: a gameplay lead-in (an ordinary animation with events: the launch), the cutscene (a directed scene with its own cameras), and a gameplay follow-up (an ordinary animation: the fall and the landing impact). The cutscene starts from where the lead-in left both fighters and ends where the follow-up picks them up (end positions and facing are stored with the cutscene, see `SFCinematic`).

**The cutscene is pre-rendered on a green screen** (Dawid 2026-12-20 20:52): the render has only the actors and effects on a transparent background, and the game draws it over the map the fight is on. So one render works on every map.

How it works (built, #38): the Render panel's **Transparent background** (on by default) hides the stage's ground, grid and background colour, and stores each frame's camera in the `SFCinematic` (v2). In the game, `SFCinematicPlayer` shows the frames over the game view and, given the game's `camera` and the ult's `origin` on the stage, moves that camera to each frame's camera, so the real map behind is seen from the same place. Letterbox bars, a closed shutter and a smash flash stay opaque. The map does not get the lens bend (fisheye) of the cutscene, so keep the fisheye low in ult shots; keep the game view's aspect the same as the render's size.

Still open ([OPEN_QUESTIONS.md](OPEN_QUESTIONS.md#ults)): how the opponent appears in the cutscene (a stand-in in the opponent's colours?).

~~Working approach (owner, 2026-12-15, not final): probably pre-rendered per character; open problem: the background (generic ult space, per-map plates, or hybrid).~~ Replaced by the hybrid strategy above.

## 2. How to make an ult
1. **One sentence** saying what the scene is about.
2. **Storyboard**: one line per shot (what the viewer learns, where the weight is, what drives the motion). Show it to the owner before animating. Each shot must follow from the previous one; avoid random cuts of running, standing, levitating and hitting.
3. Block the animation with the camera off; check it without effects.
4. Add cameras on the shot timeline ([CAMERA_DIRECTOR.md](CAMERA_DIRECTOR.md)).
5. Add effects; check every impact frame on its own.
6. Render, review frame by frame.

A close-up is a storytelling tool; a zoom alone is not an ending. The fighter may switch screen side if the viewer sees the direction or gets a reference point.

## 3. Gameplay side
- The ult's animation carries `phase`/`impact`/`camera` events like any animation; the game decides damage and the opponent's state.
- Ult timing in game: during the cutscene the opponent is frozen or in a scripted state; the game resumes from the end poses and positions stored with the cutscene and plays the follow-up part live.

## 4. Inspiration
Japanese action animation, sakuga, camera work in Genshin Impact and Wuthering Waves, the limited explosion palette remembered from Little Fighter 2: tempo, perspective, gesture reading and the growth of fire shapes. Stickframe has its own characters and scenes; nothing is recreated from those works.

## 5. From the prototype
The v45 ults (U01, U03, U04, U08, U10 for red) and the December 2026 test ults are **not** templates. They show what was tried and why it failed: tempo and FX hid the action, hand-keyed cinematics looked mechanical, and an AI added camera shots nobody asked for. See [legacy/V45.md](legacy/V45.md).
