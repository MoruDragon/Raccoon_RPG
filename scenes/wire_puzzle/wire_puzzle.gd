extends Control

signal puzzle_completed
signal puzzle_finished(completed: bool)

@export var wire_spritesheet: Texture2D
@export var wire_region: Rect2 = Rect2(19, 7, 11, 4)
@export var wire_width: float = 8.0
@export var left_ports: Array[Control] = []
@export var right_ports: Array[Control] = []
@export var active_wire: Line2D
@export var completed_lines_parent: Node2D

var _wire_tex: Texture2D
var _dragging_port: Control = null
var _connected_ids: Dictionary = {}
var _finished: bool = false


func _ready() -> void:
	_wire_tex = build_wire_slice()
	_configure_line(active_wire)
	active_wire.clear_points()
	_assign_ids_from_arrays()

	for port in left_ports:
		port.gui_input.connect(_on_left_port_gui_input.bind(port))


# Optional: call before or after add_child() to reuse one scene with different wire pairs.
# Example: [2, 0, 4, 3, 1] maps LeftPorts[0] -> RightPorts child 2, etc.
func set_right_port_order(order: Array[int]) -> void:
	var right_container: Node = get_node_or_null("RightPorts")
	if right_container == null or order.size() != left_ports.size():
		return
	var reordered: Array[Control] = []
	for idx in order:
		if idx >= 0 and idx < right_container.get_child_count():
			var child := right_container.get_child(idx) as Control
			if child != null:
				reordered.append(child)
	if reordered.size() == left_ports.size():
		right_ports = reordered
		_assign_ids_from_arrays()


func _assign_ids_from_arrays() -> void:
	for i in range(left_ports.size()):
		if left_ports[i] != null and "wire_id" in left_ports[i]:
			left_ports[i].wire_id = "p%d" % (i + 1)
	for i in range(right_ports.size()):
		if right_ports[i] != null and "wire_id" in right_ports[i]:
			right_ports[i].wire_id = "p%d" % (i + 1)


func build_wire_slice() -> Texture2D:
	if wire_spritesheet == null:
		return null
	var full_img: Image = wire_spritesheet.get_image()
	if full_img == null:
		return null
	var cropped_img: Image = full_img.get_region(Rect2i(wire_region))
	return ImageTexture.create_from_image(cropped_img)


func _configure_line(line: Line2D) -> void:
	if line == null:
		return
	line.closed = false
	line.width = wire_width
	line.default_color = Color.WHITE
	line.texture = _wire_tex
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if _dragging_port != null and active_wire.get_point_count() >= 2:
		active_wire.set_point_position(1, get_local_mouse_position())


func _find_right_port_at(local_pos: Vector2) -> Control:
	for port in right_ports:
		var rect := Rect2(port.get_global_rect().position - global_position, port.get_global_rect().size)
		if rect.has_point(local_pos):
			return port
	return null


func _input(event: InputEvent) -> void:
	if _finished:
		return

	if event.is_action_pressed("ui_cancel"):
		_finished = true
		_cancel_drag()
		get_viewport().set_input_as_handled()
		puzzle_finished.emit(false)
		return

	if _dragging_port != null and event is InputEventMouseButton:
		if not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var source_port: Control = _dragging_port
			var drop_pos: Vector2 = get_local_mouse_position()
			_cancel_drag()
			var target_port: Control = _find_right_port_at(drop_pos)
			if target_port != null and source_port.wire_id == target_port.wire_id and not _connected_ids.has(target_port.wire_id):
				_lock_connection(source_port, target_port)


func _on_left_port_gui_input(event: InputEvent, port: Control) -> void:
	if _finished or _connected_ids.has(port.wire_id):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_port = port
		active_wire.clear_points()
		active_wire.add_point(_get_port_center(port))
		active_wire.add_point(get_local_mouse_position())
		accept_event()


func _cancel_drag() -> void:
	_dragging_port = null
	active_wire.clear_points()


func _lock_connection(from_port: Control, to_port: Control) -> void:
	_connected_ids[from_port.wire_id] = true
	var line := Line2D.new()
	_configure_line(line)
	line.add_point(_get_port_center(from_port))
	line.add_point(_get_port_center(to_port))
	completed_lines_parent.add_child(line)

	if _connected_ids.size() >= left_ports.size():
		_finished = true
		puzzle_completed.emit()
		puzzle_finished.emit(true)


func _get_port_center(port: Control) -> Vector2:
	return port.get_global_rect().get_center() - global_position
