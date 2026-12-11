extends Node2D
## Handles thrown chappals, gulel stones, pressure-cooker grenades, and chilli bombs.

const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")
const DamageNumScript := preload("res://scripts/combat/damage_number.gd")
const ChilliCloudScript := preload("res://scripts/combat/chilli_smoke_cloud.gd")
const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")
const HitEffectScript := preload("res://scripts/combat/hit_effect.gd")

var kind: String = "chappal"
var direction: Vector2 = Vector2.RIGHT
var speed: float = 620.0
var max_range: float = 460.0
var damage: int = 12
var self_damage: int = 0
var fuse_time: float = 1.35
var blast_radius: float = 180.0
var slow_factor: float = 0.45
var cloud_duration: float = 5.0
var shooter: Node2D = null

var _traveled: float = 0.0
var _spin: float = 0.0
var _landed: bool = false
var _fuse_elapsed: float = 0.0
var _whistle_played: bool = false
var _exploded: bool = false
var _explosion_visual_timer: float = 0.0


func setup(params: Dictionary) -> void:
	kind = String(params.get("kind", "chappal"))
	global_position = params.get("origin", Vector2.ZERO)
	direction = (params.get("direction", Vector2.RIGHT) as Vector2).normalized()
	speed = float(params.get("speed", 620.0))
	max_range = float(params.get("range", 460.0))
	damage = int(params.get("damage", 12))
	self_damage = int(params.get("self_damage", 0))
	fuse_time = float(params.get("fuse_time", 1.35))
	blast_radius = float(params.get("blast_radius", 180.0))
	slow_factor = float(params.get("slow_factor", 0.45))
	cloud_duration = float(params.get("cloud_duration", 5.0))
	shooter = params.get("shooter", null)
	z_index = 25
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _exploded:
		_explosion_visual_timer -= delta
		if _explosion_visual_timer <= 0.0:
			queue_free()
		else:
			queue_redraw()
		return

	if kind == "cooker_grenade" or kind == "chilli_bomb":
		_process_thrown_bomb(delta)
	else:
		_process_linear_projectile(delta)


func _process_linear_projectile(delta: float) -> void:
	var step: float = speed * delta
	var next_pos: Vector2 = global_position + direction * step

	# Check distance against damageable targets first (allows hitting rooftop Sharma Uncles!)
	var shooter_team: Variant = shooter.get("team_id") if shooter != null and is_instance_valid(shooter) else null
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Node2D and is_instance_valid(node) and node != shooter:
			var target := node as Node2D
			var target_team: Variant = target.get("team_id")
			if shooter_team != null and target_team != null and int(shooter_team) == int(target_team):
				continue
			if target.global_position.distance_to(next_pos) <= 28.0:
				_apply_hit(target)
				queue_free()
				return

	# Check obstacle collision via raycast
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(global_position, next_pos)
	if shooter != null and shooter is CollisionObject2D:
		ray.exclude = [(shooter as CollisionObject2D).get_rid()]
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():
		var collider: Object = hit["collider"]
		if collider is Node2D and (collider as Node2D).is_in_group("damageable"):
			_apply_hit(collider as Node2D)
		queue_free()
		return

	global_position = next_pos
	_traveled += step
	_spin += 18.0 * delta
	if _traveled >= max_range:
		queue_free()
		return
	queue_redraw()


func _process_thrown_bomb(delta: float) -> void:
	if not _landed:
		var step: float = minf(speed * delta, max_range - _traveled)
		var next_pos: Vector2 = global_position + direction * step
		var space := get_world_2d().direct_space_state
		var ray := PhysicsRayQueryParameters2D.create(global_position, next_pos)
		if shooter != null and shooter is CollisionObject2D:
			ray.exclude = [(shooter as CollisionObject2D).get_rid()]
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			_landed = true
		else:
			global_position = next_pos
			_traveled += step
			if _traveled >= max_range:
				_landed = true
	else:
		if kind == "cooker_grenade" and not _whistle_played:
			_whistle_played = true
			SfxSynth.play_cooker_whistle(get_parent())
			_spawn_popup(global_position, "PEEEEEP!", Color(1.0, 0.95, 0.72, 1.0))

	_fuse_elapsed += delta
	if _fuse_elapsed >= fuse_time:
		_detonate_bomb()
		return
	queue_redraw()


func _detonate_bomb() -> void:
	if kind == "cooker_grenade":
		SfxSynth.play_explosion(get_parent())
		if shooter != null and is_instance_valid(shooter) and shooter.has_method("add_screen_shake"):
			shooter.add_screen_shake(13.0)
		for node in get_tree().get_nodes_in_group("damageable"):
			if node is Node2D and is_instance_valid(node):
				var target := node as Node2D
				if target.global_position.distance_to(global_position) <= blast_radius:
					if target.has_method("take_damage"):
						target.take_damage(damage, "cooker_grenade", shooter)
						if target.has_method("apply_knockback"):
							target.apply_knockback((target.global_position - global_position).normalized() * 420.0)
						_spawn_popup(target.global_position, "-%d" % damage, Color(1.0, 0.42, 0.22, 1.0))
		# Optional self-splash damage so player can test Chai Cup healing easily
		if shooter != null and is_instance_valid(shooter) and self_damage > 0:
			if shooter.global_position.distance_to(global_position) <= blast_radius:
				if shooter.has_method("take_damage"):
					shooter.take_damage(self_damage)
					_spawn_popup(shooter.global_position, "-%d" % self_damage, Color(1.0, 0.30, 0.30, 1.0))
		_exploded = true
		_explosion_visual_timer = 0.32
		queue_redraw()
	elif kind == "chilli_bomb":
		SfxSynth.play_hit(get_parent())
		for node in get_tree().get_nodes_in_group("damageable"):
			if node is Node2D and is_instance_valid(node):
				var target := node as Node2D
				if target.global_position.distance_to(global_position) <= blast_radius:
					if target.has_method("take_damage"):
						target.take_damage(damage, "chilli_bomb", shooter)
						_spawn_popup(target.global_position, "-%d" % damage, Color(1.0, 0.48, 0.24, 1.0))
		var cloud := ChilliCloudScript.new()
		get_parent().add_child(cloud)
		cloud.setup(global_position, blast_radius, cloud_duration, slow_factor, shooter)
		queue_free()


func _apply_hit(target: Node2D) -> void:
	if kind == "chappal":
		SfxSynth.play_chappal_slap(get_parent())
		_spawn_hit_effect(target.global_position, "chappal_slap")
	else:
		SfxSynth.play_hit(get_parent())
		_spawn_hit_effect(target.global_position, "stone_hit")
	if shooter != null and is_instance_valid(shooter) and shooter.has_method("add_screen_shake"):
		shooter.add_screen_shake(3.5)
	if target.has_method("take_damage"):
		target.take_damage(damage, kind, shooter)
	if target.has_method("apply_knockback"):
		target.apply_knockback(direction * 220.0)
	_spawn_popup(target.global_position, "-%d" % damage, Color(1.0, 0.90, 0.28, 1.0))


func _spawn_hit_effect(pos: Vector2, effect_type: String) -> void:
	if get_parent() == null:
		return
	var fx := HitEffectScript.new()
	get_parent().add_child(fx)
	fx.setup(pos, effect_type, direction.angle())


func _spawn_popup(pos: Vector2, text_str: String, col: Color) -> void:
	if get_parent() == null:
		return
	var dn := DamageNumScript.new()
	get_parent().add_child(dn)
	dn.setup(pos, text_str, col)


func _draw() -> void:
	if _exploded:
		var p: float = 1.0 - (_explosion_visual_timer / 0.32)
		var r: float = lerpf(24.0, blast_radius, p)
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.56, 0.18, (1.0 - p) * 0.45))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(1.0, 0.85, 0.32, 1.0 - p), 5.0)
		return

	if kind == "chappal":
		draw_line(-direction * 28.0, Vector2.ZERO, Color(1.0, 0.92, 0.72, 0.35), 6.0, true)
		WeaponIconDrawer.draw_item(self, Vector2.ZERO, "chappal", 1.18, _spin)
	elif kind == "stone":
		draw_line(-direction * 34.0, Vector2.ZERO, Color(0.88, 0.90, 0.94, 0.45), 4.0, true)
		draw_circle(Vector2.ZERO, 7.0, Color(0.36, 0.38, 0.42, 1.0))
		draw_circle(Vector2(-2.0, -2.0), 3.0, Color(0.62, 0.64, 0.68, 1.0))
	elif kind == "cooker_grenade":
		var arc_h: float = 0.0 if _landed else sin((_traveled / maxf(max_range, 1.0)) * PI) * 28.0
		draw_circle(Vector2(2.0, 7.0), 14.0, Color(0.05, 0.05, 0.07, 0.3))
		WeaponIconDrawer.draw_item(self, Vector2(0.0, -arc_h), "cooker_grenade", 1.28, 0.0)
		if _whistle_played:
			var pulse: float = 0.5 + 0.5 * sin(_fuse_elapsed * 22.0)
			draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 36, Color(1.0, 0.32, 0.20, 0.22 + pulse * 0.25), 2.0)
			# Rising steam puffs from cooker whistle
			for s in range(3):
				var sy: float = -10.0 - fmod(_fuse_elapsed * 65.0 + float(s) * 14.0, 38.0)
				var sx: float = sin(_fuse_elapsed * 10.0 + float(s)) * 5.0
				draw_circle(Vector2(sx, sy), 5.5, Color(0.95, 0.96, 0.98, 0.55))
	elif kind == "chilli_bomb":
		var arc_h: float = 0.0 if _landed else sin((_traveled / maxf(max_range, 1.0)) * PI) * 24.0
		draw_circle(Vector2(2.0, 6.0), 11.0, Color(0.05, 0.05, 0.07, 0.28))
		WeaponIconDrawer.draw_item(self, Vector2(0.0, -arc_h), "chilli_bomb", 1.22, 0.0)
