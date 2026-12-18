# Rest pose per character, muscle tone at rest and muscle fatigue (issue #75, tuning.json "rest").
# The rest pose is what the balance controller returns to after a get-up or a hit, and the character can hold it
# indefinitely: every muscle group must stay under the effort it can sustain without tiring.
#   python3 rest.py [character] [seconds]   -> holds the rest pose, prints the check, writes sim_rest_<char>.json
import math, sys, json
import numpy as np, mujoco
from model import TUNING, WORK, group_of
from ctrl import Fighter, Balance, record, DEG
from balance import stance

GROUPS = ('neck', 'trunk', 'shoulder', 'elbow', 'wrist', 'hip', 'knee', 'ankle')


def rest_of(T=TUNING, char='red'):
    return T['rest']['characters'][char]


def rest_upper(T=TUNING, char='red'):
    """Keyed upper body of the rest pose (degrees per joint): what Balance.upper(t) should return at rest."""
    return dict(rest_of(T, char)['upper'])


def rest_stance(f: Fighter, char='red'):
    """(front, width, drop) for balance.stance(): drop is solved so both knees bend by the rest knee angle."""
    s = rest_of(f.T, char)['stance']
    lo, hi = 0.0, 0.2
    for _ in range(25):
        mid = (lo + hi) / 2
        q = stance(f, s['front'], s['width'], mid, rest_upper(f.T, char))
        if (q['knee_l'] + q['knee_r']) / 2 < s['knee']:
            lo = mid
        else:
            hi = mid
    return s['front'], s['width'], (lo + hi) / 2


def enter_rest(f: Fighter, char='red'):
    """Muscle tone and supports of the rest pose: loose arms, firm neck, trunk and legs; joints whose load lies
    on a support (red's sword on his shoulder) get no gravity feed-forward, so the support carries it."""
    f.set_tone(f.T['rest']['tone'])
    f.no_ff = set(rest_of(f.T, char).get('resting_on', []))


def leave_rest(f: Fighter):
    f.set_tone({})
    f.no_ff = set()


def sustainable(T=TUNING, group='wrist'):
    """Highest effort (share of strength) a group can hold forever: R / (F + R) of the three-compartment model."""
    F = T['rest']['fatigue']['F'][group]; R = T['rest']['fatigue']['R'][group]
    return R / (F + R)


def endurance_time(T=TUNING, group='wrist', effort=0.5):
    """Seconds until a group fails holding a constant effort (inf below the sustainable level)."""
    F = T['rest']['fatigue']['F'][group]; R = T['rest']['fatigue']['R'][group]
    if effort <= 0:
        return math.inf
    x = 1 - (1 - effort) * R / (F * effort)
    return math.inf if x <= 0 else -math.log(x) / R


class Fatigue:
    """Three-compartment fatigue per muscle group (Xia & Frey-Law 2008): active, resting and fatigued shares.
    capacity() = 1 - fatigued share; multiply a group's strength by it."""

    def __init__(self, T=TUNING):
        self.F = T['rest']['fatigue']['F']; self.R = T['rest']['fatigue']['R']
        self.MF = {g: 0.0 for g in GROUPS}

    def update(self, efforts, dt):
        for g in GROUPS:
            a = min(efforts.get(g, 0.0), 1.0 - self.MF[g])
            self.MF[g] += (self.F[g] * a - self.R[g] * self.MF[g]) * dt
            self.MF[g] = min(max(self.MF[g], 0.0), 1.0)

    def capacity(self, g):
        return 1.0 - self.MF[g]


def hold(char='red', secs=4.0, heading=0.0, push=None):
    """Stands in the rest pose with the balance controller and returns (fighter, frames, balance).
    push = (start s, duration s, force N (x, y, z), body name): a shove, after which he settles back into the pose."""
    f = Fighter()
    front, width, drop = rest_stance(f, char)
    stance(f, front, width, drop, rest_upper(f.T, char))
    enter_rest(f, char)
    up = rest_upper(f.T, char)
    b = Balance(f, lambda t: dict(up), height_drop=0.0)
    b.hold_heading = True  # the pelvis yaw would drift otherwise
    if heading is not None:
        b.heading = heading
    b.leg_reach = rest_of(f.T, char)['stance'].get('leg_reach', 0.999)  # don't sink below the rest knee bend
    b.com_ahead = rest_of(f.T, char)['stance'].get('com_ahead')  # CoM a little ahead of the ankles: calves relax
    frames = []; info = {}
    pb = f.m.body(push[3]).id if push else -1
    for tick in range(int(secs * 60)):
        for k in range(f.sub):
            t = f.d.time
            if push:
                on = push[0] <= t < push[0] + push[1]
                f.d.xfrc_applied[pb, :3] = push[2] if on else 0
            if k % 5 == 0:
                info = b.control(t)
            mujoco.mj_step(f.m, f.d)
        pushing = bool(push and push[0] <= f.d.time < push[0] + push[1] + 0.05)
        frames.append(record(f, info, dict(stance={s: b.state[s] == 'stance' for s in 'lr'}, pushing=pushing)))
    return f, frames, b


def check(f: Fighter, frames, char='red', settle=1.0):
    # settle = seconds to skip (the blend in); pass the time after the last push to judge the return
    """Report per group: mean effort after settling vs the sustainable level, and the pose limits."""
    T = f.T; L = T['rest']['limits']
    late = [fr for fr in frames if fr['t'] >= settle]
    ok = True; rows = []
    for g in GROUPS:
        e = float(np.mean([fr['eff'][g] for fr in late]))
        s = sustainable(T, g); good = e <= s
        ok &= good
        et = endurance_time(T, g, e)
        rows.append((g, e, s, et, good))
    q = {n: f.d.qpos[f.qa[n]] / DEG for n in f.J}
    pose = []
    for s in 'lr':
        k = q[f'knee_{s}']; pose.append((f'knee_{s}', k, L['knee'][0] <= k <= L['knee'][1]))
        e = q[f'el_{s}']; pose.append((f'el_{s}', e, e >= L['elbow_min']))
        if f'wr_y_{s}' not in rest_of(T, char).get('resting_on', []):  # a wrist resting a blade on the shoulder may bend more
            w = abs(q[f'wr_y_{s}']); pose.append((f'wr_y_{s}', w, w <= L['wrist_max']))
    pose.append(('nk_y', q['nk_y'], abs(q['nk_y']) <= L['neck_max']))
    ok &= all(p[2] for p in pose)
    head = np.array([fr['S']['head'] for fr in late])
    sway = float(np.max(np.linalg.norm(head - head.mean(axis=0), axis=1)))
    return ok, rows, pose, sway


def report(char, ok, rows, pose, sway):
    print(f'rest pose {char}:', 'OK, can hold it indefinitely' if ok else 'NOT OK')
    for g, e, s, et, good in rows:
        print(f'  {g:9s} effort {e*100:5.1f} %  sustainable {s*100:4.1f} %  ' +
              ('holds forever' if math.isinf(et) else f'fails after {et:6.0f} s') + ('' if good else '  <-- too much'))
    for n, v, good in pose:
        print(f'  {n:7s} {v:6.1f} deg' + ('' if good else '  <-- outside the rest limits'))
    print(f'  head sway {sway*100:.1f} cm')


if __name__ == '__main__':
    char = sys.argv[1] if len(sys.argv) > 1 else 'red'
    secs = float(sys.argv[2]) if len(sys.argv) > 2 else 4.0
    f, frames, b = hold(char, secs)
    report(char, *check(f, frames, char))
    json.dump(dict(name=f'rest_{char}', title=f'{char}: rest pose, held by the balance controller', frames=frames, steps=b.steps),
              open(f'{WORK}/sim_rest_{char}.json', 'w'))
    # shoved in the chest, then back to the rest pose
    f, frames, b = hold(char, secs + 1.0, push=(1.0, 0.06, (-700.0, 0.0, 0.0), 'chest'))
    print('after a 700 N shove (judged from 2.5 s):'); report(char, *check(f, frames, char, settle=2.5))
    json.dump(dict(name=f'rest_{char}_push', title=f'{char}: rest pose, shoved in the chest (700 N for 60 ms), settles back', frames=frames, steps=b.steps),
              open(f'{WORK}/sim_rest_{char}_push.json', 'w'))
