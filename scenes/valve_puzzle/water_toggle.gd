extends StaticBody2D

@onready var water_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	water_sprite.play()
	
	# sets up puzzle when the puzzle is started by manager
	ValvePuzzleManager.puzzle_started.connect(_on_puzzle_started)
	
	#removes water when puzzle is solved
	ValvePuzzleManager.puzzle_solved.connect(_on_puzzle_solved)

func _on_puzzle_solved() -> void:
	visible = false
	collision_shape.set_deferred("disabled", true)
	set_collision_layer_value(1, true)
	set_collision_mask_value(1, true)
	process_mode = Node.PROCESS_MODE_DISABLED

func _on_puzzle_started() -> void:
	visible = true
	collision_shape.set_deferred("disabled", false)
