extends Node2D
## Floating damage / heal / status indicator that rises and fades out.

var text_value: String = ""
var text_color: Color = Color(1.0, 0.92, 0.28, 1.0)
var _elapsed: float = 0.0
var _duration: float = 0.80


func setup(world_pos: Vector2, label_text: String, col: Color = Color(1.0, 0.92, 0.28, 1.0)) -> void:
	global_position = world_pos + Vector2(randf_range(-12.0, 12.0), -24.0)
	text_value = label_text
	text_color = col
	z_index = 50
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	position.y -= 42.0 * delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha: float = 1.0 - clampf(_elapsed / _duration, 0.0, 1.0)
	var col := Color(text_color.r, text_color.g, text_color.b, alpha)
	var shadow := Color(0.05, 0.05, 0.07, alpha * 0.85)
	draw_string(ThemeDB.fallback_font, Vector2(-59.0, 1.0), text_value, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 20, shadow)
	draw_string(ThemeDB.fallback_font, Vector2(-60.0, 0.0), text_value, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 20, col)
