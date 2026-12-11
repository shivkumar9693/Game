extends Node3D
## Chapter 1: Realistic 3D Patna Junction Railway Station with Express Train and Ticket Counter.

const TRAIN_SCENE_PATH := "res://scenes/train_3d.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const Player3DScript := preload("res://scripts/story3d/player_3d.gd")
const StoryHUDScript := preload("res://scripts/story3d/story_hud.gd")
const StatePickerScript := preload("res://scripts/story3d/state_picker_ui.gd")
const InteractableScript := preload("res://scripts/story3d/interactable_3d.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")

var _player: CharacterBody3D
var _hud: CanvasLayer
var _picker: Control
var _ticket_bought: bool = false
var _bat_picked: bool = false
var _station_steps_lbl: Label
var _station_cta_btn: Button
var _ticket_pill_lbl: Label


func _ready() -> void:
	VoiceTTS.stop_all()
	StoryState.reset_story()
	_setup_environment()
	_build_patna_station()

	_player = Player3DScript.new()
	_player.position = Vector3(0.0, 0.4, 2.5)
	add_child(_player)
	_player.interact_pressed_with_target.connect(_on_interact)

	_hud = StoryHUDScript.new()
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.set_combat_controls_visible(false)
	_hud.set_location_and_mission("Patna Junction (Bihar)", "Go to Ticket Counter [E] & Choose City")
	_hud.menu_requested.connect(func() -> void:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)

	_picker = StatePickerScript.new()
	_hud.add_child(_picker)
	_picker.city_chosen.connect(_on_city_chosen)
	_picker.closed.connect(func() -> void: _player.set_ui_blocked(false))

	_build_station_ui()
	VoiceTTS.play_clip(self, "patna_announce", 1.0, false)


func _process(_delta: float) -> void:
	if _player != null and _hud != null:
		var markers: Array[Dictionary] = [
			{"pos": Vector2(-8.0, -3.5), "color": Color(0.98, 0.78, 0.20), "label": "TICKET COUNTER"},
			{"pos": Vector2(0.0, -8.5), "color": Color(0.20, 0.65, 0.95), "label": "EXPRESS TRAIN"},
			{"pos": Vector2(7.0, 2.0), "color": Color(0.85, 0.55, 0.25), "label": "CRICKET BAT"},
		]
		_hud.update_map(Vector2(_player.position.x, _player.position.z), _player.rotation.y, markers, "PATNA JUNCTION")


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.28, 0.54, 0.84)
	mat.sky_horizon_color = Color(0.96, 0.78, 0.56)
	sky.sky_material = mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.88
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)


func _build_patna_station() -> void:
	# Main Kota-stone concrete platform + yellow tactile safety strip
	Props3D.add_box(self, Vector3(0.0, -0.25, 0.0), Vector3(50.0, 0.5, 15.0), Color(0.64, 0.62, 0.58), true)
	Props3D.add_box(self, Vector3(0.0, 0.02, -6.9), Vector3(50.0, 0.04, 0.42), Color(0.96, 0.76, 0.14), false)

	# Platform corrugated blue roof shelter on steel pillars + overhead lights
	for px: float in [-18.0, -9.0, 0.0, 9.0, 18.0]:
		Props3D.add_cylinder(self, Vector3(px, 2.3, 0.5), 0.16, 4.6, Color(0.24, 0.30, 0.36), true)
		Props3D.add_box(self, Vector3(px, 4.2, -2.5), Vector3(1.2, 0.12, 0.25), Color(1.0, 0.96, 0.84), false, 0.0, 0.2, 0.0)
	Props3D.add_box(self, Vector3(0.0, 4.6, 0.2), Vector3(44.0, 0.24, 11.2), Color(0.16, 0.35, 0.54), false)

	# Heritage Patna Junction Sandstone Building Backdrop along south edge (+Z)
	Props3D.add_box(self, Vector3(0.0, 2.8, 8.2), Vector3(50.0, 5.6, 1.4), Color(0.76, 0.42, 0.30), true)
	for arch_x: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		Props3D.add_box(self, Vector3(arch_x, 1.6, 7.42), Vector3(3.2, 3.2, 0.2), Color(0.24, 0.16, 0.14), false)
	# Heritage central dome
	Props3D.add_cylinder(self, Vector3(0.0, 6.2, 8.2), 2.2, 1.6, Color(0.88, 0.68, 0.44), false)
	Props3D.add_sphere(self, Vector3(0.0, 7.0, 8.2), 2.1, Color(0.92, 0.72, 0.46), Vector3(1.0, 0.75, 1.0))

	# Iconic Yellow Indian Railways Station Boards (both ends!)
	for bx: float in [-14.0, 14.0]:
		Props3D.add_cylinder(self, Vector3(bx - 2.4, 1.4, -5.2), 0.08, 2.8, Color(0.20, 0.22, 0.25), true)
		Props3D.add_cylinder(self, Vector3(bx + 2.4, 1.4, -5.2), 0.08, 2.8, Color(0.20, 0.22, 0.25), true)
		Props3D.add_box(self, Vector3(bx, 2.5, -5.2), Vector3(5.6, 1.35, 0.18), Color(0.96, 0.74, 0.08), true)
		var b_lbl := Label3D.new()
		b_lbl.text = "PATNA JUNCTION\nपटना जंक्शन"
		b_lbl.position = Vector3(bx, 2.5, -5.06)
		b_lbl.font_size = 46
		b_lbl.pixel_size = 0.0085
		b_lbl.modulate = Color(0.08, 0.08, 0.08)
		add_child(b_lbl)

	# Glowing Digital Train Departure Board
	Props3D.add_box(self, Vector3(0.0, 3.55, 7.35), Vector3(6.6, 1.1, 0.2), Color(0.08, 0.09, 0.11), false)
	var led := Label3D.new()
	led.text = "PF-1  12309 PATNA EXPRESS  ON TIME"
	led.position = Vector3(0.0, 3.55, 7.20)
	led.rotation.y = PI
	led.font_size = 38
	led.pixel_size = 0.008
	led.modulate = Color(1.0, 0.48, 0.16)
	add_child(led)

	# Railway Tracks + Detailed Indian Express Locomotive & LHB Coaches
	Props3D.add_railway_track(self, Vector3(0.0, -0.42, -9.4), 68.0)
	Props3D.add_railway_track(self, Vector3(0.0, -0.42, -14.2), 68.0)
	Props3D.add_indian_train(self, Vector3(4.0, -0.30, -9.4))

	# Detailed Ticket Counter Booth + Overhead Signage + Ticket Master inside
	Props3D.add_box(self, Vector3(-8.0, 1.35, -3.5), Vector3(4.4, 2.7, 2.2), Color(0.84, 0.48, 0.20), true)
	Props3D.add_box(self, Vector3(-8.0, 2.78, -3.5), Vector3(4.8, 0.22, 2.6), Color(0.14, 0.30, 0.52), false)
	Props3D.add_box(self, Vector3(-8.0, 1.45, -2.38), Vector3(2.4, 1.0, 0.06), Color(0.58, 0.78, 0.88), false)
	Props3D.add_box(self, Vector3(-8.0, 2.42, -2.36), Vector3(3.8, 0.44, 0.08), Color(0.09, 0.21, 0.40), false)
	var tc_lbl := Label3D.new()
	tc_lbl.text = "TICKET COUNTER • आरक्षण"
	tc_lbl.position = Vector3(-8.0, 2.42, -2.30)
	tc_lbl.font_size = 32
	tc_lbl.pixel_size = 0.007
	tc_lbl.modulate = Color(0.99, 0.84, 0.24)
	add_child(tc_lbl)
	var tm_rig := Props3D.build_human_rig(Color(0.95, 0.94, 0.90), false, true, true)
	var tm_npc := tm_rig["root"] as Node3D
	tm_npc.position = Vector3(-8.0, 0.0, -3.0)
	tm_npc.rotation.y = PI
	add_child(tm_npc)
	var ticket_kiosk := InteractableScript.new()
	add_child(ticket_kiosk)
	ticket_kiosk.setup(Vector3(-8.0, 0.0, -1.8), "Press [E] Choose Destination City", "ticket_counter", {}, "TICKET COUNTER [E]")

	# Train Boarding Door + Stairs + TTE Checker in black coat
	Props3D.add_box(self, Vector3(0.0, 0.25, -7.6), Vector3(2.0, 0.3, 0.8), Color(0.28, 0.30, 0.34), false)
	var tte_rig := Props3D.build_human_rig(Color(0.12, 0.13, 0.16), false, true, false)
	var tte_npc := tte_rig["root"] as Node3D
	tte_npc.position = Vector3(1.8, 0.0, -6.5)
	tte_npc.rotation.y = PI
	add_child(tte_npc)
	var train_door := InteractableScript.new()
	add_child(train_door)
	train_door.setup(Vector3(0.0, 0.0, -6.8), "Press [E] Board Express Train (Coach S3)", "board_train", {}, "COACH S3 DOOR [E]")

	# Station Chai Stall + Benches + Drinking Water Kiosk + Luggage Trolley
	Props3D.add_bazaar_stall(self, Vector3(13.0, 0.0, 4.2), Color(0.86, 0.42, 0.14), PI)
	var chai_rig := Props3D.build_human_rig(Color(0.94, 0.92, 0.88), true)
	var chai_npc := chai_rig["root"] as Node3D
	chai_npc.position = Vector3(13.0, 0.0, 3.0)
	add_child(chai_npc)

	# Drinking Water Kiosk (पीने का पानी)
	Props3D.add_box(self, Vector3(-16.0, 0.85, 3.6), Vector3(2.2, 1.7, 1.1), Color(0.16, 0.48, 0.78), true)
	Props3D.add_box(self, Vector3(-16.0, 1.80, 3.6), Vector3(2.4, 0.28, 1.25), Color(0.94, 0.94, 0.92), false)
	var wat_lbl := Label3D.new()
	wat_lbl.text = "पीने का पानी\nDRINKING WATER"
	wat_lbl.position = Vector3(-16.0, 1.25, 3.02)
	wat_lbl.rotation.y = PI
	wat_lbl.font_size = 24
	wat_lbl.pixel_size = 0.006
	wat_lbl.modulate = Color(1.0, 0.98, 0.94)
	add_child(wat_lbl)

	# Extra Platform Benches + Red Luggage Trolley
	for b_x: float in [-4.0, 14.5]:
		Props3D.add_box(self, Vector3(b_x, 0.34, 4.0), Vector3(2.4, 0.12, 0.72), Color(0.36, 0.40, 0.46), true)
		Props3D.add_box(self, Vector3(b_x, 0.68, 4.30), Vector3(2.4, 0.56, 0.10), Color(0.36, 0.40, 0.46), false)
	Props3D.add_box(self, Vector3(-11.0, 0.24, 1.6), Vector3(1.5, 0.14, 0.85), Color(0.76, 0.16, 0.16), true)
	Props3D.add_box(self, Vector3(-11.0, 0.58, 1.6), Vector3(0.7, 0.54, 0.45), Color(0.20, 0.36, 0.58), false)

	# Starter Cricket Bat pickup on steel station bench
	Props3D.add_box(self, Vector3(7.0, 0.35, 2.0), Vector3(2.6, 0.7, 0.95), Color(0.38, 0.42, 0.48), true)
	Props3D.add_box(self, Vector3(7.0, 0.76, 2.0), Vector3(0.65, 0.06, 0.14), Color(0.88, 0.69, 0.42), false)
	Props3D.add_cylinder(self, Vector3(7.45, 0.76, 2.0), 0.025, 0.30, Color(0.16, 0.62, 0.44), false, PI * 0.5)
	var bat_pick := InteractableScript.new()
	add_child(bat_pick)
	bat_pick.setup(Vector3(7.0, 0.0, 2.0), "Press [E] Pick Up Cricket Bat", "pickup_bat", {}, "CRICKET BAT [E]")

	# Waiting passengers with suitcases around platform
	var pass_spots: Array[Dictionary] = [
		{"pos": Vector3(-3.5, 0.0, 3.8), "col": Color(0.24, 0.48, 0.72), "yaw": 3.0},
		{"pos": Vector3(-2.6, 0.0, 4.1), "col": Color(0.76, 0.24, 0.48), "yaw": 3.2},
		{"pos": Vector3(4.5, 0.0, -3.6), "col": Color(0.28, 0.54, 0.32), "yaw": 0.2},
	]
	for ps: Dictionary in pass_spots:
		var pr := Props3D.build_human_rig(ps["col"], false)
		var pn := pr["root"] as Node3D
		pn.position = ps["pos"]
		pn.rotation.y = float(ps["yaw"])
		add_child(pn)
		Props3D.add_box(self, (ps["pos"] as Vector3) + Vector3(0.55, 0.28, 0.0), Vector3(0.52, 0.56, 0.28), Color(0.68, 0.24, 0.18), true)

	# Invisible boundary guardrails
	Props3D.add_box(self, Vector3(-25.5, 1.5, 0.0), Vector3(1.0, 3.0, 15.0), Color(0, 0, 0, 0), true).visible = false
	Props3D.add_box(self, Vector3(25.5, 1.5, 0.0), Vector3(1.0, 3.0, 15.0), Color(0, 0, 0, 0), true).visible = false
	Props3D.add_box(self, Vector3(0.0, 1.5, -7.8), Vector3(50.0, 3.0, 0.6), Color(0, 0, 0, 0), true).visible = false


func _on_interact(target: Node3D) -> void:
	var t_type: String = String(target.get("interact_type"))
	if t_type == "ticket_counter":
		_player.set_ui_blocked(true)
		_picker.open_picker()
	elif t_type == "board_train":
		if not _ticket_bought:
			_hud.show_feedback("TTE: Pehle Ticket Counter se ticket leke aao bhaiya!")
			_player.set_ui_blocked(true)
			_picker.open_picker()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file(TRAIN_SCENE_PATH)
	elif t_type == "pickup_bat":
		_bat_picked = true
		StoryState.add_weapon("cricket_bat")
		_player.switch_weapon("cricket_bat")
		_hud.show_feedback("Picked up Cricket Bat! [1/2]")
		_refresh_station_ui()
		target.queue_free()


func _on_city_chosen(city_info: Dictionary) -> void:
	_ticket_bought = true
	_player.set_ui_blocked(false)
	var dest: String = String(city_info.get("city", "New Delhi"))
	_hud.set_location_and_mission("Patna Jn • Ticket: %s" % dest, "Walk to Coach S3 Door [E] & Board Train!")
	_hud.show_feedback("Ticket Confirmed! Coach S3, Seat 14 (Window). Walk to Train Door [E]!")
	_refresh_station_ui()


func _build_station_ui() -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.12, 0.22, 0.86)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.98, 0.78, 0.22, 0.65)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = 68.0
	panel.offset_right = 304.0
	panel.offset_bottom = 222.0
	_hud.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	_ticket_pill_lbl = Label.new()
	_ticket_pill_lbl.text = "PF-1  •  12309 PATNA EXPRESS  •  ON TIME"
	_ticket_pill_lbl.add_theme_font_size_override("font_size", 12)
	_ticket_pill_lbl.add_theme_color_override("font_color", Color(0.99, 0.80, 0.26, 1.0))
	vb.add_child(_ticket_pill_lbl)

	_station_steps_lbl = Label.new()
	_station_steps_lbl.add_theme_font_size_override("font_size", 12)
	_station_steps_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.99, 1.0))
	vb.add_child(_station_steps_lbl)

	_station_cta_btn = Button.new()
	_station_cta_btn.focus_mode = Control.FOCUS_NONE
	_station_cta_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_station_cta_btn.add_theme_font_size_override("font_size", 13)
	_station_cta_btn.pressed.connect(_on_station_cta_pressed)
	vb.add_child(_station_cta_btn)
	_refresh_station_ui()


func _refresh_station_ui() -> void:
	if _station_steps_lbl == null:
		return
	var dest: String = String(StoryState.selected_city.get("city", "City"))
	var s1: String = "[✓] Ticket: PNBE -> %s (S3-14)" % dest if _ticket_bought else "[ ] 1. Book Ticket at Counter [E]"
	var s2: String = "[✓] Cricket Bat Ready" if _bat_picked else "[ ] 2. Cricket Bat on Bench [E]"
	var s3: String = "[ ] 3. Board Coach S3 Door [E]"
	_station_steps_lbl.text = "%s\n%s\n%s" % [s1, s2, s3]

	var b_sb := StyleBoxFlat.new()
	b_sb.set_corner_radius_all(8)
	if not _ticket_bought:
		_station_cta_btn.text = "OPEN TICKET COUNTER ->"
		b_sb.bg_color = Color(0.84, 0.44, 0.12, 1.0)
	else:
		_station_cta_btn.text = "BOARD COACH S3 TRAIN ->"
		b_sb.bg_color = Color(0.07, 0.50, 0.39, 1.0)
	_station_cta_btn.add_theme_stylebox_override("normal", b_sb)
	_station_cta_btn.add_theme_stylebox_override("hover", b_sb)


func _on_station_cta_pressed() -> void:
	if not _ticket_bought:
		_player.set_ui_blocked(true)
		_picker.open_picker()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(TRAIN_SCENE_PATH)
