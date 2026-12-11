extends Node3D
## Chapter 2: Running Indian Train with reserved window seat (Sit/Stand), vendors, arrival & deboarding.

const CITY_SCENE_PATH := "res://scenes/city_3d.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const Player3DScript := preload("res://scripts/story3d/player_3d.gd")
const StoryHUDScript := preload("res://scripts/story3d/story_hud.gd")
const StoryChatScript := preload("res://scripts/story3d/story_chat_ui.gd")
const InteractableScript := preload("res://scripts/story3d/interactable_3d.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")

var _player: CharacterBody3D
var _hud: CanvasLayer
var _chat_ui: Control
var _coach_root: Node3D
var _scenery_strips: Array[Node3D] = []
var _fans: Array[Node3D] = []
var _vendor_rigs: Array[Dictionary] = []
var _journey_time: float = 0.0
var _journey_duration: float = 36.0
var _train_speed: float = 30.0
var _arriving: bool = false
var _arrived: bool = false
var _arrive_btn: Button
var _seat_btn: Button
var _progress_bar: ProgressBar
var _progress_lbl: Label
var _speed_lbl: Label
var _call_timer: float = 2.0
var _chug_timer: float = 0.6
var _horn_played: bool = false
var _coach_sway_t: float = 0.0
var _dest_platform: Node3D = null
var _door_marker: Node3D = null


func _ready() -> void:
	VoiceTTS.stop_all()
	_setup_environment()
	_coach_root = Node3D.new()
	add_child(_coach_root)
	_build_train_coach()
	_build_moving_scenery()
	_spawn_seat_and_door()
	_spawn_vendors()

	# Player starts inside coach doorway stepping in from Patna platform!
	_player = Player3DScript.new()
	_player.position = Vector3(0.0, 0.2, 10.2)
	add_child(_player)
	_player.interact_pressed_with_target.connect(_on_interact)

	_hud = StoryHUDScript.new()
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.set_combat_controls_visible(false)
	var dest_city: String = String(StoryState.selected_city.get("city", "New Delhi"))
	_hud.set_location_and_mission("Coach S3 • Seat 14", "Walk to Seat 14 [E] to Sit or Talk to Vendors!")
	_hud.show_feedback("Boarded Express Train! Walk to your Window Seat 14 [E]")
	_hud.menu_requested.connect(func() -> void:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)

	_chat_ui = StoryChatScript.new()
	_hud.add_child(_chat_ui)
	_chat_ui.closed.connect(func() -> void:
		VoiceTTS.set_ambient_muted(false)
		_player.set_ui_blocked(false)
	)
	_chat_ui.transaction_completed.connect(_on_bought_snack)

	_build_journey_ui(dest_city)
	SfxSynth.play_train_horn(self)


func _build_journey_ui(dest_city: String) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.12, 0.22, 0.88)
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
	panel.offset_right = 338.0
	panel.offset_bottom = 248.0
	_hud.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "12309 PATNA EXPRESS • COACH S3 • SEAT 14"
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.99, 0.80, 0.26, 1.0))
	vb.add_child(hdr)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Patna Jn -> %s" % dest_city
	_progress_lbl.add_theme_font_size_override("font_size", 13)
	_progress_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	vb.add_child(_progress_lbl)

	_speed_lbl = Label.new()
	_speed_lbl.text = "Speed: 92 km/h • Vendors in Aisle [E]"
	_speed_lbl.add_theme_font_size_override("font_size", 11)
	_speed_lbl.add_theme_color_override("font_color", Color(0.70, 0.92, 0.84, 1.0))
	vb.add_child(_speed_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.max_value = _journey_duration
	_progress_bar.value = 0.0
	_progress_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_progress_bar.show_percentage = false
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.14, 0.20, 0.30, 1.0)
	pb_bg.set_corner_radius_all(6)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.12, 0.72, 0.46, 1.0)
	pb_fill.set_corner_radius_all(6)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	vb.add_child(_progress_bar)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 8)
	vb.add_child(btn_hb)

	_seat_btn = Button.new()
	_seat_btn.text = "SIT SEAT 14 [E]"
	_seat_btn.focus_mode = Control.FOCUS_NONE
	_seat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seat_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_seat_btn.add_theme_font_size_override("font_size", 12)
	var s_sb := StyleBoxFlat.new()
	s_sb.bg_color = Color(0.14, 0.36, 0.58, 1.0)
	s_sb.set_corner_radius_all(8)
	_seat_btn.add_theme_stylebox_override("normal", s_sb)
	_seat_btn.add_theme_stylebox_override("hover", s_sb)
	_seat_btn.pressed.connect(func() -> void:
		if _player.is_seated:
			_player.stand_up_from_seat()
		else:
			_player.sit_on_seat(Vector3(-1.35, 0.28, 2.0), PI * 0.42, Vector3(-0.35, 0.2, 2.0))
	)
	btn_hb.add_child(_seat_btn)

	_arrive_btn = Button.new()
	_arrive_btn.text = "ARRIVE NOW ->"
	_arrive_btn.focus_mode = Control.FOCUS_NONE
	_arrive_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arrive_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_arrive_btn.add_theme_font_size_override("font_size", 12)
	var a_sb := StyleBoxFlat.new()
	a_sb.bg_color = Color(0.84, 0.44, 0.12, 1.0)
	a_sb.set_corner_radius_all(8)
	_arrive_btn.add_theme_stylebox_override("normal", a_sb)
	_arrive_btn.add_theme_stylebox_override("hover", a_sb)
	_arrive_btn.pressed.connect(_on_arrive_btn_pressed)
	btn_hb.add_child(_arrive_btn)


func _process(delta: float) -> void:
	if not _arrived:
		_journey_time += delta
		if _arriving:
			_train_speed = move_toward(_train_speed, 0.0, 12.0 * delta)
			if _train_speed <= 0.1:
				_on_train_stopped()
		elif _journey_time >= _journey_duration and not _chat_ui.visible:
			_trigger_arrival()

	_coach_sway_t += delta * 6.5
	var sway_scale: float = _train_speed / 30.0
	_coach_root.position.y = sin(_coach_sway_t) * 0.025 * sway_scale
	_coach_root.rotation.z = sin(_coach_sway_t * 0.5) * 0.006 * sway_scale

	if _train_speed > 0.05:
		for strip: Node3D in _scenery_strips:
			strip.position.z += _train_speed * delta
			if strip.position.z > 65.0:
				strip.position.z -= 130.0

	for f: Node3D in _fans:
		f.rotation.y += 10.5 * delta

	for vr: Dictionary in _vendor_rigs:
		var node := vr["node"] as Node3D
		var base_z: float = float(vr["base_z"])
		node.position.z = base_z + sin(_coach_sway_t * 0.22 + base_z) * 1.4

	if _train_speed > 5.0:
		_chug_timer -= delta
		if _chug_timer <= 0.0:
			_chug_timer = 1.15 * (30.0 / maxf(10.0, _train_speed))
			SfxSynth.play_train_chug(self)

	if not _horn_played and _journey_time > 18.0:
		_horn_played = true
		SfxSynth.play_train_horn(self)

	if not _arrived and not _chat_ui.visible:
		_call_timer -= delta
		if _call_timer <= 0.0:
			_call_timer = 7.5
			var calls: Array[String] = ["train_paani", "train_chips", "train_chai"]
			VoiceTTS.play_clip(self, calls[randi() % calls.size()], 1.0, false, true)

	var rem: int = maxi(0, int(ceil(_journey_duration - _journey_time)))
	var kmh: int = int(round((_train_speed / 30.0) * 92.0))
	var dest_city: String = String(StoryState.selected_city.get("city", "New Delhi"))
	if _seat_btn != null:
		_seat_btn.text = "STAND UP [Space]" if _player.is_seated else "SIT SEAT 14 [E]"
	if _arrived:
		_hud.set_location_and_mission("Arrived: %s Jn!" % dest_city, "Stand up [Space] & Exit Door [E] onto Platform!")
		_progress_lbl.text = "Arrived at %s Junction!" % dest_city
		if _speed_lbl != null:
			_speed_lbl.text = "Speed: 0 km/h • Train Stopped on PF-1"
	else:
		_hud.set_location_and_mission("Train to %s (%ds)" % [dest_city, rem], "Sit in Seat 14 [E] or Buy Paani/Chips [E]")
		_progress_lbl.text = "Patna Jn -> %s (ETA %ds)" % [dest_city, rem]
		if _speed_lbl != null:
			_speed_lbl.text = "Speed: %d km/h • Paani ₹20 & Chips ₹20 in Aisle" % kmh
	if _progress_bar != null:
		_progress_bar.value = minf(_journey_time, _journey_duration)

	var markers: Array[Dictionary] = [
		{"pos": Vector2(-1.35, 2.0), "color": Color(0.18, 0.82, 0.48), "label": "YOUR SEAT 14"},
		{"pos": Vector2(0.0, -4.5), "color": Color(0.22, 0.72, 0.96), "label": "PAANI ₹20"},
		{"pos": Vector2(0.0, 4.0), "color": Color(0.95, 0.56, 0.16), "label": "CHIPS ₹20"},
		{"pos": Vector2(0.0, 11.4), "color": Color(0.98, 0.78, 0.20), "label": "EXIT DOOR"},
	]
	_hud.update_map(Vector2(_player.position.x, _player.position.z), _player.rotation.y, markers, "COACH S3")


func _trigger_arrival() -> void:
	if _arriving or _arrived:
		return
	_arriving = true
	_arrive_btn.disabled = true
	_arrive_btn.text = "SLOWING DOWN..."
	SfxSynth.play_train_horn(self)
	# Build destination station platform outside the coach door!
	_dest_platform = Node3D.new()
	add_child(_dest_platform)
	Props3D.add_box(_dest_platform, Vector3(7.0, -0.25, 0.0), Vector3(9.5, 0.5, 36.0), Color(0.64, 0.62, 0.58), false)
	Props3D.add_box(_dest_platform, Vector3(2.5, 0.02, 0.0), Vector3(0.4, 0.04, 36.0), Color(0.96, 0.76, 0.14), false)
	Props3D.add_box(_dest_platform, Vector3(6.8, 2.4, 8.0), Vector3(0.2, 1.3, 5.2), Color(0.96, 0.74, 0.08), false)
	var st_lbl := Label3D.new()
	st_lbl.text = String(StoryState.selected_city.get("station", "JUNCTION")).to_upper()
	st_lbl.position = Vector3(6.6, 2.4, 8.0)
	st_lbl.rotation.y = -PI * 0.5
	st_lbl.font_size = 44
	st_lbl.pixel_size = 0.008
	st_lbl.modulate = Color(0.1, 0.1, 0.1)
	_dest_platform.add_child(st_lbl)


func _on_arrive_btn_pressed() -> void:
	if _arrived:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(CITY_SCENE_PATH)
	else:
		_trigger_arrival()


func _on_train_stopped() -> void:
	_arrived = true
	_arrive_btn.disabled = false
	_arrive_btn.text = "EXIT PLATFORM ->"
	var g_sb := StyleBoxFlat.new()
	g_sb.bg_color = Color(0.07, 0.52, 0.39, 1.0)
	g_sb.set_corner_radius_all(8)
	_arrive_btn.add_theme_stylebox_override("normal", g_sb)
	_arrive_btn.add_theme_stylebox_override("hover", g_sb)
	_hud.show_feedback("Arrived at %s! Walk to Coach Door [E] or click EXIT PLATFORM!" % String(StoryState.selected_city.get("city", "City")))
	if _door_marker != null:
		_door_marker.set("prompt_label", "Press [E] Get Down onto Platform")


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.26, 0.56, 0.86)
	mat.sky_horizon_color = Color(0.96, 0.78, 0.56)
	sky.sky_material = mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.92
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 40.0, 0.0)
	sun.light_energy = 1.2
	add_child(sun)


func _build_train_coach() -> void:
	Props3D.add_box(self, Vector3(0.0, -0.15, 0.0), Vector3(4.3, 0.3, 26.0), Color(0.26, 0.27, 0.30), true)
	Props3D.add_box(self, Vector3(0.0, 0.01, 0.0), Vector3(1.1, 0.03, 25.6), Color(0.45, 0.36, 0.28), false)
	Props3D.add_box(_coach_root, Vector3(0.0, 3.12, 0.0), Vector3(4.3, 0.2, 26.0), Color(0.88, 0.86, 0.82), false)
	Props3D.add_box(self, Vector3(0.0, 1.5, -13.0), Vector3(4.3, 3.1, 0.3), Color(0.20, 0.34, 0.52), true)
	Props3D.add_box(self, Vector3(0.0, 1.5, 13.0), Vector3(4.3, 3.1, 0.3), Color(0.20, 0.34, 0.52), true)

	# Glowing LED Coach Info Display at Front Bulkhead
	Props3D.add_box(_coach_root, Vector3(0.0, 2.55, -12.78), Vector3(2.8, 0.44, 0.10), Color(0.06, 0.08, 0.11), false)
	var coach_led := Label3D.new()
	coach_led.text = "COACH S3  ->  %s" % String(StoryState.selected_city.get("city", "NEW DELHI")).to_upper()
	coach_led.position = Vector3(0.0, 2.55, -12.70)
	coach_led.font_size = 30
	coach_led.pixel_size = 0.0065
	coach_led.modulate = Color(1.0, 0.52, 0.16)
	_coach_root.add_child(coach_led)

	# Left wall (-2.08): continuous window bars; Right wall (+2.08): leaves open Exit Doorway at z = 10.2..12.6!
	Props3D.add_box(self, Vector3(-2.08, 0.5, 0.0), Vector3(0.18, 1.0, 26.0), Color(0.20, 0.38, 0.58), true)
	Props3D.add_box(_coach_root, Vector3(-2.08, 2.68, 0.0), Vector3(0.18, 0.72, 26.0), Color(0.20, 0.38, 0.58), true)
	Props3D.add_box(self, Vector3(2.08, 0.5, -1.6), Vector3(0.18, 1.0, 22.8), Color(0.20, 0.38, 0.58), true)
	Props3D.add_box(_coach_root, Vector3(2.08, 2.68, -1.6), Vector3(0.18, 0.72, 22.8), Color(0.20, 0.38, 0.58), true)
	Props3D.add_box(_coach_root, Vector3(2.08, 2.68, 11.4), Vector3(0.18, 0.72, 2.8), Color(0.20, 0.38, 0.58), false)
	# Yellow Coach Exit Doorway grab rails & glowing EXIT sign
	Props3D.add_cylinder(_coach_root, Vector3(2.04, 1.35, 10.1), 0.04, 2.2, Color(0.96, 0.78, 0.14), false)
	Props3D.add_cylinder(_coach_root, Vector3(2.04, 1.35, 12.6), 0.04, 2.2, Color(0.96, 0.78, 0.14), false)
	var exit_sign := Label3D.new()
	exit_sign.text = "EXIT DOOR [E]"
	exit_sign.position = Vector3(1.94, 2.38, 11.4)
	exit_sign.rotation.y = -PI * 0.5
	exit_sign.font_size = 28
	exit_sign.pixel_size = 0.0065
	exit_sign.modulate = Color(0.32, 0.96, 0.56)
	_coach_root.add_child(exit_sign)

	for sx: float in [-2.08, 2.08]:
		for pz: float in [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0]:
			Props3D.add_box(_coach_root, Vector3(sx, 1.65, pz), Vector3(0.2, 1.7, 0.45), Color(0.20, 0.38, 0.58), false)
		for bar_y: float in [1.18, 1.42, 1.66, 1.90]:
			var bar_len: float = 25.0 if sx < 0.0 else 21.8
			var bar_z: float = 0.0 if sx < 0.0 else -1.6
			Props3D.add_box(_coach_root, Vector3(sx, bar_y, bar_z), Vector3(0.04, 0.03, bar_len), Color(0.76, 0.79, 0.84), false)

	for bz: float in [-10.0, -6.0, -2.0, 2.0, 6.0]:
		for side_x: float in [-1.36, 1.36]:
			var is_my_seat := (absf(bz - 2.0) < 0.2 and side_x < 0.0)
			var seat_col := Color(0.10, 0.50, 0.56) if is_my_seat else Color(0.12, 0.38, 0.70)
			Props3D.add_box(self, Vector3(side_x, 0.48, bz), Vector3(1.18, 0.16, 1.45), seat_col, true)
			Props3D.add_box(_coach_root, Vector3(side_x, 0.85, bz + 0.65), Vector3(1.14, 0.65, 0.12), seat_col, false)
			Props3D.add_box(_coach_root, Vector3(side_x, 2.08, bz), Vector3(1.05, 0.10, 1.45), Color(0.38, 0.40, 0.44), false)
		if int(absf(bz)) % 4 == 2:
			Props3D.add_box(_coach_root, Vector3(-1.35, 2.34, bz), Vector3(0.65, 0.42, 0.48), Color(0.72, 0.22, 0.18), false)
			Props3D.add_box(_coach_root, Vector3(1.35, 2.30, bz), Vector3(0.55, 0.34, 0.55), Color(0.16, 0.52, 0.38), false)

	var s14_lbl := Label3D.new()
	s14_lbl.text = "YOUR SEAT 14 [E]"
	s14_lbl.position = Vector3(-1.90, 1.50, 2.0)
	s14_lbl.rotation.y = PI * 0.5
	s14_lbl.font_size = 26
	s14_lbl.pixel_size = 0.006
	s14_lbl.modulate = Color(0.45, 0.98, 0.68)
	_coach_root.add_child(s14_lbl)

	var pax_spots: Array[Dictionary] = [
		{"pos": Vector3(-1.35, 0.28, -6.0), "col": Color(0.84, 0.54, 0.20), "yaw": PI},
		{"pos": Vector3(1.35, 0.28, -2.0), "col": Color(0.72, 0.22, 0.46), "yaw": PI},
		{"pos": Vector3(-1.35, 0.28, 6.0), "col": Color(0.24, 0.54, 0.34), "yaw": PI},
	]
	for p: Dictionary in pax_spots:
		var pr := Props3D.build_human_rig(p["col"], false, true, false)
		var pn := pr["root"] as Node3D
		pn.position = p["pos"]
		pn.rotation.y = float(p["yaw"])
		(pr["l_leg"] as Node3D).rotation.x = 1.35
		(pr["r_leg"] as Node3D).rotation.x = 1.35
		_coach_root.add_child(pn)

	for fz: float in [-8.0, -2.0, 4.0, 9.0]:
		var fan := Node3D.new()
		fan.position = Vector3(0.0, 2.92, fz)
		Props3D.add_cylinder(fan, Vector3.ZERO, 0.12, 0.14, Color(0.88, 0.88, 0.90), false)
		Props3D.add_box(fan, Vector3.ZERO, Vector3(0.95, 0.04, 0.12), Color(0.85, 0.85, 0.88), false)
		Props3D.add_box(fan, Vector3.ZERO, Vector3(0.12, 0.04, 0.95), Color(0.85, 0.85, 0.88), false)
		_coach_root.add_child(fan)
		_fans.append(fan)


func _spawn_seat_and_door() -> void:
	# Reserved Window Seat 14
	var seat := InteractableScript.new()
	add_child(seat)
	seat.setup(Vector3(-1.05, 0.0, 2.0), "Press [E] Sit / Stand at Window Seat 14", "window_seat", {}, "SEAT 14 (WINDOW) [E]")

	# Coach Exit Door at z = 11.4
	_door_marker = InteractableScript.new()
	add_child(_door_marker)
	_door_marker.setup(Vector3(0.8, 0.0, 11.4), "Train Moving... Wait for Arrival [E]", "coach_exit_door", {}, "COACH DOOR [E]")


func _build_moving_scenery() -> void:
	for s_idx in range(2):
		var strip := Node3D.new()
		strip.position = Vector3(0.0, -1.2, -65.0 + float(s_idx) * 65.0)
		add_child(strip)
		_scenery_strips.append(strip)

		Props3D.add_box(strip, Vector3(-28.0, -0.5, 0.0), Vector3(44.0, 0.4, 65.0), Color(0.32, 0.58, 0.24), false)
		Props3D.add_box(strip, Vector3(28.0, -0.5, 0.0), Vector3(44.0, 0.4, 65.0), Color(0.38, 0.62, 0.26), false)
		Props3D.add_box(strip, Vector3(-26.0, -0.46, 12.0), Vector3(14.0, 0.42, 18.0), Color(0.88, 0.78, 0.22), false)
		Props3D.add_indian_house(strip, Vector3(-22.0, -0.3, -15.0), Vector2(5.0, 4.5), 3.4, Color(0.86, 0.68, 0.52), false)
		Props3D.add_indian_house(strip, Vector3(21.0, -0.3, 18.0), Vector2(5.5, 4.5), 3.6, Color(0.80, 0.86, 0.76), false)

		for tz: float in [-26.0, -13.0, 0.0, 13.0, 26.0]:
			Props3D.add_tree(strip, Vector3(-11.5, -0.3, tz), 1.35)
			Props3D.add_tree(strip, Vector3(12.0, -0.3, tz + 4.0), 1.25)
			Props3D.add_cylinder(strip, Vector3(-4.2, 2.3, tz), 0.11, 5.4, Color(0.45, 0.47, 0.50), false)
			Props3D.add_box(strip, Vector3(-3.6, 4.7, tz), Vector3(1.4, 0.08, 0.08), Color(0.45, 0.47, 0.50), false)


func _spawn_vendors() -> void:
	var vendors: Array[Dictionary] = [
		{
			"z": -4.5,
			"name": "Paani Seller Bhaiya",
			"prompt": "Press [E] Buy Paani Bottle (₹20)",
			"col": Color(0.16, 0.52, 0.82),
			"mode": "paani",
			"title": "PAANI ₹20 [E]",
			"greet": "Paani bottle! Thanda paani ₹20 ka hai bhaiya! Kitni chahiye?",
			"clip": "train_paani",
			"tray_type": "paani",
			"items": [
				{"id": "paani", "name": "Thanda Paani Bottle", "keyword": "paani", "ask": 20, "current": 20, "min": 15},
			],
		},
		{
			"z": 4.2,
			"name": "Chips & Chai Seller",
			"prompt": "Press [E] Buy Chips (₹20) / Chai (₹10)",
			"col": Color(0.86, 0.42, 0.14),
			"mode": "chips",
			"title": "CHIPS & CHAI [E]",
			"greet": "Chips Kurkure ₹20 aur Garam Chai ₹10! Kya loge bhaiya?",
			"clip": "train_chips",
			"tray_type": "chips",
			"items": [
				{"id": "chips", "name": "Masala Chips Packet", "keyword": "chips", "ask": 20, "current": 20, "min": 15},
				{"id": "chai", "name": "Garam Masala Chai", "keyword": "chai", "ask": 10, "current": 10, "min": 8},
			],
		},
	]

	for v: Dictionary in vendors:
		var rig := Props3D.build_human_rig(v["col"], true)
		var npc := rig["root"] as Node3D
		npc.position = Vector3(0.0, 0.0, float(v["z"]))
		npc.rotation.y = PI
		add_child(npc)
		_vendor_rigs.append({"node": npc, "base_z": float(v["z"])})

		var tray := Node3D.new()
		tray.position = Vector3(0.0, 1.02, -0.34)
		Props3D.add_box(tray, Vector3.ZERO, Vector3(0.54, 0.10, 0.36), Color(0.42, 0.28, 0.16), false)
		if String(v["tray_type"]) == "paani":
			for bx: float in [-0.16, 0.0, 0.16]:
				Props3D.add_cylinder(tray, Vector3(bx, 0.16, 0.0), 0.045, 0.22, Color(0.24, 0.72, 0.96), false)
		else:
			Props3D.add_box(tray, Vector3(-0.12, 0.14, 0.0), Vector3(0.16, 0.18, 0.06), Color(0.92, 0.22, 0.16), false)
			Props3D.add_box(tray, Vector3(0.10, 0.14, 0.0), Vector3(0.16, 0.18, 0.06), Color(0.95, 0.76, 0.14), false)
		npc.add_child(tray)

		var inter := InteractableScript.new()
		npc.add_child(inter)
		inter.setup(Vector3.ZERO, String(v["prompt"]), "train_vendor", v, String(v["title"]))


func _on_interact(target: Node3D) -> void:
	var t_type: String = String(target.get("interact_type"))
	if t_type == "window_seat":
		if _player.is_seated:
			_player.stand_up_from_seat()
		else:
			_player.sit_on_seat(Vector3(-1.35, 0.28, 2.0), PI * 0.42, Vector3(-0.35, 0.2, 2.0))
	elif t_type == "coach_exit_door":
		if not _arrived:
			_hud.show_feedback("Train chal rahi hai! Click 'PULL INTO STATION' or wait!")
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file(CITY_SCENE_PATH)
	elif t_type == "train_vendor":
		if _player.is_seated:
			_player.stand_up_from_seat()
		var data: Dictionary = target.get("payload")
		var items_copy: Array[Dictionary] = []
		for it: Dictionary in data.get("items", []):
			items_copy.append(it.duplicate())
		VoiceTTS.set_ambient_muted(true)
		_player.set_ui_blocked(true)
		_chat_ui.open_chat("train_vendor", String(data["name"]), items_copy, String(data["greet"]), String(data["clip"]))


func _on_bought_snack(_mode: String, item_id: String, price: int) -> void:
	StoryState.snacks_bought.append(item_id)
	_hud.refresh_wallet()
	_hud.show_feedback("Bought %s for ₹%d!" % [item_id.capitalize(), price])
