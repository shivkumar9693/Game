class_name PlayerInput
extends Node
## Aggregates desktop (WASD + mouse) and mobile (virtual joystick + buttons) input.

signal attack_requested
signal pickup_requested

var move_vector: Vector2 = Vector2.ZERO
var aim_direction: Vector2 = Vector2.RIGHT
var is_sprinting: bool = false

var ui_blocked: bool = false

var _touch_move: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false
var _last_facing: Vector2 = Vector2.RIGHT
var _using_touch: bool = false


func _ready() -> void:
	_ensure_input_actions()


func _process(_delta: float) -> void:
	if ui_blocked:
		move_vector = Vector2.ZERO
		is_sprinting = false
		return

	var kb_move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb_move.length_squared() > 0.01:
		_using_touch = false
		move_vector = kb_move.normalized()
	elif _touch_move.length_squared() > 0.01:
		_using_touch = true
		move_vector = _touch_move.limit_length(1.0)
	else:
		move_vector = Vector2.ZERO

	is_sprinting = Input.is_action_pressed("sprint") or _touch_sprint

	if _using_touch:
		if move_vector.length_squared() > 0.01:
			_last_facing = move_vector.normalized()
		aim_direction = _last_facing
	else:
		var parent_node := get_parent() as Node2D
		if parent_node != null:
			var mouse_world := parent_node.get_global_mouse_position()
			var to_mouse := mouse_world - parent_node.global_position
			if to_mouse.length_squared() > 4.0:
				_last_facing = to_mouse.normalized()
		aim_direction = _last_facing


func _unhandled_input(event: InputEvent) -> void:
	if ui_blocked:
		return
	if event.is_action_pressed("attack"):
		_using_touch = false
		attack_requested.emit()
	elif event.is_action_pressed("pickup"):
		_using_touch = false
		pickup_requested.emit()


func set_touch_move(dir: Vector2) -> void:
	_touch_move = dir
	if dir.length_squared() > 0.01:
		_using_touch = true


func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active
	if active:
		_using_touch = true


func trigger_touch_attack() -> void:
	_using_touch = true
	attack_requested.emit()


func trigger_touch_pickup() -> void:
	_using_touch = true
	pickup_requested.emit()


func _ensure_input_actions() -> void:
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("sprint", [KEY_SHIFT])
	_add_key_action("pickup", [KEY_E, KEY_F])
	_add_key_action("attack", [KEY_SPACE])
	_add_mouse_action("attack", MOUSE_BUTTON_LEFT)


func _add_key_action(action_name: StringName, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key_code
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)


func _add_mouse_action(action_name: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)
