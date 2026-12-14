# Overview

## What it is
Stickframe is an editor for the animations and moves of stickman fighters. One timeline holds both:
- **the look**: poses of a simple stick rig on keyframes, the timing between them, generated inbetweens and smear effects;
- **the gameplay**: the move's frame data (startup / active / recovery), hitboxes and hurtboxes, and the move's rules (for specials: charges, cooldowns, where it can be used, costs ...).

Authoring both in one place means the animation and the frame data can never drift apart: the frame where the sword is extended is the frame the hitbox is live.

## Who it is for
- Animators and designers of a fighting game who want a fast, focused tool instead of a general 3D package.
- First user: the team of *The Destroyers*, a local 1v1 2.5D fighting game in Godot with stickman characters.

## Why a separate project
- It is useful beyond one game, so it lives in its own repository and is owned separately from any game that uses it.
- A game only **consumes** what Stickframe exports (data files, and a small runtime / importer for the engine). The game repository references Stickframe (e.g. as an addon or submodule) instead of copying it.

## Main parts
1. **Rig and pose editor**: a stick figure skeleton (head, spine, arms, legs, weapon), posed per keyframe.
2. **Timing**: keys held "on 1s / 2s / 3s" like hand-drawn animation, so poses snap instead of sliding, at any game frame rate.
3. **Inbetweens and spacing**: generated poses between keys, eased with spacing charts (even, favour a key with 1/2, 1/4, 1/8 ...).
4. **Smears and effects**: smear frames and trails from the speed of a limb or the weapon tip.
5. **Move data**: frame data, hitboxes / hurtboxes and move properties on the same timeline.
6. **Combos and skills**: how moves connect (chains, cancels, launchers) and skill rules (charges, cooldowns, states, costs).
7. **Preview and export**: play it back at game speed, then export for the engine (Godot first).

## Where it runs
- A **browser version** is the first prototype (in progress).
- An engine-side part for Godot: importing the export and playing it in the game with the same timing. Whether the editor itself also lives inside Godot is an open question.
