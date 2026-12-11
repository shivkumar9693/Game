extends CharacterBody2D
## Realistic 2.5D enemy target with sleek overhead UI, hurt reactions, and chilli eye-rubbing/crying.

const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")

const SKIN_BASE := Color(0.74, 0.52, 0.37, 1.0)
const SKIN_SHADOW := Color(0.56, 0.37, 0.25, 1.0)
const SHIRT_BASE := Color(0.62, 0.22, 0.20, 1.0)
const SHIRT_LIGHT := Color(0.74, 0.30, 0.27, 1.0)
const PANTS_BASE := Color(0.18, 0.20, 0.24, 1.0)

var max_health: int = 100
var health: int = 100
var base_speed: float = 72.0
var patrol_radius: float = 110.0

var _origin: Vector2 = Vector2.ZERO
var _dir: float = 1.0
var _walk_phase: float = 0.0
var _slow_factor: float = 1.0
var _slow_timer: float = 0.0
var _chilli_timer: float = 0.0
var _cry_anim: float = 0.0
var _hit_flash: float = 0.0
var _hurt_bubble_timer: float = 0.0
var _bubble_text: String = ""
var _respawn_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO


func setup(world_pos: Vector2) -> void:
	position = world_pos
	_origin = world_pos
	scale = Vector2(1.22, 1.22)
	add_to_group("damageable")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	col.shape = circle
	add_child(col)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			health = max_health
			_slow_factor = 1.0
			_slow_timer = 0.0
			_chilli_timer = 0.0
			_bubble_text = ""
			queue_redraw()
		return

	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer == 0.0:
			_slow_factor = 1.0

	if _chilli_timer > 0.0:
		_chilli_timer = maxf(0.0, _chilli_timer - delta)
		_cry_anim += delta

	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)

	if _hurt_bubble_timer > 0.0:
		_hurt_bubble_timer = maxf(0.0, _hurt_bubble_timer - delta)
		if _hurt_bubble_timer == 0.0 and _chilli_timer <= 0.0:
			_bubble_text = ""

	var target_vel := Vector2(_dir * base_speed * _slow_factor, 0.0)
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 1200.0 * delta)
	velocity = velocity.move_toward(target_vel, 620.0 * delta) + _knockback_vel
	move_and_slide()
	_walk_phase = fmod(_walk_phase + delta * 6.5 * _slow_factor, TAU)

	if position.x >= _origin.x + patrol_radius:
		_dir = -1.0
	elif position.x <= _origin.x - patrol_radius:
		_dir = 1.0

	queue_redraw()


func apply_knockback(impulse: Vector2) -> void:
	_knockback_vel = impulse


func take_damage(amount: int, weapon_id: String = "") -> void:
	if _respawn_timer > 0.0:
		return
	health = maxi(0, health - maxi(0, amount))
	_hit_flash = 0.18
	if _chilli_timer <= 0.0:
		var line: Dictionary = _pick_hit_line(weapon_id)
		_bubble_text = String(line["bubble"])
		_hurt_bubble_timer = 2.0
		if not VoiceTTS.play_clip(get_parent(), String(line["clip"]), randf_range(0.97, 1.03), false):
			if not VoiceTTS.is_speaking():
				SfxSynth.play_enemy_hurt_voice(get_parent())
	if health <= 0:
		_respawn_timer = 3.0
		_chilli_timer = 0.0
		_bubble_text = ""
	queue_redraw()


func _pick_hit_line(weapon_id: String) -> Dictionary:
	var lines: Array[Dictionary] = [
		{"bubble": "Oye! Arre bhai!", "clip": "hurt_1"},
	]
	match weapon_id:
		"chappal":
			lines = [
				{"bubble": "Chappal se maarta hai be?!", "clip": "chappal_1"},
				{"bubble": "Oye! Chappal mat maar!", "clip": "chappal_2"},
				{"bubble": "Chappal kyun maara re?!", "clip": "chappal_3"},
			]
		"cricket_bat":
			lines = [
				{"bubble": "Bat se maara re!", "clip": "bat_1"},
				{"bubble": "Sixer maar diya bhai!", "clip": "bat_2"},
				{"bubble": "Oye! Out kar diya!", "clip": "bat_3"},
			]
		"stone", "gulel":
			lines = [
				{"bubble": "Gulel se nishana?!", "clip": "gulel_1"},
				{"bubble": "Patthar lag gaya re!", "clip": "gulel_2"},
			]
		"cooker_grenade":
			lines = [
				{"bubble": "Cooker phat gaya re!", "clip": "cooker_1"},
				{"bubble": "Seeti baj gayi bhai!", "clip": "cooker_2"},
			]
	return lines[randi() % lines.size()]


func apply_slow(factor: float, duration: float) -> bool:
	var newly_slowed: bool = _slow_timer <= 0.0
	_slow_factor = clampf(factor, 0.2, 1.0)
	_slow_timer = maxf(_slow_timer, duration)
	return newly_slowed


func apply_chilli_effect(factor: float, duration: float) -> bool:
	var newly_chilli: bool = _chilli_timer <= 0.0
	apply_slow(factor, duration)
	_chilli_timer = maxf(_chilli_timer, duration)
	var cry_lines: Array[Dictionary] = [
		{"bubble": "Mirchi mirchi! Bachao bachao!", "clip": "mirchi_1"},
		{"bubble": "Aiyo mirchi! Aankh jal rahi hai!", "clip": "mirchi_2"},
		{"bubble": "Bachao! Mirchi lag gayi re!", "clip": "mirchi_3"},
	]
	if newly_chilli or _bubble_text == "":
		var picked: Dictionary = cry_lines[randi() % cry_lines.size()]
		_bubble_text = String(picked["bubble"])
		if newly_chilli:
			if not VoiceTTS.play_clip(get_parent(), String(picked["clip"]), 1.05, true):
				SfxSynth.play_enemy_cry_voice(get_parent())
	_hurt_bubble_timer = duration
	return newly_chilli


func _draw() -> void:
	if _respawn_timer > 0.0:
		draw_circle(Vector2(0.0, 4.0), 15.0, Color(0.20, 0.20, 0.22, 0.40))
		draw_string(ThemeDB.fallback_font, Vector2(-46.0, -14.0), "Respawning...", HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, Color(1.0, 0.94, 0.80, 0.85))
		return

	var facing: float = 0.0 if _dir >= 0.0 else PI
	var fwd := Vector2.from_angle(facing)
	var side := Vector2(-fwd.y, fwd.x)
	var bob: float = absf(cos(_walk_phase)) * 1.4
	var stride: float = sin(_walk_phase) * 5.5

	# Soft ground shadow
	_draw_ellipse(Vector2(2.0, 14.0), 0.0, Vector2(16.0, 8.5), Color(0.05, 0.06, 0.08, 0.24))

	# Legs & shoes
	var l_foot := Vector2(0.0, 12.0) + side * 4.5 + fwd * stride
	var r_foot := Vector2(0.0, 12.0) - side * 4.5 - fwd * stride
	draw_line(Vector2(0.0, 2.0 - bob) + side * 4.5, l_foot, PANTS_BASE, 5.8, true)
	draw_line(Vector2(0.0, 2.0 - bob) - side * 4.5, r_foot, PANTS_BASE, 5.8, true)
	draw_circle(l_foot, 2.8, Color(0.18, 0.17, 0.16, 1.0))
	draw_circle(r_foot, 2.8, Color(0.18, 0.17, 0.16, 1.0))

	# Torso
	var torso := Vector2(0.0, -7.5 - bob)
	var shirt_col := Color(0.98, 0.45, 0.35, 1.0) if _hit_flash > 0.0 else SHIRT_BASE
	_draw_ellipse(torso, facing, Vector2(8.5, 14.0), shirt_col)
	_draw_ellipse(torso + Vector2(-1.4, -1.6), facing, Vector2(5.6, 10.2), SHIRT_LIGHT if _hit_flash <= 0.0 else shirt_col)

	# Head
	var head := torso + Vector2(0.0, -7.5)
	draw_circle(head + Vector2(0.0, 3.0), 4.5, SKIN_SHADOW)
	_draw_ellipse(head, facing, Vector2(8.5, 7.4), SKIN_BASE)
	_draw_ellipse(head - fwd * 1.5 + Vector2(0.0, -1.5), facing, Vector2(7.2, 6.8), Color(0.12, 0.10, 0.09, 1.0))

	# Chilli powder spread + animated eye rubbing & crying tears!
	if _chilli_timer > 0.0:
		# Red chilli powder specks splattered on shirt and face
		var specks: Array[Vector2] = [
			torso + Vector2(-5.0, -2.0),
			torso + Vector2(6.0, 3.0),
			torso + Vector2(-2.0, 5.0),
			head + Vector2(-4.0, 1.0),
			head + Vector2(5.0, -1.0),
		]
		for sp: Vector2 in specks:
			draw_circle(sp, 2.2, Color(0.88, 0.18, 0.10, 0.85))

		# Falling tear streams from eyes
		var tear_drop: float = fmod(_cry_anim * 22.0, 10.0)
		draw_circle(head + Vector2(-3.2, 3.0 + tear_drop), 1.8, Color(0.42, 0.82, 1.0, 0.92))
		draw_circle(head + Vector2(3.2, 3.0 + fmod(tear_drop + 5.0, 10.0)), 1.8, Color(0.42, 0.82, 1.0, 0.92))

		# Both arms raised rubbing eyes back-and-forth
		var rub: float = sin(_cry_anim * 15.0) * 3.5
		var l_sh := torso + side * 11.0
		var r_sh := torso - side * 11.0
		var l_hand := head + Vector2(-3.5 + rub, 1.5)
		var r_hand := head + Vector2(3.5 - rub, 1.5)
		draw_line(l_sh, l_hand, SKIN_BASE, 4.2, true)
		draw_line(r_sh, r_hand, SKIN_BASE, 4.2, true)
		draw_circle(l_hand, 2.6, SKIN_BASE)
		draw_circle(r_hand, 2.6, SKIN_BASE)
	else:
		# Normal walking arms
		var l_sh := torso + side * 11.5
		var r_sh := torso - side * 11.5
		var l_hand := l_sh + fwd * (10.0 - stride * 0.4)
		var r_hand := r_sh + fwd * (10.0 + stride * 0.4)
		draw_line(l_sh, l_hand, SKIN_BASE, 4.0, true)
		draw_line(r_sh, r_hand, SKIN_BASE, 4.0, true)
		draw_circle(l_hand, 2.5, SKIN_BASE)
		draw_circle(r_hand, 2.5, SKIN_BASE)

	# Sleek overhead Enemy UI (Nameplate + HP bar)
	var ui_y: float = -48.0
	var bar_w: float = 54.0
	var card := Rect2(-bar_w * 0.5 - 4.0, ui_y - 14.0, bar_w + 8.0, 22.0)
	draw_rect(card, Color(0.08, 0.09, 0.11, 0.78))
	draw_rect(card, Color(1.0, 0.92, 0.80, 0.25), false, 1.0)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-32.0, ui_y - 4.0),
		"Rival %d" % health,
		HORIZONTAL_ALIGNMENT_CENTER,
		64.0,
		10,
		Color(0.98, 0.96, 0.90, 0.95)
	)
	var ratio: float = clampf(float(health) / float(max_health), 0.0, 1.0)
	var hp_col := Color(0.18, 0.78, 0.48, 1.0) if ratio > 0.5 else (Color(0.95, 0.68, 0.16, 1.0) if ratio > 0.25 else Color(0.90, 0.25, 0.22, 1.0))
	draw_rect(Rect2(-bar_w * 0.5, ui_y, bar_w, 5.0), Color(0.16, 0.18, 0.20, 0.95))
	draw_rect(Rect2(-bar_w * 0.5, ui_y, bar_w * ratio, 5.0), hp_col)

	# Speech reaction bubble when hurt or crying from chilli
	if _bubble_text != "":
		var b_rect := Rect2(-106.0, ui_y - 42.0, 212.0, 24.0)
		draw_rect(b_rect, Color(1.0, 0.97, 0.90, 0.96))
		draw_rect(b_rect, Color(0.75, 0.25, 0.18, 0.8), false, 1.2)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-102.0, ui_y - 25.0),
			_bubble_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			204.0,
			12,
			Color(0.15, 0.12, 0.12, 1.0)
		)


func _draw_ellipse(pos: Vector2, rot: float, radii: Vector2, col: Color) -> void:
	draw_set_transform(pos, rot, Vector2(radii.x, radii.y))
	draw_circle(Vector2.ZERO, 1.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
