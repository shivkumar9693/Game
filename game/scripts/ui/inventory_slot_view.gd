extends Button
## Custom inventory slot button that draws its weapon icon, slot index, and count.

const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")

var slot_index: int = 0
var item_id: String = ""
var short_name: String = "Empty"
var count_text: String = ""
var is_active: bool = false
var tint_color: Color = Color(0.18, 0.20, 0.24, 1.0)


func set_slot_data(idx: int, id: String, label_name: String, count_str: String, active: bool, tint: Color) -> void:
	slot_index = idx
	item_id = id
	short_name = label_name
	count_text = count_str
	is_active = active
	tint_color = tint
	text = ""
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg_col := Color(0.09, 0.10, 0.12, 0.72) if item_id == "" else Color(tint_color.r * 0.35, tint_color.g * 0.35, tint_color.b * 0.35, 0.88)
	if is_active:
		bg_col = bg_col.lightened(0.12)

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2 if is_active else 1)
	sb.border_color = Color(0.98, 0.78, 0.24, 1.0) if is_active else Color(1.0, 0.95, 0.86, 0.28)
	sb.draw(get_canvas_item(), rect)

	# Slot number badge
	draw_string(
		ThemeDB.fallback_font,
		Vector2(8.0, 16.0),
		"%d" % (slot_index + 1),
		HORIZONTAL_ALIGNMENT_LEFT,
		24.0,
		12,
		Color(0.98, 0.80, 0.32, 1.0) if is_active else Color(0.82, 0.82, 0.84, 0.75)
	)

	# Count / ammo badge in top-right
	if count_text != "":
		draw_string(
			ThemeDB.fallback_font,
			Vector2(size.x - 56.0, 16.0),
			count_text,
			HORIZONTAL_ALIGNMENT_RIGHT,
			48.0,
			12,
			Color(0.98, 0.96, 0.90, 0.95)
		)

	# Weapon icon
	if item_id != "":
		WeaponIconDrawer.draw_item(self, Vector2(size.x * 0.5, 29.0), item_id, 1.05, 0.0)

	# Item name along bottom
	var name_col := Color(1.0, 0.98, 0.94, 0.96) if item_id != "" else Color(0.70, 0.72, 0.75, 0.65)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(4.0, size.y - 8.0),
		short_name,
		HORIZONTAL_ALIGNMENT_CENTER,
		size.x - 8.0,
		13,
		name_col
	)
