@tool
class_name SFBodyStabiliserCard
extends SFFoldCard
## The MuJoCo stabiliser on the character's real body (#54) as one fold card: the switch that
## shows the clip balanced by the simulated body (legs, hips and steps by the balance controller,
## the upper body following the keys), what it did, and baking the result into keys.

signal toggled_on(on: bool)
signal bake_all
signal bake_frame

var switch: Button
var bake_all_button: Button
var bake_frame_button: Button
var _info: Label
var _syncing: bool = false
var _was_on: bool = false


func _init() -> void:
	super("Stabiliser on the body", false, "The real body (MuJoCo) balances the clip: the legs, hips and steps come from physics, the upper body follows the keys.")


func _ready() -> void:
	var box: VBoxContainer = body
	switch = SFUiKit.button("Show on body", &"balance", "Play the clip on the simulated body: it keeps its balance with its legs and hips and steps when it has to, while the upper body follows the keys. The keyed legs are not used. Shown on top of the keys until you bake it; the steps it takes are marked on the timeline.", Callable(), &"SFChipButton")
	switch.toggle_mode = true
	switch.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			toggled_on.emit(on))
	add_action(switch)
	_info = SFUiKit.label("", &"SFDimLabel")
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	var bake_row := HBoxContainer.new()
	box.add_child(bake_row)
	bake_all_button = SFUiKit.button("Bake to keys", &"key", "Write every frame of the balanced clip as a key you can keep editing, and switch the stabiliser off.", func() -> void: bake_all.emit(), &"SFChipButton")
	bake_row.add_child(bake_all_button)
	bake_frame_button = SFUiKit.button("Key this frame", &"key", "Keep only the balanced pose on the playhead as a key.", func() -> void: bake_frame.emit(), &"SFChipButton")
	bake_row.add_child(bake_frame_button)


## Shows the state: [param on] the switch, [param available] false when MuJoCo is missing,
## [param note] what the last run did.
func show_state(on: bool, available: bool, note: String) -> void:
	if switch == null:
		return
	_syncing = true
	switch.button_pressed = on
	switch.disabled = not available
	bake_all_button.disabled = not on
	bake_frame_button.disabled = not on
	set_summary("on" if on else "off")
	if on and not _was_on:
		set_open(true)
	_was_on = on
	if not available:
		_info.text = "Needs MuJoCo (native/stickframe_mujoco) in this editor."
	elif not on:
		_info.text = "Off. Switch it on to see the clip balanced by the body."
	else:
		_info.text = note
	_syncing = false
