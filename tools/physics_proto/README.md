# Physics prototype (MuJoCo)

A throwaway Python prototype of the authoring physics in [docs/PHYSICS.md](../../docs/PHYSICS.md), used to find the behaviour and the numbers before the plugin's MuJoCo GDExtension exists. One engine (MuJoCo) for everything: balance, stepping, sword wobble, ragdoll and get-up. Not part of the plugin and not needed to run it.

The character is generic (80 kg, segment masses from PHYSICS.md §1) with a 5 kg tip-heavy sword in the right hand. Red comes later.

Stickmen are superhuman (Dawid, 2026-12-15): the sword weighs and hits like 5 kg, but `character.strength_multiplier` (default 3.3 = 5 / 1.5) multiplies every muscle's torque limit over the real-human base table, so 5 kg feels to them like 1.5 kg feels to us. It scales strength only, not stiffness (stiffer motors made the balance worse). Each character can set its own multiplier.

## What it does
| Part | How | PHYSICS.md |
|---|---|---|
| Muscles | Every hinge is a position motor; its torque limit is the joint strength (`strength`), its stiffness `stiffness`. Gravity feed-forward on the upper body (muscle tone that holds a pose without sagging, still inside the limit). | §2, §3 |
| Balance | Legs by IK: planted feet stay put, the pelvis is pulled over the support (capped at `balance.pelvis_reach`). Ankle torque (`ankle_gain`, `ankle_gain_lat`) and a virtual force through the stance legs (`force_gain`) push the centre of mass back; the stance hips keep the pelvis upright (`posture_kp/kd`). | §4, §5 |
| Step reflex | Capture point (where the centre of mass would come to rest) leaves the support → step. Lateral fall: the foot on that side steps out; forward/back: the trailing foot steps through. The landing spot is the capture point predicted at touchdown (inverted pendulum) plus `step.overshoot`, re-aimed during the first `retarget_until` of the swing. | §4 |
| Wobble | The wrist's damping is set from the sword's inertia so the blade swings with damping ratio `wobble.damping_ratio` (0.13 = each swing ~66 % of the previous). The first swing is capped by the weak wrist (a long follow-through). When the blade lags its key, the elbow helps carry it back (`arm_assist`). | §3 |
| Ragdoll | On a big hit all motors drop to `ragdoll.tone_fraction` of their strength (slack muscles). The wrist is too weak to hold the blade up, so the sword lies flat. | §8 |
| Get-up | Muscles only, no outside force. Keyed sit-up (prop on both elbows, fold forward with the arms reaching past the knees) tracked at full strength; the body rocks forward until the pelvis is upright (`getup.sit_upright_pitch`). The wrist stays slack on the floor so the blade doesn't dig in. The rise (hands to the floor beside the feet, hips pushed up along a path by leg and arm IK) is in the code but off (`getup.rise_enabled`): it still falls. | §8 |

## Results (2026-12-15, strength x3.3)
- Pushes of 80 ms on the chest, game gravity 1.8 x, judged after 3 s: every 500 N push, 800 N back and to the sword side, 1100 N forward, back and to the sword side are caught with 1 to 6 steps (9 of 12). 800 N forward and 800/1100 N to the free side end in a stumble of several steps and a fall (`python3 grid.py "{}"`).
- The controller is sensitive: small tuning changes flip single cases. Use `grid.py` to compare settings on all 12 pushes, never one scene.
- Wrist at 3.3 x (50 N*m, 89 at game gravity): a 1200 N knock on the blade (3 x the old test) swings it ~57 deg, then one long follow-through and shorter swings, and the wrist lifts it back by itself. At 2000 N he loses balance.
- Knockdown: 12 kN for 50 ms on the chest throws him ~4 m through the air (hips peak at 1.35 m); the sword lands flat.
- Get-up without help: sitting up and rocking forward onto the feet work with the muscles alone. Standing up from the folded sit does not yet: the keyed rise falls back or rolls to the side, so the clip stops at the sit. Next step: let the plugin's motion inference (MuJoCo trajectory optimisation) find the rise, instead of hand keys.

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
