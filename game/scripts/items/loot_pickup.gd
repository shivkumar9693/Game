extends Area2D
## Ground loot item that displays its detailed weapon icon and pickup prompt.

const ItemDB := preload("res://scripts/items/item_database.gd")
const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")

var item_id: String = "cricket_bat"
var amount: int = 1
var is_highlighted: bool = false

var _bob_time: float = 0.0


func setup(id: String, count: int = 1) -> void:
	item_id = id
	amount = maxi(1, count)
	add_to_group("loot_pickups")
	z_index = 5

	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 48.0
	col.shape = circle
	add_child(col)
	queue_redraw()


func set_highlighted(active: bool) -> void:
	if is_highlighted != active:
		is_highlighted = active
		queue_redraw()


func _process(delta: float) -> void:
	_bob_time += delta * 3.0
	if is_highlighted:
		queue_redraw()


func _draw() -> void:
	var item_col: Color = ItemDB.get_color(item_id)
	var ring_alpha: float = 0.65 if is_highlighted else 0.30
	var ring_r: float = 34.0 if is_highlighted else 28.0
	draw_circle(Vector2.ZERO, ring_r, Color(item_col.r, item_col.g, item_col.b, ring_alpha * 0.35))
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 24, Color(1.0, 0.96, 0.85, ring_alpha), 2.0, true)

	var y_off: float = sin(_bob_time) * 2.5
	draw_circle(Vector2(1.5, 10.0), 15.0, Color(0.05, 0.05, 0.07, 0.24))
	WeaponIconDrawer.draw_item(self, Vector2(0.0, y_off), item_id, 1.35, 0.0)

	if is_highlighted:
		var def: Dictionary = ItemDB.get_item(item_id)
		var label_name: String = String(def.get("name", item_id))
		if amount > 1:
			label_name = "%s x%d" % [label_name, amount]
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-90.0, -38.0),
			"%s [E]" % label_name,
			HORIZONTAL_ALIGNMENT_CENTER,
			180.0,
			15,
			Color(1.0, 0.97, 0.88, 1.0)
		)
