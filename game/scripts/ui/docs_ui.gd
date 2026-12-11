extends Control
## In-game Game Guide / Docs viewer reading docs/GAME_GUIDE.md or built-in fallback.

signal closed

const DOCS_PATH := "res://data/GAME_GUIDE.md"

var _body_label: RichTextLabel


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_docs() -> void:
	_body_label.text = _load_docs_text()
	visible = true


func close_docs() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_ESCAPE or k.keycode == KEY_H):
			close_docs()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.07, 0.72)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780.0, 520.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.97, 0.92, 0.98)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.75, 0.48, 0.16, 0.9)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "GAME GUIDE & STORY DOCS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.58, 0.24, 0.06, 1.0))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_docs)
	hdr.add_child(close_btn)

	_body_label = RichTextLabel.new()
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("normal_font_size", 15)
	_body_label.add_theme_color_override("default_color", Color(0.16, 0.14, 0.12, 1.0))
	vb.add_child(_body_label)


func _load_docs_text() -> String:
	if FileAccess.file_exists(DOCS_PATH):
		var f := FileAccess.open(DOCS_PATH, FileAccess.READ)
		if f != null:
			var txt := f.get_as_text()
			f.close()
			return txt
	return (
		"GULLY LIFE & ROYALE — STORY GUIDE\n\n"
		+ "1. Start at Patna Junction Railway Station.\n"
		+ "2. Pick any Indian State & City at the Ticket Counter [E].\n"
		+ "3. Ride the Train and bargain with Paani (₹20) & Chips (₹20) sellers!\n"
		+ "4. Arrive in your chosen city, check the Map [M] to find your PG, talk to the PG Owner and pay rent.\n"
		+ "5. Pick up Cricket Bat / Chappal, find Street Fights (Lafda) on the map, and jump in for fun!\n\n"
		+ "Controls: WASD = Move | Mouse = Look | V = Switch FPP / TPP | E = Talk/Pick Up | Left Click = Attack | M = Map | H = Guide"
	)
