#!/usr/bin/env python3
"""Spike generator for red as a MuJoCo humanoid (issue #56). Writes the MJCF the Godot test loads:

    python tools/mujoco/red_model.py > addons/stickframe/editor/mujoco/models/red_spike.xml

Throwaway: the real model is built from the character parameters in the editor (#53).
"""
# Red as a MuJoCo humanoid: 80 kg, segment masses from docs/PHYSICS.md, 5 kg tip-heavy sword in the right hand,
# every joint driven by a torque motor whose limit is the muscle strength from PHYSICS.md §2.
# Frame: z up, red faces +x, his left is +y, his right is -y.
KP=dict(neck=60,trunk=1500,shoulder=400,elbow=150,wrist=60,hip=1500,knee=1500,ankle=3000)
KV=0.05
GROUPS={'nk':'neck','sp':'trunk','sh':'shoulder','el':'elbow','wr':'wrist','hip':'hip','knee':'knee','an':'ankle'}
def GROUP(n): return GROUPS[n.split('_')[0]]
STRENGTH=dict(neck=30,trunk=200,shoulder=70,elbow=60,wrist=15,hip=200,knee=220,ankle=130)
def joint(name,axis,rng,group):
    return f'<joint name="{name}" type="hinge" axis="{axis}" range="{rng[0]} {rng[1]}" damping="1" armature="0.02"/>'
def arm(side):
    s=1 if side=='l' else -1; G='shoulder'
    sword='' if side=='l' else '''
            <body name="sword" pos="0.07 0 0">
              <geom name="grip" type="capsule" fromto="0 0 -0.03 0 0 0.17" size="0.018" mass="0.6" rgba="0 0 0 1"/>
              <geom name="blade" type="box" pos="0 0 0.62" size="0.006 0.045 0.47" mass="4.4" rgba="0 0 0 1"/>
              <site name="tip" pos="0 0 1.09"/><site name="hilt" pos="0 0 0"/>
            </body>'''
    return f'''
      <body name="uarm_{side}" pos="0 {0.19*s} 0.42">
        {joint(f'sh_x_{side}','1 0 0',(-170,170),G)}{joint(f'sh_y_{side}','0 1 0',(-170,90),G)}{joint(f'sh_z_{side}','0 0 1',(-90,90),G)}
        <geom type="capsule" fromto="0 0 0 0 {0.30*s} 0" size="0.04" mass="2.4"/>
        <site name="elbow_{side}" pos="0 {0.30*s} 0"/>
        <body name="farm_{side}" pos="0 {0.30*s} 0">
          {joint(f'el_{side}','0 0 1',(-150,0) if s>0 else (0,150),'elbow')}
          <geom type="capsule" fromto="0 0 0 0 {0.26*s} 0" size="0.035" mass="1.5"/>
          <body name="hand_{side}" pos="0 {0.26*s} 0">
            {joint(f'wr_x_{side}','0 1 0',(-75,75),'wrist')}{joint(f'wr_z_{side}','1 0 0',(-40,40),'wrist')}
            <geom type="sphere" pos="0 {0.04*s} 0" size="0.04" mass="0.5"/>
            <site name="hand_{side}" pos="0 {0.05*s} 0"/>
            <body name="gripframe_{side}" pos="0 {0.05*s} 0" euler="0 90 0">{sword}
            </body>
          </body>
        </body>
      </body>'''
def leg(side):
    s=1 if side=='l' else -1
    return f'''
    <body name="thigh_{side}" pos="0 {0.09*s} -0.02">
      {joint(f'hip_x_{side}','1 0 0',(-40,60) if s>0 else (-60,40),'hip')}{joint(f'hip_y_{side}','0 1 0',(-120,30),'hip')}{joint(f'hip_z_{side}','0 0 1',(-40,40),'hip')}
      <geom type="capsule" fromto="0 0 0 0 0 -0.44" size="0.06" mass="8"/>
      <body name="shin_{side}" pos="0 0 -0.44">
        {joint(f'knee_{side}','0 1 0',(0,150),'knee')}
        <geom type="capsule" fromto="0 0 0 0 0 -0.43" size="0.045" mass="3.7"/>
        <site name="knee_{side}" pos="0 0 0"/>
        <body name="foot_{side}" pos="0 0 -0.43">
          {joint(f'an_y_{side}','0 1 0',(-45,45),'ankle')}{joint(f'an_x_{side}','1 0 0',(-30,30),'ankle')}
          <geom name="foot_{side}" type="box" pos="0.05 0 -0.045" size="0.12 0.05 0.025" mass="1.1" friction="1.0 0.02 0.01"/>
          <site name="ankle_{side}" pos="0 0 0"/>
        </body>
      </body>
    </body>'''
def actuators():
    import re
    out=[]
    for n in re.findall(r'joint name="([a-z_]+)" type="hinge"',xml_body()):
        g=GROUP(n); kp=KP[g]; out.append(f'<position name="{n}" joint="{n}" kp="{kp}" kv="{KV*kp}" forcerange="-{STRENGTH[g]} {STRENGTH[g]}" ctrlrange="-3.2 3.2" ctrllimited="true" forcelimited="true"/>')
    return '<actuator>'+''.join(out)+'</actuator>'
def xml():
    return xml_body().replace('</mujoco>',actuators()+'</mujoco>')
def xml_body():
    return f'''<mujoco model="red">
  <compiler angle="degree" inertiafromgeom="true"/>
  <option timestep="0.002" gravity="0 0 -9.81" integrator="implicitfast"/>
  <default><geom rgba="0.95 0.22 0.3 1" friction="0.9 0.02 0.01" condim="3"/></default>
  <worldbody>
    <geom name="floor" type="plane" size="20 20 0.1" rgba="0.2 0.2 0.22 1"/>
    <body name="pelvis" pos="0 0 0.965">
      <freejoint name="root"/>
      <geom type="capsule" fromto="0 -0.09 0 0 0.09 0" size="0.08" mass="12"/>
      <site name="hips" pos="0 0 0"/>
      <body name="abdomen" pos="0 0 0.12">
        {joint('sp_x','1 0 0',(-35,35),'trunk')}{joint('sp_y','0 1 0',(-30,60),'trunk')}{joint('sp_z','0 0 1',(-45,45),'trunk')}
        <geom type="capsule" fromto="0 0 0 0 0 0.2" size="0.09" mass="14"/>
        <body name="chest" pos="0 0 0.2">
          <geom type="capsule" fromto="0 -0.12 0.15 0 0.12 0.15" size="0.09" mass="14"/>
          <site name="neck" pos="0 0 0.24"/>
          <body name="head" pos="0 0 0.26">
            {joint('nk_y','0 1 0',(-40,40),'neck')}{joint('nk_x','1 0 0',(-30,30),'neck')}
            <geom type="sphere" pos="0 0 0.12" size="0.11" mass="6.4"/>
            <site name="head" pos="0 0 0.12"/>
          </body>
          {arm('l')}{arm('r')}
        </body>
      </body>
      {leg('l')}{leg('r')}
    </body>
  </worldbody>
</mujoco>'''
if __name__ == '__main__':
    print(xml())
