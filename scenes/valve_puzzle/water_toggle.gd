extends StaticBody2D

@onready var water_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	water_sprite.play()

	#removes water when puzzle is solved
	ValvePuzzleManager.puzzle_solved.connect(_on_puzzle_solved)

func _on_puzzle_solved() -> void:
	collision_shape.set_deferred("disabled", true)
	set_collision_layer_value(1, true)
	set_collision_mask_value(1, true)
