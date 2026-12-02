@tool
extends Node

## Variable in save_data for whether this dialogue has played already.
@export var seen_variable: StringName = "seen_opening"

## The dialogue resource that this scene uses.
@export var dialogue_resource: DialogueResource:
	set(value):
		dialogue_resource = value
		notify_property_list_changed()

## The cue that the cutscene dialogue starts from.
@export var dialogue_cue: String = "start"

@onready var camera: Camera2D = $Camera2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	# If ran in the editor, check if save data flag is set correctly and return.
	if Engine.is_editor_hint():
		_assert_variables_are_valid()
		return
	
	# Do not play the cutscene if seen_variable is in the save_data and it is true.
	if GameState.save_data.get(seen_variable):
		if "RESET_SEEN" in animation_player.get_animation_list():
			animation_player.play("RESET_SEEN")
		return
	
	setup_cutscene()
	
	# Show the dialogue box from the start
	CutsceneManager.play_dialogue()


# assigns the cutscene stuff for the scene
func setup_cutscene() -> void:
	CutsceneManager.current_camera = camera
	CutsceneManager.current_animation_player = animation_player
	CutsceneManager.set_dialogue_resource(dialogue_resource)
	CutsceneManager.set_dialogue_cue(dialogue_cue)


#region Property Validation
## Gives the seen_variable property a dropdown of valid options.
## (nobody asked for this but I wanted to learn how to do it lol)
func _validate_property(property: Dictionary) -> void:
	if property.name == &"seen_variable":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(Util.get_save_data_variables())


func _assert_variables_are_valid() -> void:
	assert(seen_variable in Util.get_save_data_variables(),
		"'%s' is not a save data variable." % seen_variable)
#endregion
