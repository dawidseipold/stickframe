@tool
class_name SFDeform
extends RefCounted
## The exaggeration layer (#17): how much each bone is stretched at a frame, and putting that on a
## skeleton after the pose. Marks ([SFExaggeration]) hold full values on their frame; between two
## marks the values blend; after the last one they settle back to normal over its
## [member SFExaggeration.settle] frames; before the first one there is none (2D cheats snap in).


## Shortest a bone may get (as a share of its length).
const MIN_STRETCH: float = 0.05
const BASE_META: StringName = &"sf_deform_base"
const MOVED_META: StringName = &"sf_deform_moved"
const SKIN_META: StringName = &"sf_deform_skin"


## Bone → stretch at [param frame] (fractional) of [param clip]. Empty when the layer is off or
## nothing is stretched there.
static func stretch_at(clip: SFAnimation, frame: float) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	if clip == null or not clip.use_exaggeration or clip.exaggeration.is_empty():
		return out
	var prev: SFExaggeration = null
	var next: SFExaggeration = null
	for mark in clip.exaggeration:
		if mark == null:
			continue
		if mark.frame <= frame and (prev == null or mark.frame >= prev.frame):
			prev = mark
		elif mark.frame > frame and (next == null or mark.frame < next.frame):
			next = mark
	if prev == null:
		return out
	var w: float
	var target: Dictionary = {}
	if next != null:
		w = (frame - prev.frame) / float(maxi(next.frame - prev.frame, 1))
		target = next.stretch
	else:
		w = (0.0 if frame < prev.frame + 1 else 1.0) if prev.settle <= 0 else clampf((frame - prev.frame) / float(prev.settle), 0.0, 1.0)
	var bones: Dictionary = {}
	for b: StringName in prev.stretch:
		bones[b] = true
	for b: StringName in target:
		bones[b] = true
	for b: StringName in bones:
		var v: float = lerpf(float(prev.stretch.get(b, 1.0)), float(target.get(b, 1.0)), w)
		if not is_equal_approx(v, 1.0):
			out[b] = v
	return out


## Whether the stretch at [param frame] keeps volume: the setting of the last mark at or before it.
static func keep_volume_at(clip: SFAnimation, frame: float) -> bool:
	var mark: SFExaggeration = null
	if clip != null:
		for m in clip.exaggeration:
			if m != null and m.frame <= frame and (mark == null or m.frame > mark.frame):
				mark = m
	return mark.keep_volume if mark != null else true


## Puts the 2D cheats of [param clip] at [param frame] on [param skeleton] (after the pose), or
## undoes them where there are none. The Pose workspace and the bake both show a frame this way.
static func show_at(skeleton: Skeleton3D, clip: SFAnimation, frame: float) -> void:
	apply(skeleton, stretch_at(clip, frame), keep_volume_at(clip, frame))


## The mark on [param frame] of [param clip], or null.
static func mark_at(clip: SFAnimation, frame: int) -> SFExaggeration:
	for mark in clip.exaggeration:
		if mark != null and mark.frame == frame:
			return mark
	return null


## Puts [param stretches] on [param skeleton]: each bone longer (or shorter) along its length.
## The bone's children move out along it (their rest offset times the stretch), so the joints below
## follow exactly and keep their shape. Only the bone's own surface is scaled: on a skinned body
## through a copy of its [Skin] (the stretched bone's bind pose), on a built stickman through the
## meshes on the bone's attachment. Bone scales are never used, because children would inherit them
## and shear when the joint is bent. With [param keep_volume] the bone gets thinner as it stretches.
## Everything from an earlier call is undone first. The root bone (no parent) is never stretched:
## its position belongs to the pose.
static func apply(skeleton: Skeleton3D, stretches: Dictionary[StringName, float], keep_volume: bool = true) -> void:
	clear(skeleton)
	var moved := PackedInt32Array()
	var scales: Dictionary[int, Vector3] = {}
	for bone: StringName in stretches:
		var i: int = skeleton.find_bone(String(bone))
		if i < 0 or skeleton.get_bone_parent(i) < 0:
			continue
		var s: float = maxf(stretches[bone], MIN_STRETCH)
		for c in skeleton.get_bone_children(i):
			skeleton.set_bone_pose_position(c, skeleton.get_bone_rest(c).origin * s)
			moved.append(c)
		var thin: float = 1.0 / sqrt(s) if keep_volume else 1.0
		var scale := Vector3(thin, thin, thin)
		scale[length_axis(skeleton, i)] = s
		scales[i] = scale
		for mesh in _meshes(skeleton, bone):
			var base: Transform3D = mesh.get_meta(BASE_META, mesh.transform)
			mesh.set_meta(BASE_META, base)
			mesh.transform = Transform3D(Basis.from_scale(scale) * base.basis, base.origin * scale)
	if not moved.is_empty():
		skeleton.set_meta(MOVED_META, moved)
	if not scales.is_empty():
		_stretch_skins(skeleton, scales)


## Every bone back to its normal length and every mesh back to its normal size.
static func clear(skeleton: Skeleton3D) -> void:
	if skeleton.has_meta(MOVED_META):
		for c: int in skeleton.get_meta(MOVED_META):
			if c < skeleton.get_bone_count():
				skeleton.set_bone_pose_position(c, skeleton.get_bone_rest(c).origin)
		skeleton.remove_meta(MOVED_META)
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.has_meta(BASE_META):
			mesh.transform = mesh.get_meta(BASE_META)
			mesh.remove_meta(BASE_META)
		if mesh.has_meta(SKIN_META):
			mesh.skin = mesh.get_meta(SKIN_META)
			mesh.remove_meta(SKIN_META)


## Skinned meshes: a copy of the skin whose bind pose for each stretched bone scales it in the
## bone's own space, so its vertices stretch from the joint while the skeleton stays unscaled.
static func _stretch_skins(skeleton: Skeleton3D, scales: Dictionary[int, Vector3]) -> void:
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null:
			continue
		var original: Skin = mesh.skin
		var skin: Skin = original.duplicate() as Skin
		var touched: bool = false
		for b in skin.get_bind_count():
			var bone: int = skin.get_bind_bone(b)
			if bone < 0:
				bone = skeleton.find_bone(String(skin.get_bind_name(b)))
			if scales.has(bone):
				skin.set_bind_pose(b, Transform3D(Basis.from_scale(scales[bone]), Vector3.ZERO) * skin.get_bind_pose(b))
				touched = true
		if touched:
			mesh.set_meta(SKIN_META, original)
			mesh.skin = skin


## The body meshes that ride on [param bone] (its BoneAttachment3D), without held items.
static func _meshes(skeleton: Skeleton3D, bone: StringName) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var attach: BoneAttachment3D = skeleton.get_node_or_null(NodePath(String(bone))) as BoneAttachment3D
	if attach == null:
		return out
	for child in attach.get_children():
		if child is MeshInstance3D:
			out.append(child)
	return out


## The local axis (0 x, 1 y, 2 z) bone [param i] runs along: towards its first child.
static func length_axis(skeleton: Skeleton3D, i: int) -> int:
	var children: PackedInt32Array = skeleton.get_bone_children(i)
	if children.is_empty():
		return 1
	var d: Vector3 = skeleton.get_bone_rest(children[0]).origin.abs()
	if d.x >= d.y and d.x >= d.z:
		return 0
	return 1 if d.y >= d.z else 2
