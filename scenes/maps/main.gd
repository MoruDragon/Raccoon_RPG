extends Node2D

@export var background_music: AudioStream
@export var wire_dialogue1 : DialogueResource = preload("res://dialogue/wire1.dialogue")
@export var tunnel_dialogue1 : DialogueResource = preload("res://dialogue/tunnel.dialogue")

func _ready() -> void:
	AudioManager.play_music(background_music)
	if GameState.save_data.seen_wire and not GameState.save_data.flew_up:
		DialogueManager.show_dialogue_balloon(wire_dialogue1, "wire_start")
	elif GameState.save_data.flew_down_from_apt:
		DialogueManager.show_dialogue_balloon(tunnel_dialogue1, "tunnel2")
