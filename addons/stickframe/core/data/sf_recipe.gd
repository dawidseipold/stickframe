@tool
class_name SFRecipe
extends SFVersionedResource
## A sequence of clips (#18): a transition test, a combo, a longer move made of shorter ones
## (docs/ANIMATION_SYSTEM.md "Clips, sequences and recipes", docs/EDITOR_UI.md "Transitions tester").
## It only references clips ([member SFRecipeStep.clip_path]), so editing a clip updates every
## recipe that uses it. [SFRecipeTiming] plays it.

@export var id: StringName
## Id of the character it is for ([member SFCharacter.id]). Empty = not assigned.
@export var character: StringName
@export var steps: Array[SFRecipeStep] = []
@export_multiline var notes: String = ""


func get_current_version() -> int:
	return 1


## Adds a step for [param clip_path] at the end and returns it.
func add_step(clip_path: String, repeats: int = 1, transition: int = 0) -> SFRecipeStep:
	var step := SFRecipeStep.new()
	step.clip_path = clip_path
	step.repeats = maxi(repeats, 1)
	step.transition = maxi(transition, 0)
	steps.append(step)
	return step


## Plays the steps in the opposite order (B → A). Each transition stays with its join: the frames
## between A and B are still the frames between B and A.
func reverse() -> void:
	var n: int = steps.size()
	if n < 2:
		return
	var joins: Array[int] = []
	for i in n - 1:
		joins.append(steps[i].transition if steps[i] != null else 0)
	var last: int = steps[n - 1].transition if steps[n - 1] != null else 0
	steps.reverse()
	for i in n - 1:
		if steps[i] != null:
			steps[i].transition = joins[n - 2 - i]
	if steps[n - 1] != null:
		steps[n - 1].transition = last
