---
name: review-animation
description: Review a Stickframe animation (your own or someone else's) silhouette first, then without and with effects, and report a list of problems with frame numbers. Use when asked to check, review or critique an animation, or before showing one to Dawid.
---

# Review an animation

This is WORKFLOW stage 13 (ラッシュ / リテイク). The rules are in the docs; this skill is the order of checks. Output is a **list of problems with frame (or tick) numbers**, each tied to the rule it breaks. Don't fix things silently while reviewing; report first.

## 1. Know what it should be
- Read [docs/animation/MOTION_RULES.md](../../../docs/animation/MOTION_RULES.md), the matching pattern in [docs/animation/patterns/](../../../docs/animation/patterns/README.md), and the approved storyboard if there is one.
- Note which phases the pattern expects and their rough lengths.

## 2. Render
With the plugin: `get_animation` for keys, timing and events; `render_contact_sheet` twice: once **without effects and camera**, once with. `check_animation` for the automatic diagnostics (foot sliding, CoM outside support on static frames, weapon arc reversals, sudden side swaps, ±180° wraps, events not bound to keys). See [docs/AI_AND_MCP.md](../../../docs/AI_AND_MCP.md).
For v44 prototype clips: dump frames with the scripts in [tools/doc_images/](../../../tools/doc_images/README.md) (`dump.js`, then `cs2.py` for a contact sheet).
Open every image you render and look at it.

## 3. Check in this order
1. **Silhouette** (no effects, no camera, ideally filled shapes): does each key pose read? Does the weapon stick out of the body shape? ([12_PRINCIPLES §3](../../../docs/animation/12_PRINCIPLES.md#3-staging))
2. **Phases and timing**: are all the pattern's phases there? Charge long, strike fast? Holds where the viewer must read? Too even = mechanical.
3. **Weight**: hips lead; CoM inside the support on held frames; contacts don't slide (mark a fixed ground point); landings absorb over several frames.
4. **Rules for the move**: jump rule (legs straighten with feet on the ground, never leave with bent legs), red's sword (right hand, right shoulder, behind the head in turns, left hand only for power moves), attack rules ([MOTION_RULES §3-5](../../../docs/animation/MOTION_RULES.md#3-red-sword)).
5. **Arcs and weapon continuity**: tip path without kinks or reversals; no side flips.
6. **Left/right pair**: the other facing is its own animation; the weapon stays in the anatomical hand (red: right hand, behind the head and body when facing left) and its draw order is right in every frame ([MOTION_RULES §5](../../../docs/animation/MOTION_RULES.md#5-attacks)).
7. **Effects and camera**: turn them on one by one. Smears only on fast frames, never on holds or covering the impact; impact is a multi-frame sequence; the action stays visible at peak brightness; **flash safety** (best effort): count flashes per second (aim for 3 or fewer, red worst) and large high-contrast stripes or swirls; report as a warning ([PRINCIPLES](../../../docs/animation/PRINCIPLES.md#flash-safety-photosensitivity)).
8. **Style**: nothing outside [docs/STYLE.md](../../../docs/STYLE.md).

Use the diagnostics table ([MOTION_RULES §6](../../../docs/animation/MOTION_RULES.md#6-diagnostics-what-dawid-sees--what-to-check-first)) to translate Dawid's words ("floats", "waves a fan", "suddenly flips"...) into the check to run first. [WORKFLOW §13](../../../docs/animation/WORKFLOW.md) maps each problem to the stage that fixes it.

## 4. Report
One line per problem: `frames a-b · what is wrong · rule it breaks (link) · stage that fixes it`. Most important first. Then a short list of what works. If something is a matter of taste and not a rule, say so and ask Dawid.
