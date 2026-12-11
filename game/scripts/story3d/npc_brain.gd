extends Node
## Hybrid Gemini Live AI (gemini-3.1-flash-lite + gemini-3.8-flash-lite-tts) + Offline Desi Brain.

signal reply_ready(reply_text: String, voice_clip: String, new_offer: int, deal_price: int, used_ai: bool)
signal live_tts_ready(pcm_bytes: PackedByteArray, sample_rate: int, fallback_clip: String)
signal live_mp3_ready(mp3_bytes: PackedByteArray, fallback_clip: String)

const EnvLoader := preload("res://scripts/core/env_loader.gd")
const StoryState := preload("res://scripts/core/story_state.gd")

const DEFAULT_BACKEND_URL := "https://game-ten-kappa-96.vercel.app"
const GEMINI_TEXT_ENDPOINT := "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent"
const GEMINI_TTS_ENDPOINT := "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-lite-tts:generateContent"

var _http: HTTPRequest
var _tts_http: HTTPRequest
var _mode: String = "pg_owner"
var _npc_name: String = "PG Owner Uncle"
var _item_entry: Dictionary = {}
var _history: Array[Dictionary] = []
var _pending_user_msg: String = ""
var _pending_spoken_text: String = ""
var _pending_fallback_clip: String = "pg_greet"
var _bargain_rounds: int = 0
var _edge_thread: Thread = null
var _using_proxy: bool = false
var _tts_using_proxy: bool = false
static var _tts_429_until_ms: int = 0


func _ready() -> void:
	var use_bg_threads: bool = not OS.has_feature("web")
	_http = HTTPRequest.new()
	_http.use_threads = use_bg_threads
	_http.timeout = 25.0
	add_child(_http)
	_http.request_completed.connect(_on_http_completed)

	_tts_http = HTTPRequest.new()
	_tts_http.use_threads = use_bg_threads
	_tts_http.timeout = 35.0
	add_child(_tts_http)
	_tts_http.request_completed.connect(_on_tts_completed)


func _exit_tree() -> void:
	if _edge_thread != null and _edge_thread.is_started():
		_edge_thread.wait_to_finish()


func _get_backend_url() -> String:
	return EnvLoader.get_var("BACKEND_URL", DEFAULT_BACKEND_URL).strip_edges().trim_suffix("/")


func has_api_key() -> bool:
	return _get_backend_url() != "" or EnvLoader.get_var("GEMINI_API_KEY", "") != ""


func start_session(mode_name: String, npc_name: String, item_entry: Dictionary) -> void:
	_mode = mode_name
	_npc_name = npc_name
	_item_entry = item_entry
	_history.clear()
	_bargain_rounds = 0


func update_active_item(item_entry: Dictionary) -> void:
	_item_entry = item_entry


func ask(user_text: String) -> void:
	_pending_user_msg = user_text
	_bargain_rounds += 1
	var backend_url: String = _get_backend_url()
	var api_key: String = EnvLoader.get_var("GEMINI_API_KEY", "")
	if backend_url == "" and api_key == "":
		_emit_offline(user_text)
		return

	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_http.cancel_request()

	var headers := PackedStringArray(["Content-Type: application/json"])
	if backend_url != "":
		_using_proxy = true
		var proxy_payload := {
			"system_prompt": _build_system_prompt(),
			"contents": _build_contents(user_text),
			"temperature": 0.7,
			"max_output_tokens": 110,
		}
		var err := _http.request("%s/api/npc" % backend_url, headers, HTTPClient.METHOD_POST, JSON.stringify(proxy_payload))
		if err != OK:
			_emit_offline(user_text)
		return

	_using_proxy = false
	var payload := {
		"system_instruction": {"parts": [{"text": _build_system_prompt()}]},
		"contents": _build_contents(user_text),
		"generationConfig": {
			"temperature": 0.7,
			"maxOutputTokens": 110,
		},
	}
	var url: String = "%s?key=%s" % [GEMINI_TEXT_ENDPOINT, api_key]
	var err := _http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		_emit_offline(user_text)


func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		push_warning("Gemini AI fallback (result=%d, code=%d)" % [result, response_code])
		_emit_offline(_pending_user_msg)
		return

	var json_str: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		_emit_offline(_pending_user_msg)
		return

	var raw_reply: String = ""
	if _using_proxy:
		raw_reply = String((parsed as Dictionary).get("text", "")).strip_edges()
	else:
		var candidates: Variant = (parsed as Dictionary).get("candidates", [])
		if not (candidates is Array) or (candidates as Array).is_empty():
			_emit_offline(_pending_user_msg)
			return
		var first: Variant = (candidates as Array)[0]
		var content: Variant = (first as Dictionary).get("content", {})
		var parts: Variant = (content as Dictionary).get("parts", [])
		if not (parts is Array) or (parts as Array).is_empty():
			_emit_offline(_pending_user_msg)
			return
		raw_reply = String(((parts as Array)[0] as Dictionary).get("text", "")).strip_edges()
	if raw_reply == "":
		_emit_offline(_pending_user_msg)
		return

	var parsed_res: Dictionary = _parse_ai_tags(raw_reply)
	var clean_txt: String = String(parsed_res["text"])
	var new_offer: int = int(parsed_res["offer"])
	var deal_price: int = int(parsed_res["deal"])
	var eff_min: int = _get_effective_min()
	if new_offer > 0 and new_offer < eff_min:
		new_offer = eff_min
	if deal_price > 0 and deal_price < eff_min:
		deal_price = eff_min

	_history.append({"role": "user", "text": _pending_user_msg})
	_history.append({"role": "model", "text": clean_txt})
	if _history.size() > 10:
		_history = _history.slice(_history.size() - 10)

	var clip: String = _pick_mood_clip(new_offer, deal_price)
	_pending_fallback_clip = clip
	# Emit text immediately, then speak whatever Gemini wrote via Gemini TTS!
	reply_ready.emit(clean_txt, "", new_offer, deal_price, true)
	_request_live_tts(clean_txt)


func _request_live_tts(spoken_text: String) -> void:
	var backend_url: String = _get_backend_url()
	var api_key: String = EnvLoader.get_var("GEMINI_API_KEY", "")
	if (backend_url == "" and api_key == "") or spoken_text.strip_edges() == "":
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	if _tts_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_tts_http.cancel_request()

	var clean_for_tts: String = _extract_spoken_native_line(spoken_text).replace("₹", "rupees ")
	_pending_spoken_text = clean_for_tts
	var headers := PackedStringArray(["Content-Type: application/json"])

	if backend_url != "":
		_tts_using_proxy = true
		var voice_choice: String = String(_item_entry.get("tts_voice", ""))
		var proxy_tts := {"text": clean_for_tts, "mode": _mode, "voice": voice_choice}
		var p_err := _tts_http.request("%s/api/tts" % backend_url, headers, HTTPClient.METHOD_POST, JSON.stringify(proxy_tts))
		if p_err != OK:
			live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	_tts_using_proxy = false
	if Time.get_ticks_msec() < _tts_429_until_ms:
		_start_edge_tts_fallback(clean_for_tts)
		return
	var tts_payload := {
		"contents": [{"role": "user", "parts": [{"text": clean_for_tts}]}],
		"generationConfig": {
			"responseModalities": ["AUDIO"],
			"speechConfig": {
				"voiceConfig": {
					"prebuiltVoiceConfig": {
						"voiceName": "Charon" if _mode == "pg_owner" else "Puck"
					}
				}
			},
		},
	}
	var url: String = "%s?key=%s" % [GEMINI_TTS_ENDPOINT, api_key]
	var err := _tts_http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(tts_payload))
	if err != OK:
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)


func _on_tts_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if _tts_using_proxy:
			live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
			return
		if response_code == 429:
			_tts_429_until_ms = Time.get_ticks_msec() + 180000
		_start_edge_tts_fallback(_pending_spoken_text)
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	if _tts_using_proxy:
		var fmt: String = String((parsed as Dictionary).get("format", "mp3"))
		var b64_proxy: String = String((parsed as Dictionary).get("audio_base64", ""))
		if b64_proxy == "":
			live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
			return
		var raw_audio: PackedByteArray = Marshalls.base64_to_raw(b64_proxy)
		if fmt == "mp3":
			live_mp3_ready.emit(raw_audio, _pending_fallback_clip)
		else:
			live_tts_ready.emit(raw_audio, 24000, _pending_fallback_clip)
		return

	var candidates: Variant = (parsed as Dictionary).get("candidates", [])
	if not (candidates is Array) or (candidates as Array).is_empty():
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	var first: Variant = (candidates as Array)[0]
	var content: Variant = (first as Dictionary).get("content", {})
	var parts: Variant = (content as Dictionary).get("parts", [])
	if not (parts is Array) or (parts as Array).is_empty():
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	var inline_data: Variant = ((parts as Array)[0] as Dictionary).get("inlineData", {})
	if not (inline_data is Dictionary):
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	var b64_str: String = String((inline_data as Dictionary).get("data", ""))
	if b64_str == "":
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return

	var pcm_bytes: PackedByteArray = Marshalls.base64_to_raw(b64_str)
	live_tts_ready.emit(pcm_bytes, 24000, _pending_fallback_clip)


func _start_edge_tts_fallback(text_to_speak: String) -> void:
	if text_to_speak.strip_edges() == "":
		live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)
		return
	if _edge_thread != null and _edge_thread.is_started():
		_edge_thread.wait_to_finish()
	_edge_thread = Thread.new()
	_edge_thread.start(_run_edge_tts_task.bind(text_to_speak))


func _run_edge_tts_task(text_to_speak: String) -> void:
	var out_path: String = ProjectSettings.globalize_path("user://live_tts.mp3")
	var exe_path: String = "edge-tts"
	var local_appdata: String = OS.get_environment("LOCALAPPDATA")
	if local_appdata != "":
		var candidate: String = local_appdata.path_join("Programs/Python/Python311/Scripts/edge-tts.exe")
		if FileAccess.file_exists(candidate):
			exe_path = candidate
	var voice_name: String = String(_item_entry.get("tts_voice", ""))
	if voice_name == "":
		voice_name = "en-IN-PrabhatNeural" if _mode == "pg_owner" else "hi-IN-MadhurNeural"
	var args := PackedStringArray(["--voice", voice_name, "--text", text_to_speak, "--write-media", out_path])
	var rc: int = OS.execute(exe_path, args)
	call_deferred("_on_edge_tts_done", out_path, rc)


func _on_edge_tts_done(out_path: String, exit_code: int) -> void:
	if _edge_thread != null and _edge_thread.is_started():
		_edge_thread.wait_to_finish()
	if exit_code == 0 and FileAccess.file_exists(out_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(out_path)
		if not bytes.is_empty():
			live_mp3_ready.emit(bytes, _pending_fallback_clip)
			return
	live_tts_ready.emit(PackedByteArray(), 24000, _pending_fallback_clip)


func _extract_spoken_native_line(full_reply: String) -> String:
	for raw_line: String in full_reply.split("\n"):
		var s: String = raw_line.strip_edges()
		if s.to_lower().begins_with("native:"):
			return s.substr(7).strip_edges()
	return full_reply


func _parse_ai_tags(raw: String) -> Dictionary:
	var txt: String = raw
	var offer: int = -1
	var deal: int = -1

	var regex_deal := RegEx.new()
	regex_deal.compile("\\[DEAL:(\\d+)\\]")
	var m_deal := regex_deal.search(txt)
	if m_deal != null:
		deal = int(m_deal.get_string(1))
		txt = regex_deal.sub(txt, "", true).strip_edges()

	var regex_offer := RegEx.new()
	regex_offer.compile("\\[OFFER:(\\d+)\\]")
	var m_offer := regex_offer.search(txt)
	if m_offer != null:
		offer = int(m_offer.get_string(1))
		txt = regex_offer.sub(txt, "", true).strip_edges()

	return {"text": txt, "offer": offer, "deal": deal}


func _get_effective_min() -> int:
	var hard_min: int = int(_item_entry.get("min", 3800))
	if _mode == "pg_owner":
		var soft_min: int = int(_item_entry.get("soft_min", 4500))
		if _bargain_rounds < 4:
			return maxi(hard_min, soft_min)
	return hard_min


func _build_system_prompt() -> String:
	var city: String = String(StoryState.selected_city.get("city", "New Delhi"))
	var state: String = String(StoryState.selected_city.get("state", "India"))
	var pg_name: String = String(StoryState.selected_city.get("pg_name", "Colony PG"))
	var cur_p: int = int(_item_entry.get("current", 4500))
	var hard_min: int = int(_item_entry.get("min", 3800))
	var soft_min: int = int(_item_entry.get("soft_min", 4500))
	var eff_min: int = _get_effective_min()
	var item_name: String = String(_item_entry.get("name", "PG Room"))

	if _mode == "pg_owner":
		var rule_hint := (
			"Bargain Round %d: Your normal minimum is ₹%d. Do NOT go below ₹%d right now! Only after heavy bargaining (round 4+) can you drop slightly." % [_bargain_rounds, soft_min, soft_min]
			if _bargain_rounds < 4
			else "Heavy Bargain Round %d: Player negotiated very hard! You may reluctantly go below ₹%d in small ₹150-₹250 steps, but NEVER below ₹%d." % [_bargain_rounds, soft_min, hard_min]
		)
		return (
			"You are %s, a real, warm, strict-on-price Indian PG landlord in %s, %s running '%s'. " % [_npc_name, city, state, pg_name]
			+ "The player just arrived from Patna Junction by train looking for a PG room. "
			+ "Current asking rent is ₹%d/month. %s " % [cur_p, rule_hint]
			+ "Facilities: double sharing, 100 Mbps JioFiber Wi-Fi, 3-time mess food, RO water, geyser, 11 PM gate. "
			+ "Player wallet: ₹%d. Reply in 1-2 short natural Hinglish sentences (under 25 words, punchy). " % StoryState.wallet_rupees
			+ "If you agree to lower your asking price (never below ₹%d), append [OFFER:PRICE]. " % eff_min
			+ "If the player clearly agrees to take the room or offers >= ₹%d and wants to pay/finalize, append [DEAL:PRICE]." % eff_min
		)
	elif _mode == "broker_pg":
		return (
			"You are %s, a street-smart friendly PG broker in %s who brought the player to a budget PG ('%s') because the main PG Uncle was too expensive. " % [_npc_name, city, item_name]
			+ "Current asking rent is ₹%d/month (lowest possible ₹%d). Clean room, fan, bed, shared Wi-Fi. " % [cur_p, hard_min]
			+ "Player wallet: ₹%d. Reply in 1-2 short lively Hinglish sentences (under 25 words). " % StoryState.wallet_rupees
			+ "If lowering price (>= ₹%d), append [OFFER:PRICE]. If finalizing deal (>= ₹%d), append [DEAL:PRICE]." % [hard_min, hard_min]
		)
	elif _mode == "park_friend":
		var lang_name: String = String(_item_entry.get("language", "Hindi"))
		var spot_role: String = String(_item_entry.get("spot_role", "City Street"))
		var slang_hint: String = String(_item_entry.get("facts", ""))
		return (
			"You are %s, a friendly local at the %s in %s, %s whose native language is %s. " % [_npc_name, spot_role, city, state, lang_name]
			+ "The player is a traveler learning %s! Reply ONLY in this exact 3-line format:\n" % lang_name
			+ "Native: <1 short natural sentence in %s native script>\n" % lang_name
			+ "Say: <clear Romanized pronunciation>\n"
			+ "Meaning: <short English + Hindi translation>\n"
			+ "Context: %s. Keep it warm, practical, and easy for a learner!" % slang_hint
		)
	else:
		return (
			"You are %s, a lively Indian vendor (%s). Current item: %s at ₹%d (lowest acceptable ₹%d). " % [_npc_name, _mode, item_name, cur_p, hard_min]
			+ "Player wallet: ₹%d. Reply in 1 short Hinglish sentence (under 20 words). " % StoryState.wallet_rupees
			+ "If lowering price (>= ₹%d), append [OFFER:PRICE]. If finalizing purchase, append [DEAL:PRICE]." % hard_min
		)


func _build_contents(user_text: String) -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for h: Dictionary in _history:
		arr.append({"role": String(h["role"]), "parts": [{"text": String(h["text"])}]})
	arr.append({"role": "user", "parts": [{"text": user_text}]})
	return arr


func _emit_offline(user_text: String) -> void:
	if _mode == "park_friend":
		var phrase_s: String = String(_item_entry.get("hello_phrase", "Namaste!"))
		reply_ready.emit("Native & Translation:\n%s" % phrase_s, "bhaiya_greet", -1, -1, false)
		return

	var low: String = user_text.to_lower()
	var item_name: String = String(_item_entry.get("name", "Room"))
	var current_p: int = int(_item_entry.get("current", 4500))
	var min_p: int = _get_effective_min()

	var offer: int = _extract_number(low)
	if offer > 0:
		if offer >= current_p:
			var deal_p: int = current_p
			reply_ready.emit(
				"Bilkul done beta! ₹%d mein %s aapka! Ye lo chaabi aur aaram se raho!" % [deal_p, item_name] if _mode == "pg_owner" else "Done bhaiya! ₹%d mein %s le lo!" % [deal_p, item_name],
				"pg_deal" if _mode == "pg_owner" else "vendor_deal",
				-1,
				deal_p,
				false
			)
			return
		elif offer >= min_p:
			reply_ready.emit(
				"Chalo aap Patna se aaye student ho, ₹%d mein DONE kar dete hain! Chaabi lo!" % offer if _mode == "pg_owner" else "Arre bhaiya aap bhi kya yaad rakhoge! ₹%d mein DONE!" % offer,
				"pg_deal" if _mode == "pg_owner" else "vendor_deal",
				-1,
				offer,
				false
			)
			return
		else:
			var counter: int = maxi(min_p, int((current_p + min_p) * 0.5))
			reply_ready.emit(
				"Beta ₹%d mein toh bijli-paani ka kharcha bhi nahi niklega! Chalo ₹%d final kar do?" % [offer, counter] if _mode == "pg_owner" else "Arre ₹%d mein toh nuksaan ho jayega! ₹%d de do?" % [offer, counter],
				"pg_kam" if _mode == "pg_owner" else "vendor_kam",
				counter,
				-1,
				false
			)
			return

	if _mode == "pg_owner":
		if "wifi" in low or "wi-fi" in low or "net" in low or "internet" in low:
			reply_ready.emit("Haan beta, har floor pe 100 Mbps JioFiber Wi-Fi laga hai — class, movie, game sab bina rukawat chalega!", "pg_wifi", -1, -1, false)
			return
		if "khana" in low or "food" in low or "mess" in low or "roti" in low or "chai" in low or "breakfast" in low:
			reply_ready.emit("Ghar jaisa shuddh khana milega beta! Subah paratha-chai, dopahar dal-chawal-sabzi, aur Sunday ko special paneer!", "pg_food", -1, -1, false)
			return
		if "ac" in low or "cooler" in low or "garmi" in low or "fan" in low:
			reply_ready.emit("Room mein pankha aur cooler bilkul free hai. Agar AC room chahiye toh bas ₹800 extra lagta hai.", "pg_room", -1, -1, false)
			return
		if "bath" in low or "washroom" in low or "toilet" in low or "geyser" in low or "paani" in low or "water" in low:
			reply_ready.emit("Attached clean washroom hai beta, 24 ghante RO peene ka paani aur thand ke liye geyser bhi laga hua hai!", "pg_room", -1, -1, false)
			return
		if "room" in low or "kamra" in low or "sharing" in low or "single" in low or "dikhao" in low or "kaisa" in low:
			reply_ready.emit("Bada hawa-daar double-sharing kamra hai — almirah, study table, gadda sab ready hai. Roommate bhi seedha-saadha student hai!", "pg_room", -1, -1, false)
			return
		if "gate" in low or "time" in low or "timing" in low or "night" in low or "raat" in low or "friend" in low:
			reply_ready.emit("Main gate raat 11 baje band hota hai, par train late ho ya exam ho toh mujhe phone kar dena, main khol dunga.", "pg_rules", -1, -1, false)
			return
		if "deposit" in low or "security" in low or "bijli" in low or "bill" in low or "extra" in low:
			reply_ready.emit("Koi heavy broker deposit nahi hai beta — sirf ₹500 refundable key security aur normal rent ₹%d." % current_p, "pg_greet", -1, -1, false)
			return
		if "patna" in low or "bihar" in low or "student" in low or "naya" in low or "new" in low:
			var disc_p: int = maxi(min_p, current_p - 300)
			reply_ready.emit("Arre Patna se aaye ho?! Bahut badhiya! Student ho isliye rent ₹%d kar deta hoon — aur bolo?" % disc_p, "pg_kam", disc_p, -1, false)
			return

	if "kam" in low or "mehenga" in low or "mahanga" in low or "sasta" in low or "discount" in low or "final" in low or "last" in low:
		if current_p > min_p:
			var next_p: int = maxi(min_p, current_p - maxi(2, int((current_p - min_p) * 0.5)))
			reply_ready.emit(
				"Chalo aap apne lagte ho, ₹%d final kar deta hoon! Isse kam mushkil hai beta." % next_p if _mode == "pg_owner" else "Chalo aapke liye ₹%d laga deta hoon, aur bolo!" % next_p,
				"pg_kam" if _mode == "pg_owner" else "vendor_kam",
				next_p,
				-1,
				false
			)
		else:
			reply_ready.emit("₹%d bilkul aakhri rate hai ji, isse neeche loss ho jayega!" % min_p, "bhaiya_low", -1, -1, false)
		return

	if "done" in low or "de do" in low or "le lo" in low or "pay" in low or "ok" in low or "haan" in low or low == "ha" or "book" in low or "theek" in low:
		reply_ready.emit(
			"Bahut badhiya! ₹%d mil gaya — ye lo kamre ki chaabi!" % current_p if _mode == "pg_owner" else "Done bhaiya! ₹%d mein le lo!" % current_p,
			"pg_deal" if _mode == "pg_owner" else "vendor_deal",
			-1,
			current_p,
			false
		)
		return

	if "namaste" in low or "hello" in low or "hi" in low or "kaise" in low or "uncle" in low or "bhaiya" in low:
		reply_ready.emit(
			"Namaste beta! Sab badhiya. Aap kamra, Wi-Fi, khana ya rent ke baare mein kuch bhi pooch sakte ho!" if _mode == "pg_owner" else "Haan bhaiya! Batao kya chahiye aur kitna doge?",
			"pg_greet" if _mode == "pg_owner" else "bhaiya_greet",
			-1,
			-1,
			false
		)
		return

	reply_ready.emit(
		"Haan beta, ₹%d rent hai — Wi-Fi, mess khana, geyser sab included hai. Lenge ya rate kam karwana hai?" % current_p if _mode == "pg_owner" else ("Dekho bhaiya, ₹%d mein mast sasta room hai! Bolo kitna doge?" % current_p if _mode == "broker_pg" else "Haan ji, %s ₹%d ka hai! Bolo kitna doge?" % [item_name, current_p]),
		"pg_greet" if _mode == "pg_owner" else ("broker_pg" if _mode == "broker_pg" else "bhaiya_item"),
		-1,
		-1,
		false
	)


func _pick_mood_clip(new_offer: int, deal_price: int) -> String:
	if deal_price > 0:
		return "pg_deal" if _mode == "pg_owner" else "vendor_deal"
	if new_offer > 0:
		return "pg_kam" if _mode == "pg_owner" else "vendor_kam"
	if _mode == "pg_owner":
		var low: String = _pending_user_msg.to_lower()
		if "wifi" in low or "net" in low:
			return "pg_wifi"
		if "khana" in low or "food" in low or "mess" in low:
			return "pg_food"
		if "gate" in low or "time" in low or "night" in low:
			return "pg_rules"
		if "room" in low or "kamra" in low or "bath" in low or "ac" in low:
			return "pg_room"
		return "pg_greet"
	if _mode == "broker_pg":
		return "broker_pg"
	return "bhaiya_item"


func _extract_number(txt: String) -> int:
	var digits: String = ""
	for i in range(txt.length()):
		var ch: String = txt[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	return int(digits) if digits != "" else -1
