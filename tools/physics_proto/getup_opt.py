# Get-up from the floor found by trajectory optimisation instead of hand keys (muscles only, no outside force).
# Start: the fighter lying where the knockdown left him, muscles back at full strength.
# Planner: predictive sampling (as in MuJoCo MPC): the plan is a set of joint targets at knots every
# `knot_dt` seconds. Every `replan_dt` the planner samples noisy copies of the next `horizon` seconds of the
# plan, rolls them all out from the current state (mujoco.rollout, C threads), keeps the cheapest, and the
# body plays it until the next replan. The first plan is the keyed sit-up (elbows, hands) followed by a wide
# standing pose, so the search refines a natural get-up instead of inventing one.
# Cost per step (smooth): head high above the feet, capture point over the middle of the feet, trunk upright,
# feet at least `stance_width` apart (wide stance), centre of mass not drifting. Seeded: the bake is exact.
#   python3 getup_opt.py   -> $SF_PHYS_WORK/sim_knockdown.json (+ getup_plan.npz with the played targets)
import sys, os, json, time, math
import numpy as np, mujoco
from mujoco import rollout
from model import WORK
from ctrl import DEG
import ragdoll
from balance import stance, GUARD

STATE = mujoco.mjtState.mjSTATE_FULLPHYSICS
HERE = os.path.dirname(os.path.abspath(__file__))


def lying():
    """state at the moment the knockdown ragdoll has settled (muscles at full strength again)"""
    f, frames = ragdoll.run(stop_at_rest=True)
    st = np.zeros(mujoco.mj_stateSize(f.m, STATE)); mujoco.mj_getState(f.m, f.d, st, STATE)
    return f, frames, st


def first_guess(f, O, nk):
    """knot targets (rad): keyed sit-up, then fold forward, then the wide stand"""
    J = f.J; d = f.d
    lie = np.array([d.qpos[f.qa[n]] for n in J])
    keys = [lie] + [np.array([q.get(n, 0.0) * DEG for n in J]) for _, q in ragdoll.SIT_KEYS]
    # wide standing pose (legs by IK for the stance width), arms in guard
    from ctrl import Fighter
    g = Fighter(f.T); q = stance(g, front=0.05, width=O['stance_width'], drop=0.08)
    keys.append(np.array([q.get(n, 0.0) * DEG for n in J]))
    times = np.array([0.0, 0.45, 0.95, O['stand_by']])
    kt = np.arange(nk) * O['knot_dt']  # past the last key the plan holds the standing pose
    return np.stack([np.array([np.interp(t, times, [k[i] for k in keys]) for i in range(len(J))]) for t in kt])


def controls(f, knots, O, nstep, dt):
    """knot targets -> per-step ctrl for every actuator"""
    kt = np.arange(knots.shape[0]) * O['knot_dt']
    t = np.arange(nstep) * dt
    u = np.empty((nstep, f.m.nu))
    for i, n in enumerate(f.J):
        u[:, f.act[n]] = np.interp(t, kt, knots[:, i])
    return u


def step_costs(sens, q, O, g, ref, qd=None, wq=None):
    """cost of every sampled rollout, from the planner sensors (samples x steps x 30) and joint angles q"""
    head, ank_l, ank_r = sens[..., 0:3], sens[..., 6:9], sens[..., 9:12]
    com, vel, up = sens[..., 12:15], sens[..., 15:18], sens[..., 18:21]
    facing, va_l, va_r = sens[..., 21:24], sens[..., 24:27], sens[..., 27:30]
    dl = ank_l[..., :2] - ank_r[..., :2]
    fwd = dl[..., 0] * facing[..., 0] + dl[..., 1] * facing[..., 1]      # left foot ahead of the right
    lat = -dl[..., 0] * facing[..., 1] + dl[..., 1] * facing[..., 0]     # left foot on his left (no crossed legs)
    standing = 1 / (1 + np.exp(-(head[..., 2] - O['stand_gate']) / 0.05))  # 0 on the floor, 1 once the head is up
    mid = (ank_l + ank_r) / 2
    def sabs(r, p=0.1):
        return np.sqrt(r * r + p * p) - p
    height = head[..., 2] - mid[..., 2] - O['height']
    cp = com[..., :2] + vel[..., :2] * np.sqrt(np.maximum(com[..., 2:3], 0.05) / g) - mid[..., :2]
    width = np.linalg.norm(ank_l[..., :2] - ank_r[..., :2], axis=-1)
    c = (O['w_height'] * sabs(np.minimum(height, 0.0))
         + O['w_balance'] * sabs(np.linalg.norm(cp, axis=-1))
         + O['w_upright'] * (1 - up[..., 2])
         + O['w_wide'] * np.maximum(0.0, O['stance_width'] - width)
         + O['w_comvel'] * np.sum(vel[..., :2] ** 2, axis=-1)
         + standing * (O['w_feet_down'] * ((ank_l[..., 2] - 0.07) ** 2 + (ank_r[..., 2] - 0.07) ** 2)
                       + O['w_feet_still'] * (np.sum(va_l ** 2, axis=-1) + np.sum(va_r ** 2, axis=-1))
                       + O['w_stance'] * ((lat - O['stance_side']) ** 2 + (fwd - O['stance_front']) ** 2)
                       + O['w_pose'] * np.sum((q - ref) ** 2, axis=-1)))
    # facing: the pelvis' forward axis seen from above, against the direction he must end up facing (face_yaw)
    fxy = facing[..., :2]; fn = np.linalg.norm(fxy, axis=-1) + 1e-6
    cos_err = (fxy[..., 0] * math.cos(O['face_yaw']) + fxy[..., 1] * math.sin(O['face_yaw'])) / fn
    c = c + O['w_facing'] * standing * (1 - cos_err)
    if qd is not None:  # calm motion: joint speeds, weighted (spine and neck most, so the head doesn't flail)
        c = c + O['w_joint_vel'] * np.sum(wq * qd ** 2, axis=-1)
    return c


class Reference:
    """An example get-up clip the planner tracks, DeepMimic-style: joint angles, pelvis height and tilt, and the
    pelvis' yaw (counted once the pelvis is upright). The yaw is turned smoothly (from yaw_turn_from to yaw_turn_to
    seconds into the clip) by whatever it takes to end up facing face_yaw, so the facing comes from the reference."""

    def __init__(self, O, qadr, start_qpos):
        path = O['reference'] if os.path.isabs(O['reference']) else os.path.join(HERE, O['reference'])
        z = np.load(path); self.q = z['qpos']; self.fps = float(z['fps']); self.O = O; self.qadr = qadr
        self.n = len(self.q); self.len = (self.n - 1) / self.fps
        # absolute yaw of the example (the knockdown always leaves him lying about the same way; the yaw of a
        # pelvis lying on its back is not defined, so it is not measured relative to the start)
        yaw = np.unwrap(np.array([quat_yaw(r[3:7]) for r in self.q]))
        turn = (O['face_yaw'] - yaw[-1] + math.pi) % (2 * math.pi) - math.pi
        u = np.clip((np.arange(self.n) / self.fps - O['yaw_turn_from']) / (O['yaw_turn_to'] - O['yaw_turn_from']), 0, 1)
        self.yaw = yaw + turn * u * u * (3 - 2 * u)
        self.up = np.array([quat_up(r[3:7]) for r in self.q])

    def _i(self, t):
        return np.clip(np.round(np.asarray(t) * self.fps).astype(int), 0, self.n - 1)

    def joints(self, t):
        return self.q[self._i(t)][self.qadr]

    def cost(self, qpos, q, t):
        """tracking cost of every rollout (samples x steps); qpos (samples x steps x nq), q joint angles, t times"""
        O = self.O; i = self._i(t)
        cj = np.sum((q - self.q[i][:, self.qadr]) ** 2, axis=-1)
        cz = (qpos[..., 2] - self.q[i][:, 2]) ** 2
        up = quat_up_v(qpos[..., 3:7]); cu = 1 - np.sum(up * self.up[i], axis=-1)
        yaw = quat_yaw_v(qpos[..., 3:7]); cy = 1 - np.cos(yaw - self.yaw[i])
        flat = np.clip(up[..., 2], 0, 1)  # yaw only means something once the pelvis is upright
        return O['w_track'] * cj + O['w_track_height'] * cz + O['w_track_tilt'] * cu + O['w_track_yaw'] * flat * cy


def quat_yaw(q):
    w, x, y, z = q
    return math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))


def quat_yaw_v(q):
    w, x, y, z = q[..., 0], q[..., 1], q[..., 2], q[..., 3]
    return np.arctan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))


def quat_up_v(q):
    """the pelvis' z axis in world for quaternions (..., 4)"""
    w, x, y, z = q[..., 0], q[..., 1], q[..., 2], q[..., 3]
    return np.stack([2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y)], axis=-1)


def quat_up(q):
    return quat_up_v(np.asarray(q))


def load_reference(O, qadr, start_qpos):
    return Reference(O, qadr, start_qpos)


def stands_still(f, O, g):
    """head up, both feet down, capture point inside the feet and the centre of mass nearly still"""
    from ctrl import hull, margin
    d = f.d
    if d.site('head').xpos[2] - min(d.site('ankle_l').xpos[2], d.site('ankle_r').xpos[2]) < O['handover_height']:
        return False
    if max(d.site('ankle_l').xpos[2], d.site('ankle_r').xpos[2]) > 0.12:
        return False
    c = f.com(); v = f.com_vel()
    xi = c[:2] + v[:2] * math.sqrt(max(c[2], 0.05) / g)
    H = hull([p[:2] for s in 'lr' for p in f.foot_corners(s)])
    return margin(H, xi) > O['handover_margin'] and np.linalg.norm(v[:2]) < O['handover_speed']


def plan_and_play(O=None, verbose=True):
    from ctrl import Balance, record
    f, frames, st = lying()
    T = f.T; O = O or T['getup_opt']
    m, d = f.m, f.d; dt = m.opt.timestep; g = 9.81 * T['world']['gravity_scale']
    d.qfrc_applied[:] = 0; d.xfrc_applied[:] = 0
    mujoco.mj_setState(m, d, st, STATE)
    nk = int(round((O['T'] + O['horizon']) / O['knot_dt'])) + 2
    knots = first_guess(f, O, nk)
    ref = knots[-1].copy()  # the wide standing pose the plan ends in
    qadr = np.array([f.qa[n] for n in f.J]); dadr = np.array([f.da[n] for n in f.J])
    track = load_reference(O, qadr, d.qpos.copy()) if O.get('reference') else None
    if track is not None:  # start from the example's joint angles (the example is the first plan)
        kt = np.arange(nk) * O['knot_dt']
        knots = np.clip(np.stack([track.joints(t) for t in kt]), [m.jnt_range[m.joint(n).id][0] for n in f.J],
                        [m.jnt_range[m.joint(n).id][1] for n in f.J])
    wq = np.array([O['head_vel_weight'] if n[:2] in ('nk', 'sp') else 1.0 for n in f.J])
    lo = np.array([m.jnt_range[m.joint(n).id][0] for n in f.J]); hi = np.array([m.jnt_range[m.joint(n).id][1] for n in f.J])
    H = int(round(O['horizon'] / dt)); Rn = int(round(O['replan_dt'] / dt)); every = int(round(O['cost_dt'] / dt))
    kh = int(math.ceil(O['horizon'] / O['knot_dt'])) + 1
    rng = np.random.default_rng(O['seed']); N = O['samples']
    datas = [mujoco.MjData(m) for _ in range(O['threads'])]
    steady = 0.0
    t0 = d.time; k_step = 0; nstep = int(round(O['T'] / dt)); played = []
    w = np.ones(H // every); w[-1] = O['terminal_weight']
    clock = time.time()
    with rollout.Rollout(nthread=O['threads']) as R:
        while k_step < nstep:
            t_now = k_step * dt
            j0 = int(math.floor(t_now / O['knot_dt'])) + 1  # knots before j0 are already being played
            win = slice(j0, min(nk, j0 + kh))
            cur = np.zeros(mujoco.mj_stateSize(m, STATE)); mujoco.mj_getState(m, d, cur, STATE)
            best_c = None
            for _ in range(O['iterations_per_replan']):
                K = np.repeat(knots[None], N, axis=0)
                nw = knots[win].shape[0]
                cj = np.linspace(0, nw - 1, max(2, int(round(nw * O['knot_dt'] / O['noise_dt'])) + 1))
                coarse = rng.standard_normal((N - 1, len(cj), len(f.J))) * O['sigma'] * DEG
                noise = np.stack([np.stack([np.interp(np.arange(nw), cj, coarse[s, :, i]) for i in range(len(f.J))], 1)
                                  for s in range(N - 1)])
                K[1:, win] += noise
                K = np.clip(K, lo, hi)
                tt = t_now + np.arange(H) * dt
                kt = np.arange(nk) * O['knot_dt']
                U = np.empty((N, H, m.nu))
                for i, n in enumerate(f.J):
                    a = f.act[n]
                    for s in range(N):
                        U[s, :, a] = np.interp(tt, kt, K[s, :, i])
                S, sens = R.rollout([m] * N, datas, np.tile(cur, (N, 1)), U)
                Ss = S[:, every - 1::every]
                q = Ss[..., 1 + qadr]; qd = Ss[..., 1 + m.nq + dadr]
                c = step_costs(sens[:, every - 1::every], q, O, g, ref, qd, wq)
                if track is not None:
                    c = c + track.cost(Ss[..., 1:1 + m.nq], q, t_now + np.arange(every, H + 1, every) * dt)
                c = c @ w
                c[1:] += O['switch_cost']  # a new plan must be clearly better than the current one
                b = int(np.argmin(c)); knots = K[b]; best_c = c[b]
            # play the best plan until the next replan
            tt = t_now + np.arange(Rn) * dt; kt = np.arange(nk) * O['knot_dt']
            u = np.stack([np.interp(tt, kt, knots[:, i]) for i in range(len(f.J))], axis=1)
            for r in range(Rn):
                for i, n in enumerate(f.J):
                    d.ctrl[f.act[n]] = u[r, i]
                mujoco.mj_step(m, d); k_step += 1
                if k_step % f.sub == 0:
                    frames.append(record(f, {}, dict(phase='getup', assist=0.0)))
            played.append(knots.copy())
            if O['handover_early'] and stands_still(f, O, g):
                steady += O['replan_dt']
                if steady >= O['handover_hold']:
                    break  # up and steady: the standing balance takes over from here
            else:
                steady = 0.0
            if verbose and len(played) % 10 == 0:
                print(f't {t_now:4.2f}  cost {best_c:8.2f}  head z {d.site("head").xpos[2]:.2f}  hips z {d.site("hips").xpos[2]:.2f}'
                      f'  ({time.time() - clock:.0f} s)', flush=True)
    np.savez(f'{WORK}/getup_plan.npz', knots=knots, knot_dt=O['knot_dt'])
    end = np.zeros(mujoco.mj_stateSize(m, STATE)); mujoco.mj_getState(m, d, end, STATE)
    np.save(f'{WORK}/getup_end_state.npy', end); np.save(f'{WORK}/getup_end_ctrl.npy', d.ctrl.copy())
    # hand over to the standing balance, blending the muscle targets over `handover` seconds
    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0)
    b.hold_heading = True  # keep facing where he stood up (Balance.heading = his yaw now)
    u_last = d.ctrl.copy(); t_h = d.time; yaw_h = quat_yaw(d.qpos[3:7])
    info = {}
    for _ in range(int(O['after'] * 60)):
        for j in range(f.sub):
            if j % 5 == 0:
                info = b.control(d.time)
                wb = min(1.0, (d.time - t_h) / O['handover'])
                d.ctrl[:] = u_last * (1 - wb) + d.ctrl * wb
            mujoco.mj_step(m, d)
        frames.append(record(f, info, dict(phase='stand2', assist=0.0)))
    return dict(name='knockdown', title='12 kN hit, sword lies flat, gets up (planned by sampling, muscles only, wide stance)',
                frames=frames, steps=b.steps, yaw_end=quat_yaw(d.qpos[3:7]), yaw_handover=yaw_h)


def score(out, O):
    """(stands at the end, facing error in rad, get-up time): lower is better"""
    fr = out['frames']; last = fr[-int(O['after'] * 60):] or fr[-1:]
    up = min(f['S']['head'][2] for f in last) > O['stand_gate']
    err = abs((out['yaw_end'] - O['face_yaw'] + math.pi) % (2 * math.pi) - math.pi)
    t_up = sum(1 for f in fr if f.get('phase') == 'getup') / 60
    return (0 if up else 1, err, t_up)


def bake(O=None, verbose=True):
    """plan the get-up once per seed in `bake_seeds` and keep the best (stands, then faces face_yaw closest).
    Every seed is deterministic, so the bake is exact."""
    import copy
    from model import TUNING
    O = O or TUNING['getup_opt']; best = None
    for seed in O['bake_seeds']:
        Os = copy.deepcopy(O); Os['seed'] = seed
        out = plan_and_play(Os, verbose=False); sc = score(out, Os)
        if verbose:
            print(f"seed {seed}: {'stands' if sc[0] == 0 else 'FALLS'}, facing off by {math.degrees(sc[1]):.0f} deg, up in {sc[2]:.2f} s", flush=True)
        if best is None or sc < best[0]:
            best = (sc, seed, out)
    sc, seed, out = best
    out['seed'] = seed
    out['title'] = (f"12 kN hit, gets up tracking an example clip (muscles only), turns to face the opponent "
                    f"({math.degrees(sc[1]):.0f} deg off), balance takes over")
    return out


if __name__ == '__main__':
    out = bake()
    json.dump(out, open(f'{WORK}/sim_knockdown.json', 'w'))
    S = out['frames'][-1]['S']
    print('kept seed %d. end: head z %.2f  hips z %.2f  yaw %.0f deg' % (out['seed'], S['head'][2], S['hips'][2], math.degrees(out['yaw_end'])))
