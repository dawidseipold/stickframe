extends SceneTree
## Fits the v44 clips Dawid kept that start and end standing (#43) to the stance he picked: the first and the last drawings
## move from v44's stance over to Red.IDLE, everything between, its timing and its effects stay v44's own.
##   godot --headless --path . --script res://tools/variants/fit_old_stance.gd

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const FROM: String = "res://animations/legacy_2d/red/%s.tres"
const TO: String = "res://animations/variants/red/%s.tres"
## v44 clip, new clip, the ticks it takes to leave the stance and to come back into it.
const CLIPS: Array = [["attack3", "attack_up_light_01_stary", 7, 12], ["jump", "jump_up_01_stary", 8, 12], ["sideJump", "jump_side_01_stary", 8, 12]]


func _initialize() -> void:
	Kit.use(Kit.RED)
	var stance: SFStickPose = Kit.new().build({"id": "stance", "notes": "", "keys": [[0, {}], [1, {}]], "start": Red.IDLE}).keys[0].pose
	for entry: Array in CLIPS:
		var clip: SFStickClip = load(FROM % entry[0]).duplicate(true)
		clip.id = StringName(entry[1])
		clip.notes = "v44 `%s`, its first and last drawings fitted to the stance he got (#43)." % entry[0]
		clip.loop = false
		var end: int = clip.keys[-1].frame
		var first: SFStickPose = clip.keys[0].pose.duplicate(true)
		var last: SFStickPose = clip.keys[-1].pose.duplicate(true)
		for key: SFStickKey in clip.keys:
			key.pose = key.pose.duplicate(true)
			_move(key.pose, first, stance, 1.0 - smoothstep(0.0, float(entry[2]), float(key.frame)))
			_move(key.pose, last, stance, smoothstep(float(end - entry[3]), float(end), float(key.frame)))
		var err: Error = ResourceSaver.save(clip, TO % entry[1])
		print("%s: %d drawings, error %d" % [entry[1], clip.keys.size(), err])
	quit()


## Moves [param pose] by [param weight] of the way from [param old] to [param stance]; the hips' own path is kept.
func _move(pose: SFStickPose, old: SFStickPose, stance: SFStickPose, weight: float) -> void:
	if weight <= 0.0:
		return
	for k in pose.points.size():
		var way: Vector3 = (stance.points[k] - stance.points[2]) - (old.points[k] - old.points[2])
		pose.points[k] += Vector3(way.x, stance.points[k].y - old.points[k].y, way.z) * weight
	pose.weapon_angle += wrapf(stance.weapon_angle - old.weapon_angle, -180.0, 180.0) * weight
	pose.weapon_layer = lerpf(pose.weapon_layer, stance.weapon_layer, weight)
	pose.bend = lerpf(pose.bend, stance.bend, weight)
	if weight > 0.5:
		pose.both_hands = stance.both_hands
		pose.grip_socket = stance.grip_socket
