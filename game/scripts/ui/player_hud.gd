class_name PlayerHUD
extends CanvasLayer
## Manages the 100 HP bar, touch controls, zone label, FPS indicator, and back button.

signal back_to_menu_requested

@onready var joystick := %VirtualJoystick
@onready var attack_button: Button = %AttackButton
@onready var pickup_button: Button = %PickupButton
@onready var sprint_button: Button = %SprintButton
@onready var back_button: Button = %BackButton
@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var zone_label: Label = %ZoneLabel
@onready var coins_label: Label = %CoinsLabel
@onready var alive_label: Label = %AliveLabel
@onready var fps_label: Label = %FPSLabel
@onready var feedback_label: Label = %FeedbackLabel
@onready var minimap := %ColonyMinimap
@onready var inventory_bar := %InventoryBar
@onready var talk_button: Button = %TalkButton
@onready var stall_dialog := %StallDialogUI

var _player: CharacterBody2D
var _player_input: Node
var _near_bhaiya: Node2D = null
var _feedback_timer: float = 0.0
var _fps_accum: float = 0.0


func _ready() -> void:
	back_button.pressed.connect(func() -> void: back_to_menu_requested.emit())
	feedback_label.text = ""
	if talk_button != null:
		talk_button.visible = false
		talk_button.pressed.connect(_on_talk_button_pressed)
	if stall_dialog != null:
		stall_dialog.dialog_closed.connect(_on_stall_dialog_closed)


func _process(delta: float) -> void:
	_fps_accum += delta
	if _fps_accum >= 0.4:
		_fps_accum = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	if _feedback_timer > 0.0:
		_feedback_timer = maxf(0.0, _feedback_timer - delta)
		if _feedback_timer == 0.0:
			feedback_label.text = ""

	if _player != null and _player_input != null and minimap != null:
		minimap.update_player(_player.global_position, _player_input.aim_direction)


func bind_player(player: CharacterBody2D) -> void:
	_player = player
	_player_input = player.player_input
	player.health_changed.connect(_on_health_changed)
	player.coins_changed.connect(set_coins)
	player.action_feedback.connect(_on_action_feedback)
	_on_health_changed(player.health, player.max_health)
	set_coins(int(player.get("coins")))

	if inventory_bar != null and player.inventory != null:
		inventory_bar.bind_inventory(player.inventory)

	if player.weapon_controller != null:
		player.weapon_controller.nearby_bhaiya_changed.connect(_on_nearby_bhaiya_changed)
		player.weapon_controller.talk_to_bhaiya_requested.connect(_open_stall_dialog)

	joystick.direction_changed.connect(_on_joystick_direction_changed)
	attack_button.button_down.connect(_on_attack_down)
	pickup_button.button_down.connect(_on_pickup_down)
	sprint_button.button_down.connect(_on_sprint_down)
	sprint_button.button_up.connect(_on_sprint_up)


func set_zone_name(zone_text: String) -> void:
	if zone_label.text != zone_text:
		zone_label.text = zone_text


func set_coins(amount: int) -> void:
	if coins_label != null:
		coins_label.text = "₹%d" % amount


func set_alive_count(alive: int, total: int = 20) -> void:
	if alive_label != null:
		alive_label.text = "Alive: %d/%d" % [alive, total]


func set_talk_prompt(visible_flag: bool, bhaiya_name: String = "") -> void:
	if talk_button == null:
		return
	talk_button.visible = visible_flag
	if visible_flag:
		talk_button.text = "TALK: %s [E]" % bhaiya_name


func _on_nearby_bhaiya_changed(bhaiya: Node2D) -> void:
	_near_bhaiya = bhaiya
	if bhaiya != null:
		set_talk_prompt(true, String(bhaiya.get("bhaiya_name")))
	else:
		set_talk_prompt(false)


func _on_talk_button_pressed() -> void:
	if _near_bhaiya != null:
		_open_stall_dialog(_near_bhaiya)


func _open_stall_dialog(bhaiya: Node2D) -> void:
	if stall_dialog == null or _player == null or bhaiya == null:
		return
	_player.set_ui_blocked(true)
	stall_dialog.open_for(_player, String(bhaiya.get("bhaiya_name")), String(bhaiya.get("stall_title")))


func _on_stall_dialog_closed() -> void:
	if _player != null:
		_player.set_ui_blocked(false)


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current_hp
	health_label.text = "%d / %d HP" % [current_hp, max_hp]


func _on_action_feedback(message: String) -> void:
	feedback_label.text = message
	_feedback_timer = 0.7


func _on_joystick_direction_changed(dir: Vector2) -> void:
	if _player_input != null:
		_player_input.set_touch_move(dir)


func _on_attack_down() -> void:
	if _player_input != null:
		_player_input.trigger_touch_attack()


func _on_pickup_down() -> void:
	if _player_input != null:
		_player_input.trigger_touch_pickup()


func _on_sprint_down() -> void:
	if _player_input != null:
		_player_input.set_touch_sprint(true)


func _on_sprint_up() -> void:
	if _player_input != null:
		_player_input.set_touch_sprint(false)
