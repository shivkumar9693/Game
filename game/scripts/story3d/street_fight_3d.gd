extends Node3D
## Group of 3-4 locals having a funny Hindi street fight (lafda) for the player to jump into.

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const VoiceTTS := preload("res://scripts/audio/voice_tts.gd")

var _fighters: Array[Node3D] = []
var _shout_timer: float = 1.5
var _center: Vector3 = Vector3.ZERO


func setup(center_pos: Vector3) -> void:
	position = center_pos
	_center = center_pos
	var colors: Array[Color] = [
		Color(0.82, 0.24, 0.20),
		Color(0.18, 0.48, 0.78),
		Color(0.86, 0.62, 0.14),
		Color(0.22, 0.56, 0.34),
	]
	for i in range(4):
		var ang: float = (float(i) / 4.0) * TAU
		var fighter := StreetFighterNode.new()
		add_child(fighter)
		var f_pos := Vector3(cos(ang) * 1.4, 0.0, sin(ang) * 1.4)
		var face_center_yaw := atan2(f_pos.x, f_pos.z)
		fighter.setup(f_pos, face_center_yaw, colors[i], i)
		_fighters.append(fighter)


func _process(delta: float) -> void:
	_shout_timer -= delta
	if _shout_timer <= 0.0:
		_shout_timer = randf_range(4.5, 7.5)
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(global_position) < 15.0:
			if not VoiceTTS.is_speaking():
				var clips: Array[String] = ["lafda_1", "lafda_2", "lafda_3"]
				VoiceTTS.play_clip(get_parent(), clips[randi() % clips.size()], randf_range(0.95, 1.06), false, true)


class StreetFighterNode extends Node3D:
	var _rig: Dictionary = {}
	var _lbl: Label3D
	var _base_pos: Vector3 = Vector3.ZERO
	var _base_yaw: float = 0.0
	var _phase: float = 0.0
	var _knock_vel: Vector3 = Vector3.ZERO
	var _stun_timer: float = 0.0
	var _bubble_timer: float = 0.0

	func setup(local_pos: Vector3, yaw: float, shirt_col: Color, idx: int) -> void:
		position = local_pos
		_base_pos = local_pos
		_base_yaw = yaw
		rotation.y = yaw
		_phase = float(idx) * 1.4
		add_to_group("street_fighters")

		_rig = Props3D.build_human_rig(shirt_col, false)
		add_child(_rig["root"] as Node3D)

		_lbl = Label3D.new()
		_lbl.text = "Aaja dekh lenge!"
		_lbl.position = Vector3(0.0, 2.25, 0.0)
		_lbl.font_size = 38
		_lbl.pixel_size = 0.0075
		_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_lbl.modulate = Color(1.0, 0.96, 0.85)
		_lbl.outline_size = 8
		add_child(_lbl)

	func _process(delta: float) -> void:
		_phase += delta * 6.5
		if _bubble_timer > 0.0:
			_bubble_timer -= delta
			if _bubble_timer <= 0.0:
				var lines: Array[String] = ["Tu jaanta nahi!", "Oye chappal mat dikha!", "Aaja maidan mein!"]
				_lbl.text = lines[randi() % lines.size()]

		if _stun_timer > 0.0:
			_stun_timer -= delta
			position += _knock_vel * delta
			_knock_vel = _knock_vel.move_toward(Vector3.ZERO, 12.0 * delta)
			rotation.x = lerpf(rotation.x, -1.1, minf(1.0, delta * 10.0))
			if _stun_timer <= 0.0:
				position = _base_pos
				rotation = Vector3(0.0, _base_yaw, 0.0)
			return

		rotation.x = lerpf(rotation.x, 0.0, minf(1.0, delta * 8.0))
		# Animated brawling gestures toward center
		(_rig["l_arm"] as Node3D).rotation.x = sin(_phase) * 1.1 + 0.5
		(_rig["r_arm"] as Node3D).rotation.x = cos(_phase * 1.2) * 1.2 + 0.5
		position = _base_pos + Vector3(sin(_phase * 0.6) * 0.25, 0.0, cos(_phase * 0.6) * 0.25)

	func on_beaten_by_player(hit_dir: Vector3, weapon_id: String) -> void:
		_stun_timer = 2.4
		_knock_vel = hit_dir.normalized() * 6.5
		var reactions: Array[Dictionary] = [
			{"txt": "Arre bhai! Mujhe kyun maara?!", "clip": "lafda_beat_1"},
			{"txt": "Oye! Bat se kisne maara re?!", "clip": "lafda_beat_2"},
			{"txt": "Chappal se maarta hai be?!", "clip": "chappal_1"},
		]
		if weapon_id == "cricket_bat":
			reactions = [
				{"txt": "Oye! Bat se kisne maara re?!", "clip": "lafda_beat_2"},
				{"txt": "Bat se maara re!", "clip": "bat_1"},
			]
		elif weapon_id == "chappal":
			reactions = [
				{"txt": "Chappal se maarta hai be?!", "clip": "chappal_1"},
				{"txt": "Arre bhai! Chappal mat maar!", "clip": "chappal_2"},
			]
		var picked: Dictionary = reactions[randi() % reactions.size()]
		_lbl.text = String(picked["txt"])
		_bubble_timer = 2.4
		VoiceTTS.play_clip(get_parent().get_parent(), String(picked["clip"]), randf_range(0.96, 1.05), false, false)
