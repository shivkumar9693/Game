extends Control
## Draws a lively Indian city street backdrop with roadside trees and moving traffic.

var _time: float = 0.0
var _vehicles: Array[Dictionary] = []


func _ready() -> void:
	resized.connect(queue_redraw)
	_init_traffic()


func _process(delta: float) -> void:
	_time += delta
	var w: float = maxf(size.x, 1280.0)
	for v: Dictionary in _vehicles:
		var dir: float = v["dir"]
		var spd: float = v["speed"]
		var vx: float = v["x"] + dir * spd * delta
		if dir > 0.0 and vx > w + 180.0:
			vx = -180.0
		elif dir < 0.0 and vx < -180.0:
			vx = w + 180.0
		v["x"] = vx
	queue_redraw()


func _init_traffic() -> void:
	_vehicles = [
		{"kind": "bus", "lane": 0, "x": 140.0, "dir": 1.0, "speed": 95.0, "col": Color(0.78, 0.19, 0.18)},
		{"kind": "car", "lane": 0, "x": 540.0, "dir": 1.0, "speed": 135.0, "col": Color(0.91, 0.91, 0.93)},
		{"kind": "auto", "lane": 0, "x": 860.0, "dir": 1.0, "speed": 115.0, "col": Color(0.09, 0.48, 0.22)},
		{"kind": "scooter", "lane": 0, "x": 1120.0, "dir": 1.0, "speed": 155.0, "col": Color(0.20, 0.44, 0.72)},
		{"kind": "auto", "lane": 1, "x": 220.0, "dir": -1.0, "speed": 122.0, "col": Color(0.09, 0.48, 0.22)},
		{"kind": "car", "lane": 1, "x": 520.0, "dir": -1.0, "speed": 148.0, "col": Color(0.22, 0.24, 0.28)},
		{"kind": "bus", "lane": 1, "x": 840.0, "dir": -1.0, "speed": 92.0, "col": Color(0.14, 0.42, 0.74)},
		{"kind": "auto", "lane": 1, "x": 1150.0, "dir": -1.0, "speed": 118.0, "col": Color(0.09, 0.48, 0.22)},
		{"kind": "scooter", "lane": 1, "x": 380.0, "dir": -1.0, "speed": 168.0, "col": Color(0.84, 0.34, 0.16)},
	]


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	var horizon_y: float = h * 0.64
	var road_top: float = h * 0.67
	var road_bot: float = h * 0.94

	# 1. Warm Indian late-afternoon sky
	var sky_pts := PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(w, 0.0),
		Vector2(w, horizon_y + 20.0),
		Vector2(0.0, horizon_y + 20.0),
	])
	var sky_cols := PackedColorArray([
		Color(0.15, 0.28, 0.46, 1.0),
		Color(0.20, 0.35, 0.54, 1.0),
		Color(0.95, 0.62, 0.33, 1.0),
		Color(0.92, 0.56, 0.30, 1.0),
	])
	draw_polygon(sky_pts, sky_cols)

	# Glowing sun
	var sun_pos := Vector2(w * 0.80, h * 0.38)
	draw_circle(sun_pos, h * 0.22, Color(1.0, 0.76, 0.36, 0.14))
	draw_circle(sun_pos, h * 0.12, Color(1.0, 0.84, 0.48, 0.28))
	draw_circle(sun_pos, h * 0.06, Color(1.0, 0.93, 0.68, 0.82))

	# 2. Far Indian city apartment skyline
	var far_col := Color(0.42, 0.31, 0.33, 0.72)
	var far_heights: Array[float] = [95.0, 145.0, 82.0, 170.0, 115.0, 155.0, 90.0, 138.0, 120.0]
	var step_w: float = w / float(far_heights.size())
	for i in range(far_heights.size()):
		var bx: float = float(i) * step_w - 6.0
		var bh: float = far_heights[i]
		draw_rect(Rect2(bx, horizon_y - bh, step_w + 12.0, bh + 30.0), far_col)
		if i % 2 == 0:
			draw_rect(Rect2(bx + step_w * 0.38, horizon_y - bh - 20.0, 24.0, 20.0), far_col)

	# 3. Midground Indian city buildings with shopfronts & signboards
	_draw_city_buildings(w, horizon_y)

	# 4. Sidewalk & roadside trees with painted tree-guards
	draw_rect(Rect2(0.0, horizon_y, w, road_top - horizon_y), Color(0.62, 0.57, 0.50, 1.0))
	_draw_roadside_trees(w, road_top)
	_draw_street_lamps(w, road_top)

	# 5. Busy Indian city asphalt road, divider, and kerb stones
	draw_rect(Rect2(0.0, road_top, w, road_bot - road_top), Color(0.20, 0.21, 0.24, 1.0))
	# Black-and-white roadside curb
	var kerb_x: float = 0.0
	var ki: int = 0
	while kerb_x < w:
		var kc := Color(0.92, 0.90, 0.86, 0.95) if ki % 2 == 0 else Color(0.11, 0.12, 0.14, 0.95)
		draw_rect(Rect2(kerb_x, road_top - 5.0, 38.0, 6.0), kc)
		draw_rect(Rect2(kerb_x, road_bot - 2.0, 38.0, 6.0), kc)
		kerb_x += 38.0
		ki += 1

	# Yellow median divider line
	var mid_road_y: float = (road_top + road_bot) * 0.5
	draw_rect(Rect2(0.0, mid_road_y - 3.0, w, 6.0), Color(0.94, 0.72, 0.14, 0.88))

	# Zebra crossing on the left & right
	for z in range(5):
		var zy: float = road_top + 12.0 + float(z) * ((road_bot - road_top - 24.0) / 5.0)
		draw_rect(Rect2(w * 0.12, zy, 54.0, 12.0), Color(0.92, 0.91, 0.87, 0.72))

	# 6. Far-lane & near-lane moving Indian traffic
	var lane0_y: float = lerpf(road_top, mid_road_y, 0.55)
	var lane1_y: float = lerpf(mid_road_y, road_bot, 0.52)
	for v: Dictionary in _vehicles:
		if int(v["lane"]) == 0:
			_draw_vehicle(v, lane0_y, 0.86)
	for v: Dictionary in _vehicles:
		if int(v["lane"]) == 1:
			_draw_vehicle(v, lane1_y, 1.0)

	# Foreground footpath & roadside bushes at very bottom
	draw_rect(Rect2(0.0, road_bot, w, h - road_bot), Color(0.54, 0.49, 0.42, 1.0))
	_draw_foreground_trees(w, h)

	# 7. Subtle festive marigold toran along top edge
	_draw_marigold_toran(w)


func _draw_city_buildings(w: float, ground_y: float) -> void:
	var b_specs: Array[Dictionary] = [
		{"x": 0.0, "w": 0.15, "h": 175.0, "col": Color(0.74, 0.58, 0.46), "sign": Color(0.86, 0.36, 0.14)},
		{"x": 0.155, "w": 0.13, "h": 130.0, "col": Color(0.62, 0.72, 0.68), "sign": Color(0.12, 0.48, 0.42)},
		{"x": 0.295, "w": 0.11, "h": 150.0, "col": Color(0.79, 0.73, 0.60), "sign": Color(0.88, 0.62, 0.12)},
		{"x": 0.61, "w": 0.12, "h": 155.0, "col": Color(0.70, 0.64, 0.72), "sign": Color(0.18, 0.42, 0.72)},
		{"x": 0.74, "w": 0.13, "h": 190.0, "col": Color(0.78, 0.63, 0.52), "sign": Color(0.78, 0.22, 0.22)},
		{"x": 0.875, "w": 0.13, "h": 140.0, "col": Color(0.66, 0.74, 0.78), "sign": Color(0.88, 0.54, 0.10)},
	]
	for b: Dictionary in b_specs:
		var bx: float = float(b["x"]) * w
		var bw: float = float(b["w"]) * w
		var bh: float = float(b["h"])
		var b_col: Color = b["col"]
		var s_col: Color = b["sign"]
		var rect := Rect2(bx, ground_y - bh, bw, bh)
		draw_rect(rect, b_col.darkened(0.28))
		draw_rect(Rect2(bx + 3.0, rect.position.y + 4.0, bw - 6.0, bh - 4.0), b_col.darkened(0.14))
		# Windows
		var wx: float = bx + 14.0
		while wx < bx + bw - 22.0:
			var wy: float = rect.position.y + 18.0
			while wy < ground_y - 52.0:
				var win_col := Color(1.0, 0.84, 0.46, 0.85) if int(wx + wy) % 3 != 0 else Color(0.18, 0.22, 0.26, 0.9)
				draw_rect(Rect2(wx, wy, 14.0, 18.0), win_col)
				wy += 32.0
			wx += 28.0
		# Ground-floor shop shutter & signboard
		draw_rect(Rect2(bx + 6.0, ground_y - 36.0, bw - 12.0, 12.0), s_col)
		draw_rect(Rect2(bx + 10.0, ground_y - 22.0, bw - 20.0, 22.0), Color(0.24, 0.22, 0.22, 1.0))


func _draw_roadside_trees(w: float, road_top: float) -> void:
	var tree_xs: Array[float] = [0.06, 0.21, 0.36, 0.52, 0.67, 0.82, 0.94]
	for i in range(tree_xs.size()):
		var tx: float = tree_xs[i] * w
		var sway: float = sin(_time * 1.4 + float(i)) * 1.8
		var base_y: float = road_top - 4.0
		# White-and-terracotta painted municipal trunk base
		draw_rect(Rect2(tx - 6.0, base_y - 46.0, 12.0, 46.0), Color(0.32, 0.22, 0.14, 1.0))
		draw_rect(Rect2(tx - 7.0, base_y - 22.0, 14.0, 10.0), Color(0.92, 0.90, 0.86, 1.0))
		draw_rect(Rect2(tx - 7.0, base_y - 12.0, 14.0, 10.0), Color(0.74, 0.28, 0.18, 1.0))
		# Layered neem/gulmohar foliage canopy
		var c_pos := Vector2(tx + sway, base_y - 62.0)
		var r: float = 34.0 if i % 2 == 0 else 28.0
		draw_circle(c_pos + Vector2(3.0, 4.0), r, Color(0.14, 0.30, 0.14, 1.0))
		draw_circle(c_pos + Vector2(-14.0, 4.0), r * 0.72, Color(0.18, 0.38, 0.17, 1.0))
		draw_circle(c_pos + Vector2(15.0, 4.0), r * 0.70, Color(0.18, 0.38, 0.17, 1.0))
		draw_circle(c_pos + Vector2(-4.0, -6.0), r * 0.85, Color(0.24, 0.49, 0.21, 1.0))
		draw_circle(c_pos + Vector2(-10.0, -12.0), r * 0.50, Color(0.34, 0.60, 0.26, 0.85))


func _draw_foreground_trees(w: float, h: float) -> void:
	var fg_xs: Array[float] = [0.04, 0.96]
	for fx in fg_xs:
		var tx: float = fx * w
		draw_rect(Rect2(tx - 8.0, h - 86.0, 16.0, 86.0), Color(0.26, 0.17, 0.11, 1.0))
		draw_circle(Vector2(tx, h - 98.0), 46.0, Color(0.14, 0.32, 0.14, 1.0))
		draw_circle(Vector2(tx - 12.0, h - 106.0), 34.0, Color(0.22, 0.46, 0.20, 1.0))


func _draw_street_lamps(w: float, road_top: float) -> void:
	var lamp_xs: Array[float] = [0.14, 0.44, 0.74]
	for lx in lamp_xs:
		var px: float = lx * w
		draw_line(Vector2(px, road_top - 4.0), Vector2(px, road_top - 105.0), Color(0.20, 0.22, 0.25, 1.0), 3.5)
		draw_line(Vector2(px, road_top - 105.0), Vector2(px + 18.0, road_top - 102.0), Color(0.20, 0.22, 0.25, 1.0), 2.5)
		draw_circle(Vector2(px + 18.0, road_top - 99.0), 14.0, Color(1.0, 0.85, 0.45, 0.20))
		draw_circle(Vector2(px + 18.0, road_top - 99.0), 4.5, Color(1.0, 0.92, 0.68, 0.95))


func _draw_vehicle(v: Dictionary, lane_y: float, scale_f: float) -> void:
	var vx: float = float(v["x"])
	var dir: float = float(v["dir"])
	var col: Color = v["col"]
	var kind: String = v["kind"]
	var pos := Vector2(vx, lane_y)

	# Ground shadow
	var sh_w: float = 96.0 * scale_f if kind == "bus" else (52.0 * scale_f if kind == "car" else 38.0 * scale_f)
	draw_rect(Rect2(pos.x - sh_w * 0.5, pos.y + 8.0 * scale_f, sh_w, 10.0 * scale_f), Color(0.05, 0.05, 0.07, 0.45))

	if kind == "bus":
		var bw: float = 104.0 * scale_f
		var bh: float = 38.0 * scale_f
		var r := Rect2(pos.x - bw * 0.5, pos.y - bh + 10.0, bw, bh)
		draw_rect(r, col)
		draw_rect(Rect2(r.position.x, r.position.y + bh * 0.52, bw, 4.0), Color(0.95, 0.84, 0.30, 1.0))
		# Bus windows
		for wi in range(5):
			var wx: float = r.position.x + 8.0 + float(wi) * (bw - 16.0) / 5.0
			draw_rect(Rect2(wx, r.position.y + 6.0, 12.0 * scale_f, 11.0 * scale_f), Color(0.75, 0.88, 0.96, 0.85))
		_draw_wheels_and_lights(r, dir, scale_f)
	elif kind == "auto":
		var aw: float = 42.0 * scale_f
		var ah: float = 28.0 * scale_f
		var r := Rect2(pos.x - aw * 0.5, pos.y - ah + 10.0, aw, ah)
		# Green lower body + yellow trim + black rexine canopy
		draw_rect(Rect2(r.position.x, r.position.y + ah * 0.45, aw, ah * 0.55), Color(0.08, 0.46, 0.21, 1.0))
		draw_rect(Rect2(r.position.x, r.position.y + ah * 0.45, aw, 4.0), Color(0.96, 0.76, 0.12, 1.0))
		draw_rect(Rect2(r.position.x + 4.0, r.position.y, aw - 8.0, ah * 0.52), Color(0.14, 0.15, 0.17, 1.0))
		_draw_wheels_and_lights(r, dir, scale_f)
	elif kind == "car":
		var cw: float = 58.0 * scale_f
		var ch: float = 24.0 * scale_f
		var r := Rect2(pos.x - cw * 0.5, pos.y - ch + 10.0, cw, ch)
		draw_rect(Rect2(r.position.x, r.position.y + 8.0 * scale_f, cw, ch - 8.0 * scale_f), col)
		draw_rect(Rect2(r.position.x + 12.0 * scale_f, r.position.y, cw - 24.0 * scale_f, 10.0 * scale_f), col.darkened(0.1))
		draw_rect(Rect2(r.position.x + 15.0 * scale_f, r.position.y + 2.0, cw - 30.0 * scale_f, 7.0 * scale_f), Color(0.62, 0.78, 0.88, 0.9))
		_draw_wheels_and_lights(r, dir, scale_f)
	else:
		# Scooter / motorbike
		var sw: float = 26.0 * scale_f
		var r := Rect2(pos.x - sw * 0.5, pos.y - 10.0 * scale_f, sw, 14.0 * scale_f)
		draw_rect(r, col)
		# Rider torso & helmet
		draw_circle(Vector2(pos.x, pos.y - 12.0 * scale_f), 5.5 * scale_f, Color(0.22, 0.22, 0.24, 1.0))
		draw_circle(Vector2(pos.x + dir * 2.0, pos.y - 18.0 * scale_f), 4.5 * scale_f, Color(0.92, 0.90, 0.88, 1.0))
		_draw_wheels_and_lights(r, dir, scale_f * 0.8)


func _draw_wheels_and_lights(r: Rect2, dir: float, scale_f: float) -> void:
	var wr: float = 5.0 * scale_f
	draw_circle(Vector2(r.position.x + 10.0 * scale_f, r.end.y), wr, Color(0.10, 0.10, 0.12, 1.0))
	draw_circle(Vector2(r.end.x - 10.0 * scale_f, r.end.y), wr, Color(0.10, 0.10, 0.12, 1.0))
	# Headlight beam + taillight
	var head_x: float = r.end.x if dir > 0.0 else r.position.x
	var tail_x: float = r.position.x if dir > 0.0 else r.end.x
	var beam_pts := PackedVector2Array([
		Vector2(head_x, r.end.y - 6.0 * scale_f),
		Vector2(head_x + dir * 34.0 * scale_f, r.end.y - 12.0 * scale_f),
		Vector2(head_x + dir * 34.0 * scale_f, r.end.y + 4.0 * scale_f),
	])
	draw_polygon(beam_pts, PackedColorArray([
		Color(1.0, 0.92, 0.60, 0.35),
		Color(1.0, 0.92, 0.60, 0.0),
		Color(1.0, 0.92, 0.60, 0.0),
	]))
	draw_circle(Vector2(head_x, r.end.y - 6.0 * scale_f), 2.8 * scale_f, Color(1.0, 0.95, 0.72, 1.0))
	draw_circle(Vector2(tail_x, r.end.y - 6.0 * scale_f), 2.5 * scale_f, Color(0.95, 0.22, 0.18, 0.95))


func _draw_marigold_toran(w: float) -> void:
	var swag_count: int = 6
	var swag_w: float = w / float(swag_count)
	for s in range(swag_count):
		var start_x: float = float(s) * swag_w
		var flowers: int = 11
		for f in range(flowers):
			var t: float = float(f) / float(flowers - 1)
			var fx: float = start_x + t * swag_w
			var sag: float = sin(t * PI) * 24.0 + sin(_time + fx * 0.01) * 1.2
			var fy: float = 8.0 + sag
			var col := Color(0.98, 0.56, 0.08, 1.0) if f % 2 == 0 else Color(0.99, 0.76, 0.14, 1.0)
			if f == 5:
				col = Color(0.84, 0.22, 0.20, 1.0)
				draw_circle(Vector2(fx, fy + 9.0), 5.5, Color(0.16, 0.46, 0.22, 1.0))
			draw_circle(Vector2(fx, fy), 6.5, col)
