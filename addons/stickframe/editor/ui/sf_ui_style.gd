@tool
class_name SFUiStyle
extends Resource
## Look of the Stickframe editor screens (#6, docs/EDITOR_UI.md): one dark theme, one accent,
## roomy spacing. Every size is in unscaled pixels; [member ui_scale] multiplies them (the plugin
## sets it from the editor's display scale).

@export_group("Colours")
@export var background: Color = Color(0.118, 0.125, 0.145)
@export var panel: Color = Color(0.145, 0.153, 0.176)
@export var panel_raised: Color = Color(0.169, 0.180, 0.208)
@export var well: Color = Color(0.106, 0.114, 0.133)
@export var line: Color = Color(0.212, 0.224, 0.259)
@export var button: Color = Color(0.188, 0.200, 0.231)
@export var button_hover: Color = Color(0.227, 0.243, 0.282)
@export var text: Color = Color(0.851, 0.863, 0.890)
@export var text_dim: Color = Color(0.553, 0.576, 0.631)
@export var accent: Color = Color(0.290, 0.525, 0.969)
@export var accent_soft: Color = Color(0.184, 0.310, 0.561)
@export var selection: Color = Color(0.176, 0.227, 0.341)
@export var good: Color = Color(0.37, 0.75, 0.42)
@export var caution: Color = Color(0.91, 0.76, 0.29)
@export var bad: Color = Color(0.94, 0.38, 0.32)
@export var warning_back: Color = Color(0.227, 0.180, 0.110)

@export_group("Sizes")
## Multiplies every size below. 1 = 100 % editor scale.
@export_range(0.5, 4.0, 0.05) var ui_scale: float = 1.0
@export var font_size: int = 14
@export var small_font_size: int = 12
@export var title_font_size: int = 16
@export var big_font_size: int = 18
## Inner padding of panels and the gap between their sections.
@export var panel_padding: int = 18
@export var section_gap: int = 18
## Gap between controls in a row or a column.
@export var gap: int = 8
@export var corner_radius: int = 7
@export var button_padding: Vector2i = Vector2i(11, 7)
@export var icon_size: int = 18
@export var tile_icon_size: int = 22
## Square icon buttons.
@export var icon_button_size: int = 34
@export var top_bar_height: int = 50
@export var timeline_bar_height: int = 52

@export_group("Layout")
@export var library_width: int = 264
@export var inspector_width: int = 340
## Wider than this (the whole workspace), the library and the inspector grow and Forces becomes a
## column of its own next to the inspector instead of a tab (ultrawide screens).
@export var wide_threshold: int = 2400
@export var wide_library_width: int = 420
@export var wide_inspector_width: int = 720


## [param px] unscaled pixels at the current scale.
func px(value: float) -> int:
	return roundi(value * ui_scale)
