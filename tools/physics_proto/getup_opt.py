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
import sys, json, time, math
import numpy as np, mujoco
from mujoco import rollout
from model import WORK
from ctrl import DEG
import ragdoll
from balance import stance, GUARD

STATE = mujoco.mjtState.mjSTATE_FULLPHYSICS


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
                       + O['w_facing'] * (1 - facing[..., 0])
                       + O['w_stance'] * ((lat - O['stance_side']) ** 2 + (fwd - O['stance_front']) ** 2)
                       + O['w_pose'] * np.sum((q - ref) ** 2, axis=-1)))
    if qd is not None:  # calm motion: joint speeds, weighted (spine and neck most, so the head doesn't flail)
        c = c + O['w_joint_vel'] * np.sum(wq * qd ** 2, axis=-1)
    return c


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
    wq = np.array([O['head_vel_weight'] if n[:2] in ('nk', 'sp') else 1.0 for n in f.J])
    lo = np.array([m.jnt_range[m.joint(n).id][0] for n in f.J]); hi = np.array([m.jnt_range[m.joint(n).id][1] for n in f.J])
    H = int(round(O['horizon'] / dt)); Rn = int(round(O['replan_dt'] / dt)); every = int(round(O['cost_dt'] / dt))
    kh = int(math.ceil(O['horizon'] / O['knot_dt'])) + 1
    rng = np.random.default_rng(O['seed']); N = O['samples']
    datas = [mujoco.MjData(m) for _ in range(O['threads'])]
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
                c = step_costs(sens[:, every - 1::every], q, O, g, ref, qd, wq) @ w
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
            if verbose and len(played) % 10 == 0:
                print(f't {t_now:4.2f}  cost {best_c:8.2f}  head z {d.site("head").xpos[2]:.2f}  hips z {d.site("hips").xpos[2]:.2f}'
                      f'  ({time.time() - clock:.0f} s)', flush=True)
    np.savez(f'{WORK}/getup_plan.npz', knots=knots, knot_dt=O['knot_dt'])
    # hand over to the standing balance, blending the muscle targets over `handover` seconds
    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0)
    u_last = d.ctrl.copy(); t_h = d.time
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
                frames=frames, steps=b.steps)


if __name__ == '__main__':
    out = plan_and_play()
    json.dump(out, open(f'{WORK}/sim_knockdown.json', 'w'))
    S = out['frames'][-1]['S']
    print('end: head z %.2f  hips z %.2f' % (S['head'][2], S['hips'][2]))
