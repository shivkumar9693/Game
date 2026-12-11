extends RefCounted
## Synthesizes offline realistic weapon impacts, whistles, and enemy voice reactions.

const SAMPLE_RATE: float = 22050.0


static func play_cooker_whistle(parent: Node) -> void:
	var duration := 1.15
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var t: float = float(i) / SAMPLE_RATE
		var norm: float = t / duration
		var freq: float = lerpf(1680.0, 2360.0, clampf(norm * 1.4, 0.0, 1.0))
		phase += TAU * freq / SAMPLE_RATE
		var whistle: float = sin(phase) * 0.35 + sin(phase * 2.0) * 0.12
		var steam: float = randf_range(-0.14, 0.14)
		var env: float = minf(norm * 8.0, 1.0) * (1.0 - maxf(0.0, (norm - 0.82) / 0.18))
		var sample: float = (whistle + steam) * env * 0.45
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_explosion(parent: Node) -> void:
	var duration := 0.48
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		var freq: float = lerpf(130.0, 36.0, norm)
		phase += TAU * freq / SAMPLE_RATE
		var env: float = pow(1.0 - norm, 2.2)
		var sample: float = (sin(phase) * 0.6 + randf_range(-0.45, 0.45)) * env * 0.55
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_bat_hit(parent: Node) -> void:
	# Hollow willow-wood CRACK + thud
	var duration := 0.16
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase_wood := 0.0
	var phase_body := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		phase_wood += TAU * lerpf(620.0, 210.0, norm) / SAMPLE_RATE
		phase_body += TAU * lerpf(190.0, 75.0, norm) / SAMPLE_RATE
		var crack: float = sin(phase_wood) * pow(1.0 - norm, 3.8) * 0.55
		var thud: float = sin(phase_body) * pow(1.0 - norm, 2.0) * 0.45
		var snap: float = randf_range(-0.35, 0.35) * pow(1.0 - norm, 5.5)
		var sample: float = (crack + thud + snap) * 0.65
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_chappal_slap(parent: Node) -> void:
	# Sharp rubber slap!
	var duration := 0.11
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		phase += TAU * lerpf(850.0, 180.0, norm) / SAMPLE_RATE
		var slap_env: float = pow(1.0 - norm, 4.2)
		var sample: float = (sin(phase) * 0.45 + randf_range(-0.55, 0.55)) * slap_env * 0.60
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_gulel_shot(parent: Node) -> void:
	# Elastic rubber twang
	var duration := 0.16
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		var freq: float = lerpf(420.0, 240.0, norm) + sin(norm * 28.0) * 35.0
		phase += TAU * freq / SAMPLE_RATE
		var env: float = pow(1.0 - norm, 2.2)
		var sample: float = (sin(phase) * 0.5 + sin(phase * 2.0) * 0.2) * env * 0.45
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_hit(parent: Node) -> void:
	var duration := 0.12
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		phase += TAU * lerpf(280.0, 90.0, norm) / SAMPLE_RATE
		var env: float = pow(1.0 - norm, 2.4)
		var sample: float = (sin(phase) * 0.65 + randf_range(-0.25, 0.25)) * env * 0.48
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_enemy_hurt_voice(parent: Node) -> void:
	# Synthesized vocal "Aaaah / Oye!" pain reaction
	var duration := 0.28
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	var pitch_base: float = randf_range(185.0, 235.0)
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		var freq: float = lerpf(pitch_base, pitch_base * 0.62, norm)
		phase += TAU * freq / SAMPLE_RATE
		# Glottal harmonics for vocal character
		var vocal: float = sin(phase) * 0.50 + sin(phase * 2.0) * 0.28 + sin(phase * 3.0) * 0.14
		var breath: float = randf_range(-0.08, 0.08)
		var env: float = minf(norm * 10.0, 1.0) * pow(1.0 - norm, 1.35)
		var sample: float = (vocal + breath) * env * 0.46
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_enemy_cry_voice(parent: Node) -> void:
	# Synthesized sobbing / stinging "Aiyo-huuuh!" cry when chilli hits eyes
	var duration := 0.55
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var t: float = float(i) / SAMPLE_RATE
		var norm: float = float(i) / float(frames)
		# Trembling sob pitch vibrato
		var sob_wave: float = 0.5 + 0.5 * sin(t * 18.0)
		var freq: float = lerpf(295.0, 195.0, norm) + sin(t * 22.0) * 24.0
		phase += TAU * freq / SAMPLE_RATE
		var vocal: float = sin(phase) * 0.46 + sin(phase * 2.0) * 0.28 + sin(phase * 4.0) * 0.10
		var sniff: float = randf_range(-0.10, 0.10) * sob_wave
		var env: float = minf(norm * 8.0, 1.0) * (1.0 - norm * 0.85) * (0.45 + 0.55 * sob_wave)
		var sample: float = (vocal + sniff) * env * 0.42
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_throw(parent: Node) -> void:
	var duration := 0.14
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		var env: float = sin(norm * PI) * 0.25
		var sample: float = randf_range(-1.0, 1.0) * env
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_heal(parent: Node) -> void:
	var duration := 0.30
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		var freq: float = 520.0 if norm < 0.45 else 780.0
		phase += TAU * freq / SAMPLE_RATE
		var env: float = (1.0 - norm) * 0.35
		var sample: float = sin(phase) * env
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_train_chug(parent: Node) -> void:
	# Rhythmic Indian train track "chuk-chuk... chuk-chuk"
	var duration := 0.55
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var t: float = float(i) / SAMPLE_RATE
		phase += TAU * 62.0 / SAMPLE_RATE
		var beat1: float = exp(-pow((t - 0.10) * 26.0, 2.0))
		var beat2: float = exp(-pow((t - 0.24) * 26.0, 2.0))
		var clack: float = (beat1 + beat2) * (randf_range(-0.32, 0.32) + sin(phase) * 0.35)
		var rumble: float = sin(phase * 0.8) * 0.08
		var sample: float = (clack + rumble) * 0.45
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func play_train_horn(parent: Node) -> void:
	# Classic dual-tone Indian Railways locomotive horn
	var duration := 0.90
	var frames := int(SAMPLE_RATE * duration)
	var buf := PackedVector2Array()
	buf.resize(frames)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(frames):
		var norm: float = float(i) / float(frames)
		p1 += TAU * 293.0 / SAMPLE_RATE
		p2 += TAU * 370.0 / SAMPLE_RATE
		var env: float = minf(norm * 8.0, 1.0) * (1.0 - maxf(0.0, (norm - 0.72) / 0.28))
		var sample: float = (sin(p1) * 0.35 + sin(p2) * 0.35 + sin(p1 * 2.0) * 0.10) * env * 0.32
		buf[i] = Vector2(sample, sample)
	_play_buffer(parent, buf, duration)


static func _play_buffer(parent: Node, buf: PackedVector2Array, duration: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var player := AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = duration + 0.1
	player.stream = stream
	player.volume_db = -6.0
	parent.add_child(player)
	player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb != null:
		pb.push_buffer(buf)
	var timer := parent.get_tree().create_timer(duration + 0.15)
	timer.timeout.connect(player.queue_free)
