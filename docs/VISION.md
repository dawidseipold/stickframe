# Vision

## One sentence
Stickframe lets one animator stand inside a 3D set with a camera, pose and time a stickman like a 2D anime key animator, and get game-ready pixel sprites plus the gameplay events of every move, without ever drawing a frame by hand.

## Why it exists
- Hand-drawn or hand-keyed 2D frames did not reach the quality bar. The browser prototype (v45) proved the style and the workflow, but its motion and effects were not good enough: "my moves look unprofessional, the AI's look inhuman" (Dawid, 2026-12-15). Motion has to come from a body that has **weight, balance and physics**, then be **styled** like 2D animation.
- A fighting game needs the animation and its gameplay data to be one thing. The frame where the kick lands must be the frame that launches the opponent. Authoring them on one timeline, inside the game engine, removes the drift.
- Effects (smears, impact frames, fire, explosions) must be **generated from what happens** (speed, acceleration, hit force), so they move every frame and always fit the motion, and can still be tweaked by hand.

## The pipeline in one page
```
            ┌──────────────── Stickframe (Godot editor plugin) ────────────────┐
            │                                                                  │
 parametric │  3D set ──► keyframes on a timeline (timing on 1s/2s/3s, ticks)  │
 stickman ──┼─► spacing curves ──► generated inbetweens                       │
 (height,   │  balance / physics layer (CoM, weight, counterbalance, % blend)  │
 limbs,     │  2D exaggeration layer (stretch, squash, smears)                 │
 weight)    │  FX from motion (smears, impact frames, fire, particles)         │
            │  camera director (free view, cameras on timeline, filters)       │
            │  gameplay events on the same timeline (damage, launch, custom)   │
            │                                                                  │
            └───────────────┬──────────────────────────────┬───────────────────┘
                            │ bake                         │ runtime addon
                            ▼                              ▼
            pixel-art sprite sheets in the        live 3D stickman rendered in the
            house style + a game animation        same style for things that can't
            resource with timed events            be baked: ragdoll, hit reactions
                            │                              │
                            └──────────────► The Destroyers ◄──────────────┘
```

## What "good" means
- **Readable without effects.** Turn off fire, smears and camera: you still see the character's intent, where the momentum comes from, when the feet leave the ground, what turns the body, how balance returns.
- **Weight.** A heavy sword pulls the body; swinging it back moves the chest forward and lifts a leg to rebalance. A fat character runs differently from a thin one.
- **Anime timing.** Charge long, strike fast. Holds that keep living. Multi-frame impact sequences, not one flash.
- **One look.** Every bake matches [the style](STYLE.md): flat colour, darker far limbs, shadow-only faces, chunky pixels at the target size.
- **Easy and pleasant to use.** Dawid spends hours in it. The UI must be clean, findable and fast (the v45 UI was called "slop"; see [EDITOR_UI.md](EDITOR_UI.md)).
- **AI-friendly.** An AI agent can drive the plugin through MCP, make keyframes from references and fill inbetweens using the documented principles, and look at the pictures in these docs while doing it.

## Not goals (for now)
- A general 3D animation package. Stickframe does stickmen for one style.
- A public product with onboarding docs. A separate docs site may come much later.
- Motion capture as the main source of motion. Dawid keys poses; the tool adds physics and inbetweens. (Importing reference motion is an open question, see [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).)
