# Double jump

A second jump in the air. **No clip exists yet** (🔴 for every character in [../../ANIMATION_STATUS.md](../../ANIMATION_STATUS.md)), the character simply pushes off the air (Dawid: "it's a game"); how depends on the character, e.g. blue pushes off with the spear, green kicks off with the legs. Who has one is explored later; see [../../OPEN_QUESTIONS.md](../../OPEN_QUESTIONS.md). This page gives the rules any version must follow.

Nearest reference: the rise of v44 `jump` ([../img/jump_phases.png](../img/jump_phases.png)) and the air loop of `air0` (frames 24-31 in [../img/patterns/air_attacks.png](../img/patterns/air_attacks.png)).

## Phases
| Phase | What happens | Start range (ticks) |
|---|---|---|
| From the air | Starts in the current air pose and keeps horizontal velocity | |
| Gather | Legs tuck, arms pull in (a mid-air crouch) | 3-6 |
| Kick / extension | Legs extend fast downward, arms up: the "push" against nothing | 2-4 |
| Rise | Like a normal rise, often shorter | 8-14 |
| *Flip* | Optional rotation; head and shoulders lead | 6-12 |
| Then | Normal apex, fall and landing ([standing-jump.md](standing-jump.md), [landing.md](landing.md)) | |

## Rules
- "Magical acceleration needs a visible source" ([../MOTION_RULES.md §4](../MOTION_RULES.md#4-the-jump-rule) point 6): the gather and kick, an effect burst, or both.
- Start state: never return to a stance pose in the air.
- The extension law still applies: in a leg push the legs straighten during the push, not after.

## Weapon (red)
Sword stays in the right hand; in a flip it stays behind the head ([../MOTION_RULES.md §3](../MOTION_RULES.md#3-red-sword)).

## Characters
To be decided per character (who has a double jump at all is open).

## Common mistakes
- Gaining height with no gather or source.
- Resetting the pose to the first jump's take-off.
- Losing horizontal momentum.
