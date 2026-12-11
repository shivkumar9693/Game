class_name GullyJoystick
extends Control
## On-screen virtual joystick supporting multi-touch and mouse drag testing.

signal direction_changed(direction: Vector2)

@export var max_radius: float = 68.0
@export var deadzone: float = 0.14
@export var knob_radius: float = 28.0

var output_vector: Vector2 = Vector2.ZERO

var _active_touch_id: int = -1
var _mouse_dragging: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _active_touch_id == -1:
			_active_touch_id = touch.index
			_update_knob(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _active_touch_id:
			_reset_knob()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _active_touch_id:
			_update_knob(drag.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_dragging = true
				_update_knob(mb.position)
			else:
				_mouse_dragging = false
				_reset_knob()
			accept_event()
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		_update_knob(mm.position)
		accept_event()


func _update_knob(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta

	var raw := delta / max_radius
	if raw.length() < deadzone:
		output_vector = Vector2.ZERO
	else:
		var scaled := (raw.length() - deadzone) / (1.0 - deadzone)
		output_vector = raw.normalized() * clampf(scaled, 0.0, 1.0)

	direction_changed.emit(output_vector)
	queue_redraw()


func _reset_knob() -> void:
	_active_touch_id = -1
	_mouse_dragging = false
	_knob_offset = Vector2.ZERO
	if output_vector != Vector2.ZERO:
		output_vector = Vector2.ZERO
		direction_changed.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	# Translucent tactical outer base ring
	draw_circle(center, max_radius + 4.0, Color(0.08, 0.09, 0.11, 0.28))
	draw_arc(center, max_radius + 4.0, 0.0, TAU, 36, Color(1.0, 0.96, 0.88, 0.42), 2.0, true)
	# Soft inner thumb pad
	var knob_pos := center + _knob_offset
	draw_circle(knob_pos, knob_radius + 2.0, Color(0.05, 0.06, 0.08, 0.35))
	draw_circle(knob_pos, knob_radius, Color(0.96, 0.72, 0.24, 0.72))
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 24, Color(1.0, 0.95, 0.82, 0.65), 1.5, true)
