# The MuJoCo humanoid built on a character's MakeHuman body (core/model/bodies, measured by export_bodies.gd into
# bodies/<id>.json): joint positions, segment thickness and the weapon come from the real body, masses from the
# fitted shapes' volumes scaled to the character's weight. Same body, joint, site and geom names as model.py, so the
# controllers (ctrl.py, rest.py, getup_opt.py) run on it unchanged.
# Frame: z up, the fighter faces +x, his left is +y. Zero pose = the body's rest pose (standing, arms hanging).
import json, os, math, copy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def load(name):
    return json.load(open(os.path.join(HERE, 'bodies', f'{name}.json')))


def _v(a):
    return np.array(a, dtype=float)


def _f(v):
    return ' '.join(f'{x:.4f}' for x in v)


def measure(B):
    """Joint positions (np arrays), radii and segment volumes of a measured body."""
    J = {k: _v(v) for k, v in B['joints'].items()}
    S = B['segments']
    r = lambda b, lo=0.02: max(lo, S.get(b, {}).get('radius', 0.0))
    box = lambda *bs: (np.min([_v(S[b]['bbox'][0]) for b in bs if b in S], axis=0), np.max([_v(S[b]['bbox'][1]) for b in bs if b in S], axis=0))
    G = dict(J=J)
    G['head_c'] = (J['Head'] + J['HeadTop']) / 2
    G['head_r'] = (J['HeadTop'][2] - J['Head'][2]) / 2
    G['pelvis_box'] = box('Hips')
    G['abdomen_box'] = box('Spine', 'Chest')
    G['chest_box'] = box('UpperChest', 'LeftShoulder', 'RightShoulder')
    G['r'] = {k: r(b) for k, b in (('uarm', 'LeftUpperArm'), ('farm', 'LeftLowerArm'), ('thigh', 'LeftUpperLeg'), ('shin', 'LeftLowerLeg'), ('neck', 'Neck'))}
    hb = box('LeftHand'); G['hand_r'] = max(0.03, float(np.min(hb[1] - hb[0])) / 2)
    G['foot_box'] = box('LeftFoot')
    return G


def lengths(B):
    """Values for tuning body.length, so the controllers use the real limb lengths."""
    J = {k: _v(v) for k, v in B['joints'].items()}
    d = lambda a, b: float(np.linalg.norm(J[a] - J[b]))
    return {'thigh': d('LeftUpperLeg', 'LeftLowerLeg'), 'shin': d('LeftLowerLeg', 'LeftFoot'), 'ankle_height': float(J['LeftFoot'][2]),
            'upper_arm': d('LeftUpperArm', 'LeftLowerArm'), 'forearm': d('LeftLowerArm', 'LeftHand'),
            'abdomen': d('Spine', 'UpperChest'), 'chest': d('UpperChest', 'Neck'), 'neck': d('Neck', 'Head'),
            'shoulder_width': d('LeftUpperArm', 'RightUpperArm'), 'hip_width': d('LeftUpperLeg', 'RightUpperLeg')}


def apply_body(T, name):
    """A copy of the tuning with the character's MakeHuman body: real lengths and mass; the model is built from it."""
    T = copy.deepcopy(T)
    B = load(name)
    T['body']['length'].update(lengths(B))
    T['body']['mass'] = B['mass']
    T['_mh'] = B
    return T


def _volumes(G):
    """Volume of each fitted shape (m^3), per side for limbs: the mass split."""
    J = G['J']; R = G['r']
    ell = lambda b: math.pi * 4 / 3 * float(np.prod((b[1] - b[0]) / 2))
    cap = lambda r, a, b: math.pi * r * r * float(np.linalg.norm(J[a] - J[b]))
    fb = G['foot_box']
    return {'pelvis': ell(G['pelvis_box']), 'abdomen': ell(G['abdomen_box']), 'chest': ell(G['chest_box']),
            'head': 4 / 3 * math.pi * G['head_r'] ** 3 + cap(R['neck'], 'Neck', 'Head'),
            'uarm': cap(R['uarm'], 'LeftUpperArm', 'LeftLowerArm'), 'farm': cap(R['farm'], 'LeftLowerArm', 'LeftHand'),
            'hand': 4 / 3 * math.pi * G['hand_r'] ** 3,
            'thigh': cap(R['thigh'], 'LeftUpperLeg', 'LeftLowerLeg'), 'shin': cap(R['shin'], 'LeftLowerLeg', 'LeftFoot'),
            'foot': float(np.prod(fb[1] - fb[0])) * 0.6}


def masses(T):
    B = T['_mh']; G = measure(B); V = _volumes(G)
    total = sum(v * (2 if k in ('uarm', 'farm', 'hand', 'thigh', 'shin', 'foot') else 1) for k, v in V.items())
    return {k: B['mass'] * v / total for k, v in V.items()}


def _weapon(T, B, hand_pos, side):
    """The weapon in the hand as the 'sword' body (name kept for the controllers): shaft + head, mass split along
    the handle axis like the mesh points, hammer grip as measured on the body."""
    W = B['weapons'].get('RightHand' if side == 'r' else 'LeftHand')
    if not W or side != 'r':
        return ''
    g = _v(W['grip']); ax = _v(W['axis']); P = np.array(W['points'])
    t = (P - g) @ ax
    if abs(t.min()) > abs(t.max()):  # the blade lies on the far side of the fist
        ax = -ax; t = -t
    far = float(t.max()); back = float(max(0.0, -t.min()))
    m = W['mass']
    grip_m = T['sword']['grip_length'] and 0.08 * m
    # blade mass split: inner / outer half by where the mesh points are
    half = far / 2
    outer_share = float(np.mean(t > half)) if len(t) else T['sword']['tip_heavy_share']
    outer_share = min(0.9, max(0.3, outer_share))
    blade_m = m - grip_m
    # frame: x along the blade, z across (width) from the mesh spread
    perp = P - g - np.outer(t, ax)
    wdir = perp[np.argmax(np.linalg.norm(perp, axis=1))]
    wdir = wdir - ax * (wdir @ ax); wdir /= (np.linalg.norm(wdir) + 1e-9)
    ydir = np.cross(wdir, ax)
    R = np.stack([ax, ydir, wdir], 1)
    width = float(np.percentile(np.abs(perp @ wdir), 90)) if len(P) else 0.04
    thick = max(0.004, float(np.percentile(np.abs(perp @ ydir), 90))) if len(P) else 0.006
    q = np.zeros(4)
    import mujoco
    mujoco.mju_mat2Quat(q, np.ascontiguousarray(R).flatten())
    pos = g - hand_pos
    h = (far - 0.05) / 4
    return f'''
          <body name="sword" pos="{_f(pos)}" quat="{_f(q)}">
            <geom name="grip" type="capsule" fromto="{-back:.4f} 0 0 0.05 0 0" size="0.016" mass="{grip_m:.3f}" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_in" type="box" pos="{0.05 + h:.4f} 0 0" size="{h:.4f} {thick:.4f} {width:.4f}" mass="{blade_m * (1 - outer_share):.3f}" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_out" type="box" pos="{0.05 + 3 * h:.4f} 0 0" size="{h:.4f} {thick:.4f} {width:.4f}" mass="{blade_m * outer_share:.3f}" rgba="0.1 0.1 0.1 1"/>
            <site name="hilt" pos="0 0 0"/><site name="tip" pos="{far:.4f} 0 0"/>
          </body>'''


def xml_body(T, j):
    """MJCF of the MakeHuman humanoid. j = model._j (joint writer, keeps the joint list)."""
    B = T['_mh']; G = measure(B); J = G['J']; M = masses(T); R = G['r']
    C = T['body']['collision']; g = 9.81 * T['world']['gravity_scale']
    g_ = lambda w: ' '.join(f'{x:.4f}' for x in w)
    rel = lambda a, b: J[a] - J[b]
    sole = 0.0
    pb = G['pelvis_box']; ab = G['abdomen_box']; cb = G['chest_box']
    hips = (J['LeftUpperLeg'] + J['RightUpperLeg']) / 2
    pel = np.array([J['Hips'][0], 0.0, hips[2]])

    def ell(name, box, origin, mass, col=True):
        c = (box[0] + box[1]) / 2 - origin; s = (box[1] - box[0]) / 2
        out = f'<geom contype="0" conaffinity="0" type="ellipsoid" pos="{g_(c)}" size="{g_(s)}" mass="{mass:.3f}"/>'
        if col:
            out += f'\n<geom name="col_{name}" type="ellipsoid" pos="{g_(c)}" size="{g_(s)}" mass="0.001" rgba="0 0 0 0"/>'
        return out

    def arm(side):
        S = 'Left' if side == 'l' else 'Right'
        sgn = 1 if side == 'l' else -1
        ab_ = '1 0 0' if sgn > 0 else '-1 0 0'
        ua = J[f'{S}LowerArm'] - J[f'{S}UpperArm']; fa = J[f'{S}Hand'] - J[f'{S}LowerArm']
        tip = J[f'{S}HandTip'] - J[f'{S}Hand']
        g_cfg = T['sword']['grip']
        wr_lo, wr_hi, wr_side = -g_cfg['ulnar_limit'], g_cfg['radial_limit'], g_cfg['side_limit']
        hc = tip * 0.5
        return f'''
        <body name="uarm_{side}" pos="{g_(J[f'{S}UpperArm'] - J['UpperChest'])}">
          {j(f'sh_y_{side}', '0 -1 0', -60, 180)}{j(f'sh_x_{side}', ab_, -30, 170)}{j(f'sh_z_{side}', '0 0 1', -80, 80)}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 {g_(ua)}" size="{R['uarm']:.4f}" mass="{M['uarm']:.3f}"/>
<geom name="col_uarm_{side}" type="capsule" fromto="0 0 0 {g_(ua)}" size="{R['uarm']:.4f}" mass="0.001" rgba="0 0 0 0"/>
          <site name="elbow_{side}" pos="{g_(ua)}"/>
          <body name="farm_{side}" pos="{g_(ua)}">
            {j(f'el_{side}', '0 -1 0', 0, 150)}
            <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 {g_(fa)}" size="{R['farm']:.4f}" mass="{M['farm']:.3f}"/>
<geom name="col_farm_{side}" type="capsule" fromto="0 0 0 {g_(fa)}" size="{R['farm']:.4f}" mass="0.001" rgba="0 0 0 0"/>
            <body name="hand_{side}" pos="{g_(fa)}">
              {j(f'wr_y_{side}', '0 -1 0', wr_lo, wr_hi)}{j(f'wr_z_{side}', '0 0 1', -wr_side, wr_side)}
              <geom contype="0" conaffinity="0" type="sphere" pos="{g_(hc)}" size="{G['hand_r']:.4f}" mass="{M['hand']:.3f}"/>
<geom name="col_hand_{side}" type="sphere" pos="{g_(hc)}" size="{G['hand_r']:.4f}" mass="0.001" rgba="0 0 0 0"/>
              <site name="hand_{side}" pos="{g_(hc)}"/>{_weapon(T, B, J[f'{S}Hand'], side)}
            </body>
          </body>
        </body>'''

    def leg(side):
        S = 'Left' if side == 'l' else 'Right'
        sgn = 1 if side == 'l' else -1
        ab_ = '1 0 0' if sgn > 0 else '-1 0 0'
        th = J[f'{S}LowerLeg'] - J[f'{S}UpperLeg']; sh = J[f'{S}Foot'] - J[f'{S}LowerLeg']
        fb = G['foot_box']; ah = float(J[f'{S}Foot'][2])
        lo = fb[0].copy(); hi = fb[1].copy(); lo[2] = 0.0
        fc = (lo + hi) / 2; fs = (hi - lo) / 2
        fc[1] = 0.0  # foot box centred under the ankle sideways
        fc_rel = np.array([fc[0] - J['LeftFoot'][0], 0.0, fc[2] - ah])
        return f'''
      <body name="thigh_{side}" pos="{g_(J[f'{S}UpperLeg'] - pel)}">
        {j(f'hip_y_{side}', '0 -1 0', -30, 120)}{j(f'hip_x_{side}', ab_, -30, 60)}{j(f'hip_z_{side}', '0 0 1', -40, 40)}
        <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 {g_(th)}" size="{R['thigh']:.4f}" mass="{M['thigh']:.3f}"/>
<geom name="col_thigh_{side}" type="capsule" fromto="0 0 0 {g_(th)}" size="{R['thigh']:.4f}" mass="0.001" rgba="0 0 0 0"/>
        <site name="knee_{side}" pos="{g_(th)}"/>
        <body name="shin_{side}" pos="{g_(th)}">
          {j(f'knee_{side}', '0 1 0', 0, 150)}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 {g_(sh)}" size="{R['shin']:.4f}" mass="{M['shin']:.3f}"/>
<geom name="col_shin_{side}" type="capsule" fromto="0 0 0 {g_(sh * (1 - R['shin'] / np.linalg.norm(sh)))}" size="{R['shin']:.4f}" mass="0.001" rgba="0 0 0 0"/>
          <body name="foot_{side}" pos="{g_(sh)}">
            {j(f'an_y_{side}', '0 -1 0', -45, 35)}{j(f'an_x_{side}', ab_, -25, 25)}
            <geom name="foot_{side}" type="box" pos="{g_(fc_rel)}" size="{g_(fs)}" mass="{M['foot']:.3f}" friction="1.0 0.02 0.01"/>
            <site name="ankle_{side}" pos="0 0 0"/>
            <site name="sole_{side}" pos="0 0 {-ah:.4f}"/>
          </body>
        </body>
      </body>'''

    head_c = G['head_c'] - J['Neck']
    return f'''<mujoco model="stickman_{B['id']}">
  <compiler angle="degree" inertiafromgeom="true"/>
  <option timestep="{T['world']['timestep']}" gravity="0 0 {-g}" integrator="implicitfast"/>
  <default><geom rgba="0.95 0.22 0.3 1" friction="0.9 0.02 0.01" condim="3" contype="1" conaffinity="2"/></default>
  <worldbody>
    <geom name="floor" type="plane" size="30 30 0.1" rgba="0.2 0.2 0.22 1" contype="2" conaffinity="1"/>
    <body name="pelvis" pos="{g_(pel + np.array([0, 0, 0.002]))}">
      <freejoint name="root"/>
      {ell('pelvis', pb, pel, M['pelvis'])}
      <geom name="seat" type="box" pos="{g_((pb[0] + pb[1]) / 2 - pel + np.array([-0.02, 0, -0.03]))}" size="{g_((pb[1] - pb[0]) / 2 * np.array([0.6, 0.7, 0.5]))}" mass="0.01" rgba="0.95 0.22 0.3 0.3"/>
      <site name="hips" pos="0 0 0"/>
      <body name="abdomen" pos="{g_(J['Spine'] - pel)}">
        {j('sp_y', '0 1 0', -30, 70)}{j('sp_x', '1 0 0', -35, 35)}{j('sp_z', '0 0 1', -45, 45)}
        {ell('abdomen', ab, J['Spine'], M['abdomen'])}
        <body name="chest" pos="{g_(J['UpperChest'] - J['Spine'])}">
          {ell('chest', cb, J['UpperChest'], M['chest'])}
          <site name="neck" pos="{g_(J['Neck'] - J['UpperChest'])}"/>
          <body name="head" pos="{g_(J['Neck'] - J['UpperChest'])}">
            {j('nk_y', '0 1 0', -40, 50)}{j('nk_x', '1 0 0', -30, 30)}
            <geom contype="0" conaffinity="0" type="sphere" pos="{g_(head_c)}" size="{G['head_r']:.4f}" mass="{M['head']:.3f}"/>
<geom name="col_head" type="sphere" pos="{g_(head_c)}" size="{G['head_r']:.4f}" mass="0.001" rgba="0 0 0 0"/>
            <site name="head" pos="{g_(head_c)}"/>
          </body>
          {arm('l')}{arm('r')}
        </body>
      </body>
      {leg('l')}{leg('r')}
    </body>
  </worldbody>
  __PAIRS__
</mujoco>'''
