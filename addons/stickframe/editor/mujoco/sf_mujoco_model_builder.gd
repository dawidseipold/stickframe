class_name SFMujocoModelBuilder
extends RefCounted
## Builds the MJCF humanoid for a character from SFPhysicsTuning (+ SFBodyParams, SFWeapon), the
## plugin port of tools/physics_proto/model.py (PR #60). MuJoCo frame: z up, the fighter faces +x,
## his left is +y. Zero pose = standing straight, arms hanging. Every hinge is a position motor
## whose force limit is the muscle strength (docs/PHYSICS.md §2).

const PREFIX_GROUP := {
	"nk": &"neck", "sp": &"trunk", "sh": &"shoulder", "el": &"elbow", "wr": &"wrist",
	"hip": &"hip", "knee": &"knee", "an": &"ankle",
}
## Fraction of trunk mass in pelvis / abdomen / chest.
const TRUNK_SPLIT := [0.3, 0.35, 0.35]
## Share of forearm_hand in the forearm (rest is the hand), of shin_foot in the shin.
const FOREARM_SHARE := 0.7
const SHIN_SHARE := 0.75

var tuning: SFPhysicsTuning
var mass: SFMassModel
var weapon: SFWeapon
var _joints: PackedStringArray = []


func _init(p_tuning: SFPhysicsTuning, p_body: SFBodyParams = null, p_weapon: SFWeapon = null) -> void:
	tuning = p_tuning
	mass = SFMassModel.new(p_tuning, p_body)
	weapon = p_weapon


static func group_of(joint_name: String) -> StringName:
	return PREFIX_GROUP[joint_name.get_slice("_", 0)]


## Hinge names in model order (same as the actuator order).
func get_joint_names() -> PackedStringArray:
	if _joints.is_empty():
		build_xml()
	return _joints


func build_xml() -> String:
	_joints = PackedStringArray()
	var body := _body_xml()
	var act := PackedStringArray()
	for n in _joints:
		var g := group_of(n)
		var kp := tuning.get_stiffness(g)
		var f := tuning.get_joint_strength_range(n, g)
		act.append('<position name="%s" joint="%s" kp="%s" kv="%s" forcerange="%s %s" ctrlrange="-3.2 3.2" ctrllimited="true" forcelimited="true"/>'
				% [n, n, _f(kp), _f(tuning.damping_ratio_kv * kp), _f(-f.x), _f(f.y)])
	return body.replace("</mujoco>", "<actuator>" + "".join(act) + "</actuator></mujoco>")


func get_weapon_mass() -> float:
	if weapon != null and weapon.mass > 0.0:
		return weapon.mass
	return tuning.sword_mass


func _j(n: String, axis: String, lo: float, hi: float) -> String:
	_joints.append(n)
	return '<joint name="%s" type="hinge" axis="%s" range="%s %s" damping="0.5" armature="0.01" limited="true"/>' % [n, axis, _f(lo), _f(hi)]


func _sword() -> String:
	var gl := tuning.sword_grip_length
	var bl := tuning.sword_blade_length
	var m := get_weapon_mass()
	var grip_m := tuning.sword_grip_mass_share * m
	var blade_m := m - grip_m
	var outer := blade_m * tuning.sword_tip_heavy_share
	var inner := blade_m - outer
	var h := bl / 4.0
	return ('''
          <body name="sword" pos="0 0 -0.05" euler="0 %s 0">
            <geom name="grip" type="capsule" fromto="%s 0 0 %s 0 0" size="0.016" mass="%s" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_in" type="box" pos="%s 0 0" size="%s 0.006 0.04" mass="%s" rgba="0.1 0.1 0.1 1"/>
            <geom name="blade_out" type="box" pos="%s 0 0" size="%s 0.006 0.045" mass="%s" rgba="0.1 0.1 0.1 1"/>
            <site name="hilt" pos="0 0 0"/><site name="tip" pos="%s 0 0"/>
          </body>''' % [_f(90.0 - tuning.grip_neutral_angle), _f(-gl / 2), _f(gl / 2), _f(grip_m),
			_f(gl / 2 + h), _f(h), _f(inner), _f(gl / 2 + 3 * h), _f(h), _f(outer), _f(gl / 2 + bl)])


func _arm(side: String) -> String:
	var s := 1.0 if side == "l" else -1.0
	var ab := "1 0 0" if s > 0 else "-1 0 0"
	var ua := mass.get_length(&"upper_arm")
	var fa := mass.get_length(&"forearm")
	var sw := mass.get_length(&"shoulder_width")
	var chest := mass.get_length(&"chest")
	var fh := mass.get_segment_mass(&"forearm_hand")
	var C := tuning.collision
	var x := '''
        <body name="uarm_{side}" pos="0 {y} {z}">
          {j_sh}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {nua}" size="0.04" mass="{m_ua}"/>
          <geom name="col_uarm_{side}" type="capsule" fromto="0 0 0 0 0 {nua}" size="{r_ua}" mass="0.001" rgba="0 0 0 0"/>
          <site name="elbow_{side}" pos="0 0 {nua}"/>
          <body name="farm_{side}" pos="0 0 {nua}">
            {j_el}
            <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {nfa}" size="0.035" mass="{m_fa}"/>
            <geom name="col_farm_{side}" type="capsule" fromto="0 0 0 0 0 {nfa}" size="{r_fa}" mass="0.001" rgba="0 0 0 0"/>
            <body name="hand_{side}" pos="0 0 {nfa}">
              {j_wr}
              <geom contype="0" conaffinity="0" type="sphere" pos="0 0 -0.04" size="0.04" mass="{m_h}"/>
              <geom name="col_hand_{side}" type="sphere" pos="0 0 -0.05" size="{r_h}" mass="0.001" rgba="0 0 0 0"/>
              <site name="hand_{side}" pos="0 0 -0.05"/>{sword}
            </body>
          </body>
        </body>'''
	return x.format({
		"side": side, "y": _f(s * sw / 2), "z": _f(chest * 0.75),
		"j_sh": _j("sh_y_" + side, "0 -1 0", -60, 180) + _j("sh_x_" + side, ab, -30, 170) + _j("sh_z_" + side, "0 0 1", -80, 80),
		"nua": _f(-ua), "m_ua": _f(mass.get_segment_mass(&"upper_arm")), "r_ua": _f(C[&"upper_arm_radius"]),
		"j_el": _j("el_" + side, "0 -1 0", 0, 150),
		"nfa": _f(-fa), "m_fa": _f(fh * FOREARM_SHARE), "r_fa": _f(C[&"forearm_radius"]),
		"j_wr": _j("wr_y_" + side, "0 -1 0", -tuning.grip_ulnar_limit, tuning.grip_radial_limit)
			+ _j("wr_z_" + side, "0 0 1", -tuning.grip_side_limit, tuning.grip_side_limit),
		"m_h": _f(fh * (1.0 - FOREARM_SHARE)), "r_h": _f(C[&"hand_radius"]),
		"sword": _sword() if side == "r" else "",
	})


func _leg(side: String) -> String:
	var s := 1.0 if side == "l" else -1.0
	var ab := "1 0 0" if s > 0 else "-1 0 0"
	var th := mass.get_length(&"thigh")
	var sh := mass.get_length(&"shin")
	var ah := mass.get_length(&"ankle_height")
	var sf := mass.get_segment_mass(&"shin_foot")
	var C := tuning.collision
	var x := '''
      <body name="thigh_{side}" pos="0 {y} -0.02">
        {j_hip}
        <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {nth}" size="0.06" mass="{m_th}"/>
        <geom name="col_thigh_{side}" type="capsule" fromto="0 0 0 0 0 {nth}" size="{r_th}" mass="0.001" rgba="0 0 0 0"/>
        <site name="knee_{side}" pos="0 0 {nth}"/>
        <body name="shin_{side}" pos="0 0 {nth}">
          {j_knee}
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {nsh}" size="0.045" mass="{m_sh}"/>
          <geom name="col_shin_{side}" type="capsule" fromto="0 0 0 0 0 {nsh_col}" size="{r_sh}" mass="0.001" rgba="0 0 0 0"/>
          <body name="foot_{side}" pos="0 0 {nsh}">
            {j_an}
            <geom name="foot_{side}" type="box" pos="0.05 0 {foot_z}" size="0.12 0.05 0.025" mass="{m_ft}" friction="1.0 0.02 0.01"/>
            <site name="ankle_{side}" pos="0 0 0"/>
            <site name="sole_{side}" pos="0 0 {nah}"/>
          </body>
        </body>
      </body>'''
	return x.format({
		"side": side, "y": _f(s * mass.get_length(&"hip_width") / 2),
		"j_hip": _j("hip_y_" + side, "0 -1 0", -30, 120) + _j("hip_x_" + side, ab, -30, 60) + _j("hip_z_" + side, "0 0 1", -40, 40),
		"nth": _f(-th), "m_th": _f(mass.get_segment_mass(&"thigh")), "r_th": _f(C[&"thigh_radius"]),
		"j_knee": _j("knee_" + side, "0 1 0", 0, 150),
		"nsh": _f(-sh), "m_sh": _f(sf * SHIN_SHARE), "nsh_col": _f(-(sh - C[&"shin_radius"])), "r_sh": _f(C[&"shin_radius"]),
		"j_an": _j("an_y_" + side, "0 -1 0", -45, 35) + _j("an_x_" + side, ab, -25, 25),
		"foot_z": _f(-(ah - 0.025)), "m_ft": _f(sf * (1.0 - SHIN_SHARE)), "nah": _f(-ah),
	})


func _body_xml() -> String:
	var trunk := mass.get_segment_mass(&"trunk")
	var C := tuning.collision
	var ab := mass.get_length(&"abdomen")
	var chest := mass.get_length(&"chest")
	var pz := mass.get_length(&"thigh") + mass.get_length(&"shin") + mass.get_length(&"ankle_height") + 0.02
	var x := '''<mujoco model="stickman">
  <compiler angle="degree" inertiafromgeom="true"/>
  <option timestep="{dt}" gravity="0 0 {g}" integrator="implicitfast" noslip_iterations="{noslip}"/>
  <default><geom rgba="0.95 0.22 0.3 1" friction="0.9 0.02 0.01" condim="3" contype="1" conaffinity="2"/></default>
  <worldbody>
    <geom name="floor" type="plane" size="30 30 0.1" rgba="0.2 0.2 0.22 1" contype="2" conaffinity="1"/>
    <body name="pelvis" pos="0 0 {pz}">
      <freejoint name="root"/>
      <geom contype="0" conaffinity="0" type="capsule" fromto="0 -0.09 0 0 0.09 0" size="0.08" mass="{m_pel}"/>
      <geom name="col_pelvis" type="capsule" fromto="0 -0.06 0 0 0.06 0" size="{r_tr}" mass="0.001" rgba="0 0 0 0"/>
      <geom name="seat" type="box" pos="-0.03 0 -0.04" size="0.09 0.12 0.05" mass="0.01" rgba="0.95 0.22 0.3 0.3"/>
      <site name="hips" pos="0 0 0"/>
      <body name="abdomen" pos="0 0 0.12">
        {j_sp}
        <geom contype="0" conaffinity="0" type="capsule" fromto="0 0 0 0 0 {ab}" size="0.09" mass="{m_ab}"/>
        <geom name="col_abdomen" type="capsule" fromto="0 0 0 0 0 {ab}" size="{r_tr}" mass="0.001" rgba="0 0 0 0"/>
        <body name="chest" pos="0 0 {ab}">
          <geom contype="0" conaffinity="0" type="capsule" fromto="0 -0.12 {cz} 0 0.12 {cz}" size="0.09" mass="{m_ch}"/>
          <geom name="col_chest" type="capsule" fromto="0 0 0 0 0 {chest}" size="{r_tr}" mass="0.001" rgba="0 0 0 0"/>
          <site name="neck" pos="0 0 {chest}"/>
          <body name="head" pos="0 0 {hz}">
            {j_nk}
            <geom contype="0" conaffinity="0" type="sphere" pos="0 0 0.12" size="0.11" mass="{m_hd}"/>
            <geom name="col_head" type="sphere" pos="0 0 {hc}" size="{r_hd}" mass="0.001" rgba="0 0 0 0"/>
            <site name="head" pos="0 0 0.12"/>
          </body>
          {arms}
        </body>
      </body>
      {legs}
    </body>
  </worldbody>
</mujoco>'''
	# Joint order must match the prototype: spine, neck, left arm, right arm, left leg, right leg.
	var j_sp := _j("sp_y", "0 1 0", -30, 70) + _j("sp_x", "1 0 0", -35, 35) + _j("sp_z", "0 0 1", -45, 45)
	var j_nk := _j("nk_y", "0 1 0", -40, 50) + _j("nk_x", "1 0 0", -30, 30)
	var arms := _arm("l") + _arm("r")
	var legs := _leg("l") + _leg("r")
	return x.format({
		"dt": _f(1.0 / float(tuning.ticks_per_second * tuning.substeps), 8), "g": _f(-tuning.get_gravity()),
		"noslip": tuning.noslip_iterations, "pz": _f(pz), "m_pel": _f(trunk * TRUNK_SPLIT[0]), "r_tr": _f(C[&"trunk_radius"]),
		"j_sp": j_sp, "ab": _f(ab), "m_ab": _f(trunk * TRUNK_SPLIT[1]),
		"cz": _f(chest * 0.6), "m_ch": _f(trunk * TRUNK_SPLIT[2]), "chest": _f(chest),
		"hz": _f(chest + 0.02), "j_nk": j_nk, "m_hd": _f(mass.get_segment_mass(&"head")),
		"hc": _f(C[&"head_center"]), "r_hd": _f(C[&"head_radius"]), "arms": arms, "legs": legs,
	})


static func _f(v: float, digits: int = 5) -> String:
	return String.num(v, digits)
