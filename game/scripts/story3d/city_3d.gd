extends Node3D
## Chapter 3: Bhasha Yatra City Explorer — talk with locals at Metro, Auto Stand, Chai Shop, Park & Landmark in their native language!

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const STATION_SCENE_PATH := "res://scenes/station_3d.tscn"

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const Player3DScript := preload("res://scripts/story3d/player_3d.gd")
const StoryHUDScript := preload("res://scripts/story3d/story_hud.gd")
const StoryChatScript := preload("res://scripts/story3d/story_chat_ui.gd")
const InteractableScript := preload("res://scripts/story3d/interactable_3d.gd")
const CityCulture := preload("res://scripts/story3d/city_culture.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")

var _player: CharacterBody3D
var _hud: CanvasLayer
var _chat_ui: Control
var _city: Dictionary = {}
var _culture: Dictionary = {}

var _metro_pos := Vector2(-4.0, -14.0)
var _auto_pos := Vector2(-12.0, -4.5)
var _bazaar_pos := Vector2(24.0, 22.0)
var _park_pos := Vector2(-26.0, 24.0)
var _landmark_pos := Vector2(-26.0, -28.0)

var _traffic_auto: Node3D = null
var _traffic_z: float = -70.0
var _spots_talked: Dictionary = {}


func _ready() -> void:
	VoiceTTS.stop_all()
	_city = StoryState.selected_city
	if _city.is_empty():
		StoryState.reset_story()
		_city = StoryState.selected_city
	_culture = CityCulture.get_profile(_city)

	_setup_environment()
	_build_city_world()

	_player = Player3DScript.new()
	_player.position = Vector3(0.0, 0.2, 16.0)
	add_child(_player)
	_player.interact_pressed_with_target.connect(_on_interact)

	_hud = StoryHUDScript.new()
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.set_combat_controls_visible(false)
	_refresh_mission_banner()
	_hud.show_feedback(String(_city.get("greeting", "Swagat hai!")))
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

	_show_arrival_popup()


func _process(delta: float) -> void:
	if _traffic_auto != null:
		_traffic_z += 7.5 * delta
		if _traffic_z > 75.0:
			_traffic_z = -75.0
		_traffic_auto.position.z = _traffic_z

	if _player == null or _hud == null:
		return
	var markers: Array[Dictionary] = [
		{"pos": _metro_pos, "color": Color(0.22, 0.56, 0.96), "label": "METRO STATION"},
		{"pos": _auto_pos, "color": Color(0.98, 0.78, 0.14), "label": "ROAD AUTO"},
		{"pos": _bazaar_pos, "color": Color(0.94, 0.46, 0.16), "label": "CHAI SHOP"},
		{"pos": _park_pos, "color": Color(0.16, 0.80, 0.38), "label": "CITY PARK"},
		{"pos": _landmark_pos, "color": Color(0.76, 0.32, 0.88), "label": String(_city.get("landmark", "LANDMARK"))},
	]
	var c_title: String = "%s • %s" % [String(_city.get("city", "City")).to_upper(), String(_culture.get("language", "Hindi")).to_upper()]
	_hud.update_map(Vector2(_player.position.x, _player.position.z), _player.rotation.y, markers, c_title)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.26, 0.54, 0.84)
	mat.sky_horizon_color = Color(0.96, 0.76, 0.52)
	sky.sky_material = mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.88
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _build_city_world() -> void:
	var city_name: String = String(_city.get("city", "New Delhi"))
	var station_name: String = String(_city.get("station", "City Junction"))
	var landmark_name: String = String(_city.get("landmark", "City Chowk"))
	var accent := Color(String(_city.get("accent_color", "#EA580C")))

	# Ground + main asphalt cross-roads with Indian yellow centerlines & footpaths
	Props3D.add_box(self, Vector3(0.0, -0.25, 0.0), Vector3(170.0, 0.5, 170.0), Color(0.75, 0.69, 0.57), true)
	Props3D.add_box(self, Vector3(0.0, 0.01, 0.0), Vector3(13.2, 0.03, 165.0), Color(0.70, 0.67, 0.62), false)
	Props3D.add_box(self, Vector3(0.0, 0.01, 0.0), Vector3(165.0, 0.03, 13.2), Color(0.70, 0.67, 0.62), false)
	Props3D.add_box(self, Vector3(0.0, 0.025, 0.0), Vector3(11.0, 0.04, 165.0), Color(0.20, 0.21, 0.24), false)
	Props3D.add_box(self, Vector3(0.0, 0.025, 0.0), Vector3(165.0, 0.04, 11.0), Color(0.20, 0.21, 0.24), false)
	Props3D.add_box(self, Vector3(0.0, 0.04, 0.0), Vector3(0.24, 0.04, 160.0), Color(0.95, 0.74, 0.14), false)
	Props3D.add_box(self, Vector3(0.0, 0.04, 0.0), Vector3(160.0, 0.04, 0.24), Color(0.95, 0.74, 0.14), false)

	# City Railway Station Exit Gate (Travel to Any Other Indian City!)
	Props3D.add_indian_house(self, Vector3(0.0, 0.0, 26.0), Vector2(14.0, 6.0), 5.0, Color(0.86, 0.62, 0.36), false)
	var st_lbl := Label3D.new()
	st_lbl.text = "%s\n[E] BOARD TRAIN TO NEXT CITY" % station_name.to_upper()
	st_lbl.position = Vector3(0.0, 4.2, 22.8)
	st_lbl.rotation.y = PI
	st_lbl.font_size = 38
	st_lbl.pixel_size = 0.0085
	st_lbl.modulate = Color(0.98, 0.85, 0.22)
	add_child(st_lbl)
	var reboard := InteractableScript.new()
	add_child(reboard)
	reboard.setup(Vector3(0.0, 0.0, 22.0), "Press [E] Board Train to Another City", "back_patna", {}, "TRAIN STATION [E]", 8.0)

	# 1. Overhead City Metro Station + Metro Staff NPC
	Props3D.add_cylinder(self, Vector3(-7.6, 3.2, -16.0), 0.55, 6.4, Color(0.55, 0.56, 0.58), true)
	Props3D.add_cylinder(self, Vector3(7.6, 3.2, -16.0), 0.55, 6.4, Color(0.55, 0.56, 0.58), true)
	Props3D.add_box(self, Vector3(0.0, 6.4, -16.0), Vector3(24.0, 1.4, 2.8), Color(0.46, 0.48, 0.52), false)
	Props3D.add_box(self, Vector3(0.0, 7.3, -16.0), Vector3(14.0, 0.9, 0.18), Color(0.10, 0.36, 0.68), false)
	var metro_lbl := Label3D.new()
	metro_lbl.text = String(_culture.get("metro_name", "CITY METRO"))
	metro_lbl.position = Vector3(0.0, 7.3, -14.5)
	metro_lbl.font_size = 34
	metro_lbl.pixel_size = 0.008
	metro_lbl.modulate = Color(1.0, 0.98, 0.90)
	add_child(metro_lbl)
	_spawn_language_npc(
		Vector3(_metro_pos.x, 0.0, _metro_pos.y), 0.0, Color(0.14, 0.38, 0.68),
		"Metro Staff", "Metro Station", "METRO STAFF [E]", "metro"
	)

	# 2. Road Auto Stand + Auto Driver NPC + Traffic Sign
	Props3D.add_auto_rickshaw(self, Vector3(_auto_pos.x, 0.0, _auto_pos.y), PI * 0.5)
	_spawn_language_npc(
		Vector3(_auto_pos.x + 2.0, 0.0, _auto_pos.y + 1.0), -PI * 0.5, Color(0.24, 0.52, 0.32),
		"Auto Driver", "Roadside Auto Stand", "AUTO DRIVER [E]", "auto"
	)
	Props3D.add_box(self, Vector3(6.6, 2.5, 4.0), Vector3(3.4, 1.3, 0.14), Color(0.07, 0.44, 0.24), false)
	var meme_lbl := Label3D.new()
	meme_lbl.text = String(_culture.get("traffic_meme", "CITY CENTER ->"))
	meme_lbl.position = Vector3(6.6, 2.5, 4.10)
	meme_lbl.font_size = 24
	meme_lbl.pixel_size = 0.0058
	meme_lbl.modulate = Color(1.0, 0.98, 0.94)
	add_child(meme_lbl)

	# 3. Roadside Chai & Local Food Stall + Chaiwala NPC
	Props3D.add_bazaar_stall(self, Vector3(_bazaar_pos.x, 0.0, _bazaar_pos.y), Color(0.86, 0.42, 0.14))
	var stall_lbl := Label3D.new()
	stall_lbl.text = String(_culture.get("stall_name", "CHAI SHOP"))
	stall_lbl.position = Vector3(_bazaar_pos.x, 3.2, _bazaar_pos.y)
	stall_lbl.font_size = 28
	stall_lbl.pixel_size = 0.0068
	stall_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stall_lbl.modulate = Color(1.0, 0.94, 0.68)
	stall_lbl.outline_size = 6
	add_child(stall_lbl)
	_spawn_language_npc(
		Vector3(_bazaar_pos.x + 1.8, 0.0, _bazaar_pos.y + 1.6), PI, Color(0.95, 0.94, 0.90),
		"Chai Shop Bhaiya", "Roadside Chai & Food Shop", "CHAI SHOP [E]", "chai"
	)

	# 4. City Park + Local Park Friend NPC + Park Bench
	_build_city_park()

	# 5. Famous City Landmark + Local Guide NPC + Phrasebook Board
	Props3D.add_box(self, Vector3(_landmark_pos.x, 0.25, _landmark_pos.y), Vector3(12.0, 0.5, 12.0), Color(0.65, 0.60, 0.54), true)
	Props3D.add_box(self, Vector3(_landmark_pos.x - 3.5, 4.0, _landmark_pos.y), Vector3(2.2, 8.0, 2.2), accent, true)
	Props3D.add_box(self, Vector3(_landmark_pos.x + 3.5, 4.0, _landmark_pos.y), Vector3(2.2, 8.0, 2.2), accent, true)
	Props3D.add_box(self, Vector3(_landmark_pos.x, 7.2, _landmark_pos.y), Vector3(9.6, 2.2, 2.4), accent.lightened(0.15), true)
	var lm_lbl := Label3D.new()
	lm_lbl.text = "%s\n(%s)" % [landmark_name, city_name]
	lm_lbl.position = Vector3(_landmark_pos.x, 9.6, _landmark_pos.y)
	lm_lbl.font_size = 46
	lm_lbl.pixel_size = 0.010
	lm_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lm_lbl.modulate = Color(1.0, 0.96, 0.84)
	lm_lbl.outline_size = 8
	add_child(lm_lbl)

	_spawn_language_npc(
		Vector3(_landmark_pos.x + 2.5, 0.0, _landmark_pos.y + 5.5), 0.0, Color(0.72, 0.30, 0.52),
		"Local City Guide", landmark_name, "CITY GUIDE NPC [E]", "landmark"
	)

	Props3D.add_box(self, Vector3(_landmark_pos.x - 4.0, 1.3, _landmark_pos.y + 5.5), Vector3(2.8, 1.5, 0.16), Color(0.09, 0.24, 0.42), true)
	var info_inter := InteractableScript.new()
	add_child(info_inter)
	info_inter.setup(Vector3(_landmark_pos.x - 4.0, 0.0, _landmark_pos.y + 6.2), "Press [E] Open %s Phrasebook & Info" % city_name, "city_info_board", {}, "PHRASEBOOK [E]", 6.5)

	# 6. Indian Colony Houses, Roadside Trees & Moving Auto Traffic
	var house_cols: Array[Color] = [
		Color(0.88, 0.76, 0.62), Color(0.75, 0.84, 0.76), Color(0.76, 0.83, 0.90), Color(0.88, 0.69, 0.62)
	]
	var house_spots: Array[Vector3] = [
		Vector3(-18.0, 0.0, -14.0), Vector3(16.0, 0.0, -40.0), Vector3(-42.0, 0.0, -14.0),
		Vector3(42.0, 0.0, 14.0), Vector3(-40.0, 0.0, 38.0), Vector3(38.0, 0.0, -18.0),
		Vector3(24.0, 0.0, -24.0),
	]
	for i in range(house_spots.size()):
		Props3D.add_indian_house(self, house_spots[i], Vector2(10.0, 8.0), 5.6, house_cols[i % house_cols.size()], true)

	for tz: float in [-45.0, -25.0, -10.0, 10.0, 28.0, 45.0]:
		Props3D.add_tree(self, Vector3(-8.2, 0.0, tz), 1.1)
		Props3D.add_tree(self, Vector3(8.2, 0.0, tz), 1.1)
		Props3D.add_street_lamp(self, Vector3(-6.2, 0.0, tz + 6.0))

	_traffic_auto = Node3D.new()
	_traffic_auto.position = Vector3(-2.6, 0.0, _traffic_z)
	add_child(_traffic_auto)
	Props3D.add_auto_rickshaw(_traffic_auto, Vector3.ZERO, 0.0)


func _spawn_language_npc(pos: Vector3, yaw: float, shirt_col: Color, npc_name: String, spot_role: String, overhead: String, spot_key: String) -> void:
	var rig := Props3D.build_human_rig(shirt_col, false, false, false)
	var node := rig["root"] as Node3D
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	var inter := InteractableScript.new()
	node.add_child(inter)
	inter.setup(
		Vector3.ZERO,
		"Press [E] Talk in %s with %s" % [String(_culture.get("language", "Local")), npc_name],
		"language_npc",
		{"npc_name": npc_name, "spot_role": spot_role, "spot_key": spot_key},
		overhead,
		7.0
	)


func _build_city_park() -> void:
	var px: float = _park_pos.x
	var pz: float = _park_pos.y
	Props3D.add_box(self, Vector3(px, 0.015, pz), Vector3(22.0, 0.04, 20.0), Color(0.24, 0.58, 0.24), false)
	Props3D.add_box(self, Vector3(px, 0.025, pz), Vector3(17.5, 0.04, 15.5), Color(0.68, 0.44, 0.32), false)
	Props3D.add_box(self, Vector3(px, 0.035, pz), Vector3(14.5, 0.04, 12.5), Color(0.26, 0.62, 0.25), false)

	Props3D.add_box(self, Vector3(px + 10.8, 1.8, pz - 2.2), Vector3(0.55, 3.6, 0.55), Color(0.84, 0.52, 0.22), true)
	Props3D.add_box(self, Vector3(px + 10.8, 1.8, pz + 2.2), Vector3(0.55, 3.6, 0.55), Color(0.84, 0.52, 0.22), true)
	Props3D.add_box(self, Vector3(px + 10.8, 3.6, pz), Vector3(0.7, 0.85, 5.2), Color(0.12, 0.46, 0.28), false)
	var park_lbl := Label3D.new()
	park_lbl.text = String(_culture.get("park_name", "CITY PARK"))
	park_lbl.position = Vector3(px + 11.2, 3.6, pz)
	park_lbl.rotation.y = PI * 0.5
	park_lbl.font_size = 32
	park_lbl.pixel_size = 0.0072
	park_lbl.modulate = Color(1.0, 0.96, 0.80)
	add_child(park_lbl)

	# Central Fountain
	Props3D.add_cylinder(self, Vector3(px, 0.28, pz), 2.2, 0.56, Color(0.78, 0.75, 0.70), true)
	Props3D.add_cylinder(self, Vector3(px, 0.45, pz), 1.9, 0.24, Color(0.24, 0.68, 0.92), false)
	Props3D.add_cylinder(self, Vector3(px, 1.0, pz), 0.28, 1.3, Color(0.78, 0.75, 0.70), false)
	Props3D.add_sphere(self, Vector3(px, 1.85, pz), 0.34, Color(0.56, 0.88, 1.0, 0.85), Vector3(1.0, 1.4, 1.0))

	_spawn_language_npc(
		Vector3(px + 3.2, 0.0, pz - 1.5), -PI * 0.5, Color(0.18, 0.48, 0.78),
		"Park Local Friend", "City Park", "PARK FRIEND [E]", "park"
	)

	Props3D.add_box(self, Vector3(px - 4.2, 0.34, pz + 1.5), Vector3(0.85, 0.14, 2.2), Color(0.46, 0.28, 0.16), true)
	Props3D.add_box(self, Vector3(px - 4.55, 0.68, pz + 1.5), Vector3(0.12, 0.56, 2.2), Color(0.46, 0.28, 0.16), false)
	var bench_inter := InteractableScript.new()
	add_child(bench_inter)
	bench_inter.setup(Vector3(px - 3.3, 0.0, pz + 1.5), "Press [E] Sit on Park Bench", "park_bench", {}, "BENCH [E]", 5.5)

	for t_off: Vector2 in [Vector2(-7.5, -6.5), Vector2(7.5, -6.5), Vector2(-7.5, 6.5), Vector2(7.5, 6.5)]:
		Props3D.add_tree(self, Vector3(px + t_off.x, 0.0, pz + t_off.y), 1.25)
		Props3D.add_street_lamp(self, Vector3(px + t_off.x * 0.65, 0.0, pz + t_off.y * 0.65))


func _on_interact(target: Node3D) -> void:
	var t_type: String = String(target.get("interact_type"))
	if t_type == "language_npc":
		var p: Dictionary = target.get("payload") as Dictionary
		var s_key: String = String(p.get("spot_key", "park"))
		_spots_talked[s_key] = true
		_refresh_mission_banner()

		var lang: String = String(_culture.get("language", "Hindi"))
		var voice: String = String(_culture.get("tts_voice", "hi-IN-MadhurNeural"))
		var hello_p: String = String(_culture.get("hello_phrase", "Namaste!"))
		var npc_n: String = String(p.get("npc_name", "Local Friend"))
		var spot_r: String = String(p.get("spot_role", "City"))
		var phrases: Array = _culture.get("phrases", [])
		var items: Array[Dictionary] = []
		for ph: Variant in phrases:
			items.append({
				"id": s_key,
				"name": String(ph),
				"language": lang,
				"tts_voice": voice,
				"spot_role": spot_r,
				"facts": String(_culture.get("facts", "")),
				"hello_phrase": hello_p,
				"ask": 0,
				"current": 0,
				"min": 0,
			})
		if items.is_empty():
			items.append({"id": s_key, "name": hello_p, "language": lang, "tts_voice": voice, "spot_role": spot_r, "facts": "", "hello_phrase": hello_p, "ask": 0, "current": 0, "min": 0})
		VoiceTTS.set_ambient_muted(true)
		_player.set_ui_blocked(true)
		_chat_ui.open_chat("park_friend", "%s (%s)" % [npc_n, lang], items, hello_p, "")
	elif t_type == "park_bench":
		if _player.is_seated:
			_player.stand_up_from_seat()
		else:
			_player.sit_on_seat(Vector3(_park_pos.x - 4.0, 0.35, _park_pos.y + 1.5), PI * 0.5, Vector3(_park_pos.x - 2.8, 0.25, _park_pos.y + 1.5))
	elif t_type == "city_info_board":
		_show_city_info_card()
	elif t_type == "back_patna":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(STATION_SCENE_PATH)


func _refresh_mission_banner() -> void:
	var city_n: String = String(_city.get("city", "City"))
	var lang_n: String = String(_culture.get("language", "Hindi"))
	var done_cnt: int = _spots_talked.size()
	if done_cnt < 5:
		_hud.set_location_and_mission("%s • %s" % [city_n, lang_n], "Talk to Locals (%d/5): Metro, Auto, Chai, Park, Landmark!" % done_cnt)
	else:
		_hud.set_location_and_mission("%s • %s Mastered!" % [city_n, lang_n], "5/5 Spots Explored! Board Train [E] to Visit Another City!")


func _show_arrival_popup() -> void:
	_player.set_ui_blocked(true)
	var pop := Control.new()
	pop.set_anchors_preset(Control.PRESET_FULL_RECT)
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud.add_child(pop)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.08, 0.76)
	pop.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pop.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560.0, 320.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.96, 0.91, 0.99)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.06, 0.46, 0.43, 1.0)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 20.0
	sb.content_margin_bottom = 20.0
	card.add_theme_stylebox_override("panel", sb)
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var city_n: String = String(_city.get("city", "City"))
	var lang_n: String = String(_culture.get("language", "Hindi"))
	var hdr := Label.new()
	hdr.text = "WELCOME TO %s! 🗣️ LEARN %s" % [city_n.to_upper(), lang_n.to_upper()]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.06, 0.40, 0.38, 1.0))
	vb.add_child(hdr)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color(0.16, 0.18, 0.22, 1.0))
	desc.text = (
		"Local Greeting:\n%s\n\n" % String(_culture.get("hello_phrase", "Namaste!"))
		+ "• Open the Street Map [M] and walk to all 5 spots: Metro Station, Road Auto Stand, Chai Shop, City Park, and Landmark.\n"
		+ "• Talk with locals [E] — they reply in %s voice with pronunciation & translation!\n" % lang_n
		+ "• Visit Train Station [E] anytime to travel to another Indian city."
	)
	vb.add_child(desc)

	var go_btn := Button.new()
	go_btn.text = "START EXPLORING %s ->" % city_n.to_upper()
	go_btn.custom_minimum_size = Vector2(0.0, 46.0)
	go_btn.focus_mode = Control.FOCUS_NONE
	go_btn.add_theme_font_size_override("font_size", 15)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.07, 0.50, 0.39, 1.0)
	b_sb.set_corner_radius_all(10)
	go_btn.add_theme_stylebox_override("normal", b_sb)
	go_btn.add_theme_stylebox_override("hover", b_sb)
	go_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
	go_btn.pressed.connect(func() -> void:
		pop.queue_free()
		_player.set_ui_blocked(false)
	)
	vb.add_child(go_btn)


func _show_city_info_card() -> void:
	_player.set_ui_blocked(true)
	var pop := Control.new()
	pop.set_anchors_preset(Control.PRESET_FULL_RECT)
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud.add_child(pop)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.09, 0.76)
	pop.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pop.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560.0, 320.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.96, 0.92, 0.99)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.09, 0.30, 0.56, 1.0)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	card.add_theme_stylebox_override("panel", sb)
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "📖 %s (%s) — %s PHRASEBOOK" % [
		String(_city.get("city", "City")).to_upper(),
		String(_city.get("state", "India")),
		String(_culture.get("language", "Hindi")).to_upper(),
	]
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(0.09, 0.24, 0.45, 1.0))
	vb.add_child(hdr)

	var phrase_lines := ""
	for ph: Variant in _culture.get("phrases", []):
		phrase_lines += "• %s\n" % String(ph)

	var body_lbl := Label.new()
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 14)
	body_lbl.add_theme_color_override("font_color", Color(0.16, 0.18, 0.22, 1.0))
	body_lbl.text = "%s\n\nEssential Phrases:\n%s" % [String(_culture.get("facts", "")), phrase_lines]
	vb.add_child(body_lbl)

	var ok_btn := Button.new()
	ok_btn.text = "CLOSE PHRASEBOOK"
	ok_btn.custom_minimum_size = Vector2(0.0, 42.0)
	ok_btn.focus_mode = Control.FOCUS_NONE
	ok_btn.pressed.connect(func() -> void:
		pop.queue_free()
		_player.set_ui_blocked(false)
	)
	vb.add_child(ok_btn)
