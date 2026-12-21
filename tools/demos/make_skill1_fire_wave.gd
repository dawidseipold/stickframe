extends SceneTree
## Makes red's skill 1 with fire waves (#228, Dawid 2026-12-21): the imported v44 clip (its own
## trail, smears and cleaver fire) plus a straight wave of fire flying off along each strike.
##   godot --headless --path . --script res://tools/demos/make_skill1_fire_wave.gd
## Writes res://animations/demos/red/skill1_fire_wave.tres.

const SOURCE: String = "res://animations/legacy_2d/red/skill1.tres"
const OUT: String = "res://animations/demos/red/skill1_fire_wave.tres"
## v44 frames where each strike leaves (the frame before contact), the wave's flight (frames) and size.
const STRIKES: PackedInt32Array = [11, 23]
const FLIGHT: int = 16
const SIZE: float = 1.3


func _initialize() -> void:
	var clip: SFStickClip = (load(SOURCE) as SFStickClip).duplicate(true)
	clip.id = &"skill1_fire_wave"
	for j in STRIKES:
		var e := SFStickEffect.make(&"fire_wave", clip.keys[j].frame)
		e.length = FLIGHT
		e.size = SIZE
		e.rng_seed = j
		clip.effects.append(e)
	clip.notes = "Red's skill 1 (v44) with a fire wave flying off along each strike (#228)."
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err: Error = ResourceSaver.save(clip, OUT)
	print("wrote ", OUT, " ", err)
	quit(0 if err == OK else 1)
