class_name RailwayColonyBuilder
extends Node2D
## Builds the 32400x32400 Railway Colony map with frustum-culled chunks and 2.5D props.

const ColonyData := preload("res://scripts/map/railway_colony_data.gd")
const GroundChunkScript := preload("res://scripts/map/ground_chunk.gd")
const ColonyPropScript := preload("res://scripts/map/colony_prop.gd")
const StallBhaiyaScript := preload("res://scripts/map/stall_bhaiya.gd")

const HOUSE_COLORS: Array[Color] = [
	Color(0.87, 0.77, 0.62, 1.0),
	Color(0.75, 0.84, 0.76, 1.0),
	Color(0.74, 0.82, 0.88, 1.0),
	Color(0.86, 0.69, 0.62, 1.0),
	Color(0.90, 0.85, 0.68, 1.0),
]

const TANK_COLORS: Array[Color] = [
	Color(0.11, 0.46, 0.78, 1.0),
	Color(0.15, 0.16, 0.19, 1.0),
	Color(0.10, 0.58, 0.46, 1.0),
]

const STALL_COLORS: Array[Color] = [
	Color(0.16, 0.44, 0.76, 1.0),
	Color(0.86, 0.42, 0.14, 1.0),
	Color(0.16, 0.56, 0.34, 1.0),
	Color(0.74, 0.24, 0.28, 1.0),
]


func build_map() -> void:
	var ground_layer := Node2D.new()
	ground_layer.name = "GroundLayer"
	add_child(ground_layer)

	var entities_layer := Node2D.new()
	entities_layer.name = "EntitiesLayer"
	entities_layer.y_sort_enabled = true
	add_child(entities_layer)

	_build_ground_chunks(ground_layer)
	_build_boundary_walls()
	_build_railway_station_and_gates(entities_layer)
	_build_market(entities_layer)
	_build_park(entities_layer)
	_build_street_autos(entities_layer)
	_build_houses(entities_layer)


func _build_ground_chunks(parent: Node2D) -> void:
	var c_size := ColonyData.CHUNK_SIZE
	for gx in range(ColonyData.CHUNK_COUNT):
		for gy in range(ColonyData.CHUNK_COUNT):
			var chunk := GroundChunkScript.new()
			chunk.name = "Chunk_%d_%d" % [gx, gy]
			chunk.setup(Rect2(gx * c_size, gy * c_size, c_size, c_size))
			parent.add_child(chunk)


func _build_boundary_walls() -> void:
	var s := ColonyData.MAP_SIZE
	var thickness := 200.0
	var walls := [
		Rect2(-thickness, -thickness, s + thickness * 2.0, thickness),
		Rect2(-thickness, s, s + thickness * 2.0, thickness),
		Rect2(-thickness, 0.0, thickness, s),
		Rect2(s, 0.0, thickness, s),
	]
	for w_rect in walls:
		var body := StaticBody2D.new()
		body.position = w_rect.get_center()
		var shape := CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = w_rect.size
		shape.shape = rect_shape
		body.add_child(shape)
		add_child(body)


func _build_railway_station_and_gates(entities: Node2D) -> void:
	var platform := ColonyPropScript.new()
	platform.configure(
		ColonyPropScript.PropType.PLATFORM,
		ColonyData.STATION_RECT.get_center(),
		ColonyData.STATION_RECT.size,
		Color(0.7, 0.7, 0.7)
	)
	entities.add_child(platform)

	for rx in ColonyData.MAIN_ROADS:
		var left_gate := ColonyPropScript.new()
		left_gate.configure(
			ColonyPropScript.PropType.CROSSING_GATE,
			Vector2(rx - 290.0, ColonyData.RAILWAY_Y - 210.0),
			Vector2(140.0, 24.0),
			Color.YELLOW
		)
		entities.add_child(left_gate)

		var right_gate := ColonyPropScript.new()
		right_gate.configure(
			ColonyPropScript.PropType.CROSSING_GATE,
			Vector2(rx + 290.0, ColonyData.RAILWAY_Y + 210.0),
			Vector2(140.0, 24.0),
			Color.YELLOW
		)
		entities.add_child(right_gate)


func _build_market(entities: Node2D) -> void:
	var m := ColonyData.MARKET_RECT
	var cols := 5
	var rows := 4
	var start := m.position + Vector2(620.0, 640.0)
	var step := Vector2(640.0, 740.0)
	var bhaiya_specs: Array[Dictionary] = [
		{"r": 0, "c": 0, "name": "Raju Bhaiya", "title": "Sabzi & Kirana", "col": Color(0.92, 0.42, 0.14)},
		{"r": 0, "c": 2, "name": "Sharma Ji", "title": "Chai & Nashta", "col": Color(0.14, 0.56, 0.42)},
		{"r": 1, "c": 1, "name": "Mishra Bhaiya", "title": "General Store", "col": Color(0.18, 0.44, 0.78)},
		{"r": 2, "c": 0, "name": "Babloo Bhaiya", "title": "Sports & Patakha", "col": Color(0.84, 0.22, 0.34)},
		{"r": 2, "c": 2, "name": "Pappu Bhaiya", "title": "Mirchi & Masala", "col": Color(0.88, 0.62, 0.12)},
	]
	var idx := 0
	for r in range(rows):
		for c in range(cols):
			var pos := start + Vector2(c * step.x, r * step.y)
			var stall := ColonyPropScript.new()
			var awning_col := STALL_COLORS[idx % STALL_COLORS.size()]
			stall.configure(
				ColonyPropScript.PropType.MARKET_STALL,
				pos,
				Vector2(300.0, 175.0),
				awning_col,
				Color(0.95, 0.93, 0.88, 1.0)
			)
			entities.add_child(stall)
			for spec: Dictionary in bhaiya_specs:
				if int(spec["r"]) == r and int(spec["c"]) == c:
					var bhaiya := StallBhaiyaScript.new()
					entities.add_child(bhaiya)
					bhaiya.setup(pos + Vector2(182.0, 26.0), String(spec["name"]), String(spec["title"]), spec["col"])
			idx += 1

	# Roadside Chai & Kirana corner stall just northeast of Central Chowk
	var chowk_stall := ColonyPropScript.new()
	var chowk_pos := Vector2(16780.0, 15600.0)
	chowk_stall.configure(
		ColonyPropScript.PropType.MARKET_STALL,
		chowk_pos,
		Vector2(280.0, 165.0),
		STALL_COLORS[1],
		Color(0.95, 0.93, 0.88, 1.0)
	)
	entities.add_child(chowk_stall)
	var chowk_bhaiya := StallBhaiyaScript.new()
	entities.add_child(chowk_bhaiya)
	chowk_bhaiya.setup(chowk_pos + Vector2(170.0, 24.0), "Chacha Bhaiya", "Chowk Chai & Kirana", Color(0.92, 0.42, 0.14))


func _build_park(entities: Node2D) -> void:
	var center := ColonyData.PARK_RECT.get_center()
	var gazebo := ColonyPropScript.new()
	gazebo.configure(
		ColonyPropScript.PropType.GAZEBO,
		center,
		Vector2(270.0, 270.0),
		Color(0.76, 0.40, 0.27, 1.0),
		Color(0.88, 0.62, 0.34, 1.0)
	)
	entities.add_child(gazebo)

	var tree_count := 18
	for i in range(tree_count):
		var angle := (float(i) / float(tree_count)) * TAU
		var dist := 1840.0 if i % 2 == 0 else 1100.0
		var t_pos := center + Vector2.from_angle(angle) * dist
		var tree := ColonyPropScript.new()
		tree.configure(
			ColonyPropScript.PropType.TREE,
			t_pos,
			Vector2(230.0, 230.0),
			Color(0.24, 0.50, 0.22, 1.0)
		)
		entities.add_child(tree)

	for b in range(4):
		var angle := float(b) * PI * 0.5 + PI * 0.25
		var bench := ColonyPropScript.new()
		bench.configure(
			ColonyPropScript.PropType.BENCH,
			center + Vector2.from_angle(angle) * 520.0,
			Vector2(140.0, 48.0),
			Color.BROWN
		)
		entities.add_child(bench)


func _build_street_autos(entities: Node2D) -> void:
	var auto_spots: Array[Vector2] = [
		Vector2(16460.0, 15540.0),
		Vector2(15940.0, 16860.0),
		Vector2(16660.0, 12600.0),
		Vector2(16480.0, 8680.0),
		Vector2(10540.0, 16460.0),
		Vector2(21860.0, 16460.0),
	]
	for spot in auto_spots:
		var auto := ColonyPropScript.new()
		auto.configure(
			ColonyPropScript.PropType.AUTO_RICKSHAW,
			spot,
			Vector2(118.0, 68.0),
			Color.GREEN
		)
		entities.add_child(auto)


func _build_houses(entities: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260401
	var c_size := ColonyData.CHUNK_SIZE

	var quad_offsets: Array[Vector2] = [
		Vector2(1450.0, 1450.0),
		Vector2(3950.0, 1450.0),
		Vector2(1450.0, 3950.0),
		Vector2(3950.0, 3950.0),
	]

	for gx in range(ColonyData.CHUNK_COUNT):
		for gy in range(ColonyData.CHUNK_COUNT):
			var block_origin := Vector2(gx * c_size, gy * c_size)
			for q_off in quad_offsets:
				var cluster_center := block_origin + q_off
				var check_rect := Rect2(cluster_center - Vector2(900.0, 800.0), Vector2(1800.0, 1600.0))
				if _overlaps_special_zone(check_rect):
					continue

				var offsets := [Vector2(-460.0, -240.0), Vector2(460.0, 240.0)]
				for h_off in offsets:
					var house_pos: Vector2 = cluster_center + h_off + Vector2(
						rng.randf_range(-80.0, 80.0),
						rng.randf_range(-60.0, 60.0)
					)
					var house_size := Vector2(
						rng.randf_range(520.0, 680.0),
						rng.randf_range(360.0, 460.0)
					)
					var house := ColonyPropScript.new()
					house.configure(
						ColonyPropScript.PropType.HOUSE,
						house_pos,
						house_size,
						HOUSE_COLORS[rng.randi() % HOUSE_COLORS.size()],
						TANK_COLORS[rng.randi() % TANK_COLORS.size()],
						rng.randf() > 0.18,
						rng.randf() > 0.45
					)
					entities.add_child(house)


func _overlaps_special_zone(rect: Rect2) -> bool:
	return (
		rect.intersects(ColonyData.MARKET_RECT.grow(240.0))
		or rect.intersects(ColonyData.PARK_RECT.grow(240.0))
		or rect.intersects(ColonyData.RAILWAY_RECT.grow(360.0))
		or rect.intersects(ColonyData.STATION_RECT.grow(240.0))
		or rect.intersects(ColonyData.CHOWK_RECT.grow(300.0))
	)
