extends Camera2D

@export var player: Player
@export var following_player: bool = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if following_player:
		global_position = player.global_position
