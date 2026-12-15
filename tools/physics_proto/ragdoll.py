# Knockdown: a hard hit throws the fighter on his back (ragdoll with weak muscle tone, the sword lies flat),
# then he gets up with his hands and elbows: keyed get-up poses tracked by the strength-limited muscles,
# with a small capped helper force on the hips that is drawn in the GIF (the goal is to tune it to ~0).
from model import WORK
import sys, json, math
import numpy as np, mujoco
from ctrl import Fighter, Balance, record, DEG, smooth
from balance import stance, GUARD

RELAX = dict(sp_y=10, nk_y=10, sh_y_l=20, el_l=30, sh_x_l=15, sh_y_r=20, el_r=30, sh_x_r=15,
             hip_y_l=20, knee_l=25, hip_y_r=15, knee_r=20, an_y_l=-10, an_y_r=-10)


def quat_pitch(deg):
    q = np.zeros(4); mujoco.mju_axisAngle2Quat(q, np.array([0, 1.0, 0]), deg * DEG); return q


class Ragdoll:
    def __init__(self, f: Fighter):
        self.f = f; m = f.m; R = f.T['ragdoll']
        self.kp_full = m.actuator_gainprm[:, 0].copy(); self.kv_full = m.actuator_biasprm[:, 2].copy()
        self.fr_full = m.actuator_forcerange.copy()
        self.R = R

    def tone(self, on: bool):
        m = self.f.m
        if on:
            s = self.R['tone_stiffness_fraction']; t = self.R['tone_fraction']
            m.actuator_gainprm[:, 0] = self.kp_full * s; m.actuator_biasprm[:, 1] = -self.kp_full * s
            m.actuator_biasprm[:, 2] = self.kv_full * max(s, 0.2)
            m.actuator_forcerange[:] = self.fr_full * t
        else:
            m.actuator_gainprm[:, 0] = self.kp_full; m.actuator_biasprm[:, 1] = -self.kp_full
            m.actuator_biasprm[:, 2] = self.kv_full; m.actuator_forcerange[:] = self.fr_full


def run(T_end=6.4):
    f = Fighter(); Q_stand = stance(f)
    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0)
    rd = Ragdoll(f); m, d = f.m, f.d
    chest = m.body('chest').id; pelvis = f.pelvis
    G = f.T['getup']
    HIT = (0.2, 0.05, np.array([-5200.0, 0, 2600.0]))
    phase = 'stand'; t_rest = None; keys = None
    frames = []; info = {}
    for tick in range(int(T_end * 60)):
        for k in range(f.sub):
            t = d.time
            d.xfrc_applied[:] = 0
            if HIT[0] <= t < HIT[0] + HIT[1]:
                d.xfrc_applied[chest, :3] = HIT[2]
                if phase == 'stand':
                    phase = 'ragdoll'; rd.tone(True); f._prev = None
            if phase == 'stand':
                if k % 5 == 0:
                    info = b.control(t)
            elif phase == 'ragdoll':
                if k % 5 == 0:
                    q = {n: RELAX.get(n, 0.0) for n in f.J}
                    f.apply(q, ff=())
                    info = {}
                # settled on the ground?
                if t > HIT[0] + 0.6 and np.linalg.norm(d.qvel[:6]) < 0.5:
                    t_rest = t_rest or t
                    if t - t_rest > 0.3:
                        phase = 'getup'; rd.tone(False); keys = getup_keys(f, Q_stand, t); f._prev = None
            elif phase == 'getup':
                q, ppos, pq = sample(keys, t)
                if k % 5 == 0:
                    if t > keys[-2][0]:
                        # last segment: bring the feet under the hips into the guard stance (IK from the keyed pelvis)
                        u = smooth((t - keys[-2][0]) / (keys[-1][0] - keys[-2][0]))
                        for s_, fx, fy in (('l', 0.12, 0.11), ('r', -0.12, -0.11)):
                            now = d.site(f'ankle_{s_}').xpos.copy()
                            goal = np.array([ppos[0] + fx, ppos[1] + fy, 0.07])
                            tgt = now + (goal - now) * min(1.0, 0.15 + u)
                            tgt[2] = 0.07 + 0.08 * math.sin(math.pi * u) * (np.linalg.norm(goal[:2] - now[:2]) > 0.06)
                            q.update(f.leg_ik(s_, ppos, pq, tgt))
                    f.apply(q)
                    info = {}
                # capped helper force + torque on the hips towards the keyed root pose
                Fp = G['assist_kp'] * (ppos - d.qpos[0:3]) - G['assist_kd'] * d.qvel[0:3]
                fade = 1.0 - smooth((t - keys[-1][0]) / 0.4)  # helper lets go after the last key
                cap = G['assist_max_force'] * fade
                n = np.linalg.norm(Fp)
                if n > cap:
                    Fp *= cap / max(n, 1e-9)
                e = np.zeros(3); mujoco.mju_subQuat(e, pq, d.qpos[3:7].copy())
                Rm = d.xmat[pelvis].reshape(3, 3)
                Tq = Rm @ (G['assist_rot_kp'] * e) - G['assist_rot_kd'] * (Rm @ d.qvel[3:6])
                nt = np.linalg.norm(Tq)
                if nt > G['assist_max_torque'] * fade:
                    Tq *= G['assist_max_torque'] * fade / max(nt, 1e-9)
                d.xfrc_applied[pelvis, :3] = Fp; d.xfrc_applied[pelvis, 3:] = Tq
                f.assist = Fp
                if t > keys[-1][0] + 0.45:
                    phase = 'stand2'
                    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0); b.h = keys[-1][2][2]
            elif phase == 'stand2':
                if k % 5 == 0:
                    info = b.control(t)
            mujoco.mj_step(m, d)
        fr = record(f, info, dict(phase=phase, assist=float(np.linalg.norm(d.xfrc_applied[pelvis, :3]))))
        frames.append(fr)
    return dict(name='knockdown', title='knocked down, sword lies flat, gets up with hands and elbows', frames=frames, steps=[])


def getup_keys(f, Q_stand, t0):
    """(time, joint degrees, pelvis position, pelvis pitch). Face up, head towards -x after a hit from the front."""
    d = f.d
    x0 = d.qpos[0]; y0 = d.qpos[1]
    lie = {n: d.qpos[f.qa[n]] / DEG for n in f.J}
    # the sword arm keeps the blade flat on the floor until the kneel
    K = [
        (0.0, lie, (x0, y0, d.qpos[2]), -90),
        # 1. curl up and prop on the left elbow, feet drawn in
        (0.45, dict(sp_y=35, nk_y=30, sh_y_l=-50, sh_x_l=25, el_l=95, sh_y_r=10, sh_x_r=30, el_r=20, wr_y_r=0,
                    hip_y_l=70, knee_l=100, an_y_l=10, hip_y_r=60, knee_r=90, an_y_r=10), (x0 + 0.05, y0, 0.2), -55),
        # 2. push up onto the straight left arm, sit
        (0.85, dict(sp_y=40, nk_y=20, sh_y_l=-45, sh_x_l=25, el_l=5, sh_y_r=25, sh_x_r=25, el_r=40, wr_y_r=0,
                    hip_y_l=100, knee_l=125, an_y_l=20, hip_y_r=95, knee_r=120, an_y_r=20), (x0 + 0.12, y0, 0.25), -25),
        # 3. lean forward over the feet into a squat, left hand on the floor beside the left foot
        (1.3, dict(sp_y=45, nk_y=-20, sh_y_l=60, sh_x_l=15, el_l=10, sh_y_r=40, sh_x_r=15, el_r=40, wr_y_r=0,
                   hip_y_l=110, knee_l=130, an_y_l=25, hip_y_r=105, knee_r=130, an_y_r=25), (x0 + 0.4, y0, 0.3), 25),
        # 4. drop onto the right knee, left foot forward, left hand on the left knee, sword tip down in front, left hand on the left knee, sword tip down in front
        (1.75, dict(sp_y=35, nk_y=-10, sh_y_l=40, sh_x_l=10, el_l=50, sh_y_r=45, sh_x_r=10, el_r=50, wr_y_r=0,
                    hip_y_l=95, knee_l=110, an_y_l=10, hip_y_r=15, knee_r=110, an_y_r=-30), (x0 + 0.5, y0, 0.55), 15),
        # 5. push off the front leg and the left hand on the knee
        (2.2, dict(sp_y=30, nk_y=-10, sh_y_l=40, sh_x_l=10, el_l=40, sh_y_r=30, el_r=70, wr_y_r=20,
                   hip_y_l=55, knee_l=70, an_y_l=10, hip_y_r=20, knee_r=55, an_y_r=-20), (x0 + 0.6, y0, 0.8), 8),
        # 6. guard
        (3.0, dict(Q_stand), (x0 + 0.65, y0, Q_stand_height(f)), 0),
    ]
    out = []
    for tk, q, p, pitch in K:
        full = {n: q.get(n, 0.0) for n in f.J}
        out.append((t0 + tk, full, np.array(p, dtype=float), pitch))
    return out


def Q_stand_height(f):
    L = f.T['body']['length']
    return L['thigh'] + L['shin'] + L['ankle_height'] - 0.03


def sample(keys, t):
    if t <= keys[0][0]:
        k = keys[0]; return k[1], k[2], quat_pitch(k[3])
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            u = smooth((t - a[0]) / (b[0] - a[0]))
            q = {n: a[1][n] + (b[1][n] - a[1][n]) * u for n in a[1]}
            return q, a[2] + (b[2] - a[2]) * u, quat_pitch(a[3] + (b[3] - a[3]) * u)
    k = keys[-1]; return k[1], k[2], quat_pitch(k[3])


if __name__ == '__main__':
    out = run()
    json.dump(out, open(WORK + '/sim_knockdown.json', 'w'))
    fr = out['frames']
    for f in fr[::10]:
        S = f['S']
        print(f['t'], f['phase'], 'head z %.2f' % S['head'][2], 'hips', [round(x, 2) for x in S['hips']], 'tip z %.2f hilt z %.2f' % (S['tip'][2], S['hilt'][2]), 'assist %.0f' % f['assist'])
