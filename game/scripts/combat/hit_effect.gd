extends Node2D
## Short-lived visual impact sparks, bat swooshes, slap bursts, and heal rings.

var effect_type: String = "bat_hit"
var aim_angle: float = 0.0
var _elapsed: float = 0.0
var _duration: float = 0.24
var _sparks: Array[Dictionary] = []


func setup(pos: Vector2, type_name: String, angle: float = 0.0) -> void:
	global_position = pos
	effect_type = type_name
	aim_angle = angle
	z_index = 40

	if effect_type == "bat_swing":
		_duration = 0.20
	elif effect_type == "heal_chai":
		_duration = 0.45
	else:
		_duration = 0.24
		var count: int = 8 if effect_type == "bat_hit" else 6
		for i in range(count):
			var ang: float = (float(i) / float(count)) * TAU + randf_range(-0.2, 0.2)
			_sparks.append({
				"dir": Vector2.from_angle(ang),
				"spd": randf_range(95.0, 190.0),
				"len": randf_range(7.0, 14.0),
			})
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var inv: float = 1.0 - p

	if effect_type == "bat_swing":
		var sweep: float = lerpf(aim_angle - 1.05, aim_angle + 1.05, minf(p * 1.35, 1.0))
		draw_arc(Vector2.ZERO, lerpf(46.0, 68.0, p), aim_angle - 1.05, sweep, 20, Color(1.0, 0.94, 0.70, inv * 0.72), 14.0 * inv, true)
		draw_arc(Vector2.ZERO, lerpf(54.0, 74.0, p), aim_angle - 0.9, sweep, 18, Color(1.0, 1.0, 1.0, inv * 0.85), 5.0 * inv, true)
		return

	if effect_type == "heal_chai":
		var r: float = lerpf(16.0, 52.0, p)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.24, 0.92, 0.50, inv * 0.85), 4.0 * inv, true)
		draw_arc(Vector2(0.0, -p * 26.0), r * 0.65, 0.0, TAU, 24, Color(1.0, 0.88, 0.42, inv * 0.70), 2.5, true)
		return

	var base_col := Color(1.0, 0.86, 0.34, inv) if effect_type == "bat_hit" else (
		Color(1.0, 0.56, 0.24, inv) if effect_type == "chappal_slap" else Color(0.86, 0.88, 0.92, inv)
	)
	draw_circle(Vector2.ZERO, lerpf(8.0, 32.0, p), Color(base_col.r, base_col.g, base_col.b, inv * 0.35))
	draw_arc(Vector2.ZERO, lerpf(10.0, 38.0, p), 0.0, TAU, 24, base_col, 3.0 * inv, true)

	for sp: Dictionary in _sparks:
		var d: Vector2 = sp["dir"]
		var spd: float = float(sp["spd"])
		var slen: float = float(sp["len"]) * inv
		var start_p: Vector2 = d * (spd * _elapsed * 0.6)
		draw_line(start_p, start_p + d * slen, base_col, 2.8 * inv, true)
