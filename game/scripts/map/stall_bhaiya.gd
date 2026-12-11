extends Node2D
## Friendly Indian shopkeeper NPC standing at Sabzi & Kirana Bazaar stalls.

var bhaiya_name: String = "Raju Bhaiya"
var stall_title: String = "Sabzi & Kirana Stall"
var gamchha_color: Color = Color(0.92, 0.42, 0.14, 1.0)
var is_near_player: bool = false

var _wave_time: float = 0.0


func setup(pos: Vector2, npc_name: String, title: String, cloth_col: Color) -> void:
	position = pos
	bhaiya_name = npc_name
	stall_title = title
	gamchha_color = cloth_col
	scale = Vector2(1.20, 1.20)
	add_to_group("stall_bhaiyas")
	queue_redraw()


func set_near_player(near: bool) -> void:
	if is_near_player != near:
		is_near_player = near
		queue_redraw()


func _process(delta: float) -> void:
	if is_near_player:
		_wave_time += delta * 5.0
		queue_redraw()


func _draw() -> void:
	# Shadow
	draw_circle(Vector2(2.0, 13.0), 14.0, Color(0.05, 0.05, 0.07, 0.24))

	# Legs
	draw_line(Vector2(-4.5, 2.0), Vector2(-4.5, 11.0), Color(0.22, 0.24, 0.28, 1.0), 5.0, true)
	draw_line(Vector2(4.5, 2.0), Vector2(4.5, 11.0), Color(0.22, 0.24, 0.28, 1.0), 5.0, true)

	# White cotton kurta torso
	draw_set_transform(Vector2(0.0, -7.0), PI * 0.5, Vector2(8.5, 14.0))
	draw_circle(Vector2.ZERO, 1.0, Color(0.95, 0.94, 0.90, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Colorful Indian gamchha towel draped on right shoulder
	draw_rect(Rect2(4.0, -14.0, 6.0, 14.0), gamchha_color)
	draw_rect(Rect2(4.0, -4.0, 6.0, 3.0), Color(0.98, 0.85, 0.35, 1.0))

	# Arms (waving when player approaches!)
	var wave_off: float = sin(_wave_time) * 4.0 if is_near_player else 0.0
	draw_line(Vector2(-12.0, -6.0), Vector2(-14.0, 4.0), Color(0.75, 0.53, 0.38, 1.0), 4.2, true)
	draw_line(Vector2(12.0, -6.0), Vector2(16.0, -10.0 + wave_off), Color(0.75, 0.53, 0.38, 1.0), 4.2, true)

	# Head & friendly mustache
	var head := Vector2(0.0, -16.0)
	draw_circle(head, 8.2, Color(0.75, 0.53, 0.38, 1.0))
	draw_circle(head + Vector2(0.0, -2.5), 7.4, Color(0.14, 0.12, 0.11, 1.0))
	draw_circle(head + Vector2(0.0, 1.5), 6.2, Color(0.75, 0.53, 0.38, 1.0))
	draw_line(head + Vector2(-3.5, 4.2), head + Vector2(3.5, 4.2), Color(0.12, 0.10, 0.10, 1.0), 2.2, true)

	# Overhead Nameplate
	var card := Rect2(-48.0, -46.0, 96.0, 18.0)
	draw_rect(card, Color(0.08, 0.09, 0.11, 0.80))
	draw_rect(card, Color(0.98, 0.78, 0.28, 0.65), false, 1.0)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-46.0, -33.0),
		bhaiya_name,
		HORIZONTAL_ALIGNMENT_CENTER,
		92.0,
		11,
		Color(1.0, 0.96, 0.86, 1.0)
	)

	if is_near_player:
		var prompt_r := Rect2(-88.0, -70.0, 176.0, 20.0)
		draw_rect(prompt_r, Color(0.99, 0.96, 0.88, 0.96))
		draw_rect(prompt_r, Color(0.06, 0.46, 0.43, 0.9), false, 1.4)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-84.0, -56.0),
			"Kya chahiye? Talk [E]",
			HORIZONTAL_ALIGNMENT_CENTER,
			168.0,
			11,
			Color(0.10, 0.14, 0.14, 1.0)
		)
