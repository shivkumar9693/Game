extends RefCounted
## Holds persistent Story Mode progression, wallet, chosen city, and camera mode.

const STATES_PATH := "res://data/india_states.json"

static var wallet_rupees: int = 6000
static var is_fpp_mode: bool = false
static var selected_city: Dictionary = {}
static var pg_rent_paid: bool = false
static var has_room_key: bool = false
static var pg_room_entered: bool = false
static var park_visited: bool = false
static var rented_pg_type: String = ""
static var inventory_weapons: Array[String] = ["fist"]
static var snacks_bought: Array[String] = []
static var fights_joined: int = 0

static var _states_cache: Array[Dictionary] = []


static func reset_story() -> void:
	wallet_rupees = 6000
	pg_rent_paid = false
	has_room_key = false
	pg_room_entered = false
	park_visited = false
	rented_pg_type = ""
	inventory_weapons = ["fist"]
	snacks_bought = []
	fights_joined = 0
	var all_states := get_all_states()
	if not all_states.is_empty():
		selected_city = all_states[5] # Default New Delhi until player picks at Patna Station


static func get_all_states() -> Array[Dictionary]:
	if not _states_cache.is_empty():
		return _states_cache
	if not FileAccess.file_exists(STATES_PATH):
		return _states_cache
	var f := FileAccess.open(STATES_PATH, FileAccess.READ)
	if f == null:
		return _states_cache
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				_states_cache.append(item)
	return _states_cache


static func add_weapon(weapon_id: String) -> void:
	if not inventory_weapons.has(weapon_id):
		inventory_weapons.append(weapon_id)


static func spend_rupees(amount: int) -> bool:
	if amount < 0 or wallet_rupees < amount:
		return false
	wallet_rupees -= amount
	return true
