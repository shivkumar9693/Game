class_name GroundChunk
extends Node2D
## Draws one frustum-culled 5400x5400 ground chunk with realistic Indian street details.

const ColonyData := preload("res://scripts/map/railway_colony_data.gd")

var chunk_rect: Rect2 = Rect2()


func setup(rect: Rect2) -> void:
	chunk_rect = rect
	position = rect.position
	queue_redraw()


func _draw() -> void:
	var local_size: Vector2 = chunk_rect.size
	# Dusty Indian colony earth & weathered gravel base
	draw_rect(Rect2(Vector2.ZERO, local_size), Color(0.78, 0.71, 0.58, 1.0))

	# Subtle interlocking concrete courtyard paving inside residential blocks
	var courtyard := Rect2(Vector2(360.0, 360.0), local_size - Vector2(720.0, 720.0))
	draw_rect(courtyard, Color(0.73, 0.68, 0.59, 1.0))
	_draw_paver_seams(courtyard, 240.0, Color(0.58, 0.52, 0.44, 0.25))

	# Subtle sunlit soil variation patches (deterministic per chunk)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(chunk_rect.position.x * 7.0 + chunk_rect.position.y * 13.0) + 99
	for _i in range(18):
		var p_pos := Vector2(rng.randf_range(300.0, local_size.x - 300.0), rng.randf_range(300.0, local_size.y - 300.0))
		var p_rad := rng.randf_range(110.0, 260.0)
		draw_circle(p_pos, p_rad, Color(0.68, 0.60, 0.48, 0.24))

	# Inner colony concrete gullies (lanes)
	var mid: float = local_size.x * 0.5
	var lane_w: float = ColonyData.LANE_WIDTH
	_draw_road_strip(Rect2(0.0, mid - lane_w * 0.5, local_size.x, lane_w), true, false)
	_draw_road_strip(Rect2(mid - lane_w * 0.5, 0.0, lane_w, local_size.y), false, false)

	# Colony Park: layered natural grass, red murum jogging track, and central water fountain
	if chunk_rect.intersects(ColonyData.PARK_RECT):
		var local_park := _to_local_rect(ColonyData.PARK_RECT)
		draw_rect(local_park, Color(0.32, 0.52, 0.25, 1.0))
		draw_rect(local_park.grow(-48.0), Color(0.37, 0.59, 0.29, 1.0))
		# Natural lawn mowing stripes & grass patches
		for stripe in range(0, int(local_park.size.x), 360):
			draw_rect(
				Rect2(local_park.position.x + float(stripe), local_park.position.y, 180.0, local_park.size.y),
				Color(0.30, 0.50, 0.24, 0.28)
			)
		var park_center := local_park.get_center()
		# Red-sand / murum jogging path with stone borders
		draw_arc(park_center, 1550.0, 0.0, TAU, 64, Color(0.55, 0.52, 0.47, 1.0), 184.0)
		draw_arc(park_center, 1550.0, 0.0, TAU, 64, Color(0.76, 0.45, 0.29, 1.0), 152.0)
		# Central stone plaza + fountain pool
		draw_circle(park_center, 360.0, Color(0.75, 0.69, 0.60, 1.0))
		draw_circle(park_center, 200.0, Color(0.55, 0.51, 0.46, 1.0))
		draw_circle(park_center, 175.0, Color(0.18, 0.52, 0.64, 1.0))
		draw_circle(park_center, 110.0, Color(0.28, 0.65, 0.76, 0.65))

	# Sabzi & Kirana Bazaar: Kota sandstone & brick bazaar plaza
	if chunk_rect.intersects(ColonyData.MARKET_RECT):
		var local_market := _to_local_rect(ColonyData.MARKET_RECT)
		draw_rect(local_market, Color(0.70, 0.57, 0.45, 1.0))
		_draw_paver_seams(local_market, 180.0, Color(0.48, 0.36, 0.27, 0.35))
		draw_rect(local_market, Color(0.56, 0.32, 0.21, 0.9), false, 20.0)

	# Main asphalt roads with Indian black-and-white stone curbs
	var road_w: float = ColonyData.MAIN_ROAD_WIDTH
	for road_coord in ColonyData.MAIN_ROADS:
		if absf(road_coord - chunk_rect.position.x) < road_w or absf(road_coord - chunk_rect.end.x) < road_w:
			var rx: float = road_coord - chunk_rect.position.x - road_w * 0.5
			_draw_road_strip(Rect2(rx, 0.0, road_w, local_size.y), false, true)
		if absf(road_coord - chunk_rect.position.y) < road_w or absf(road_coord - chunk_rect.end.y) < road_w:
			var ry: float = road_coord - chunk_rect.position.y - road_w * 0.5
			_draw_road_strip(Rect2(0.0, ry, local_size.x, road_w), true, true)

	# Central Chowk: stone roundabout with marigold-stone rangoli ring & zebra crossings
	if chunk_rect.intersects(ColonyData.CHOWK_RECT):
		var chowk := ColonyData.SPAWN_POINT - chunk_rect.position
		draw_circle(chowk, 500.0, Color(0.22, 0.23, 0.26, 1.0))
		draw_arc(chowk, 488.0, 0.0, TAU, 48, Color(0.88, 0.86, 0.80, 0.65), 8.0)
		draw_circle(chowk, 235.0, Color(0.68, 0.64, 0.58, 1.0))
		draw_circle(chowk, 205.0, Color(0.79, 0.42, 0.18, 1.0))
		draw_circle(chowk, 165.0, Color(0.32, 0.55, 0.26, 1.0))
		draw_circle(chowk, 72.0, Color(0.84, 0.77, 0.65, 1.0))
		# Four zebra crossings radiating from chowk
		_draw_zebra_crossing(chowk + Vector2(-95.0, -560.0), Vector2(190.0, 90.0), true)
		_draw_zebra_crossing(chowk + Vector2(-95.0, 470.0), Vector2(190.0, 90.0), true)
		_draw_zebra_crossing(chowk + Vector2(-560.0, -95.0), Vector2(90.0, 190.0), false)
		_draw_zebra_crossing(chowk + Vector2(470.0, -95.0), Vector2(90.0, 190.0), false)

	# Indian Railways track corridor (granite ballast, creosote sleepers, steel rails)
	if chunk_rect.intersects(ColonyData.RAILWAY_RECT):
		var local_rail := _to_local_rect(ColonyData.RAILWAY_RECT)
		draw_rect(local_rail, Color(0.45, 0.42, 0.39, 1.0))
		# Ballast shoulder gradient
		draw_rect(Rect2(local_rail.position.x, local_rail.position.y + 26.0, local_rail.size.x, local_rail.size.y - 52.0), Color(0.39, 0.36, 0.34, 1.0))
		var track_y: float = ColonyData.RAILWAY_Y - chunk_rect.position.y
		var x_pos := 24.0
		while x_pos < local_size.x:
			draw_rect(Rect2(x_pos, track_y - 76.0, 24.0, 152.0), Color(0.29, 0.24, 0.20, 1.0))
			draw_rect(Rect2(x_pos + 4.0, track_y - 72.0, 16.0, 144.0), Color(0.35, 0.29, 0.24, 1.0))
			x_pos += 84.0
		# Twin steel rails with specular highlight
		draw_rect(Rect2(0.0, track_y - 48.0, local_size.x, 12.0), Color(0.42, 0.45, 0.49, 1.0))
		draw_rect(Rect2(0.0, track_y - 45.0, local_size.x, 5.0), Color(0.76, 0.79, 0.83, 1.0))
		draw_rect(Rect2(0.0, track_y + 36.0, local_size.x, 12.0), Color(0.42, 0.45, 0.49, 1.0))
		draw_rect(Rect2(0.0, track_y + 39.0, local_size.x, 5.0), Color(0.76, 0.79, 0.83, 1.0))


func _draw_road_strip(rect: Rect2, horizontal: bool, is_main: bool) -> void:
	# Dusty roadside shoulder
	var shoulder := 36.0 if is_main else 18.0
	draw_rect(rect.grow(shoulder), Color(0.66, 0.59, 0.47, 1.0))
	# Footpath / concrete sidewalk
	var curb := 22.0 if is_main else 10.0
	draw_rect(rect.grow(curb), Color(0.75, 0.72, 0.67, 1.0))
	# Realistic dark weathered tarmac / concrete lane
	var road_color := Color(0.22, 0.23, 0.26, 1.0) if is_main else Color(0.42, 0.41, 0.39, 1.0)
	draw_rect(rect, road_color)

	if is_main:
		# Iconic Indian black-and-white painted curb stones along edges
		_draw_kerb_stones(rect, horizontal)
		# Yellow speed-breaker strip mid-block
		if horizontal:
			var sb_x := rect.get_center().x - 16.0
			draw_rect(Rect2(sb_x, rect.position.y + 8.0, 32.0, rect.size.y - 16.0), Color(0.92, 0.72, 0.14, 0.75))
		else:
			var sb_y := rect.get_center().y - 16.0
			draw_rect(Rect2(rect.position.x + 8.0, sb_y, rect.size.x - 16.0, 32.0), Color(0.92, 0.72, 0.14, 0.75))

	# Road centerline dashes
	var dash_color := Color(0.94, 0.91, 0.82, 0.78) if is_main else Color(0.82, 0.80, 0.75, 0.35)
	if horizontal:
		var cy := rect.get_center().y - 3.5
		var x := rect.position.x + 30.0
		while x < rect.end.x - 40.0:
			draw_rect(Rect2(x, cy, 72.0, 7.0), dash_color)
			x += 160.0
	else:
		var cx := rect.get_center().x - 3.5
		var y := rect.position.y + 30.0
		while y < rect.end.y - 40.0:
			draw_rect(Rect2(cx, y, 7.0, 72.0), dash_color)
			y += 160.0


func _draw_kerb_stones(rect: Rect2, horizontal: bool) -> void:
	var step := 90.0
	if horizontal:
		var x := rect.position.x
		var i := 0
		while x < rect.end.x:
			var col := Color(0.92, 0.91, 0.88, 0.9) if i % 2 == 0 else Color(0.14, 0.15, 0.17, 0.9)
			draw_rect(Rect2(x, rect.position.y - 8.0, minf(step, rect.end.x - x), 8.0), col)
			draw_rect(Rect2(x, rect.end.y, minf(step, rect.end.x - x), 8.0), col)
			x += step
			i += 1
	else:
		var y := rect.position.y
		var i := 0
		while y < rect.end.y:
			var col := Color(0.92, 0.91, 0.88, 0.9) if i % 2 == 0 else Color(0.14, 0.15, 0.17, 0.9)
			draw_rect(Rect2(rect.position.x - 8.0, y, 8.0, minf(step, rect.end.y - y)), col)
			draw_rect(Rect2(rect.end.x, y, 8.0, minf(step, rect.end.y - y)), col)
			y += step
			i += 1


func _draw_zebra_crossing(pos: Vector2, size_vec: Vector2, vertical_stripes: bool) -> void:
	var col := Color(0.94, 0.92, 0.86, 0.82)
	if vertical_stripes:
		var x := pos.x
		while x < pos.x + size_vec.x - 10.0:
			draw_rect(Rect2(x, pos.y, 18.0, size_vec.y), col)
			x += 34.0
	else:
		var y := pos.y
		while y < pos.y + size_vec.y - 10.0:
			draw_rect(Rect2(pos.x, y, size_vec.x, 18.0), col)
			y += 34.0


func _draw_paver_seams(rect: Rect2, spacing: float, col: Color) -> void:
	var x := rect.position.x + spacing
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), col, 1.5)
		x += spacing
	var y := rect.position.y + spacing
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), col, 1.5)
		y += spacing


func _to_local_rect(world_rect: Rect2) -> Rect2:
	var clipped := world_rect.intersection(chunk_rect)
	return Rect2(clipped.position - chunk_rect.position, clipped.size)
