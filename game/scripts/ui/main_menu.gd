extends Control
## Handles main menu navigation for Story Mode (3D), Battle Royale (2D), and Game Guide Docs.

const STORY_STATION_SCENE := "res://scenes/station_3d.tscn"
const BATTLE_ROYALE_SCENE := "res://scenes/map.tscn"
const GameSettings := preload("res://scripts/core/game_settings.gd")
const DocsUIScript := preload("res://scripts/ui/docs_ui.gd")

@onready var play_button: Button = %PlayButton
@onready var br_button: Button = %BattleRoyaleButton
@onready var difficulty_button: Button = %DifficultyButton
@onready var docs_button: Button = %DocsButton
@onready var daily_rewards_button: Button = %DailyRewardsButton
@onready var profile_button: Button = %ProfileButton
@onready var settings_button: Button = %SettingsButton
@onready var status_label: Label = %StatusLabel

var _docs_ui: Control


func _ready() -> void:
	play_button.pressed.connect(_on_story_pressed)
	if br_button != null:
		br_button.pressed.connect(_on_battle_royale_pressed)
	if difficulty_button != null:
		difficulty_button.pressed.connect(_on_difficulty_pressed)
		_refresh_difficulty_label()
	if docs_button != null:
		docs_button.pressed.connect(_on_docs_pressed)
	daily_rewards_button.pressed.connect(_on_daily_rewards_pressed)
	profile_button.pressed.connect(_on_profile_pressed)
	settings_button.pressed.connect(_on_settings_pressed)

	_docs_ui = DocsUIScript.new()
	add_child(_docs_ui)
	play_button.grab_focus()


func _on_story_pressed() -> void:
	var err := get_tree().change_scene_to_file(STORY_STATION_SCENE)
	if err != OK:
		status_label.text = "Could not load Story Mode (error %d)." % err


func _on_battle_royale_pressed() -> void:
	var err := get_tree().change_scene_to_file(BATTLE_ROYALE_SCENE)
	if err != OK:
		status_label.text = "Could not load Battle Royale (error %d)." % err


func _on_difficulty_pressed() -> void:
	GameSettings.cycle_difficulty()
	_refresh_difficulty_label()


func _refresh_difficulty_label() -> void:
	if difficulty_button != null:
		difficulty_button.text = "BR DIFFICULTY: %s" % GameSettings.get_difficulty_name().to_upper()


func _on_docs_pressed() -> void:
	if _docs_ui != null:
		_docs_ui.open_docs()


func _on_daily_rewards_pressed() -> void:
	status_label.text = "Daily Rewards: Chai & 7-day streak coming soon!"


func _on_profile_pressed() -> void:
	status_label.text = "Profile: Gully stats & skins coming soon!"


func _on_settings_pressed() -> void:
	status_label.text = "Settings: Sound & controls coming soon!"
