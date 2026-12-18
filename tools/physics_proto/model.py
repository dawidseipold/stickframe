# Generic stickman as a MuJoCo humanoid, built from tuning.json.
# Frame: z up, the fighter faces +x, his left is +y. Zero pose = standing straight, arms hanging.
# Every hinge is driven by a position motor whose torque limit is the muscle strength (PHYSICS.md section 2).
import json, os, math
import numpy as np
import mujoco

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.environ.get('SF_PHYS_WORK', '/tmp/phys')  # scratch output: sim json, frames, gifs
os.makedirs(WORK, exist_ok=True)
TUNING = json.load(open(os.path.join(HERE, 'tuning.json')))
if TUNING['character'].get('body'):  # the character's MakeHuman body (mhmodel.py, bodies/<id>.json)
    import mhmodel
    TUNING = mhmodel.apply_body(TUNING, TUNING['character']['body'])

PREFIX_GROUP = {'nk': 'neck', 'sp': 'trunk', 'sh': 'shoulder', 'el': 'elbow', 'wr': 'wrist',
                'hip': 'hip', 'knee': 'knee', 'an': 'ankle'}


def group_of(joint_name: str) -> str:
    return PREFIX_GROUP[joint_name.split('_')[0]]


def _j(name, axis, lo, hi):
    return (f'<joint name="{name}" type="hinge" axis="{axis}" range="{lo} {hi}" '
            f'damping="0.5" armature="0.01" limited="true"/>')


def _sword(T):
    s = T['sword']
    gl, bl, m = s['grip_length'], s['blade_length'], s['mass']
    grip_m = 0.08 * m
    blade_m = m - grip_m
    outer = blade_m * s['tip_heavy_share']
    inner = blade_m - outer
    h = bl / 4
    # blade along +x of the sword frame, hand at 0, pommel behind
    return f'''
          <body name="sword" pos="0 0 -0.05" euler="0 {90 - s['grip']['neutral_angle']} 0">
            <geom name="grip" type="capsule" fromto="{-gl/2} 0 0 {gl/2} 0 0" size="0.016" mass="{grip_m:.3f}" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_in" type="box" pos="{gl/2 + h} 0 0" size="{h} 0.006 0.04" mass="{inner:.3f}" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_out" type="box" pos="{gl/2 + 3*h} 0 0" size="{h} 0.006 0.045" mass="{outer:.3f}" rgba="0.1 0.1 0.1 1"/>
            <site name="hilt" pos="0 0 0"/><site name="tip" pos="{gl/2 + bl} 0 0"/>
          </body>'''


def _arm(T, side):
    L = T['body']['length']
    mf = T['body']['mass_fraction']
    M = T['body']['mass']
    s = 1 if side == 'l' else -1
    ab = '1 0 0' if s > 0 else '-1 0 0'
    C = T['body']['collision']
    sword = _sword(T) if side == 'r' else ''
    g = T['sword']['grip']
    # wr_y: 0 = neutral grip, + tips the blade up (radial), - down (ulnar); wr_z swings it sideways
    wr_lo, wr_hi, wr_side = -g['ulnar_limit'], g['radial_limit'], g['side_limit']
    ua, fa = L['upper_arm'], L['forearm']
    return f'''
        <body name="uarm_{side}" pos="0 {s*L['shoulder_width']/2} {L['chest']*0.75}">
          {_j(f'sh_y_{side}', '0 -1 0', -60, 180)}{_j(f'sh_x_{side}', ab, -30, 170)}{_j(f'sh_z_{side}', '0 0 1', -80, 80)}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {-ua}" size="0.04" mass="{M*mf['upper_arm']:.3f}"/>
<geom name="col_uarm_{side}" type="capsule" fromto="0 0 0 0 0 {-ua}" size="{C['upper_arm_radius']}" mass="0.001" rgba="0 0 0 0"/>
          <site name="elbow_{side}" pos="0 0 {-ua}"/>
          <body name="farm_{side}" pos="0 0 {-ua}">
            {_j(f'el_{side}', '0 -1 0', 0, 150)}
            <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {-fa}" size="0.035" mass="{M*mf['forearm_hand']*0.7:.3f}"/>
<geom name="col_farm_{side}" type="capsule" fromto="0 0 0 0 0 {-fa}" size="{C['forearm_radius']}" mass="0.001" rgba="0 0 0 0"/>
            <body name="hand_{side}" pos="0 0 {-fa}">
              {_j(f'wr_y_{side}', '0 -1 0', wr_lo, wr_hi)}{_j(f'wr_z_{side}', '0 0 1', -wr_side, wr_side)}
              <geom contype="0" conaffinity="0" type="sphere" pos="0 0 -0.04" size="0.04" mass="{M*mf['forearm_hand']*0.3:.3f}"/>
<geom name="col_hand_{side}" type="sphere" pos="0 0 -0.05" size="{C['hand_radius']}" mass="0.001" rgba="0 0 0 0"/>
              <site name="hand_{side}" pos="0 0 -0.05"/>{sword}
            </body>
          </body>
        </body>'''


def _leg(T, side):
    L = T['body']['length']
    mf = T['body']['mass_fraction']
    M = T['body']['mass']
    s = 1 if side == 'l' else -1
    ab = '1 0 0' if s > 0 else '-1 0 0'
    th, sh, ah = L['thigh'], L['shin'], L['ankle_height']
    C = T['body']['collision']
    shin_m = M * mf['shin_foot'] * 0.75
    foot_m = M * mf['shin_foot'] * 0.25
    return f'''
      <body name="thigh_{side}" pos="0 {s*L['hip_width']/2} -0.02">
        {_j(f'hip_y_{side}', '0 -1 0', -30, 120)}{_j(f'hip_x_{side}', ab, -30, 60)}{_j(f'hip_z_{side}', '0 0 1', -40, 40)}
        <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {-th}" size="0.06" mass="{M*mf['thigh']:.3f}"/>
<geom name="col_thigh_{side}" type="capsule" fromto="0 0 0 0 0 {-th}" size="{C['thigh_radius']}" mass="0.001" rgba="0 0 0 0"/>
        <site name="knee_{side}" pos="0 0 {-th}"/>
        <body name="shin_{side}" pos="0 0 {-th}">
          {_j(f'knee_{side}', '0 1 0', 0, 150)}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {-sh}" size="0.045" mass="{shin_m:.3f}"/>
<geom name="col_shin_{side}" type="capsule" fromto="0 0 0 0 0 {-(sh - C['shin_radius'])}" size="{C['shin_radius']}" mass="0.001" rgba="0 0 0 0"/>
          <body name="foot_{side}" pos="0 0 {-sh}">
            {_j(f'an_y_{side}', '0 -1 0', -45, 35)}{_j(f'an_x_{side}', ab, -25, 25)}
            <geom name="foot_{side}" type="box" pos="0.05 0 {-(ah-0.025)}" size="0.12 0.05 0.025" mass="{foot_m:.3f}" friction="1.0 0.02 0.01"/>
            <site name="ankle_{side}" pos="0 0 0"/>
            <site name="sole_{side}" pos="0 0 {-ah}"/>
          </body>
        </body>
      </body>'''


def _sword_rest_pairs(T):
    """Body parts the blade can rest on (red's sword on his shoulder). Explicit pairs: the body itself has no
    self-collision, so only the blade touches these."""
    parts = T['body']['collision'].get('sword_rests_on', [])
    return '<contact>' + ''.join(f'<pair geom1="{b}" geom2="{p}" friction="0.8 0.8 0.02 0.01 0.01"/>'
                                 for p in parts for b in ('blade_in', 'blade_out')) + '</contact>' if parts else ''


def xml_body(T=TUNING):
    if T.get('_mh'):
        import mhmodel
        return mhmodel.xml_body(T, _j).replace('__PAIRS__', _sword_rest_pairs(T))
    L = T['body']['length']
    mf = T['body']['mass_fraction']
    M = T['body']['mass']
    g = 9.81 * T['world']['gravity_scale']
    trunk = M * mf['trunk']
    C = T['body']['collision']
    pz = L['thigh'] + L['shin'] + L['ankle_height'] + 0.02
    return f'''<mujoco model="stickman">
  <compiler angle="degree" inertiafromgeom="true"/>
  <option timestep="{T['world']['timestep']}" gravity="0 0 {-g}" integrator="implicitfast"/>
  <default><geom rgba="0.95 0.22 0.3 1" friction="0.9 0.02 0.01" condim="3" contype="1" conaffinity="2"/></default>
  <worldbody>
    <geom name="floor" type="plane" size="30 30 0.1" rgba="0.2 0.2 0.22 1" contype="2" conaffinity="1"/>
    <body name="pelvis" pos="0 0 {pz}">
      <freejoint name="root"/>
      <geom contype="0" conaffinity="0" type="capsule" fromto="0 -0.09 0 0 0.09 0" size="0.08" mass="{trunk*0.3:.3f}"/>
<geom name="col_pelvis" type="capsule" fromto="0 -0.06 0 0 0.06 0" size="{C['trunk_radius']}" mass="0.001" rgba="0 0 0 0"/>
      <geom name="seat" type="box" pos="-0.03 0 -0.04" size="0.09 0.12 0.05" mass="0.01" rgba="0.95 0.22 0.3 0.3"/>
      <site name="hips" pos="0 0 0"/>
      <body name="abdomen" pos="0 0 0.12">
        {_j('sp_y', '0 1 0', -30, 70)}{_j('sp_x', '1 0 0', -35, 35)}{_j('sp_z', '0 0 1', -45, 45)}
        <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {L['abdomen']}" size="0.09" mass="{trunk*0.35:.3f}"/>
<geom name="col_abdomen" type="capsule" fromto="0 0 0 0 0 {L['abdomen']}" size="{C['trunk_radius']}" mass="0.001" rgba="0 0 0 0"/>
        <body name="chest" pos="0 0 {L['abdomen']}">
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 -0.12 {L['chest']*0.6} 0 0.12 {L['chest']*0.6}" size="0.09" mass="{trunk*0.35:.3f}"/>
<geom name="col_chest" type="capsule" fromto="0 0 0 0 0 {L['chest']}" size="{C['trunk_radius']}" mass="0.001" rgba="0 0 0 0"/>
          <site name="neck" pos="0 0 {L['chest']}"/>
          <body name="head" pos="0 0 {L['chest']+0.02}">
            {_j('nk_y', '0 1 0', -40, 50)}{_j('nk_x', '1 0 0', -30, 30)}
            <geom contype="0" conaffinity="0" type="sphere" pos="0 0 0.12" size="0.11" mass="{M*mf['head']:.3f}"/>
<geom name="col_head" type="sphere" pos="0 0 {C['head_center']}" size="{C['head_radius']}" mass="0.001" rgba="0 0 0 0"/>
            <site name="head" pos="0 0 0.12"/>
          </body>
          {_arm(T, 'l')}{_arm(T, 'r')}
        </body>
      </body>
      {_leg(T, 'l')}{_leg(T, 'r')}
    </body>
  </worldbody>
  {_sword_rest_pairs(T)}
</mujoco>'''


def joint_names(T=TUNING):
    import re
    return re.findall(r'joint name="([a-z_]+)" type="hinge"', xml_body(T))


def strength(T, group):
    s = T['strength'][group] * T['character']['strength_multiplier']
    if T['world']['scale_strength_with_gravity']:
        s *= T['world']['gravity_scale']
    return s


def xml(T=TUNING):
    out = []
    for n in joint_names(T):
        g = group_of(n)
        kp = T['stiffness'][g] * (T['world']['gravity_scale'] if T['world']['scale_strength_with_gravity'] else 1)
        kv = T['damping_ratio_kv'] * kp
        f = strength(T, g)
        lo = strength(T, 'wrist_ulnar') if n.startswith('wr_y') else f  # wrist: + radial (weak), - ulnar (strong)
        out.append(f'<position name="{n}" joint="{n}" kp="{kp:.2f}" kv="{kv:.3f}" forcerange="{-lo:.1f} {f:.1f}" '
                   f'ctrlrange="-3.2 3.2" ctrllimited="true" forcelimited="true"/>')
    # sensors read by the sampling planner (getup_opt.py) straight from batched rollouts
    sens = ('<framepos name="s_head" objtype="site" objname="head"/><framepos name="s_hips" objtype="site" objname="hips"/>'
            '<framepos name="s_ank_l" objtype="site" objname="ankle_l"/><framepos name="s_ank_r" objtype="site" objname="ankle_r"/>'
            '<subtreecom name="s_com" body="pelvis"/><subtreelinvel name="s_comvel" body="pelvis"/>'
            '<framezaxis name="s_chest_up" objtype="body" objname="chest"/><framexaxis name="s_facing" objtype="body" objname="pelvis"/>'
            '<framelinvel name="s_vank_l" objtype="site" objname="ankle_l"/><framelinvel name="s_vank_r" objtype="site" objname="ankle_r"/>')
    return xml_body(T).replace('</mujoco>', '<actuator>' + ''.join(out) + '</actuator><sensor>' + sens + '</sensor></mujoco>')


def build(T=TUNING):
    m = mujoco.MjModel.from_xml_string(xml(T))
    return m, mujoco.MjData(m)


SITES = ['head', 'neck', 'hips', 'elbow_l', 'hand_l', 'elbow_r', 'hand_r', 'knee_l', 'ankle_l', 'knee_r', 'ankle_r', 'hilt', 'tip']

if __name__ == '__main__':
    m, d = build()
    print('mass', round(sum(m.body_mass), 2), 'nq', m.nq, 'nu', m.nu)
    sw = m.body('sword').id
    print('sword mass', m.body_mass[sw], 'com from hand', m.body_ipos[sw])
