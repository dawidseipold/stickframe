# Ultimates (cinematics)

An ult is a short film: its own cameras, perspective, close-ups of faces, its own FX. Ults are kept separate from skills: a skill is gameplay with an optional camera nudge; an ult is a directed scene.

## 1. Working approach (owner, 2026-12-15, not final)
- **Probably pre-rendered per character**: playing the ult live in the engine with full camera work is hard; rendering it in the editor gives full control.
- **Open problem: the background.** A pre-rendered ult cannot know which map it is played on. Options:
  1. one generic ult background (an abstract "ult space"),
  2. per map, a pre-chosen background plate rendered for each ult,
  3. **hybrid**: shots that touch the opponent and the map play live in the engine; face close-ups and big FX shots are pre-rendered and overlaid.
  The choice is tracked in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md). Until it is made, build the director so the same scene can be rendered either way.
- The opponent: a pre-rendered ult needs a stand-in opponent. For the hybrid option, the live part uses the real opponent with anchor points (hit point, distance) defined in the ult.

## 2. How to make an ult
1. **One sentence** saying what the scene is about.
2. **Storyboard**: one line per shot (what the viewer learns, where the weight is, what drives the motion). Show it to the owner before animating. Each shot must follow from the previous one; avoid random cuts of running, standing, levitating and hitting.
3. Block the animation with the camera off; check it without effects.
4. Add cameras on the shot timeline ([CAMERA_DIRECTOR.md](CAMERA_DIRECTOR.md)).
5. Add effects; check every impact frame on its own.
6. Render, review frame by frame.

A close-up is a storytelling tool; a zoom alone is not an ending. The fighter may switch screen side if the viewer sees the direction or gets a reference point.

## 3. Gameplay side
- The ult's animation carries `hitbox`/`impact`/`camera` events like any animation; the game decides damage and the opponent's state.
- Ult timing in game: the opponent is frozen or in a scripted state for the duration; the game resumes from the end pose and positions stored in the ult resource.

## 4. Inspiration
Japanese action animation, sakuga, camera work in Genshin Impact and Wuthering Waves, the limited explosion palette remembered from Little Fighter 2: tempo, perspective, gesture reading and the growth of fire shapes. Stickframe has its own characters and scenes; nothing is recreated from those works.

## 5. From the prototype
The v45 ults (U01, U03, U04, U08, U10 for red) and the December 2026 test ults are **not** templates. They show what was tried and why it failed: tempo and FX hid the action, hand-keyed cinematics looked mechanical, and an AI added camera shots nobody asked for. See [legacy/V45.md](legacy/V45.md).
