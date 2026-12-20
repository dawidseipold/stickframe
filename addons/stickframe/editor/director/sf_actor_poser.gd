@tool
class_name SFActorPoser
extends Node3D
## One actor of a scene on the Direct stage (#35): its stickman at the actor's place, posed from its
## clip on any scene tick, and the points cameras aim at ([constant SFCameraTarget.PARTS]).
##
## Poses change only on drawings (keys and their holds), so points are cached per drawn frame;
## [method invalidate] clears the cache when the actor or its clip changes.

var actor: SFActor
var _stickman: SFStickman
var _rig: SFPoseRig
var _grips: SFGripRig
var _statics: SFPoseStatics
var _steps := SFStepSettings.new()
var _tuning := SFPhysicsTuning.new()
## drawn frame → {part: Vector3 (model space of the stickman node)}
var _points: Dictionary[int, Dictionary] = {}
var _shown_frame: int = -2
var _clay: Array[StandardMaterial3D] = []


func _init(p_actor: SFActor = null) -> void:
	actor = p_actor
	name = "Actor"


func _ready() -> void:
	_stickman = SFStickman.new()
	_stickman.name = "Stickman"
	_stickman.rebuilt.connect(_on_rebuilt)
	add_child(_stickman)
	sync_actor()


## Takes the actor's character and place again (after an edit in its card).
func sync_actor() -> void:
	if _stickman == null or actor == null:
		return
	transform = actor.transform
	if _stickman.character != actor.character or (actor.animation == null and _shown_frame >= 0):
		_stickman.character = actor.character
		if actor.character != null:
			_stickman.rebuild_now()  # also puts a clipless actor back into its rest pose
	if _rig != null:
		_rig.contacts = _contacts()
	invalidate()


## Forgets cached poses (the clip or the character changed).
func invalidate() -> void:
	_points.clear()
	_shown_frame = -2


func get_stickman() -> SFStickman:
	return _stickman


func _on_rebuilt() -> void:
	var model: Node3D = _stickman.get_model()
	_rig = null
	if model == null or actor == null or actor.character == null:
		return
	_rig = SFPoseRig.for_model(model, actor.character.body, SFPosingSettings.new())
	_rig.limits = SFJointLimits.make_default()
	_rig.contacts = _contacts()
	_grips = SFGripRig.new(_rig, model)
	_statics = SFPoseStatics.new(_rig, _grips, model, actor.character.body, _tuning)
	invalidate()


## Clay colours like the Pose workspace (near side lighter).
func set_clay(near: Color, far: Color) -> void:
	if _stickman == null:
		return
	var near_mat := StandardMaterial3D.new()
	near_mat.albedo_color = near
	near_mat.roughness = 0.9
	var far_mat := near_mat.duplicate() as StandardMaterial3D
	far_mat.albedo_color = far
	for mesh: Node in _stickman.find_children("*", "MeshInstance3D", true, false):
		if mesh.has_meta(SFPixelView.TWIN_META):
			continue
		var attach: Node = mesh.get_parent()
		if String(attach.name).ends_with("Eye") or mesh.name == &"Weapon":
			continue
		(mesh as MeshInstance3D).material_override = far_mat if String(attach.name).begins_with(SFStickmanBuilder.FAR_SIDE) else near_mat


## The drawn frame of the clip on scene [param tick] (-1 without a clip). The clip holds its last
## drawing after its end.
func drawn_frame(tick: int) -> int:
	if actor == null or actor.animation == null or actor.animation.keys.is_empty():
		return -1
	var clip: SFAnimation = actor.animation
	var frame: int = floori(SFClipTiming.tick_to_frame(tick, clip.authoring_rate))
	frame = mini(frame, maxi(SFClipTiming.get_length_frames(clip) - 1, 0))
	return SFClipTiming.get_drawn_frame(clip, frame)


## Poses the stickman for scene [param tick].
func show_tick(tick: int) -> void:
	_pose_frame(drawn_frame(tick))


func _pose_frame(frame: int) -> void:
	if frame == _shown_frame or _rig == null:
		return
	_shown_frame = frame
	if frame < 0:
		return
	var pose: SFPose = _pose_at(frame)
	if pose != null:
		_apply(pose)


## World point of [param part] on [param tick]. Measuring another tick poses the stickman for it and
## then puts the shown pose back.
func point(part: StringName, tick: int) -> Vector3:
	var frame: int = drawn_frame(tick)
	if not _points.has(frame):
		var keep: int = _shown_frame
		_pose_frame(frame)
		_points[frame] = _measure()
		if keep != frame and keep >= 0:
			_pose_frame(keep)
	var at: Dictionary = _points[frame]
	var local: Vector3 = at.get(part, at.get(&"hips", Vector3.ZERO))
	return global_transform * local if is_inside_tree() else transform * local


## The points of every part for the pose shown now, in this node's space.
func _measure() -> Dictionary:
	var out: Dictionary = {}
	var skeleton: Skeleton3D = _stickman.get_skeleton() if _stickman != null else null
	if skeleton == null:
		return {&"root": Vector3.ZERO, &"hips": Vector3(0, 1, 0)}
	var to_local: Transform3D = _relative(skeleton)
	var bone := func(names: Array) -> Vector3:
		for n: String in names:
			var i: int = skeleton.find_bone(n)
			if i >= 0:
				return to_local * skeleton.get_bone_global_pose(i).origin
		return to_local.origin
	var hips: Vector3 = bone.call(["Hips"])
	out[&"hips"] = hips
	out[&"root"] = Vector3(hips.x, 0.0, hips.z)
	out[&"chest"] = bone.call(["UpperChest", "Chest", "Spine"])
	out[&"head"] = bone.call(["Head", "Neck"])
	var weapon: Node3D = _stickman.find_child("Weapon", true, false) as Node3D
	out[&"weapon"] = _relative(weapon).origin if weapon != null else out[&"chest"]
	return out


## Transform of [param node] in this node's space (works outside the tree too).
func _relative(node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != self:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _contacts() -> Array[SFContact]:
	if actor != null and actor.animation != null:
		return actor.animation.contacts
	var none: Array[SFContact] = []
	return none


func _apply(pose: SFPose) -> void:
	_grips.drop_follows()
	_rig.apply(pose)
	_grips.apply_from(pose)
	_statics.reload_weapons()


func _pose_at(frame: int) -> SFPose:
	var clip: SFAnimation = actor.animation
	var point_of := func(pose: SFPose) -> Vector3:
		_rig.apply(pose)
		_grips.apply_from(pose)
		return _statics.get_com()
	var feet_of := func(pose: SFPose) -> Dictionary:
		_rig.apply(pose)
		return _statics.get_grounded_ankles()
	return SFClipTiming.sample(clip, frame, true, _rig.skeleton, point_of, _tuning.get_gravity(), feet_of, _steps)
