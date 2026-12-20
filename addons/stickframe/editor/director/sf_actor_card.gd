@tool
class_name SFActorCard
extends PanelContainer
## One actor of the scene (#35) as a card: colour and character, the clip it plays, where it stands
## (a slider along the stage line) and which way it faces (an icon switch). Depth folds away.

signal changed
## The character or clip changed (the stage rebuilds the actor).
signal rebuild_requested
signal remove_requested

const FACINGS: Array = [
	[&"next", "Right", "Faces right (+X)."],
	[&"prev", "Left", "Faces left (-X)."],
]

var actor: SFActor
var index: int = 0
## [{id, name, colour, path}] of every character preset.
var characters: Array[Dictionary] = []
## [{path, name, character}] of every clip found.
var clips: Array[Dictionary] = []
var _character_list: OptionButton
var _clip_list: OptionButton
var _place: HSlider
var _facing: PanelContainer


func _init(p_actor: SFActor = null, p_index: int = 0, p_characters: Array[Dictionary] = [], p_clips: Array[Dictionary] = []) -> void:
	actor = p_actor
	index = p_index
	characters = p_characters
	clips = p_clips
	theme_type_variation = &"SFWell"
	name = "Actor%d" % (p_index + 1)


func _ready() -> void:
	if actor == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_character_list = OptionButton.new()
	_character_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_character_list.tooltip_text = "Who plays this actor."
	_character_list.fit_to_longest_item = false
	for c in characters:
		_character_list.add_icon_item(SFUiKit.dot(c[&"colour"], 12), c[&"name"])
		if actor.character != null and actor.character.id == c[&"id"]:
			_character_list.select(_character_list.item_count - 1)
	_character_list.item_selected.connect(func(i: int) -> void:
		actor.character = SFData.load_resource(characters[i][&"path"]) as SFCharacter
		_fill_clips()
		rebuild_requested.emit())
	head.add_child(_character_list)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this actor from the scene.", func() -> void: remove_requested.emit()))

	_clip_list = OptionButton.new()
	_clip_list.tooltip_text = "The clip this actor plays from the start of the scene."
	_clip_list.fit_to_longest_item = false
	_clip_list.item_selected.connect(func(i: int) -> void:
		var path: String = _clip_list.get_item_metadata(i)
		actor.animation = SFData.load_resource(path) as SFAnimation if not path.is_empty() else null
		rebuild_requested.emit())
	box.add_child(_clip_list)
	_fill_clips()

	var place_row := HBoxContainer.new()
	box.add_child(place_row)
	_facing = SFUiKit.segmented(FACINGS, func(i: int) -> void:
		var origin: Vector3 = actor.transform.origin
		actor.transform = Transform3D(Basis() if i == 0 else Basis(Vector3.UP, PI), origin)
		changed.emit())
	for b in SFUiKit.segment_buttons(_facing):
		b.text = ""
	SFUiKit.select_segment(_facing, 0 if actor.transform.basis.x.x >= 0.0 else 1)
	place_row.add_child(_facing)
	var slot := VBoxContainer.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place_row.add_child(slot)
	_place = SFUiKit.slider_row(slot, "Place", -20.0, 20.0, 0.05, actor.transform.origin.x, func(v: float) -> void:
		actor.transform.origin.x = v
		changed.emit(), " m")
	_place.tooltip_text = "Where it stands along the stage line (metres from the middle)."


func _fill_clips() -> void:
	if _clip_list == null:
		return
	_clip_list.clear()
	_clip_list.add_item("No clip (stands still)")
	_clip_list.set_item_metadata(0, "")
	var id: StringName = actor.character.id if actor.character != null else &""
	for c in clips:
		if not id.is_empty() and not StringName(c[&"character"]).is_empty() and c[&"character"] != id:
			continue
		_clip_list.add_item(c[&"name"])
		_clip_list.set_item_metadata(_clip_list.item_count - 1, c[&"path"])
		if actor.animation != null and actor.animation.resource_path == c[&"path"]:
			_clip_list.select(_clip_list.item_count - 1)
