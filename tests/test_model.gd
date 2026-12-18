extends "res://tests/sf_test_suite.gd"
## Parametric stickman generator (#9).
## Run: godot --headless --path . --script res://tests/test_model.gd

const PRESETS: PackedStringArray = ["red", "blue", "purple", "green"]


func _initialize() -> void:
	_check_bone_names()
	_check_presets()
	await _check_live_rebuild()
	finish()


func _preset(id: String) -> SFCharacter:
	return load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter


func _check_bone_names() -> void:
	var profile := SkeletonProfileHumanoid.new()
	var unknown := PackedStringArray()
	for name in SFStickmanBuilder.bone_names():
		if profile.find_bone(name) < 0:
			unknown.append(name)
	expect(unknown.is_empty(), "every bone name is a SkeletonProfileHumanoid name (unknown: %s)" % [unknown])


func _check_presets() -> void:
	var heights: Dictionary = {}
	for id in PRESETS:
		var c: SFCharacter = _preset(id)
		expect(c != null and c.body != null, "%s preset loads" % id)
		if c == null:
			continue
		var model: Node3D = SFStickmanBuilder.build(c)
		var skeleton := model.get_node("Skeleton") as Skeleton3D
		var pos: Dictionary = SFStickmanBuilder.rest_positions(c.body)
		var top: float = pos[&"Head"].y + c.body.head_radius * SFStickmanBuilder.scale_of(c.body) * 2.0
		expect(is_equal_approx(snappedf(top, 0.0001), c.body.height), "%s stands exactly %.2f m tall (got %.4f)" % [id, c.body.height, top])
		expect(is_zero_approx(pos[&"LeftToes"].y) and pos[&"Hips"].y > 0.0, "%s stands on the ground" % id)
		expect(skeleton.get_bone_count() == SFStickmanBuilder.bone_names().size(), "%s skeleton has every bone" % id)
		expect(pos[&"RightHand"].z > 0.0 and pos[&"LeftHand"].z < 0.0, "%s faces +X with the right side on +Z" % id)
		heights[id] = c.body.height
		model.free()
	expect(heights.get("blue", 0.0) > heights.get("red", 0.0) and heights.get("green", 9.0) < heights.get("red", 0.0), "blue is tall, green is short")
	var purple: SFCharacter = _preset("purple")
	var green: SFCharacter = _preset("green")
	expect(purple.body.torso_width > green.body.torso_width and purple.body.belly > 0.0, "purple is fat, green is thin")


func _check_live_rebuild() -> void:
	var man := SFStickman.new()
	root.add_child(man)
	var c: SFCharacter = _preset("red").duplicate(true)
	c.model = null  # test the generator, not the ready-made body
	man.character = c
	man.rebuild_now()
	var first: Skeleton3D = man.get_skeleton()
	expect(first != null and first.owner == null, "the generated model is not owned by the scene (never saved)")
	c.body.height = 2.2
	await process_frame
	var head: int = man.get_skeleton().find_bone("Head")
	var head_y: float = man.get_skeleton().get_bone_global_rest(head).origin.y
	expect(man.get_skeleton() != first and head_y > 1.8, "changing a body slider rebuilds the model (head at %.2f m)" % head_y)
	var eye := man.get_skeleton().get_node("RightEye/Mesh") as MeshInstance3D
	expect(not eye.visible, "eyes are hidden at game distance by default")
	man.show_eyes = true
	expect(eye.visible and (eye.material_override as StandardMaterial3D).albedo_color == Color.BLACK, "close-up shows red's black eyes")
	c.colour = Color.BLUE
	await process_frame
	var torso := man.get_skeleton().get_node("Hips/Torso") as MeshInstance3D
	expect((torso.material_override as StandardMaterial3D).albedo_color == Color.BLUE, "changing the colour rebuilds too")
	man.free()
