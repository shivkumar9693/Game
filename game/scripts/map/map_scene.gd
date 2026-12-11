extends Node2D
## Coordinates the Railway Colony map, loot spawns, 19 AI bots, player, and HUD.

const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu.tscn"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ColonyData := preload("res://scripts/map/railway_colony_data.gd")
const LootSpawnerScript := preload("res://scripts/items/loot_spawner.gd")
const BotSpawnerScript := preload("res://scripts/bots/bot_spawner.gd")
const GameSettings := preload("res://scripts/core/game_settings.gd")

@onready var colony_builder: Node2D = $RailwayColonyBuilder
@onready var player_hud: CanvasLayer = $PlayerHUD

var _player: CharacterBody2D
var _zone_check_timer: float = 0.0
var _alive_bots: int = 19
var _player_kills: int = 0
var _match_over: bool = false


func _ready() -> void:
	colony_builder.build_map()
	var entities_layer := colony_builder.get_node("EntitiesLayer") as Node2D

	var spawner := LootSpawnerScript.new()
	spawner.name = "LootSpawner"
	add_child(spawner)
	spawner.spawn_initial_loot(entities_layer)

	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.position = ColonyData.SPAWN_POINT
	entities_layer.add_child(_player)

	_player.configure_camera_bounds(ColonyData.get_map_bounds())
	_player.defeated.connect(_on_player_defeated)

	var bots: Array[Node2D] = BotSpawnerScript.spawn_19_bots(entities_layer, _on_bot_eliminated)
	_alive_bots = bots.size()

	player_hud.bind_player(_player)
	player_hud.set_alive_count(_alive_bots + 1, 20)
	player_hud.back_to_menu_requested.connect(_return_to_menu)
	_update_zone_label()


func _process(delta: float) -> void:
	_zone_check_timer += delta
	if _zone_check_timer >= 0.2:
		_zone_check_timer = 0.0
		_update_zone_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_menu()


func _on_bot_eliminated(_bot_node: Node2D, killer_was_player: bool) -> void:
	_alive_bots = maxi(0, _alive_bots - 1)
	if killer_was_player:
		_player_kills += 1
	if not _match_over:
		player_hud.set_alive_count(_alive_bots + 1, 20)
	if _alive_bots == 0 and not _match_over:
		_match_over = true
		_show_match_banner("GULLY KA RAJA! (%s)\nAll 19 Bots Defeated! Kills: %d" % [GameSettings.get_difficulty_name(), _player_kills], true)


func _on_player_defeated() -> void:
	if _match_over:
		return
	_match_over = true
	_player.set_ui_blocked(true)
	player_hud.set_alive_count(_alive_bots, 20)
	_show_match_banner("ELIMINATED! Rank #%d\nKills: %d" % [_alive_bots + 1, _player_kills], false)


func _show_match_banner(title_text: String, is_win: bool) -> void:
	var overlay := CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	player_hud.get_node("HUDRoot").add_child(overlay)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(400.0, 0.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.96, 0.90, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.06, 0.56, 0.43, 1.0) if is_win else Color(0.78, 0.22, 0.20, 1.0)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 22.0
	sb.content_margin_bottom = 22.0
	card.add_theme_stylebox_override("panel", sb)
	overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.16, 0.14, 0.12, 1.0))
	vb.add_child(lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var retry := Button.new()
	retry.text = "PLAY AGAIN"
	retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_row.add_child(retry)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.pressed.connect(_return_to_menu)
	btn_row.add_child(menu_btn)


func _update_zone_label() -> void:
	if _player != null:
		player_hud.set_zone_name(ColonyData.get_zone_name(_player.global_position))


func _return_to_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
