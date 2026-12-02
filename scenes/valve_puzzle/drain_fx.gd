extends Node2D

@export var clean_drain_sprite: AnimatedSprite2D
@export var rat_drain_sprite: AnimatedSprite2D

@export var active_anim: String = "active"
@export var idle_anim: String = "idle"


func _ready() -> void:
	ValvePuzzleManager.flow_updated.connect(_on_flow_updated)
	_on_flow_updated(ValvePuzzleManager.get_reached_nodes())


func _on_flow_updated(reached: Array[String]) -> void:
	_update_sprite(clean_drain_sprite, reached.has("CleanDrain"))
	_update_sprite(rat_drain_sprite, reached.has("RatDrain"))


func _update_sprite(sprite: AnimatedSprite2D, active: bool) -> void:
	if sprite == null:
		return

	if active:
		sprite.visible = true
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(active_anim):
			sprite.play(active_anim)
	else:
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(idle_anim):
			sprite.play(idle_anim)
		else:
			sprite.stop()
			sprite.visible = false
