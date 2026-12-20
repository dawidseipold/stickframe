@tool
class_name SFTargetCard
extends VBoxContainer
## What a camera follows or looks at (#35), as one group: an on/off switch, the actor as coloured
## chips, the part as an icon strip, the lag slider and (follow only) the axis locks. Visual first
## (docs/EDITOR_UI.md); the offset comes from the keys (piloting a following camera keys it).

signal changed

const PART_ITEMS: Array = [
	[&"ground", "Feet", "The point on the ground under the hips."],
	[&"hips", "Hips", "The hips."],
	[&"person", "Chest", "The chest."],
	[&"eye", "Head", "The head."],
	[&"sword", "Weapon", "The weapon (the hips when there is none)."],
]

var target: SFCameraTarget
var _title: String
var _icon: StringName
var _is_follow: bool
var _actors: Array[Dictionary] = []
var _switch: Button
var _body: VBoxContainer
var _actor_strip: PanelContainer
var _part_strip: PanelContainer
var _damping: HSlider
var _locks: Array[Button] = []


## [param actors]: [{name, colour}] of the scene's actors.
func _init(p_target: SFCameraTarget = null, title: String = "Follow", icon_name: StringName = &"follow", is_follow: bool = true, actors: Array[Dictionary] = []) -> void:
	target = p_target
	_title = title
	_icon = icon_name
	_is_follow = is_follow
	_actors = actors
	add_theme_constant_override(&"separation", SFUiKit.px(6))


func _ready() -> void:
	if target == null:
		return
	var head := HBoxContainer.new()
	add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(_icon)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var l: Label = SFUiKit.label(_title, &"SFTitleLabel")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	_switch = CheckButton.new()
	_switch.button_pressed = target.enabled
	_switch.focus_mode = Control.FOCUS_NONE
	_switch.tooltip_text = ("The camera's position follows a fighter; its keys become offsets from it." if _is_follow
		else "The camera turns to look at a fighter; its keys keep only their roll.")
	_switch.toggled.connect(func(on: bool) -> void:
		target.enabled = on
		_body.visible = on
		changed.emit())
	head.add_child(_switch)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override(&"separation", SFUiKit.px(6))
	_body.visible = target.enabled
	add_child(_body)
	var actor_items: Array = []
	for i in _actors.size():
		actor_items.append([&"", _actors[i].get(&"name", "Actor %d" % (i + 1)), "Aim at %s." % _actors[i].get(&"name", "this actor")])
	if actor_items.is_empty():
		actor_items.append([&"", "No actor", "Add an actor to the scene first."])
	_actor_strip = SFUiKit.segmented(actor_items, func(i: int) -> void:
		target.actor = i
		changed.emit())
	var buttons: Array[Button] = SFUiKit.segment_buttons(_actor_strip)
	for i in mini(buttons.size(), _actors.size()):
		buttons[i].icon = SFUiKit.dot(_actors[i].get(&"colour", Color.WHITE), 12)
	SFUiKit.select_segment(_actor_strip, clampi(target.actor, 0, buttons.size() - 1))
	_body.add_child(_actor_strip)
	_part_strip = SFUiKit.segmented(PART_ITEMS, func(i: int) -> void:
		target.part = SFCameraTarget.PARTS[i]
		changed.emit())
	for b in SFUiKit.segment_buttons(_part_strip):
		b.text = ""  # icons only; the tooltip names the part
	SFUiKit.select_segment(_part_strip, maxi(SFCameraTarget.PARTS.find(target.part), 0))
	_body.add_child(_part_strip)
	_damping = SFUiKit.slider_row(_body, "Lag", 0.0, 1.5, 0.01, target.damping, func(v: float) -> void:
		target.damping = v
		changed.emit(), " s")
	_damping.tooltip_text = "How far the camera lags behind the target (0 = locked on)."
	if _is_follow:
		var row := HBoxContainer.new()
		row.add_child(SFUiKit.label("Keep", &"SFDimLabel"))
		for axis in 3:
			var name_text: String = ["X", "Y", "Z"][axis]
			var lock := SFUiKit.button(name_text, &"", "Keep the keyed %s: the camera doesn't follow the target along %s (Y = height)." % [name_text, name_text], Callable(), &"SFChipButton")
			lock.toggle_mode = true
			lock.button_pressed = [target.lock_x, target.lock_y, target.lock_z][axis]
			lock.toggled.connect(func(on: bool) -> void:
				match axis:
					0: target.lock_x = on
					1: target.lock_y = on
					2: target.lock_z = on
				changed.emit())
			_locks.append(lock)
			row.add_child(lock)
		_body.add_child(row)
