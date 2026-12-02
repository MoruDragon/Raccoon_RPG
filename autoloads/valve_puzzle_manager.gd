extends Node

signal puzzle_solved
signal flow_updated(reached: Array[String])

const PUZZLES_BY_VALVE_COUNT: Dictionary = {
	4: {
		"valve_ids": ["V1", "V2", "V3", "V4"],
		"adjacency": {
			"Input": ["V2", "V3"],
			"V1": ["Drain"],
			"V2": ["Leak"],
			"V3": ["V1", "V2", "V4"],
			"V4": ["Drain", "Leak"],
			"Drain": [],
			"Leak": []
		},
		"dialogue_resource": null, # Assign preload("res://...") for the 4-valve puzzle
		"good_cue": "pipe_trouble",
		"bad_cue": "",
		"both_cue": "",
		"leak_cue": "",
		"unsolved_cue": ""
	},
	6: {
		"valve_ids": ["V1", "V2", "V3", "V4", "V5", "V6"],
		"adjacency": {
			"Input": ["V1", "V2"],
			"V1": ["V5", "V6"],
			"V2": ["V3", "V4"],
			"V3": ["V6", "V4"],
			"V4": ["RatDrain"],
			"V5": ["CleanDrain"],
			"V6": ["CleanDrain", "Leak"],
			"CleanDrain": [],
			"RatDrain": [],
			"Leak": []
		},
		"dialogue_resource": null, # Assign preload("res://...") for the 6-valve puzzle
		"good_cue": "pipe_trouble_2",
		"bad_cue": "pipe_trouble_3",
		"both_cue": "pipe_trouble_4",
		"leak_cue": "",
		"unsolved_cue": ""
	}
}

var valve_states: Dictionary = {
	"V1": false,
	"V2": false,
	"V3": false,
	"V4": false,
	"V5": false,
	"V6": false
}

var active_valve_count: int = 4
var tutorial_solved: bool = false
var solved: bool = false
var good_outcome: bool = false
var puzzle_locked: bool = false

var _pending_resource: DialogueResource = null
var _pending_cue: String = ""


func _ready() -> void:
	get_tree().scene_changed.connect(_on_scene_changed)
	sync_to_scene_valves()


func _on_scene_changed() -> void:
	sync_to_scene_valves()


func _clear_pending_cue() -> void:
	_pending_resource = null
	_pending_cue = ""
	if DialogueManager.dialogue_ended.is_connected(_on_dialogue_ended_play_cue):
		DialogueManager.dialogue_ended.disconnect(_on_dialogue_ended_play_cue)


func get_scene_valve_ids() -> Array[String]:
	var found_ids: Array[String] = []
	var root: Node = get_tree().current_scene
	if root != null:
		_collect_valve_ids(root, found_ids)
	return found_ids


func _collect_valve_ids(node: Node, out_ids: Array[String]) -> void:
	if "valve_id" in node and node.valve_id is String and valve_states.has(node.valve_id):
		if not out_ids.has(node.valve_id):
			out_ids.append(node.valve_id)
	for child in node.get_children():
		_collect_valve_ids(child, out_ids)


func sync_to_scene_valves() -> void:
	_clear_pending_cue()

	var scene_ids: Array[String] = get_scene_valve_ids()
	var count: int = scene_ids.size()
	if PUZZLES_BY_VALVE_COUNT.has(count):
		active_valve_count = count
	elif count > 0:
		var best_tier: int = 4
		for tier in PUZZLES_BY_VALVE_COUNT.keys():
			if tier <= count and tier > best_tier:
				best_tier = tier
		active_valve_count = best_tier

	if active_valve_count == 4:
		_evaluate_tutorial(false)

	flow_updated.emit(get_reached_nodes())


func toggle_valve(valve_id: String) -> bool:
	if active_valve_count != 4 and puzzle_locked:
		return valve_states.get(valve_id, false)

	if valve_states.has(valve_id):
		valve_states[valve_id] = not valve_states[valve_id]
		flow_updated.emit(get_reached_nodes())
		if active_valve_count == 4:
			_evaluate_tutorial(true)
		return valve_states[valve_id]
	return false


func is_valve_open(valve_id: String) -> bool:
	return valve_states.get(valve_id, false)


func is_puzzle_solved() -> bool:
	if active_valve_count == 4:
		return tutorial_solved
	return solved


func get_reached_nodes() -> Array[String]:
	var cfg: Dictionary = PUZZLES_BY_VALVE_COUNT.get(active_valve_count, PUZZLES_BY_VALVE_COUNT[4])
	var active_ids: Array = cfg["valve_ids"]
	var adjacency: Dictionary = cfg["adjacency"]

	var reached: Array[String] = ["Input"]
	var queue: Array[String] = ["Input"]

	while queue.size() > 0:
		var current: String = queue.pop_front()
		if current in active_ids and not valve_states.get(current, false):
			continue
		for neighbor in adjacency.get(current, []):
			if not reached.has(neighbor):
				reached.append(neighbor)
				queue.append(neighbor)

	return reached


func _evaluate_tutorial(trigger_cues: bool) -> void:
	var reached: Array[String] = get_reached_nodes()
	var cfg: Dictionary = PUZZLES_BY_VALVE_COUNT[4]
	var was_solved: bool = tutorial_solved

	tutorial_solved = reached.has("Drain") and not reached.has("Leak")

	if tutorial_solved and not was_solved:
		puzzle_solved.emit()
		if trigger_cues and cfg["good_cue"] != "":
			_trigger_dialogue_cue(cfg.get("dialogue_resource"), cfg["good_cue"], false)


func commit_puzzle(wait_for_current_balloon: bool = true) -> void:
	if active_valve_count == 4:
		_evaluate_tutorial(true)
		return

	if puzzle_locked:
		return

	var reached: Array[String] = get_reached_nodes()
	var cfg: Dictionary = PUZZLES_BY_VALVE_COUNT.get(active_valve_count, PUZZLES_BY_VALVE_COUNT[6])
	var leak_reached: bool = reached.has("Leak")
	var clean_reached: bool = reached.has("CleanDrain")
	var rat_reached: bool = reached.has("RatDrain")
	var cue: String = ""

	if leak_reached:
		solved = false
		good_outcome = false
		cue = cfg["leak_cue"]
	elif clean_reached or rat_reached:
		solved = true
		good_outcome = clean_reached and not rat_reached
		puzzle_locked = true
		puzzle_solved.emit()

		if clean_reached and rat_reached:
			cue = cfg["both_cue"]
		elif clean_reached:
			cue = cfg["good_cue"]
		else:
			cue = cfg["bad_cue"]
	else:
		solved = false
		good_outcome = false
		cue = cfg["unsolved_cue"]

	if cue != "":
		_trigger_dialogue_cue(cfg.get("dialogue_resource"), cue, wait_for_current_balloon)


func _trigger_dialogue_cue(resource: DialogueResource, cue: String, wait_for_end: bool) -> void:
	if wait_for_end:
		_pending_resource = resource
		_pending_cue = cue
		if not DialogueManager.dialogue_ended.is_connected(_on_dialogue_ended_play_cue):
			DialogueManager.dialogue_ended.connect(_on_dialogue_ended_play_cue, CONNECT_ONE_SHOT)
		return

	_play_cutscene_cue(resource, cue)


func _on_dialogue_ended_play_cue(_resource: Resource) -> void:
	var resource: DialogueResource = _pending_resource
	var cue: String = _pending_cue
	_pending_resource = null
	_pending_cue = ""

	if cue != "":
		_play_cutscene_cue.call_deferred(resource, cue)


func _play_cutscene_cue(resource: DialogueResource, cue: String) -> void:
	if resource != null:
		CutsceneManager.set_dialogue_resource(resource)
	CutsceneManager.set_dialogue_cue(cue)
	CutsceneManager.play_dialogue()
