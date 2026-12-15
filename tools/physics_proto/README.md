# Physics prototype (MuJoCo)

A throwaway Python prototype of the authoring physics in [docs/PHYSICS.md](../../docs/PHYSICS.md), used to find the behaviour and the numbers before the plugin's MuJoCo GDExtension exists. One engine (MuJoCo) for everything: balance, stepping, sword wobble, ragdoll and get-up. Not part of the plugin and not needed to run it.

The character is generic (80 kg, segment masses from PHYSICS.md §1) with a 5 kg tip-heavy sword in the right hand. Red comes later.

## What it does
| Part | How | PHYSICS.md |
|---|---|---|
| Muscles | Every hinge is a position motor; its torque limit is the joint strength (`strength`), its stiffness `stiffness`. Gravity feed-forward on the upper body (muscle tone that holds a pose without sagging, still inside the limit). | §2, §3 |
| Balance | Legs by IK: planted feet stay put, the pelvis is pulled over the support (capped at `balance.pelvis_reach`). Ankle torque (`ankle_gain`, `ankle_gain_lat`) and a virtual force through the stance legs (`force_gain`) push the centre of mass back; the stance hips keep the pelvis upright (`posture_kp/kd`). | §4, §5 |
| Step reflex | Capture point (where the centre of mass would come to rest) leaves the support → step. Lateral fall: the foot on that side steps out; forward/back: the trailing foot steps through. The landing spot is the capture point predicted at touchdown (inverted pendulum) plus `step.overshoot`, re-aimed during the first `retarget_until` of the swing. | §4 |
| Wobble | The wrist's damping is set from the sword's inertia so the blade swings with damping ratio `wobble.damping_ratio` (0.13 = each swing ~66 % of the previous). The first swing is capped by the weak wrist (a long follow-through). When the blade lags its key, the elbow helps carry it back (`arm_assist`). | §3 |
| Ragdoll | On a big hit all motors drop to `ragdoll.tone_fraction` of their strength (slack muscles). The wrist is too weak to hold the blade up, so the sword lies flat. | §8 |
| Get-up | Keyed poses (prop on the left elbow, push up on the left hand, squat, stand) tracked by the muscles at full strength, plus a capped **helper force** on the hips (`getup.assist_*`). The helper is drawn in the GIF; tuning should drive it towards 0. | §8 |

## Results (2026-12-15)
- Pushes of 80 ms on the chest, game gravity 1.8 ×: every 500 N and 800 N push (forward, back, both sides) is caught with 0 to 2 steps, and so are 1100 N forward and back (2 steps); 1100 N to the sides still knocks him over (`python3 grid.py "{}"` prints this table).
- The controller is sensitive: small tuning changes flip single cases. Use `grid.py` to compare settings on all 12 pushes, never one scene.
- With a wrist of 15 N·m (27 at game gravity) a 5 kg tip-heavy blade can't be lifted back by the wrist alone once it falls past ~45°: a hard knock on the blade drops it unless the arm helps. Dawid's recordings should settle the wrist strength.
- The get-up still needs up to ~700 N of helper force on the hips (about half his weight at game gravity) in the sit-up and squat phases.

## Run
```bash
pip install mujoco numpy pillow
python3 balance.py                 # all balance scenes -> $SF_PHYS_WORK/sim_<scene>.json
python3 ragdoll.py                 # knockdown + get-up -> sim_knockdown.json
python3 quick.py push_front knockdown push_side_hard:front   # fast line drawings for yourself
python3 make_gifs.py               # GIFs in the house style -> $SF_PHYS_WORK/gif/
python3 grid.py "{'balance.posture_kp':[200.0,400.0]}"       # robustness on 12 pushes per setting
```
`SF_PHYS_WORK` defaults to `/tmp/phys`. `make_gifs.py` draws every frame with the v44 renderer (no hand-drawn stickmen): set up `/tmp/sf/sf.html` and `/tmp/sfc` as in [tools/doc_images/README.md](../doc_images/README.md) and run with Playwright available (`NODE_PATH=$(npm root -g)` if it is installed globally).

## Files
- `tuning.json`: every number. Keys are named for the plugin's tuning resource; move them 1:1.
- `model.py`: the MJCF humanoid built from `tuning.json` (z up, faces +x, his left is +y; zero pose = standing, arms hanging).
- `ctrl.py`: `Fighter` (model, sensing, motor commands, leg IK) and `Balance` (balance + step reflex).
- `balance.py`: push and hit scenes. `ragdoll.py`: knockdown and get-up.
- `render.py`, `make_gifs.py`, `pose.js`: projection to the game camera and the v44 renderer with a debug overlay (centre of mass, capture point, support, steps, muscle effort, wrist angle).
- `quick.py`, `tune.py`, `grid.py`: quick sheets and tuning helpers.
