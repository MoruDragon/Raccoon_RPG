extends AnimatedSprite2D

@export var barrier_collision: CollisionShape2D

func _ready() -> void:
	play()
	ValvePuzzleManager.puzzle_solved.connect(_on_puzzle_solved)

func _on_puzzle_solved() -> void:
	#visible = false
	
	if barrier_collision:
		barrier_collision.set_deferred("disabled", true)
