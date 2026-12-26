class_name PTLinks
extends RefCounted
## The connections between the clips (#234), as scripts of what a player presses, so the list in the
## game plays them through the same rules as a player and the test can check every one.
##
## An entry: title, where it starts (PLACES), steps, clips that must come one after another. A step is
## [held buttons, until]: until is a number of ticks, a clip slot that must be playing, &"@air" (just off the
## ground) or &"@top" (the top of a jump).

## Start: x, y, facing; opponent's x (far away or in reach).
const PLACES: Dictionary = {
	"open": [-60.0, 0.0, 1, -500.0],
	"long": [-850.0, 0.0, 1, -500.0],
	"near": [-60.0, 0.0, 1, 10.0],
	"wall": [780.0, 0.0, 1, -300.0],
	"wall_far": [560.0, 0.0, 1, -300.0],
	"wall_run": [650.0, 0.0, 1, -300.0],
	"wall_near": [872.0, 0.0, 1, -300.0],
	"ledge": [396.0, 0.0, 1, -300.0],
	"high": [600.0, -150.0, 1, -300.0],
	"platform": [220.0, -62.0, 1, -300.0],
	"edge": [626.0, -150.0, 1, -300.0],
}

const GROUPS: Array = [
	["Walking and running", [
		["Stand > walk > stand", "open", [["right", 50], ["", 40]], [&"walk", &"idle"]],
		["Walk > turn > walk back", "open", [["right", 40], ["left", 70], ["", 20]], [&"walk", &"walk_turn", &"walk"]],
		["Stand > run start > run > stop", "long", [["right", 3], ["", 3], ["right", 60], ["", 60]], [&"run_start", &"run", &"run_stop"]],
		["Run > turn > run back", "long", [["right", 3], ["", 3], ["right", &"run"], ["right", 14], ["left", 60], ["", 50]], [&"run", &"run_turn"]],
		["Walk > dash > run", "open", [["right", 30], ["right dash", 2], ["right", 60], ["", 50]], [&"walk", &"dash", &"run"]],
		["Stand > dash > stand", "open", [["right dash", 2], ["", 60]], [&"dash"]],
		["Dodge back", "open", [["left dash", 2], ["", 60]], [&"dodge"]],
		["Step back", "open", [["down", 1], ["down dash", 2], ["", 60]], [&"step_back"]],
		["Crouch > stand up", "open", [["down", 45], ["", 40]], [&"crouch", &"idle"]],
		["Crouch > walk", "open", [["down", 30], ["right", 50], ["", 20]], [&"crouch", &"walk"]],
		["Losing balance on an edge", "edge", [["right", 16], ["", 90]], [&"off_balance"]],
	]],
	["Jumps and landings", [
		["Jump up > land", "open", [["jump", 2], ["", 90]], [&"jump_up"]],
		["Jump to the side", "open", [["right jump", 2], ["", 90]], [&"jump_side"]],
		["Walk > jump > walk", "open", [["right", 30], ["right jump", 2], ["right", 80], ["", 20]], [&"walk", &"jump_walk", &"walk"]],
		["Run > jump > run", "long", [["right", 3], ["", 3], ["right", &"run"], ["right", 8], ["right jump", 2], ["right", 60], ["", 40]], [&"run", &"jump_run", &"run"]],
		["Jump > second jump > land", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", 110]], [&"jump_up", &"jump_double", &"land_light"]],
		["Second jump > fast fall", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["down", 3], ["", 70]], [&"jump_double", &"fast_fall"]],
		["Jump > air dash > land", "open", [["jump", 2], ["", &"@air"], ["right dash", 2], ["", 90]], [&"jump_up", &"air_dash", &"land_light"]],
		["Jump > air dodge", "open", [["jump", 2], ["", &"@air"], ["left dash", 2], ["", 90]], [&"jump_up", &"air_dodge"]],
		["Down through a platform", "platform", [["down", 2], ["down jump", 2], ["", 90]], [&"platform_drop"]],
		["Long fall > hard landing", "edge", [["right", 3], ["", 3], ["right", 40], ["", 110]], [&"run_start", &"air_dash", &"land_heavy"]],
	]],
	["Attacks", [
		["Light: ahead", "open", [["light", 2], ["", 60]], [&"light_side"]],
		["Light: diagonal", "open", [["right up", 1], ["right up light", 2], ["", 60]], [&"light_diag"]],
		["Light: up", "open", [["up", 1], ["up light", 2], ["", 70]], [&"light_up"]],
		["Light: down (red)", "open", [["down", 1], ["down light", 2], ["", 70]], [&"light_down"]],
		["Heavy: ahead", "open", [["heavy", 2], ["", 90]], [&"heavy_side"]],
		["Heavy: diagonal", "open", [["right up", 1], ["right up heavy", 2], ["", 90]], [&"heavy_diag"]],
		["Heavy: up", "open", [["up", 1], ["up heavy", 2], ["", 100]], [&"heavy_up"]],
		["Heavy: down (red)", "open", [["down", 1], ["down heavy", 2], ["", 90]], [&"heavy_down"]],
		["Run > light > run", "long", [["right", 3], ["", 3], ["right", &"run"], ["right", 8], ["right light", 2], ["right", 60], ["", 40]], [&"run", &"light_run", &"run"]],
		["Run > heavy", "long", [["right", 3], ["", 3], ["right", &"run"], ["right", 8], ["right heavy", 2], ["", 110]], [&"run", &"heavy_run"]],
		["Walk > light", "open", [["right", 30], ["right light", 2], ["", 60]], [&"walk", &"light_side"]],
		["Dash > light", "open", [["right dash", 2], ["", 12], ["light", 2], ["", 60]], [&"dash", &"light_side"]],
		["Crouch > heavy up", "open", [["down", 25], ["up heavy", 2], ["", 90]], [&"crouch", &"heavy_up"]],
		["Chain: light > diagonal > up > heavy", "near", [["light", 2], ["", 10], ["right up light", 2], ["", &"light_diag"], ["", 13], ["up light", 2], ["", &"light_up"], ["", 18], ["heavy", 2], ["", 90]], [&"light_side", &"light_diag", &"light_up", &"heavy_side"]],
		["Attack the other way", "open", [["right light", 2], ["", 20], ["left light", 2], ["", 60]], [&"light_side", &"light_side"]],
	]],
	["Attacks in the air", [
		["Light: ahead", "open", [["jump", 2], ["", &"@air"], ["light", 2], ["", 80]], [&"jump_up", &"air_light_side"]],
		["Light: diagonal up", "open", [["jump", 2], ["", &"@air"], ["right up light", 2], ["", 80]], [&"air_light_diag_up"]],
		["Light: up", "open", [["jump", 2], ["", &"@air"], ["up light", 2], ["", 80]], [&"air_light_up"]],
		["Light: diagonal down", "open", [["jump", 2], ["", &"@air"], ["right down light", 2], ["", 80]], [&"air_light_diag_down"]],
		["Light: down", "open", [["jump", 2], ["", &"@air"], ["down light", 2], ["", 80]], [&"air_light_down"]],
		["Heavy: ahead", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["heavy", 2], ["", 110]], [&"jump_double", &"air_heavy_side"]],
		["Heavy: diagonal up", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["right up heavy", 2], ["", 110]], [&"air_heavy_diag_up"]],
		["Heavy: up", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["up heavy", 2], ["", 110]], [&"air_heavy_up"]],
		["Heavy: diagonal down", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["right down heavy", 2], ["", 110]], [&"air_heavy_diag_down"]],
		["Heavy: down", "open", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["down heavy", 2], ["", 110]], [&"air_heavy_down"]],
	]],
	["Block", [
		["Block ahead > let go", "open", [["block", 35], ["", 40]], [&"block_side"]],
		["Block ahead > diagonal > up", "open", [["block", 20], ["block right up", 20], ["block up", 20], ["", 40]], [&"block_side", &"block_diag", &"block_up"]],
		["Block in the air > land in block", "open", [["jump", 2], ["", &"@air"], ["block", 60], ["", 40]], [&"block_air_side", &"block_side"]],
		["Block > light", "open", [["block", 25], ["", 1], ["light", 2], ["", 60]], [&"block_side", &"light_side"]],
	]],
	["Walls and ledges", [
		["Walk up to a wall > stand by it", "wall", [["right", 170], ["", 40]], [&"walk", &"wall_approach", &"wall_idle", &"idle"]],
		["Run into a wall", "wall_run", [["right", 3], ["", 3], ["right", 40], ["", 60]], [&"run", &"wall_run_in"]],
		["Jump > hold the wall > off", "wall_near", [["jump", 2], ["", &"@air"], ["grab", 2], ["", 55], ["jump", 2], ["", 90]], [&"jump_up", &"wall_hold"]],
		["Jump > ledge > climb", "ledge", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["grab", 2], ["", 60], ["up jump", 2], ["", 60]], [&"hang", &"ledge_climb"]],
		["Ledge > looks around", "ledge", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["grab", 2], ["", 45], ["up", 30], ["left", 30], ["down", 30], ["right down", 30], ["", 40]], [&"hang", &"look_up", &"look_back", &"look_down"]],
		["Ledge > jump off", "ledge", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["grab", 2], ["", 50], ["jump", 2], ["", 100]], [&"hang", &"ledge_jump"]],
		["Ledge > attack", "ledge", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["grab", 2], ["", 50], ["light", 2], ["", 70]], [&"hang", &"ledge_attack"]],
		["Ledge > let go", "ledge", [["jump", 2], ["", &"@top"], ["jump", 2], ["", &"@top"], ["grab", 2], ["", 50], ["grab", 2], ["", 70]], [&"hang", &"air_dash"]],
	]],
	["Being hit", [
		["Light hit", "near", [["hit:light", 1], ["", 60]], [&"hit_light"]],
		["Heavy hit", "near", [["hit:heavy", 1], ["", 70]], [&"hit_heavy"]],
		["Thrown up > falls > gets up", "near", [["hit:heavy_up", 1], ["", 170]], [&"hit_air", &"guard_break_air", &"get_up"]],
		["Thrown into a wall", "wall_near", [["hit:wall", 1], ["", 90]], [&"wall_bounce"]],
		["Blow on the block", "near", [["block", 14], ["block hit:light", 1], ["block", 40], ["", 40]], [&"block_side"]],
		["Guard broken", "near", [["block", 14], ["block hit:break", 1], ["", 90]], [&"block_side", &"guard_break"]],
		["Guard broken in the air", "near", [["jump", 2], ["", &"@air"], ["block", 8], ["block hit:break", 1], ["", 160]], [&"block_air_side", &"guard_break_air", &"get_up"]],
		["Hit in the air", "near", [["jump", 2], ["", &"@air"], ["hit:light", 1], ["", 100]], [&"jump_up", &"hit_air"]],
		["Tired", "open", [["hit:tired", 1], ["", 200]], [&"tired"]],
		["Knocked out", "near", [["hit:ko", 1], ["", 130]], [&"knockout"]],
	]],
	["Entrance, taunt, victory", [
		["Entrance > stance", "open", [["play:intro", 1], ["", 150]], [&"intro", &"idle"]],
		["Taunt > stance", "open", [["taunt", 2], ["", 150]], [&"taunt"]],
		["Victory", "open", [["play:victory", 1], ["", 220]], [&"victory"]],
	]],
]


## Whether [param character] has every clip the connection needs.
static func fits(character: StringName, entry: Array) -> bool:
	for name: StringName in entry[3]:
		if PTMoves.options(character, name).is_empty():
			return false
	return true
