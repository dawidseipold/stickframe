class_name SFStickmanBuilder
extends RefCounted
## Builds the parametric stickman (docs/CHARACTER_MODEL.md): a Skeleton3D with
## SkeletonProfileHumanoid bone names and rigid round meshes per segment, from an [SFCharacter].
##
## Orientation follows docs/ARCHITECTURE.md: Y up, the fighter faces +X, so its right side is +Z
## (towards a camera on +Z). Bone rests carry no rotation; keys store rotations on top of them.
## Lengths are proportions: the whole body is scaled so the standing height equals
## [member SFBodyParams.height].

## Share of the torso length below each spine bone (Spine, Chest, UpperChest), from the hips.
const SPINE_SHARES: PackedFloat32Array = [0.25, 0.55, 0.8]
## Eye centre height above the head centre, as a share of the head radius. The eyes sit on the
## head's surface at that height.
const EYE_UP: float = 0.15
## Thin depth of the flat eye shapes, in metres.
const EYE_DEPTH: float = 0.004
## Body parts on the far side when facing +X. Drawn in the shadow tone until the toon shader (#23)
## handles near/far per camera.
const FAR_SIDE: String = "Left"

## How much [member SFBodyParams.belly] = 1 adds to the torso depth and width (shares).
const BELLY_DEPTH: float = 0.5
const BELLY_WIDTH: float = 0.25

const SEGMENTS: PackedStringArray = ["upper_arm", "forearm", "hand", "thigh", "shin", "foot"]

## Bone name → parent name, in creation order (parents first).
const BONES: Array = [
	["Root", ""], ["Hips", "Root"], ["Spine", "Hips"], ["Chest", "Spine"], ["UpperChest", "Chest"],
	["Neck", "UpperChest"], ["Head", "Neck"], ["LeftEye", "Head"], ["RightEye", "Head"],
	["LeftShoulder", "UpperChest"], ["LeftUpperArm", "LeftShoulder"], ["LeftLowerArm", "LeftUpperArm"], ["LeftHand", "LeftLowerArm"],
	["RightShoulder", "UpperChest"], ["RightUpperArm", "RightShoulder"], ["RightLowerArm", "RightUpperArm"], ["RightHand", "RightLowerArm"],
	["LeftUpperLeg", "Hips"], ["LeftLowerLeg", "LeftUpperLeg"], ["LeftFoot", "LeftLowerLeg"], ["LeftToes", "LeftFoot"],
	["RightUpperLeg", "Hips"], ["RightLowerLeg", "RightUpperLeg"], ["RightFoot", "RightLowerLeg"], ["RightToes", "RightFoot"],
]


## Standing height the lengths of [param body] add up to before scaling.
static func raw_height(body: SFBodyParams) -> float:
	return body.ankle_height + body.shin + body.thigh + body.torso_length + body.neck_length + 2.0 * body.head_radius


## Factor that makes the lengths of [param body] fit [member SFBodyParams.height].
static func scale_of(body: SFBodyParams) -> float:
	var raw: float = raw_height(body)
	return body.height / raw if raw > 0.0 else 1.0


## World rest position (metres, model space) of every bone of [param body].
static func rest_positions(body: SFBodyParams) -> Dictionary[StringName, Vector3]:
	var k: float = scale_of(body)
	var p: Dictionary[StringName, Vector3] = {}
	var hip_y: float = (body.ankle_height + body.shin + body.thigh) * k
	var torso: float = body.torso_length * k
	var neck_y: float = hip_y + torso
	p[&"Root"] = Vector3.ZERO
	p[&"Hips"] = Vector3(0, hip_y, 0)
	p[&"Spine"] = Vector3(0, hip_y + torso * SPINE_SHARES[0], 0)
	p[&"Chest"] = Vector3(0, hip_y + torso * SPINE_SHARES[1], 0)
	p[&"UpperChest"] = Vector3(0, hip_y + torso * SPINE_SHARES[2], 0)
	p[&"Neck"] = Vector3(0, neck_y, 0)
	p[&"Head"] = Vector3(0, neck_y + body.neck_length * k, 0)
	var head_r: float = body.head_radius * k
	var head_centre: Vector3 = p[&"Head"] + Vector3(0, head_r, 0)
	var eye_half: float = body.eye_spacing * k * 0.5
	for side in [-1.0, 1.0]:
		var prefix: String = "Left" if side < 0.0 else "Right"
		var z: float = side
		var up: float = head_r * EYE_UP
		var forward: float = sqrt(maxf(head_r * head_r - up * up - eye_half * eye_half, 0.0)) + EYE_DEPTH * 0.5
		p[StringName(prefix + "Eye")] = head_centre + Vector3(forward, up, z * eye_half)
		var shoulder_z: float = z * body.shoulder_width * k * 0.5
		var arm_y: float = neck_y - body.get_thickness(&"upper_arm") * k * 0.5
		p[StringName(prefix + "Shoulder")] = Vector3(0, arm_y, shoulder_z * 0.5)
		p[StringName(prefix + "UpperArm")] = Vector3(0, arm_y, shoulder_z)
		p[StringName(prefix + "LowerArm")] = Vector3(0, arm_y - body.upper_arm * k, shoulder_z)
		p[StringName(prefix + "Hand")] = Vector3(0, arm_y - (body.upper_arm + body.forearm) * k, shoulder_z)
		var hip_z: float = z * body.hip_width * k * 0.5
		p[StringName(prefix + "UpperLeg")] = Vector3(0, hip_y, hip_z)
		p[StringName(prefix + "LowerLeg")] = Vector3(0, hip_y - body.thigh * k, hip_z)
		p[StringName(prefix + "Foot")] = Vector3(0, body.ankle_height * k, hip_z)
		p[StringName(prefix + "Toes")] = Vector3(body.foot * k * 0.6, 0, hip_z)
	return p


## A new stickman node for [param character]: Skeleton3D "Skeleton" with one BoneAttachment3D
## per bone that has a mesh. Eyes are built but only visible with [param show_eyes]: at game
## distance nobody shows eyes, only close-ups do (Dawid, 2026-12-15). Returns null when the
## character has no body.
static func build(character: SFCharacter, show_eyes: bool = false) -> Node3D:
	if character == null or character.body == null:
		push_warning("SFStickmanBuilder: no character body to build.")
		return null
	var body: SFBodyParams = character.body
	var k: float = scale_of(body)
	var root := Node3D.new()
	root.name = "Stickman"
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton"
	root.add_child(skeleton)
	var pos: Dictionary[StringName, Vector3] = rest_positions(body)
	for entry: Array in BONES:
		var bone_name: String = entry[0]
		var parent_name: String = entry[1]
		var idx: int = skeleton.add_bone(bone_name)
		var parent_idx: int = skeleton.find_bone(parent_name) if not parent_name.is_empty() else -1
		skeleton.set_bone_parent(idx, parent_idx)
		var local: Vector3 = pos[StringName(bone_name)] - (pos[StringName(parent_name)] if parent_idx >= 0 else Vector3.ZERO)
		skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, local))
	skeleton.reset_bone_poses()

	var near := _material(character.colour)
	var far := _material(character.get_shadow_colour())
	var eyes := _material(character.eye_colour)

	# Head, neck, torso.
	var head_r: float = body.head_radius * k
	_add(skeleton, &"Head", _sphere(head_r), Vector3(0, head_r, 0), near)
	_add(skeleton, &"Neck", _capsule(body.neck_thickness * k * 0.5, body.neck_length * k + head_r), Vector3(0, (body.neck_length * k + head_r) * 0.5, 0), near)
	var torso_h: float = body.torso_length * k
	# Unit capsule (rounded block) scaled to depth × length × width.
	var torso := _capsule(0.5, 2.0)
	var torso_node: MeshInstance3D = _add(skeleton, &"Hips", torso, Vector3(0, torso_h * 0.5, 0), near)
	var depth: float = body.torso_depth * k * (1.0 + body.belly * BELLY_DEPTH)
	var width: float = body.torso_width * k * (1.0 + body.belly * BELLY_WIDTH)
	torso_node.scale = Vector3(depth, torso_h * 0.5, width)
	torso_node.name = "Torso"

	# Eyes: flat slits on the face, unshaded colour.
	for side in ["Left", "Right"]:
		var eye := BoxMesh.new()
		eye.size = Vector3(EYE_DEPTH, body.eye_height * k, body.eye_width * k)
		# Rotating about X lowers +Z; the right eye's outer corner is on +Z.
		var tilt: float = deg_to_rad(body.eye_tilt) * (-1.0 if side == "Right" else 1.0)
		var node: MeshInstance3D = _add(skeleton, StringName(side + "Eye"), eye, Vector3.ZERO, eyes)
		node.rotation = Vector3(tilt, 0, 0)
		node.visible = show_eyes

	# Limbs.
	for side in ["Left", "Right"]:
		var mat: StandardMaterial3D = far if side == FAR_SIDE else near
		_limb(skeleton, side + "UpperArm", body.upper_arm * k, body.get_thickness(&"upper_arm") * k, mat)
		_limb(skeleton, side + "LowerArm", body.forearm * k, body.get_thickness(&"forearm") * k, mat)
		var hand_r: float = body.get_thickness(&"hand") * k * 0.5
		_add(skeleton, StringName(side + "Hand"), _sphere(hand_r), Vector3(0, -body.hand * k * 0.5, 0), mat)
		_limb(skeleton, side + "UpperLeg", body.thigh * k, body.get_thickness(&"thigh") * k, mat)
		_limb(skeleton, side + "LowerLeg", body.shin * k, body.get_thickness(&"shin") * k, mat)
		var foot_t: float = body.get_thickness(&"foot") * k
		var foot := _capsule(foot_t * 0.5, body.foot * k)
		var foot_node: MeshInstance3D = _add(skeleton, StringName(side + "Foot"), foot, Vector3(body.foot * k * 0.25, -body.ankle_height * k + foot_t * 0.5, 0), mat)
		foot_node.rotation = Vector3(0, 0, PI / 2.0)
	return root


## Shows or hides the eyes of a model made by [method build].
static func set_eyes_visible(model: Node3D, visible: bool) -> void:
	for side in ["Left", "Right"]:
		var mesh: Node3D = model.get_node_or_null(NodePath("Skeleton/%sEye/Mesh" % side)) as Node3D
		if mesh != null:
			mesh.visible = visible


## Every bone name the builder creates.
static func bone_names() -> PackedStringArray:
	var out := PackedStringArray()
	for entry: Array in BONES:
		out.append(entry[0])
	return out


static func _limb(skeleton: Skeleton3D, bone: String, length: float, thickness: float, mat: Material) -> void:
	_add(skeleton, StringName(bone), _capsule(thickness * 0.5, length + thickness), Vector3(0, -length * 0.5, 0), mat)


static func _add(skeleton: Skeleton3D, bone: StringName, mesh: Mesh, offset: Vector3, mat: Material) -> MeshInstance3D:
	var attach: BoneAttachment3D = skeleton.get_node_or_null(NodePath(String(bone))) as BoneAttachment3D
	if attach == null:
		attach = BoneAttachment3D.new()
		attach.name = String(bone)
		skeleton.add_child(attach)
		attach.bone_name = bone
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = mesh
	node.position = offset
	node.material_override = mat
	attach.add_child(node, true)
	return node


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = maxf(radius, 0.001)
	m.height = m.radius * 2.0
	return m


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = maxf(radius, 0.001)
	m.height = maxf(height, m.radius * 2.0)
	return m


## Flat colour until the toon shader (#23) replaces it.
static func _material(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
