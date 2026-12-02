extends Node2D
@onready var pigeon_king: StaticBody2D = $"Ysort/Pigeon King"
@onready var guard_1: StaticBody2D = $Ysort/Guard1
@onready var guard_3: StaticBody2D = $Ysort/Guard3
@onready var guard_5: StaticBody2D = $Ysort/Guard5
@onready var guard_7: StaticBody2D = $Ysort/Guard7


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pigeon_king.flip_h()
	guard_1.flip_h()
	guard_3.flip_h()
	guard_5.flip_h()
	guard_7.flip_h()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
