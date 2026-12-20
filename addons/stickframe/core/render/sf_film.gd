@tool
class_name SFFilm
extends RefCounted
## Turns a camera's film filters and the scene's shutter into the uniforms of the film pass
## ([constant SHADER], docs/CAMERA_DIRECTOR.md §4-5, #37). Same values in the editor, a render and
## the game. Several filters of one kind add up (capped at 1).

const SHADER: Shader = preload("res://addons/stickframe/core/render/sf_film.gdshader")

## Uniform of each [enum SFFilter.Kind].
const KIND_UNIFORMS: Array[StringName] = [&"grain", &"vignette", &"grade", &"negative", &"threshold", &"chromatic", &"radial_blur", &"speed_lines"]


## Film uniforms on scene [param tick] for [param camera] (null = no filters) and the shutter of
## [param scene] (null = none).
static func uniforms(camera: SFCameraData, scene: SFScene, tick: float) -> Dictionary:
	var u: Dictionary = {&"tick": tick, &"use_lut": false}
	for name in KIND_UNIFORMS:
		u[name] = 0.0
	if camera != null:
		for f in camera.filters:
			if f == null:
				continue
			var s: float = f.strength_at(tick)
			if s <= 0.0:
				continue
			var key: StringName = KIND_UNIFORMS[f.kind]
			u[key] = minf(float(u[key]) + s, 1.0)
			match f.kind:
				SFFilter.Kind.GRADE:
					u[&"tint"] = f.tint
					if f.lut != null:
						u[&"use_lut"] = true
						u[&"lut"] = f.lut
				SFFilter.Kind.THRESHOLD:
					u[&"threshold_cut"] = f.cut
				SFFilter.Kind.SPEED_LINES:
					u[&"speed_colour"] = f.colour
					u[&"speed_seed"] = float(f.rng_seed)
				SFFilter.Kind.GRAIN:
					u[&"grain_seed"] = float(f.rng_seed)
	u[&"shutter"] = 0.0
	if scene != null:
		var sh: Dictionary = scene.shutter_at(tick)
		var shutter: SFShutter = sh[&"shutter"]
		u[&"shutter"] = sh[&"amount"]
		if shutter != null:
			u[&"shutter_shape"] = int(shutter.shape)
			u[&"shutter_blades"] = shutter.blades
			u[&"shutter_colour"] = shutter.colour
	return u


## Sets [param u] on [param material].
static func apply(material: ShaderMaterial, u: Dictionary) -> void:
	for key: StringName in u:
		material.set_shader_parameter(key, u[key])


## True when [param u] changes the picture at all.
static func is_active(u: Dictionary) -> bool:
	for name in KIND_UNIFORMS:
		if float(u.get(name, 0.0)) > 0.0:
			return true
	return float(u.get(&"shutter", 0.0)) > 0.0
