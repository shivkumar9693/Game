extends Control
## Interactive Hindi/Hinglish Stall Menu, Chat Box, and Bargaining UI with Bhaiya.

signal dialog_closed

const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")
const ItemDB := preload("res://scripts/items/item_database.gd")

var _player: CharacterBody2D = null
var _bhaiya_name: String = "Raju Bhaiya"
var _stall_title: String = "Sabzi & Kirana Stall"
var _catalog: Array[Dictionary] = []
var _selected_idx: int = 0

var _title_label: Label
var _coins_label: Label
var _menu_vbox: VBoxContainer
var _chat_log: RichTextLabel
var _input_box: LineEdit
var _menu_buttons: Array[Button] = []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_for(player: CharacterBody2D, bhaiya_name: String, stall_title: String) -> void:
	_player = player
	_bhaiya_name = bhaiya_name
	_stall_title = stall_title
	_reset_catalog()
	_selected_idx = 0

	_title_label.text = "%s • %s" % [_bhaiya_name, _stall_title]
	_refresh_coins()
	_refresh_menu_buttons()

	_chat_log.clear()
	_append_bhaiya("Namaste bhaiya! Kya chahiye? Menu dekho ya rate pe bargaining karo!")
	VoiceTTS.play_clip(get_parent(), "bhaiya_greet", 1.0, true)

	visible = true
	_input_box.clear()
	_input_box.grab_focus()


func close_dialog() -> void:
	if not visible:
		return
	visible = false
	_input_box.release_focus()
	dialog_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_dialog()
			get_viewport().set_input_as_handled()


func _reset_catalog() -> void:
	_catalog = [
		{"id": "chai_cup", "name": "Chai Cup (+25 HP)", "ask": 20, "current": 20, "min": 12, "count": 1},
		{"id": "stones", "name": "Stones (x8)", "ask": 25, "current": 25, "min": 15, "count": 8},
		{"id": "chilli_bomb", "name": "Chilli Bomb", "ask": 45, "current": 45, "min": 28, "count": 1},
		{"id": "gulel", "name": "Gulel (Slingshot)", "ask": 50, "current": 50, "min": 35, "count": 1},
		{"id": "cricket_bat", "name": "Cricket Bat", "ask": 70, "current": 70, "min": 48, "count": 1},
		{"id": "cooker_grenade", "name": "Cooker Grenade", "ask": 85, "current": 85, "min": 60, "count": 1},
	]


func _build_ui() -> void:
	# Dim background overlay
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.04, 0.06, 0.62)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(740.0, 470.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.99, 0.96, 0.91, 0.98)
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(2)
	card_style.border_color = Color(0.76, 0.48, 0.16, 0.9)
	card_style.content_margin_left = 20.0
	card_style.content_margin_right = 20.0
	card_style.content_margin_top = 16.0
	card_style.content_margin_bottom = 16.0
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	card.add_child(root_vb)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vb.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 21)
	_title_label.add_theme_color_override("font_color", Color(0.55, 0.22, 0.06, 1.0))
	header.add_child(_title_label)

	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 18)
	_coins_label.add_theme_color_override("font_color", Color(0.06, 0.45, 0.35, 1.0))
	header.add_child(_coins_label)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)

	# Two-column body: Menu (left) + Chat & Bargaining (right)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_vb.add_child(body)

	var left_box := VBoxContainer.new()
	left_box.custom_minimum_size = Vector2(248.0, 0.0)
	left_box.add_theme_constant_override("separation", 6)
	body.add_child(left_box)

	var menu_hdr := Label.new()
	menu_hdr.text = "STALL MENU (Tap to select)"
	menu_hdr.add_theme_font_size_override("font_size", 14)
	menu_hdr.add_theme_color_override("font_color", Color(0.32, 0.24, 0.18, 1.0))
	left_box.add_child(menu_hdr)

	_menu_vbox = VBoxContainer.new()
	_menu_vbox.add_theme_constant_override("separation", 6)
	left_box.add_child(_menu_vbox)

	var right_box := VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 8)
	body.add_child(right_box)

	_chat_log = RichTextLabel.new()
	_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_log.bbcode_enabled = true
	_chat_log.scroll_following = true
	var chat_bg := StyleBoxFlat.new()
	chat_bg.bg_color = Color(0.95, 0.91, 0.84, 1.0)
	chat_bg.set_corner_radius_all(12)
	chat_bg.content_margin_left = 12.0
	chat_bg.content_margin_right = 12.0
	chat_bg.content_margin_top = 10.0
	chat_bg.content_margin_bottom = 10.0
	_chat_log.add_theme_stylebox_override("normal", chat_bg)
	_chat_log.add_theme_font_size_override("normal_font_size", 15)
	_chat_log.add_theme_color_override("default_color", Color(0.16, 0.14, 0.12, 1.0))
	right_box.add_child(_chat_log)

	# Quick-tap bargaining buttons
	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 8)
	right_box.add_child(quick_row)

	var kam_btn := Button.new()
	kam_btn.text = "Thoda kam karo!"
	kam_btn.focus_mode = Control.FOCUS_NONE
	kam_btn.add_theme_font_size_override("font_size", 13)
	kam_btn.pressed.connect(func() -> void: _submit_message("Thoda kam karo bhaiya!"))
	quick_row.add_child(kam_btn)

	var buy_btn := Button.new()
	buy_btn.text = "Deal Done! De do"
	buy_btn.focus_mode = Control.FOCUS_NONE
	buy_btn.add_theme_font_size_override("font_size", 13)
	buy_btn.pressed.connect(func() -> void: _submit_message("Done bhaiya de do"))
	quick_row.add_child(buy_btn)

	# Typing box + Send button
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	right_box.add_child(input_row)

	_input_box = LineEdit.new()
	_input_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_box.placeholder_text = "Type in Hindi/English (e.g. 'bat chahiye', '50 me do', 'kam karo')..."
	_input_box.add_theme_font_size_override("font_size", 14)
	_input_box.text_submitted.connect(_submit_message)
	input_row.add_child(_input_box)

	var send_btn := Button.new()
	send_btn.text = "SEND"
	send_btn.focus_mode = Control.FOCUS_NONE
	send_btn.add_theme_font_size_override("font_size", 14)
	send_btn.pressed.connect(func() -> void: _submit_message(_input_box.text))
	input_row.add_child(send_btn)


func _refresh_menu_buttons() -> void:
	for c in _menu_vbox.get_children():
		c.queue_free()
	_menu_buttons.clear()

	for i in range(_catalog.size()):
		var entry: Dictionary = _catalog[i]
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		btn.add_theme_font_size_override("font_size", 14)
		btn.text = "%s  —  ₹%d" % [String(entry["name"]), int(entry["current"])]

		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(2 if i == _selected_idx else 1)
		sb.bg_color = Color(0.06, 0.46, 0.43, 1.0) if i == _selected_idx else Color(0.86, 0.56, 0.22, 1.0)
		sb.border_color = Color(0.45, 0.20, 0.04, 1.0)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))

		var idx := i
		btn.pressed.connect(func() -> void: _select_item_from_menu(idx))
		_menu_vbox.add_child(btn)
		_menu_buttons.append(btn)


func _select_item_from_menu(idx: int) -> void:
	_selected_idx = idx
	_refresh_menu_buttons()
	var entry: Dictionary = _catalog[_selected_idx]
	_append_bhaiya("Haan bhaiya! %s ₹%d ka hai. Lenge kya, ya rate kam karwana hai?" % [String(entry["name"]), int(entry["current"])])
	VoiceTTS.play_clip(get_parent(), "bhaiya_item", 1.0, true)


func _submit_message(raw_text: String) -> void:
	var msg: String = raw_text.strip_edges()
	if msg == "":
		return
	_input_box.clear()
	_append_player(msg)
	_process_hinglish_bargain(msg.to_lower())


func _process_hinglish_bargain(low: String) -> void:
	if "bye" in low or "band" in low or "exit" in low:
		_append_bhaiya("Theek hai bhaiya! Phir aana!")
		close_dialog()
		return

	# Check if user mentioned an item name in Hindi/English
	var item_keywords := {
		"chai": 0, "tea": 0,
		"stone": 1, "patthar": 1, "goti": 1,
		"mirchi": 2, "chilli": 2, "chili": 2,
		"gulel": 3, "slingshot": 3,
		"bat": 4, "cricket": 4,
		"cooker": 5, "grenade": 5, "bomb": 5,
	}
	var matched_item := false
	for kw: String in item_keywords.keys():
		if kw in low:
			_selected_idx = int(item_keywords[kw])
			matched_item = true
			_refresh_menu_buttons()
			break

	var entry: Dictionary = _catalog[_selected_idx]
	var item_name: String = String(entry["name"])
	var current_price: int = int(entry["current"])
	var min_price: int = int(entry["min"])

	# Extract numeric offer if present (e.g. "15", "45 me do")
	var offer: int = _extract_number(low)
	if offer > 0:
		if offer >= current_price:
			_complete_purchase(entry, current_price)
		elif offer >= min_price:
			_append_bhaiya("Arre bhaiya aap bhi kya yaad rakhoge! Chalo ₹%d mein DONE! Aur kuch chahiye?" % offer)
			_complete_purchase(entry, offer)
		elif offer >= min_price - 8:
			var counter: int = mini(current_price - 2, min_price + 2)
			counter = maxi(min_price, counter)
			entry["current"] = counter
			_refresh_menu_buttons()
			_append_bhaiya("Arre ₹%d mein toh ghar nahi chalega bhaiya! Chalo ₹%d final kar lo?" % [offer, counter])
			VoiceTTS.play_clip(get_parent(), "bhaiya_low", 1.0, true)
		else:
			_append_bhaiya("Arre mazak mat karo bhaiya! %s ₹%d se neeche nahi milega!" % [item_name, min_price])
			VoiceTTS.play_clip(get_parent(), "bhaiya_low", 1.0, true)
		return

	# Discount / bargain request without a number
	if "kam" in low or "mehenga" in low or "mahanga" in low or "sasta" in low or "discount" in low or "final" in low or "last" in low:
		if current_price > min_price:
			var drop: int = maxi(2, int((current_price - min_price) * 0.5))
			var next_p: int = maxi(min_price, current_price - drop)
			entry["current"] = next_p
			_refresh_menu_buttons()
			_append_bhaiya("Chalo aap apne ho! %s ₹%d mein le lo, isse kam mushkil hai!" % [item_name, next_p])
			VoiceTTS.play_clip(get_parent(), "bhaiya_kam", 1.0, true)
		else:
			_append_bhaiya("Bhaiya ₹%d bilkul last rate hai, isse kam mein loss ho jayega!" % min_price)
			VoiceTTS.play_clip(get_parent(), "bhaiya_low", 1.0, true)
		return

	# Buy / accept intent
	if "done" in low or "de do" in low or "dedo" in low or "le lo" in low or "buy" in low or "haan" in low or low == "ha" or low == "ok":
		_complete_purchase(entry, current_price)
		return

	# Price inquiry / item selection
	if matched_item or "kitne" in low or "rate" in low or "price" in low or "kya" in low or "chahiye" in low or "menu" in low:
		_append_bhaiya("Haan bhaiya, %s ₹%d ka hai! Kitne mein loge? Bolo!" % [item_name, current_price])
		VoiceTTS.play_clip(get_parent(), "bhaiya_item", 1.0, true)
		return

	if "namaste" in low or "hello" in low or "hi" in low or "kaise" in low:
		_append_bhaiya("Sab badhiya bhaiya! Batao kya chahiye? Chai, Bat, Gulel, Mirchi, ya Cooker?")
		VoiceTTS.play_clip(get_parent(), "bhaiya_greet", 1.0, true)
		return

	_append_bhaiya("Samjha nahi bhaiya! Item ka naam likho (jaise 'bat' ya 'chai') ya apna rate bolo (jaise '₹45')!")


func _complete_purchase(entry: Dictionary, price: int) -> void:
	if _player == null:
		return
	var current_coins: int = int(_player.get("coins"))
	if current_coins < price:
		_append_bhaiya("Arrey bhaiya, ₹%d kam pad rahe hain! Aapke paas ₹%d hi hain!" % [price - current_coins, current_coins])
		VoiceTTS.play_clip(get_parent(), "bhaiya_no_coin", 1.0, true)
		return

	_player.spend_coins(price)
	var item_id: String = String(entry["id"])
	var count: int = int(entry["count"])
	if _player.inventory != null:
		_player.inventory.pickup_item(item_id, count)
	_refresh_coins()
	SfxSynth.play_heal(get_parent())
	_append_bhaiya("Done bhaiya! %s ₹%d mein de diya! Aur kya chahiye?" % [String(entry["name"]), price])
	VoiceTTS.play_clip(get_parent(), "bhaiya_deal", 1.0, true)


func _extract_number(txt: String) -> int:
	var digits: String = ""
	for i in range(txt.length()):
		var ch: String = txt[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	if digits != "":
		return int(digits)
	return -1


func _refresh_coins() -> void:
	if _player != null:
		_coins_label.text = "Your Coins: ₹%d" % int(_player.get("coins"))


func _append_bhaiya(txt: String) -> void:
	_chat_log.append_text("[b][color=#9A3412]%s:[/color][/b] %s\n" % [_bhaiya_name, txt])


func _append_player(txt: String) -> void:
	_chat_log.append_text("[b][color=#0F766E]Aap:[/color][/b] %s\n" % txt)
