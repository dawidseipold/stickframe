# AI and MCP

Stickframe is built so an AI assistant can help animate: make keyframes from references, add inbetweens following best practices, check poses, and run bakes. It does this through an **MCP server** that exposes plugin operations as tools. The AI is an assistant; Dawid directs and approves.

## 1. Rules for any AI working on animation
Mandatory, in this order (also in [CLAUDE.md](../CLAUDE.md)):
1. Read [animation/PRINCIPLES.md](animation/PRINCIPLES.md) and **look at every image** in `docs/animation/img/`.
2. Read [animation/MOTION_RULES.md](animation/MOTION_RULES.md) and [STYLE.md](STYLE.md).
3. Write a storyboard first (one line per phase or shot). Show it to Dawid for anything bigger than one move.
4. Never add camera shots, effects, render paths or style changes nobody asked for. Propose and wait.
5. Check results without FX and camera first (silhouette, feet, CoM), then with them.
6. Render a contact sheet and look at it before reporting. Report what you checked.

Lessons that led to these rules (December 2026 prototype work): hand-keyed AI motion looked "inhuman" and mechanical; an AI built its own renderer with a different style and added shots nobody asked for; a cinematic hid the action under FX. Don't repeat them.

## 2. MCP server
Lives in `addons/stickframe/editor/mcp/`. The editor runs a local server (localhost only, off by default, token required); an MCP bridge exposes it to AI clients.

### Tools (first version)
| Tool | What it does |
|---|---|
| `list_characters`, `list_animations` | Browse project data. |
| `get_animation` / `get_pose` | Read keys, timing, events as JSON. |
| `set_pose` | Set bone rotations / IK targets / pins on a key. |
| `add_key`, `move_key`, `set_hold`, `set_spacing` | Timing and spacing (in frames of the authoring rate). |
| `generate_inbetweens` | Run the spacing/breakdown generator on a range with a chosen preset. |
| `apply_balance` | Run balance assist and write it to the physics layer. |
| `set_note` | Write the between-note of a key (storyboard). |
| `infer_between` | Propose the motion between two keys from contacts, positions, time and the note ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md#storyboard-keys-and-motion-between-keys)). |
| `apply_stabilise` | Run automatic stabilisation on a range and write it to the physics layer ([PHYSICS.md §4](PHYSICS.md#4-automatic-stabilisation-dawid-2026-12-15)). |
| `add_event` | Add a gameplay event ([EVENTS.md](EVENTS.md)). |
| `check_animation` | Run diagnostics: foot sliding, CoM outside support on static frames, joint effort over 100 %, weapon arc reversals, sudden side swaps, ±180° angle wraps, events not bound to keys. |
| `render_contact_sheet` | Render frames (optionally without FX/camera) to PNG for the AI to look at. |
| `bake` | Bake sprites for an animation. |
| `import_reference` | Load a reference (video frames, image sequence, mocap file) as a ghost layer. |

Every write is an undoable editor action, grouped per tool call, so Dawid can undo an AI change in one step.

### Reference to keys
From a reference video: AI picks key poses at the extremes (contact, compression, extension, apex, impact), places them with the timing it reads from the reference, then asks for spacing and holds, never just evenly spaced frames. Optional later: a pose-estimation step (video → 3D joint guesses) feeding `set_pose`.

## 3. Existing Godot MCP projects (for research, licences to check)
- godot-mcp (tomyud1): https://github.com/tomyud1/godot-mcp
- Coding-Solo godot-mcp: https://mcpservers.org/servers/Coding-Solo/godot-mcp
- godot-ai: https://pypi.org/project/godot-ai/2.3.0/
- Godot Editor MCP (asset library): https://www.godotengine.org/asset-library/asset/5434
These control the Godot editor generically. Stickframe's server is domain-specific (poses, timing, bakes) and can run next to them.
