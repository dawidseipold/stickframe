class_name PTMoves
extends RefCounted
## Which clip each slot of the playtest (#234) plays, per character. The clips are Dawid's picks
## (docs/ANIMATION_STATUS.md, "Blue's picks" and "Red's picks"); change a line here to try another.
## A value is a clip name, or [clip, first tick, last tick] to play only a part of it.

const VARIANTS: String = "res://animations/variants/%s/%s.tres"
const LEGACY: String = "res://animations/legacy_2d/%s/%s.tres"

const BLUE: Dictionary = {
	&"idle": "idle_04_na_barku",
	&"ready": "ready_04_krok",
	&"relax": "relax_04_krok",
	&"walk": "walk_08_grozny",
	&"walk_turn": "walk_turn_02_na_piecie",
	&"run_start": "run_start_02_blysk",
	&"run": "run_02_nizej",
	&"run_turn": "run_turn_04_blysk",
	&"run_stop": "run_stop_01_poslizg",
	&"dash": "dash_02_blysk",
	&"air_dash": "air_dash_04_blysk",
	&"crouch": "crouch_05_zaczajony",
	&"step_back": "step_back_02_odskok",
	&"dodge": "dodge_07_blysk",
	&"air_dodge": "air_dodge_06_blysk",
	&"jump_up": "jump_up_04_blysk",
	&"jump_side": "jump_side_02_sus",
	&"jump_walk": "jump_walk_02_dlugi_krok",
	&"jump_run": "jump_run_04_blysk",
	&"jump_double": "jump_double_03_sruba",
	&"fast_fall": "fast_fall_08_dosiad",
	&"land_light": "land_light_05_nisko",
	&"land_heavy": "land_heavy_05_nisko",
	&"platform_drop": "platform_drop_01_spokojnie",
	&"wall_approach": "wall_approach_02_dlon",
	&"wall_run_in": "wall_run_in_02_stopa",
	&"wall_idle": "wall_idle_02_dlon",
	&"wall_hold": "wall_stand_02_oparty",
	&"wall_jump": "wall_jump_03_sruba",
	&"ledge_grab": "ledge_grab_01_reka",
	&"hang": "hang_01_spokojnie",
	&"look_up": "hang_look_up_01_glowa",
	&"look_up_forward": "hang_look_up_forward_01_glowa",
	&"look_forward": "hang_look_forward_01_glowa",
	&"look_down_forward": "hang_look_down_forward_01_glowa",
	&"look_down": "hang_look_down_01_glowa",
	&"look_down_back": "hang_look_down_back_01_glowa",
	&"look_back": "hang_look_back_01_glowa",
	&"look_up_back": "hang_look_up_back_01_glowa",
	&"ledge_climb": "ledge_climb_04_blysk",
	&"ledge_jump": "ledge_jump_04_blysk",
	&"ledge_attack": "ledge_attack_01_blysk",
	&"light_side": "attack_side_light_05_mlynek",
	&"light_diag": "attack_diag_light_04_kolec",
	&"light_up": "attack_up_light_08_kolano",
	&"light_run": "attack_run_light_07c_kolo",
	&"heavy_side": "attack_side_heavy_08_z_gory",
	&"heavy_diag": "attack_diag_heavy_09_kolec_i_kolano",
	&"heavy_up": "attack_up_heavy_08_wir",
	&"heavy_run": "attack_run_heavy_09f_las",
	&"air_light_side": "attack_air_side_light_04_wir",
	&"air_light_diag_up": "attack_air_diag_up_light_05_wir",
	&"air_light_up": "attack_air_up_light_05_luk",
	&"air_light_diag_down": "attack_air_diag_down_light_10_smiglo",
	&"air_light_down": "attack_air_down_light_05_salto",
	&"air_heavy_side": "attack_air_side_heavy_01_wielki_wir",
	&"air_heavy_diag_up": "attack_air_diag_up_heavy_06_rozdarcie",
	&"air_heavy_up": "attack_air_up_heavy_05_korona",
	&"air_heavy_diag_down": "attack_air_diag_down_heavy_07_grad",
	&"air_heavy_down": "attack_air_down_heavy_02_grom",
	&"block_side": "block_side_01_twardy",
	&"block_diag": "block_diag_01_twardy",
	&"block_up": "block_up_01_twardy",
	&"block_air_side": "block_air_side_01_twardy",
	&"block_air_diag_up": "block_air_diag_up_01_twardy",
	&"block_air_up": "block_air_up_01_twardy",
	&"block_air_diag_down": "block_air_diag_down_01_twardy",
	&"block_air_down": "block_air_down_01_twardy",
	&"hit_light": "hit_light_01_glowa",
	&"hit_heavy": "hit_heavy_01_hamuje",
	&"hit_air": "hit_air_01_zgiety",
	&"guard_break": "guard_break_01_kolano",
	&"guard_break_air": "guard_break_air_01_kamien",
	&"get_up": "get_up_03_sprezynka",
	&"get_up_slow": "get_up_slow_02_reka",
	&"wall_bounce": "wall_bounce_02_kolano",
	&"knockout": "knockout_03_na_plecy",
	&"off_balance": "off_balance_02_do_tylu",
	&"tired": "tired_04_zwieszony",
	&"intro": "intro_01_piorun",
	&"taunt": "taunt_01_oparty_plecami",
	&"victory": "victory_03_z_nieba",
}

const RED: Dictionary = {
	&"idle": "idle_05_na_barku",
	&"walk": "walk_06_na_karku",
	&"walk_turn": "walk_turn_04_zarzuca",
	&"run_start": "run_start_10_smuga",
	&"run": "run_08_ramiona_w_tyl",
	&"run_turn": "run_turn_10_smuga",
	&"run_stop": "run_stop_01_poslizg",
	&"dash": "dash_10_smuga",
	&"air_dash": "air_dash_06_wybicie",
	&"crouch": "crouch_03_zaczajony",
	&"step_back": "step_back_03_odskok",
	&"dodge": "dodge_08_wybuch",
	&"air_dodge": "air_dodge_06_smuga",
	&"jump_up": "jump_up_01_stary",
	&"jump_side": "jump_side_01_stary",
	&"jump_walk": "jump_walk_01_stary",
	&"jump_run": "jump_run_01_stary",
	&"jump_double": "jump_double_07_sruba",
	&"fast_fall": "fast_fall_02_wbicie",
	&"land_light": "land_light_01_spokojnie",
	&"land_heavy": "land_heavy_03_krater",
	&"platform_drop": "platform_drop_01_spokojnie",
	&"wall_approach": "wall_approach_02_dlon",
	&"wall_run_in": "wall_run_in_03_bark",
	&"wall_idle": "wall_idle_02_dlon",
	&"wall_hold": "wall_slide_02_ostrze",
	&"hang": "wallHang",
	&"look_up": "wallLookUp",
	&"look_up_forward": "wallLookHigh",
	&"look_forward": "wallLookAhead",
	&"look_down_forward": "wallLookLow",
	&"look_down": "wallLookDown",
	&"look_down_back": "wallBackLow",
	&"look_back": "wallLookBack",
	&"look_up_back": "wallBackHigh",
	&"ledge_climb": "ledge_climb_04_wybicie",
	&"ledge_jump": "ledge_jump_10_smuga",
	&"ledge_attack": "ledge_attack_08_smuga",
	&"light_side": "attack_side_light_04_obrot",
	&"light_diag": "attack_diag_light_07_kop",
	&"light_up": "attack_up_light_01_stary",
	&"light_down": "attack_over_light_05_tupniecie",
	&"light_run": "attack_run_light_03_pchniecie",
	&"heavy_side": "attack_side_heavy_07_szarza",
	&"heavy_diag": "attack_diag_heavy_09_fala",
	&"heavy_up": "attack_up_heavy_08_smiglo",
	&"heavy_down": "attack_over_heavy_06_wielkie_kolo",
	&"heavy_run": "attack_run_heavy_05_szarza",
	# v44's air attacks hold the whole jump from the ground: only the attack in the air is played.
	&"air_light_side": ["air2", 30, 58],
	&"air_light_diag_up": ["air0", 31, 58],
	&"air_light_up": ["air1", 30, 58],
	&"air_light_diag_down": "attack_air_diag_down_light_05_kop",
	&"air_light_down": "attack_air_down_light_09_nurek",
	&"air_heavy_side": "attack_air_side_heavy_05_dwa_salta",
	&"air_heavy_diag_up": ["air0", 31, 82],
	&"air_heavy_up": "attack_air_up_heavy_02_podrzut",
	&"air_heavy_diag_down": ["air3", 44, 80],
	&"air_heavy_down": ["air4", 44, 80],
	&"block_side": "block_side_02_twardy",
	&"block_diag": "block_diag_02_twardy",
	&"block_up": "block_up_02_twardy",
	&"block_air_side": "block_air_side_02_twardy",
	&"block_air_diag_up": "block_air_diag_up_02_twardy",
	&"block_air_up": "block_air_up_02_twardy",
	&"block_air_diag_down": "block_air_diag_down_02_twardy",
	&"block_air_down": "block_air_down_02_twardy",
	&"hit_light": "hit_light_02_brzuch",
	&"hit_heavy": "hit_heavy_06_miecz_ciagnie",
	&"hit_air": "hit_air_01_zgiety",
	&"guard_break": "guard_break_02_kolano",
	&"guard_break_air": "guard_break_air_04_miecz_ciagnie",
	&"get_up": "get_up_01_sprezynka",
	&"get_up_slow": "get_up_slow_04_ogien",
	&"wall_bounce": "wall_bounce_02_osuniecie",
	&"knockout": "knockout_02_kolana",
	&"off_balance": "off_balance_02_do_tylu",
	&"tired": "tired_05_kolano",
	&"intro": "intro_04_wyrywa",
	&"taunt": "taunt_06_chodz_tu",
	&"victory": "victory_04_podrzut",
}

const CHARACTERS: Dictionary = {&"blue": BLUE, &"red": RED}
const COLORS: Dictionary = {&"blue": Color("#46caff"), &"red": Color("#ff394b")}

## Skill slots, in input order: special alone, + forward, + down, + up. None of them is picked yet, so
## every slot holds all its candidates and the game switches between them.
const SKILL_SLOTS: Array[StringName] = [&"skill1", &"skill2", &"skill3", &"skill4"]
const SKILL_PREFIXES: Dictionary = {
	&"blue": {&"skill1": "skill1_", &"skill2": "skill2_", &"skill3": "skill3_", &"skill4": "skill_x", &"ult": "ult_"},
	&"red": {},
}
## Red's old v44 skills stand in until he has new ones.
const RED_SKILLS: Dictionary = {&"skill1": ["skill1"], &"skill2": ["skill2"], &"skill3": [], &"skill4": [], &"ult": []}


static var _options: Dictionary = {}


## The file of clip [param clip_name] of [param character].
static func path_of(character: StringName, clip_name: String) -> String:
	var path: String = VARIANTS % [character, clip_name]
	return path if ResourceLoader.exists(path) else LEGACY % [character, clip_name]


## Clip names of [param slot] to choose from (one for every slot but the skills and the ult). Remembered,
## because skills are looked up in the folder and this is asked while playing.
static func options(character: StringName, slot: StringName) -> PackedStringArray:
	var key: String = "%s/%s" % [character, slot]
	if not _options.has(key):
		_options[key] = _find_options(character, slot)
	return _options[key]


static func _find_options(character: StringName, slot: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	if CHARACTERS[character].has(slot):
		var entry: Variant = CHARACTERS[character][slot]
		out.append(entry[0] if entry is Array else entry)
	elif SKILL_PREFIXES[character].has(slot):
		for file in ResourceLoader.list_directory("res://animations/variants/%s" % character):
			var clip_name: String = file.get_basename()
			if clip_name.begins_with(SKILL_PREFIXES[character][slot]) and not clip_name.ends_with("_lewo") and not clip_name.ends_with("_opponent"):
				out.append(clip_name)
		out.sort()
	elif character == &"red" and RED_SKILLS.has(slot):
		out = PackedStringArray(RED_SKILLS[slot])
	return out


## First and last tick of [param slot]'s part of its clip; [0, -1] = the whole clip.
static func part_of(character: StringName, slot: StringName) -> Vector2i:
	var entry: Variant = CHARACTERS[character].get(slot, "")
	return Vector2i(entry[1], entry[2]) if entry is Array else Vector2i(0, -1)


## Every clip the playtest needs for [param character].
static func all_clips(character: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for slot: StringName in CHARACTERS[character].keys() + [&"skill1", &"skill2", &"skill3", &"skill4", &"ult"]:
		for clip_name in options(character, slot):
			if not out.has(clip_name):
				out.append(clip_name)
	return out
