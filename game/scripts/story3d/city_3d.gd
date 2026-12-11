extends Node3D
## Chapter 3: Chosen Indian City open world with Landmarks, PG Rent Quest, Bazaar, and Street Fights.

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const STATION_SCENE_PATH := "res://scenes/station_3d.tscn"

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const Player3DScript := preload("res://scripts/story3d/player_3d.gd")
const StoryHUDScript := preload("res://scripts/story3d/story_hud.gd")
const StoryChatScript := preload("res://scripts/story3d/story_chat_ui.gd")
const InteractableScript := preload("res://scripts/story3d/interactable_3d.gd")
const PgRoomBuilder := preload("res://scripts/story3d/pg_room_builder.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")

var _player: CharacterBody3D
var _hud: CanvasLayer
var _chat_ui: Control
var _city: Dictionary = {}
var _pg_pos := Vector2(28.0, -24.0)
var _budget_pg_pos := Vector2(-24.0, -2.0)
var _landmark_pos := Vector2(-26.0, -28.0)
var _bazaar_pos := Vector2(24.0, 22.0)
var _park_pos := Vector2(-26.0, 24.0)
var _traffic_auto: Node3D = null
var _traffic_z: float = -70.0

var _talked_to_pg_owner: bool = false
var _broker_rig: Dictionary = {}
var _broker_node: Node3D = null
var _broker_inter: Node3D = null
var _broker_callout: Label3D = null
var _broker_state: String = "idle" # idle -> waving -> leading -> at_budget_pg
var _broker_waypoints: Array[Vector3] = []
var _broker_wp_idx: int = 0
var _broker_wave_t: float = 0.0
var _room_fan: Node3D = null
var _arrival_popup: Control = null
var _main_gate_pivot: Node3D = null
var _budget_gate_pivot: Node3D = null
var _gate_anim_target: Node3D = null
var _gate_open_t: float = 0.0
var _fancy_refs: Dictionary = {}
var _dirty_refs: Dictionary = {}
var _tv_on: bool = false
var _tv_channel: int = 0
var _tv_anim_t: float = 0.0
var _ac_on: bool = false
var _ac_temp: int = 18
var _bath_timer: float = 0.0
var _active_shower_fx: Node3D = null
var _played_room_reaction: bool = false
var _remote_panel: Control = null
var _remote_tv_btn: Button = null
var _remote_ac_btn: Button = null
var _remote_temp_btn: Button = null


func _ready() -> void:
	VoiceTTS.stop_all()
	_city = StoryState.selected_city
	if _city.is_empty():
		StoryState.reset_story()
		_city = StoryState.selected_city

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
	_chat_ui.closed.connect(_on_chat_closed)
	_chat_ui.transaction_completed.connect(_on_transaction)

	_build_pg_room_interior()
	_build_room_remote_ui()
	_show_arrival_popup()


func _on_chat_closed() -> void:
	VoiceTTS.set_ambient_muted(false)
	_player.set_ui_blocked(false)
	if _talked_to_pg_owner and not StoryState.pg_rent_paid and _broker_state == "idle":
		_broker_state = "waving"
		if _broker_callout != null:
			_broker_callout.text = "Psst! Idhar aao! Sasta PG! 👋 [E]"
			_broker_callout.modulate = Color(0.99, 0.88, 0.24)
		_hud.show_feedback("Deal nahi hui? Dekho bagal mein ladka ishara kar raha hai [E]!")


func _process(delta: float) -> void:
	if _traffic_auto != null:
		_traffic_z += 7.5 * delta
		if _traffic_z > 75.0:
			_traffic_z = -75.0
		_traffic_auto.position.z = _traffic_z

	if _room_fan != null:
		_room_fan.rotation.y += 8.5 * delta

	if _gate_anim_target != null:
		_gate_open_t += delta
		_gate_anim_target.rotation.y = lerpf(_gate_anim_target.rotation.y, -1.65, minf(1.0, delta * 7.0))
		if _gate_open_t >= 0.48:
			_gate_anim_target = null
			_enter_pg_room()

	if _tv_on and not _fancy_refs.is_empty():
		_tv_anim_t += delta
		var tv_lbl := _fancy_refs["tv_label"] as Label3D
		var tv_scr := _fancy_refs["tv_screen"] as MeshInstance3D
		var frame_idx: int = (_tv_channel + int(floor(_tv_anim_t * 0.45))) % 4
		var shows: Array[String] = [
			"CARTOON TV\nTOM & JERRY CHASE!",
			"CARTOON TV\nMOTU PATLU SAMOSA!",
			"CARTOON TV\nCHHOTA BHEEM LADDU!",
			"CARTOON TV\nSHINCHAN DANCE!",
		]
		var cols: Array[Color] = [
			Color(0.18, 0.56, 0.88), Color(0.92, 0.54, 0.16), Color(0.20, 0.72, 0.42), Color(0.84, 0.28, 0.56)
		]
		tv_lbl.text = shows[frame_idx]
		tv_lbl.modulate = Color(1.0, 0.98, 0.86)
		var mat := tv_scr.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = cols[frame_idx]
			mat.emission_enabled = true
			mat.emission = cols[frame_idx]
			mat.emission_energy_multiplier = 0.9

	if _bath_timer > 0.0:
		_bath_timer = maxf(0.0, _bath_timer - delta)
		if _bath_timer == 0.0 and _active_shower_fx != null:
			_active_shower_fx.visible = false
			_active_shower_fx = null

	_step_broker_ai(delta)

	if _player == null or _hud == null:
		return
	var markers: Array[Dictionary] = [
		{"pos": _pg_pos, "color": Color(0.18, 0.82, 0.48), "label": "PG HOUSE"},
		{"pos": _landmark_pos, "color": Color(0.98, 0.72, 0.16), "label": String(_city.get("landmark", "LANDMARK"))},
		{"pos": _bazaar_pos, "color": Color(0.24, 0.68, 0.96), "label": "BAZAAR"},
	]
	if _broker_state != "idle" and _broker_node != null:
		markers.append({"pos": Vector2(_broker_node.position.x, _broker_node.position.z), "color": Color(0.98, 0.48, 0.18), "label": "SASTA PG GUY"})
	if _broker_state == "leading" or _broker_state == "at_budget_pg" or StoryState.rented_pg_type == "budget_pg":
		markers.append({"pos": _budget_pg_pos, "color": Color(0.22, 0.88, 0.72), "label": "SASTA GALLI PG"})
	markers.append({"pos": _park_pos, "color": Color(0.16, 0.78, 0.36), "label": "CITY PARK"})

	var c_title: String = "%s (%s)" % [String(_city.get("city", "City")).to_upper(), String(_city.get("state", "India")).to_upper()]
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
	var pg_name: String = String(_city.get("pg_name", "Colony Boys PG"))
	var accent := Color(String(_city.get("accent_color", "#EA580C")))

	# Ground + main asphalt cross-roads with Indian yellow centerlines & footpaths
	Props3D.add_box(self, Vector3(0.0, -0.25, 0.0), Vector3(170.0, 0.5, 170.0), Color(0.75, 0.69, 0.57), true)
	Props3D.add_box(self, Vector3(0.0, 0.01, 0.0), Vector3(13.2, 0.03, 165.0), Color(0.70, 0.67, 0.62), false)
	Props3D.add_box(self, Vector3(0.0, 0.01, 0.0), Vector3(165.0, 0.03, 13.2), Color(0.70, 0.67, 0.62), false)
	Props3D.add_box(self, Vector3(0.0, 0.025, 0.0), Vector3(11.0, 0.04, 165.0), Color(0.20, 0.21, 0.24), false)
	Props3D.add_box(self, Vector3(0.0, 0.025, 0.0), Vector3(165.0, 0.04, 11.0), Color(0.20, 0.21, 0.24), false)
	Props3D.add_box(self, Vector3(0.0, 0.04, 0.0), Vector3(0.24, 0.04, 160.0), Color(0.95, 0.74, 0.14), false)
	Props3D.add_box(self, Vector3(0.0, 0.04, 0.0), Vector3(160.0, 0.04, 0.24), Color(0.95, 0.74, 0.14), false)

	# City Railway Station Exit Gate behind spawn
	Props3D.add_indian_house(self, Vector3(0.0, 0.0, 26.0), Vector2(14.0, 6.0), 5.0, Color(0.86, 0.62, 0.36), false)
	var st_lbl := Label3D.new()
	st_lbl.text = station_name.to_upper()
	st_lbl.position = Vector3(0.0, 4.2, 22.8)
	st_lbl.rotation.y = PI
	st_lbl.font_size = 48
	st_lbl.pixel_size = 0.01
	st_lbl.modulate = Color(0.98, 0.85, 0.22)
	add_child(st_lbl)

	# Option to travel again from City Station
	var reboard := InteractableScript.new()
	add_child(reboard)
	reboard.setup(Vector3(0.0, 0.0, 22.0), "Press [E] Travel to Another State", "back_patna", {}, "RAILWAY EXIT [E]")

	# Starter Cricket Bat right outside station so player can grab it right away!
	if not StoryState.inventory_weapons.has("cricket_bat"):
		Props3D.add_box(self, Vector3(3.2, 0.45, 13.0), Vector3(0.9, 0.12, 0.2), Color(0.88, 0.68, 0.38), false)
		var bat_pick := InteractableScript.new()
		add_child(bat_pick)
		bat_pick.setup(Vector3(3.2, 0.0, 13.0), "Press [E] Pick Up Cricket Bat", "pickup_bat", {}, "CRICKET BAT [E]")

	# 1. PG Building + Signboard + PG Owner Uncle (glasses & grey hair!)
	Props3D.add_indian_house(self, Vector3(_pg_pos.x, 0.0, _pg_pos.y - 6.0), Vector2(12.0, 9.0), 6.5, Color(0.76, 0.85, 0.78), true)
	Props3D.add_box(self, Vector3(_pg_pos.x, 3.3, _pg_pos.y - 1.38), Vector3(6.2, 0.9, 0.16), Color(0.06, 0.46, 0.43), false)
	var pg_sign := Label3D.new()
	pg_sign.text = pg_name.to_upper()
	pg_sign.position = Vector3(_pg_pos.x, 3.3, _pg_pos.y - 1.25)
	pg_sign.font_size = 38
	pg_sign.pixel_size = 0.008
	pg_sign.modulate = Color(1.0, 0.96, 0.82)
	add_child(pg_sign)

	var pg_rig := Props3D.build_human_rig(Color(0.92, 0.90, 0.84), true, true, true)
	var pg_owner := pg_rig["root"] as Node3D
	pg_owner.position = Vector3(_pg_pos.x, 0.0, _pg_pos.y)
	pg_owner.rotation.y = PI
	add_child(pg_owner)
	var pg_inter := InteractableScript.new()
	pg_owner.add_child(pg_inter)
	pg_inter.setup(Vector3.ZERO, "Press [E] Talk to PG Owner (%s)" % pg_name, "pg_owner", {}, "PG OWNER [E]")

	_main_gate_pivot = _add_pg_gate(Vector3(_pg_pos.x, 0.0, _pg_pos.y - 1.44))
	var main_pg_door := InteractableScript.new()
	add_child(main_pg_door)
	main_pg_door.setup(Vector3(_pg_pos.x, 0.0, _pg_pos.y - 1.3), "PG Gate (Get Key from Uncle) [E]", "main_pg_door", {}, "PG GATE [E]")

	# 1B. Neighbor Broker Guy (makes Ishara if deal isn't done!) + Budget Galli PG
	_broker_rig = Props3D.build_human_rig(Color(0.22, 0.56, 0.44), false, false, false)
	_broker_node = _broker_rig["root"] as Node3D
	_broker_node.position = Vector3(_pg_pos.x - 9.0, 0.0, _pg_pos.y + 1.2)
	_broker_node.rotation.y = PI * 0.85
	add_child(_broker_node)
	_broker_callout = Label3D.new()
	_broker_callout.text = "Local Guy"
	_broker_callout.position = Vector3(0.0, 2.35, 0.0)
	_broker_callout.font_size = 30
	_broker_callout.pixel_size = 0.0075
	_broker_callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_broker_callout.modulate = Color(0.85, 0.92, 0.98)
	_broker_callout.outline_size = 8
	_broker_node.add_child(_broker_callout)
	_broker_inter = InteractableScript.new()
	_broker_node.add_child(_broker_inter)
	_broker_inter.setup(Vector3.ZERO, "Press [E] Talk to Local Guy", "broker_guy", {}, "")

	Props3D.add_indian_house(self, Vector3(_budget_pg_pos.x, 0.0, _budget_pg_pos.y - 5.5), Vector2(10.5, 8.0), 5.8, Color(0.88, 0.78, 0.62), true)
	Props3D.add_box(self, Vector3(_budget_pg_pos.x, 3.1, _budget_pg_pos.y - 1.38), Vector3(5.6, 0.85, 0.16), Color(0.76, 0.34, 0.12), false)
	var bpg_sign := Label3D.new()
	bpg_sign.text = "SASTA GALLI PG • ₹3600"
	bpg_sign.position = Vector3(_budget_pg_pos.x, 3.1, _budget_pg_pos.y - 1.25)
	bpg_sign.font_size = 34
	bpg_sign.pixel_size = 0.008
	bpg_sign.modulate = Color(1.0, 0.96, 0.84)
	add_child(bpg_sign)
	_budget_gate_pivot = _add_pg_gate(Vector3(_budget_pg_pos.x, 0.0, _budget_pg_pos.y - 1.44))
	var budget_pg_door := InteractableScript.new()
	add_child(budget_pg_door)
	budget_pg_door.setup(Vector3(_budget_pg_pos.x, 0.0, _budget_pg_pos.y - 1.2), "Budget PG Gate (Talk to Broker first) [E]", "budget_pg_door", {}, "SASTA PG GATE [E]")

	# 2. State-Specific Famous City Landmark Monument!
	Props3D.add_box(self, Vector3(_landmark_pos.x, 0.25, _landmark_pos.y), Vector3(12.0, 0.5, 12.0), Color(0.65, 0.60, 0.54), true)
	Props3D.add_box(self, Vector3(_landmark_pos.x - 3.5, 4.0, _landmark_pos.y), Vector3(2.2, 8.0, 2.2), accent, true)
	Props3D.add_box(self, Vector3(_landmark_pos.x + 3.5, 4.0, _landmark_pos.y), Vector3(2.2, 8.0, 2.2), accent, true)
	Props3D.add_box(self, Vector3(_landmark_pos.x, 7.2, _landmark_pos.y), Vector3(9.6, 2.2, 2.4), accent.lightened(0.15), true)
	var lm_lbl := Label3D.new()
	lm_lbl.text = "%s\n(%s)" % [landmark_name, city_name]
	lm_lbl.position = Vector3(_landmark_pos.x, 9.6, _landmark_pos.y)
	lm_lbl.font_size = 52
	lm_lbl.pixel_size = 0.011
	lm_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lm_lbl.modulate = Color(1.0, 0.96, 0.84)
	lm_lbl.outline_size = 10
	add_child(lm_lbl)

	# 3. Sabzi & Kirana Bazaar + Shopkeeper Bhaiya
	Props3D.add_bazaar_stall(self, Vector3(_bazaar_pos.x, 0.0, _bazaar_pos.y), Color(0.16, 0.44, 0.76))
	Props3D.add_bazaar_stall(self, Vector3(_bazaar_pos.x + 6.0, 0.0, _bazaar_pos.y), Color(0.86, 0.42, 0.14))
	var b_rig := Props3D.build_human_rig(Color(0.95, 0.94, 0.90), true)
	var b_npc := b_rig["root"] as Node3D
	b_npc.position = Vector3(_bazaar_pos.x + 2.5, 0.0, _bazaar_pos.y + 1.8)
	b_npc.rotation.y = PI
	add_child(b_npc)
	var b_inter := InteractableScript.new()
	b_npc.add_child(b_inter)
	b_inter.setup(Vector3.ZERO, "Press [E] Talk to Bazaar Bhaiya", "bazaar_bhaiya", {}, "BAZAAR BHAIYA [E]")

	# 4. City Park (Next Mission after settling into PG!)
	_build_city_park()

	# 5. Indian Colony Houses, Roadside Trees & Parked Auto-Rickshaws
	var house_cols: Array[Color] = [
		Color(0.88, 0.76, 0.62), Color(0.75, 0.84, 0.76), Color(0.76, 0.83, 0.90), Color(0.88, 0.69, 0.62)
	]
	var house_spots: Array[Vector3] = [
		Vector3(-18.0, 0.0, -14.0), Vector3(16.0, 0.0, -40.0), Vector3(-42.0, 0.0, -14.0),
		Vector3(42.0, 0.0, 14.0), Vector3(-40.0, 0.0, 38.0), Vector3(38.0, 0.0, -18.0),
	]
	for i in range(house_spots.size()):
		Props3D.add_indian_house(self, house_spots[i], Vector2(10.0, 8.0), 5.6, house_cols[i % house_cols.size()], true)

	for tz: float in [-45.0, -25.0, -10.0, 10.0, 28.0, 45.0]:
		Props3D.add_tree(self, Vector3(-8.2, 0.0, tz), 1.1)
		Props3D.add_tree(self, Vector3(8.2, 0.0, tz), 1.1)
		Props3D.add_street_lamp(self, Vector3(-6.2, 0.0, tz + 6.0))

	Props3D.add_auto_rickshaw(self, Vector3(4.5, 0.0, 10.0), 0.2)
	Props3D.add_auto_rickshaw(self, Vector3(-12.0, 0.0, -4.5), PI * 0.5)

	# Moving Auto-Rickshaw driving down the main boulevard!
	_traffic_auto = Node3D.new()
	_traffic_auto.position = Vector3(-2.6, 0.0, _traffic_z)
	add_child(_traffic_auto)
	Props3D.add_auto_rickshaw(_traffic_auto, Vector3.ZERO, 0.0)


func _on_interact(target: Node3D) -> void:
	var t_type: String = String(target.get("interact_type"))
	if t_type == "pickup_bat":
		StoryState.add_weapon("cricket_bat")
		_player.switch_weapon("cricket_bat")
		_hud.show_feedback("Picked up Cricket Bat! Check Map [M] for Street Fights!")
		target.queue_free()
	elif t_type == "pg_owner":
		_talked_to_pg_owner = true
		var pg_name: String = String(_city.get("pg_name", "Colony PG"))
		var ask_rent: int = maxi(5600, int(_city.get("rent", 4500)))
		var items: Array[Dictionary] = [
			{"id": "pg_rent", "name": "%s (1 Month Rent)" % pg_name, "keyword": "rent", "ask": ask_rent, "current": ask_rent, "soft_min": 4500, "min": 3800},
		]
		var greet: String = "Namaste beta! %s mein kamra khaali hai. Kiraya ₹%d hai — baat karke pay karo!" % [pg_name, ask_rent]
		VoiceTTS.set_ambient_muted(true)
		_player.set_ui_blocked(true)
		_chat_ui.open_chat("pg_owner", "PG Owner Uncle", items, greet, "pg_greet")
	elif t_type == "broker_guy":
		_on_interact_broker()
	elif t_type == "main_pg_door":
		if StoryState.has_room_key and StoryState.rented_pg_type == "main_pg":
			_open_gate_and_enter(_main_gate_pivot)
		else:
			_hud.show_feedback("Gate Locked! Pay rent to PG Owner Uncle to get your Room Key!")
	elif t_type == "budget_pg_door":
		if StoryState.has_room_key and StoryState.rented_pg_type == "budget_pg":
			_open_gate_and_enter(_budget_gate_pivot)
		else:
			_hud.show_feedback("Locked! Talk to Raju Broker to rent Sasta Galli PG first!")
	elif t_type == "pg_room_exit":
		if _player.is_lying:
			_player.stand_up_from_bed()
		_exit_pg_room()
	elif t_type == "fancy_bed":
		if _player.is_lying:
			_player.stand_up_from_bed()
		else:
			_player.lie_on_bed(PgRoomBuilder.FANCY_ORIGIN + Vector3(-2.2, 0.72, 1.4), 0.0, PgRoomBuilder.FANCY_ORIGIN + Vector3(-0.8, 0.25, 1.4))
	elif t_type == "dirty_bed":
		if _player.is_lying:
			_player.stand_up_from_bed()
		else:
			_player.lie_on_bed(PgRoomBuilder.DIRTY_ORIGIN + Vector3(-1.6, 0.62, 0.8), 0.0, PgRoomBuilder.DIRTY_ORIGIN + Vector3(-0.4, 0.25, 0.8))
	elif t_type == "fancy_remote":
		_toggle_fancy_tv()
		_toggle_fancy_ac()
		_hud.show_feedback("📱 Remote Used! Use Remote Panel on Right to control TV & AC!")
	elif t_type == "fancy_bath":
		_take_bath(_fancy_refs["shower_fx"] as Node3D, "Taaza nahaa liya! Attached washroom ekdum mast hai!")
	elif t_type == "dirty_bath":
		_take_bath(_dirty_refs["shower_fx"] as Node3D, "Thande paani se nahaa liya! Next month pakka shift karunga!")
	elif t_type == "park_bench":
		if _player.is_seated:
			_player.stand_up_from_seat()
		else:
			StoryState.park_visited = true
			_refresh_mission_banner()
			_player.sit_on_seat(Vector3(_park_pos.x - 4.0, 0.35, _park_pos.y + 1.5), PI * 0.5, Vector3(_park_pos.x - 2.8, 0.25, _park_pos.y + 1.5))
			_hud.show_feedback("🌳 City Park mein shaanti se baith gaye! Mast hawa chal rahi hai!")
	elif t_type == "park_fountain":
		StoryState.park_visited = true
		_refresh_mission_banner()
		SfxSynth.play_heal(self)
		_hud.show_feedback("🌳 Shanti Nagar Park pahunch gaye! Fountain aur hariyali ekdum mast hai!")
	elif t_type == "bazaar_bhaiya":
		var items: Array[Dictionary] = [
			{"id": "cricket_bat", "name": "Cricket Bat", "keyword": "bat", "ask": 70, "current": 70, "min": 45},
			{"id": "chai", "name": "Masala Chai", "keyword": "chai", "ask": 20, "current": 20, "min": 12},
		]
		VoiceTTS.set_ambient_muted(true)
		_player.set_ui_blocked(true)
		_chat_ui.open_chat("bazaar", "Bazaar Bhaiya", items, "Namaste bhaiya! Naye aaye ho lagta hai, kya chahiye?", "bhaiya_greet")
	elif t_type == "back_patna":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(STATION_SCENE_PATH)


func _on_transaction(mode: String, item_id: String, price: int) -> void:
	_hud.refresh_wallet()
	if mode == "pg_owner" and item_id == "pg_rent":
		StoryState.pg_rent_paid = true
		StoryState.has_room_key = true
		StoryState.rented_pg_type = "main_pg"
		_broker_state = "done"
		_refresh_mission_banner()
		_hud.show_feedback("🔑 Got Room Key (₹%d)! Walk to PG Room Door [E] to Enter!" % price)
	elif mode == "broker_pg" and item_id == "budget_pg_rent":
		StoryState.pg_rent_paid = true
		StoryState.has_room_key = true
		StoryState.rented_pg_type = "budget_pg"
		_broker_state = "done"
		_refresh_mission_banner()
		_hud.show_feedback("🔑 Got Budget Room Key (₹%d)! Walk to Sasta PG Door [E] to Enter!" % price)
	elif item_id == "cricket_bat":
		StoryState.add_weapon("cricket_bat")
		_player.switch_weapon("cricket_bat")
		_hud.show_feedback("Bought Cricket Bat! [1/2]")


func _refresh_mission_banner() -> void:
	var city_title: String = "%s, %s" % [String(_city.get("city", "City")), String(_city.get("state", ""))]
	if not StoryState.pg_rent_paid:
		_hud.set_location_and_mission(city_title, "Target: Find PG <= ₹4500! Bargain at %s [E]" % String(_city.get("pg_name", "PG")))
	elif not StoryState.pg_room_entered:
		_hud.set_location_and_mission(city_title, "🔑 Key Mil Gayi! Unlock & Enter Your PG Room [E]!")
	elif not StoryState.park_visited:
		_hud.set_location_and_mission(city_title, "Next Mission: Go to City Park (Green on Map [M])!")
	else:
		_hud.set_location_and_mission(city_title, "🌳 Relaxing at City Park! Explore City or Rest in PG!")


func _show_arrival_popup() -> void:
	_player.set_ui_blocked(true)
	_arrival_popup = Control.new()
	_arrival_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrival_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud.add_child(_arrival_popup)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.08, 0.76)
	_arrival_popup.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrival_popup.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540.0, 320.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.96, 0.91, 0.99)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.84, 0.44, 0.12, 1.0)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 20.0
	sb.content_margin_bottom = 20.0
	card.add_theme_stylebox_override("panel", sb)
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var city_n: String = String(_city.get("city", "City")).to_upper()
	var pg_n: String = String(_city.get("pg_name", "Colony PG"))
	var hdr := Label.new()
	hdr.text = "WELCOME TO %s! 🎯 MISSION: PG HUNT" % city_n
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.58, 0.22, 0.06, 1.0))
	vb.add_child(hdr)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color(0.16, 0.18, 0.22, 1.0))
	desc.text = (
		"Aap %s mein naye aaye ho! Sabse pehle kam budget mein best PG dhoondhna hai:\n\n" % String(_city.get("city", "city"))
		+ "• Budget Target: ₹4,500 ya usse kam mein room final karo!\n"
		+ "• %s par jao (Map [M]) — PG Owner ₹4,500 se neeche jaldi nahi aayega, bahut bargaining karni padegi!\n" % pg_n
		+ "• Agar deal na ho toh bagal mein ek ladka ishara karega — woh sasta PG dikhayega!\n"
		+ "• Deal pakki hote hi Room Key 🔑 milegi aur aap apne room mein ja sakte ho."
	)
	vb.add_child(desc)

	var go_btn := Button.new()
	go_btn.text = "START PG HUNT ->"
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
		if _arrival_popup != null:
			_arrival_popup.queue_free()
			_arrival_popup = null
		_player.set_ui_blocked(false)
	)
	vb.add_child(go_btn)


func _on_interact_broker() -> void:
	if _broker_state == "idle" or _broker_state == "waving":
		_broker_state = "leading"
		_broker_waypoints = [
			Vector3(0.0, 0.0, -14.0),
			Vector3(_budget_pg_pos.x + 2.5, 0.0, _budget_pg_pos.y + 2.0),
		]
		_broker_wp_idx = 0
		if _broker_callout != null:
			_broker_callout.text = "Chalo mere peeche aao! 🏃"
		if _broker_inter != null:
			_broker_inter.set("prompt_label", "Follow Raju Broker to Sasta Galli PG!")
		_hud.show_feedback("Raju: Arre sasta room chahiye? ₹3600 mein mast PG hai — chalo mere peeche aao!")
		VoiceTTS.play_clip(self, "broker_ishara", 1.0, true)
	elif _broker_state == "leading":
		_hud.show_feedback("Raju: Bas pahunch rahe hain! Mere peeche aao!")
	elif _broker_state == "at_budget_pg":
		var items: Array[Dictionary] = [
			{"id": "budget_pg_rent", "name": "Sasta Galli PG (1 Month)", "keyword": "rent", "ask": 3600, "current": 3600, "min": 3100},
		]
		VoiceTTS.set_ambient_muted(true)
		_player.set_ui_blocked(true)
		_chat_ui.open_chat("broker_pg", "Raju Broker", items, "Dekho bhaiya, yahi hai apna Sasta Galli PG! Sirf ₹3600 kiraya — baat karke chaabi le lo!", "broker_pg")


func _step_broker_ai(delta: float) -> void:
	if _broker_node == null or _broker_rig.is_empty():
		return
	var r_arm := _broker_rig["r_arm"] as Node3D
	var l_leg := _broker_rig["l_leg"] as Node3D
	var r_leg := _broker_rig["r_leg"] as Node3D
	if _broker_state == "waving":
		_broker_wave_t += delta * 5.2
		r_arm.rotation.z = -2.2 + sin(_broker_wave_t) * 0.45
		r_arm.rotation.x = 0.0
	elif _broker_state == "leading":
		r_arm.rotation.z = 0.0
		if _broker_wp_idx < _broker_waypoints.size():
			var target: Vector3 = _broker_waypoints[_broker_wp_idx]
			var to_t: Vector3 = target - _broker_node.position
			to_t.y = 0.0
			if to_t.length() < 0.6:
				_broker_wp_idx += 1
			else:
				var dir := to_t.normalized()
				_broker_node.position += dir * 4.2 * delta
				_broker_node.rotation.y = atan2(-dir.x, -dir.z)
				_broker_wave_t += delta * 8.0
				var sw := sin(_broker_wave_t) * 0.45
				l_leg.rotation.x = sw
				r_leg.rotation.x = -sw
				r_arm.rotation.x = sw * 0.6
		else:
			_broker_state = "at_budget_pg"
			l_leg.rotation.x = 0.0
			r_leg.rotation.x = 0.0
			r_arm.rotation.x = 0.0
			if _broker_callout != null:
				_broker_callout.text = "Yahi hai Sasta PG! [E]"
			if _broker_inter != null:
				_broker_inter.set("prompt_label", "Press [E] Rent Sasta Galli PG (₹3600)")
			_hud.show_feedback("Raju Broker Sasta Galli PG pahunch gaya! Baat karke ₹3600 mein room lo [E]!")
	else:
		r_arm.rotation.z = 0.0


func _add_pg_gate(hinge_pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = hinge_pos + Vector3(-0.62, 0.0, 0.0)
	add_child(pivot)
	Props3D.add_box(pivot, Vector3(0.62, 1.15, 0.06), Vector3(1.25, 2.3, 0.12), Color(0.36, 0.20, 0.12), false)
	Props3D.add_sphere(pivot, Vector3(1.08, 1.12, 0.09), 0.05, Color(0.92, 0.78, 0.22))
	return pivot


func _open_gate_and_enter(gate_pivot: Node3D) -> void:
	if _gate_anim_target != null:
		return
	SfxSynth.play_throw(self)
	_gate_anim_target = gate_pivot
	_gate_open_t = 0.0
	_hud.show_feedback("🔑 Unlocking PG Gate...")


func _toggle_fancy_tv() -> void:
	_tv_on = not _tv_on
	if not _tv_on and not _fancy_refs.is_empty():
		var tv_lbl := _fancy_refs["tv_label"] as Label3D
		var tv_scr := _fancy_refs["tv_screen"] as MeshInstance3D
		tv_lbl.text = "TV OFF"
		tv_lbl.modulate = Color(0.55, 0.60, 0.68)
		var mat := tv_scr.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.05, 0.06, 0.08)
			mat.emission_enabled = false
		_hud.show_feedback("📺 Remote: Smart TV OFF")
	else:
		SfxSynth.play_heal(self)
		_hud.show_feedback("📺 Remote: Smart TV ON! Cartoon Chal Raha Hai!")
	_refresh_remote_ui()


func _next_cartoon_channel() -> void:
	if not _tv_on:
		_tv_on = true
	_tv_channel = (_tv_channel + 1) % 4
	SfxSynth.play_throw(self)
	_hud.show_feedback("📺 Remote: Switched Cartoon Channel!")
	_refresh_remote_ui()


func _toggle_fancy_ac() -> void:
	_ac_on = not _ac_on
	if not _fancy_refs.is_empty():
		var led := _fancy_refs["ac_led"] as MeshInstance3D
		var breeze := _fancy_refs["ac_breeze"] as MeshInstance3D
		breeze.visible = _ac_on
		var mat := led.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.18, 0.96, 0.42) if _ac_on else Color(0.35, 0.35, 0.38)
			mat.emission_enabled = _ac_on
			mat.emission = Color(0.18, 0.96, 0.42)
	SfxSynth.play_throw(self)
	_hud.show_feedback("❄️ Remote: Split AC ON (%d°C Mast Hawa!)" % _ac_temp if _ac_on else "❄️ Remote: AC OFF")
	_refresh_remote_ui()


func _cycle_ac_temp() -> void:
	if not _ac_on:
		_toggle_fancy_ac()
	_ac_temp = 18 if _ac_temp >= 24 else _ac_temp + 2
	SfxSynth.play_throw(self)
	_hud.show_feedback("❄️ AC Temp set to %d°C!" % _ac_temp)
	_refresh_remote_ui()


func _build_room_remote_ui() -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.14, 0.92)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.28, 0.72, 0.95, 0.75)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -212.0
	panel.offset_top = -220.0
	panel.offset_right = -18.0
	panel.offset_bottom = -22.0
	panel.visible = false
	_hud.add_child(panel)
	_remote_panel = panel

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "📱 ROOM REMOTE"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.99, 0.84, 0.30, 1.0))
	vb.add_child(hdr)

	_remote_tv_btn = _make_remote_btn("📺 TV: OFF")
	_remote_tv_btn.pressed.connect(_toggle_fancy_tv)
	vb.add_child(_remote_tv_btn)

	var ch_btn := _make_remote_btn("⏭ NEXT CARTOON")
	ch_btn.pressed.connect(_next_cartoon_channel)
	vb.add_child(ch_btn)

	_remote_ac_btn = _make_remote_btn("❄️ AC: OFF")
	_remote_ac_btn.pressed.connect(_toggle_fancy_ac)
	vb.add_child(_remote_ac_btn)

	_remote_temp_btn = _make_remote_btn("🌡️ TEMP: 18°C")
	_remote_temp_btn.pressed.connect(_cycle_ac_temp)
	vb.add_child(_remote_temp_btn)


func _make_remote_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 32.0)
	b.add_theme_font_size_override("font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.22, 0.30, 1.0)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	return b


func _refresh_remote_ui() -> void:
	if _remote_tv_btn != null:
		_remote_tv_btn.text = "📺 TV: ON (Cartoon)" if _tv_on else "📺 TV: OFF"
	if _remote_ac_btn != null:
		_remote_ac_btn.text = "❄️ AC: ON (%d°C)" % _ac_temp if _ac_on else "❄️ AC: OFF"
	if _remote_temp_btn != null:
		_remote_temp_btn.text = "🌡️ TEMP: %d°C" % _ac_temp


func _take_bath(fx_node: Node3D, msg: String) -> void:
	if fx_node != null:
		fx_node.visible = true
		_active_shower_fx = fx_node
		_bath_timer = 3.0
	SfxSynth.play_heal(self)
	_hud.show_feedback(msg)


func _build_pg_room_interior() -> void:
	_fancy_refs = PgRoomBuilder.build_fancy_room(self)
	_dirty_refs = PgRoomBuilder.build_dirty_room(self)
	_room_fan = _fancy_refs["fan"] as Node3D


func _enter_pg_room() -> void:
	StoryState.pg_room_entered = true
	_hud.set_combat_controls_visible(false)
	var is_budget := StoryState.rented_pg_type == "budget_pg"
	if _remote_panel != null:
		_remote_panel.visible = not is_budget
		_refresh_remote_ui()
	if is_budget:
		_player.global_position = PgRoomBuilder.DIRTY_ORIGIN + Vector3(0.0, 0.3, 1.8)
		_hud.show_feedback("Arre yaar... saste ke chakkar mein kahaan aa gaya! Next month dekhta hoon!")
		if not _played_room_reaction:
			_played_room_reaction = true
			VoiceTTS.play_clip(self, "room_dirty", 1.0, true)
	else:
		_player.global_position = PgRoomBuilder.FANCY_ORIGIN + Vector3(0.0, 0.3, 2.5)
		_hud.show_feedback("Waah! Kya mast room hai yaar! Remote se TV/AC chalao!")
		if not _played_room_reaction:
			_played_room_reaction = true
			VoiceTTS.play_clip(self, "room_fancy", 1.0, true)
	_refresh_mission_banner()


func _build_city_park() -> void:
	var px: float = _park_pos.x
	var pz: float = _park_pos.y
	# Lush green park lawn + brick walking track + low stone border
	Props3D.add_box(self, Vector3(px, 0.015, pz), Vector3(22.0, 0.04, 20.0), Color(0.24, 0.58, 0.24), false)
	Props3D.add_box(self, Vector3(px, 0.025, pz), Vector3(17.5, 0.04, 15.5), Color(0.68, 0.44, 0.32), false)
	Props3D.add_box(self, Vector3(px, 0.035, pz), Vector3(14.5, 0.04, 12.5), Color(0.26, 0.62, 0.25), false)

	# Park Entry Arch facing the main road (+X side)
	Props3D.add_box(self, Vector3(px + 10.8, 1.8, pz - 2.2), Vector3(0.55, 3.6, 0.55), Color(0.84, 0.52, 0.22), true)
	Props3D.add_box(self, Vector3(px + 10.8, 1.8, pz + 2.2), Vector3(0.55, 3.6, 0.55), Color(0.84, 0.52, 0.22), true)
	Props3D.add_box(self, Vector3(px + 10.8, 3.6, pz), Vector3(0.7, 0.85, 5.2), Color(0.12, 0.46, 0.28), false)
	var park_lbl := Label3D.new()
	park_lbl.text = "CITY PARK • शांति पार्क"
	park_lbl.position = Vector3(px + 11.2, 3.6, pz)
	park_lbl.rotation.y = PI * 0.5
	park_lbl.font_size = 36
	park_lbl.pixel_size = 0.008
	park_lbl.modulate = Color(1.0, 0.96, 0.80)
	add_child(park_lbl)

	# Central Fountain
	Props3D.add_cylinder(self, Vector3(px, 0.28, pz), 2.2, 0.56, Color(0.78, 0.75, 0.70), true)
	Props3D.add_cylinder(self, Vector3(px, 0.45, pz), 1.9, 0.24, Color(0.24, 0.68, 0.92), false)
	Props3D.add_cylinder(self, Vector3(px, 1.0, pz), 0.28, 1.3, Color(0.78, 0.75, 0.70), false)
	Props3D.add_sphere(self, Vector3(px, 1.85, pz), 0.34, Color(0.56, 0.88, 1.0, 0.85), Vector3(1.0, 1.4, 1.0))
	var f_inter := InteractableScript.new()
	add_child(f_inter)
	f_inter.setup(Vector3(px, 0.0, pz + 2.6), "Press [E] Enjoy Park Fountain", "park_fountain", {}, "PARK FOUNTAIN [E]", 6.0)

	# Park Benches + Shade Trees
	Props3D.add_box(self, Vector3(px - 4.2, 0.34, pz + 1.5), Vector3(0.85, 0.14, 2.2), Color(0.46, 0.28, 0.16), true)
	Props3D.add_box(self, Vector3(px - 4.55, 0.68, pz + 1.5), Vector3(0.12, 0.56, 2.2), Color(0.46, 0.28, 0.16), false)
	var bench_inter := InteractableScript.new()
	add_child(bench_inter)
	bench_inter.setup(Vector3(px - 3.3, 0.0, pz + 1.5), "Press [E] Sit & Relax on Park Bench", "park_bench", {}, "PARK BENCH [E]", 5.5)

	for t_off: Vector2 in [Vector2(-7.5, -6.5), Vector2(7.5, -6.5), Vector2(-7.5, 6.5), Vector2(7.5, 6.5)]:
		Props3D.add_tree(self, Vector3(px + t_off.x, 0.0, pz + t_off.y), 1.25)
		Props3D.add_street_lamp(self, Vector3(px + t_off.x * 0.65, 0.0, pz + t_off.y * 0.65))


func _exit_pg_room() -> void:
	if _remote_panel != null:
		_remote_panel.visible = false
	_hud.set_combat_controls_visible(false)
	if _main_gate_pivot != null:
		_main_gate_pivot.rotation.y = 0.0
	if _budget_gate_pivot != null:
		_budget_gate_pivot.rotation.y = 0.0
	var exit_pos := Vector3(_budget_pg_pos.x, 0.3, _budget_pg_pos.y + 0.5) if StoryState.rented_pg_type == "budget_pg" else Vector3(_pg_pos.x, 0.3, _pg_pos.y + 0.5)
	_player.global_position = exit_pos
	_hud.show_feedback("Next Mission: Go to City Park! Open Map [M] (Green Marker)!")
