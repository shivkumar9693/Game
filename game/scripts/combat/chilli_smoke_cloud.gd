extends Node2D
## Lingering chilli-powder smoke cloud that slows enemies inside its radius.

const DamageNumScript := preload("res://scripts/combat/damage_number.gd")

var cloud_radius: float = 175.0
var duration: float = 5.0
var slow_factor: float = 0.45
var shooter: Node2D = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _puffs: Array[Dictionary] = []


func setup(world_pos: Vector2, radius: float, dur: float, slow: float, owner_node: Node2D = null) -> void:
	global_position = world_pos
	cloud_radius = radius
	duration = dur
	slow_factor = slow
	shooter = owner_node
	z_index = 20

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(14):
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(0.0, cloud_radius * 0.62)
		_puffs.append({
			"offset": Vector2.from_angle(ang) * dist,
			"r": rng.randf_range(38.0, 66.0),
			"phase": rng.randf_range(0.0, TAU),
		})
	_apply_slow_to_targets()
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	_tick_timer += delta
	if _tick_timer >= 0.25:
		_tick_timer = 0.0
		_apply_slow_to_targets()

	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _apply_slow_to_targets() -> void:
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Node2D and is_instance_valid(node) and node != shooter:
			var target := node as Node2D
			if target.global_position.distance_to(global_position) <= cloud_radius:
				var was_slowed: bool = false
				if target.has_method("apply_chilli_effect"):
					was_slowed = bool(target.apply_chilli_effect(slow_factor, 2.2))
				elif target.has_method("apply_slow"):
					was_slowed = bool(target.apply_slow(slow_factor, 2.2))
				if was_slowed:
					var dn := DamageNumScript.new()
					get_parent().add_child(dn)
					dn.setup(target.global_position, "MIRCHI!!", Color(1.0, 0.45, 0.25, 1.0))


func _draw() -> void:
	var fade: float = 1.0 - maxf(0.0, (_elapsed - duration * 0.65) / (duration * 0.35))
	var grow: float = minf(_elapsed / 0.22, 1.0)
	draw_circle(Vector2.ZERO, cloud_radius * grow, Color(0.82, 0.22, 0.12, 0.22 * fade))
	for p: Dictionary in _puffs:
		var off: Vector2 = p["offset"]
		var pr: float = float(p["r"]) * grow
		var ph: float = float(p["phase"])
		var drift := Vector2(sin(_elapsed * 1.8 + ph), cos(_elapsed * 1.4 + ph)) * 8.0
		draw_circle(off + drift, pr, Color(0.86, 0.25, 0.14, 0.30 * fade))
		draw_circle(off - drift * 0.6, pr * 0.65, Color(0.96, 0.44, 0.20, 0.22 * fade))
	draw_arc(Vector2.ZERO, cloud_radius * grow, 0.0, TAU, 36, Color(0.95, 0.32, 0.18, 0.45 * fade), 2.0)
