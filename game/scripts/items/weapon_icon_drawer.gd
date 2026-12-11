extends RefCounted
## Shared procedural icon drawer for all Gully Royale weapons, items, and ammo.


static func draw_item(canvas: CanvasItem, pos: Vector2, item_id: String, scale_f: float = 1.0, rot: float = 0.0) -> void:
	canvas.draw_set_transform(pos, rot, Vector2(scale_f, scale_f))
	match item_id:
		"chappal":
			_draw_chappal(canvas)
		"cricket_bat":
			_draw_cricket_bat(canvas)
		"gulel":
			_draw_gulel(canvas)
		"cooker_grenade":
			_draw_cooker(canvas)
		"chilli_bomb":
			_draw_chilli_bomb(canvas)
		"chai_cup":
			_draw_chai_cup(canvas)
		"stones":
			_draw_stones(canvas)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_chappal(canvas: CanvasItem) -> void:
	# Realistic Hawai chappal (contoured rubber sole + white top deck + blue Y-strap)
	var sole_pts := PackedVector2Array([
		Vector2(-15.0, -4.0),
		Vector2(-12.0, -7.5),
		Vector2(2.0, -8.5),
		Vector2(14.0, -6.5),
		Vector2(16.5, 0.0),
		Vector2(14.0, 6.5),
		Vector2(2.0, 8.0),
		Vector2(-12.0, 7.0),
		Vector2(-15.0, 3.5),
	])
	# Blue rubber outsole rim
	canvas.draw_colored_polygon(sole_pts, Color(0.12, 0.36, 0.64, 1.0))
	# Cream/white foam footbed inset
	var top_pts := PackedVector2Array()
	for p: Vector2 in sole_pts:
		top_pts.append(p * 0.84)
	canvas.draw_colored_polygon(top_pts, Color(0.95, 0.94, 0.90, 1.0))
	# Classic V / Y rubber toe-post strap
	canvas.draw_line(Vector2(7.5, 0.0), Vector2(-3.5, -6.2), Color(0.11, 0.34, 0.62, 1.0), 3.0, true)
	canvas.draw_line(Vector2(7.5, 0.0), Vector2(-3.5, 6.2), Color(0.11, 0.34, 0.62, 1.0), 3.0, true)
	canvas.draw_circle(Vector2(7.5, 0.0), 2.3, Color(0.08, 0.25, 0.48, 1.0))


static func _draw_cricket_bat(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(Vector2.ZERO, -0.55, Vector2.ONE)
	# Willow blade with lighter face & darker side bevel
	canvas.draw_rect(Rect2(-15.0, -5.0, 22.0, 10.0), Color(0.76, 0.56, 0.30, 1.0))
	canvas.draw_rect(Rect2(-15.0, -4.5, 22.0, 5.5), Color(0.90, 0.72, 0.44, 1.0))
	# Classic red/black sticker band across blade
	canvas.draw_rect(Rect2(-7.0, -4.5, 5.0, 9.0), Color(0.80, 0.20, 0.16, 1.0))
	# Cane splice + rubber-taped grip handle
	canvas.draw_rect(Rect2(7.0, -2.2, 11.0, 4.4), Color(0.16, 0.18, 0.22, 1.0))
	canvas.draw_rect(Rect2(10.0, -2.2, 2.5, 4.4), Color(0.22, 0.65, 0.46, 1.0))
	canvas.draw_rect(Rect2(14.5, -2.2, 2.5, 4.4), Color(0.22, 0.65, 0.46, 1.0))


static func _draw_gulel(canvas: CanvasItem) -> void:
	# Polished wooden Y-slingshot with rubber bands and leather pouch
	canvas.draw_line(Vector2(0.0, 13.0), Vector2(0.0, 0.0), Color(0.46, 0.28, 0.16, 1.0), 4.8, true)
	canvas.draw_line(Vector2(0.0, 1.0), Vector2(-9.0, -10.0), Color(0.52, 0.32, 0.18, 1.0), 4.0, true)
	canvas.draw_line(Vector2(0.0, 1.0), Vector2(9.0, -10.0), Color(0.52, 0.32, 0.18, 1.0), 4.0, true)
	# Elastic surgical rubber bands + stone pouch
	canvas.draw_line(Vector2(-9.0, -10.0), Vector2(0.0, -3.0), Color(0.84, 0.52, 0.18, 1.0), 2.2, true)
	canvas.draw_line(Vector2(9.0, -10.0), Vector2(0.0, -3.0), Color(0.84, 0.52, 0.18, 1.0), 2.2, true)
	canvas.draw_circle(Vector2(0.0, -3.0), 3.4, Color(0.28, 0.18, 0.12, 1.0))


static func _draw_cooker(canvas: CanvasItem) -> void:
	# Stainless-steel pressure cooker with bakelite handle, lid rim, and whistle weight
	canvas.draw_rect(Rect2(-17.0, -2.5, 9.0, 5.0), Color(0.14, 0.15, 0.17, 1.0))
	canvas.draw_rect(Rect2(8.0, -2.0, 7.0, 4.0), Color(0.14, 0.15, 0.17, 1.0))
	canvas.draw_circle(Vector2.ZERO, 11.5, Color(0.58, 0.62, 0.68, 1.0))
	canvas.draw_circle(Vector2(-1.5, -1.5), 9.2, Color(0.80, 0.84, 0.89, 1.0))
	canvas.draw_arc(Vector2.ZERO, 9.5, 0.0, TAU, 24, Color(0.42, 0.45, 0.50, 1.0), 1.4, true)
	# Red gasket hint & metal whistle weight
	canvas.draw_circle(Vector2(0.0, -2.0), 3.5, Color(0.24, 0.26, 0.30, 1.0))
	canvas.draw_circle(Vector2(-0.5, -2.5), 1.6, Color(0.90, 0.92, 0.95, 1.0))


static func _draw_chilli_bomb(canvas: CanvasItem) -> void:
	# Bright red mirchi powder pouch / chilli cluster with green stem & spice dust
	canvas.draw_circle(Vector2(-4.0, 4.0), 3.0, Color(0.86, 0.22, 0.12, 0.45))
	canvas.draw_circle(Vector2(6.0, 5.0), 2.5, Color(0.92, 0.32, 0.14, 0.45))
	# Tied red paper/cloth mirchi packet + curved red chillies
	canvas.draw_circle(Vector2(0.0, 1.5), 9.5, Color(0.78, 0.14, 0.10, 1.0))
	canvas.draw_circle(Vector2(-2.0, -0.5), 6.5, Color(0.92, 0.24, 0.16, 1.0))
	# Green mirchi stem & yellow fuse tie
	canvas.draw_line(Vector2(0.0, -7.0), Vector2(4.0, -13.0), Color(0.22, 0.62, 0.22, 1.0), 2.8, true)
	canvas.draw_rect(Rect2(-4.0, -8.5, 8.0, 2.5), Color(0.96, 0.78, 0.20, 1.0))


static func _draw_chai_cup(canvas: CanvasItem) -> void:
	# Authentic terracotta kulhad / cutting chai glass with steaming masala chai
	var cup_pts := PackedVector2Array([
		Vector2(-8.0, -6.0),
		Vector2(8.0, -6.0),
		Vector2(5.5, 8.0),
		Vector2(-5.5, 8.0),
	])
	canvas.draw_colored_polygon(cup_pts, Color(0.76, 0.43, 0.26, 1.0))
	canvas.draw_rect(Rect2(-6.5, -5.0, 13.0, 3.5), Color(0.82, 0.56, 0.30, 1.0))
	# Steam wisps
	canvas.draw_line(Vector2(-2.5, -8.0), Vector2(-3.5, -13.0), Color(1.0, 0.98, 0.94, 0.75), 1.5, true)
	canvas.draw_line(Vector2(2.5, -8.0), Vector2(3.5, -14.0), Color(1.0, 0.98, 0.94, 0.75), 1.5, true)


static func _draw_stones(canvas: CanvasItem) -> void:
	canvas.draw_circle(Vector2(-5.5, 3.0), 4.6, Color(0.42, 0.45, 0.49, 1.0))
	canvas.draw_circle(Vector2(4.8, 3.5), 4.2, Color(0.52, 0.55, 0.59, 1.0))
	canvas.draw_circle(Vector2(0.0, -4.0), 4.5, Color(0.36, 0.39, 0.43, 1.0))
	canvas.draw_circle(Vector2(-1.2, -5.2), 1.8, Color(0.68, 0.71, 0.75, 1.0))
