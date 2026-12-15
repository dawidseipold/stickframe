class_name SFMujocoSpikeScenario
extends RefCounted
## Scripted muscle targets for the MuJoCo spike (issue #56): red settles into a guard with the
## 5 kg sword, then lifts the sword arm. Only + - * / so every OS computes the same controls.

const MODEL_PATH := "res://addons/stickframe/editor/mujoco/models/red_spike.xml"
const SETTLE_FRAMES := 30
const RAISE_START := 120
const RAISE_FRAMES := 20

## Guard pose in degrees, from the balance prototype shared with Dawid.
const GUARD := {
	"sh_x_r": 50.0, "el_r": 30.0, "sh_z_r": -15.0, "wr_x_r": -30.0,
	"sh_x_l": -30.0, "sp_x": -8.0,
	"knee_l": 10.0, "knee_r": 10.0, "hip_y_l": -5.0, "hip_y_r": -5.0, "an_y_l": -5.0, "an_y_r": -5.0,
}
## Added on top of the guard while the sword arm lifts.
const RAISE := {"sh_y_r": -70.0, "el_r": -25.0}


static func load_world(substeps: int) -> SFMujocoWorld:
	var world := SFMujocoWorld.new()
	world.substeps = substeps
	var xml := FileAccess.get_file_as_string(MODEL_PATH)
	if world.load_xml(xml) != OK:
		push_error("MuJoCo: %s" % world.get_last_error())
		return null
	return world


## Control vector (radians) for a frame, in the world's actuator order.
static func controls(world: SFMujocoWorld, frame: int) -> PackedFloat64Array:
	var names := world.get_actuator_names()
	var settle := _ramp(frame, 0, SETTLE_FRAMES)
	var raise := _ramp(frame, RAISE_START, RAISE_START + RAISE_FRAMES)
	var out := PackedFloat64Array()
	out.resize(names.size())
	for i in names.size():
		var deg: float = GUARD.get(names[i], 0.0) * settle + RAISE.get(names[i], 0.0) * raise
		out[i] = deg * (PI / 180.0)
	return out


static func _ramp(frame: int, start: int, end: int) -> float:
	return clampf(float(frame - start) / float(end - start), 0.0, 1.0)
