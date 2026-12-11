extends HBoxContainer
## Displays the 3 icon-rendered inventory slots and stone ammo counter.

const ItemDB := preload("res://scripts/items/item_database.gd")
const SlotViewScript := preload("res://scripts/ui/inventory_slot_view.gd")
const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")

var _slot_buttons: Array[Button] = []
var _stones_panel: Control = null
var _stones_count: int = 0
var _inventory: Node = null


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_build_slots()


func bind_inventory(inv: Node) -> void:
	_inventory = inv
	inv.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed(inv.slots, inv.active_slot, inv.stones_ammo)


func _build_slots() -> void:
	for c in get_children():
		c.queue_free()
	_slot_buttons.clear()

	for i in range(3):
		var btn := SlotViewScript.new()
		btn.custom_minimum_size = Vector2(114.0, 66.0)
		btn.focus_mode = Control.FOCUS_NONE
		var slot_idx := i
		btn.pressed.connect(func() -> void:
			if _inventory != null:
				_inventory.select_slot(slot_idx)
		)
		add_child(btn)
		_slot_buttons.append(btn)

	_stones_panel = Control.new()
	_stones_panel.custom_minimum_size = Vector2(78.0, 66.0)
	_stones_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stones_panel.draw.connect(_draw_stones_pouch)
	add_child(_stones_panel)


func _draw_stones_pouch() -> void:
	if _stones_panel == null:
		return
	var r := Rect2(Vector2.ZERO, _stones_panel.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 0.72)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.border_color = Color(1.0, 0.95, 0.85, 0.25)
	sb.draw(_stones_panel.get_canvas_item(), r)
	WeaponIconDrawer.draw_item(_stones_panel, Vector2(r.size.x * 0.5, 22.0), "stones", 1.15, 0.0)
	_stones_panel.draw_string(
		ThemeDB.fallback_font,
		Vector2(4.0, r.size.y - 10.0),
		"%d Stones" % _stones_count,
		HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x - 8.0,
		12,
		Color(0.95, 0.94, 0.90, 0.95)
	)


func _on_inventory_changed(slots: Array, active_slot: int, stones_ammo: int) -> void:
	_stones_count = stones_ammo
	if _stones_panel != null:
		_stones_panel.queue_redraw()

	for i in range(mini(3, _slot_buttons.size())):
		var btn: Button = _slot_buttons[i]
		var slot_data: Dictionary = slots[i] if i < slots.size() else {}
		var is_active: bool = (i == active_slot)

		if slot_data.is_empty():
			btn.set_slot_data(i, "", "Empty", "", is_active, Color(0.18, 0.20, 0.24))
		else:
			var item_id: String = String(slot_data.get("id", ""))
			var def: Dictionary = ItemDB.get_item(item_id)
			var short_name: String = String(def.get("short_name", item_id))
			var count_str: String = "∞" if bool(slot_data.get("infinite", false)) else "x%d" % int(slot_data.get("count", 1))
			if String(def.get("category", "")) == "ranged":
				count_str = "%d st" % stones_ammo
			elif String(def.get("category", "")) == "melee":
				count_str = "Melee"
			btn.set_slot_data(i, item_id, short_name, count_str, is_active, ItemDB.get_color(item_id))
