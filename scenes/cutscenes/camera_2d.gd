extends Camera2D


@export var following_player: bool = true
var player: Player


func _ready() -> void:
	player = GameState.player


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if not player:
		player = GameState.player	# Try to assign the player but return early
		return
	if following_player:
		global_position = player.global_position
