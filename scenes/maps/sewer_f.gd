extends Node2D

@export var background_music: AudioStream
@export var sewer_dialogue1 : DialogueResource = preload("res://dialogue/tunnel.dialogue")
func _ready() -> void:
	AudioManager.play_music(background_music)
	if GameState.save_data.seen_xiu_dad and not GameState.save_data.seen_wire:
		DialogueManager.show_dialogue_balloon(sewer_dialogue1, "after_xiu_dad")



func _on_animation_player_animation_started(anim_name: StringName):
	match anim_name:
		&"water_fall":
			$RiverFlow.play()
		&"water_gone":
			$RiverFlow.stop()
