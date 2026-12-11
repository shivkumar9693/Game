extends Control
## Indian Railways UTS/IRCTC Destination & Boarding Pass Picker at Patna Junction.

signal city_chosen(city_info: Dictionary)
signal closed

const StoryState := preload("res://scripts/core/story_state.gd")

const ZONE_STATES := {
	"North": ["Delhi (NCT)", "Haryana", "Himachal Pradesh", "Punjab", "Rajasthan", "Uttar Pradesh", "Uttarakhand"],
	"South": ["Andhra Pradesh", "Karnataka", "Kerala", "Tamil Nadu", "Telangana"],
	"East/NE": ["Arunachal Pradesh", "Assam", "Bihar", "Jharkhand", "Manipur", "Meghalaya", "Mizoram", "Nagaland", "Odisha", "Sikkim", "Tripura", "West Bengal"],
	"West/Central": ["Chhattisgarh", "Goa", "Gujarat", "Madhya Pradesh", "Maharashtra"],
}

var _search_box: LineEdit
var _list_grid: GridContainer
var _wallet_lbl: Label
var _ticket_route_lbl: Label
var _ticket_meta_lbl: Label
var _board_btn: Button
var _zone_btns: Dictionary = {}
var _active_zone: String = "All"
var _chosen: Dictionary = {}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_picker() -> void:
	var all_states := StoryState.get_all_states()
	if _chosen.is_empty() and not all_states.is_empty():
		_chosen = all_states[5]
	if _wallet_lbl != null:
		_wallet_lbl.text = "Wallet: ₹%d" % StoryState.wallet_rupees
	_refresh_zone_buttons()
	_refresh_grid(_search_box.text if _search_box != null else "")
	_refresh_preview()
	visible = true


func close_picker() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_picker()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(920.0, 565.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.96, 0.93, 0.99)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.11, 0.25, 0.45, 1.0)
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 16.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 12)
	card.add_child(outer_vb)

	# Indian Railways Navy Banner Header
	var hdr_panel := PanelContainer.new()
	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = Color(0.09, 0.21, 0.40, 1.0)
	hdr_sb.corner_radius_top_left = 14
	hdr_sb.corner_radius_top_right = 14
	hdr_sb.content_margin_left = 20.0
	hdr_sb.content_margin_right = 20.0
	hdr_sb.content_margin_top = 12.0
	hdr_sb.content_margin_bottom = 12.0
	hdr_panel.add_theme_stylebox_override("panel", hdr_sb)
	outer_vb.add_child(hdr_panel)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr)

	var rail_badge := Label.new()
	rail_badge.text = "IR"
	rail_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rail_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rail_badge.custom_minimum_size = Vector2(40.0, 40.0)
	rail_badge.add_theme_font_size_override("font_size", 18)
	rail_badge.add_theme_color_override("font_color", Color(0.98, 0.78, 0.16, 1.0))
	hdr.add_child(rail_badge)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	hdr.add_child(title_vb)

	var title := Label.new()
	title.text = "INDIAN RAILWAYS • PATNA JUNCTION (PNBE) TICKET COUNTER"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "Choose any State & City to book Train 12309 Patna Express (Coach S3 • Seat 14 Window)"
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.76, 0.87, 0.98, 1.0))
	title_vb.add_child(sub)

	_wallet_lbl = Label.new()
	_wallet_lbl.text = "Wallet: ₹6000"
	_wallet_lbl.add_theme_font_size_override("font_size", 15)
	_wallet_lbl.add_theme_color_override("font_color", Color(0.99, 0.82, 0.30, 1.0))
	hdr.add_child(_wallet_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_picker)
	hdr.add_child(close_btn)

	# Main inner padded container
	var body_pad := MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 18)
	body_pad.add_theme_constant_override("margin_right", 18)
	outer_vb.add_child(body_pad)

	var main_hb := HBoxContainer.new()
	main_hb.add_theme_constant_override("separation", 16)
	body_pad.add_child(main_hb)

	# Left Column: Search + Zone Filters + Destination Grid
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 8)
	main_hb.add_child(left_vb)

	_search_box = LineEdit.new()
	_search_box.placeholder_text = "Search State, City, or Railway Station (e.g. Delhi, Mumbai, Bengaluru, Jaipur)..."
	_search_box.custom_minimum_size = Vector2(0.0, 36.0)
	_search_box.text_changed.connect(_refresh_grid)
	left_vb.add_child(_search_box)

	var zone_hb := HBoxContainer.new()
	zone_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(zone_hb)
	for z_name: String in ["All", "North", "South", "East/NE", "West/Central"]:
		var zb := Button.new()
		zb.text = z_name
		zb.focus_mode = Control.FOCUS_NONE
		zb.add_theme_font_size_override("font_size", 12)
		var picked_z := z_name
		zb.pressed.connect(func() -> void:
			_active_zone = picked_z
			_refresh_zone_buttons()
			_refresh_grid(_search_box.text)
		)
		zone_hb.add_child(zb)
		_zone_btns[z_name] = zb

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(scroll)

	_list_grid = GridContainer.new()
	_list_grid.columns = 2
	_list_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_grid.add_theme_constant_override("h_separation", 8)
	_list_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_list_grid)

	# Right Column: IRCTC Paper Boarding Pass Preview + Confirm Ticket Button
	var ticket_panel := PanelContainer.new()
	ticket_panel.custom_minimum_size = Vector2(305.0, 0.0)
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = Color(1.0, 0.99, 0.96, 1.0)
	t_sb.set_corner_radius_all(12)
	t_sb.set_border_width_all(2)
	t_sb.border_color = Color(0.85, 0.45, 0.14, 0.85)
	t_sb.content_margin_left = 14.0
	t_sb.content_margin_right = 14.0
	t_sb.content_margin_top = 14.0
	t_sb.content_margin_bottom = 14.0
	ticket_panel.add_theme_stylebox_override("panel", t_sb)
	main_hb.add_child(ticket_panel)

	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override("separation", 10)
	ticket_panel.add_child(t_vb)

	var t_hdr := Label.new()
	t_hdr.text = "ELECTRONIC RESERVATION SLIP"
	t_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_hdr.add_theme_font_size_override("font_size", 13)
	t_hdr.add_theme_color_override("font_color", Color(0.75, 0.30, 0.06, 1.0))
	t_vb.add_child(t_hdr)

	var sep1 := HSeparator.new()
	t_vb.add_child(sep1)

	_ticket_route_lbl = Label.new()
	_ticket_route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_route_lbl.add_theme_font_size_override("font_size", 16)
	_ticket_route_lbl.add_theme_color_override("font_color", Color(0.09, 0.21, 0.40, 1.0))
	t_vb.add_child(_ticket_route_lbl)

	_ticket_meta_lbl = Label.new()
	_ticket_meta_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ticket_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_meta_lbl.add_theme_font_size_override("font_size", 13)
	_ticket_meta_lbl.add_theme_color_override("font_color", Color(0.20, 0.22, 0.25, 1.0))
	t_vb.add_child(_ticket_meta_lbl)

	_board_btn = Button.new()
	_board_btn.text = "CONFIRM & PRINT TICKET ->"
	_board_btn.custom_minimum_size = Vector2(0.0, 50.0)
	_board_btn.focus_mode = Control.FOCUS_NONE
	_board_btn.add_theme_font_size_override("font_size", 14)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.06, 0.48, 0.38, 1.0)
	b_sb.set_corner_radius_all(10)
	_board_btn.add_theme_stylebox_override("normal", b_sb)
	var b_hov := b_sb.duplicate() as StyleBoxFlat
	b_hov.bg_color = Color(0.08, 0.56, 0.44, 1.0)
	_board_btn.add_theme_stylebox_override("hover", b_hov)
	_board_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
	_board_btn.pressed.connect(func() -> void:
		if not _chosen.is_empty():
			StoryState.selected_city = _chosen
			visible = false
			city_chosen.emit(_chosen)
	)
	t_vb.add_child(_board_btn)


func _refresh_zone_buttons() -> void:
	for z_name: String in _zone_btns.keys():
		var zb := _zone_btns[z_name] as Button
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 5.0
		sb.content_margin_bottom = 5.0
		if z_name == _active_zone:
			sb.bg_color = Color(0.09, 0.21, 0.40, 1.0)
			zb.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
		else:
			sb.bg_color = Color(0.88, 0.86, 0.82, 1.0)
			zb.add_theme_color_override("font_color", Color(0.18, 0.20, 0.24))
		zb.add_theme_stylebox_override("normal", sb)
		zb.add_theme_stylebox_override("hover", sb)


func _refresh_grid(filter_text: String) -> void:
	for c in _list_grid.get_children():
		c.queue_free()
	var q: String = filter_text.strip_edges().to_lower()
	var allowed_states: Array = ZONE_STATES.get(_active_zone, [])
	for entry: Dictionary in StoryState.get_all_states():
		var st: String = String(entry.get("state", ""))
		var ct: String = String(entry.get("city", ""))
		var stn: String = String(entry.get("station", ""))
		if _active_zone != "All" and not allowed_states.has(st):
			continue
		if q != "" and not (q in st.to_lower()) and not (q in ct.to_lower()) and not (q in stn.to_lower()):
			continue

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(250.0, 62.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 13)
		btn.text = "  %s (%s)\n  %s • Est. PG ₹%d" % [ct, st, stn, int(entry.get("rent", 4500))]
		var is_sel: bool = String(_chosen.get("city", "")) == ct
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.border_color = Color(0.98, 0.76, 0.20, 1.0) if is_sel else Color(0.80, 0.76, 0.70, 1.0)
		sb.bg_color = Color(0.06, 0.44, 0.41, 1.0) if is_sel else Color(0.95, 0.93, 0.89, 1.0)
		btn.add_theme_stylebox_override("normal", sb)
		var hov := sb.duplicate() as StyleBoxFlat
		hov.bg_color = Color(0.07, 0.50, 0.46, 1.0) if is_sel else Color(0.99, 0.90, 0.76, 1.0)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0) if is_sel else Color(0.14, 0.16, 0.20, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.94, 1.0) if is_sel else Color(0.10, 0.12, 0.16, 1.0))
		var picked := entry
		btn.pressed.connect(func() -> void:
			_chosen = picked
			_refresh_grid(_search_box.text)
			_refresh_preview()
		)
		_list_grid.add_child(btn)


func _refresh_preview() -> void:
	if _chosen.is_empty():
		return
	var city := String(_chosen.get("city", "New Delhi"))
	var st := String(_chosen.get("state", ""))
	var stn := String(_chosen.get("station", ""))
	var landmark := String(_chosen.get("landmark", ""))
	var pg := String(_chosen.get("pg_name", ""))
	var rent := int(_chosen.get("rent", 4500))
	_ticket_route_lbl.text = "PATNA JN (PNBE)\n   ↓   12309 Patna Express\n%s (%s)" % [stn.to_upper(), city]
	_ticket_meta_lbl.text = (
		"PNR: 452-8910324  (CONFIRMED)\n"
		+ "Coach: S3  |  Seat: 14 (Window / LB)\n"
		+ "State: %s\n" % st
		+ "Ticket Counter Fare: Free (Pass)\n\n"
		+ "CITY GUIDE PREVIEW:\n"
		+ "• Landmark: %s\n" % landmark
		+ "• Target PG: %s\n" % pg
		+ "• Starting PG Rent: ₹%d/month" % rent
	)
