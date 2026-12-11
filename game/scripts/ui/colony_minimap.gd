class_name ColonyMinimap
extends Control
## Circular radar minimap that expands into a full Railway Colony overview on tap or [M].

const ColonyData := preload("res://scripts/map/railway_colony_data.gd")

const MINI_SIZE: float = 148.0
const MINI_RADAR_WORLD_RADIUS: float = 7200.0
const FULL_PADDING: float = 28.0

var is_expanded: bool = false

var _player_pos: Vector2 = ColonyData.SPAWN_POINT
var _player_angle: float = 0.0
var _circle_poly: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_circle_poly(MINI_SIZE * 0.5 - 3.0)
	_apply_layout()


func update_player(world_pos: Vector2, aim_dir: Vector2) -> void:
	var new_angle: float = aim_dir.angle() if aim_dir.length_squared() > 0.001 else _player_angle
	var moved: bool = _player_pos.distance_squared_to(world_pos) > 36.0
	var turned: bool = absf(angle_difference(_player_angle, new_angle)) > 0.03
	if not moved and not turned:
		return
	_player_pos = world_pos
	_player_angle = new_angle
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
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if is_expanded or _is_inside_mini_circle(t.position):
				toggle_expanded()
				accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if is_expanded or _is_inside_mini_circle(mb.position):
				toggle_expanded()
				accept_event()


func _is_inside_mini_circle(local_pos: Vector2) -> bool:
	var c := Vector2(MINI_SIZE * 0.5, MINI_SIZE * 0.5)
	return local_pos.distance_to(c) <= MINI_SIZE * 0.5


func _apply_layout() -> void:
	if is_expanded:
		set_anchors_preset(Control.PRESET_CENTER)
		var full_size: float = 560.0
		offset_left = -full_size * 0.5
		offset_top = -full_size * 0.5 + 16.0
		offset_right = full_size * 0.5
		offset_bottom = full_size * 0.5 + 16.0
	else:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -MINI_SIZE - 18.0
		offset_top = 74.0
		offset_right = -18.0
		offset_bottom = 74.0 + MINI_SIZE


func _build_circle_poly(radius: float) -> void:
	_circle_poly.clear()
	var center := Vector2(MINI_SIZE * 0.5, MINI_SIZE * 0.5)
	var steps: int = 32
	for i in range(steps):
		var ang: float = (float(i) / float(steps)) * TAU
		_circle_poly.append(center + Vector2.from_angle(ang) * radius)


func _draw() -> void:
	if is_expanded:
		_draw_expanded_map()
	else:
		_draw_circular_minimap()


func _draw_circular_minimap() -> void:
	var center := Vector2(MINI_SIZE * 0.5, MINI_SIZE * 0.5)
	var radius: float = MINI_SIZE * 0.5 - 3.0
	var world_to_mini: float = radius / MINI_RADAR_WORLD_RADIUS

	# Dark radar backdrop
	draw_circle(center, radius + 2.0, Color(0.06, 0.07, 0.09, 0.82))
	draw_circle(center, radius, Color(0.24, 0.22, 0.19, 0.92))

	# Helper closure-like local transforms for world rects -> clipped circle polygons
	var to_mini := func(world_pt: Vector2) -> Vector2:
		return center + (world_pt - _player_pos) * world_to_mini

	# Park
	_draw_clipped_world_rect(ColonyData.PARK_RECT, to_mini, Color(0.32, 0.58, 0.28, 0.95))
	# Market
	_draw_clipped_world_rect(ColonyData.MARKET_RECT, to_mini, Color(0.80, 0.54, 0.30, 0.95))
	# Main roads
	var rw: float = ColonyData.MAIN_ROAD_WIDTH
	for r_coord: float in ColonyData.MAIN_ROADS:
		_draw_clipped_world_rect(Rect2(r_coord - rw * 0.5, 0.0, rw, ColonyData.MAP_SIZE), to_mini, Color(0.16, 0.17, 0.20, 0.95))
		_draw_clipped_world_rect(Rect2(0.0, r_coord - rw * 0.5, ColonyData.MAP_SIZE, rw), to_mini, Color(0.16, 0.17, 0.20, 0.95))
	# Railway track & station
	_draw_clipped_world_rect(ColonyData.RAILWAY_RECT, to_mini, Color(0.54, 0.42, 0.34, 0.95))
	_draw_clipped_world_rect(ColonyData.STATION_RECT, to_mini, Color(0.95, 0.74, 0.12, 0.95))

	# Central Chowk dot
	var chowk_pt: Vector2 = to_mini.call(ColonyData.SPAWN_POINT)
	if chowk_pt.distance_to(center) < radius - 4.0:
		draw_circle(chowk_pt, 5.0, Color(0.96, 0.66, 0.20, 0.95))

	# Outer radar ring & North badge
	draw_arc(center, radius, 0.0, TAU, 40, Color(1.0, 0.92, 0.76, 0.65), 2.5, true)
	draw_circle(center + Vector2(0.0, -radius + 2.0), 10.0, Color(0.10, 0.11, 0.14, 0.95))
	draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-12.0, -radius + 7.0),
		"N",
		HORIZONTAL_ALIGNMENT_CENTER,
		24.0,
		12,
		Color(0.98, 0.76, 0.22, 1.0)
	)

	# Player directional arrow at center
	_draw_player_arrow(center, _player_angle, 9.0)

	# Subtle open hint at bottom of circle
	draw_string(
		ThemeDB.fallback_font,
		Vector2(center.x - 36.0, MINI_SIZE - 10.0),
		"MAP [M]",
		HORIZONTAL_ALIGNMENT_CENTER,
		72.0,
		11,
		Color(1.0, 0.96, 0.88, 0.88)
	)


func _draw_clipped_world_rect(world_rect: Rect2, to_mini: Callable, col: Color) -> void:
	var p0: Vector2 = to_mini.call(world_rect.position)
	var p1: Vector2 = to_mini.call(Vector2(world_rect.end.x, world_rect.position.y))
	var p2: Vector2 = to_mini.call(world_rect.end)
	var p3: Vector2 = to_mini.call(Vector2(world_rect.position.x, world_rect.end.y))
	var poly := PackedVector2Array([p0, p1, p2, p3])
	var clipped := Geometry2D.intersect_polygons(poly, _circle_poly)
	for piece: PackedVector2Array in clipped:
		if piece.size() >= 3:
			draw_colored_polygon(piece, col)


func _draw_expanded_map() -> void:
	var w: float = size.x
	var h: float = size.y
	# Backdrop card
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.11, 0.93))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.76, 0.34, 0.7), false, 2.0)

	# Title & close hint
	draw_string(
		ThemeDB.fallback_font,
		Vector2(18.0, 28.0),
		"RAILWAY COLONY MAP",
		HORIZONTAL_ALIGNMENT_LEFT,
		w - 120.0,
		18,
		Color(0.99, 0.94, 0.82, 1.0)
	)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(w - 150.0, 26.0),
		"TAP / [M] CLOSE",
		HORIZONTAL_ALIGNMENT_RIGHT,
		132.0,
		13,
		Color(0.96, 0.76, 0.34, 0.95)
	)

	var map_area := Rect2(FULL_PADDING, 44.0, w - FULL_PADDING * 2.0, h - FULL_PADDING - 52.0)
	var scale_f: float = minf(map_area.size.x, map_area.size.y) / ColonyData.MAP_SIZE
	var origin := map_area.position + (map_area.size - Vector2(ColonyData.MAP_SIZE, ColonyData.MAP_SIZE) * scale_f) * 0.5

	# Map base
	draw_rect(Rect2(origin, Vector2(ColonyData.MAP_SIZE, ColonyData.MAP_SIZE) * scale_f), Color(0.75, 0.68, 0.55, 1.0))

	# Park & Market
	var park_r := Rect2(origin + ColonyData.PARK_RECT.position * scale_f, ColonyData.PARK_RECT.size * scale_f)
	draw_rect(park_r, Color(0.34, 0.58, 0.28, 1.0))

	var mkt_r := Rect2(origin + ColonyData.MARKET_RECT.position * scale_f, ColonyData.MARKET_RECT.size * scale_f)
	draw_rect(mkt_r, Color(0.78, 0.52, 0.30, 1.0))

	# Main roads
	var rw: float = ColonyData.MAIN_ROAD_WIDTH * scale_f
	for r_coord: float in ColonyData.MAIN_ROADS:
		var rx: float = origin.x + r_coord * scale_f - rw * 0.5
		var ry: float = origin.y + r_coord * scale_f - rw * 0.5
		draw_rect(Rect2(rx, origin.y, rw, ColonyData.MAP_SIZE * scale_f), Color(0.22, 0.23, 0.26, 1.0))
		draw_rect(Rect2(origin.x, ry, ColonyData.MAP_SIZE * scale_f, rw), Color(0.22, 0.23, 0.26, 1.0))

	# Railway track & station
	var rail_r := Rect2(origin + ColonyData.RAILWAY_RECT.position * scale_f, ColonyData.RAILWAY_RECT.size * scale_f)
	draw_rect(rail_r, Color(0.42, 0.36, 0.32, 1.0))
	draw_line(
		Vector2(rail_r.position.x, rail_r.get_center().y),
		Vector2(rail_r.end.x, rail_r.get_center().y),
		Color(0.85, 0.87, 0.90, 0.9),
		2.0
	)
	var st_r := Rect2(origin + ColonyData.STATION_RECT.position * scale_f, ColonyData.STATION_RECT.size * scale_f)
	draw_rect(st_r, Color(0.96, 0.74, 0.10, 1.0))

	# Central Chowk marker
	var chowk_p := origin + ColonyData.SPAWN_POINT * scale_f
	draw_circle(chowk_p, 9.0, Color(0.95, 0.58, 0.14, 1.0))

	# Landmark Labels
	_draw_map_tag(Vector2(origin.x + ColonyData.MAP_SIZE * scale_f * 0.5, rail_r.position.y - 6.0), "RAILWAY HALT & TRACK", Color(1.0, 0.88, 0.44))
	_draw_map_tag(mkt_r.get_center() + Vector2(0.0, 4.0), "SABZI BAZAAR", Color(1.0, 0.97, 0.90))
	_draw_map_tag(park_r.get_center() + Vector2(0.0, 4.0), "COLONY PARK", Color(0.94, 1.0, 0.92))
	_draw_map_tag(chowk_p + Vector2(0.0, 22.0), "CENTRAL CHOWK", Color(1.0, 0.96, 0.84))

	# Live player position & facing arrow
	var p_map := origin + _player_pos * scale_f
	draw_circle(p_map, 11.0, Color(1.0, 0.95, 0.80, 0.28))
	_draw_player_arrow(p_map, _player_angle, 8.5)


func _draw_map_tag(center_pos: Vector2, text_str: String, col: Color) -> void:
	draw_string(
		ThemeDB.fallback_font,
		center_pos + Vector2(-74.0, 1.0),
		text_str,
		HORIZONTAL_ALIGNMENT_CENTER,
		148.0,
		12,
		Color(0.05, 0.05, 0.07, 0.85)
	)
	draw_string(
		ThemeDB.fallback_font,
		center_pos + Vector2(-75.0, 0.0),
		text_str,
		HORIZONTAL_ALIGNMENT_CENTER,
		150.0,
		12,
		col
	)


func _draw_player_arrow(pos: Vector2, angle: float, size_r: float) -> void:
	var fwd := Vector2.from_angle(angle)
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([
		pos + fwd * (size_r * 1.35),
		pos - fwd * (size_r * 0.85) + side * (size_r * 0.85),
		pos - fwd * (size_r * 0.35),
		pos - fwd * (size_r * 0.85) - side * (size_r * 0.85),
	])
	draw_colored_polygon(pts, Color(0.98, 0.82, 0.22, 1.0))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.08, 0.09, 0.12, 1.0), 1.6, true)
