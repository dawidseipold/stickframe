@tool
class_name SFRecipeTiming
extends RefCounted
## Plays an [SFRecipe] (#18): its clips one after another, each as often as its step says, with a
## transition of the step's length into the next step. Used by the transitions tester.
##
## - A clip plays from its IN marker to its OUT marker (both frames included) when it has them,
##   else whole ([method clip_range]). OUT lets a loop leave out the drawing that repeats its first.
## - Each clip is placed where the one before it left the figure: the start of its root is moved
##   (along the ground and turned about the vertical) onto the end of the previous root, plus the
##   way the root travels in the frames between them at the speed it had. A run ×3 keeps running
##   forward; a stance stays where it is. Height stays the clip's own.
## - A transition of N drawings blends the last drawing of one step into the first of the next
##   (slow in and out). 0 = a straight cut. Between repeats of the same clip there is none.
## - Frames are at the rate of the first clip; a clip with another rate is sampled at the same
##   time ([member SFAnimation.authoring_rate]).
## - The layers on top of keys (physics, exaggeration, ragdoll) are not played here yet.
##
## Nothing is copied: [method build] reads the clips as they are now, so a changed clip changes
## the result the next time the recipe is built.

## A step's clip, or a transition between two steps.
enum Piece { CLIP, TRANSITION }

## Drawings per second of the result (the first clip's rate).
var rate: int = SFAnimation.DEFAULT_AUTHORING_RATE
## Frames of the whole result.
var length: int = 0
## In order: {kind: Piece, start, length, step, repeat; CLIP: anim, first, clip_rate, offset
## (Transform3D); TRANSITION: from, to (the poses it blends, keyed by stepped: bool)}.
var pieces: Array[Dictionary] = []
## Where one step meets the next: {frame (first frame of the transition, or of the next clip on a
## cut), length, from_step, to_step}.
var joins: Array[Dictionary] = []
## Problems found while building (missing clips, clips without keys, other characters).
var warnings: PackedStringArray = []
## Optional: orientations blend in the body ([SFPoseBlend]).
var skeleton: Skeleton3D

var _sampler: Callable


## Frames of [param anim] a recipe plays: x = first frame, y = the frame after the last one.
static func clip_range(anim: SFAnimation) -> Vector2i:
	var end: int = SFClipTiming.get_length_frames(anim)
	var first: int = 0
	for m in anim.markers:
		if m == null:
			continue
		if m.kind == &"in":
			first = m.frame
		elif m.kind == &"out":
			end = m.frame + 1
	end = mini(end, SFClipTiming.get_length_frames(anim))
	first = clampi(first, 0, maxi(end - 1, 0))
	return Vector2i(first, maxi(end, first + 1))


## The default sampler: the clip's keys, inbetweens, steps and flights ([method SFClipTiming.sample]).
static func default_sampler(anim: SFAnimation, frame: float, stepped: bool) -> SFPose:
	return SFClipTiming.sample(anim, frame, stepped)


## Builds the result of [param recipe]. [param resolve] gives the clip of a path
## ((String) -> SFAnimation, null when it can't be read). [param sampler] gives a clip's pose
## ((SFAnimation, frame: float, stepped: bool) -> SFPose); the editor passes one that knows the
## figure (flights, feet).
func build(recipe: SFRecipe, resolve: Callable, sampler: Callable = Callable()) -> void:
	_sampler = sampler if sampler.is_valid() else default_sampler
	pieces.clear()
	joins.clear()
	warnings.clear()
	length = 0
	rate = SFAnimation.DEFAULT_AUTHORING_RATE
	if recipe == null:
		return
	# Which clips can be played.
	var clips: Array[SFAnimation] = []
	var used: Array[int] = []
	for i in recipe.steps.size():
		var step: SFRecipeStep = recipe.steps[i]
		if step == null or step.clip_path.is_empty():
			warnings.append("Step %d has no clip." % (i + 1))
			continue
		var anim: SFAnimation = resolve.call(step.clip_path) as SFAnimation
		if anim == null:
			warnings.append("Step %d: %s can't be read." % [i + 1, step.clip_path.get_file()])
			continue
		if SFClipTiming.get_length_frames(anim) <= 0:
			warnings.append("Step %d: %s has no keys." % [i + 1, step.clip_path.get_file()])
			continue
		if not recipe.character.is_empty() and not anim.character.is_empty() and anim.character != recipe.character:
			warnings.append("Step %d: %s is for %s, the recipe for %s." % [i + 1, step.clip_path.get_file(), anim.character, recipe.character])
		if clips.is_empty():
			rate = anim.authoring_rate
		clips.append(anim)
		used.append(i)
	var end_world := Transform3D.IDENTITY
	var end_speed := Vector3.ZERO
	var placed: bool = false
	for c in clips.size():
		var anim: SFAnimation = clips[c]
		var step_index: int = used[c]
		var step: SFRecipeStep = recipe.steps[step_index]
		var span: Vector2i = clip_range(anim)
		var frames: int = maxi(roundi((span.y - span.x) * float(rate) / anim.authoring_rate), 1)
		var start_local: Transform3D = _root(anim, span.x)
		var speed_in: Vector3 = _speed(anim, span.x, span.x + 1)
		var speed_out: Vector3 = _speed(anim, span.y - 2, span.y - 1)
		var end_local: Transform3D = _root(anim, span.y - 1)
		for r in maxi(step.repeats, 1):
			var gap: int = 0
			var transition: Dictionary = {}
			if placed and r == 0:
				var before: SFRecipeStep = recipe.steps[used[c - 1]]
				gap = maxi(before.transition, 0)
			var offset := Transform3D.IDENTITY
			if placed:
				var turn: float = _yaw(end_world.basis) - _yaw(start_local.basis)
				var basis := Basis(Vector3.UP, turn)
				# The root travels on at the speed it had, easing into the new clip's speed.
				var travel: Vector3 = (end_speed + basis * speed_in) * 0.5 * (gap + 1)
				travel.y = 0.0
				var target: Vector3 = end_world.origin + travel
				var origin: Vector3 = target - basis * start_local.origin
				origin.y = 0.0
				offset = Transform3D(basis, origin)
			if placed and r == 0:
				joins.append({&"frame": length, &"length": gap, &"from_step": used[c - 1], &"to_step": step_index})
				if gap > 0:
					var last: Dictionary = pieces[pieces.size() - 1]
					var from_pose := {}
					var to_pose := {}
					for stepped: bool in [true, false]:
						from_pose[stepped] = _clip_pose(last, last[&"length"] - 1, stepped)
						to_pose[stepped] = _placed(_sampler.call(anim, float(span.x), stepped) as SFPose, offset)
					pieces.append({&"kind": Piece.TRANSITION, &"start": length, &"length": gap, &"step": step_index, &"repeat": 0,
						&"from": from_pose, &"to": to_pose, &"speed_from": end_speed, &"speed_to": offset.basis * speed_in})
					length += gap
			pieces.append({&"kind": Piece.CLIP, &"start": length, &"length": frames, &"step": step_index, &"repeat": r,
				&"anim": anim, &"first": span.x, &"clip_rate": anim.authoring_rate, &"offset": offset})
			length += frames
			end_world = offset * end_local
			end_speed = offset.basis * speed_out
			placed = true


## The pose at [param frame] of the result ([param stepped]: held drawings as the viewer sees
## them). Null when there is nothing to play.
func sample(frame: float, stepped: bool = true) -> SFPose:
	var piece: Dictionary = piece_at(frame)
	if piece.is_empty():
		return null
	var local: float = clampf(frame - piece[&"start"], 0.0, piece[&"length"] - 1e-4)
	if piece[&"kind"] == Piece.CLIP:
		return _clip_pose(piece, local, stepped)
	var n: int = piece[&"length"]
	var at: float = floorf(local) if stepped else local
	var s: float = (at + 1.0) / (n + 1.0)
	var a: SFPose = piece[&"from"][stepped]
	var b: SFPose = piece[&"to"][stepped]
	var pose: SFPose = SFPoseBlend.blend(a, b, smoothstep(0.0, 1.0, s), skeleton)
	if pose == null or a == null or b == null:
		return pose
	# The root keeps its speed through the transition (a curve that leaves at the old speed and
	# arrives at the new one), so a run doesn't brake for a moment before it turns into a walk.
	var steps: float = n + 1.0
	var p: Vector3 = _hermite(a.root.origin, b.root.origin, piece[&"speed_from"] * steps, piece[&"speed_to"] * steps, s)
	var shift := Vector3(p.x - pose.root.origin.x, 0.0, p.z - pose.root.origin.z)
	pose.root.origin += shift
	for end: StringName in pose.pins:
		pose.pins[end] += shift
	return pose


## The piece playing at [param frame] (empty outside the result).
func piece_at(frame: float) -> Dictionary:
	if pieces.is_empty() or frame < 0.0:
		return {}
	for piece in pieces:
		if frame < piece[&"start"] + piece[&"length"]:
			return piece
	return pieces[pieces.size() - 1]


## Index into [member joins] of the join nearest before or at [param frame]; -1 before the first.
func join_before(frame: int) -> int:
	var out: int = -1
	for i in joins.size():
		if joins[i][&"frame"] <= frame:
			out = i
	return out


func _clip_pose(piece: Dictionary, local: float, stepped: bool) -> SFPose:
	var anim: SFAnimation = piece[&"anim"]
	var at: float = piece[&"first"] + local * float(piece[&"clip_rate"]) / rate
	return _placed(_sampler.call(anim, at, stepped) as SFPose, piece[&"offset"])


## [param pose] moved by [param offset] (root, pins and loose items are in stage space).
static func _placed(pose: SFPose, offset: Transform3D) -> SFPose:
	if pose == null or offset == Transform3D.IDENTITY:
		return pose
	pose.root = offset * pose.root
	for end: StringName in pose.pins:
		pose.pins[end] = offset * pose.pins[end]
	for item: StringName in pose.detached_items:
		pose.detached_items[item] = offset * pose.detached_items[item]
	return pose


func _root(anim: SFAnimation, frame: int) -> Transform3D:
	var pose: SFPose = _sampler.call(anim, float(frame), false) as SFPose
	return pose.root if pose != null else Transform3D.IDENTITY


## How far the root moves along the ground per frame of the result, from clip frame [param a] to [param b].
func _speed(anim: SFAnimation, a: int, b: int) -> Vector3:
	var span: Vector2i = clip_range(anim)
	a = clampi(a, span.x, span.y - 1)
	b = clampi(b, span.x, span.y - 1)
	if b <= a:
		return Vector3.ZERO
	var d: Vector3 = (_root(anim, b).origin - _root(anim, a).origin) / float(b - a)
	d.y = 0.0
	return d * float(anim.authoring_rate) / rate


static func _hermite(p0: Vector3, p1: Vector3, m0: Vector3, m1: Vector3, s: float) -> Vector3:
	var s2: float = s * s
	var s3: float = s2 * s
	return (2.0 * s3 - 3.0 * s2 + 1.0) * p0 + (s3 - 2.0 * s2 + s) * m0 + (-2.0 * s3 + 3.0 * s2) * p1 + (s3 - s2) * m1


static func _yaw(basis: Basis) -> float:
	return basis.orthonormalized().get_euler(EULER_ORDER_YXZ).y
