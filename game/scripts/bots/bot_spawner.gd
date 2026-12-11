extends Node
## Spawns 19 funny AI bots across Railway Colony (3 Uncles, 3 Chintus, 3 Doodhwalas, 4 Aunties, 2x3 Hostel Boys).

const BOTS_DATA_PATH := "res://data/bots.json"
const BotAIScript := preload("res://scripts/bots/bot_ai.gd")
const GameSettings := preload("res://scripts/core/game_settings.gd")
const ColonyData := preload("res://scripts/map/railway_colony_data.gd")


static func spawn_19_bots(entities_layer: Node2D, on_eliminated: Callable) -> Array[Node2D]:
	var configs: Dictionary = _load_bot_configs()
	var tuning: Dictionary = GameSettings.get_bot_tuning()
	var spawned: Array[Node2D] = []

	# 1. Find 3 houses near central colony for Sharma Uncles to camp on rooftops
	var roof_spots: Array[Vector2] = _find_rooftop_spots(entities_layer, 3)
	for i in range(3):
		var pos: Vector2 = roof_spots[i] if i < roof_spots.size() else Vector2(15400.0 + i * 900.0, 14600.0)
		var bot := _create_bot(configs, "sharma_uncle", tuning, pos, 100 + i, entities_layer, on_eliminated)
		spawned.append(bot)

	# 2. 3 Chintus (aggressive cooker grenade throwers)
	var chintu_spots: Array[Vector2] = [
		Vector2(16640.0, 16560.0),
		Vector2(18200.0, 12200.0),
		Vector2(13800.0, 15200.0),
	]
	for i in range(3):
		var bot := _create_bot(configs, "chintu", tuning, chintu_spots[i], 200 + i, entities_layer, on_eliminated)
		spawned.append(bot)

	# 3. 3 Doodhwalas (fast on bicycles)
	var doodh_spots: Array[Vector2] = [
		Vector2(15600.0, 16200.0),
		Vector2(16200.0, 12800.0),
		Vector2(16200.0, 19400.0),
	]
	for i in range(3):
		var bot := _create_bot(configs, "doodhwala", tuning, doodh_spots[i], 300 + i, entities_layer, on_eliminated)
		spawned.append(bot)

	# 4. 4 Aunties (strong chappal melee)
	var aunty_spots: Array[Vector2] = [
		Vector2(17450.0, 13400.0),
		Vector2(14200.0, 17900.0),
		Vector2(16900.0, 15900.0),
		Vector2(15600.0, 11200.0),
	]
	for i in range(4):
		var bot := _create_bot(configs, "aunty", tuning, aunty_spots[i], 400 + i, entities_layer, on_eliminated)
		spawned.append(bot)

	# 5. 6 Hostel Boys in 2 squads of 3
	var squad_anchors: Array[Vector2] = [
		Vector2(14700.0, 17100.0),
		Vector2(18400.0, 14600.0),
	]
	var offsets: Array[Vector2] = [Vector2.ZERO, Vector2(-75.0, 55.0), Vector2(75.0, 55.0)]
	for s_idx in range(squad_anchors.size()):
		var team_num: int = 500 + s_idx
		var leader: Node2D = null
		for m in range(3):
			var pos: Vector2 = squad_anchors[s_idx] + offsets[m]
			var boy := _create_bot(configs, "hostel_boy", tuning, pos, team_num, entities_layer, on_eliminated)
			if m == 0:
				leader = boy
			else:
				boy.squad_leader = leader
				boy.squad_offset = offsets[m]
			spawned.append(boy)

	return spawned


static func _create_bot(
	configs: Dictionary,
	personality_id: String,
	tuning: Dictionary,
	pos: Vector2,
	team_num: int,
	entities_layer: Node2D,
	on_eliminated: Callable
) -> CharacterBody2D:
	var cfg: Dictionary = configs.get(personality_id, {}).duplicate()
	cfg["id"] = personality_id
	var bot := BotAIScript.new()
	entities_layer.add_child(bot)
	bot.setup(cfg, tuning, pos, team_num)
	bot.set_safe_zone(ColonyData.SPAWN_POINT, 5800.0)
	bot.eliminated.connect(on_eliminated)
	return bot


static func _find_rooftop_spots(entities_layer: Node2D, needed: int) -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	for child in entities_layer.get_children():
		if child.get("prop_type") != null and int(child.get("prop_type")) == 0:
			var p: Vector2 = child.position
			var d: float = p.distance_to(ColonyData.SPAWN_POINT)
			if d > 1100.0 and d < 6400.0:
				candidates.append(p + Vector2(0.0, -28.0))
	candidates.shuffle()
	return candidates.slice(0, mini(needed, candidates.size()))


static func _load_bot_configs() -> Dictionary:
	if not FileAccess.file_exists(BOTS_DATA_PATH):
		return {}
	var f := FileAccess.open(BOTS_DATA_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	return {}
