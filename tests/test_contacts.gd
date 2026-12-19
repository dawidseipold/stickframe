extends "res://tests/sf_test_suite.gd"
## Contacts (#118): hands and feet attach by themselves to the nearest point, line or plane that
## catches them, slide along it, let go when pulled away or when the key switches them off.
## Run: godot --headless --path . --script res://tests/test_contacts.gd

const SIDE := Vector3(0, 0, 1)

var _model: Node3D
var _rig: SFPoseRig


func _initialize() -> void:
	_check_closest_points()
	_check_floor()
	_check_catches_and_off()
	_check_bar_wall_and_nearest()
	_check_reload_keeps_attachment()
	await _check_workspace()
	if _model != null:
		_model.free()
	finish()


func _fresh() -> void:
	if _model != null:
		_model.free()
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	_model = red.model.instantiate() as Node3D
	_rig = SFPoseRig.for_model(_model, red.body)
	_rig.use_limits = true
	_rig.put_on_ground()


func _check_closest_points() -> void:
	var plane := SFContact.make(SFContact.Kind.PLANE, Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)), "", Vector2(2, 2))
	expect(plane.closest_point(Vector3(0.5, 3, -0.2)).is_equal_approx(Vector3(0.5, 1, -0.2)), "a plane's nearest point is straight below or above")
	expect(plane.closest_point(Vector3(5, 0, 0)).is_equal_approx(Vector3(1, 1, 0)), "a sized plane ends at its edge")
	var line := SFContact.make(SFContact.Kind.LINE, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 2, 0)), "", Vector2(1, 0))
	expect(line.closest_point(Vector3(0.3, 1.5, 0.2)).is_equal_approx(Vector3(0, 2, 0.2)), "a line along Z: nearest point keeps the Z")
	expect(line.closest_point(Vector3(0, 2, 3)).is_equal_approx(Vector3(0, 2, 0.5)), "a line ends at its length")
	var point := SFContact.make(SFContact.Kind.POINT, Transform3D(Basis.IDENTITY, Vector3(1, 1, 1)))
	expect(point.closest_point(Vector3.ZERO) == Vector3(1, 1, 1), "a point is its own nearest point")


func _check_floor() -> void:
	_fresh()
	_rig.contacts = [SFContact.make(SFContact.Kind.PLANE, Transform3D.IDENTITY, "Floor")]
	expect(_rig.attach_to_contacts(), "standing feet attach to the floor by themselves")
	expect(_rig.get_attached(&"LeftFoot") != null and _rig.get_attached(&"RightFoot") != null and _rig.get_attached(&"LeftHand") == null, "both feet and no hand")
	var f0: Vector3 = _rig.get_handle_position(&"LeftFoot")
	_rig.drag_handle(&"LeftFoot", f0 + Vector3(0.04, 0.02, 0), SIDE)
	var f1: Vector3 = _rig.get_handle_position(&"LeftFoot")
	expect(f1.x > f0.x + 0.02 and absf(f1.y - f0.y) < 0.002 and _rig.get_attached(&"LeftFoot") != null, "dragging a foot on the floor slides it along (moved %.3f m, height %.4f)" % [f1.x - f0.x, f1.y - f0.y])
	_rig.drag_handle(&"LeftFoot", f1 + Vector3(0, 0.25, 0), SIDE)
	expect(_rig.get_attached(&"LeftFoot") == null and _rig.get_handle_position(&"LeftFoot").y > f1.y + 0.05, "pulled up away from the floor the foot lets go")
	_rig.reset_all()
	_rig.put_on_ground()
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"LeftFoot") != null and absf(_rig._contact_point(&"LeftFoot").y) < 0.002, "brought back near the floor it attaches again, sole on the floor")


func _check_catches_and_off() -> void:
	_fresh()
	var point := SFContact.make(SFContact.Kind.POINT, Transform3D(Basis.IDENTITY, _rig._contact_point(&"RightHand")), "Grip")
	point.catches = [&"LeftFoot", &"RightFoot"]
	_rig.contacts = [point]
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == null, "a contact catching only feet leaves the hand alone (a landing pulls the feet, not the hand)")
	point.catches = [&"RightHand"]
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == point, "catching the hand, it attaches")
	_rig.attach_to_contacts([&"RightHand"])
	expect(_rig.get_attached(&"RightHand") == null and not _rig.is_pinned(&"RightHand"), "switched off on the key, the hand lets go")
	_rig.pin(&"RightHand")
	expect(_rig.get_attached(&"RightHand") == point, "pinned by hand next to the contact, it attaches there")
	_rig.unpin(&"RightHand")
	_rig.drag_handle(&"RightHand", _rig.get_handle_position(&"RightHand") + Vector3(0.2, 0.1, 0), SIDE)
	_rig.pin(&"RightHand")
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == null and _rig.is_pinned(&"RightHand"), "a plain pin the user set is never taken over by a contact")


func _check_bar_wall_and_nearest() -> void:
	_fresh()
	var hand: Vector3 = _rig._contact_point(&"RightHand")
	var bar := SFContact.make(SFContact.Kind.LINE, Transform3D(Basis(Vector3.UP, -PI * 0.5), hand + Vector3(0.03, 0, 0)), "Bar", Vector2(2, 0))
	_rig.contacts = [bar]
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == bar, "a hand near a bar grabs it")
	var on: Vector3 = _rig._contact_point(&"RightHand")
	expect(on.distance_to(bar.closest_point(on)) < 1e-3, "the fist sits on the bar")
	# Wall in front of the hand: it stays on the wall plane while it is dragged up the wall.
	_fresh()
	hand = _rig._contact_point(&"RightHand")
	var wall := SFContact.make(SFContact.Kind.PLANE, Transform3D(Basis(Vector3.BACK, PI * 0.5), hand + Vector3(0.02, 0, 0)), "Wall")
	_rig.contacts = [wall]
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == wall, "a hand near a wall attaches to it")
	_rig.drag_handle(&"RightHand", _rig.get_handle_position(&"RightHand") + Vector3(0.05, 0.1, 0), SIDE)
	var p: Vector3 = _rig._contact_point(&"RightHand")
	expect(absf(p.x - wall.transform.origin.x) < 1e-3 and _rig.get_attached(&"RightHand") == wall, "dragged into and up the wall it slides on the wall (x %.4f)" % (p.x - wall.transform.origin.x))
	# Two points: the nearer wins.
	_fresh()
	hand = _rig._contact_point(&"RightHand")
	var far := SFContact.make(SFContact.Kind.POINT, Transform3D(Basis.IDENTITY, hand + Vector3(0, 0.05, 0)), "High")
	var near := SFContact.make(SFContact.Kind.POINT, Transform3D(Basis.IDENTITY, hand + Vector3(0, -0.03, 0)), "Low")
	_rig.contacts = [far, near]
	_rig.attach_to_contacts()
	expect(_rig.get_attached(&"RightHand") == near, "of two points the hand takes the nearest")


func _check_reload_keeps_attachment() -> void:
	_fresh()
	_rig.contacts = [SFContact.make(SFContact.Kind.PLANE, Transform3D.IDENTITY, "Floor")]
	_rig.attach_to_contacts()
	var pose: SFPose = _rig.capture()
	_rig.reset_all()
	_rig.apply(pose)
	expect(_rig.get_attached(&"LeftFoot") != null, "a pose loaded with pins on a contact counts as attached again")
	var clip := SFAnimation.new()
	clip.contacts = _rig.contacts.duplicate()
	clip.contacts[0].catches = [&"LeftFoot"]
	var path: String = "user://contacts_clip.tres"
	SFData.save_resource(clip, path)
	var loaded: SFAnimation = SFData.load_resource(path) as SFAnimation
	expect(loaded != null and loaded.contacts.size() == 1 and loaded.contacts[0].kind == SFContact.Kind.PLANE and loaded.contacts[0].catches == [&"LeftFoot"], "contacts save and load with the clip")


func _check_workspace() -> void:
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	ws.new_clip()
	var rig: SFPoseRig = ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	ws.set_frame(0)
	var key: SFKey = ws.set_key()
	ws.add_contact_preset(0)
	expect(ws.get_clip().contacts.size() == 1 and rig.get_attached(&"LeftFoot") != null, "Add Floor attaches the standing feet")
	expect(key.pose.pins.has(&"LeftFoot") and key.pose.pins.has(&"RightFoot"), "the key keeps the feet pinned to the floor")
	ws._on_pin_toggled(false, &"LeftFoot")
	ws._edit(func() -> void: pass)
	expect(key.attach_off.has(&"LeftFoot") and not rig.is_pinned(&"LeftFoot"), "switching the pin off keeps that foot off the floor on this key")
	ws._on_pin_toggled(true, &"LeftFoot")
	expect(not key.attach_off.has(&"LeftFoot") and rig.get_attached(&"LeftFoot") != null, "switching it on again lets it attach")
	ws.remove_contact(ws.get_clip().contacts[0])
	expect(rig.get_attached(&"RightFoot") == null and not rig.is_pinned(&"RightFoot"), "removing the floor lets the feet go")
	ws.free()
