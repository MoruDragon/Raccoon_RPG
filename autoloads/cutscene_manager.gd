extends Node

const WIRE_PUZZLE_SCENE: PackedScene = preload("res://scenes/wire_puzzle/wire_puzzle_ui.tscn")

var current_dialogue_cue: String
var current_dialogue_resource: DialogueResource

var current_camera: Camera2D
var current_animation_player: AnimationPlayer


func set_dialogue_resource(resource: DialogueResource):
	current_dialogue_resource = resource


func set_dialogue_cue(cue: String):
	current_dialogue_cue = cue


func play_dialogue():
	if current_dialogue_resource == null:
		push_error("[CutsceneManager] current_dialogue_resource is null for cue: %s" % current_dialogue_cue)
		return
	print("Playing dialogue: %s" % current_dialogue_resource)
	DialogueManager.show_dialogue_balloon(current_dialogue_resource, current_dialogue_cue, [self])


func pause_to_play_cutscene_anim(animation_name: String) -> void:
	current_animation_player.play(animation_name)
	await current_animation_player.animation_finished


func play_cutscene_anim(animation_name: String) -> void:
	current_animation_player.play(animation_name)


func wait_for_cutscene_anim(animation_name: String) -> void:
	if current_animation_player.is_playing() and current_animation_player.current_animation == animation_name:
		await current_animation_player.animation_finished


func cam_follow_player(is_following: bool):
	current_camera.following_player = is_following
	
func open_wire_puzzle(puzzle_id: String = "wire_1", right_order: Array[int] = []) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 130
	get_tree().current_scene.add_child(layer)

	var puzzle := WIRE_PUZZLE_SCENE.instantiate()
	layer.add_child(puzzle)
	if not right_order.is_empty():
		puzzle.set_right_port_order(right_order)

	var saved_wires: Dictionary = GameState.save_data.wire_puzzle_states.get(puzzle_id, {})
	if not saved_wires.is_empty():
		puzzle.load_connections(saved_wires)

	var player: Node = GameState.player
	var was_locked: bool = false
	if player != null and "is_talking" in player:
		was_locked = player.is_talking
		player.is_talking = true
	elif player != null:
		was_locked = not player.is_physics_processing()
		player.set_physics_process(false)

	var completed: bool = await puzzle.puzzle_finished

	# Save current wire layout (correct, wrong, or partial) when exiting or solving.
	GameState.save_data.wire_puzzle_states[puzzle_id] = puzzle.get_connections()
	if completed:
		if puzzle_id == "wire_1":
			GameState.save_data.wire_puzzle_1_solved = true
		elif puzzle_id == "wire_2":
			GameState.save_data.wire_puzzle_2_solved = true

	# Uncomment the line below to write savedata.tres to disk immediately on exit.
	# GameState.save_game()

	layer.queue_free()

	if player != null and not was_locked:
		if "is_talking" in player:
			player.is_talking = false
		else:
			player.set_physics_process(true)

	return completed
