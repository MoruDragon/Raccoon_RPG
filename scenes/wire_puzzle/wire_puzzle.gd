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
@export var exit_button: Button

var _wire_tex: Texture2D
var _dragging_left_idx: int = -1
var _connections: Dictionary = {}      # left_idx (int) -> right_idx (int)
var _connection_lines: Dictionary = {} # left_idx (int) -> Line2D
var _finished: bool = false


func _ready() -> void:
	_wire_tex = build_wire_slice()
	_configure_line(active_wire)
	active_wire.clear_points()
	_assign_ids_from_arrays()

	for port in left_ports:
		port.gui_input.connect(_on_left_port_gui_input.bind(port))

	if exit_button != null:
		exit_button.pressed.connect(_on_exit_pressed)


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


func get_connections() -> Dictionary:
	return _connections.duplicate()


func load_connections(saved: Dictionary) -> void:
	_clear_all_connections()
	for raw_left in saved.keys():
		var left_idx: int = int(raw_left)
		var right_idx: int = int(saved[raw_left])
		if left_idx >= 0 and left_idx < left_ports.size() and right_idx >= 0 and right_idx < right_ports.size():
			_connections[left_idx] = right_idx
	_rebuild_lines_after_layout()


func _rebuild_lines_after_layout() -> void:
	if not is_inside_tree():
		await ready
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for left_idx in _connections.keys():
		_create_line_for_connection(left_idx, _connections[left_idx])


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
	if _dragging_left_idx != -1 and active_wire.get_point_count() >= 2:
		active_wire.set_point_position(1, get_local_mouse_position())


func _find_right_port_index_at(local_pos: Vector2) -> int:
	for i in range(right_ports.size()):
		var port: Control = right_ports[i]
		var rect := Rect2(port.get_global_rect().position - global_position, port.get_global_rect().size)
		if rect.has_point(local_pos):
			return i
	return -1


func _input(event: InputEvent) -> void:
	if _finished:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_exit_pressed()
		return

	if _dragging_left_idx != -1 and event is InputEventMouseButton:
		if not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var left_idx: int = _dragging_left_idx
			var drop_pos: Vector2 = get_local_mouse_position()
			_cancel_drag()
			var right_idx: int = _find_right_port_index_at(drop_pos)
			if right_idx != -1:
				_connect_ports(left_idx, right_idx)


func _on_left_port_gui_input(event: InputEvent, port: Control) -> void:
	if _finished:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var left_idx: int = left_ports.find(port)
		if left_idx == -1:
			return
		# Unplug the current wire from this left port so the player can reroute it.
		if _connections.has(left_idx):
			_disconnect_left(left_idx)
		_dragging_left_idx = left_idx
		active_wire.clear_points()
		active_wire.add_point(_get_port_center(port))
		active_wire.add_point(get_local_mouse_position())
		accept_event()


func _on_exit_pressed() -> void:
	if _finished:
		return
	_finished = true
	_cancel_drag()
	puzzle_finished.emit(_is_solved())


func _cancel_drag() -> void:
	_dragging_left_idx = -1
	active_wire.clear_points()


func _disconnect_left(left_idx: int) -> void:
	_connections.erase(left_idx)
	if _connection_lines.has(left_idx):
		var old_line: Line2D = _connection_lines[left_idx]
		if is_instance_valid(old_line):
			old_line.queue_free()
		_connection_lines.erase(left_idx)


func _clear_all_connections() -> void:
	for left_idx in _connection_lines.keys():
		var line: Line2D = _connection_lines[left_idx]
		if is_instance_valid(line):
			line.queue_free()
	_connection_lines.clear()
	_connections.clear()


func _connect_ports(left_idx: int, right_idx: int) -> void:
	# If another wire already uses this right port, unplug it first.
	for existing_left in _connections.keys():
		if _connections[existing_left] == right_idx:
			_disconnect_left(existing_left)
			break

	_connections[left_idx] = right_idx
	_create_line_for_connection(left_idx, right_idx)

	if _is_solved():
		_finished = true
		puzzle_completed.emit()
		puzzle_finished.emit(true)


func _create_line_for_connection(left_idx: int, right_idx: int) -> void:
	if _connection_lines.has(left_idx):
		var old_line: Line2D = _connection_lines[left_idx]
		if is_instance_valid(old_line):
			old_line.queue_free()

	var line := Line2D.new()
	_configure_line(line)
	line.add_point(_get_port_center(left_ports[left_idx]))
	line.add_point(_get_port_center(right_ports[right_idx]))
	completed_lines_parent.add_child(line)
	_connection_lines[left_idx] = line


func _is_solved() -> bool:
	if _connections.size() < left_ports.size():
		return false
	for left_idx in _connections.keys():
		var right_idx: int = _connections[left_idx]
		if left_ports[left_idx].wire_id != right_ports[right_idx].wire_id:
			return false
	return true


func _get_port_center(port: Control) -> Vector2:
	return port.get_global_rect().get_center() - global_position
