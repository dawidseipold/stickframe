# Editor and UI

Dawid looks at this UI for hours. If it is ugly or annoying, nobody wants to animate. The v45 prototype worked but was "slop": hard to find things, hard to click. This doc sets the bar and lists what must exist.

## Quality bar
- **Findable:** every action is in one obvious place, grouped by task (Move, Pose, FX, Camera, Events, Notes). Search for commands (a command palette) and for clips.
- **Calm:** dark, consistent theme (`SFUiStyle`, `SFUiKit`); one accent colour; clear hierarchy; no walls of buttons; tooltips on everything; icons with labels where space allows.
- **Direct:** grab a limb in the viewport and move it; drag keys on the timeline; scroll to zoom; space to play. Few modal dialogs.
- **Fast:** no waiting on common actions; preview updates live while dragging.
- **Safe:** unlimited undo/redo (Godot's `EditorUndoRedoManager`), autosave, nothing destructive without a clear undo.
- **Consistent with the game:** what plays in the editor is exactly what the game shows (same evaluator, same renderer).
- Shortcuts must not fire while typing in a text field.

## Layout (main screen)
Built in #6 (Dawid approved the mockup on 2026-12-19); this is the Pose workspace, the Direct and Bake workspaces are under [Modes](#modes). Panels are docked to the edges, never floating over the stage.
```
┌──────────────────────────────────────────────────────────────────────────────┐
│ Top bar: Pose|Weapon|Direct|Bake · undo/redo · Side Other-side Front Back 3D │
│ Top · frame · grid · forces · pixel look ▾ · problems ····· clip · save open │
├───────────────┬───────────────────────────────────────────┬──────────────────┤
│ Library       │                 Stage                     │ Inspector         │
│ Clips | Poses │  3D set (free view) or a 2D view,         │ character ▾ ·     │
│ search, ▾ who │  styled preview toggle (3D ↔ pixel bake), │ joint · frame     │
│ +             │  gizmos, onion skin, trajectories         │ Pose · Timing ·   │
│ flat list,    │                                           │ Motion · Physics ·│
│ character tag │                                           │ Events · Chain    │
│               │                                           │ (wide: 2 columns) │
├───────────────┴───────────────────────────────────────────┴──────────────────┤
│ Transport (icons) · frame / tick · Key ▾ · Hold ▾ · Marker ▾ · Frames ▾ ·    │
│ zoom · ⚙ (drawings/s, holds)                                                  │
│ Timeline: keys with hold length, breakdowns, markers, event lanes, charts     │
├──────────────────────────────────────────────────────────────────────────────┤
│ Status: mouse/key hints as chips · last message                               │
└──────────────────────────────────────────────────────────────────────────────┘
```
- **Library:** Clips and Poses are flat lists. Characters are not folders: each clip and pose names its character (a coloured tag), and the filter shows one character. A new clip or pose gets the character on the stage; picking another character in the inspector reassigns the clip. It finds every clip and pose under the library folder (`SFPosingSettings.library_root`, default `res://stickframe`).
- **Less text, more icons:** tools are icons or tiles with a short label; every control keeps a full tooltip. Pins are a clickable figure. Rare actions sit in dropdowns (Key ▾, Hold ▾, Marker ▾, Frames ▾, ⚙).
- **Visual, grouped UI (Dawid, 2026-12-19, applies to every new panel):** build controls visually, not as a pile of buttons, texts and number fields. Things that belong together are grouped in one sub-component (a card, a figure, a strip), each sub-component in its own class; pick from pictures (icon switches, the clickable figure) before text; numbers that are rarely touched fold away in their own group. Example: each contact is a card (kind icon, name, hold switch, catches figure, placement folded).
- **Scroll areas never shift the content (#112).** Every vertical scroll area is made with `SFUiKit.vscroll()`: the scrollbar's width is always kept free and the bar shows only when there is something to scroll.
- **Inspector tabs by task (#196):** **Pose** (pins, contacts, pose tools, joints and hips, weapon grip, exaggeration (2D), reference photo), **Timing** (spacing chart and the whole pose's inbetween mode; per body part folded: click a part on a figure (`SFPartFigure`), then its mode in a strip; parts with their own mode are blue), **Motion** (walk / run / jump to the next key, steps, the flight under the playhead, second hand), **Physics** (this pose's feet load, effort and body; physics layer with the per-part tuning folded; balance assist; anime cheat; ragdoll; whole clip), **Events**, **Chain**. No tab should need much more than one screen at 1600x900.
- **One class per tab (#196):** each inspector tab is its own class in `editor/posing/panes/` (`SFPosePane`, `SFTimingPane`, `SFMotionPane`, `SFPhysicsPane`, `SFEventsPane`, `SFChainPane`); the workspace keeps the state and the public API.
- **Fold cards (#196):** groups are `SFFoldCard`s (`SFUiKit.fold`): the same small capital title as a section, a chevron, a summary on the right that stays readable when folded ("off", "frames 12-18", "all like the whole pose") and actions on the right (the ragdoll's switch, exaggeration's layer switch). Rarely used groups start folded; a card that is switched on (ragdoll) opens once.
- **Spacing:** roomy padding and section gaps, all in `SFUiStyle`.
- **Ultrawide:** when the workspace is wider than `SFUiStyle.wide_threshold`, the library and inspector grow, the library shows clip lengths and the Physics tab becomes a column of its own next to the inspector.
- The Weapon workspace keeps its own panels for now; it uses the same theme.
- The **Viewport** shows the 3D set with a free-view camera (fly with WASD + mouse, orbit, frame selection) or looks through a shot camera. A toggle shows the **styled pixel result** live, side by side or overlaid.
- The styled pixel result (#23) shows on the stage as **Pixels only**, **Overlay** (see-through over the clay) or **Corner** (small, beside the clay); Tab switches it on and off. It uses the game's pixel density at the focus, so what you see is what the bake gets.
- Facing/direction switches take little space (v45 feedback).

## Modes
0. **Simple** (#228, the first tab and the default): the easy way to animate the v44 stickman: clips, a stage with joint handles and camera follow, one row of keys, play. See [STICK_MODEL.md](STICK_MODEL.md) §6. The modes below are the advanced ones.
1. **Animate:** pose, key, time, curves, physics layer, exaggeration, FX, events.
2. **Direct:** place cameras and shots, filters, cuts, second actor, background (see [CAMERA_DIRECTOR.md](CAMERA_DIRECTOR.md)). Built in #35 as the third workspace (Pose · Weapon · Direct): scene panel (actor cards, camera list) | stage | camera card (Lens, Follow, Look at, Rail, Shake, Pixels folded), transport with Key / Auto key, and a scene timeline with one lane per camera. #36 adds Cut / Slow-mo / Hold in the transport, Shots and Time lanes on the timeline, shot and time-span cards above the camera card, and Program (the edited picture). #37 adds the camera card's Film group (filters, style flags) and Shutter end with a shutter card.
3. **Bake:** choose outputs (angles/directions, resolution, palette), preview the sheet and the game animation, export (see [RENDERING.md](RENDERING.md)). Built in #196 as the fourth workspace (Pose · Weapon · Direct · Bake, `editor/bake/sf_bake_workspace.gd`): character and its clips from the library with checkboxes (All clips) | preview (Animation plays the baked game animation on 60 ticks a second with `SFSpritePlayer`, at the largest whole zoom, Right/Left facing, pause; Sheet shows the whole sheet) | the character's bake profile in fold cards (Camera, Look, Canvas, Effects, Smooth frames, Sheet, Output; summaries when folded; Save writes it into the character file). Bar: **Bake N clips**, progress, one result row per clip (frames, ticks, file, warnings, Show). The Pose workspace's bake button still bakes the open clip.

## Feature list (carried over from v45 and extended)
| Area | Must do |
|---|---|
| Library | Characters, clip categories with icons, search, combo marker. Template vs own copy. New clip from the current pose. Transfer a motion from one character to another as a starting point. |
| New character | Name, colour, weapon, body parameters with an instant preview ([CHARACTER_MODEL.md](CHARACTER_MODEL.md)). |
| Problems | Every problem of the clip in one list (#106, #113): lost keys, joints past their limits on a key (one row per key), strength, balance and ground, moves in the air. Grouped, each row with its frame; a click moves the playhead there, selects the joint and scrolls the timeline to the frame and the warnings lane. A warning badge with the count in the top bar opens it; the Forces readout links to it. No "see X" text without a link. |
| Player | Playback speed, loop, step, grid, background colour switch, fit, bone visibility, onion skin 1-12 frames, trajectory of any joint or the weapon tip. Done in the Pose workspace (#16): speed ¼× ½× 1× next to the play buttons (1× = game speed, the same ticks the bake draws), loop on/off with a loop range (from/to the playhead, drawn on the ruler), Alt+←/→ steps one game tick, A/B compare with the saved version or another clip (B in pink over A with lines to the joints that differ, or side by side; the readout names the joint that differs most). |
| Timeline | Walk / run between keys (#105): the Motion tab's card fills the way from the playhead's key to the next (gait Auto/Walk/Run/Jump, extra time, arms folded away; Fill, Keep as breakdowns, remove); a band with the gait and rings for the proposed drawings on the timeline. Thumbnails, per-key hold, phases, combo parts, in/out, apex, return, cancel windows, A/B diff, zoom. Keys show animation timing (holds in 1s/2s/3s at the chosen rate) and the matching game ticks. |
| Pose | Drag joints (IK) and the whole body by the hips, bone lengths per clip where allowed, spine bend, support selection (both feet, one, none), mirror, copy/paste pose, pose library. |
| Layers | Front/back limb order, shadow side, gaze, weapon draw order, per frame or per clip. |
| Weapon/item | Leading hand A, optional second hand B, snap, hand-over, rotate, draw order, weight. Two-handed grip stays connected. |
| A/B | Compare original and edited, or two clips, in the main player, overlay or side by side. |
| Physics | Blend 0-200 %, instability, exaggeration, mass and inertia; remembered per character ([PHYSICS.md](PHYSICS.md)). |
| Curves | Hips X/Y, computed speed, weapon angle (with wrap-around), spine, time remap. Jump to frame, smooth. |
| FX | Isolate body smears, steel trails and fire; reset history at cuts; manual overrides; impact frames, shake, flash ([FX.md](FX.md)). |
| Events | Lanes for phases, cancel windows, effects, sounds, custom events and variables ([EVENTS.md](EVENTS.md)). Done in the Pose workspace (#27): an Events tab in the inspector (add buttons per type, lane rows, the selected event as a card) and events picked, dragged and resized on the timeline ([EVENTS.md §1](EVENTS.md#editing-events-27)). |
| Notes | Notes pinned to character, clip, frame; original vs edit; a text report of all notes. |
| Save/export | Project resources, single frame PNG, sprite sheet + timing, FX layers, game animation. |

## Storyboard view
A strip of the clip's keys with their between-notes, phase colours and planned ticks; play it as a rough animatic; run motion inference per gap and accept or reject the proposals ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md#storyboard-keys-and-motion-between-keys)). Physics overlays in the viewport: centre of mass, support polygon, joint effort.

## Transitions tester (from v45)
Pick clip A and B, number of repeats, transition length, preview, reverse order, jump to the join, then save the result as a recipe (not as a copy of every pair). Use cases: run ×3 → walk; stance → run start → run; run → brake → turn → run start; run → run jump → air attack; hang → look up → look back.

**Built (#18): the Chain tab** of the Pose workspace inspector (`editor/timeline/sf_transitions_panel.gd`).
- **Clips:** one card per clip (A, B, C...): the clip from the library and how many times it plays in a row. Between two cards sits their **transition** in drawings (0 = a straight cut; any length can be typed). **+** adds a clip, the swap button reverses the order (each transition stays between the same two clips).
- **Preview:** while the tab is open the stage shows the result instead of the clip being edited, and posing and keying are off (Space plays, ←/→ step, Shift+←/→ jump between joins). Play loops; the scrubber and the frame readout (which clip and repeat is on screen) sit in one card with the **joins** as chips that jump to them. The camera follows the figure (switchable), so a run ×3 stays in view. Another tab gives the stage back to the clip.
- **Recipe:** name, new, open, save. Saved into `<library>/recipes/<name>.tres` as an `SFRecipe` that only names the clips, so a changed clip changes every recipe. The clip open in the editor plays with its unsaved edits.
- How it plays: `SFRecipeTiming` ([ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md#clips-sequences-and-recipes)).
- Not yet: the physics, exaggeration and ragdoll layers of each clip (keys, inbetweens, steps, flights and walks/runs play), air cut and cancel windows as join points, a root lock (in place).

## Markers on a clip
- **In / Out:** usable part for chaining; the clip may contain a lead-in and a return.
- **Air cut:** leave a jump into an air action before landing.
- **Cancel window:** ranges where the next move may start (game rules decide when it is legal).
- **Return:** start of the return to base pose; lets you cut the tail or split the clip.
- **Root motion:** world displacement over time, separate from body sway and camera movement.

## Shortcuts (initial)
Space play/pause · ←/→ step · Alt+←/→ step one game tick · Shift+←/→ jump to key · K set key · D duplicate key · Ctrl+C/V copy/paste pose · Ctrl+Z / Ctrl+Shift+Z undo/redo (in the Pose workspace undo first goes back to the frame the edit was made on, so it only ever changes that key, #111; loading another clip clears the history) · F frame selection · Tab toggle styled preview · Ctrl+P command palette. Shift while dragging rotates the end segment.
