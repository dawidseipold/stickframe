@tool
class_name SFStickClipGroups
extends RefCounted
## Sorts the Simple workspace's clips into groups for the library: first by character, then by
## the kind of move, guessed from the clip's name (red's v44 names: attack1, skill3v2, wallRun...).

## [group name, name prefixes or parts that put a clip in it]. The first match wins, so the more
## specific groups come first.
const GROUPS: Array = [
	["Defence", ["block", "break"]],
	["Walls and ledges", ["wall", "ledge"]],
	["Ultimates", ["ult"]],
	["Skills", ["skill", "aura"]],
	["Attacks", ["attack", "chain", "air"]],
	["Jumps", ["jump", "drop"]],
	["Movement", ["idle", "walk", "run", "dash", "crouch"]],
]
const OTHER: String = "Other"


## Group of a clip called [param clip_name].
static func group_of(clip_name: String) -> String:
	var lower: String = clip_name.to_lower()
	for g: Array in GROUPS:
		for part: String in g[1]:
			if lower.contains(part):
				return g[0]
	return OTHER


## Group names in the order the library shows them.
const ORDER: PackedStringArray = ["Attacks", "Skills", "Ultimates", "Movement", "Jumps", "Defence", "Walls and ledges", OTHER]


## Every group name in display order.
static func order() -> PackedStringArray:
	return ORDER


## Character of a clip file: the clip's own field, else the folder it is in.
static func character_of(path: String) -> String:
	var clip: SFStickClip = ResourceLoader.load(path) as SFStickClip
	if clip != null and clip.character != &"":
		return String(clip.character)
	var folder: String = path.get_base_dir().get_file()
	return folder if folder != "ready" and folder != "animations" else "No character"


## Where a clip comes from, shown after its name: imported, demo or your own.
static func source_of(path: String) -> String:
	if path.contains("/legacy_2d/"):
		return "v44"
	if path.contains("/demos/"):
		return "demo"
	return ""
