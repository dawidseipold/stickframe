# Balance scenes with the step reflex. python3 balance.py [scene ...]  -> sim_<scene>.json
from model import WORK
import sys, json, math
import numpy as np, mujoco
from ctrl import Fighter, Balance, record, DEG, smooth

GUARD = dict(sh_y_r=20, el_r=80, wr_y_r=-15, sh_x_r=8, sh_y_l=15, el_l=40, sh_x_l=10)
THRUST = dict(sh_y_r=88, el_r=0, wr_y_r=-35, sh_x_r=0, sh_z_r=0, sh_y_l=-20, el_l=30, sh_x_l=25)


def stance(f, front=0.12, width=0.22, drop=0.05, upper=GUARD):
    f.set_pose({})
    z0 = f.d.qpos[2]
    pq = np.array([1., 0, 0, 0]); ppos = np.array([0, 0, z0 - drop])
    q = {}
    for s, x, y in (('l', front, width / 2), ('r', -front, -width / 2)):
        a = f.d.site(f'ankle_{s}').xpos.copy(); a[0] = x; a[1] = y
        q.update(f.leg_ik(s, ppos, pq, a))
    q.update(upper)
    f.set_pose(q)
    Q = {n: q.get(n, 0.0) for n in f.J}
    f.apply(Q)
    return Q


def blend(a, b, u):
    keys = set(a) | set(b)
    return {k: a.get(k, 0) + (b.get(k, 0) - a.get(k, 0)) * u for k in keys}


SCENES = {
    'push_front': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (800, 0, 0)), title='shoved forward (800 N for 80 ms)'),
    'push_back': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (-800, 0, 0)), title='shoved backward (800 N for 80 ms)'),
    'push_sword_side': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (0, -500, 0)), title='shoved towards the sword side (500 N for 80 ms)'),
    'push_free_side': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (0, 500, 0)), title='shoved towards the free side (500 N for 80 ms)'),
    'push_front_hard': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (1100, 0, 0)), title='shoved forward hard (1100 N for 80 ms)'),
    'push_side_hard': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.08, (0, -1100, 0)), title='shoved hard towards the sword side (1100 N for 80 ms)'),
    # wobble: the blade is knocked (a parry), the wrist gives way, one long follow-through, then shorter swings
    'blade_hit': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.03, (-1200, 0, -400)), body='sword', title='blade knocked back by a parry (1200 N for 30 ms)'),
    'body_hit': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.06, (-700, 0, 0)), title='hit in the chest: the sword wobbles in the wrist'),
    # punches to the face: the force acts on the head, the neck muscles (30 N*m base x strength) catch it
    'face_jab': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.04, (-900, 0, 0)), body='head', title='jab to the face (900 N for 40 ms): head snaps back'),
    'face_hook': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.05, (0, -1200, 0)), body='head', title='hook to the face from his left (1200 N for 50 ms)', view='front'),
    'face_uppercut': dict(T=2.6, upper=lambda t: dict(GUARD), push=(0.25, 0.05, (-1100, 0, 1300)), body='head', title='uppercut (1700 N for 50 ms): head thrown up and back'),
}


def run(name):
    sc = SCENES[name]
    f = Fighter(); stance(f)
    b = Balance(f, sc['upper'], height_drop=0.0)
    chest = f.m.body(sc.get('body', 'chest')).id
    frames = []; info = {}
    m = f.m; H = f.T['hit']
    neck = [f.act[n] for n in ('nk_y', 'nk_x')]
    neck_full = (m.actuator_gainprm[neck, 0].copy(), m.actuator_biasprm[neck, 1].copy(), m.actuator_forcerange[neck].copy())
    def neck_tone(k):
        m.actuator_gainprm[neck, 0] = neck_full[0] * k; m.actuator_biasprm[neck, 1] = neck_full[1] * k
        m.actuator_forcerange[neck] = neck_full[2] * k
    for tick in range(int(sc['T'] * 60)):
        for k in range(f.sub):
            t = f.d.time
            f.d.xfrc_applied[chest, :3] = 0
            if sc['push'] and sc['push'][0] <= t < sc['push'][0] + sc['push'][1]:
                f.d.xfrc_applied[chest, :3] = sc['push'][2]
            if sc.get('body') == 'head' and sc['push']:  # the neck is caught off guard
                p0 = sc['push'][0]
                neck_tone(H['surprise_tone'] if p0 <= t < p0 + H['surprise_time'] else 1.0)
            if k % 5 == 0:
                info = b.control(t)
            mujoco.mj_step(f.m, f.d)
        fr = record(f, info, dict(stance={s: b.state[s] == 'stance' for s in 'lr'},
                                  pushing=bool(sc['push'] and sc['push'][0] <= f.d.time < sc['push'][0] + sc['push'][1] + 0.05)))
        frames.append(fr)
    out = dict(name=name, title=sc['title'], frames=frames, steps=b.steps)
    json.dump(out, open(f'{WORK}/sim_{name}.json', 'w'))
    fell = frames[-1]['S']['head'][2] < 1.2
    print(name, 'steps', [(s['t'], s['side']) for s in b.steps], 'fell' if fell else 'standing',
          'max eff', {g: round(max(fr['eff'][g] for fr in frames), 2) for g in frames[0]['eff']})
    return out


if __name__ == '__main__':
    for n in (sys.argv[1:] or SCENES):
        run(n)
