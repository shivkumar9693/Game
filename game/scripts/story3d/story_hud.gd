extends CanvasLayer
## Story Mode HUD with FPP/TPP switch, mission tracker, wallet, Docs, Map, and touch controls.

signal menu_requested

const StoryState := preload("res://scripts/core/story_state.gd")
const JoystickScript := preload("res://scripts/ui/virtual_joystick.gd")
const DocsUIScript := preload("res://scripts/ui/docs_ui.gd")
const CityMapScript := preload("res://scripts/story3d/city_map_3d.gd")

var _player: CharacterBody3D = null
var _root: Control
var _zone_lbl: Label
var _mission_lbl: Label
var _wallet_lbl: Label
var _cam_btn: Button
var _prompt_btn: Button
var _feedback_lbl: Label
var _weapon_lbl: Label
var _weapon_panel: Control
var _atk_btn: Button
var _chappal_btn: Button
var _sprint_btn: Button
var _jump_btn: Button
var _sprint_on: bool = false
var _docs_ui: Control
var _city_map: Control
var _joystick: Control
var _feedback_timer: float = 0.0
var _crosshair: Control


func _ready() -> void:
	_build_hud()


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer = maxf(0.0, _feedback_timer - delta)
		if _feedback_timer == 0.0:
			_feedback_lbl.text = ""


func bind_player(p: CharacterBody3D) -> void:
	_player = p
	_player.camera_mode_changed.connect(_on_cam_changed)
	_player.nearby_prompt_changed.connect(_on_prompt_changed)
	_player.weapon_changed.connect(_on_weapon_changed)
	_player.action_feedback.connect(show_feedback)
	_on_cam_changed(_player.get("is_fpp") == true)
	_on_weapon_changed(String(_player.get("active_weapon")))
	refresh_wallet()


func set_location_and_mission(loc_text: String, mission_text: String) -> void:
	if _zone_lbl != null:
		_zone_lbl.text = loc_text
	if _mission_lbl != null:
		_mission_lbl.text = "Mission: %s" % mission_text


func refresh_wallet() -> void:
	if _wallet_lbl != null:
		_wallet_lbl.text = "₹%d" % StoryState.wallet_rupees


func update_map(pos_xz: Vector2, yaw: float, markers: Array[Dictionary], title_str: String) -> void:
	if _city_map != null:
		_city_map.update_state(pos_xz, yaw, markers, title_str)


func show_feedback(msg: String) -> void:
	_feedback_lbl.text = msg
	_feedback_timer = 1.6


func set_combat_controls_visible(show_combat: bool) -> void:
	if _atk_btn != null:
		_atk_btn.visible = show_combat
	if _chappal_btn != null:
		_chappal_btn.visible = show_combat
	if _weapon_panel != null:
		_weapon_panel.visible = show_combat


func _build_hud() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.add_theme_constant_override("margin_right", 16)
	_root.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_bar)

	var menu_btn := _make_pill_btn("MENU")
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	top_bar.add_child(menu_btn)

	_zone_lbl = _make_badge_label(top_bar, "Patna Junction", Color(0.98, 0.94, 0.86))
	_mission_lbl = _make_badge_label(top_bar, "Choose City at Ticket Counter", Color(0.75, 0.95, 0.84))
	_mission_lbl.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wallet_lbl = _make_badge_label(top_bar, "₹6000", Color(0.99, 0.82, 0.30))

	_cam_btn = _make_pill_btn("VIEW: TPP [V]")
	_cam_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.toggle_camera_mode()
	)
	top_bar.add_child(_cam_btn)

	var docs_btn := _make_pill_btn("GUIDE [H]")
	docs_btn.pressed.connect(_open_docs)
	top_bar.add_child(docs_btn)

	_city_map = CityMapScript.new()
	_root.add_child(_city_map)

	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.custom_minimum_size = Vector2(12.0, 12.0)
	_crosshair.offset_left = -6.0
	_crosshair.offset_top = -6.0
	_crosshair.offset_right = 6.0
	_crosshair.offset_bottom = 6.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func() -> void:
		_crosshair.draw_circle(Vector2(6.0, 6.0), 3.0, Color(1.0, 0.98, 0.90, 0.85))
	)
	_root.add_child(_crosshair)

	_prompt_btn = _make_pill_btn("")
	_prompt_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_btn.offset_left = -200.0
	_prompt_btn.offset_top = -132.0
	_prompt_btn.offset_right = 200.0
	_prompt_btn.offset_bottom = -80.0
	_prompt_btn.visible = false
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.86, 0.44, 0.10, 0.96)
	p_sb.set_corner_radius_all(14)
	p_sb.set_border_width_all(2)
	p_sb.border_color = Color(1.0, 0.92, 0.65, 0.95)
	_prompt_btn.add_theme_stylebox_override("normal", p_sb)
	_prompt_btn.add_theme_stylebox_override("hover", p_sb)
	_prompt_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_interact()
	)
	_root.add_child(_prompt_btn)

	_weapon_lbl = _make_badge_label(_root, "Fist [1] • Bat [2] • Foot Chappal [C]", Color(1.0, 0.96, 0.88))
	_weapon_panel = _weapon_lbl.get_parent() as Control
	_weapon_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_weapon_panel.offset_left = -165.0
	_weapon_panel.offset_top = -54.0
	_weapon_panel.offset_right = 165.0
	_weapon_panel.offset_bottom = -16.0

	_feedback_lbl = Label.new()
	_feedback_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_feedback_lbl.offset_left = -200.0
	_feedback_lbl.offset_top = -168.0
	_feedback_lbl.offset_right = 200.0
	_feedback_lbl.offset_bottom = -134.0
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 18)
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65))
	_root.add_child(_feedback_lbl)

	# Touch controls
	_joystick = JoystickScript.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 32.0
	_joystick.offset_top = -210.0
	_joystick.offset_right = 212.0
	_joystick.offset_bottom = -30.0
	_joystick.direction_changed.connect(func(d: Vector2) -> void:
		if _player != null:
			_player.set_touch_move(d)
	)
	_root.add_child(_joystick)

	_atk_btn = _make_pill_btn("BEAT")
	_atk_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_atk_btn.offset_left = -124.0
	_atk_btn.offset_top = -120.0
	_atk_btn.offset_right = -24.0
	_atk_btn.offset_bottom = -28.0
	_atk_btn.button_down.connect(func() -> void:
		if _player != null:
			_player.trigger_attack()
	)
	_root.add_child(_atk_btn)

	_chappal_btn = _make_pill_btn("OPEN CHAPPAL [C]")
	_chappal_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_chappal_btn.offset_left = -296.0
	_chappal_btn.offset_top = -92.0
	_chappal_btn.offset_right = -134.0
	_chappal_btn.offset_bottom = -34.0
	_chappal_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.toggle_foot_chappal()
	)
	_root.add_child(_chappal_btn)

	_sprint_btn = _make_pill_btn("RUN")
	_sprint_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sprint_btn.offset_left = -310.0
	_sprint_btn.offset_top = -148.0
	_sprint_btn.offset_right = -224.0
	_sprint_btn.offset_bottom = -96.0
	_sprint_btn.pressed.connect(func() -> void:
		_sprint_on = not _sprint_on
		_sprint_btn.text = "RUN: ON" if _sprint_on else "RUN"
		if _player != null:
			_player.set_touch_sprint(_sprint_on)
	)
	_root.add_child(_sprint_btn)

	_jump_btn = _make_pill_btn("JUMP")
	_jump_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jump_btn.offset_left = -310.0
	_jump_btn.offset_top = -86.0
	_jump_btn.offset_right = -224.0
	_jump_btn.offset_bottom = -34.0
	_jump_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_jump_or_stand()
	)
	_root.add_child(_jump_btn)

	_docs_ui = DocsUIScript.new()
	_docs_ui.closed.connect(func() -> void:
		if _player != null:
			_player.set_ui_blocked(false)
	)
	_root.add_child(_docs_ui)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_H:
			if _docs_ui.visible:
				_docs_ui.close_docs()
			else:
				_open_docs()
			get_viewport().set_input_as_handled()


func _open_docs() -> void:
	if _player != null:
		_player.set_ui_blocked(true)
	_docs_ui.open_docs()


func _on_cam_changed(fpp: bool) -> void:
	_cam_btn.text = "VIEW: FPP [V]" if fpp else "VIEW: TPP [V]"
	if _crosshair != null:
		_crosshair.visible = fpp


func _on_prompt_changed(txt: String) -> void:
	_prompt_btn.visible = txt != ""
	_prompt_btn.text = txt


func _on_weapon_changed(w_id: String) -> void:
	var w_name := "Fist (Slippers on Feet)"
	if w_id == "cricket_bat":
		w_name = "Cricket Bat (Slippers on Feet)"
	elif w_id == "chappal":
		w_name = "Chappal in Hand (Right Foot Bare!)"
	_weapon_lbl.text = "%s  |  [1] Fist • [2] Bat • [C] Slipper" % w_name
	if _chappal_btn != null:
		_chappal_btn.text = "WEAR CHAPPAL [C]" if w_id == "chappal" else "OPEN CHAPPAL [C]"


func _make_pill_btn(label_txt: String) -> Button:
	var b := Button.new()
	b.text = label_txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.12, 0.78)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.border_color = Color(1.0, 0.92, 0.78, 0.35)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
	return b


func _make_badge_label(parent: Node, txt: String, col: Color) -> Label:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.12, 0.74)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.border_color = Color(1.0, 0.92, 0.78, 0.25)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	p.add_child(l)
	return l
