extends Control
## Face-to-face WhatsApp-style Hinglish voice + text chat UI powered by NpcBrain.

signal closed
signal transaction_completed(mode: String, item_id: String, price_paid: int)

const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const NpcBrainScript := preload("res://scripts/story3d/npc_brain.gd")

var _mode: String = "pg_owner"
var _npc_name: String = "PG Owner Uncle"
var _items: Array[Dictionary] = []
var _selected_idx: int = 0
var _is_waiting_ai: bool = false
var _talk_anim_timer: float = 0.0
var _blink_timer: float = 2.5

var _brain: Node
var _title_lbl: Label
var _ai_badge: Label
var _wallet_lbl: Label
var _portrait: Control
var _amenities_lbl: Label
var _menu_vbox: VBoxContainer
var _quick_row: HBoxContainer
var _chat_scroll: ScrollContainer
var _chat_vbox: VBoxContainer
var _typing_lbl: Label
var _input_box: LineEdit
var _send_btn: Button


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_brain = NpcBrainScript.new()
	add_child(_brain)
	_brain.reply_ready.connect(_on_brain_reply)
	_brain.live_tts_ready.connect(_on_live_tts_ready)
	_brain.live_mp3_ready.connect(_on_live_mp3_ready)
	_build_ui()


func _process(delta: float) -> void:
	if not visible:
		return
	if _talk_anim_timer > 0.0:
		_talk_anim_timer = maxf(0.0, _talk_anim_timer - delta)
		_portrait.queue_redraw()
	_blink_timer -= delta
	if _blink_timer <= -0.14:
		_blink_timer = randf_range(2.2, 4.5)
		_portrait.queue_redraw()
	elif _blink_timer <= 0.0:
		_portrait.queue_redraw()


func open_chat(mode_name: String, npc_name: String, items_list: Array[Dictionary], greet_text: String, greet_clip: String) -> void:
	_mode = mode_name
	_npc_name = npc_name
	_items = items_list
	_selected_idx = 0
	_is_waiting_ai = false

	_title_lbl.text = npc_name
	_refresh_wallet()
	_refresh_ai_badge()
	_refresh_amenities()
	_refresh_menu()
	_refresh_quick_chips()

	for c in _chat_vbox.get_children():
		c.queue_free()
	_typing_lbl.visible = false

	var active_item: Dictionary = _items[0] if not _items.is_empty() else {}
	_brain.start_session(_mode, _npc_name, active_item)
	_add_chat_bubble(false, greet_text)
	if greet_clip != "":
		VoiceTTS.play_clip(get_parent(), greet_clip, 1.0, true)
		_talk_anim_timer = 2.0

	visible = true
	_portrait.queue_redraw()
	_input_box.clear()
	_input_box.grab_focus()


func close_chat() -> void:
	if not visible:
		return
	visible = false
	_input_box.release_focus()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_chat()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.06, 0.68)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820.0, 515.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.96, 0.92, 0.99)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.75, 0.48, 0.16, 0.92)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	card.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(0.55, 0.22, 0.06, 1.0))
	hdr.add_child(_title_lbl)

	_ai_badge = Label.new()
	_ai_badge.add_theme_font_size_override("font_size", 13)
	hdr.add_child(_ai_badge)

	_wallet_lbl = Label.new()
	_wallet_lbl.add_theme_font_size_override("font_size", 17)
	_wallet_lbl.add_theme_color_override("font_color", Color(0.06, 0.46, 0.36, 1.0))
	hdr.add_child(_wallet_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_chat)
	hdr.add_child(close_btn)

	# Body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_vb.add_child(body)

	# Left Sidebar: Portrait + PG Room Details + Rate Options
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(262.0, 0.0)
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)

	var portrait_panel := PanelContainer.new()
	var pp_sb := StyleBoxFlat.new()
	pp_sb.bg_color = Color(0.92, 0.87, 0.78, 1.0)
	pp_sb.set_corner_radius_all(12)
	portrait_panel.add_theme_stylebox_override("panel", pp_sb)
	left.add_child(portrait_panel)

	_portrait = Control.new()
	_portrait.custom_minimum_size = Vector2(246.0, 126.0)
	_portrait.draw.connect(_draw_npc_portrait)
	portrait_panel.add_child(_portrait)

	_amenities_lbl = Label.new()
	_amenities_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_amenities_lbl.add_theme_font_size_override("font_size", 12)
	_amenities_lbl.add_theme_color_override("font_color", Color(0.28, 0.24, 0.20, 1.0))
	left.add_child(_amenities_lbl)

	_menu_vbox = VBoxContainer.new()
	_menu_vbox.add_theme_constant_override("separation", 6)
	left.add_child(_menu_vbox)

	# Right Area: WhatsApp-style Scrollable Chat Bubbles
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)

	var chat_frame := PanelContainer.new()
	chat_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cf_sb := StyleBoxFlat.new()
	cf_sb.bg_color = Color(0.92, 0.88, 0.82, 1.0)
	cf_sb.set_corner_radius_all(14)
	cf_sb.content_margin_left = 10.0
	cf_sb.content_margin_right = 10.0
	cf_sb.content_margin_top = 10.0
	cf_sb.content_margin_bottom = 10.0
	chat_frame.add_theme_stylebox_override("panel", cf_sb)
	right.add_child(chat_frame)

	_chat_scroll = ScrollContainer.new()
	_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_frame.add_child(_chat_scroll)

	_chat_vbox = VBoxContainer.new()
	_chat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_vbox.add_theme_constant_override("separation", 8)
	_chat_scroll.add_child(_chat_vbox)

	_typing_lbl = Label.new()
	_typing_lbl.visible = false
	_typing_lbl.text = "Typing..."
	_typing_lbl.add_theme_font_size_override("font_size", 12)
	_typing_lbl.add_theme_color_override("font_color", Color(0.45, 0.35, 0.25, 0.9))
	right.add_child(_typing_lbl)

	_quick_row = HBoxContainer.new()
	_quick_row.add_theme_constant_override("separation", 6)
	right.add_child(_quick_row)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	right.add_child(row)

	_input_box = LineEdit.new()
	_input_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_box.placeholder_text = "Kuch bhi poochho (Wi-Fi, khana, rent kam karo, ₹4000 mein do)..."
	_input_box.add_theme_font_size_override("font_size", 14)
	_input_box.text_submitted.connect(_submit)
	row.add_child(_input_box)

	_send_btn = Button.new()
	_send_btn.text = "SEND"
	_send_btn.focus_mode = Control.FOCUS_NONE
	_send_btn.pressed.connect(func() -> void: _submit(_input_box.text))
	row.add_child(_send_btn)


func _refresh_ai_badge() -> void:
	if _brain.has_api_key():
		_ai_badge.text = "● Gemini AI Live"
		_ai_badge.add_theme_color_override("font_color", Color(0.08, 0.56, 0.32, 1.0))
	else:
		_ai_badge.text = "● Offline Brain (Add GEMINI_API_KEY in .env for AI)"
		_ai_badge.add_theme_color_override("font_color", Color(0.68, 0.42, 0.12, 1.0))


func _refresh_amenities() -> void:
	if _mode == "pg_owner":
		_amenities_lbl.text = (
			"PG FACILITIES:\n"
			+ "• 100 Mbps JioFiber Wi-Fi\n"
			+ "• 3-Time Ghar Ka Khana (Mess)\n"
			+ "• Attached Bath + Geyser + RO\n"
			+ "• Gate: 11 PM (Flexible)"
		)
	elif _mode == "park_friend":
		var lang_n: String = String(_items[0].get("language", "Local")) if not _items.is_empty() else "Local"
		var spot_n: String = String(_items[0].get("spot_role", "City")) if not _items.is_empty() else "City"
		_amenities_lbl.text = "LANGUAGE COACH • %s\nLocation: %s\nTap a phrase below or ask anything to hear native voice + translation!" % [lang_n.to_upper(), spot_n]
	else:
		_amenities_lbl.text = "Select an item below or type your bargain rate in the chat!"


func _refresh_quick_chips() -> void:
	for c in _quick_row.get_children():
		c.queue_free()
	var chips: Array[Array] = []
	if _mode == "pg_owner":
		chips = [
			["Wi-Fi & Khana?", "Bhaiya Wi-Fi aur khana kaisa hai?"],
			["Room kaisa hai?", "Kamra aur bathroom kaisa hai?"],
			["Student discount", "Patna se aaya student hoon, kam karo!"],
			["Done! Pay Rent", "Theek hai done, rent le lo!"],
		]
	elif _mode == "park_friend":
		chips = [
			["Say Hello", "How do I say Hello and How are you in your language?"],
			["Ask Way", "How do I ask for directions to the Metro or street?"],
			["How Much?", "How do I ask 'How much does this cost?'"],
			["Thank You", "How do I say Thank you very much in your language?"],
		]
	else:
		chips = [
			["Kam karo!", "Bhaiya thoda kam karo!"],
			["Final rate?", "Last kitna loge?"],
			["Done! Le lo", "Done bhaiya de do!"],
		]

	for ch: Array in chips:
		var btn := Button.new()
		btn.text = String(ch[0])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 12)
		var msg_txt: String = String(ch[1])
		btn.pressed.connect(func() -> void: _submit(msg_txt))
		_quick_row.add_child(btn)


func _refresh_menu() -> void:
	for c in _menu_vbox.get_children():
		c.queue_free()
	for i in range(_items.size()):
		var entry: Dictionary = _items[i]
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0.0, 42.0)
		btn.add_theme_font_size_override("font_size", 13)
		btn.text = String(entry["name"]) if _mode == "park_friend" else "%s — ₹%d" % [String(entry["name"]), int(entry["current"])]
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.bg_color = Color(0.06, 0.46, 0.43, 1.0) if i == _selected_idx else Color(0.84, 0.54, 0.22, 1.0)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
		var idx := i
		btn.pressed.connect(func() -> void:
			_selected_idx = idx
			_refresh_menu()
			_brain.update_active_item(_items[_selected_idx])
			if _mode == "park_friend":
				_submit("How do I say and use this phrase: %s" % String(_items[_selected_idx]["name"]))
			else:
				_add_chat_bubble(false, "Haan ji, %s ₹%d ka hai!" % [String(_items[_selected_idx]["name"]), int(_items[_selected_idx]["current"])])
				var item_clip: String = "pg_greet" if _mode == "pg_owner" else ("broker_pg" if _mode == "broker_pg" else "bhaiya_item")
				VoiceTTS.play_clip(get_parent(), item_clip, 1.0, true)
				_talk_anim_timer = 1.4
		)
		_menu_vbox.add_child(btn)


func _submit(raw: String) -> void:
	if _is_waiting_ai:
		return
	var msg: String = raw.strip_edges()
	if msg == "":
		return
	_input_box.clear()
	_add_chat_bubble(true, msg)

	var low: String = msg.to_lower()
	if "bye" in low or "band" in low:
		close_chat()
		return

	for i in range(_items.size()):
		var kw: String = String(_items[i].get("keyword", ""))
		if kw != "" and kw in low:
			_selected_idx = i
			_refresh_menu()
			break

	if not _items.is_empty():
		_brain.update_active_item(_items[_selected_idx])

	if _brain.has_api_key():
		_is_waiting_ai = true
		_typing_lbl.text = "%s is typing..." % _npc_name
		_typing_lbl.visible = true
	_brain.ask(msg)


func _on_brain_reply(reply_text: String, voice_clip: String, new_offer: int, deal_price: int, used_ai: bool) -> void:
	_is_waiting_ai = false
	if used_ai:
		_typing_lbl.text = "%s is speaking..." % _npc_name
		_typing_lbl.visible = true
	else:
		_typing_lbl.visible = false

	if not _items.is_empty() and new_offer > 0:
		_items[_selected_idx]["current"] = new_offer
		_refresh_menu()

	if deal_price > 0 and not _items.is_empty():
		if not StoryState.spend_rupees(deal_price):
			_typing_lbl.visible = false
			_add_chat_bubble(false, "Arre paisa kam pad raha hai! Aapke wallet mein ₹%d hi hain!" % StoryState.wallet_rupees)
			VoiceTTS.play_clip(get_parent(), "bhaiya_no_coin", 1.0, true)
			_talk_anim_timer = 1.5
			return
		_refresh_wallet()
		SfxSynth.play_heal(get_parent())
		_add_chat_bubble(false, reply_text)
		if voice_clip != "":
			VoiceTTS.play_clip(get_parent(), voice_clip, 1.0, true)
		_talk_anim_timer = 2.0
		transaction_completed.emit(_mode, String(_items[_selected_idx]["id"]), deal_price)
		return

	_add_chat_bubble(false, reply_text)
	if voice_clip != "":
		VoiceTTS.play_clip(get_parent(), voice_clip, 1.0, true)
		_talk_anim_timer = 1.8


func _on_live_tts_ready(pcm_bytes: PackedByteArray, sample_rate: int, fallback_clip: String) -> void:
	_typing_lbl.visible = false
	if not visible:
		return
	if not pcm_bytes.is_empty():
		VoiceTTS.play_pcm_audio(get_parent(), pcm_bytes, sample_rate)
		_talk_anim_timer = clampf(float(pcm_bytes.size()) / float(sample_rate * 2), 1.5, 6.0)
	elif fallback_clip != "":
		VoiceTTS.play_clip(get_parent(), fallback_clip, 1.0, true)
		_talk_anim_timer = 1.8


func _on_live_mp3_ready(mp3_bytes: PackedByteArray, fallback_clip: String) -> void:
	_typing_lbl.visible = false
	if not visible:
		return
	if not mp3_bytes.is_empty():
		VoiceTTS.play_mp3_bytes(get_parent(), mp3_bytes)
		_talk_anim_timer = 3.2
	elif fallback_clip != "":
		VoiceTTS.play_clip(get_parent(), fallback_clip, 1.0, true)
		_talk_anim_timer = 1.8


func _add_chat_bubble(is_player: bool, msg_text: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if is_player:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)

	var bubble := PanelContainer.new()
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.83, 0.96, 0.87, 1.0) if is_player else Color(1.0, 0.98, 0.94, 1.0)
	b_sb.set_corner_radius_all(12)
	b_sb.set_border_width_all(1)
	b_sb.border_color = Color(0.55, 0.82, 0.65, 0.8) if is_player else Color(0.85, 0.78, 0.68, 0.9)
	b_sb.content_margin_left = 12.0
	b_sb.content_margin_right = 12.0
	b_sb.content_margin_top = 8.0
	b_sb.content_margin_bottom = 8.0
	bubble.add_theme_stylebox_override("panel", b_sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	bubble.add_child(vb)

	var sender := Label.new()
	sender.text = "Aap" if is_player else _npc_name
	sender.add_theme_font_size_override("font_size", 11)
	sender.add_theme_color_override("font_color", Color(0.06, 0.45, 0.32) if is_player else Color(0.62, 0.25, 0.08))
	vb.add_child(sender)

	var lbl := Label.new()
	lbl.text = msg_text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(minf(340.0, float(msg_text.length()) * 7.8 + 40.0), 0.0)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.14, 0.14, 0.14, 1.0))
	vb.add_child(lbl)

	row.add_child(bubble)
	if not is_player:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)

	_chat_vbox.add_child(row)
	call_deferred("_scroll_to_bottom")


func _scroll_to_bottom() -> void:
	if _chat_scroll != null:
		var vbar := _chat_scroll.get_v_scroll_bar()
		if vbar != null:
			_chat_scroll.scroll_vertical = int(vbar.max_value)


func _refresh_wallet() -> void:
	_wallet_lbl.text = "Wallet: ₹%d" % StoryState.wallet_rupees


func _draw_npc_portrait() -> void:
	var c := Vector2(_portrait.size.x * 0.5, _portrait.size.y * 0.56)
	# Shoulders & Kurta
	_portrait.draw_circle(c + Vector2(0.0, 44.0), 42.0, Color(0.95, 0.94, 0.90, 1.0))
	# Gamchha / Collar
	if _mode == "pg_owner":
		_portrait.draw_rect(Rect2(c + Vector2(-14.0, 20.0), Vector2(28.0, 28.0)), Color(0.76, 0.36, 0.16, 1.0))
	else:
		_portrait.draw_rect(Rect2(c + Vector2(14.0, 14.0), Vector2(14.0, 36.0)), Color(0.92, 0.42, 0.14, 1.0))
	# Neck & Face
	_portrait.draw_rect(Rect2(c + Vector2(-10.0, 8.0), Vector2(20.0, 18.0)), Color(0.65, 0.44, 0.30, 1.0))
	_portrait.draw_circle(c + Vector2(-28.0, -6.0), 6.0, Color(0.70, 0.49, 0.35, 1.0))
	_portrait.draw_circle(c + Vector2(28.0, -6.0), 6.0, Color(0.70, 0.49, 0.35, 1.0))
	_portrait.draw_circle(c + Vector2(0.0, -8.0), 28.0, Color(0.76, 0.54, 0.38, 1.0))
	# Hair (grey sides for PG Owner Uncle, dark for vendors)
	var hair_col := Color(0.72, 0.74, 0.78, 1.0) if _mode == "pg_owner" else Color(0.14, 0.12, 0.11, 1.0)
	_portrait.draw_arc(c + Vector2(0.0, -14.0), 25.0, PI, TAU, 24, hair_col, 10.0, true)
	# Eyes (blinking)
	var eye_h: float = 1.0 if _blink_timer <= 0.0 else 3.2
	_portrait.draw_rect(Rect2(c + Vector2(-12.0, -13.0), Vector2(6.0, eye_h)), Color(0.12, 0.10, 0.10, 1.0))
	_portrait.draw_rect(Rect2(c + Vector2(6.0, -13.0), Vector2(6.0, eye_h)), Color(0.12, 0.10, 0.10, 1.0))
	# Reading Glasses for PG Owner Uncle
	if _mode == "pg_owner":
		_portrait.draw_rect(Rect2(c + Vector2(-16.0, -17.0), Vector2(13.0, 10.0)), Color(0.20, 0.22, 0.26, 0.9), false, 1.8)
		_portrait.draw_rect(Rect2(c + Vector2(3.0, -17.0), Vector2(13.0, 10.0)), Color(0.20, 0.22, 0.26, 0.9), false, 1.8)
		_portrait.draw_line(c + Vector2(-3.0, -12.0), c + Vector2(3.0, -12.0), Color(0.20, 0.22, 0.26, 0.9), 1.8)
	# Friendly Mustache
	_portrait.draw_line(c + Vector2(-9.0, 2.0), c + Vector2(0.0, 0.0), Color(0.18, 0.15, 0.14, 1.0), 3.0, true)
	_portrait.draw_line(c + Vector2(0.0, 0.0), c + Vector2(9.0, 2.0), Color(0.18, 0.15, 0.14, 1.0), 3.0, true)
	# Animated Mouth
	var mouth_open: float = absf(sin(_talk_anim_timer * 18.0)) * 5.0 if _talk_anim_timer > 0.0 else 0.0
	_portrait.draw_rect(Rect2(c + Vector2(-6.0, 7.0), Vector2(12.0, 2.5 + mouth_open)), Color(0.35, 0.14, 0.12, 1.0))
