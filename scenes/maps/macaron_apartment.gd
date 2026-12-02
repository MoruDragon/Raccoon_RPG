extends Node2D

@onready var guide_pigeon: StaticBody2D = $"Guide Pigeon"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	guide_pigeon.flip_h()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
