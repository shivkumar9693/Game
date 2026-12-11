extends Node2D
## Spawns random weapons and items at fixed spawn points across Railway Colony.

const ColonyData := preload("res://scripts/map/railway_colony_data.gd")
const ItemDB := preload("res://scripts/items/item_database.gd")
const LootPickupScript := preload("res://scripts/items/loot_pickup.gd")


func spawn_initial_loot(entities_layer: Node2D) -> void:
	var fixed_points: Array[Vector2] = _get_fixed_spawn_points()
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# First 6 fixed points around Central Chowk guarantee one of every item + stones for testing
	var guaranteed: Array[String] = [
		"cricket_bat",
		"gulel",
		"stones",
		"cooker_grenade",
		"chilli_bomb",
		"chai_cup",
	]
	var pool: Array[String] = ItemDB.get_spawnable_ids()

	for i in range(fixed_points.size()):
		var item_id: String = guaranteed[i] if i < guaranteed.size() else pool[rng.randi() % pool.size()]
		var def: Dictionary = ItemDB.get_item(item_id)
		var count: int = 1
		if def.has("ammo_amount"):
			count = int(def["ammo_amount"])
		elif def.has("default_count"):
			count = int(def["default_count"])

		var pickup := LootPickupScript.new()
		pickup.position = fixed_points[i]
		entities_layer.add_child(pickup)
		pickup.setup(item_id, count)


func _get_fixed_spawn_points() -> Array[Vector2]:
	var points: Array[Vector2] = [
		# Central Chowk starter ring (visible within seconds of spawn)
		Vector2(16020.0, 16020.0),
		Vector2(16380.0, 16020.0),
		Vector2(16440.0, 16200.0),
		Vector2(16380.0, 16380.0),
		Vector2(16020.0, 16380.0),
		Vector2(15960.0, 16200.0),

		# Sabzi & Kirana Bazaar
		Vector2(17980.0, 12800.0),
		Vector2(18880.0, 12800.0),
		Vector2(19780.0, 14000.0),
		Vector2(17980.0, 14000.0),

		# Colony Park
		Vector2(13100.0, 18500.0),
		Vector2(13900.0, 18500.0),
		Vector2(13500.0, 17400.0),
		Vector2(13500.0, 19800.0),

		# Railway Colony Halt & Crossings
		Vector2(15600.0, 7620.0),
		Vector2(16800.0, 7620.0),
		Vector2(10800.0, 7650.0),
		Vector2(21600.0, 7650.0),
	]

	# Additional fixed spots along major colony crossroads
	for rx: float in ColonyData.MAIN_ROADS:
		for ry: float in ColonyData.MAIN_ROADS:
			var pt := Vector2(rx + 260.0, ry + 260.0)
			if pt.distance_to(ColonyData.SPAWN_POINT) > 900.0:
				points.append(pt)

	return points
