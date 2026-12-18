# Physics prototype (MuJoCo)

A throwaway Python prototype of the authoring physics in [docs/PHYSICS.md](../../docs/PHYSICS.md), used to find the behaviour and the numbers before the plugin's MuJoCo GDExtension exists. One engine (MuJoCo) for everything: balance, stepping, sword wobble, ragdoll and get-up. Not part of the plugin and not needed to run it.

The body is the character's MakeHuman body (`character.body` in tuning.json, default `red`; #87): joint positions, segment thickness and the weapon are measured from `core/model/bodies` by `export_bodies.gd` (-> `bodies/<id>.json`), and `mhmodel.py` builds the MJCF with the same joint and body names as before, so every controller runs unchanged. Segment masses come from the fitted shapes' volumes, scaled to the character's mass (red: 80 kg + 5 kg sword). Set `character.body` to `""` for the old generic body (80 kg, segment masses from PHYSICS.md §1, lengths from `body.length`).

Stickmen are superhuman (Dawid, 2026-12-15): the sword weighs and hits like 5 kg, but `character.strength_multiplier` (default 3.3 = 5 / 1.5) multiplies every muscle's torque limit over the real-human base table, so 5 kg feels to them like 1.5 kg feels to us. It scales strength only, not stiffness (stiffer motors made the balance worse). Each character can set its own multiplier.

## What it does
| Part | How | PHYSICS.md |
|---|---|---|
| Muscles | Every hinge is a position motor; its torque limit is the joint strength (`strength`), its stiffness `stiffness`. Gravity feed-forward on the upper body (muscle tone that holds a pose without sagging, still inside the limit). | §2, §3 |
| Balance | Legs by IK: planted feet stay put, the pelvis is pulled over the support (capped at `balance.pelvis_reach`). Ankle torque (`ankle_gain`, `ankle_gain_lat`) and a virtual force through the stance legs (`force_gain`) push the centre of mass back; the stance hips keep the pelvis upright (`posture_kp/kd`). | §4, §5 |
| Step reflex | Capture point (where the centre of mass would come to rest) leaves the support → step. Lateral fall: the foot on that side steps out; forward/back: the trailing foot steps through. The landing spot is the capture point predicted at touchdown (inverted pendulum) plus `step.overshoot`, re-aimed during the first `retarget_until` of the swing. | §4 |
| Grip | The sword is held in a hammer grip: the blade leaves the fist on the thumb side, the pommel on the little-finger side (`sword.grip`). The wrist only moves inside anatomical ranges around that grip (35 deg towards the little finger, 20 deg towards the thumb), so the blade can never end up "held from underneath". | CHARACTER_MODEL weapon creator |
| Contacts | Contact shapes match the drawn stickman (`body.collision`: big round head, thick limbs), so nothing drawn sinks into the floor. They carry no mass; masses and inertias stay on the thin segments. | §1 |
| Face hits | A punch on the head lands before the neck reflex: for `hit.surprise_time` the neck works at `hit.surprise_tone` of its strength, the head snaps, then the muscles bring it back. Scenes `face_jab`, `face_hook`, `face_uppercut`. | §8 |
| Wobble | The wrist's damping is set from the sword's inertia so the blade swings with damping ratio `wobble.damping_ratio` (0.13 = each swing ~66 % of the previous). The first swing is capped by the weak wrist (a long follow-through). When the blade lags its key, the elbow helps carry it back (`arm_assist`). | §3 |
| Ragdoll | On a big hit all motors drop to `ragdoll.tone_fraction` of their strength (slack muscles). The wrist is too weak to hold the blade up, so the sword lies flat. | §8 |
| Rest pose | Each character's rest pose (`rest` in tuning.json, `rest.py`): relaxed stance with soft knees (`knee`, `leg_reach`), loose arms, a firm neck. The controller holds a heading. Red's blade lies on his shoulder (explicit contact pairs, `body.collision.sword_rests_on`); the wrist is `resting_on` it, so it gets no gravity feed-forward and the shoulder carries the sword. `rest.tone` sets stiffness per group at rest; `rest.fatigue` is the three-compartment muscle fatigue model with joint-specific rates (Frey-Law et al. 2012): a rest pose must keep every group under its sustainable effort (about 9 %). | §4.1 |
| Get-up | Muscles only, no outside force, planned by sampling (`getup_opt.py`, `getup_opt` in tuning.json): predictive sampling as in MuJoCo MPC. The plan is joint targets at knots every 0.1 s; every 0.05 s the planner rolls out 64 noisy copies of the next 0.6 s from the current state (mujoco.rollout, C threads) and keeps the cheapest. The first plan is the keyed sit-up (elbows, hands) then a wide standing pose. Cost: head high above the feet, capture point over the feet, trunk upright, and once up: feet down and still, wide stance (left foot ahead and to his left), facing, pose near the guard. Calm motion: joint speeds are penalised (spine and neck x`head_vel_weight`, so the head doesn't flail), the noise is smooth (random values every `noise_dt`, interpolated), and a new plan must beat the current one by `switch_cost` so the body doesn't jump between plans. Seeded, so the result is exact. **Example clip** (DeepMimic-style, `reference`, `w_track*`): the planner also tracks one example get-up (`ref/getup_example.npz`: pelvis pose and joint angles at 60 fps) and starts from it. **Facing**: the example's yaw is turned smoothly between `yaw_turn_from` and `yaw_turn_to` so it ends facing `face_yaw` (0 = towards the opponent), and he turns while he comes up. **Handover**: as soon as he is up and steady (`handover_*`) the standing balance (`Balance`, holding his heading) takes over, blending the muscle targets over `handover` s. **Bake**: one plan per seed in `bake_seeds`, the best is kept (stands, then faces closest). The older keyed rise (`ragdoll.py`, `getup.rise_enabled`) stays off. | §8 |

## Results (2026-12-15, strength x3.3, hammer grip, drawn-size contacts)
- Pushes of 80 ms on the chest, game gravity 1.8 x, judged after 3 s: 8 of 12 caught (every 500 N push, 800 N back and to the sword side, 1100 N back and to the sword side). 800 N forward, 800 N to the free side, 1100 N forward and to the free side end in a stumble and a fall (`python3 grid.py "{}"`).
- The controller is sensitive: every model change (grip, contacts) flips single cases. Use `grid.py` to compare settings on all 12 pushes, never one scene.
- Wrist: a 1200 N knock on the blade swings it ~55 deg, then one long follow-through and shorter swings, and the wrist lifts it back by itself.
- Face: a 900 N jab snaps the head ~45 deg back, a 1200 N hook ~35 deg sideways (plus one step), both back in ~0.3 s.
- Knockdown: 12 kN for 50 ms on the chest throws him ~4 m; the sword lands flat; the head stays on top of the floor.
- Get-up without help (`python3 getup_opt.py`, ~3 min for 4 seeds): from lying on his back he sits up on the elbows, puts the hands down, comes up through a crouch, turning while he rises, and stands by ~2.7 s; the standing balance takes over and holds him (no step). With the asymmetric wrist strength of #84, seed 4 stands and ends 9 deg off the opponent's direction; seeds 1-3 come up but fall later (before #84: seeds 2-4 stood, 22-24 deg off). Without the example clip the planner was chaotic: a tiny change of the start (0.5 cm in the lying pose) made it fall in 4 of 4 seeds, and the old "4 of 4" was luck. With the calm-motion terms the head's acceleration relative to the hips stays ~13 m/s².
- Fixed (2026-12-18): `Fighter.leg_ik` read the foot's orientation error in the foot's own frame but used it with the world-frame Jacobian, so the leg IK was only right while he faced +x. That was why the handover from the get-up tripped him (he stood up facing about -125 deg). With the fix and `Balance` working in his heading frame, the balance holds at any yaw, and the 12-push grid went from 8 to 10 caught (800 N to the free side and 1100 N forward now catch too; 800 N forward and 1100 N to the free side still fall). `Balance.hold_heading` also stops the slow yaw drift of plain standing (0 -> 44 deg in 2.5 s).
- Open: turning on the spot by stepping (tried after the handover) still trips him: the stance foot slides during the weight shift. The facing therefore comes from the get-up itself.

## MakeHuman body (2026-12-18, #87)
- Red on his MakeHuman body: rest pose re-solved (blade lies on the shoulder between chest and upper arm), every muscle group under its sustainable effort at rest (ankle 8.4 % of 9.0 % with `stance.com_ahead`).
- Pushes: 5 of 12 caught with the old settings (old body 8 of 12 on the same day). Single-setting grids (step timing, lift, width, ankle gains, pelvis reach, posture) land between 3 and 7: the step reflex needs retuning or a planner for this body (the stance foot slides out on very wide lateral steps).
- Previews: `mh_render.py` plays a simulation on the skinned body in Godot (`mh_render.gd`) and renders it with the game's pixel look (`SFPixelView`), side or front view.

## Run
```bash
pip install mujoco numpy pillow
python3 balance.py                 # all balance scenes -> $SF_PHYS_WORK/sim_<scene>.json
python3 ragdoll.py                 # knockdown + get-up -> sim_knockdown.json
python3 quick.py push_front knockdown push_side_hard:front   # fast line drawings for yourself
python3 make_gifs.py               # GIFs in the house style -> $SF_PHYS_WORK/gif/
python3 rest.py red                # rest pose: holds it, effort per group vs sustainable, shove and settle
python3 grid.py "{'balance.posture_kp':[200.0,400.0]}"       # robustness on 12 pushes per setting
python3 mh_render.py rest_red rest_red:front push_front    # pixel-look GIFs on the MakeHuman body -> gif/<name>_mh.gif
godot --headless --path ../.. --script res://tools/physics_proto/export_bodies.gd   # re-measure bodies/ after a body changes
```
`SF_PHYS_WORK` defaults to `/tmp/phys`. `make_gifs.py` draws every frame with the v44 renderer (no hand-drawn stickmen): set up `/tmp/sf/sf.html` and `/tmp/sfc` as in [tools/doc_images/README.md](../doc_images/README.md) and run with Playwright available (`NODE_PATH=$(npm root -g)` if it is installed globally).

## Files
- `tuning.json`: every number. Keys are named for the plugin's tuning resource; move them 1:1.
- `model.py`: the MJCF humanoid built from `tuning.json` (z up, faces +x, his left is +y; zero pose = standing, arms hanging). With `character.body` set it uses `mhmodel.py`.
- `mhmodel.py`, `export_bodies.gd`, `bodies/`: the MakeHuman body as a MuJoCo model (zero pose = the body's bind pose).
- `mh_render.py`, `mh_render.gd`: pixel-look previews on the MakeHuman body.
- `ctrl.py`: `Fighter` (model, sensing, motor commands, leg IK) and `Balance` (balance + step reflex).
- `balance.py`: push and hit scenes. `ragdoll.py`: knockdown (and the old keyed get-up). `getup_opt.py`: knockdown + get-up planned by sampling -> sim_knockdown.json.
- `render.py`, `make_gifs.py`, `pose.js`: projection to the game camera and the v44 renderer with a debug overlay (centre of mass, capture point, support, steps, muscle effort, wrist angle).
- `rest.py`: rest pose per character, tone at rest, muscle fatigue and the check that a rest pose can be held forever.
- `quick.py`, `tune.py`, `grid.py`: quick sheets and tuning helpers.
