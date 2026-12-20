# Animation system

How a pose becomes motion. The goal is 2D anime feel on a 3D body: keys and timing are chosen by the animator, everything between them is generated and can be overridden.

Read [animation/PRINCIPLES.md](animation/PRINCIPLES.md) for the *why*; this file is the *how*.

## Evaluation stack (per frame)
```
1. Keys            poses the animator set (or the AI proposed)
2. Timing          where each key sits; holds; stepped playback rate per section
3. Spacing         curve between two keys (presets + Bezier) → generated inbetweens
4. Breakdowns      optional extra poses that shape an arc between keys
5. Physics layer   strength and load, automatic stabilisation, CoM correction, weight drag, secondary motion (blend %)
6. Exaggeration    2D cheats: stretch, squash, limb/neck/head scale per frame
7. Overrides       hand-fixed inbetween poses win over generated ones
8. Root motion     world displacement extracted or authored separately
→ final pose → FX (from motion) → camera → stylised render
```
Every layer can be muted to compare (A/B), and every layer is deterministic.

## Time model
- The **authoring rate** is chosen per clip (e.g. 24 or 30 "drawings" per second). Keys and inbetweens live on that grid; holds are counted in drawings: **on 1s, 2s, 3s**.
- The **game rate** is 60 ticks/s. The timeline shows both: drawings and ticks (and ms as a read-only helper; ms is never the main unit).
- **Stepped playback:** the bake holds each drawing for its ticks, so the game looks stepped like anime at any render FPS. Sections can switch to 1s for very fast actions and back.
- A key's hold sets how often a new drawing comes from that key to the next one (on 2s: every second frame); the last key stays on screen for its hold, which ends the clip (`SFClipTiming`, #14).
- Inserting inbetweens shifts later keys; events are bound to **keys or named moments**, not to raw frame numbers, so they move with the motion.

## Keys
- A key stores the full pose: root transform, bone rotations, IK targets (hands, feet, weapon), gaze target, weapon grip state, support state (which feet are planted), per-bone exaggeration.
- Key types: **key** (story pose), **breakdown** (shapes the arc), **inbetween override**.
- Copy, paste, mirror (respecting the dominant hand; for symmetric poses only, the other facing is the same animation seen from the other side), pose library.
  - Done in the Pose workspace (#13): Copy / Paste tiles and Ctrl+C / Ctrl+V (pasting on a key updates the key, undo restores it); Mirror swaps the body's left and right while weapons stay in the hand that holds them (red's sword stays in the right hand, that arm takes the left arm's mirrored pose).
  - Onion skin (#13): the Onion switch in the timeline bar draws the bones of up to 12 frames before (red) and after (green) the playhead, fading with distance; counts in its pop-up. Off during playback. Colours and opacities are workspace settings.
- A key can carry a **between-note**: what happens from this key to the next (see below).

## Spacing and inbetweens
- Per transition: preset chart or custom Bezier. Presets: even, slow-in/slow-out, favour A, favour B with halving (1/2, 1/4, 1/8 ...), snap (almost all motion in the last drawing).
- **Spacing charts (built, #15):** Timing tab → "Spacing chart" card: a line from this key (A) to the next (B) with a tick per drawn inbetween (counted on the key's holds). Presets fill the chart: halves towards this key, both keys or the next key, down to 1/2, 1/4, 1/8 or 1/16 (Williams' halving: the drawings next to the favoured key sit at 1/2, 3/4, 7/8 ... of the way, the rest evenly before them), Even, Snap. Dragging a tick moves that drawing (ticks never pass each other). The key then has `spacing = chart` and `spacing_chart`; parts with their own inbetween mode keep it. When the keys move and the number of inbetweens changes, the chart is resampled so its hand-made shape stays (`SFSpacing`). The inbetween modes (even, smooth, ease) show their own chart. Custom Bezier curves were not needed: the draggable ticks cover them.
- Charts are shown the classic way (a line with ticks) next to the curve.
- **Inbetween modes per body part (built, #96):** each key says how the pose moves to the next key: even, smooth (slow at both keys), ease in (starts slow) or ease out (ends slow), for the whole pose (`SFKey.spacing`) and, if wanted, per part (`SFKey.part_spacing`: torso, head, each arm, each leg, the figure's place, the weapon in the hand). One arm can move smoothly while a leg eases in (Dawid, 2026-12-18). Pose panel: "Inbetweens (this key → next)". The halving and snap presets and hand-made charts are the spacing charts below (#15).
- Rotations interpolate along arcs (quaternion slerp with a chosen direction), never through the body; the weapon angle keeps its rotation direction unless the animator reverses it on purpose.
- Each bone takes the shorter arc of its orientation in the body, not relative to its parent: when the upper arm swings far but the forearm and the weapon keep pointing the same way, they keep pointing that way through the inbetweens instead of spinning a full turn (`SFPoseBlend`, #14).
- Contacts are preserved: a planted foot stays at its world position through inbetweens; hands on a two-handed grip stay on the weapon.
- **Second hand letting go (built, #96):** when a key holds the weapon with both hands and the next key doesn't, the second hand stays on the handle until "lets go at" (share of the way, `SFKey.release_at`, default 30 %), then moves smoothly to its pose in the next key. The other way round it reaches the handle at "grabs at" (`SFKey.catch_at`, default 70 %) and holds on (Dawid, 2026-12-18). Inbetweens carry how far it is off the handle in `SFPose.grip_release`.
- **Arc check:** the editor can draw the path of any joint or the weapon tip; spikes and zig-zags are flagged.

## Steps between keys (built, #102)
(Dawid, 2026-12-19.) People lift a foot to move it; they don't slide it along the floor. One key with both feet down is enough for a step: no extra "foot up" key (`SFFootStep`).
- **When.** A foot on the ground in two keys in a row (neither airborne) but at places more than `min_step` (8 cm) apart steps: it leaves the ground, travels on an arc above the straight line and lands on its spot in the next key. A foot that stays where it is stays planted; one that moves less than a step shuffles along the ground. Flights (#89) are untouched.
- **Both feet moving.** They step one after the other, the rear one (along the way the feet travel) first, so one foot is always down.
- **Timing and height (Auto).** The foot leaves at 10 % and lands at 90 % of the way (weight moves over before and after); the arc is highest at 40 % of the path (rises quickly, comes down softly). Height grows with the step's length and speed: 0.25 m per metre of step at walking speed, 0.45 at running speed, between 4 and 40 cm. All in `SFStepSettings` (Pose workspace: `step_settings`).
- **Spacing.** The foot moves along its arc with the leg's own inbetween mode when the key sets one (#96), else smooth.
- **Per key (Motion tab, "Steps").** Auto, Custom (height, lifts at, lands at, highest at; starts from what Auto did) or Slide (feet glide, for a shuffle or a slide). Stored on the key: `SFKey.step_mode`, `step_height`, `step_lift_at`, `step_land_at`, `step_peak_at`.
- **How.** Steps move the feet's pins; the rig bends the knee to reach them, so joint limits and the view-plane lock apply as for any pinned foot. Which feet of a key are on the ground is measured on the rig (`SFPoseStatics.get_grounded_ankles`); without the editor, a foot pinned in both keys counts as on the ground.
- Not yet: heel-off / toe-off roll of the foot during the step (the foot keeps the blended orientation).

## Contacts: floor, walls, bars, points (built, #118)
- **What.** Things hands and feet hold on to or stand on, placed per clip (`SFAnimation.contacts`): a **point**, a **line** (pipe, bar, ledge edge) or a **plane** (floor, wall). Pose workspace → Contacts → Add (Floor, Wall, Bar, Point), then place, turn and size it. Each contact lists which hands and feet it **catches**, so a landing can pull the feet onto the floor while the hand stays free.
- **Attaching (Dawid, 2026-12-19).** A hand or foot within `SFPosingSettings.attach_distance` (6 cm) of a contact that catches it attaches by itself to the **nearest** one: it is pinned to the nearest point, a foot on a plane stands flat on it. Dragging an attached end slides it along its contact; pulling it further than the attach distance away lets go. Switching its pin off by hand keeps it off the contacts **on that key** (`SFKey.attach_off`); switching it on again (or pinning it next to a contact) attaches it.
- **Hand hold (#124).** Each contact says how a hand holds it: **Flat** (the palm turns to face it and lies on it: walls, tables), **Grip** (the fist centre sits on it and the fist's axis runs along a bar: bars, pipes, handles) or **Auto** (planes flat, lines and points grip). The forearm turns about its length to help the wrist (within both limits). Feet always stand on it.
- **Panel.** Each contact is a card: kind icon and name, a Hand hold icon switch, a Catches figure (click a hand or foot), and Placement (place, turn, size) folded away.
- **Between keys.** The pose still stores plain pins, so feet on a floor step between keys with the steps module (#102): they stay planted unless the step needs a lift.

## Flight (momentum in the air)
(Dawid, 2026-12-18, #89.) In the air the body keeps the momentum it took off with; it never slides towards the next key on a straight line (`SFFlight`).
- **Detection.** Each key knows whether it is **airborne** (no foot on the ground, measured by the editor from the pose's contacts when a key is set, edited or a clip is loaded). A flight runs from the first airborne key to the next key on the ground (the **landing**). Air keys in between shape the body; the arc moves it.
- **What flies.** The centre of mass (body and weapon); the root and the pins move with it, so limbs keep what the keys say relative to the body. Take-off velocity = the velocity of the centre of mass over the segment into the first air key. Gravity = game gravity (1.8 g).
- **Mode per flight** (on the flight's first key, "Flight (jump)" panel):
  - **Fit to keys** (default, Dawid 2026-12-19): the landing key stays where and when it is. The arc leaves in the take-off direction (same angle up), moves at a constant horizontal speed so the frames between spread evenly up to the landing spot, and its gravity is whatever brings it down there (anime cheat). The panel shows the gravity and the speed against the take-off. If the take-off direction can't come down there, a constant-acceleration arc leaving with the take-off velocity is used.
  - **Momentum**: constant horizontal speed, game gravity. If the landing key is not where and when the arc lands, a **ghost** of the landing pose shows the real landing and **Move landing key** puts it there (later keys move by the same frames and distance).
  - **Landing spot**: the arc keeps the take-off direction and hits the landing key's spot; take-off speed and landing frame follow.
- The motion analysis lists every flight (mode, take-off, where it lands); a ballistic arc feels 0 g, so "moves in the air without support" only appears where an arc cheats gravity (Fit to keys).

## Locomotion (walk, run, jump between keys)
(Dawid, 2026-12-19, [#105](https://github.com/dawidseipold/stickframe/issues/105).) The animator keys the start and the goal; the editor fills the way with the character's walk, run or jump, fitting the steps so the last one lands on the goal key's feet.
- **Library per character** (`SFCharacter.locomotion`, `SFLocomotionSet`): cycles (walk, run; later sprint, jump phases, step up, turn). Each is a normal clip of one cycle (two steps, starting at the right foot's contact, travelling along +X) with the numbers measured from it: speed, step length, ticks per cycle, how long each foot stands, foot lift, hip bob, airborne. A hand-made cycle replaces a preset and is measured the same way.
- **Presets for every character** (decided): generated from a few parameters (`SFGaitParams`): speed as a Froude number of the leg (walk 0.25, run ~1.4; same number = same-looking gait on any leg), step length and foot lift in leg lengths, time on the ground, hip bob, lean, pelvis/chest twist, stance width, heel strike and roll over the ball. Cadence uses real gravity (red's v44 walk, ~0.5 s a step, matches it); game gravity (1.8 g) acts only in flights. A standing foot never slides; the heel lifts whenever the trailing leg couldn't reach the ground otherwise.
- **Arms** (decided): a hand that holds something doesn't swing. Each arm swings against the leg on its side or keeps the base pose; default per character (red: the sword arm holds, the free arm swings; green swings both blades a little), to be overridable per segment.
- **Choosing:** speed = distance / time; walk/run thresholds follow from the leg (Froude). Too little time: anime cheat (longer, faster steps) plus a warning. Too much time: the animator chooses (slower walk, walk then stand, stand then walk).
- **Built (part 3): filling the way between two keys** (`SFTravel` in the clip, solver `editor/locomotion/sf_travel_solver.gd`, Motion tab card **Walk / run / jump to the next key**):
  - Both keys stand on both feet. Speed = the hips' distance / the time. Below Froude 0.5 of the leg a walk, above it a run, unless the card picks one. The gait's numbers come from the character's library (the cycle's parameters, or what was measured on a hand-made cycle).
  - Footsteps: the step count and the first foot are chosen so the steps come closest to the gait's step length at that speed (longer when faster, step ∝ √speed). The last two steps land exactly on the goal key's feet, the ones before are spaced evenly, each foot in its own lane. A standing foot never slides: the heel strikes with the toes up, a trailing foot rolls up over the ball.
  - Timing: the steps share the time, each foot in the air for the gait's swing share (capped on slow walks, so the foot doesn't float); the last foot lands a moment before the goal key.
  - Body: the hips follow the middle of the feet, smoothed over one step, so they stay over the support and speed up with the first step and slow down with the last; bob, crouch, twist, lean and free arms fade in over the first step and out over the last. The keys' poses blend along the same progress. The hips ride lower where a leg couldn't reach. Arms per segment: as the character's cycle, swing or hold.
  - The result is a **proposed drawing on every frame** between the keys, never keys. They play and bake in place of the inbetweens while both keys are as they were; once a key changes they stop playing and the card says "Keys changed: fill again". **Keep** turns them into breakdown keys (feet in the air unpinned, like the cycles); the bin removes them. The timeline shows a band with the gait on the markers lane and a ring per proposed drawing.
  - Warnings on the card: anime cheat (faster than the character's run), too fast for a forced walk, very slow walk, walking backwards, a rise too high to step, feet not on the ground.
- **Built (part 4): starting, stopping, turning, steps up and down.**
  - Starting from standing the first steps are shorter (55 %, then 85 % of a full step); the step before the goal's last two is 80 %. The hips speed up and slow down with them because they follow the feet.
  - Turns: the body's facing turns with the progress from the start key's to the goal key's; each foot turns a share per step, at most 100° a step, so a bigger turn takes more steps. Turning on the spot (the hips stay within ~12 cm) takes as few steps as the turn allows and the feet may shuffle any way. A heel rolls about its own foot's axis.
  - Steps up and down: when the goal's feet are higher or lower and the rise is steeper than 1 in 10, it is a step with its edge half-way: footprints before it stay at the start's height, the ones after at the goal's. The swinging foot rises early to clear the edge going up and drops late going down; the hips follow the feet's height. A rise over 55 % of the leg is a jump (part 5) and is warned about.
- **Built (part 5): jumps.** Chosen on the card (Jump) or by Auto when the goal is higher or lower than a step (over 55 % of the leg).
  - Farther than a jump from standing (1.6 leg lengths): a walk or run (the same solver) brings the body to the take-off spot first, a jump's length before the goal.
  - Phases: crouch (0.22 leg, 0.2 s, torso leans in, free arms swing back), push-off (legs straighten, heels come up 40°, arms swing forward, 0.1 s), flight on a ballistic arc with game gravity (`SFFlight.default_gravity()`) whose top clears the higher end by 0.25 leg (knees pulled up, toes pointing down at first), landing on the goal's footprints, then the knees take the weight (a dip that scales with the landing speed) and come back up to the goal pose. Facing and posture blend from the start key's to the goal's during the flight, so a turn happens in the air.
  - Too little time: every phase is faster and the arc uses more gravity (anime cheat, warned with the factor). More time than a jump from standing needs: it stands first, then jumps.
  - Not yet: one-foot take-off and keeping speed from a run into the jump (the run-up stops, then jumps), a run-out after landing, jumps decided by the body's strength.
- **Built (part 6): physics pass.**
  - Step limit from the body: the highest step up is how far the thigh can lift (thigh × (1 − cos of the hip's bend limit, at most 95°)), capped at 0.6 leg (red: 42 cm). Higher → the card warns and Auto picks a jump.
  - Balance pass (on by default, `SFTravel.balance`): after the steps are planned, the hips move sideways and along the way so the balance point stays inside the standing feet. Model: the body is a mass at its centre (cart-table, balance point = centre − height/g × acceleration); the wanted balance point is pushed into the standing feet (2 cm margin) and the hips path is solved for all frames at once with both keys fixed (twice, at most 15 cm shift per frame).
  - Playback between proposed drawings follows a smooth curve (Catmull-Rom through the neighbouring drawings) for the root and the pinned feet, so the forces check doesn't see corners at every drawing.
  - The card's problems chip counts the forces check's warnings between the two keys and jumps to the first one.
  - Limits: the model ignores the swinging leg's momentum and up/down acceleration, so the forces check can still flag small tips, mostly when a foot lands (red's 1.5 m walk: worst 16 cm with the pass, 25 cm without).
  - Not yet (all): steps on real stage geometry (the edge comes from the keys only), a full-body balance solve.
- **Jump** (later part): chosen when the goal is higher than the character can step up, computed from the body (leg length, height, strength, balance), not a fixed height; the flight itself is `SFFlight`.
- Works in the animation editor only; the game may reuse it later.
- Current preset numbers and the tool that writes them: `tools/locomotion/make_presets.gd`.

## Exaggeration (2D layer)
- Per frame and per bone: scale/stretch along the bone, squash/stretch of torso and head, temporary longer neck or limb, small offsets. Examples: neck stretch on an uppercut hit, squash on a heavy landing, arm stretch at the end of a fast punch.
- Limits per character to keep the look consistent; defaults return to rest within a few frames.
- Applied after physics so physics never fights it; shown as its own lane on the timeline.
- **Built (#17): bone stretch.** A mark (`SFExaggeration`) on a frame holds bone → stretch (1 = normal) along the bone's length. Between two marks the values blend; after the last mark they settle back to normal over its `settle` frames (0 = only on its own frame); before the first mark there is none. With `keep_volume` (default) the bone gets thinner as it stretches (1/√stretch across).
  - It never changes the keys: edits, copy/paste, the forces analysis and joint limits all work on the keyed lengths. The figure shows the stretch on top when the frame is drawn.
  - How it is drawn: the bone's children move out along it (rest offset × stretch), so the joints below follow exactly. Only the bone's own surface is scaled: on a skinned body through a copy of its `Skin` (the stretched bone's bind pose), on the built stickman through the meshes on its attachment. Bone scales are not used, because children would inherit them and shear on a bent joint. Code: `core/deform/sf_deform.gd`.
  - Editor: the Pose tab's **Exaggeration (2D)** card stretches the bone of the selected joint on the playhead's frame (slider 50–200 %), sets how fast it settles, removes the mark, and switches the whole layer off and on (`use_exaggeration`; marks stay saved). Marks show as purple diamonds on the timeline's Markers lane with a bar for the settle.
  - The sprite bake draws the layer (#164, [RENDERING.md](RENDERING.md)).
  - Not yet: per-character limits, squash of torso/head as one control, small offsets.

## Layers and channels
- Body, weapon, face shadows (close-ups), gaze, draw order (front/back limb, weapon behind head when turning), FX lanes, events, cameras.
- A clip can borrow another clip's layer (e.g. reuse a run's legs with a different upper body) for prototyping.

## Clips, sequences and recipes
- A clip is one move or state. Sequences (combos, transitions, ult scenes) are **recipes** that reference clips with repeats, blend lengths and markers; editing a clip updates every recipe that uses it.
- Clips have markers: in, out, air cut, return, cancel windows, apex, contacts (see [EDITOR_UI.md](EDITOR_UI.md)).
- **Built (#18): recipes and how they play.** An `SFRecipe` is a list of steps (`SFRecipeStep`: clip path, repeats, transition frames into the next step); `core/anim/sf_recipe_timing.gd` (`SFRecipeTiming`) plays it:
  - A clip plays from its IN marker to its OUT marker (both included), else whole. OUT lets a loop leave out the drawing that repeats its first one.
  - Each clip starts where the one before left the figure: its root is moved along the ground and turned about the vertical onto the previous end, plus the way the root travels in the frames between them at the speed it had (the mean of the old and new speed). A run ×3 keeps running at an even speed; a stance stays put. Height stays the clip's own.
  - A transition of N drawings blends the last drawing of one step into the first of the next (slow in and out); between repeats of one clip there is none.
  - Frames are at the first clip's rate; other rates are sampled at the same time.
  - Nothing is copied, so the result is rebuilt from the clips as they are now. Editor: the Chain tab ([EDITOR_UI.md](EDITOR_UI.md#transitions-tester-from-v45)).

## Storyboard keys and motion between keys
(Dawid, 2026-12-15.) A storyboard in Stickframe is a row of keys, each with a **between-note**: what happens from this key to the next ("jumps up and back", "steps in and swings", "falls and rolls"). The note is the hint for the user or the AI.
- The **storyboard view** shows the keys as a strip with their notes and phase colours and can play them as a rough animatic (keys and simple inbetweens), like the preview boards made for red.
- **Motion inference:** for each pair of keys the tool compares contacts (which feet and hands are planted), root position and height, facing and time, and proposes the physical motion that connects them. Example: crouched with one hand on the ground and the sword raised, then in the air → a jump: it adds the compression and extension (legs straighten while the feet are on the ground), solves the take-off velocity from gravity, the height and the time, and keeps momentum in flight ([animation/MOTION_RULES.md §4](animation/MOTION_RULES.md#4-the-jump-rule)). Other transitions: step / walk, turn, fall, landing, wall push-off, swing with the weapon's weight (§ physics).
- The note picks between candidates when the keys alone are ambiguous (e.g. a jump vs a fall), either as free text read by the AI or as an action tag picked by the user.
- The result is written as **proposed breakdowns and timing** on their own lane, never over the keys; the animator accepts, edits or deletes them. The physics layer ([PHYSICS.md](PHYSICS.md)) then adds weight and balance on top.
- If the time between two keys is too short for the physics (a jump that would need an impossible take-off), the tool says so and proposes a time.

## Game-driven playback
For moves whose length depends on the game (jumps of different heights, falls), the clip is split into **phases** (take-off, rise loop, apex, fall loop, land) and the game chooses the phase by state, as in the game's existing design. The bake keeps phase boundaries and their events.
