extends Node2D

@export var background_music: AudioStream
@export var sewer_dialogue1 : DialogueResource = preload("res://dialogue/tunnel.dialogue")

func _ready() -> void:
	AudioManager.play_music(background_music)
	if GameState.save_data.seen_xiu_dad and GameState.save_data.entered_sewer_tunnel2b:
		DialogueManager.show_dialogue_balloon(sewer_dialogue1, "tunnel2_b")
