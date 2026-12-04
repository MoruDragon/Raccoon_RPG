extends Resource
class_name SaveData

# Put other save states here
@export var talked_to_rat := false
@export var ate_the_pizza := false

@export var seen_opening := false
@export var seen_tunnel := false
@export var seen_xiu_dad := false # test
@export var seen_wire = false
@export var flew_up = false
@export var flew_down_from_apt = false
@export var entered_sewer_tunnel2b = false
@export var dummy_dialogue_tester := 5
@export var current_map: String
@export var valve_puzzle_states: Dictionary = {
	"V1": false,
	"V2": false,
	"V3": false,
	"V4": false,
	"V5": false,
	"V6": false
}
@export var tutorial_valve_solved := false
@export var valve_puzzle_solved := false
@export var valve_puzzle_good := false
@export var wire_puzzle_1_solved := false
@export var wire_puzzle_2_solved := false
@export var wire_puzzle_states: Dictionary = {}
