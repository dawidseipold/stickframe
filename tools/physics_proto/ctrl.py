# Balance controller with a step reflex, on top of keyed upper-body poses.
# Legs are driven by IK: planted feet stay where they are, the pelvis is pulled over the support.
# A step is taken when the capture point (where the centre of mass would come to rest) leaves the
# "comfort" area: the support polygon shrunk by balance.comfort_margin.
import math
import numpy as np
import mujoco
from model import TUNING, build, joint_names, group_of, strength, SITES

DEG = math.pi / 180


def wrap(a):
    """angle to (-pi, pi]"""
    return (a + math.pi) % (2 * math.pi) - math.pi


def smooth(u):
    u = min(1.0, max(0.0, u))
    return u * u * (3 - 2 * u)


def hull(P):
    P = sorted(set(map(tuple, P)))
    if len(P) < 3:
        return P

    def cr(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in P:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(P):
        while len(up) >= 2 and cr(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def margin(H, c):
    """signed distance from c to the polygon edges, positive inside"""
    if len(H) < 3:
        return -1.0
    best = 1e9
    for i in range(len(H)):
        a = np.array(H[i]); b = np.array(H[(i + 1) % len(H)]); e = b - a
        n = np.array([-e[1], e[0]]) / (np.linalg.norm(e) + 1e-12)
        best = min(best, float(np.dot(np.asarray(c) - a, n)))
    return best


class Fighter:
    def __init__(self, T=TUNING):
        self.T = T
        self.m, self.d = build(T)
        self.scratch = mujoco.MjData(self.m)
        self.J = joint_names(T)
        self.g = 9.81 * T['world']['gravity_scale']
        self.act = {n: self.m.actuator(n).id for n in self.J}
        self.qa = {n: self.m.jnt_qposadr[self.m.joint(n).id] for n in self.J}
        self.da = {n: self.m.jnt_dofadr[self.m.joint(n).id] for n in self.J}
        self.leg_dofs = {s: [f'hip_y_{s}', f'hip_x_{s}', f'hip_z_{s}', f'knee_{s}', f'an_y_{s}', f'an_x_{s}'] for s in 'lr'}
        self.foot_body = {s: self.m.body(f'foot_{s}').id for s in 'lr'}
        self.foot_geom = {s: self.m.geom(f'foot_{s}').id for s in 'lr'}
        self.floor = self.m.geom('floor').id
        self.pelvis = self.m.body('pelvis').id
        self.sub = int(round(1.0 / T['world']['ticks_per_second'] / self.m.opt.timestep))
        self.assist = np.zeros(3)
        self.vel_ff = True
        self.no_ff = set()  # joints whose load rests on a support (red's sword on his shoulder): no gravity feed-forward
        self.kp_base = self.m.actuator_gainprm[:, 0].copy()
        self.kv_base = self.m.actuator_biasprm[:, 2].copy()
        self.set_wrist_damping()

    def sword_inertia(self):
        """moment of inertia of the sword about the wrist (kg m^2), around the wrist's bending axis"""
        m, d = self.m, self.d
        mujoco.mj_forward(m, d)
        b = m.body('sword').id; h = m.body('hand_r').id
        r = d.xipos[b] - d.xpos[h]
        ax = d.xaxis[m.joint('wr_y_r').id]
        r_perp = r - ax * (r @ ax)
        R = d.ximat[b].reshape(3, 3)
        Ic = R @ np.diag(m.body_inertia[b]) @ R.T
        return float(ax @ Ic @ ax + m.body_mass[b] * (r_perp @ r_perp))

    def set_wrist_damping(self):
        I = self.sword_inertia()
        for n in ('wr_y_r', 'wr_z_r'):
            a = self.act[n]; kp = self.m.actuator_gainprm[a][0]
            kv = 2 * self.T['wobble']['damping_ratio'] * math.sqrt(kp * I)
            self.m.actuator_biasprm[a][2] = -kv
        self.wrist_period = 2 * math.pi / math.sqrt(self.m.actuator_gainprm[self.act['wr_y_r']][0] / I)

    def set_tone(self, tone):
        """Muscle tone per group: multiplies each motor's stiffness and damping (1 = full, rest.py). The torque
        limit (strength) stays the same, so a loose arm swings more but is not weaker."""
        m = self.m
        for n in self.J:
            a = self.act[n]; k = tone.get(group_of(n), 1.0)
            m.actuator_gainprm[a, 0] = self.kp_base[a] * k
            m.actuator_biasprm[a, 1] = -self.kp_base[a] * k
            m.actuator_biasprm[a, 2] = self.kv_base[a] * k
        self.set_wrist_damping()

    # ---------- setup ----------
    def set_pose(self, q_deg, root=(0, 0, None), feet=None):
        d = self.d
        mujoco.mj_resetData(self.m, d)
        for n, v in q_deg.items():
            d.qpos[self.qa[n]] = v * DEG
        mujoco.mj_kinematics(self.m, d)
        # drop the body so the lowest sole touches the floor
        if root[2] is None:
            lowest = min(d.site(f'sole_{s}').xpos[2] for s in 'lr')
            d.qpos[2] -= lowest
        else:
            d.qpos[2] = root[2]
        d.qpos[0], d.qpos[1] = root[0], root[1]
        mujoco.mj_forward(self.m, d)

    # ---------- sensing ----------
    def com(self):
        return self.d.subtree_com[self.pelvis].copy()

    def com_vel(self):
        mujoco.mj_subtreeVel(self.m, self.d)
        return self.d.subtree_linvel[self.pelvis].copy()

    def body_ids(self):
        """Bodies that carry a bone of the MakeHuman skeleton (see mh_render.BONES), by name."""
        if not hasattr(self, '_body_ids'):
            self._body_ids = {self.m.body(i).name: i for i in range(1, self.m.nbody)}
        return self._body_ids

    def foot_corners(self, s, d=None):
        d = d or self.d
        g = self.foot_geom[s]
        c = d.geom_xpos[g]; R = d.geom_xmat[g].reshape(3, 3); hx, hy, hz = self.m.geom_size[g]
        return [c + R @ np.array([sx * hx, sy * hy, -hz]) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]

    def foot_contact(self, s):
        for i in range(self.d.ncon):
            c = self.d.contact[i]
            if (c.geom1 == self.foot_geom[s] and c.geom2 == self.floor) or (c.geom2 == self.foot_geom[s] and c.geom1 == self.floor):
                return True
        return False

    def effort(self):
        e = {}
        for n in self.J:
            gname = group_of(n)
            force = self.d.actuator_force[self.act[n]]
            lo, hi = self.m.actuator_forcerange[self.act[n]]
            e[gname] = max(e.get(gname, 0.0), force / hi if force >= 0 else force / lo)
        return e

    def apply(self, q_deg, ff=('neck', 'trunk', 'shoulder', 'elbow', 'wrist'), ff_scale=1.0, ff_joints=(), tau=None, no_vff=()):
        """Send joint targets. Joints in the ff groups get gravity feed-forward (muscle tone that holds a pose
        without sagging): the target is shifted by bias/kp, so the torque limit still applies."""
        m, d = self.m, self.d
        # gravity torques only (no velocity terms: those would pump energy into the wobble)
        s2 = self.scratch; s2.qpos[:] = d.qpos; s2.qvel[:] = 0
        mujoco.mj_kinematics(m, s2); mujoco.mj_comPos(m, s2); mujoco.mj_comVel(m, s2)
        grav = np.zeros(m.nv); mujoco.mj_rne(m, s2, 0, grav)
        prev = getattr(self, '_prev', None); tprev = getattr(self, '_tprev', None)
        dt = (d.time - tprev) if tprev is not None else 0.0
        for n in self.J:
            a = self.act[n]; tgt = q_deg[n] * DEG
            if self.vel_ff and n not in no_vff and prev is not None and dt > 1e-9:
                # velocity feed-forward: force = kp(q*-q) + kv(qd*-qd), so the motor does not lag a moving target
                qd = (tgt - prev[n]) / dt
                tgt_v = tgt + m.actuator_biasprm[a][2] * -1 * qd / m.actuator_gainprm[a][0]
            else:
                tgt_v = tgt
            raw = tgt; tgt = tgt_v
            if (group_of(n) in ff or n in ff_joints) and n not in self.no_ff:
                tgt += ff_scale * grav[self.da[n]] / m.actuator_gainprm[a][0]
            if tau and n in tau:
                tgt += tau[n] / m.actuator_gainprm[a][0]
            d.ctrl[a] = tgt
            self._prev = getattr(self, '_prev', None) or {}
            self._prev[n] = raw
        self._tprev = d.time

    # ---------- leg IK on a scratch copy ----------
    def leg_ik(self, s, pelvis_pos, pelvis_quat, ankle_target, foot_yaw=0.0, iters=10):
        m, d2 = self.m, self.scratch
        d2.qpos[:] = self.d.qpos
        d2.qpos[0:3] = pelvis_pos
        d2.qpos[3:7] = pelvis_quat
        site = m.site(f'ankle_{s}').id
        body = self.foot_body[s]
        dofs = [self.da[n] for n in self.leg_dofs[s]]
        qads = [self.qa[n] for n in self.leg_dofs[s]]
        qt = np.zeros(4); mujoco.mju_axisAngle2Quat(qt, np.array([0, 0, 1.0]), foot_yaw)
        jp = np.zeros((3, m.nv)); jr = np.zeros((3, m.nv))
        k = self.qa[f'knee_{s}']
        d2.qpos[k] = max(d2.qpos[k], 15 * DEG)  # never start from a straight knee (singular)
        for _ in range(iters):
            mujoco.mj_kinematics(m, d2); mujoco.mj_comPos(m, d2)
            ep = ankle_target - d2.site_xpos[site]
            qc = d2.xquat[body]; er = np.zeros(3); mujoco.mju_subQuat(er, qt, qc)
            er = d2.xmat[body].reshape(3, 3) @ er  # subQuat gives the error in the foot's frame; the Jacobian is in world
            if np.linalg.norm(ep) < 1e-4 and np.linalg.norm(er) < 1e-3:
                break
            mujoco.mj_jacBody(m, d2, jp, jr, body)
            mujoco.mj_jacSite(m, d2, jp, None, site)
            Jm = np.vstack([jp[:, dofs], jr[:, dofs]])
            e = np.concatenate([ep, 0.5 * er])
            dq = Jm.T @ np.linalg.solve(Jm @ Jm.T + 1e-4 * np.eye(6), e)
            for k, a in enumerate(qads):
                n = self.leg_dofs[s][k]
                lo, hi = m.jnt_range[m.joint(n).id]
                d2.qpos[a] = min(hi, max(lo, d2.qpos[a] + dq[k]))
        return {n: d2.qpos[a] / DEG for n, a in zip(self.leg_dofs[s], qads)}


def arm_ik(f, s, pelvis_pos, pelvis_quat, target, iters=10):
    """shoulder + elbow angles that put the hand site on a world point, for a given pelvis pose"""
    m, d2 = f.m, f.scratch
    d2.qpos[:] = f.d.qpos; d2.qpos[0:3] = pelvis_pos; d2.qpos[3:7] = pelvis_quat
    names = [f'sh_y_{s}', f'sh_x_{s}', f'sh_z_{s}', f'el_{s}']
    site = m.site(f'hand_{s}').id
    jp = np.zeros((3, m.nv))
    e_ = f.qa[f'el_{s}']; d2.qpos[e_] = max(d2.qpos[e_], 10 * DEG)
    for _ in range(iters):
        mujoco.mj_kinematics(m, d2); mujoco.mj_comPos(m, d2)
        e = target - d2.site_xpos[site]
        if np.linalg.norm(e) < 1e-3:
            break
        mujoco.mj_jacSite(m, d2, jp, None, site)
        Jm = jp[:, [f.da[n] for n in names]]
        dq = Jm.T @ np.linalg.solve(Jm @ Jm.T + 1e-3 * np.eye(3), e)
        for k, n in enumerate(names):
            lo, hi = m.jnt_range[m.joint(n).id]
            d2.qpos[f.qa[n]] = min(hi, max(lo, d2.qpos[f.qa[n]] + dq[k]))
    return {n: d2.qpos[f.qa[n]] / DEG for n in names}


class Balance:
    """Standing balance + step reflex. upper(t) returns keyed degrees for spine, neck and arms."""

    def __init__(self, f: Fighter, upper, height_drop=0.05):
        self.f = f; self.upper = upper; T = f.T
        self.B = T['balance']; self.S = T['step']
        mujoco.mj_forward(f.m, f.d)
        self.plant = {s: self._ankle_now(s) for s in 'lr'}
        self.plant_yaw = {s: self._foot_yaw(s) for s in 'lr'}  # planted feet keep the yaw they landed with
        self.state = {s: 'stance' for s in 'lr'}
        self.swing = None
        self.last_touch = -1.0
        self.h = f.d.qpos[2] - height_drop
        self.steps = []
        self.pelvis_xy = f.d.qpos[0:2].copy()
        self.dt = 5 * f.m.opt.timestep  # control period
        # the balance works in his heading frame (x = where he faces, y = his left), so it holds at any yaw
        w, x, y, z = f.d.qpos[3:7]
        self.heading = math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))
        self.hold_heading = False  # True: the stance hips also turn the pelvis back to `heading` (not only damp the yaw)
        self.com_ahead = None  # rest only: pull the CoM this far ahead of the ankles instead of mid-foot (balance_point)
        self.leg_reach = 0.96  # share of the full leg length the stance legs may stretch to (rest pose: almost straight)

    def loc(self, v):
        """world xy vector -> heading frame (forward, left)"""
        c, s = math.cos(self.heading), math.sin(self.heading)
        return np.array([c * v[0] + s * v[1], -s * v[0] + c * v[1]])

    def wld(self, v):
        """heading frame (forward, left) -> world xy"""
        c, s = math.cos(self.heading), math.sin(self.heading)
        return np.array([c * v[0] - s * v[1], s * v[0] + c * v[1]])

    def height(self, pxy):
        """pelvis height: the standing height, lowered so every planted leg can still reach its foot"""
        L = self.f.T['body']['length']; reach = self.leg_reach * (L['thigh'] + L['shin'])
        h = self.h
        for s in 'lr':
            if self.state[s] != 'stance':
                continue
            hip = np.array([pxy[0], pxy[1] + (1 if s == 'l' else -1) * L['hip_width'] / 2])
            r = np.linalg.norm(self.plant[s][:2] - hip)
            if r < reach:
                h = min(h, self.plant[s][2] + math.sqrt(reach * reach - r * r) + 0.02)
        return h

    def _foot_yaw(self, s):
        w, x, y, z = self.f.d.xquat[self.f.foot_body[s]]
        return math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))

    def _ankle_now(self, s):
        p = self.f.d.site(f'ankle_{s}').xpos.copy()
        return p

    def balance_point(self, P):
        """Where the centre of mass is pulled at rest: a little in front of the stance ankles (people stand with
        the CoM ~5 cm ahead of the ankle, not over the middle of the foot, which loads the calves for nothing).
        Only at rest (rest.py sets com_ahead from rest.characters.<id>.stance.com_ahead): in the push grid it
        caught fewer pushes. Otherwise the middle of the support polygon."""
        ahead = self.com_ahead
        if ahead is None or not P:
            return np.mean(np.array(P), axis=0) if P else self.f.com()[:2]
        pts = []
        for s in 'lr':
            if self.state[s] == 'stance':
                R = self.f.d.geom_xmat[self.f.foot_geom[s]].reshape(3, 3)
                fwd = R[:2, 0] / (np.linalg.norm(R[:2, 0]) + 1e-9)
                pts.append(self._ankle_now(s)[:2] + fwd * ahead)
        return np.mean(np.array(pts), axis=0)

    def support(self):
        P = []
        for s in 'lr':
            if self.state[s] == 'stance':
                P += [c[:2] for c in self.f.foot_corners(s)]
        return P

    def capture_point(self):
        c = self.f.com(); v = self.f.com_vel()
        w = math.sqrt(self.g_over_h(c))
        return c[:2] + self.B['capture_lookahead'] * v[:2] / w

    def g_over_h(self, c):
        return self.f.g / max(0.3, c[2])

    def predict_xi(self, xi, st, t_left):
        """linear inverted pendulum: during single support the capture point runs away from the stance foot"""
        cop = np.mean(np.array([c[:2] for c in self.f.foot_corners(st)]), axis=0)
        w = math.sqrt(self.g_over_h(self.f.com()))
        return cop + (xi - cop) * math.exp(w * max(0.0, t_left))

    def step_target(self, sw, xi, cen, t_left=None):
        st = 'r' if sw == 'l' else 'l'
        a = {s: self.plant[s][:2] for s in 'lr'}
        xi = self.predict_xi(xi, st, self.S['duration'] if t_left is None else t_left)
        dirv = xi - cen; n = np.linalg.norm(dirv)
        u = dirv / n if n > 1e-6 else np.zeros(2)
        target = xi + self.S['overshoot'] * u
        # keep a minimum stance width on the swing foot's side (no crossing over)
        side = 1 if sw == 'l' else -1
        rel = self.loc(target - a[st])  # sideways distance is measured in his heading frame
        if side * rel[1] < self.S['min_width']:
            rel[1] = side * self.S['min_width']
        if side * rel[1] > self.S['max_width']:
            rel[1] = side * self.S['max_width']
        target = a[st] + self.wld(rel)
        step = target - a[sw]; L = np.linalg.norm(step)
        if L > self.S['max_length']:
            target = a[sw] + step / L * self.S['max_length']
        return np.array([target[0], target[1], self.plant[sw][2]])

    def plan_step(self, t, xi, P):
        cen = np.mean(np.array(P), axis=0)
        dirv = xi - cen; n = np.linalg.norm(dirv)
        if n < 1e-6:
            return
        u = dirv / n
        # swing foot: lateral fall -> the foot on that side steps out; forward/back -> the trailing foot steps through
        a = {s: self.plant[s][:2] for s in 'lr'}
        ul = self.loc(u)
        if abs(ul[1]) > abs(ul[0]):
            sw = 'l' if ul[1] > 0 else 'r'
        else:
            sw = min('lr', key=lambda s: float(np.dot(a[s], u)))
        p0 = self.plant[sw].copy()
        self.swing = dict(side=sw, t0=t, p0=p0, pT=self.step_target(sw, xi, cen))
        self.state[sw] = 'swing'
        self.steps.append(dict(t=round(t, 3), side=sw, frm=p0.tolist(), to=self.swing['pT'].tolist()))

    def control(self, t):
        f = self.f; d = f.d
        q = {n: 0.0 for n in f.J}
        q.update(self.upper(t))
        # the forearm helps the weak wrist: when the blade lags behind its key, the elbow turns to carry it back
        e = q['wr_y_r'] - d.qpos[f.qa['wr_y_r']] / DEG
        q['el_r'] += max(-f.T['wobble']['arm_assist_max'], min(f.T['wobble']['arm_assist_max'], f.T['wobble']['arm_assist'] * e))
        c = f.com(); xi = self.capture_point()
        P = self.support(); H = hull(P) if len(P) >= 3 else []
        cen = self.balance_point(P) if P else c[:2]
        mg = margin(H, xi) if H else -1
        active = t >= self.B['reaction_delay']
        if active and self.swing is None and t - self.last_touch > self.S['cooldown'] and mg < self.B['comfort_margin']:
            self.plan_step(t, xi, P)
            P = self.support(); cen = self.balance_point(P)
        err = (xi - cen) if active else np.zeros(2)
        if self.swing is not None:
            err = err * self.S['stance_feedback']  # while stepping the stance leg does not fight the fall
        # pelvis target: follow towards the support centre (hip strategy), upright, keep height
        # hip strategy: the stance legs push the pelvis a little towards the support centre (capped, so they
        # never fight the fall); during a step they just hold height and posture
        goal = cen + (d.qpos[0:2] - c[:2]) if self.swing is None else d.qpos[0:2].copy()
        off = goal - d.qpos[0:2]; nrm = np.linalg.norm(off); cap = self.B['pelvis_reach']
        if nrm > cap:
            off *= cap / nrm
        ppos = np.array([d.qpos[0] + off[0], d.qpos[1] + off[1], self.height(d.qpos[0:2] + off)])
        # keep current yaw (or the heading), remove tilt
        w, x, y, z = d.qpos[3:7]
        yaw = math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z))
        if self.hold_heading:
            yaw = yaw + wrap(self.heading - yaw)
        pq = np.zeros(4); mujoco.mju_axisAngle2Quat(pq, np.array([0, 0, 1.0]), yaw)
        for s in 'lr':
            if self.state[s] == 'swing':
                u = (t - self.swing['t0']) / self.S['duration']
                if u < self.S['retarget_until']:
                    self.swing['pT'] = self.step_target(s, xi, cen, (1 - u) * self.S['duration']); self.steps[-1]['to'] = self.swing['pT'].tolist()
                p = self.swing['p0'] + (self.swing['pT'] - self.swing['p0']) * smooth(u)
                p = p + np.array([0, 0, self.S['lift'] * math.sin(math.pi * min(1, u))])
                if u >= 1:
                    p[2] -= 0.02  # press down until contact
                # the swing foot goes to a world point, so solve from where the pelvis really is
                q.update(f.leg_ik(s, d.qpos[0:3].copy(), d.qpos[3:7].copy(), p, foot_yaw=yaw))
            else:
                q.update(f.leg_ik(s, ppos, pq, self.plant[s], foot_yaw=self.plant_yaw[s]))
        # ankle strategy (sagittal + lateral) and trunk (hip strategy), in his heading frame
        el = self.loc(err)
        for s in 'lr':
            if self.state[s] == 'stance':
                q[f'an_y_{s}'] -= self.B['ankle_gain'] * el[0]
                q[f'an_x_{s}'] += self.B['ankle_gain_lat'] * el[1] * (1 if s == 'l' else -1)
        # virtual force on the pelvis through the stance legs: push the centre of mass back towards the support
        stance = [s for s in 'lr' if self.state[s] == 'stance']
        tau = {}
        if active and stance:
            M = float(sum(f.m.body_mass)); w2 = self.g_over_h(c)
            F = np.zeros(3); F[:2] = -M * w2 * self.B['force_gain'] * err
            jp = np.zeros((3, f.m.nv))
            for s in stance:
                mujoco.mj_jacSite(f.m, d, jp, None, f.m.site(f'ankle_{s}').id)
                for n in f.leg_dofs[s][:4]:
                    tau[n] = -float(jp[:, f.da[n]] @ (F / len(stance)))
        q['sp_y'] += self.B['trunk_gain'] * el[0]
        q['sp_x'] += self.B['trunk_gain'] * el[1]
        # touchdown
        if self.swing is not None:
            s = self.swing['side']; u = (t - self.swing['t0']) / self.S['duration']
            if u >= 1 and (f.foot_contact(s) or u > 1.6):
                self.state[s] = 'stance'; self.plant[s] = self._ankle_now(s); self.plant[s][2] = self.swing['p0'][2]
                self.plant_yaw[s] = self._foot_yaw(s)
                self.swing = None; self.last_touch = t
        # keep the pelvis upright in the world: a torque on the pelvis made by the stance hips (SIMBICON-style)
        if stance:
            qd = np.zeros(3); mujoco.mju_subQuat(qd, pq, d.qpos[3:7].copy())  # rotation from current to upright, local frame
            R = d.xmat[f.pelvis].reshape(3, 3)
            err_w = R @ qd; omega = R @ d.qvel[3:6]
            Tq = self.B['posture_kp'] * err_w - self.B['posture_kd'] * omega
            Tq[2] *= 0.3
            for s in stance:
                for n in f.leg_dofs[s][:3]:
                    ax = d.xaxis[f.m.joint(n).id]
                    tau[n] = tau.get(n, 0.0) - float(ax @ Tq) / len(stance)
        stance_joints = [n for s in 'lr' if self.state[s] == 'stance' for n in f.leg_dofs[s]]
        f.apply(q, ff_joints=f.leg_dofs[self.swing['side']] if self.swing else (), tau=tau, no_vff=stance_joints)
        return dict(xi=xi.tolist(), margin=mg, hull=[list(map(float, h)) for h in H])


def record(f: Fighter, info, extra=None):
    d = f.d
    fr = dict(t=round(d.time, 4), S={n: d.site(n).xpos.tolist() for n in SITES}, com=f.com().tolist(),
              eff={k: round(v, 3) for k, v in f.effort().items()},
              feet={s: [c.tolist() for c in f.foot_corners(s)] for s in 'lr'},
              wrist=d.qpos[f.qa['wr_y_r']] / DEG,
              neck=[d.qpos[f.qa['nk_y']] / DEG, d.qpos[f.qa['nk_x']] / DEG])
    if f.T.get('_mh'):  # MakeHuman body: rigid body poses for the pixel-look preview (mh_render.py)
        fr['B'] = {n: [round(float(v), 5) for v in (*d.xpos[i], *d.xquat[i])] for n, i in f.body_ids().items()}
    fr.update(info or {})
    if extra:
        fr.update(extra)
    return fr
