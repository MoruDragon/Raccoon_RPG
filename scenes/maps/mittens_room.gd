extends Node2D
@onready var xiu: StaticBody2D = $Npcs/Xiu
@onready var mittens: StaticBody2D = $Npcs/Mittens
@onready var npc_pigeon: StaticBody2D = $"Npcs/Npc Pigeon"
@onready var xius_dad: StaticBody2D = $"Npcs/Xius Dad"

@export var background_music: AudioStream

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	xiu.flip_h()
	npc_pigeon.flip_h()
	xius_dad.flip_h()
	AudioManager.play_music(background_music, -10.0)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
