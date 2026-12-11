class_name ColonyProp
extends StaticBody2D
## Realistic 2.5D top-down Indian colony props (houses, bazaar stalls, autos, trees, station).

enum PropType {
	HOUSE,
	MARKET_STALL,
	TREE,
	BENCH,
	CROSSING_GATE,
	GAZEBO,
	PLATFORM,
	AUTO_RICKSHAW,
}

var prop_type: PropType = PropType.HOUSE
var footprint: Vector2 = Vector2(400.0, 300.0)
var primary_color: Color = Color(0.86, 0.77, 0.65)
var accent_color: Color = Color(0.14, 0.44, 0.72)
var has_tank: bool = true
var has_clothesline: bool = false
var tank_offset: Vector2 = Vector2(60.0, -40.0)


func configure(
	type_id: PropType,
	world_pos: Vector2,
	size_vec: Vector2,
	main_col: Color,
	sec_col: Color = Color.WHITE,
	tank: bool = true,
	clothesline: bool = false
) -> void:
	prop_type = type_id
	position = world_pos
	footprint = size_vec
	primary_color = main_col
	accent_color = sec_col
	has_tank = tank
	has_clothesline = clothesline
	tank_offset = Vector2(size_vec.x * 0.24, -size_vec.y * 0.18)

	var col_shape := CollisionShape2D.new()
	if type_id == PropType.TREE:
		var circle := CircleShape2D.new()
		circle.radius = size_vec.x * 0.16
		col_shape.shape = circle
	else:
		var rect := RectangleShape2D.new()
		rect.size = size_vec
		col_shape.shape = rect

	if type_id == PropType.PLATFORM:
		col_shape.disabled = true

	add_child(col_shape)
	queue_redraw()


func _draw() -> void:
	match prop_type:
		PropType.HOUSE:
			_draw_house()
		PropType.MARKET_STALL:
			_draw_market_stall()
		PropType.TREE:
			_draw_tree()
		PropType.BENCH:
			_draw_bench()
		PropType.CROSSING_GATE:
			_draw_crossing_gate()
		PropType.GAZEBO:
			_draw_gazebo()
		PropType.PLATFORM:
			_draw_platform()
		PropType.AUTO_RICKSHAW:
			_draw_auto_rickshaw()


func _draw_house() -> void:
	var half: Vector2 = footprint * 0.5
	var wall_h := 52.0
	# Soft multi-layer ground shadow
	draw_rect(Rect2(-half + Vector2(24.0, 28.0), footprint), Color(0.05, 0.05, 0.07, 0.16))
	draw_rect(Rect2(-half + Vector2(12.0, 14.0), footprint), Color(0.05, 0.05, 0.07, 0.14))

	# South-facing weathered Indian colony plaster facade
	var wall_rect := Rect2(-half.x, half.y - wall_h, footprint.x, wall_h)
	draw_rect(wall_rect, primary_color)
	# Lower damp plinth & concrete doorstep
	draw_rect(Rect2(wall_rect.position.x, half.y - 10.0, wall_rect.size.x, 10.0), primary_color.darkened(0.24))
	draw_rect(Rect2(-34.0, half.y - 4.0, 68.0, 10.0), Color(0.58, 0.56, 0.52, 1.0))
	draw_rect(Rect2(wall_rect.position.x, wall_rect.position.y, wall_rect.size.x, 9.0), primary_color.darkened(0.32))

	# Teak double-panel door with concrete chajja overhang above
	draw_rect(Rect2(-24.0, half.y - 38.0, 48.0, 34.0), Color(0.28, 0.17, 0.10, 1.0))
	draw_rect(Rect2(-19.0, half.y - 34.0, 17.0, 30.0), Color(0.39, 0.23, 0.14, 1.0))
	draw_rect(Rect2(2.0, half.y - 34.0, 17.0, 30.0), Color(0.39, 0.23, 0.14, 1.0))
	draw_rect(Rect2(-30.0, half.y - 43.0, 60.0, 6.0), Color(0.64, 0.62, 0.58, 1.0))

	# Barred colony windows with concrete chajja sunshades
	_draw_barred_window(Rect2(-half.x + 36.0, half.y - 33.0, 48.0, 20.0))
	_draw_barred_window(Rect2(half.x - 84.0, half.y - 33.0, 48.0, 20.0))

	# Flat concrete terrace (chhat) shifted up for 2.5D depth
	var roof_rect := Rect2(-half.x, -half.y - 28.0, footprint.x, footprint.y - 20.0)
	draw_rect(roof_rect, Color(0.71, 0.68, 0.63, 1.0))
	var inner_roof := roof_rect.grow(-16.0)
	draw_rect(inner_roof, Color(0.63, 0.60, 0.55, 1.0))

	# Terrace concrete tile joints + subtle monsoon weathering
	var tx: float = inner_roof.position.x + 48.0
	while tx < inner_roof.end.x:
		draw_line(Vector2(tx, inner_roof.position.y), Vector2(tx, inner_roof.end.y), Color(0.45, 0.43, 0.39, 0.22), 1.0)
		tx += 48.0
	var ty: float = inner_roof.position.y + 48.0
	while ty < inner_roof.end.y:
		draw_line(Vector2(inner_roof.position.x, ty), Vector2(inner_roof.end.x, ty), Color(0.45, 0.43, 0.39, 0.22), 1.0)
		ty += 48.0
	draw_circle(inner_roof.position + Vector2(64.0, 46.0), 34.0, Color(0.42, 0.40, 0.36, 0.18))

	# Parapet cast shadow along north & west inner wall
	draw_rect(Rect2(inner_roof.position.x, inner_roof.position.y, inner_roof.size.x, 14.0), Color(0.24, 0.22, 0.20, 0.34))
	draw_rect(Rect2(inner_roof.position.x, inner_roof.position.y, 12.0, inner_roof.size.y), Color(0.24, 0.22, 0.20, 0.28))
	# Thick parapet wall + terracotta coping rim
	draw_rect(roof_rect, primary_color.darkened(0.14), false, 10.0)
	draw_rect(roof_rect.grow(-5.0), Color(0.58, 0.34, 0.25, 0.72), false, 3.0)

	# Staircase Mumty (barasati room) on top-left corner of roof
	var mumty := Rect2(inner_roof.position + Vector2(18.0, 14.0), Vector2(96.0, 68.0))
	draw_rect(Rect2(mumty.position + Vector2(8.0, 10.0), mumty.size), Color(0.14, 0.13, 0.12, 0.30))
	draw_rect(Rect2(mumty.position.x, mumty.end.y - 16.0, mumty.size.x, 16.0), primary_color.darkened(0.08))
	draw_rect(Rect2(mumty.position.x + 28.0, mumty.end.y - 15.0, 26.0, 15.0), Color(0.26, 0.36, 0.42, 1.0))
	draw_rect(Rect2(mumty.position.x - 3.0, mumty.position.y, mumty.size.x + 6.0, mumty.size.y - 14.0), Color(0.75, 0.72, 0.67, 1.0))
	draw_rect(Rect2(mumty.position.x - 3.0, mumty.position.y, mumty.size.x + 6.0, mumty.size.y - 14.0), Color(0.52, 0.49, 0.45, 1.0), false, 2.5)

	# Dish TV parabolic antenna on south parapet
	var dish_pos := Vector2(-half.x + 62.0, roof_rect.end.y - 26.0)
	draw_circle(dish_pos + Vector2(3.0, 4.0), 13.0, Color(0.1, 0.1, 0.12, 0.25))
	draw_circle(dish_pos, 13.0, Color(0.86, 0.87, 0.89, 1.0))
	draw_circle(dish_pos + Vector2(2.0, 2.0), 8.0, Color(0.72, 0.74, 0.78, 1.0))
	draw_line(dish_pos, dish_pos + Vector2(10.0, 9.0), Color(0.24, 0.25, 0.28, 1.0), 2.0)

	# Potted terracotta gamla plants on terrace corner
	var plant_pos := Vector2(inner_roof.end.x - 24.0, inner_roof.end.y - 22.0)
	draw_circle(plant_pos, 9.0, Color(0.68, 0.34, 0.20, 1.0))
	draw_circle(plant_pos + Vector2(-1.0, -2.0), 7.5, Color(0.24, 0.52, 0.22, 1.0))
	draw_circle(plant_pos + Vector2(-18.0, 4.0), 8.0, Color(0.68, 0.34, 0.20, 1.0))
	draw_circle(plant_pos + Vector2(-19.0, 2.0), 6.5, Color(0.28, 0.58, 0.24, 1.0))

	# Rooftop clotheslines with hanging sarees/kurtas + cast shadow
	if has_clothesline:
		var line_y: float = -18.0
		var x1: float = -half.x + 128.0
		var x2: float = half.x - 102.0
		if x2 - x1 > 70.0:
			draw_line(Vector2(x1, line_y + 8.0), Vector2(x2, line_y + 8.0), Color(0.12, 0.11, 0.10, 0.18), 3.0)
			draw_line(Vector2(x1, line_y), Vector2(x2, line_y), Color(0.28, 0.26, 0.24, 0.75), 1.6)
			var cloth_cols: Array[Color] = [
				Color(0.78, 0.22, 0.20, 1.0),
				Color(0.92, 0.76, 0.28, 1.0),
				Color(0.18, 0.48, 0.68, 1.0),
				Color(0.92, 0.90, 0.86, 1.0),
			]
			for c_idx in range(4):
				var cx: float = lerpf(x1 + 12.0, x2 - 26.0, float(c_idx) / 3.0)
				draw_rect(Rect2(cx + 3.0, line_y + 5.0, 22.0, 18.0), Color(0.1, 0.1, 0.1, 0.18))
				draw_rect(Rect2(cx, line_y, 22.0, 18.0), cloth_cols[c_idx])

	# Rooftop Sintex water tank on brick stand with white PVC pipeline
	if has_tank:
		var t_pos := tank_offset + Vector2(0.0, -24.0)
		# White PVC supply pipe along terrace
		draw_line(t_pos, Vector2(t_pos.x, roof_rect.position.y + 18.0), Color(0.88, 0.89, 0.91, 0.9), 4.0)
		draw_line(t_pos, Vector2(inner_roof.end.x - 14.0, t_pos.y), Color(0.88, 0.89, 0.91, 0.9), 3.5)
		# Brick stand chabutra
		draw_rect(Rect2(t_pos - Vector2(30.0, 26.0), Vector2(60.0, 56.0)), Color(0.55, 0.31, 0.23, 1.0))
		draw_circle(t_pos + Vector2(7.0, 9.0), 27.0, Color(0.04, 0.05, 0.07, 0.28))
		draw_circle(t_pos, 26.0, accent_color.darkened(0.28))
		draw_circle(t_pos + Vector2(-2.0, -2.0), 22.0, accent_color)
		draw_arc(t_pos + Vector2(-1.0, -1.0), 17.0, 0.0, TAU, 24, accent_color.darkened(0.18), 2.0)
		draw_circle(t_pos + Vector2(-3.0, -3.0), 9.0, accent_color.lightened(0.20))


func _draw_barred_window(rect: Rect2) -> void:
	# Concrete chajja overhang + shadow
	draw_rect(Rect2(rect.position.x - 5.0, rect.position.y - 6.0, rect.size.x + 10.0, 5.0), Color(0.64, 0.62, 0.58, 1.0))
	draw_rect(Rect2(rect.position.x - 3.0, rect.position.y - 1.0, rect.size.x + 6.0, 4.0), Color(0.16, 0.14, 0.14, 0.40))
	draw_rect(rect, Color(0.14, 0.19, 0.24, 1.0))
	draw_rect(rect, Color(0.32, 0.22, 0.16, 1.0), false, 2.5)
	for b in range(1, 5):
		var bx: float = rect.position.x + (rect.size.x * float(b) / 5.0)
		draw_line(Vector2(bx, rect.position.y), Vector2(bx, rect.end.y), Color(0.72, 0.72, 0.70, 0.65), 1.3)


func _draw_market_stall() -> void:
	var half: Vector2 = footprint * 0.5
	# Ambient shadow cast by tarpaulin & counter
	draw_rect(Rect2(-half + Vector2(12.0, 16.0), footprint + Vector2(10.0, 8.0)), Color(0.05, 0.05, 0.07, 0.24))

	# Mud-stone shop mat / chatai in front of stall
	draw_rect(Rect2(-half.x - 16.0, half.y - 4.0, footprint.x + 32.0, 28.0), Color(0.56, 0.44, 0.30, 0.72))

	# Weathered wooden platform & front plank counter
	draw_rect(Rect2(-half, footprint), Color(0.42, 0.29, 0.18, 1.0))
	draw_rect(Rect2(-half.x + 6.0, half.y - 50.0, footprint.x - 12.0, 46.0), Color(0.54, 0.37, 0.22, 1.0))
	draw_line(Vector2(-half.x + 6.0, half.y - 26.0), Vector2(half.x - 6.0, half.y - 26.0), Color(0.32, 0.20, 0.12, 0.7), 2.0)

	# Jute gunny sacks (bori) of onions/potatoes beside stall
	var sack_pos := Vector2(-half.x + 26.0, half.y - 22.0)
	draw_circle(sack_pos, 18.0, Color(0.62, 0.51, 0.35, 1.0))
	draw_circle(sack_pos + Vector2(0.0, -2.0), 11.0, Color(0.72, 0.55, 0.36, 1.0))
	draw_circle(sack_pos + Vector2(22.0, 4.0), 15.0, Color(0.58, 0.47, 0.32, 1.0))

	# Woven cane sabzi tokri baskets filled with bumpy clustered produce (not flat balls!)
	var produce_cols: Array[Color] = [
		Color(0.80, 0.18, 0.14, 1.0),
		Color(0.92, 0.58, 0.14, 1.0),
		Color(0.20, 0.54, 0.20, 1.0),
		Color(0.58, 0.18, 0.38, 1.0),
		Color(0.90, 0.82, 0.24, 1.0),
	]
	for i in range(5):
		var bx: float = -half.x + 78.0 + float(i) * 44.0
		var by: float = half.y - 22.0
		var p_col: Color = produce_cols[i]
		draw_circle(Vector2(bx, by), 18.0, Color(0.52, 0.38, 0.22, 1.0))
		draw_arc(Vector2(bx, by), 17.5, 0.0, TAU, 20, Color(0.38, 0.26, 0.15, 0.9), 2.5)
		# Clustered individual veggies/fruits inside each basket
		var offsets: Array[Vector2] = [
			Vector2(-6.0, -4.0), Vector2(5.0, -5.0), Vector2(-5.0, 5.0),
			Vector2(6.0, 4.0), Vector2(0.0, 0.0), Vector2(0.0, -7.0),
		]
		for off: Vector2 in offsets:
			draw_circle(Vector2(bx, by) + off, 5.2, p_col.darkened(0.14))
			draw_circle(Vector2(bx, by) + off + Vector2(-1.0, -1.0), 4.2, p_col)

	# Hanging brass weighing scale (taraju) on right corner
	var scale_pos := Vector2(half.x - 22.0, half.y - 36.0)
	draw_line(scale_pos + Vector2(-10.0, 0.0), scale_pos + Vector2(10.0, 0.0), Color(0.85, 0.70, 0.26, 1.0), 2.2)
	draw_circle(scale_pos + Vector2(-10.0, 8.0), 4.5, Color(0.82, 0.66, 0.24, 1.0))
	draw_circle(scale_pos + Vector2(10.0, 8.0), 4.5, Color(0.82, 0.66, 0.24, 1.0))

	# Woven HDPE tirpal (tarpaulin) canopy with sagging cloth folds & bamboo poles
	var awning := Rect2(-half.x - 10.0, -half.y - 18.0, footprint.x + 20.0, footprint.y * 0.68)
	draw_rect(awning, primary_color)
	var stripe_w: float = awning.size.x / 6.0
	for s in range(0, 6, 2):
		draw_rect(
			Rect2(awning.position.x + float(s) * stripe_w, awning.position.y, stripe_w, awning.size.y),
			accent_color.darkened(0.06)
		)
	for fold in range(1, 5):
		var fy: float = awning.position.y + awning.size.y * (float(fold) / 5.0)
		draw_line(Vector2(awning.position.x, fy), Vector2(awning.end.x, fy), Color(0.08, 0.08, 0.10, 0.18), 2.0)
	draw_rect(Rect2(awning.position.x, awning.end.y - 8.0, awning.size.x, 8.0), primary_color.darkened(0.32))

	# 4 bamboo (baans) corner poles
	var poles: Array[Vector2] = [
		Vector2(awning.position.x + 4.0, awning.position.y + 4.0),
		Vector2(awning.end.x - 4.0, awning.position.y + 4.0),
		Vector2(awning.position.x + 4.0, half.y - 4.0),
		Vector2(awning.end.x - 4.0, half.y - 4.0),
	]
	for p_pos: Vector2 in poles:
		draw_circle(p_pos, 5.5, Color(0.48, 0.36, 0.20, 1.0))
		draw_circle(p_pos, 3.0, Color(0.68, 0.55, 0.32, 1.0))


func _draw_tree() -> void:
	var r: float = footprint.x * 0.5
	# Soft dappled ground shadow
	draw_circle(Vector2(18.0, 22.0), r * 0.90, Color(0.04, 0.06, 0.04, 0.18))
	draw_circle(Vector2(12.0, 15.0), r * 0.72, Color(0.04, 0.06, 0.04, 0.14))
	# Rough bark trunk
	draw_circle(Vector2(0.0, 8.0), r * 0.18, Color(0.34, 0.23, 0.15, 1.0))
	draw_circle(Vector2(-3.0, 6.0), r * 0.12, Color(0.43, 0.30, 0.20, 1.0))
	# Multi-cluster natural foliage canopy (no outline)
	var base_leaf := primary_color
	var dark_leaf := primary_color.darkened(0.24)
	var light_leaf := primary_color.lightened(0.18)
	var clusters := [
		Vector2(-r * 0.30, -10.0),
		Vector2(r * 0.32, -8.0),
		Vector2(0.0, -r * 0.36),
		Vector2(-r * 0.18, -r * 0.22),
		Vector2(r * 0.18, -r * 0.24),
	]
	for c_pos in clusters:
		draw_circle(c_pos + Vector2(4.0, 5.0), r * 0.52, dark_leaf)
	for c_pos in clusters:
		draw_circle(c_pos, r * 0.50, base_leaf)
	draw_circle(Vector2(-r * 0.18, -r * 0.26), r * 0.36, light_leaf)
	draw_circle(Vector2(r * 0.10, -r * 0.30), r * 0.26, light_leaf)


func _draw_bench() -> void:
	var half: Vector2 = footprint * 0.5
	draw_rect(Rect2(-half + Vector2(5.0, 7.0), footprint), Color(0.05, 0.05, 0.07, 0.22))
	draw_rect(Rect2(-half, footprint), Color(0.45, 0.27, 0.15, 1.0))
	# Wooden slats
	draw_rect(Rect2(-half.x + 6.0, -half.y + 6.0, footprint.x - 12.0, 10.0), Color(0.58, 0.36, 0.20, 1.0))
	draw_rect(Rect2(-half.x + 6.0, half.y - 16.0, footprint.x - 12.0, 10.0), Color(0.58, 0.36, 0.20, 1.0))


func _draw_crossing_gate() -> void:
	var half: Vector2 = footprint * 0.5
	draw_rect(Rect2(-half + Vector2(4.0, 6.0), footprint), Color(0.04, 0.05, 0.07, 0.25))
	draw_rect(Rect2(-half, footprint), Color(0.95, 0.74, 0.12, 1.0))
	var seg_w: float = footprint.x / 6.0
	for i in range(0, 6, 2):
		draw_rect(Rect2(-half.x + float(i) * seg_w, -half.y, seg_w, footprint.y), Color(0.14, 0.15, 0.17, 1.0))


func _draw_gazebo() -> void:
	var r: float = footprint.x * 0.5
	draw_circle(Vector2(14.0, 18.0), r, Color(0.05, 0.05, 0.07, 0.22))
	# Red sandstone pavilion dome
	draw_circle(Vector2(0.0, -10.0), r, Color(0.62, 0.30, 0.20, 1.0))
	draw_circle(Vector2(-4.0, -14.0), r * 0.84, Color(0.76, 0.40, 0.27, 1.0))
	draw_circle(Vector2(-6.0, -16.0), r * 0.42, Color(0.88, 0.62, 0.34, 1.0))


func _draw_platform() -> void:
	var half: Vector2 = footprint * 0.5
	# Concrete station platform & yellow tactile line
	draw_rect(Rect2(-half, footprint), Color(0.68, 0.66, 0.62, 1.0))
	draw_rect(Rect2(-half.x, half.y - 26.0, footprint.x, 14.0), Color(0.93, 0.73, 0.16, 1.0))
	# Corrugated tin station shelter roof
	var shed := Rect2(-460.0, -120.0, 920.0, 180.0)
	draw_rect(Rect2(shed.position + Vector2(12.0, 16.0), shed.size), Color(0.05, 0.05, 0.07, 0.22))
	draw_rect(shed, Color(0.22, 0.38, 0.56, 1.0))
	for x_off in range(-440, 440, 36):
		draw_line(Vector2(float(x_off), -120.0), Vector2(float(x_off), 60.0), Color(0.16, 0.29, 0.44, 0.7), 4.0)
	# Iconic Indian Railways yellow station signboard
	var board := Rect2(-210.0, -44.0, 420.0, 68.0)
	draw_rect(board, Color(0.96, 0.74, 0.08, 1.0))
	draw_rect(board, Color(0.14, 0.14, 0.16, 1.0), false, 3.0)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-180.0, -2.0),
		"RAILWAY COLONY",
		HORIZONTAL_ALIGNMENT_CENTER,
		360.0,
		28,
		Color(0.12, 0.12, 0.12, 1.0)
	)


func _draw_auto_rickshaw() -> void:
	# Parked Indian green-and-yellow auto-rickshaw
	var half: Vector2 = footprint * 0.5
	draw_rect(Rect2(-half + Vector2(8.0, 10.0), footprint), Color(0.05, 0.05, 0.07, 0.26))
	# Tires
	draw_rect(Rect2(half.x - 16.0, -10.0, 18.0, 20.0), Color(0.12, 0.12, 0.14, 1.0))
	draw_rect(Rect2(-half.x + 6.0, -half.y - 4.0, 22.0, 10.0), Color(0.12, 0.12, 0.14, 1.0))
	draw_rect(Rect2(-half.x + 6.0, half.y - 6.0, 22.0, 10.0), Color(0.12, 0.12, 0.14, 1.0))
	# Green body & yellow front mudguard/trim
	draw_rect(Rect2(-half.x, -half.y, footprint.x - 14.0, footprint.y), Color(0.09, 0.45, 0.22, 1.0))
	draw_rect(Rect2(half.x - 28.0, -half.y + 8.0, 26.0, footprint.y - 16.0), Color(0.95, 0.74, 0.10, 1.0))
	# Black rexine/canvas canopy roof
	draw_rect(Rect2(-half.x + 4.0, -half.y + 4.0, footprint.x * 0.65, footprint.y - 8.0), Color(0.16, 0.17, 0.19, 1.0))
	# Windshield
	draw_rect(Rect2(half.x - 36.0, -half.y + 10.0, 12.0, footprint.y - 20.0), Color(0.55, 0.78, 0.88, 0.85))
