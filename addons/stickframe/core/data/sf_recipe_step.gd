@tool
class_name SFRecipeStep
extends SFVersionedResource
## One clip in a recipe (#18, docs/ANIMATION_SYSTEM.md "Clips, sequences and recipes"): which clip,
## how many times in a row, and how many frames the transition into the next step takes.
## The clip is referenced by path, never copied, so a recipe always plays the clip as it is now.

## Path of the clip ([SFAnimation] .tres).
@export_file("*.tres") var clip_path: String = ""
## Times the clip plays in a row (a run ×3). At least 1.
@export_range(1, 999, 1, "or_greater") var repeats: int = 1
## Drawings (frames at the recipe's rate) of the transition from this step's last repeat into the
## next step. 0 = a straight cut. Unused on the last step.
@export_range(0, 2000, 1, "or_greater") var transition: int = 0


func get_current_version() -> int:
	return 1
