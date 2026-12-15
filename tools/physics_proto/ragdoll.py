# Knockdown: a hard hit throws the fighter on his back (ragdoll with weak muscle tone, the sword lies flat),
# then he gets up with the muscles alone, no outside help:
#   1. sit-up: keyed poses (curl up, prop on the left elbow, push up onto the left hand) tracked by the muscles;
#   2. rise: hands and feet stay planted where they touch the floor; the limbs are solved (IK) for a hip path
#      that leans forward over the feet and stands up, so every bit of lift comes from pushing on the floor.
# Then the standing balance takes over.
from model import WORK
import sys, json, math
import numpy as np, mujoco
from ctrl import Fighter, Balance, record, DEG, smooth, arm_ik
from balance import stance, GUARD

RELAX = dict(sp_y=10, nk_y=10, sh_y_l=20, el_l=30, sh_x_l=15, sh_y_r=20, el_r=30, sh_x_r=15,
             hip_y_l=20, knee_l=25, hip_y_r=15, knee_r=20, an_y_l=-10, an_y_r=-10)
# both arms push: the left hand flat, the right fist with the sword (blade back along the floor)
SWORD_LOW = dict(wr_y_r=-35)  # wrist tipped fully towards the little finger, blade back along the floor
SIT_KEYS = [  # (seconds from the previous key, joint degrees)
    # curl up and prop on both elbows, feet drawn in
    (0.45, dict(sp_y=35, nk_y=30, sh_y_l=-50, sh_x_l=20, el_l=95, sh_y_r=-50, sh_x_r=20, el_r=95,
                hip_y_l=70, knee_l=100, an_y_l=10, hip_y_r=70, knee_r=100, an_y_r=10, **SWORD_LOW)),
    # fold forward with the arms reaching past the knees: the body rocks forward onto the seat and feet
    (0.5, dict(sp_y=70, nk_y=20, sh_y_l=40, sh_x_l=15, el_l=20, sh_y_r=40, sh_x_r=15, el_r=20,
               hip_y_l=90, knee_l=130, an_y_l=30, hip_y_r=90, knee_r=130, an_y_r=30, **SWORD_LOW)),
]


def quat_pitch(deg):
    q = np.zeros(4); mujoco.mju_axisAngle2Quat(q, np.array([0, 1.0, 0]), deg * DEG); return q


def pitch_of(q):
    w, x, y, z = q
    return math.degrees(math.asin(max(-1.0, min(1.0, 2 * (w * y - z * x)))))


class Ragdoll:
    def __init__(self, f: Fighter):
        self.f = f; m = f.m; self.R = f.T['ragdoll']
        self.kp_full = m.actuator_gainprm[:, 0].copy(); self.kv_full = m.actuator_biasprm[:, 2].copy()
        self.fr_full = m.actuator_forcerange.copy()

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


class GetUp:
    def __init__(self, f: Fighter, t0):
        self.f = f; self.G = f.T['getup']; d = f.d
        self.t0 = t0
        lie = {n: d.qpos[f.qa[n]] / DEG for n in f.J}
        self.keys = [(t0, lie)]
        for dt, q in SIT_KEYS:
            self.keys.append((self.keys[-1][0] + dt, {n: q.get(n, 0.0) for n in f.J}))
        self.t_sit = self.keys[-1][0] + self.G['sit_hold']
        self.rise = None
        # while on the floor the sword hand only holds the grip: the wrist goes slack so the blade lies flat
        self.wrist_acts = [f.act[n] for n in ('wr_y_r', 'wr_z_r')]
        self.wrist_full = f.m.actuator_forcerange[self.wrist_acts].copy()
        f.m.actuator_forcerange[self.wrist_acts] = self.wrist_full * f.T['ragdoll']['tone_fraction']

    def wrist_back(self, w):
        self.f.m.actuator_forcerange[self.wrist_acts] = self.wrist_full * (self.f.T['ragdoll']['tone_fraction'] * (1 - w) + w)

    def control(self, t):
        f = self.f; d = f.d
        rocked = pitch_of(d.qpos[3:7]) > self.G['sit_upright_pitch']
        if self.rise is None and (t <= self.t_sit or (not rocked and t <= self.t_sit + self.G['sit_max_wait'])):
            q = self.keys[-1][1]
            for a, b in zip(self.keys, self.keys[1:]):
                if t <= b[0]:
                    u = smooth((t - a[0]) / (b[0] - a[0]))
                    q = {n: a[1][n] + (b[1][n] - a[1][n]) * u for n in a[1]}
                    break
            q = dict(q)
            if self.G['feet_reach'] > 0 and t > self.keys[1][0]:
                # put the feet flat on the floor in front of the hips, ready to push
                w = smooth((t - self.keys[1][0]) / (self.keys[2][0] - self.keys[1][0]))
                p = d.qpos[0:3].copy()
                for s, side in (('l', 1), ('r', -1)):
                    tgt = np.array([p[0] + self.G['feet_reach'], p[1] + side * self.G['feet_width'] / 2, f.T['body']['length']['ankle_height']])
                    ik = f.leg_ik(s, p, d.qpos[3:7].copy(), tgt)
                    for n, v in ik.items():
                        q[n] = q[n] * (1 - w) + v * w
            f.apply(q)
            return 'sit-up', False
        G0 = self.G
        if self.rise is None:  # plant the feet where they are
            ah = f.T['body']['length']['ankle_height']
            feet = {s: d.site(f'ankle_{s}').xpos.copy() for s in 'lr'}
            for s in 'lr':  # a foot still in the air is put down on the floor under where it is
                feet[s][2] = ah
            self.rise = dict(t0=t, p0=d.qpos[0:3].copy(), pitch0=pitch_of(d.qpos[3:7]), feet=feet,
                             hands={s: d.site(f'hand_{s}').xpos.copy() for s in 'lr'}, q0=dict(self.keys[-1][1]))
            # the hands go down to the floor beside the feet first, then push
            fc = (feet['l'] + feet['r']) / 2
            self.rise['hand_tgt'] = {s: np.array([fc[0] + G0['hand_forward'], fc[1] + sd * G0['hand_side'], G0['hand_floor']])
                                     for s, sd in (('l', 1), ('r', -1))}
        R = self.rise; G = self.G
        tp = G['plant_time']
        if t - R['t0'] < tp:  # reach down: the hands move to the floor, the body holds the folded sit
            w = smooth((t - R['t0']) / tp)
            q = dict(R['q0'])
            for s in 'lr':
                tgt = R['hands'][s] + (R['hand_tgt'][s] - R['hands'][s]) * w
                q.update(arm_ik(f, s, d.qpos[0:3].copy(), d.qpos[3:7].copy(), tgt))
            f.apply(q)
            return 'rise', False
        if 'p0' not in R or not R.get('planted'):
            R['planted'] = True; R['p0'] = d.qpos[0:3].copy(); R['pitch0'] = pitch_of(d.qpos[3:7])
            R['hands'] = R['hand_tgt']; R['t0'] = t
        u = (t - R['t0']) / G['rise_time']
        u1 = smooth(u / 0.5); u2 = smooth((u - 0.5) / 0.5)  # 1: lean over the feet, 2: stand
        fc = (R['feet']['l'] + R['feet']['r']) / 2
        L = f.T['body']['length']
        h_stand = L['thigh'] + L['shin'] + L['ankle_height'] - 0.03
        over = np.array([fc[0] + G['lean_over'], R['p0'][1] + (fc[1] - R['p0'][1]) * 0.5])
        xy = R['p0'][:2] + (over - R['p0'][:2]) * u1
        z = R['p0'][2] + (G['squat_height'] - R['p0'][2]) * u1 + (h_stand - G['squat_height']) * u2
        pitch = R['pitch0'] + (G['lean_pitch'] - R['pitch0']) * u1 - G['lean_pitch'] * u2
        ppos = np.array([xy[0], xy[1], z]); pq = quat_pitch(pitch)
        q = dict(R['q0'])
        sp0 = R['q0']['sp_y']
        q['sp_y'] = (sp0 + (G['lean_spine'] - sp0) * u1) * (1 - u2); q['nk_y'] = -10 * (1 - u2)
        for s in 'lr':
            q.update(f.leg_ik(s, ppos, pq, R['feet'][s]))
        if u < self.G['hands_off']:  # hands stay on the floor and push
            for s in 'lr':
                q.update(arm_ik(f, s, ppos, pq, R['hands'][s]))
            self.arm_at_release = {n: q[n] for n in f.J if n[:2] in ('sh', 'el', 'wr')}
        else:
            w = smooth((u - self.G['hands_off']) / (1 - self.G['hands_off']))
            self.wrist_back(w)
            for n, v0 in self.arm_at_release.items():
                q[n] = v0 * (1 - w) + GUARD.get(n, 0) * w
        f.apply(q)
        return 'rise', u >= 1.0


def gu_rise_ready(gu, t):
    G = gu.G
    rocked = pitch_of(gu.f.d.qpos[3:7]) > G['sit_upright_pitch']
    return t > gu.t_sit and (rocked or t > gu.t_sit + G['sit_max_wait'])


def run(T_end=5.6, stop_at_rest=False):
    f = Fighter(); stance(f)
    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0)
    rd = Ragdoll(f); m, d = f.m, f.d
    chest = m.body('chest').id
    H = f.T['hit']
    HIT = (0.2, H['duration'], np.array(H['force']))
    phase = 'stand'; t_rest = None; gu = None
    frames = []; info = {}
    for tick in range(int(T_end * 60)):
        for k in range(f.sub):
            t = d.time
            d.xfrc_applied[:] = 0
            if HIT[0] <= t < HIT[0] + HIT[1]:
                d.xfrc_applied[chest, :3] = HIT[2]
                if phase == 'stand':
                    phase = 'ragdoll'; rd.tone(True); f._prev = None
            if k % 5:
                mujoco.mj_step(m, d); continue
            if phase in ('stand', 'stand2'):
                info = b.control(t)
            elif phase == 'ragdoll':
                f.apply({n: RELAX.get(n, 0.0) for n in f.J}, ff=()); info = {}
                if t > HIT[0] + 0.6 and np.linalg.norm(d.qvel[:6]) < 0.5:  # settled on the ground
                    t_rest = t_rest or t
                    if t - t_rest > f.T['getup']['rest']:
                        phase = 'sit-up'; rd.tone(False); f._prev = None
                        if stop_at_rest:
                            return f, frames
                        gu = GetUp(f, t)
            else:
                if gu.rise is None and gu_rise_ready(gu, t) and not f.T['getup']['rise_enabled']:
                    break  # the stand-up from the floor is still open (see README): stop at the folded sit
                phase, done = gu.control(t); info = {}
                if done:
                    phase = 'stand2'
                    b = Balance(f, lambda t: dict(GUARD), height_drop=0.0)
            mujoco.mj_step(m, d)
        else:
            frames.append(record(f, info, dict(phase=phase, assist=0.0)))
            continue
        break
    return dict(name='knockdown', title='12 kN hit: thrown ~4 m, sword lies flat, sits up on the elbows (muscles only)',
                frames=frames, steps=[])


if __name__ == '__main__':
    out = run()
    json.dump(out, open(f'{WORK}/sim_knockdown.json', 'w'))
    for fr in out['frames'][::10]:
        S = fr['S']
        print(fr['t'], fr['phase'], 'head z %.2f' % S['head'][2], 'hips', [round(x, 2) for x in S['hips']],
              'tip z %.2f hilt z %.2f' % (S['tip'][2], S['hilt'][2]))
