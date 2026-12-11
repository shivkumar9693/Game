class_name Player
extends CharacterBody2D
## Controls player movement, 100 HP health state, smooth camera, and action hooks.

signal health_changed(current_hp: int, max_hp: int)
signal coins_changed(new_coins: int)
signal action_feedback(message: String)
signal defeated

@export var walk_speed: float = 195.0
@export var sprint_speed: float = 300.0
@export var acceleration: float = 1450.0
@export var friction: float = 1750.0
@export var max_health: int = 100

var health: int = 100
var coins: int = 100
var team_id: int = 0
var is_player: bool = true
var map_bounds: Rect2 = Rect2(0, 0, 32400, 32400)
var _shake_strength: float = 0.0

@onready var player_input := $PlayerInput
@onready var visual := $Visual
@onready var camera: Camera2D = $Camera2D
@onready var inventory := $PlayerInventory
@onready var weapon_controller := $WeaponController


func _ready() -> void:
	health = max_health
	add_to_group("damageable")
	player_input.attack_requested.connect(_on_attack_requested)
	player_input.pickup_requested.connect(_on_pickup_requested)
	health_changed.emit(health, max_health)
	coins_changed.emit(coins)


func _physics_process(delta: float) -> void:
	if _shake_strength > 0.05 and camera != null:
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = lerpf(_shake_strength, 0.0, minf(1.0, delta * 14.0))
	elif camera != null and camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

	var move_dir: Vector2 = player_input.move_vector
	var is_sprinting: bool = player_input.is_sprinting
	var has_input: bool = move_dir.length_squared() > 0.01
	var target_speed: float = sprint_speed if (is_sprinting and has_input) else walk_speed
	var target_vel: Vector2 = move_dir * target_speed if has_input else Vector2.ZERO
	var rate: float = acceleration if has_input else friction
	velocity = velocity.move_toward(target_vel, rate * delta)
	move_and_slide()

	# Keep player safely inside colony boundary
	var margin := 32.0
	global_position = global_position.clamp(
		map_bounds.position + Vector2(margin, margin),
		map_bounds.end - Vector2(margin, margin)
	)

	visual.update_pose(
		player_input.aim_direction,
		velocity.length_squared() > 16.0,
		is_sprinting,
		clampf(velocity.length() / walk_speed, 0.0, 1.55)
	)


func configure_camera_bounds(bounds: Rect2) -> void:
	map_bounds = bounds
	if camera != null:
		camera.limit_left = int(bounds.position.x)
		camera.limit_top = int(bounds.position.y)
		camera.limit_right = int(bounds.end.x)
		camera.limit_bottom = int(bounds.end.y)


func set_health(new_hp: int) -> void:
	health = clampi(new_hp, 0, max_health)
	health_changed.emit(health, max_health)
	if health <= 0:
		defeated.emit()


func take_damage(amount: int, _weapon_id: String = "", _attacker: Node2D = null) -> void:
	set_health(health - maxi(0, amount))
	add_screen_shake(4.5)


func apply_slow(_factor: float, _duration: float) -> bool:
	return false


func apply_chilli_effect(_factor: float, _duration: float) -> bool:
	return false


func apply_knockback(_impulse: Vector2) -> void:
	pass


func heal(amount: int) -> void:
	set_health(health + maxi(0, amount))


func add_screen_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func set_ui_blocked(blocked: bool) -> void:
	if player_input != null:
		player_input.ui_blocked = blocked


func _on_attack_requested() -> void:
	var item_id: String = ""
	if inventory != null:
		var slot_data: Dictionary = inventory.get_active_slot_data()
		item_id = String(slot_data.get("id", ""))
	visual.play_attack_feedback(item_id)


func _on_pickup_requested() -> void:
	visual.play_pickup_feedback()
