extends Node

signal puzzle_solved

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
		"good_cue": "pipe_trouble",
		"bad_cue": "",
		"both_cue": ""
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
		"good_cue": "pipe_trouble_2",
		"bad_cue": "pipe_trouble_3",
		"both_cue": "pipe_trouble_4"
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
var _last_cue: String = ""


func _ready() -> void:
	get_tree().scene_changed.connect(_on_scene_changed)
	sync_to_scene_valves()


func _on_scene_changed() -> void:
	sync_to_scene_valves()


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
	_last_cue = ""
	evaluate_puzzle(false)


func toggle_valve(valve_id: String) -> bool:
	if valve_states.has(valve_id):
		valve_states[valve_id] = not valve_states[valve_id]
		evaluate_puzzle(true)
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


func evaluate_puzzle(trigger_cues: bool = true) -> void:
	var reached: Array[String] = get_reached_nodes()
	var leak_reached: bool = reached.has("Leak")
	var cfg: Dictionary = PUZZLES_BY_VALVE_COUNT.get(active_valve_count, PUZZLES_BY_VALVE_COUNT[4])
	var cue: String = ""

	if active_valve_count == 4:
		var drain_reached: bool = reached.has("Drain")
		tutorial_solved = drain_reached and not leak_reached
		if tutorial_solved:
			cue = cfg["good_cue"]
	else:
		var clean_reached: bool = reached.has("CleanDrain")
		var rat_reached: bool = reached.has("RatDrain")

		if not leak_reached and (clean_reached or rat_reached):
			solved = true
			good_outcome = clean_reached and not rat_reached
			if clean_reached and rat_reached:
				cue = cfg["both_cue"]
			elif clean_reached:
				cue = cfg["good_cue"]
			else:
				cue = cfg["bad_cue"]
		else:
			solved = false
			good_outcome = false

	if is_puzzle_solved():
		if cue != _last_cue:
			_last_cue = cue
			puzzle_solved.emit()
			if trigger_cues and cue != "":
				CutsceneManager.set_dialogue_cue(cue)
				CutsceneManager.play_dialogue()
	else:
		_last_cue = ""
