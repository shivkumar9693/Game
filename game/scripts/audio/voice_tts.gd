extends RefCounted
## Plays pre-rendered neural Hindi MP3 clips cleanly without overlapping or freed-lambda errors.

const VOICE_DIR := "res://assets/audio/voices/"

static var _clip_cache: Dictionary = {}
static var _active_player: AudioStreamPlayer = null
static var _last_play_ms: int = 0
static var _muted_for_ui: bool = false


static func set_ambient_muted(muted: bool) -> void:
	_muted_for_ui = muted


static func stop_all() -> void:
	_muted_for_ui = false
	if _active_player != null and is_instance_valid(_active_player):
		_active_player.stop()
		_active_player.queue_free()
	_active_player = null


static func is_speaking() -> bool:
	return _active_player != null and is_instance_valid(_active_player) and _active_player.playing


static func play_clip(parent: Node, clip_id: String, pitch_scale: float = 1.0, interrupt: bool = false, is_ambient: bool = false) -> bool:
	if parent == null or not parent.is_inside_tree() or clip_id == "":
		return false
	if is_ambient and _muted_for_ui:
		return false

	var now_ms: int = Time.get_ticks_msec()
	if is_speaking():
		if not interrupt:
			return false
		if now_ms - _last_play_ms < 900:
			return false

	var stream: AudioStream = _get_stream(clip_id)
	if stream == null:
		return false

	_last_play_ms = now_ms
	if _active_player != null and is_instance_valid(_active_player):
		_active_player.stop()
		_active_player.queue_free()
		_active_player = null

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = 2.0
	parent.add_child(player)
	player.play()
	_active_player = player
	# Direct method callable avoids freed-lambda errors on scene transitions
	player.finished.connect(player.queue_free)
	return true


static func play_pcm_audio(parent: Node, raw_bytes: PackedByteArray, sample_rate: int = 24000) -> bool:
	if parent == null or not parent.is_inside_tree() or raw_bytes.is_empty():
		return false

	var pcm_bytes: PackedByteArray = raw_bytes
	var mix_rate: int = sample_rate
	var is_stereo: bool = false

	# Unwrap RIFF/WAVE header if present (e.g. audio/wav from gemini-3.8-flash-lite-tts)
	if raw_bytes.size() >= 44 and raw_bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and raw_bytes.slice(8, 12).get_string_from_ascii() == "WAVE":
		var offset: int = 12
		while offset + 8 <= raw_bytes.size():
			var chunk_id: String = raw_bytes.slice(offset, offset + 4).get_string_from_ascii()
			var chunk_size: int = raw_bytes.decode_u32(offset + 4)
			if chunk_id == "fmt " and offset + 24 <= raw_bytes.size():
				is_stereo = raw_bytes.decode_u16(offset + 10) == 2
				mix_rate = int(raw_bytes.decode_u32(offset + 12))
			elif chunk_id == "data":
				var end_idx: int = mini(raw_bytes.size(), offset + 8 + chunk_size)
				pcm_bytes = raw_bytes.slice(offset + 8, end_idx)
				break
			offset += 8 + chunk_size + (chunk_size % 2)

	if pcm_bytes.is_empty():
		return false

	if _active_player != null and is_instance_valid(_active_player):
		_active_player.stop()
		_active_player.queue_free()
		_active_player = null

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = is_stereo
	wav.data = pcm_bytes

	var player := AudioStreamPlayer.new()
	player.stream = wav
	player.volume_db = 3.0
	parent.add_child(player)
	player.play()
	_active_player = player
	player.finished.connect(player.queue_free)
	return true


static func play_mp3_bytes(parent: Node, mp3_bytes: PackedByteArray) -> bool:
	if parent == null or not parent.is_inside_tree() or mp3_bytes.is_empty():
		return false

	if _active_player != null and is_instance_valid(_active_player):
		_active_player.stop()
		_active_player.queue_free()
		_active_player = null

	var mp3 := AudioStreamMP3.new()
	mp3.data = mp3_bytes

	var player := AudioStreamPlayer.new()
	player.stream = mp3
	player.volume_db = 3.0
	parent.add_child(player)
	player.play()
	_active_player = player
	player.finished.connect(player.queue_free)
	return true


static func _get_stream(clip_id: String) -> AudioStream:
	if _clip_cache.has(clip_id):
		return _clip_cache[clip_id] as AudioStream

	var mp3_path: String = "%s%s.mp3" % [VOICE_DIR, clip_id]
	if ResourceLoader.exists(mp3_path):
		var loaded := ResourceLoader.load(mp3_path) as AudioStream
		if loaded != null:
			_clip_cache[clip_id] = loaded
			return loaded

	if FileAccess.file_exists(mp3_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(mp3_path)
		if not bytes.is_empty():
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			_clip_cache[clip_id] = mp3
			return mp3

	return null
