extends CharacterBody2D
## AI state machine (wander, loot, chase, attack, flee, move to safe zone) for funny bots.

signal eliminated(bot_node: Node2D, killer_was_player: bool)

enum State {
	WANDER,
	LOOT,
	CHASE,
	ATTACK,
	FLEE,
	MOVE_TO_SAFE_ZONE,
}

const ColonyData := preload("res://scripts/map/railway_colony_data.gd")
const BotVisualScript := preload("res://scripts/bots/bot_visual.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")
const HitEffectScript := preload("res://scripts/combat/hit_effect.gd")
const DamageNumScript := preload("res://scripts/combat/damage_number.gd")
const LootPickupScript := preload("res://scripts/items/loot_pickup.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")

var personality: String = "hostel_boy"
var team_id: int = -1
var squad_leader: Node2D = null
var squad_offset: Vector2 = Vector2.ZERO

var max_health: int = 80
var health: int = 80
var base_speed: float = 175.0
var attack_range: float = 80.0
var sight_range: float = 480.0
var weapon_id: String = "cricket_bat"
var camps_rooftop: bool = false

var reaction_delay: float = 0.65
var aim_scatter_deg: float = 22.0
var cooldown_mult: float = 1.5
var damage_mult: float = 0.5

var safe_zone_center: Vector2 = ColonyData.SPAWN_POINT
var safe_zone_radius: float = 8500.0

var _state: State = State.WANDER
var _target: Node2D = null
var _target_loot: Area2D = null
var _home_anchor: Vector2 = Vector2.ZERO
var _wander_point: Vector2 = Vector2.ZERO
var _taunts: Array = []
var _flee_taunts: Array = []

var _think_timer: float = 0.0
var _reaction_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _taunt_cooldown: float = 1.5
var _bubble_timer: float = 0.0
var _slow_factor: float = 1.0
var _slow_timer: float = 0.0
var _chilli_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _last_attacker_is_player: bool = false

var _visual: Node2D = null


func setup(config: Dictionary, tuning: Dictionary, spawn_pos: Vector2, bot_team: int) -> void:
	position = spawn_pos
	_home_anchor = spawn_pos
	_wander_point = spawn_pos
	team_id = bot_team

	personality = String(config.get("id", "hostel_boy"))
	weapon_id = String(config.get("weapon", "cricket_bat"))
	base_speed = float(config.get("speed", 175.0))
	attack_range = float(config.get("attack_range", 82.0))
	sight_range = float(config.get("sight_range", 480.0))
	camps_rooftop = bool(config.get("camps_rooftop", false))
	_taunts = config.get("taunts", [])
	_flee_taunts = config.get("flee_taunts", [])

	max_health = int(tuning.get("max_hp", 80))
	if personality == "aunty":
		max_health = int(float(max_health) * 1.15)
	elif personality == "chintu":
		max_health = int(float(max_health) * 0.88)
	health = max_health

	reaction_delay = float(tuning.get("reaction_delay", 0.65))
	aim_scatter_deg = float(tuning.get("aim_scatter_deg", 22.0))
	cooldown_mult = float(tuning.get("cooldown_mult", 1.5))
	damage_mult = float(tuning.get("damage_mult", 0.5))

	add_to_group("damageable")
	add_to_group("bots")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	if camps_rooftop:
		collision_mask = 0
		z_index = 6

	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	col.shape = circle
	add_child(col)

	_visual = BotVisualScript.new()
	_visual.scale = Vector2(1.20, 1.20)
	_visual.personality = personality
	_visual.display_name = String(config.get("display_name", "Bot"))
	_visual.weapon_id = weapon_id
	_visual.shirt_color = _get_shirt_color(personality)
	_visual.hp = health
	_visual.max_hp = max_health
	add_child(_visual)

	_think_timer = randf_range(0.0, 0.25)
	_taunt_cooldown = randf_range(2.0, 7.0)


func set_safe_zone(center: Vector2, radius: float) -> void:
	safe_zone_center = center
	safe_zone_radius = radius


func _physics_process(delta: float) -> void:
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer == 0.0:
			_slow_factor = 1.0

	if _chilli_timer > 0.0:
		_chilli_timer = maxf(0.0, _chilli_timer - delta)
		_visual.is_chilli_crying = _chilli_timer > 0.0
		_visual.cry_anim += delta

	if _visual.hit_flash > 0.0:
		_visual.hit_flash = maxf(0.0, _visual.hit_flash - delta)

	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer == 0.0 and _chilli_timer <= 0.0:
			_visual.bubble_text = ""

	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)

	if _taunt_cooldown > 0.0:
		_taunt_cooldown = maxf(0.0, _taunt_cooldown - delta)

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.22
		_update_state_machine()

	_execute_movement_and_attack(delta)
	_visual.queue_redraw()


func _update_state_machine() -> void:
	# 1. Safe zone priority
	if not camps_rooftop and global_position.distance_to(safe_zone_center) > safe_zone_radius:
		_state = State.MOVE_TO_SAFE_ZONE
		return

	# 2. Flee if low HP
	if not camps_rooftop and health <= int(max_health * 0.26):
		_target = _find_nearest_enemy(sight_range)
		if _target != null:
			_state = State.FLEE
			if _taunt_cooldown <= 0.0:
				_say_random(_flee_taunts, 1.8)
				_taunt_cooldown = 4.5
			return

	# 3. Look for enemy combatant
	var prev_target: Node2D = _target
	_target = _find_nearest_enemy(sight_range)
	if _target != null:
		if _target != prev_target:
			_reaction_timer = reaction_delay
		var dist: float = global_position.distance_to(_target.global_position)
		if dist <= attack_range:
			_state = State.ATTACK
		elif camps_rooftop:
			_state = State.WANDER
		else:
			_state = State.CHASE

		if _taunt_cooldown <= 0.0 and _chilli_timer <= 0.0:
			_say_random(_taunts, 2.2)
			_taunt_cooldown = randf_range(5.0, 9.5)
		return

	# 4. Look for nearby loot
	if not camps_rooftop:
		_target_loot = _find_nearest_loot(260.0)
		if _target_loot != null:
			_state = State.LOOT
			return

	# 5. Wander / patrol / follow squad
	_state = State.WANDER
	if camps_rooftop:
		if global_position.distance_to(_wander_point) < 16.0:
			_wander_point = _home_anchor + Vector2(randf_range(-42.0, 42.0), randf_range(-28.0, 28.0))
	elif squad_leader != null and is_instance_valid(squad_leader):
		_wander_point = squad_leader.global_position + squad_offset
	elif global_position.distance_to(_wander_point) < 48.0:
		# Drift slightly toward active colony center so matches stay lively
		var to_center: Vector2 = (safe_zone_center - global_position).normalized()
		var rand_dir := Vector2.from_angle(randf_range(0.0, TAU))
		var step_dir: Vector2 = (rand_dir * 0.65 + to_center * 0.35).normalized()
		var step_dist: float = 750.0 if personality == "doodhwala" else 420.0
		_wander_point = (global_position + step_dir * step_dist).clamp(
			Vector2(180.0, 180.0),
			Vector2(ColonyData.MAP_SIZE - 180.0, ColonyData.MAP_SIZE - 180.0)
		)


func _execute_movement_and_attack(delta: float) -> void:
	var move_dir := Vector2.ZERO
	var spd: float = base_speed * _slow_factor

	match _state:
		State.MOVE_TO_SAFE_ZONE:
			move_dir = (safe_zone_center - global_position).normalized()
		State.FLEE:
			if _target != null and is_instance_valid(_target):
				move_dir = (global_position - _target.global_position).normalized()
			else:
				_state = State.WANDER
		State.LOOT:
			if _target_loot != null and is_instance_valid(_target_loot):
				move_dir = (_target_loot.global_position - global_position).normalized()
				if global_position.distance_to(_target_loot.global_position) < 38.0:
					_target_loot.queue_free()
					_target_loot = null
					health = mini(max_health, health + 15)
					_visual.hp = health
			else:
				_state = State.WANDER
		State.CHASE:
			if _target != null and is_instance_valid(_target):
				move_dir = (_target.global_position - global_position).normalized()
				_visual.aim_angle = move_dir.angle()
			else:
				_state = State.WANDER
		State.ATTACK:
			if _target != null and is_instance_valid(_target):
				var to_t: Vector2 = _target.global_position - global_position
				_visual.aim_angle = to_t.angle()
				if personality == "doodhwala":
					# Doodhwala keeps cycling around target!
					var tangent := Vector2(-to_t.y, to_t.x).normalized()
					move_dir = tangent
				if _reaction_timer > 0.0:
					_reaction_timer = maxf(0.0, _reaction_timer - delta)
				elif _attack_cooldown <= 0.0 and _chilli_timer <= 0.0:
					_perform_attack(to_t.normalized())
			else:
				_state = State.WANDER
		State.WANDER:
			var to_w: Vector2 = _wander_point - global_position
			if to_w.length() > 14.0:
				move_dir = to_w.normalized()
				spd *= 0.45 if camps_rooftop else 0.85

	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 1200.0 * delta)
	velocity = velocity.move_toward(move_dir * spd, 900.0 * delta) + _knockback_vel
	move_and_slide()

	if move_dir.length_squared() > 0.05 and _state != State.ATTACK:
		_visual.aim_angle = lerp_angle(_visual.aim_angle, move_dir.angle(), minf(1.0, delta * 12.0))

	_visual.is_moving = velocity.length_squared() > 25.0
	if _visual.is_moving:
		_visual.walk_phase = fmod(_visual.walk_phase + delta * 9.0 * _slow_factor, TAU)


func _perform_attack(aim_dir: Vector2) -> void:
	var scatter: float = deg_to_rad(randf_range(-aim_scatter_deg, aim_scatter_deg))
	var shot_dir: Vector2 = aim_dir.rotated(scatter)

	match weapon_id:
		"gulel":
			_spawn_projectile("stone", shot_dir, 740.0, 520.0, int(18.0 * damage_mult))
			_attack_cooldown = 1.05 * cooldown_mult
		"cooker_grenade":
			_spawn_projectile("cooker_grenade", shot_dir, 400.0, 300.0, int(36.0 * damage_mult))
			_attack_cooldown = 2.6 * cooldown_mult
		"chappal":
			_spawn_projectile("chappal", shot_dir, 560.0, 380.0, int(14.0 * damage_mult))
			_attack_cooldown = 1.15 * cooldown_mult
		"chappal_melee":
			_do_melee_hit(int(26.0 * damage_mult), "chappal")
			_attack_cooldown = 0.95 * cooldown_mult
		"cricket_bat":
			_do_melee_hit(int(22.0 * damage_mult), "cricket_bat")
			_attack_cooldown = 1.05 * cooldown_mult


func _do_melee_hit(dmg: int, hit_fx_weapon: String) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	if global_position.distance_to(_target.global_position) <= attack_range + 18.0:
		if _target.has_method("take_damage"):
			_target.take_damage(maxi(4, dmg), hit_fx_weapon, self)
			_spawn_popup(_target.global_position, "-%d" % maxi(4, dmg), Color(1.0, 0.35, 0.25, 1.0))
			if _is_near_player_camera():
				var fx := HitEffectScript.new()
				get_parent().add_child(fx)
				fx.setup(_target.global_position, "chappal_slap" if hit_fx_weapon == "chappal" else "bat_hit", _visual.aim_angle)
				SfxSynth.play_chappal_slap(get_parent())


func _spawn_projectile(kind_id: String, dir: Vector2, spd: float, rng_dist: float, dmg: int) -> void:
	if get_parent() == null:
		return
	var proj := ProjectileScript.new()
	get_parent().add_child(proj)
	proj.setup({
		"kind": kind_id,
		"origin": global_position + dir * 24.0,
		"direction": dir,
		"speed": spd,
		"range": rng_dist,
		"damage": maxi(4, dmg),
		"self_damage": 0,
		"fuse_time": 1.35,
		"blast_radius": 150.0,
		"shooter": self,
	})


func take_damage(amount: int, weapon_src: String = "", attacker: Node2D = null) -> void:
	if health <= 0:
		return
	health = maxi(0, health - maxi(0, amount))
	_visual.hp = health
	_visual.hit_flash = 0.18
	_last_attacker_is_player = attacker != null and is_instance_valid(attacker) and attacker.get("is_player") == true

	if _chilli_timer <= 0.0:
		var line: Dictionary = _pick_hit_reaction(weapon_src)
		_visual.bubble_text = String(line["bubble"])
		_bubble_timer = 1.8
		if _is_near_player_camera():
			VoiceTTS.play_clip(get_parent(), String(line["clip"]), randf_range(0.95, 1.06), false)

	if health <= 0:
		_on_defeated()
		return
	_visual.queue_redraw()


func apply_knockback(impulse: Vector2) -> void:
	if not camps_rooftop:
		_knockback_vel = impulse


func apply_slow(factor: float, duration: float) -> bool:
	var newly: bool = _slow_timer <= 0.0
	_slow_factor = clampf(factor, 0.2, 1.0)
	_slow_timer = maxf(_slow_timer, duration)
	return newly


func apply_chilli_effect(factor: float, duration: float) -> bool:
	var newly: bool = _chilli_timer <= 0.0
	apply_slow(factor, duration)
	_chilli_timer = maxf(_chilli_timer, duration)
	_visual.is_chilli_crying = true
	var lines: Array[Dictionary] = [
		{"bubble": "Mirchi mirchi! Bachao bachao!", "clip": "mirchi_1"},
		{"bubble": "Aiyo mirchi! Aankh jal rahi hai!", "clip": "mirchi_2"},
		{"bubble": "Bachao! Mirchi lag gayi re!", "clip": "mirchi_3"},
	]
	if newly or _visual.bubble_text == "":
		var picked: Dictionary = lines[randi() % lines.size()]
		_visual.bubble_text = String(picked["bubble"])
		_bubble_timer = duration
		if newly and _is_near_player_camera():
			VoiceTTS.play_clip(get_parent(), String(picked["clip"]), 1.02, true)
	return newly


func _on_defeated() -> void:
	# Drop helpful loot when knocked out
	if get_parent() != null:
		var drop := LootPickupScript.new()
		drop.position = global_position
		get_parent().add_child(drop)
		var drop_id: String = "chai_cup" if randf() > 0.45 else weapon_id.replace("_melee", "")
		drop.setup(drop_id, 1)
	eliminated.emit(self, _last_attacker_is_player)
	queue_free()


func _find_nearest_enemy(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_dist
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Node2D and is_instance_valid(node) and node != self:
			var other := node as Node2D
			var other_team: Variant = other.get("team_id")
			if other_team != null and int(other_team) == team_id:
				continue
			var d: float = global_position.distance_to(other.global_position)
			if d < best_d:
				best_d = d
				best = other
	return best


func _find_nearest_loot(max_dist: float) -> Area2D:
	var best: Area2D = null
	var best_d: float = max_dist
	for node in get_tree().get_nodes_in_group("loot_pickups"):
		if node is Area2D and is_instance_valid(node):
			var area := node as Area2D
			var d: float = global_position.distance_to(area.global_position)
			if d < best_d:
				best_d = d
				best = area
	return best


func _say_random(pool: Array, dur: float) -> void:
	if pool.is_empty():
		return
	_visual.bubble_text = String(pool[randi() % pool.size()])
	_bubble_timer = dur


func _pick_hit_reaction(weapon_src: String) -> Dictionary:
	match weapon_src:
		"chappal":
			var c_list: Array[Dictionary] = [
				{"bubble": "Chappal se maarta hai be?!", "clip": "chappal_1"},
				{"bubble": "Oye! Chappal mat maar!", "clip": "chappal_2"},
				{"bubble": "Chappal kyun maara re?!", "clip": "chappal_3"},
			]
			return c_list[randi() % c_list.size()]
		"cricket_bat":
			var b_list: Array[Dictionary] = [
				{"bubble": "Bat se maara re!", "clip": "bat_1"},
				{"bubble": "Sixer maar diya bhai!", "clip": "bat_2"},
			]
			return b_list[randi() % b_list.size()]
		"stone", "gulel":
			return {"bubble": "Gulel se nishana?!", "clip": "gulel_1"}
		"cooker_grenade":
			return {"bubble": "Cooker phat gaya re!", "clip": "cooker_1"}
	return {"bubble": "Oye! Arre bhai!", "clip": "hurt_1"}


func _is_near_player_camera() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return false
	return global_position.distance_to(cam.get_screen_center_position()) < 950.0


func _spawn_popup(pos: Vector2, text_str: String, col: Color) -> void:
	if get_parent() == null:
		return
	var dn := DamageNumScript.new()
	get_parent().add_child(dn)
	dn.setup(pos, text_str, col)


func _get_shirt_color(pers: String) -> Color:
	match pers:
		"sharma_uncle":
			return Color(0.86, 0.85, 0.82, 1.0)
		"chintu":
			return Color(0.82, 0.22, 0.20, 1.0)
		"doodhwala":
			return Color(0.18, 0.44, 0.72, 1.0)
		"aunty":
			return Color(0.76, 0.20, 0.52, 1.0)
		_:
			return Color(0.24, 0.36, 0.54, 1.0)
