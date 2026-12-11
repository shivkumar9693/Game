extends Control
## Circular minimap + expandable City Map [M] showing PG, Landmarks, Bazaar, and Street Fights.

const MINI_SIZE: float = 148.0

var is_expanded: bool = false
var city_title: String = "CITY MAP"
var map_extent: float = 85.0
var player_xz: Vector2 = Vector2.ZERO
var player_yaw: float = 0.0
var markers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_layout()


func update_state(pos_xz: Vector2, yaw: float, marker_list: Array[Dictionary], title_str: String) -> void:
	city_title = title_str
	markers = marker_list
	var moved: bool = player_xz.distance_squared_to(pos_xz) > 0.25
	var turned: bool = absf(angle_difference(player_yaw, yaw)) > 0.04
	if moved or turned or is_expanded:
		player_xz = pos_xz
		player_yaw = yaw
		queue_redraw()


func toggle_expanded() -> void:
	is_expanded = not is_expanded
	_apply_layout()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_M:
			toggle_expanded()
			get_viewport().set_input_as_handled()
		elif is_expanded and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			toggle_expanded()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			toggle_expanded()
			accept_event()
	elif event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			toggle_expanded()
			accept_event()


func _apply_layout() -> void:
	if is_expanded:
		set_anchors_preset(Control.PRESET_CENTER)
		var sz: float = 540.0
		offset_left = -sz * 0.5
		offset_top = -sz * 0.5 + 14.0
		offset_right = sz * 0.5
		offset_bottom = sz * 0.5 + 14.0
	else:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -MINI_SIZE - 18.0
		offset_top = 74.0
		offset_right = -18.0
		offset_bottom = 74.0 + MINI_SIZE


func _draw() -> void:
	if is_expanded:
		_draw_full()
	else:
		_draw_mini()


func _draw_mini() -> void:
	var c := Vector2(MINI_SIZE * 0.5, MINI_SIZE * 0.5)
	var r: float = MINI_SIZE * 0.5 - 3.0
	draw_circle(c, r + 2.0, Color(0.06, 0.07, 0.09, 0.85))
	draw_circle(c, r, Color(0.24, 0.22, 0.20, 0.92))

	# Crossroads hint
	var s: float = r / 36.0
	var center_off := c - player_xz * s
	if absf(center_off.x - c.x) < r:
		draw_line(Vector2(center_off.x, c.y - r * 0.8), Vector2(center_off.x, c.y + r * 0.8), Color(0.14, 0.15, 0.18, 0.9), 6.0)
	if absf(center_off.y - c.y) < r:
		draw_line(Vector2(c.x - r * 0.8, center_off.y), Vector2(c.x + r * 0.8, center_off.y), Color(0.14, 0.15, 0.18, 0.9), 6.0)

	for m: Dictionary in markers:
		var m_pos: Vector2 = m["pos"]
		var pt: Vector2 = c + (m_pos - player_xz) * s
		if pt.distance_to(c) > r - 6.0:
			pt = c + (pt - c).normalized() * (r - 7.0)
		draw_circle(pt, 5.0, m["color"])

	draw_arc(c, r, 0.0, TAU, 36, Color(1.0, 0.92, 0.76, 0.65), 2.2, true)
	_draw_arrow(c, -player_yaw - PI * 0.5, 8.0)
	draw_string(ThemeDB.fallback_font, Vector2(c.x - 36.0, MINI_SIZE - 10.0), "MAP [M]", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 11, Color(1.0, 0.96, 0.88, 0.9))


func _draw_full() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.11, 0.94))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.76, 0.34, 0.75), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(18.0, 28.0), city_title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 140.0, 18, Color(1.0, 0.95, 0.84, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 150.0, 26.0), "TAP / [M] CLOSE", HORIZONTAL_ALIGNMENT_RIGHT, 132.0, 12, Color(0.96, 0.76, 0.34, 1.0))

	var area := Rect2(26.0, 44.0, size.x - 52.0, size.y - 70.0)
	draw_rect(area, Color(0.72, 0.66, 0.56, 1.0))
	var center := area.get_center()
	var sc: float = minf(area.size.x, area.size.y) / (map_extent * 2.0)

	# Roads
	draw_rect(Rect2(center.x - 14.0, area.position.y, 28.0, area.size.y), Color(0.22, 0.23, 0.26, 1.0))
	draw_rect(Rect2(area.position.x, center.y - 14.0, area.size.x, 28.0), Color(0.22, 0.23, 0.26, 1.0))

	for m: Dictionary in markers:
		var m_pos: Vector2 = m["pos"]
		var pt: Vector2 = center + m_pos * sc
		var col: Color = m["color"]
		draw_circle(pt, 9.0, col)
		draw_string(ThemeDB.fallback_font, pt + Vector2(-60.0, -12.0), String(m["label"]), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 11, Color(0.06, 0.06, 0.08, 1.0))

	var p_pt: Vector2 = center + player_xz * sc
	_draw_arrow(p_pt, -player_yaw - PI * 0.5, 9.0)


func _draw_arrow(pos: Vector2, angle: float, r: float) -> void:
	var fwd := Vector2.from_angle(angle)
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([
		pos + fwd * (r * 1.35),
		pos - fwd * (r * 0.85) + side * (r * 0.85),
		pos - fwd * (r * 0.35),
		pos - fwd * (r * 0.85) - side * (r * 0.85),
	])
	draw_colored_polygon(pts, Color(0.98, 0.82, 0.22, 1.0))
