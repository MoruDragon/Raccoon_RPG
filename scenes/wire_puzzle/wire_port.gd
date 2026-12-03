extends Control

@export var wire_id: String = ""
@export var is_right_side: bool = false

@export var indicator_light: TextureRect
@export var light_off_texture: Texture2D
@export var light_on_texture: Texture2D

func _ready() -> void:
	if is_right_side:
		set_light(false)

func set_light(is_lit: bool) -> void:
	if indicator_light == null:
		return
	if is_lit and light_on_texture != null:
		indicator_light.texture = light_on_texture
	elif not is_lit and light_off_texture != null:
		indicator_light.texture = light_off_texture
