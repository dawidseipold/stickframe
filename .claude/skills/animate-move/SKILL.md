---
name: animate-move
description: Animate one move or clip for a Stickframe character (walk, jump, attack, block, taunt...). Use when asked to create, redo or change an animation. Writes a storyboard first and stops for Dawid's OK before making keys.
---

# Animate a move

Follow the studio order in [docs/animation/WORKFLOW.md](../../../docs/animation/WORKFLOW.md). This skill only says which docs to read at each step and where to stop; the rules themselves live in the docs.

## 1. Read (every time, even for a small move)
1. [docs/animation/PRINCIPLES.md](../../../docs/animation/PRINCIPLES.md) and **look at every image** in `docs/animation/img/` (open the PNGs).
2. [docs/animation/MOTION_RULES.md](../../../docs/animation/MOTION_RULES.md): Dawid's concrete rules. They win over generic advice.
3. The matching pattern in [docs/animation/patterns/](../../../docs/animation/patterns/README.md), including its per-character notes and common mistakes.
4. For a topic you haven't animated before: the matching section of [docs/animation/RESOURCES.md](../../../docs/animation/RESOURCES.md) and of [docs/animation/12_PRINCIPLES.md](../../../docs/animation/12_PRINCIPLES.md).
5. The character's facts: [docs/STYLE.md](../../../docs/STYLE.md), [docs/CHARACTER_MODEL.md](../../../docs/CHARACTER_MODEL.md), [docs/PHYSICS.md](../../../docs/PHYSICS.md), the slot in [docs/ANIMATION_STATUS.md](../../../docs/ANIMATION_STATUS.md).

If anything about the move is unclear (which slot, light or heavy, what the move is for, a weapon grip the docs don't define), **ask Dawid before going on**. Don't invent features, shots or style changes.

## 2. Script and storyboard (Gate A): then STOP
Write, in the message to Dawid:
- One sentence: what the move is and what the viewer must feel.
- The storyboard: one line per phase, taken from the pattern's phase table and adapted to the character: what the viewer learns, where the weight is, what drives the motion, the planned length in ticks.
- The key poses you plan (names only) and which phases are tame (held) and which are tsume (fast).
- Open questions.

**Stop and wait for Dawid's OK.** Do not make keys before he answers ([CLAUDE.md](../../../CLAUDE.md), WORKFLOW Gate A).

## 3. Keys, timing, breakdowns (Gate B)
WORKFLOW stages 4-6. With the plugin's MCP server ([docs/AI_AND_MCP.md](../../../docs/AI_AND_MCP.md)):
1. `get_animation` / `list_animations` to read what exists; `import_reference` if Dawid gave a reference.
2. Keys at the extremes with `set_pose` + `add_key` (contact, compression, extension, apex, impact...). Only the keys the move needs: too many keys flicker.
3. Timing with `move_key` and `set_hold` in drawings / ticks, never raw milliseconds. Mix 1s/2s/3s on purpose: holds and wind-ups slower, strike on 1s.
4. Breakdowns where a transition is big or must not be a straight line (arcs, overlap).
5. Check the other facing: it is the same animation with the character turned 180° and seen from the other side (not a mirror). Look at draw order where the weapon passes the head or a limb (red's sword stays in the right hand), see [MOTION_RULES §5](../../../docs/animation/MOTION_RULES.md#5-attacks). There are no back attacks.
6. `render_contact_sheet` **without effects and camera**, open it, check it against the pattern and MOTION_RULES (jumps: legs straighten while the feet are on the ground).
7. Show Dawid the contact sheet / playback. **Stop for Gate B.**

## 4. Inbetweens, physics, exaggeration, effects, events
WORKFLOW stages 7-11, in that order: `set_spacing` + `generate_inbetweens`, `apply_balance`, exaggeration lane and smears (only on fast frames), FX and impact sequence, `add_event` bound to keys. Camera only if Dawid asked for it.

## 5. Check before showing (Gate C)
Run the [review-animation](../review-animation/SKILL.md) skill on your own work: `check_animation`, silhouette first, without effects, then with. Fix what it finds, then show Dawid with the frame numbers of anything you are unsure about. Update [docs/ANIMATION_STATUS.md](../../../docs/ANIMATION_STATUS.md) in the same PR.

## Before the plugin exists
Use this skill to produce the storyboard and the timing plan only (step 2), as text and, if useful, a picture made with [make-doc-image](../make-doc-image/SKILL.md).
