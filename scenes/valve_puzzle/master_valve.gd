extends StaticBody2D

@export var dialogue_resource: DialogueResource
@export var dialogue_start_title: String = "start"

var is_locked: bool:
	get:
		return ValvePuzzleManager.puzzle_locked


func pull_lever() -> void:
	# Commit the current valve layout and trigger the outcome cue after this balloon closes.
	ValvePuzzleManager.commit_puzzle(true)


func interact() -> bool:
	if dialogue_resource:
		DialogueManager.show_dialogue_balloon(
			dialogue_resource, dialogue_start_title, [self]
		)
		return true
	return false
