extends Control

signal puzzle_completed
signal puzzle_finished(completed: bool)

@export var wire_spritesheet: Texture2D
@export var wire_region: Rect2 = Rect2(19, 7, 11, 4)
@export var wire_width: float = 8.0
@export var default_wire_head_texture: Texture2D
@export var wire_head_scale: Vector2 = Vector2.ONE
@export var wire_head_slide_offset: float = 0.0
@export var rotate_dragging_head: bool = true
@export var rotate_connected_head: bool = false
@export var origin_lead_out: float = 28.0
@export var connection_lead_in: float = 28.0
@export var curve_droop: float = 18.0
@export var curve_segments: int = 16
@export var left_ports: Array[Control] = []
@export var right_ports: Array[Control] = []
@export var active_wire: Line2D
@export var completed_lines_parent: Node2D
@export var exit_button: Button
@export var puzzle_open_sfx: AudioStream
@export var wire_attach_sfx: AudioStream

var _wire_tex: Texture2D
var _active_wire_head: Sprite2D
var _dragging_left_idx: int = -1
var _dragging_prev_right_idx: int = -1
var _connections: Dictionary = {}      # left_idx (int) -> right_idx (int)
var _connection_lines: Dictionary = {} # left_idx (int) -> Line2D
var _connection_heads: Dictionary = {} # left_idx (int) -> Sprite2D
var _idle_lines: Dictionary = {}       # left_idx (int) -> Line2D
var _idle_heads: Dictionary = {}       # left_idx (int) -> Sprite2D
var _rebuild_queued: bool = false
var _finished: bool = false


func _ready() -> void:
	_wire_tex = build_wire_slice()
	_configure_line(active_wire)
	active_wire.clear_points()
	_assign_ids_from_arrays()

	_active_wire_head = _make_head_sprite(default_wire_head_texture)
	_active_wire_head.visible = false
	active_wire.add_child(_active_wire_head)

	for port in left_ports:
		port.gui_input.connect(_on_left_port_gui_input.bind(port))

	if exit_button != null:
		exit_button.pressed.connect(_on_exit_pressed)

	_request_rebuild_wires()
	AudioManager.play_sfx(puzzle_open_sfx)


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
		_update_indicator_lights()


func get_connections() -> Dictionary:
	return _connections.duplicate()


func load_connections(saved: Dictionary) -> void:
	_connections.clear()
	for raw_left in saved.keys():
		var left_idx: int = int(raw_left)
		var right_idx: int = int(saved[raw_left])
		if left_idx >= 0 and left_idx < left_ports.size() and right_idx >= 0 and right_idx < right_ports.size():
			_connections[left_idx] = right_idx
	_request_rebuild_wires()


func _request_rebuild_wires() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild_wires_after_layout.call_deferred()


func _rebuild_wires_after_layout() -> void:
	if not is_inside_tree():
		await ready
	await get_tree().process_frame
	_rebuild_queued = false
	if not is_inside_tree():
		return

	_clear_wire_visuals()
	for left_idx in range(left_ports.size()):
		if left_idx == _dragging_left_idx:
			continue
		if _connections.has(left_idx):
			_create_line_for_connection(left_idx, _connections[left_idx])
		else:
			_create_idle_wire(left_idx)
	_update_indicator_lights()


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
	line.joint_mode = Line2D.LINE_JOINT_ROUND


func _make_head_sprite(tex: Texture2D) -> Sprite2D:
	var head := Sprite2D.new()
	head.texture = tex
	head.scale = wire_head_scale
	head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return head


func _get_head_texture(left_idx: int) -> Texture2D:
	if left_idx >= 0 and left_idx < left_ports.size():
		var port: Control = left_ports[left_idx]
		if "wire_head_texture" in port and port.wire_head_texture != null:
			return port.wire_head_texture
	return default_wire_head_texture


func _build_wire_points(start_pos: Vector2, end_pos: Vector2, straighten_end: bool = false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var lead_pos: Vector2 = start_pos + Vector2(origin_lead_out, 0.0)
	var curve_end: Vector2 = end_pos
	if straighten_end and connection_lead_in > 0.0:
		curve_end = end_pos - Vector2(connection_lead_in, 0.0)
		pts.append(end_pos)

	var dist: float = lead_pos.distance_to(curve_end)
	var handle_len: float = clampf(dist * 0.35, 16.0, 120.0)
	var sag: float = curve_droop * clampf(dist / 250.0, 0.0, 1.5)
	var ctrl_1: Vector2 = lead_pos + Vector2(handle_len, 0.0)
	var ctrl_2: Vector2 = (
		curve_end - Vector2(handle_len, 0.0)
		if straighten_end
		else lead_pos.lerp(curve_end, 0.65) + Vector2(0.0, sag)
	)

	var steps: int = maxi(curve_segments, 2)
	for i in range(steps + 1):
		var t: float = 1.0 - (float(i) / float(steps))
		var p: Vector2 = lead_pos.bezier_interpolate(ctrl_1, ctrl_2, curve_end, t)
		if straighten_end:
			var droop_weight: float = 16.0 * t * t * (1.0 - t) * (1.0 - t)
			p.y += sag * droop_weight
		pts.append(p)

	if origin_lead_out > 0.0:
		pts.append(start_pos)
	return pts


func _update_head_transform(head: Sprite2D, points: PackedVector2Array, rotate_head: bool) -> void:
	if head == null or points.size() < 2:
		return
	var angle: float = 0.0
	if rotate_head:
		var tangent: Vector2 = points[0] - points[1]
		if tangent.length_squared() > 0.001:
			angle = tangent.angle()
	head.rotation = angle
	head.position = points[0] + Vector2.from_angle(angle) * wire_head_slide_offset


func _process(_delta: float) -> void:
	if _dragging_left_idx != -1:
		var start_pos: Vector2 = _get_port_center(left_ports[_dragging_left_idx])
		var end_pos: Vector2 = get_local_mouse_position()
		var pts: PackedVector2Array = _build_wire_points(start_pos, end_pos, false)
		active_wire.points = pts
		_update_head_transform(_active_wire_head, pts, rotate_dragging_head)


func _find_right_port_index_at(local_pos: Vector2) -> int:
	for i in range(right_ports.size()):
		var port: Control = right_ports[i]
		var rect := Rect2(port.get_global_rect().position - global_position, port.get_global_rect().size)
		if rect.has_point(local_pos):
			return i
	return -1


func _find_wire_head_at(local_pos: Vector2) -> int:
	# Check connected wire heads and occupied right ports first.
	var connected_keys: Array = _connections.keys()
	connected_keys.reverse()
	for left_idx in connected_keys:
		if _connection_heads.has(left_idx):
			var head: Sprite2D = _connection_heads[left_idx]
			if is_instance_valid(head) and head.texture != null:
				if head.get_rect().has_point(head.get_local_mouse_position()):
					return left_idx
		var right_idx: int = _connections[left_idx]
		var port: Control = right_ports[right_idx]
		var rect := Rect2(port.get_global_rect().position - global_position, port.get_global_rect().size)
		if rect.has_point(local_pos):
			return left_idx

	# Check idle wire heads sticking out from the left ports.
	var idle_keys: Array = _idle_heads.keys()
	idle_keys.reverse()
	for left_idx in idle_keys:
		var head: Sprite2D = _idle_heads[left_idx]
		if is_instance_valid(head) and head.texture != null:
			if head.get_rect().has_point(head.get_local_mouse_position()):
				return left_idx

	return -1


func _input(event: InputEvent) -> void:
	if _finished:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_exit_pressed()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _dragging_left_idx == -1:
			var grabbed_left_idx: int = _find_wire_head_at(get_local_mouse_position())
			if grabbed_left_idx != -1:
				_start_drag(grabbed_left_idx)
				get_viewport().set_input_as_handled()
				return

		if not event.pressed and _dragging_left_idx != -1:
			var left_idx: int = _dragging_left_idx
			var prev_right_idx: int = _dragging_prev_right_idx
			var drop_pos: Vector2 = get_local_mouse_position()
			_cancel_drag()
			var right_idx: int = _find_right_port_index_at(drop_pos)
			if right_idx != -1:
				_connect_ports(left_idx, right_idx, prev_right_idx)
			else:
				_create_idle_wire(left_idx)


func _on_left_port_gui_input(event: InputEvent, port: Control) -> void:
	if _finished or _dragging_left_idx != -1:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var left_idx: int = left_ports.find(port)
		if left_idx == -1:
			return
		_start_drag(left_idx)
		accept_event()


func _start_drag(left_idx: int) -> void:
	_dragging_left_idx = left_idx
	_dragging_prev_right_idx = _connections.get(left_idx, -1)
	_remove_idle_wire(left_idx)
	if _connections.has(left_idx):
		_disconnect_left(left_idx, false)

	var start_pos: Vector2 = _get_port_center(left_ports[left_idx])
	var end_pos: Vector2 = get_local_mouse_position()
	var pts: PackedVector2Array = _build_wire_points(start_pos, end_pos, false)
	active_wire.points = pts

	_active_wire_head.texture = _get_head_texture(left_idx)
	_active_wire_head.visible = _active_wire_head.texture != null
	_update_head_transform(_active_wire_head, pts, rotate_dragging_head)


func _on_exit_pressed() -> void:
	if _finished:
		return
	_finished = true
	_cancel_drag()
	AudioManager.play_sfx(puzzle_open_sfx)
	puzzle_finished.emit(_is_solved())


func _cancel_drag() -> void:
	_dragging_left_idx = -1
	_dragging_prev_right_idx = -1
	active_wire.clear_points()
	if _active_wire_head != null:
		_active_wire_head.visible = false


func _create_idle_wire(left_idx: int) -> void:
	_remove_idle_wire(left_idx)
	if left_idx < 0 or left_idx >= left_ports.size():
		return

	var start_pos: Vector2 = _get_port_center(left_ports[left_idx])
	var end_pos: Vector2 = start_pos + Vector2(origin_lead_out, 0.0)
	var pts := PackedVector2Array([end_pos, start_pos])

	var line := Line2D.new()
	_configure_line(line)
	line.points = pts

	var head_tex: Texture2D = _get_head_texture(left_idx)
	if head_tex != null:
		var head: Sprite2D = _make_head_sprite(head_tex)
		_update_head_transform(head, pts, false)
		line.add_child(head)
		_idle_heads[left_idx] = head

	completed_lines_parent.add_child(line)
	_idle_lines[left_idx] = line


func _remove_idle_wire(left_idx: int) -> void:
	_idle_heads.erase(left_idx)
	if _idle_lines.has(left_idx):
		var old_line: Line2D = _idle_lines[left_idx]
		if is_instance_valid(old_line):
			old_line.queue_free()
		_idle_lines.erase(left_idx)


func _disconnect_left(left_idx: int, spawn_idle: bool = true) -> void:
	_connections.erase(left_idx)
	_connection_heads.erase(left_idx)
	if _connection_lines.has(left_idx):
		var old_line: Line2D = _connection_lines[left_idx]
		if is_instance_valid(old_line):
			old_line.queue_free()
		_connection_lines.erase(left_idx)
	if spawn_idle:
		_create_idle_wire(left_idx)
	_update_indicator_lights()


func _clear_wire_visuals() -> void:
	for line in _connection_lines.values():
		if is_instance_valid(line):
			line.queue_free()
	for line in _idle_lines.values():
		if is_instance_valid(line):
			line.queue_free()
	_connection_lines.clear()
	_connection_heads.clear()
	_idle_lines.clear()
	_idle_heads.clear()


func _connect_ports(left_idx: int, right_idx: int, swap_target_right_idx: int = -1) -> void:
	var displaced_left_idx: int = -1
	for existing_left in _connections.keys():
		if _connections[existing_left] == right_idx:
			displaced_left_idx = existing_left
			break

	if displaced_left_idx != -1:
		if swap_target_right_idx != -1 and swap_target_right_idx != right_idx:
			_disconnect_left(displaced_left_idx, false)
			_connections[displaced_left_idx] = swap_target_right_idx
			_create_line_for_connection(displaced_left_idx, swap_target_right_idx)
		else:
			_disconnect_left(displaced_left_idx, true)

	_remove_idle_wire(left_idx)
	_connections[left_idx] = right_idx
	_create_line_for_connection(left_idx, right_idx)
	_update_indicator_lights()
	AudioManager.play_sfx(wire_attach_sfx)

	if _is_solved():
		_finished = true
		puzzle_completed.emit()
		await get_tree().create_timer(0.4).timeout
		AudioManager.play_sfx(puzzle_open_sfx)
		puzzle_finished.emit(true)


func _create_line_for_connection(left_idx: int, right_idx: int) -> void:
	_remove_idle_wire(left_idx)
	if _connection_lines.has(left_idx):
		var old_line: Line2D = _connection_lines[left_idx]
		if is_instance_valid(old_line):
			old_line.queue_free()
	_connection_heads.erase(left_idx)

	var start_pos: Vector2 = _get_port_center(left_ports[left_idx])
	var end_pos: Vector2 = _get_port_center(right_ports[right_idx])
	var pts: PackedVector2Array = _build_wire_points(start_pos, end_pos, true)

	var line := Line2D.new()
	_configure_line(line)
	line.points = pts

	var head_tex: Texture2D = _get_head_texture(left_idx)
	if head_tex != null:
		var head: Sprite2D = _make_head_sprite(head_tex)
		_update_head_transform(head, pts, rotate_connected_head)
		line.add_child(head)
		_connection_heads[left_idx] = head

	completed_lines_parent.add_child(line)
	_connection_lines[left_idx] = line


func _update_indicator_lights() -> void:
	for port in right_ports:
		if port != null and port.has_method("set_light"):
			port.set_light(false)

	for left_idx in _connections.keys():
		var right_idx: int = _connections[left_idx]
		if left_ports[left_idx].wire_id == right_ports[right_idx].wire_id:
			if right_ports[right_idx].has_method("set_light"):
				right_ports[right_idx].set_light(true)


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
