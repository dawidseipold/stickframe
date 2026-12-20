@tool
class_name SFBakeProfile
extends SFVersionedResource
## How a character's clips are baked into sprites (docs/RENDERING.md §5, issue #25): the camera
## of the game, the pixel look, what goes into the drawing and where the files go.
##
## Data only, so a character can carry it ([member SFCharacter.bake]); the bake itself lives in
## the editor (`editor/bake/`). Distances in metres, sizes in art pixels.

## Placeholders in [member output_dir] and [member file_name].
const CHARACTER_TAG: String = "{character}"
const CLIP_TAG: String = "{clip}"

@export_group("Camera")
## Turn of the camera around the character, degrees (0 = straight from the side, the character's
## right side towards the camera when it faces right). The game's slight angle goes here when it
## is decided (Dawid 2026-12-19: set when the sprites are rendered).
@export_range(-89.0, 89.0, 0.1, "suffix:°") var yaw_degrees: float = 0.0
## Tilt of the camera looking down at the character, degrees (0 = horizon level).
@export_range(-89.0, 89.0, 0.1, "suffix:°") var pitch_degrees: float = 0.0
## Distance of the camera from the character (orthographic: only the clipping depends on it).
@export_range(1.0, 100.0, 0.1, "suffix:m") var distance: float = 10.0

@export_group("Look")
## Pixel look of the bake (null = the approved defaults, [SFPixelLook]).
@export var look: SFPixelLook
## Pixel scale of the bake camera, art pixels per metre (#24). 0 = the look's (39.1, the game's).
@export_range(0.0, 2000.0, 0.1, "or_greater", "suffix:px/m") var pixels_per_metre: float = 0.0
## Palette (null = made from the character, [method SFPalette.for_character]).
@export var palette: SFPalette
## Mirror-match colours (the palette's negative, game rule).
@export var negative: bool = false
## Size of the area rendered around the character before cropping, art pixels. Must hold the
## character, its weapon and its effects in every drawing; anything outside is cut off (the bake
## warns when a drawing touches the edge).
@export var canvas: Vector2i = Vector2i(256, 192)
## Where the ground point sits in the canvas, as a share of its size (0.5, 0.75 = centred, a
## quarter of the canvas below the feet for low effects).
@export var ground_at: Vector2 = Vector2(0.5, 0.75)

@export_group("Drawing")
## Everything seen on screen goes into the drawing: body, weapon, smears, fire (Dawid 2026-12-19).
## Off = the clean character, for checking without effects.
@export var effects_on: bool = true
## Smear controls (null = defaults with the wind trail).
@export var smears: SFSmearSettings
## Fire power in the held weapons (null = none).
@export var fire: SFFireSettings
## Simulated effects (explosions) on their cheap preview grid: quick to check, rougher (#174).
@export var draft_effects: bool = false

@export_group("Smooth frames")
## Also bake smooth inbetween frames (#138): the motion without held drawings, this many frames per
## gameplay tick (2 = 120 frames a second), into <name>_smooth.png. 0 = none. The stepped frames
## stay the default; the game may show the smooth ones when the player picks smooth motion
## (Dawid 2026-12-20). Smears are drawn on them too.
@export_range(0, 4) var smooth_steps_per_tick: int = 0

@export_group("Sheet")
## Empty art pixels kept around each cropped drawing.
@export_range(0, 8) var margin: int = 1
## Widest sheet before drawings go to the next row, art pixels.
@export_range(64, 8192) var max_sheet_width: int = 1024
## Bake the facing-left frames too (the character turned 180°, never a mirrored sprite).
@export var both_facings: bool = true

@export_group("Output")
## Folder of the sheet and the game animation. {character} and {clip} are replaced by the ids.
@export var output_dir: String = "res://baked/{character}"
## File name without extension: <name>.png (sheet) and <name>.tres (SFGameAnimation).
@export var file_name: String = "{clip}"
## Also write <name>.json: the same data in a plain format a game can read without Stickframe
## installed (#31, The Destroyers keeps the plugin out of its repository).
@export var write_json: bool = true


func get_current_version() -> int:
	return 1


## [member output_dir] with the ids filled in.
func get_output_dir(character_id: StringName, clip_id: StringName) -> String:
	return _fill(output_dir, character_id, clip_id)


## Output file with extension [param ext] ("png", "tres"); an empty [param ext] gives the path without one.
func get_output_path(character_id: StringName, clip_id: StringName, ext: String) -> String:
	var stem: String = get_output_dir(character_id, clip_id).path_join(_fill(file_name, character_id, clip_id))
	return stem + "." + ext if not ext.is_empty() else stem


static func _fill(text: String, character_id: StringName, clip_id: StringName) -> String:
	var c: String = String(character_id) if not String(character_id).is_empty() else "character"
	var k: String = String(clip_id) if not String(clip_id).is_empty() else "clip"
	return text.replace(CHARACTER_TAG, c).replace(CLIP_TAG, k)
