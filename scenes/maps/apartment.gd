extends Node2D

@onready var p_1: StaticBody2D = $Birds/P1
@onready var p_2: StaticBody2D = $Birds/P2
@onready var p_3: StaticBody2D = $Birds/P3
@onready var p_4: StaticBody2D = $Birds/P4
@onready var p_5: StaticBody2D = $Birds/P5
@onready var p_6: StaticBody2D = $Birds/P6
@onready var p_7: StaticBody2D = $Birds/P7


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	p_2.flip_h()
	p_5.flip_h()
	p_6.flip_h()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
