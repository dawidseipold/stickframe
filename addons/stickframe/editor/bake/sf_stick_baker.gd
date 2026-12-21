@tool
class_name SFStickBaker
extends RefCounted
## Bakes a stick clip (#228) into a sprite sheet and an [SFGameAnimation], the same game format as
## the 3D bake (#25), drawn the old v44 way by [SFStickRaster]. Pure CPU, no scene tree or GPU.
##
## Played tick by tick (60/s). Facing right is the side view; facing left is the same motion seen
## from the other side (yaw 180), so the near and far limbs swap, never a mirrored sprite. Ticks
## whose pictures don't change become one longer frame; a picture used twice is stored once.
##   var result: SFSpriteBaker.Result = SFStickBaker.new().bake(clip)
##   SFSpriteBaker.save(result, png_path, tres_path)

## Stick pixels per metre, for root motion (the game's pixel density, as the 3D import uses).
var pixels_per_metre: float = 39.1
## Empty pixels around the figure on the work canvas (cropped away when packing).
var canvas_margin: int = 80
## How far the weapon's tip is from its root per weapon kind, stick pixels at size 1 (item points).
var tip_lengths: PackedFloat32Array = PackedFloat32Array([0.0, 27.0, 34.0, 57.0, 13.0, 5.0])
var both_facings: bool = true


func bake(clip: SFStickClip, profile: SFBakeProfile = null) -> SFSpriteBaker.Result:
	var result := SFSpriteBaker.Result.new()
	if clip == null or clip.keys.is_empty():
		result.warnings.append("nothing to bake: no clip or a clip without keys")
		return result
	if profile == null:
		profile = SFBakeProfile.new()
	var length: int = SFStickTiming.length_ticks(clip)
	var poses: Array[SFStickPose] = []
	for tick in length:
		poses.append(SFStickTiming.pose_at_tick(clip, tick))
	var ground: PackedVector3Array = ground_track(poses)
	var travels: bool = false
	for g in ground:
		travels = travels or absf(g.x - ground[0].x) >= 1.0
	var size: Vector2i = _canvas_size(poses, ground)
	var anchor := Vector2(size.x * 0.5, size.y - canvas_margin * 0.25)
	var yaws: Array[float] = [0.0]
	if both_facings:
		yaws.append(180.0)
	var shots: Array = []
	for yaw in yaws:
		var facing: Array[Dictionary] = []
		for tick in length:
			var cam: Vector3 = ground[tick] if travels else ground[0]
			var view := SFStickView.new(yaw, cam, anchor)
			var image: Image = SFStickRaster.render(poses[tick], clip.color, size, view)
			var frame: int = floori(tick * float(clip.rate) / SFStickTiming.TICKS_PER_SECOND)
			SFStickFx.apply(image, clip, frame, view, tick * 1000.0 / SFStickTiming.TICKS_PER_SECOND - frame * 1000.0 / clip.rate)
			facing.append({&"image": image, &"pivot": view.to_screen(cam), &"points": item_points(poses[tick], view)})
		shots.append(facing)

	var anim := SFGameAnimation.new()
	anim.id = clip.id
	var loop_from_tick: int = 0 if clip.loop else -1
	result.sheet = _assemble(anim, shots, length, loop_from_tick, profile)
	if travels:
		var metres := PackedVector3Array()
		for g in ground:
			metres.append(g / pixels_per_metre)
		anim.root_motion = SFSpriteBaker._root_motion(metres, length, loop_from_tick, 0.0)
	result.animation = anim
	return result


## The fighter's origin per tick: the point on the ground between the feet (clip space, Y 0).
static func ground_track(poses: Array[SFStickPose]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for pose in poses:
		var mid: Vector3 = (pose.points[8] + pose.points[10]) * 0.5
		out.append(Vector3(mid.x, 0.0, mid.z))
	return out


## Weapon grip and tip on the canvas, named like the 3D bake's ("RightHand/grip", "RightHand/tip").
func item_points(pose: SFStickPose, view: SFStickView) -> Dictionary:
	if pose.weapon == SFStickPose.Weapon.NONE:
		return {}
	var hand: String = "LeftHand" if pose.weapon_hand == 4 else "RightHand"
	var root: Vector3 = pose.weapon_root()
	var tip: Vector3 = root + pose.weapon_direction() * tip_lengths[pose.weapon] * pose.weapon_size
	return {StringName(hand + "/grip"): view.to_screen(root), StringName(hand + "/tip"): view.to_screen(tip)}


func _canvas_size(poses: Array[SFStickPose], ground: PackedVector3Array) -> Vector2i:
	var reach: float = 0.0
	var top: float = 0.0
	for i in poses.size():
		for p in poses[i].points:
			reach = maxf(reach, Vector2(p.x - ground[i].x, p.z - ground[i].z).length())
			top = maxf(top, -p.y)
	var w: int = ceili(reach) * 2 + canvas_margin * 2
	var h: int = ceili(top) + canvas_margin * 2
	return Vector2i(w, h)


static func _assemble(anim: SFGameAnimation, shots: Array, length: int, loop_from_tick: int, profile: SFBakeProfile) -> Image:
	var starts := PackedInt32Array()
	var signature: Array = []
	for tick in length:
		var sig: Array = []
		for facing_shots: Array in shots:
			var s: Dictionary = facing_shots[tick]
			sig.append([(s[&"image"] as Image).get_data(), s[&"pivot"], s[&"points"]])
		if tick == 0 or tick == loop_from_tick or sig != signature:
			starts.append(tick)
		signature = sig
	var ticks := PackedInt32Array()
	for i in starts.size():
		ticks.append((starts[i + 1] if i + 1 < starts.size() else length) - starts[i])
	anim.frame_ticks = ticks
	anim.loop_from_frame = starts.find(loop_from_tick) if loop_from_tick >= 0 else -1
	var packed: Dictionary = SFSpriteBaker._pack_sheet(shots, starts, profile)
	for f in shots.size():
		if f == 0:
			anim.frame_rects = packed[&"rects"][f]
			anim.pivots = packed[&"pivots"][f]
			anim.item_points = packed[&"points"][f]
		else:
			anim.frame_rects_left = packed[&"rects"][f]
			anim.pivots_left = packed[&"pivots"][f]
			anim.item_points_left = packed[&"points"][f]
	return packed[&"sheet"]
