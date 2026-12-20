class_name SFImpactDirector
extends RefCounted
## Turns a hit into an impact plan (docs/FX.md §3, issue #33): the game says what happened
## ([SFImpactContext]), the rules ([SFImpactRules]) say how strong that is and which frames,
## hitstop and shake fit; the hit's seed varies the frames so no two impacts look the same.
## Deterministic: the same context, seed and rules always give the same plan.


## The plan for [param context] under [param rules] (null = [method SFImpactRules.make_default]).
static func plan(context: SFImpactContext, rules: SFImpactRules = null) -> SFImpactPlan:
	if rules == null:
		rules = SFImpactRules.make_default()
	var out := SFImpactPlan.new()
	if context == null:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([context.rng_seed, "impact"])
	out.intensity = rules.intensity_of(context)
	var band: SFImpactBand = rules.band_for(out.intensity)
	if band != null:
		out.band = band.name
		out.hitstop_ticks = band.hitstop_ticks
		out.shake_amount = band.shake_amount
		out.shake_ticks = band.shake_ticks

	if context.preset != &"" and rules.presets.has(context.preset):
		out.band = context.preset
		for block in rules.presets[context.preset]:
			out.frames.append({&"block": StringName(block), &"ticks": rules.preset_ticks, &"seed": rng.randi()})
		return out
	if band == null or band.blocks.is_empty():
		return out

	var count: int = rng.randi_range(mini(band.frames_min, band.frames_max), maxi(band.frames_min, band.frames_max))
	var last: StringName = &""
	for i in count:
		var pool: PackedStringArray = band.openers if i == 0 and not band.openers.is_empty() else band.blocks
		var block: StringName = _pick(pool, last, rng)
		last = block
		var lo: int = maxi(mini(band.ticks_per_frame.x, band.ticks_per_frame.y), 1)
		var hi: int = maxi(band.ticks_per_frame.x, band.ticks_per_frame.y)
		out.frames.append({&"block": block, &"ticks": rng.randi_range(lo, maxi(hi, lo)), &"seed": rng.randi()})
	return out


## A block from [param pool] other than [param last] when there is a choice.
static func _pick(pool: PackedStringArray, last: StringName, rng: RandomNumberGenerator) -> StringName:
	var choices := PackedStringArray()
	for b in pool:
		if StringName(b) != last:
			choices.append(b)
	if choices.is_empty():
		choices = pool
	return StringName(choices[rng.randi_range(0, choices.size() - 1)])
