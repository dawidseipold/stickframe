@tool
class_name SFEasing
extends RefCounted
## How the inbetweens move from one key to the next (#96, part of the spacing presets of #15),
## for the whole pose and per body part. A key's [member SFKey.spacing] is the mode of the whole
## pose to the next key; [member SFKey.part_spacing] overrides it for single parts, so one arm can
## move smoothly while a leg eases in.
##
## Modes (the names follow animation software: "in" is the start of the move, "out" its end):
## - even: the same distance every frame.
## - smooth: starts slow, ends slow (slow out of the key and slow into the next).
## - ease_in: starts slow and speeds up into the next key.
## - ease_out: starts fast and slows down into the next key.

const EVEN: StringName = &"even"
const SMOOTH: StringName = &"smooth"
const EASE_IN: StringName = &"ease_in"
const EASE_OUT: StringName = &"ease_out"
const MODES: Array[StringName] = [EVEN, SMOOTH, EASE_IN, EASE_OUT]
## The whole pose follows the key's own spacing chart ([member SFKey.spacing_chart], [SFSpacing], #15).
const CHART: StringName = &"chart"
const MODE_NAMES: Dictionary[StringName, String] = {
	EVEN: "Even", SMOOTH: "Smooth (slow at both keys)", EASE_IN: "Ease in (starts slow)", EASE_OUT: "Ease out (ends slow)",
}

## Body parts and their bones. "figure" is the whole figure's place and turn (the Root), "weapon"
## how the weapon turns and slides in the hand.
const FIGURE: StringName = &"figure"
const WEAPON: StringName = &"weapon"
const PARTS: Dictionary[StringName, Array] = {
	&"torso": [&"Hips", &"Spine", &"Chest", &"UpperChest"],
	&"head": [&"Neck", &"Head"],
	&"left_arm": [&"LeftShoulder", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand"],
	&"right_arm": [&"RightShoulder", &"RightUpperArm", &"RightLowerArm", &"RightHand"],
	&"left_leg": [&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"LeftToes"],
	&"right_leg": [&"RightUpperLeg", &"RightLowerLeg", &"RightFoot", &"RightToes"],
	FIGURE: [&"Root"],
	WEAPON: [],
}
const PART_NAMES: Dictionary[StringName, String] = {
	&"torso": "Torso", &"head": "Head", &"left_arm": "Left arm", &"right_arm": "Right arm",
	&"left_leg": "Left leg", &"right_leg": "Right leg", FIGURE: "Figure (place)", WEAPON: "Weapon in hand",
}


## [param t] (0..1 of the way between two keys) bent by [param mode]. Unknown or empty modes are even.
static func apply(mode: StringName, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	match mode:
		SMOOTH:
			return t * t * (3.0 - 2.0 * t)
		EASE_IN:
			return t * t
		EASE_OUT:
			return 1.0 - (1.0 - t) * (1.0 - t)
	return t


## The part a bone belongs to, or &"" (bones of no part follow the whole pose's mode).
static func part_of(bone: StringName) -> StringName:
	for part: StringName in PARTS:
		if (PARTS[part] as Array).has(bone):
			return part
	return &""


## The mode [param part] moves with from [param key] to the next one.
static func mode_of(key: SFKey, part: StringName) -> StringName:
	if key == null:
		return EVEN
	var mode: StringName = key.part_spacing.get(part, key.spacing)
	if mode == CHART:
		return CHART
	return mode if MODES.has(mode) else EVEN


## The eased t of every part from [param key] to the next one, [param span] frames later, at raw
## [param t]: part → t. Parts on the key's spacing chart read it ([SFSpacing.map]).
static func part_times(key: SFKey, t: float, span: int = 0) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	var chart_t: float = SFSpacing.map(SFSpacing.chart_of(key, span), t, span, key.hold) if key != null and key.spacing == CHART and span > 0 else t
	for part: StringName in PARTS:
		var mode: StringName = mode_of(key, part)
		out[part] = chart_t if mode == CHART else apply(mode, t)
	var whole: StringName = mode_of(key, &"")
	out[&""] = chart_t if whole == CHART else apply(whole, t)
	return out
