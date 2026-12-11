extends Node2D
## Draws distinct 2.5D visuals for each desi bot personality + overhead UI & chilli tears.

const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")

const SKIN := Color(0.74, 0.52, 0.37, 1.0)
const SKIN_SH := Color(0.56, 0.37, 0.25, 1.0)

var personality: String = "hostel_boy"
var display_name: String = "Bot"
var weapon_id: String = "cricket_bat"
var shirt_color: Color = Color(0.22, 0.36, 0.58, 1.0)
var aim_angle: float = 0.0
var walk_phase: float = 0.0
var is_moving: bool = false
var hp: int = 100
var max_hp: int = 100
var hit_flash: float = 0.0
var is_chilli_crying: bool = false
var cry_anim: float = 0.0
var bubble_text: String = ""


func _draw() -> void:
	var fwd := Vector2.from_angle(aim_angle)
	var side := Vector2(-fwd.y, fwd.x)
	var bob: float = absf(cos(walk_phase)) * 1.4 if is_moving else 0.0
	var stride: float = sin(walk_phase) * 5.5 if is_moving else 0.0
	var kid_scale: float = 0.86 if personality == "chintu" else 1.0

	# Ground shadow
	_draw_ellipse(Vector2(2.0, 14.0), 0.0, Vector2(16.0 * kid_scale, 8.5 * kid_scale), Color(0.05, 0.06, 0.08, 0.24))

	# Doodhwala rides a bicycle with twin silver milk cans!
	if personality == "doodhwala":
		_draw_bicycle(aim_angle, fwd, side)

	# Legs
	var l_foot := Vector2(0.0, 11.0 * kid_scale) + side * 4.5 + fwd * stride
	var r_foot := Vector2(0.0, 11.0 * kid_scale) - side * 4.5 - fwd * stride
	if personality != "doodhwala":
		draw_line(Vector2(0.0, 2.0 - bob) + side * 4.5, l_foot, Color(0.18, 0.20, 0.24, 1.0), 5.4, true)
		draw_line(Vector2(0.0, 2.0 - bob) - side * 4.5, r_foot, Color(0.18, 0.20, 0.24, 1.0), 5.4, true)
		draw_circle(l_foot, 2.6, Color(0.16, 0.16, 0.18, 1.0))
		draw_circle(r_foot, 2.6, Color(0.16, 0.16, 0.18, 1.0))

	# Torso
	var torso := Vector2(0.0, -7.5 * kid_scale - bob)
	var body_col := Color(1.0, 0.55, 0.45, 1.0) if hit_flash > 0.0 else shirt_color
	_draw_ellipse(torso, aim_angle, Vector2(8.5 * kid_scale, 13.8 * kid_scale), body_col)
	_draw_ellipse(torso + Vector2(-1.2, -1.4), aim_angle, Vector2(5.5 * kid_scale, 9.6 * kid_scale), body_col.lightened(0.15))

	# Aunty golden saree pallu stripe
	if personality == "aunty":
		draw_line(torso - side * 11.0, torso + side * 11.0, Color(0.95, 0.78, 0.24, 0.9), 3.0, true)

	# Head
	var head := torso + Vector2(0.0, -7.2 * kid_scale)
	draw_circle(head + Vector2(0.0, 3.0), 4.2 * kid_scale, SKIN_SH)
	_draw_ellipse(head, aim_angle, Vector2(8.4 * kid_scale, 7.2 * kid_scale), SKIN)

	# Hair / Specs / Bun by personality
	if personality == "sharma_uncle":
		# Receding grey hair + reading glasses
		_draw_ellipse(head - fwd * 2.2 + Vector2(0.0, -1.2), aim_angle, Vector2(5.6, 6.2), Color(0.76, 0.77, 0.80, 1.0))
		draw_circle(head + fwd * 5.2 + side * 2.4, 2.0, Color(0.88, 0.94, 0.98, 0.9))
		draw_circle(head + fwd * 5.2 - side * 2.4, 2.0, Color(0.88, 0.94, 0.98, 0.9))
	elif personality == "aunty":
		_draw_ellipse(head - fwd * 1.4 + Vector2(0.0, -1.5), aim_angle, Vector2(7.0, 6.8), Color(0.12, 0.10, 0.10, 1.0))
		draw_circle(head - fwd * 7.5 + Vector2(0.0, -1.0), 4.0, Color(0.14, 0.11, 0.11, 1.0))
		draw_circle(head - fwd * 7.5 + Vector2(0.0, -2.5), 2.0, Color(0.96, 0.86, 0.72, 1.0))
	else:
		_draw_ellipse(head - fwd * 1.5 + Vector2(0.0, -1.5), aim_angle, Vector2(7.2 * kid_scale, 6.8 * kid_scale), Color(0.12, 0.10, 0.09, 1.0))

	# Arms: chilli eye-rubbing OR holding weapon
	if is_chilli_crying:
		var specks: Array[Vector2] = [torso + Vector2(-4.0, -2.0), torso + Vector2(5.0, 2.0), head + Vector2(-3.0, 1.0)]
		for sp: Vector2 in specks:
			draw_circle(sp, 2.2, Color(0.88, 0.18, 0.10, 0.85))
		var tear_y: float = fmod(cry_anim * 22.0, 10.0)
		draw_circle(head + Vector2(-3.0, 3.0 + tear_y), 1.8, Color(0.42, 0.82, 1.0, 0.92))
		draw_circle(head + Vector2(3.0, 3.0 + fmod(tear_y + 5.0, 10.0)), 1.8, Color(0.42, 0.82, 1.0, 0.92))
		var rub: float = sin(cry_anim * 15.0) * 3.5
		draw_line(torso + side * 11.0, head + Vector2(-3.5 + rub, 1.5), SKIN, 4.0, true)
		draw_line(torso - side * 11.0, head + Vector2(3.5 - rub, 1.5), SKIN, 4.0, true)
	else:
		var l_hand := torso + side * 10.5 + fwd * (9.0 - stride * 0.35)
		var r_hand := torso - side * 10.5 + fwd * (10.0 + stride * 0.35)
		draw_line(torso + side * 10.5, l_hand, SKIN, 3.8, true)
		draw_line(torso - side * 10.5, r_hand, SKIN, 3.8, true)
		draw_circle(l_hand, 2.4, SKIN)
		draw_circle(r_hand, 2.4, SKIN)
		var icon_id: String = "chappal" if weapon_id == "chappal_melee" else weapon_id
		WeaponIconDrawer.draw_item(self, r_hand + fwd * 6.0, icon_id, 0.78, aim_angle)

	# Overhead HP & Nameplate
	var ui_y: float = -46.0
	var bar_w: float = 58.0
	var card := Rect2(-bar_w * 0.5 - 4.0, ui_y - 14.0, bar_w + 8.0, 22.0)
	draw_rect(card, Color(0.08, 0.09, 0.11, 0.78))
	draw_rect(card, Color(1.0, 0.92, 0.80, 0.25), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-38.0, ui_y - 4.0), display_name, HORIZONTAL_ALIGNMENT_CENTER, 76.0, 10, Color(0.98, 0.96, 0.90, 0.95))
	var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	var hp_col := Color(0.18, 0.78, 0.48, 1.0) if ratio > 0.5 else (Color(0.95, 0.68, 0.16, 1.0) if ratio > 0.25 else Color(0.90, 0.25, 0.22, 1.0))
	draw_rect(Rect2(-bar_w * 0.5, ui_y, bar_w, 5.0), Color(0.16, 0.18, 0.20, 0.95))
	draw_rect(Rect2(-bar_w * 0.5, ui_y, bar_w * ratio, 5.0), hp_col)

	if bubble_text != "":
		var b_rect := Rect2(-110.0, ui_y - 42.0, 220.0, 24.0)
		draw_rect(b_rect, Color(1.0, 0.97, 0.90, 0.96))
		draw_rect(b_rect, Color(0.75, 0.25, 0.18, 0.8), false, 1.2)
		draw_string(ThemeDB.fallback_font, Vector2(-106.0, ui_y - 25.0), bubble_text, HORIZONTAL_ALIGNMENT_CENTER, 212.0, 11, Color(0.15, 0.12, 0.12, 1.0))


func _draw_bicycle(angle: float, fwd: Vector2, side: Vector2) -> void:
	# Wheels & steel frame
	draw_line(-fwd * 18.0 + Vector2(0.0, 5.0), fwd * 18.0 + Vector2(0.0, 5.0), Color(0.18, 0.20, 0.22, 1.0), 4.0, true)
	draw_line(fwd * 12.0 + side * 11.0, fwd * 12.0 - side * 11.0, Color(0.32, 0.34, 0.38, 1.0), 3.0, true)
	# Twin silver doodh (milk) cans on rear rack
	var rear := -fwd * 14.0 + Vector2(0.0, 2.0)
	draw_circle(rear + side * 7.0, 6.2, Color(0.78, 0.82, 0.86, 1.0))
	draw_circle(rear - side * 7.0, 6.2, Color(0.78, 0.82, 0.86, 1.0))
	draw_circle(rear + side * 7.0, 3.0, Color(0.55, 0.58, 0.62, 1.0))
	draw_circle(rear - side * 7.0, 3.0, Color(0.55, 0.58, 0.62, 1.0))


func _draw_ellipse(pos: Vector2, rot: float, radii: Vector2, col: Color) -> void:
	draw_set_transform(pos, rot, Vector2(radii.x, radii.y))
	draw_circle(Vector2.ZERO, 1.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
