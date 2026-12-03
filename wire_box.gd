extends Sprite2D

@export var puzzle_id: String = "wire_1"
@export var right_port_order: Array[int] = [2, 0, 4, 3, 1]
@export var solved_dialogue_resource: DialogueResource
@export var solved_dialogue_cue: String = ""


func interact() -> bool:
	if _is_already_solved():
		return false
	_run_puzzle()
	return true


func _is_already_solved() -> bool:
	if puzzle_id == "wire_1":
		return GameState.save_data.wire_puzzle_1_solved
	if puzzle_id == "wire_2":
		return GameState.save_data.wire_puzzle_2_solved
	return false


func _run_puzzle() -> void:
	var completed: bool = await CutsceneManager.open_wire_puzzle(puzzle_id, right_port_order)
	if completed and solved_dialogue_resource != null and solved_dialogue_cue != "":
		CutsceneManager.set_dialogue_resource(solved_dialogue_resource)
		CutsceneManager.set_dialogue_cue(solved_dialogue_cue)
		CutsceneManager.play_dialogue()
