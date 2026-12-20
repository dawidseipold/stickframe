@tool
class_name SFShotCard
extends PanelContainer
## The selected shot (#36) as one card: which camera it shows (chips), how it starts (transition
## icons) and how long the transition takes. Visual first (docs/EDITOR_UI.md).

signal changed
signal remove_requested

const TRANSITIONS: Array = [
	[&"cut", "Cut", "Hard cut on the first tick."],
	[&"blend", "Blend", "The picture moves from the last camera to this one."],
	[&"shake", "Whip", "Fast pan with a smear across the move."],
	[&"bolt", "Smash", "Hard cut that opens on a flash (for a hit)."],
]

var shot: SFShot
var scene: SFScene
var _camera_strip: PanelContainer
var _transition_strip: PanelContainer
var _length: HSlider


func _init(p_shot: SFShot = null, p_scene: SFScene = null) -> void:
	shot = p_shot
	scene = p_scene
	name = "ShotCard"
	theme_type_variation = &"SFWell"


func _ready() -> void:
	if shot == null or scene == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(&"film")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var title: Label = SFUiKit.label("Shot from tick %d (%.2f s)" % [shot.tick, shot.tick / float(SFClock.TICKS_PER_SECOND)], &"SFTitleLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this shot (the shot before runs on).", func() -> void: remove_requested.emit()))

	box.add_child(SFUiKit.label("Camera", &"SFDimLabel"))
	var items: Array = []
	for cam in scene.scene_cameras:
		items.append([&"camera", cam.label if not cam.label.is_empty() else String(cam.id), "Show %s in this shot." % cam.label])
	_camera_strip = SFUiKit.segmented(items, func(i: int) -> void:
		shot.camera = scene.scene_cameras[i].id
		changed.emit())
	var at: int = 0
	for i in scene.scene_cameras.size():
		if scene.scene_cameras[i].id == shot.camera:
			at = i
	SFUiKit.select_segment(_camera_strip, at)
	box.add_child(_camera_strip)

	box.add_child(SFUiKit.label("Starts with", &"SFDimLabel"))
	_transition_strip = SFUiKit.segmented(TRANSITIONS, func(i: int) -> void:
		shot.transition = i as SFShot.Transition
		_length.get_parent().visible = shot.transition != SFShot.Transition.CUT
		changed.emit())
	SFUiKit.select_segment(_transition_strip, shot.transition)
	box.add_child(_transition_strip)
	_length = SFUiKit.slider_row(box, "Length", 1.0, 60.0, 1.0, shot.transition_ticks, func(v: float) -> void:
		shot.transition_ticks = int(v)
		changed.emit(), " ticks")
	_length.tooltip_text = "How long the blend, whip or flash lasts (60 ticks = 1 s)."
	_length.get_parent().visible = shot.transition != SFShot.Transition.CUT
