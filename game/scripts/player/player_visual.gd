class_name PlayerVisual
extends Node2D
## Draws a realistic 2.5D top-down human figure with articulated limbs and smooth motion.

const WeaponIconDrawer := preload("res://scripts/items/weapon_icon_drawer.gd")

const SKIN_BASE := Color(0.76, 0.54, 0.39, 1.0)
const SKIN_LIGHT := Color(0.84, 0.63, 0.47, 1.0)
const SKIN_SHADOW := Color(0.58, 0.39, 0.27, 1.0)

const HAIR_BASE := Color(0.11, 0.09, 0.08, 1.0)
const HAIR_HIGHLIGHT := Color(0.24, 0.20, 0.18, 1.0)

const SHIRT_BASE := Color(0.18, 0.34, 0.48, 1.0)
const SHIRT_LIGHT := Color(0.26, 0.45, 0.61, 1.0)
const SHIRT_SHADOW := Color(0.11, 0.22, 0.33, 1.0)

const PANTS_BASE := Color(0.17, 0.19, 0.23, 1.0)
const PANTS_SHADOW := Color(0.10, 0.11, 0.14, 1.0)
const SHOE_COLOR := Color(0.22, 0.20, 0.19, 1.0)
const SHOE_SOLE := Color(0.78, 0.76, 0.72, 1.0)

var aim_angle: float = 0.0
var walk_phase: float = 0.0
var is_moving: bool = false
var is_sprinting: bool = false
var held_item_id: String = "chappal"

var _target_aim_angle: float = 0.0
var _speed_ratio: float = 0.0
var _attack_timer: float = 0.0
var _attack_duration: float = 0.22
var _attack_weapon: String = ""
var _pickup_timer: float = 0.0


func _process(delta: float) -> void:
	var needs_redraw := false
	var ang_diff: float = absf(angle_difference(aim_angle, _target_aim_angle))
	if ang_diff > 0.004:
		aim_angle = lerp_angle(aim_angle, _target_aim_angle, minf(1.0, delta * 18.0))
		needs_redraw = true

	if is_moving and _speed_ratio > 0.05:
		var rate: float = 10.0 * _speed_ratio
		walk_phase = fmod(walk_phase + delta * rate, TAU)
		needs_redraw = true
	elif absf(walk_phase) > 0.01:
		walk_phase = lerp_angle(walk_phase, 0.0, minf(1.0, delta * 12.0))
		needs_redraw = true

	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
		needs_redraw = true

	if _pickup_timer > 0.0:
		_pickup_timer = maxf(0.0, _pickup_timer - delta)
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func update_pose(new_aim: Vector2, moving: bool, sprinting: bool, speed_ratio: float = 1.0) -> void:
	if new_aim.length_squared() > 0.001:
		_target_aim_angle = new_aim.angle()
	is_moving = moving
	is_sprinting = sprinting
	_speed_ratio = speed_ratio


func play_attack_feedback(weapon_id: String = "") -> void:
	_attack_weapon = weapon_id
	_attack_duration = 0.24 if weapon_id == "cricket_bat" else 0.18
	_attack_timer = _attack_duration
	queue_redraw()


func play_pickup_feedback() -> void:
	_pickup_timer = 0.28
	queue_redraw()


func set_held_item(item_id: String) -> void:
	if held_item_id != item_id:
		held_item_id = item_id
		queue_redraw()


func _draw() -> void:
	var forward := Vector2.from_angle(aim_angle)
	var side := Vector2(-forward.y, forward.x)

	var stride_val := sin(walk_phase) if is_moving else 0.0
	var stride_len := (9.5 if is_sprinting else 6.5) * stride_val
	var bob := absf(cos(walk_phase)) * (2.2 if is_sprinting else 1.3) if is_moving else 0.0
	var sprint_lean := forward * (3.5 if (is_moving and is_sprinting) else 0.0)

	# 1. Soft multi-layered ground contact shadow (subtle ambient occlusion)
	_draw_ellipse(Vector2(2.0, 14.0), 0.0, Vector2(18.0, 10.0), Color(0.05, 0.06, 0.09, 0.14))
	_draw_ellipse(Vector2(1.5, 13.0), 0.0, Vector2(13.0, 7.2), Color(0.05, 0.06, 0.09, 0.20))

	# Subtle pickup pulse on ground
	if _pickup_timer > 0.0:
		var p := 1.0 - (_pickup_timer / 0.28)
		draw_arc(Vector2(0.0, 8.0), lerpf(18.0, 42.0, p), 0.0, TAU, 28, Color(0.25, 0.85, 0.68, (1.0 - p) * 0.55), 2.5)

	# 2. Legs & shoes (draw back leg first based on stride)
	var hip_center := Vector2(0.0, 2.0 - bob)
	var left_foot := Vector2(0.0, 12.0) + side * 5.2 + forward * stride_len
	var right_foot := Vector2(0.0, 12.0) - side * 5.2 - forward * stride_len
	var left_hip := hip_center + side * 4.8
	var right_hip := hip_center - side * 4.8

	if stride_len >= 0.0:
		_draw_leg(right_hip, right_foot, forward, true)
		_draw_leg(left_hip, left_foot, forward, false)
	else:
		_draw_leg(left_hip, left_foot, forward, true)
		_draw_leg(right_hip, right_foot, forward, false)

	# 3. Torso / shoulders (2.5D elevated above hips)
	var torso_center := Vector2(0.0, -7.5 - bob) + sprint_lean * 0.6
	var attack_thrust: float = 0.0
	var attack_twist: float = 0.0
	var swing_angle_off: float = 0.0
	if _attack_timer > 0.0:
		var ap: float = 1.0 - (_attack_timer / maxf(_attack_duration, 0.01))
		if _attack_weapon == "cricket_bat":
			# Wide energetic cricket bat swing from back to front
			swing_angle_off = lerpf(-1.05, 1.15, sin(minf(ap * 1.15, 1.0) * PI * 0.5))
			attack_twist = lerpf(-0.35, 0.35, ap)
			attack_thrust = sin(ap * PI) * 5.0
		else:
			attack_thrust = sin(ap * PI) * 9.0
			attack_twist = sin(ap * PI) * 0.28

	var body_angle := aim_angle + attack_twist
	var body_fwd := Vector2.from_angle(body_angle)
	var body_side := Vector2(-body_fwd.y, body_fwd.x)

	# Draw far arm behind torso if aiming sideways, then torso, then near arm
	var l_shoulder := torso_center + body_side * 12.0
	var r_shoulder := torso_center - body_side * 12.0
	var l_elbow := l_shoulder + body_fwd * (7.0 - stride_len * 0.35) + body_side * 2.5
	var l_hand := l_elbow + body_fwd * 7.5 - body_side * 1.5
	var swing_fwd := Vector2.from_angle(aim_angle + swing_angle_off)
	var r_elbow := r_shoulder + swing_fwd * (8.0 + stride_len * 0.35 + attack_thrust * 0.4) - body_side * 1.5
	var r_hand := r_elbow + swing_fwd * (8.0 + attack_thrust) + body_side * 2.0

	if body_fwd.y < 0.0:
		_draw_arm(l_shoulder, l_elbow, l_hand)
		_draw_arm(r_shoulder, r_elbow, r_hand)
		_draw_torso(torso_center, body_angle, body_fwd)
	else:
		_draw_torso(torso_center, body_angle, body_fwd)
		_draw_arm(l_shoulder, l_elbow, l_hand)
		_draw_arm(r_shoulder, r_elbow, r_hand)

	# Crisp directional aim chevron ahead of player
	var aim_tip := torso_center + forward * 34.0
	draw_line(aim_tip - forward * 5.0 + side * 4.5, aim_tip, Color(1.0, 0.94, 0.72, 0.55), 1.8, true)
	draw_line(aim_tip - forward * 5.0 - side * 4.5, aim_tip, Color(1.0, 0.94, 0.72, 0.55), 1.8, true)

	_draw_held_item(r_hand, aim_angle + swing_angle_off, swing_fwd)

	# 4. Neck & realistic shaded head
	var head_center := torso_center + Vector2(0.0, -7.0) + sprint_lean * 0.4
	_draw_head(head_center, aim_angle, forward, side)


func _draw_leg(hip: Vector2, foot: Vector2, forward: Vector2, is_back: bool) -> void:
	var pant_col := PANTS_SHADOW if is_back else PANTS_BASE
	# Shoe sole & upper
	_draw_ellipse(foot + forward * 2.0 + Vector2(0.0, 1.0), forward.angle(), Vector2(6.0, 3.3), SHOE_SOLE)
	_draw_ellipse(foot + forward * 1.5, forward.angle(), Vector2(5.4, 2.9), SHOE_COLOR)
	# Trouser leg
	draw_line(hip, foot, pant_col, 6.2, true)
	draw_circle(foot, 2.6, pant_col)


func _draw_torso(center: Vector2, angle: float, fwd: Vector2) -> void:
	# Ambient edge
	_draw_ellipse(center + Vector2(0.0, 1.5), angle, Vector2(9.2, 15.2), SHIRT_SHADOW)
	# Main shirt silhouette (narrower front-to-back, wider across shoulders)
	_draw_ellipse(center, angle, Vector2(8.6, 14.4), SHIRT_BASE)
	# Top-left directional fabric highlight
	_draw_ellipse(center + Vector2(-1.6, -1.8), angle, Vector2(6.0, 10.8), SHIRT_LIGHT)
	# Collar / neck opening hint
	_draw_ellipse(center + fwd * 1.8 + Vector2(0.0, -1.5), angle, Vector2(4.2, 5.2), SHIRT_SHADOW)
	# Subtle shirt crease line across back/chest
	var side := Vector2(-fwd.y, fwd.x)
	draw_line(center - side * 7.0 + fwd * 1.5, center + side * 7.0 + fwd * 1.5, Color(0.08, 0.14, 0.22, 0.25), 1.4, true)


func _draw_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2) -> void:
	# Short shirt sleeve
	var sleeve_end := shoulder.lerp(elbow, 0.65)
	draw_line(shoulder, sleeve_end, SHIRT_BASE, 6.0, true)
	draw_circle(shoulder, 3.2, SHIRT_LIGHT)
	# Bare forearm with soft highlight
	draw_line(sleeve_end, elbow, SKIN_SHADOW, 4.6, true)
	draw_line(elbow, hand, SKIN_BASE, 4.0, true)
	# Hand / fist
	draw_circle(hand, 2.7, SKIN_SHADOW)
	draw_circle(hand + Vector2(-0.5, -0.5), 2.3, SKIN_LIGHT)


func _draw_head(center: Vector2, angle: float, fwd: Vector2, side: Vector2) -> void:
	# Neck shadow
	draw_circle(center + Vector2(0.0, 3.5), 4.8, SKIN_SHADOW)
	# Ears
	draw_circle(center + side * 7.4, 2.0, SKIN_SHADOW)
	draw_circle(center - side * 7.4, 2.0, SKIN_SHADOW)
	# Cranium (slightly elongated front-to-back)
	_draw_ellipse(center, angle, Vector2(8.8, 7.6), SKIN_SHADOW)
	_draw_ellipse(center + Vector2(-0.6, -0.8), angle, Vector2(8.2, 7.0), SKIN_BASE)
	# Subtle nose bridge on facing side
	draw_circle(center + fwd * 7.6 + Vector2(0.0, 0.5), 1.6, SKIN_LIGHT)
	# Realistic layered dark hair covering top & back of cranium
	var hair_offset := center - fwd * 1.4 + Vector2(0.0, -1.4)
	_draw_ellipse(hair_offset, angle, Vector2(7.6, 7.2), HAIR_BASE)
	_draw_ellipse(hair_offset + Vector2(-1.2, -1.2), angle, Vector2(4.8, 4.4), HAIR_HIGHLIGHT)


func _draw_ellipse(pos: Vector2, rot: float, radii: Vector2, col: Color) -> void:
	draw_set_transform(pos, rot, Vector2(radii.x, radii.y))
	draw_circle(Vector2.ZERO, 1.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_held_item(hand: Vector2, angle: float, fwd: Vector2) -> void:
	if held_item_id == "":
		return
	var offset_dist: float = 12.0 if held_item_id == "cricket_bat" else 7.0
	WeaponIconDrawer.draw_item(self, hand + fwd * offset_dist, held_item_id, 0.86, angle)
