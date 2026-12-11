extends Node
## Manages the player's 3 inventory slots, active slot selection, and stone ammo.

signal inventory_changed(slots: Array, active_slot: int, stones_ammo: int)

const ItemDB := preload("res://scripts/items/item_database.gd")
const MAX_SLOTS: int = 3

var slots: Array[Dictionary] = []
var active_slot: int = 0
var stones_ammo: int = 0


func _ready() -> void:
	slots.clear()
	for i in range(MAX_SLOTS):
		slots.append({})
	# Start with infinite Chappal in Slot 1
	slots[0] = {"id": "chappal", "count": 1, "infinite": true}
	emit_changed()


func emit_changed() -> void:
	inventory_changed.emit(slots, active_slot, stones_ammo)


func select_slot(index: int) -> void:
	var clamped: int = clampi(index, 0, MAX_SLOTS - 1)
	if clamped != active_slot:
		active_slot = clamped
		emit_changed()


func cycle_slot(step: int) -> void:
	active_slot = (active_slot + step + MAX_SLOTS) % MAX_SLOTS
	emit_changed()


func get_active_slot_data() -> Dictionary:
	if active_slot >= 0 and active_slot < slots.size():
		return slots[active_slot]
	return {}


func get_active_item_def() -> Dictionary:
	var slot_data: Dictionary = get_active_slot_data()
	if slot_data.is_empty():
		return {}
	return ItemDB.get_item(String(slot_data.get("id", "")))


func pickup_item(item_id: String, count: int) -> Dictionary:
	var def: Dictionary = ItemDB.get_item(item_id)
	if def.is_empty():
		return {"picked": false, "swapped_id": "", "swapped_count": 0}

	var category: String = String(def.get("category", ""))
	if category == "ammo":
		stones_ammo += maxi(1, count)
		emit_changed()
		return {"picked": true, "swapped_id": "", "swapped_count": 0}

	var stackable: bool = category in ["grenade", "smoke_slow", "heal"]
	if stackable:
		for i in range(MAX_SLOTS):
			if String(slots[i].get("id", "")) == item_id:
				slots[i]["count"] = int(slots[i].get("count", 0)) + maxi(1, count)
				active_slot = i
				emit_changed()
				return {"picked": true, "swapped_id": "", "swapped_count": 0}

	# Fill first empty slot
	for i in range(MAX_SLOTS):
		if slots[i].is_empty():
			slots[i] = {
				"id": item_id,
				"count": maxi(1, count),
				"infinite": bool(def.get("infinite", false)),
			}
			active_slot = i
			emit_changed()
			return {"picked": true, "swapped_id": "", "swapped_count": 0}

	# All 3 slots full: swap with currently selected slot
	var old: Dictionary = slots[active_slot]
	var swapped_id: String = String(old.get("id", ""))
	var swapped_count: int = int(old.get("count", 1))
	slots[active_slot] = {
		"id": item_id,
		"count": maxi(1, count),
		"infinite": bool(def.get("infinite", false)),
	}
	emit_changed()
	return {"picked": true, "swapped_id": swapped_id, "swapped_count": swapped_count}


func consume_active_item() -> void:
	if active_slot < 0 or active_slot >= slots.size():
		return
	var slot_data: Dictionary = slots[active_slot]
	if slot_data.is_empty() or bool(slot_data.get("infinite", false)):
		return
	var next_count: int = int(slot_data.get("count", 1)) - 1
	if next_count <= 0:
		slots[active_slot] = {}
	else:
		slot_data["count"] = next_count
	emit_changed()


func consume_stone() -> bool:
	if stones_ammo <= 0:
		return false
	stones_ammo -= 1
	emit_changed()
	return true
