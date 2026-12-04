extends Node2D

@export var background_music: AudioStream

func _ready() -> void:
	AudioManager.play_music(background_music)


func _on_animation_player_animation_started(anim_name: StringName):
	match anim_name:
		&"water_fall":
			$RiverFlow.play()
		&"water_gone":
			$RiverFlow.stop()
