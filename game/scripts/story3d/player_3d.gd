extends CharacterBody3D
## 3D Story Mode player with smooth FPP / TPP camera switching, mouse look, and bat/chappal attacks.

signal camera_mode_changed(is_fpp: bool)
signal nearby_prompt_changed(prompt_text: String)
signal interact_pressed_with_target(target_node: Node3D)
signal weapon_changed(weapon_id: String)
signal action_feedback(text: String)

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const StoryState := preload("res://scripts/core/story_state.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")

@export var walk_speed: float = 5.4
@export var sprint_speed: float = 8.4
@export var jump_velocity: float = 4.6
@export var gravity: float = 14.0

var ui_blocked: bool = false
var is_fpp: bool = false
var is_seated: bool = false
var is_lying: bool = false
var active_weapon: String = "fist"

var _yaw: float = 0.0
var _pitch: float = -0.15
var _walk_phase: float = 0.0
var _swing_timer: float = 0.0
var _chappal_anim_mode: String = ""
var _chappal_anim_t: float = 0.0
var _chappal_swapped: bool = false
var _after_chappal_weapon: String = "fist"
var _touch_move: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false
var _look_touch_id: int = -1
var _stand_return_pos: Vector3 = Vector3.ZERO

var _rig: Dictionary = {}
var _visual_root: Node3D
var _head_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _fpp_weapon_pivot: Node3D
var _fpp_fist: Node3D
var _fpp_bat: Node3D
var _fpp_chappal: Node3D
var _tpp_bat: Node3D
var _tpp_chappal: Node3D
var _nearest_interactable: Node3D = null


func _ready() -> void:
	is_fpp = StoryState.is_fpp_mode
	if StoryState.inventory_weapons.has("cricket_bat"):
		active_weapon = "cricket_bat"
	else:
		active_weapon = "fist"
	_build_body()
	_apply_camera_mode()
	_sync_weapon_meshes()


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_rig = Props3D.build_human_rig(Color(0.18, 0.36, 0.56), false)
	_visual_root = _rig["root"] as Node3D
	add_child(_visual_root)

	# Held weapons attached to right arm for TPP
	var r_arm := _rig["r_arm"] as Node3D
	_tpp_bat = _make_bat_mesh()
	_tpp_bat.position = Vector3(0.0, -0.50, -0.22)
	_tpp_bat.rotation.x = -0.9
	r_arm.add_child(_tpp_bat)

	_tpp_chappal = _make_chappal_mesh()
	_tpp_chappal.position = Vector3(0.0, -0.52, -0.12)
	r_arm.add_child(_tpp_chappal)

	# Camera rig (Eye level for FPP, SpringArm for TPP)
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 1.56, 0.0)
	add_child(_head_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 4.0
	_spring_arm.collision_mask = 1
	_spring_arm.position = Vector3(0.42, 0.32, 0.0)
	_head_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 72.0
	_spring_arm.add_child(_camera)

	# First-person held weapon viewmodel attached to camera
	_fpp_weapon_pivot = Node3D.new()
	_fpp_weapon_pivot.position = Vector3(0.36, -0.28, -0.52)
	_camera.add_child(_fpp_weapon_pivot)

	_fpp_fist = _make_fist_mesh()
	_fpp_weapon_pivot.add_child(_fpp_fist)

	_fpp_bat = _make_bat_mesh()
	_fpp_bat.rotation = Vector3(-0.35, -0.2, 0.15)
	_fpp_weapon_pivot.add_child(_fpp_bat)

	_fpp_chappal = _make_chappal_mesh()
	_fpp_chappal.rotation = Vector3(-0.2, 0.3, 0.1)
	_fpp_weapon_pivot.add_child(_fpp_chappal)


func _make_fist_mesh() -> Node3D:
	var n := Node3D.new()
	var skin := Color(0.75, 0.53, 0.38)
	var skin_sh := Color(0.60, 0.40, 0.28)
	Props3D.add_capsule(n, Vector3(0.0, -0.02, 0.12), 0.052, 0.28, skin, PI * 0.5)
	Props3D.add_sphere(n, Vector3(0.0, 0.0, -0.03), 0.064, skin_sh, Vector3(1.0, 0.95, 1.15))
	return n


func _make_bat_mesh() -> Node3D:
	var n := Node3D.new()
	# Handle + green rubber grip + willow blade + red sticker stripe
	Props3D.add_cylinder(n, Vector3(0.0, 0.0, -0.13), 0.025, 0.24, Color(0.16, 0.18, 0.22), false, 0.0, PI * 0.5)
	Props3D.add_cylinder(n, Vector3(0.0, 0.0, -0.10), 0.028, 0.08, Color(0.16, 0.62, 0.44), false, 0.0, PI * 0.5)
	Props3D.add_box(n, Vector3(0.0, 0.0, -0.46), Vector3(0.12, 0.045, 0.46), Color(0.88, 0.69, 0.42), false)
	Props3D.add_box(n, Vector3(0.0, 0.024, -0.44), Vector3(0.122, 0.008, 0.11), Color(0.78, 0.18, 0.16), false)
	return n


func _make_chappal_mesh() -> Node3D:
	var n := Props3D.build_chappal_mesh()
	n.scale = Vector3(1.18, 1.18, 1.18)
	return n


func toggle_camera_mode() -> void:
	is_fpp = not is_fpp
	StoryState.is_fpp_mode = is_fpp
	_apply_camera_mode()
	camera_mode_changed.emit(is_fpp)


func _apply_camera_mode() -> void:
	var head_node := _rig.get("head") as Node3D
	if is_fpp:
		_spring_arm.spring_length = 0.0
		_spring_arm.position = Vector3.ZERO
		if head_node != null:
			head_node.visible = false
		_visual_root.visible = false
		_fpp_weapon_pivot.visible = true
	else:
		_spring_arm.spring_length = 3.9
		_spring_arm.position = Vector3(0.42, 0.38, 0.0)
		if head_node != null:
			head_node.visible = true
		_visual_root.visible = true
		_fpp_weapon_pivot.visible = false


func set_ui_blocked(blocked: bool) -> void:
	ui_blocked = blocked
	if blocked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_touch_move(dir: Vector2) -> void:
	_touch_move = dir


func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active


func trigger_jump_or_stand() -> void:
	if ui_blocked:
		return
	if is_seated:
		stand_up_from_seat()
	elif is_lying:
		stand_up_from_bed()
	elif is_on_floor():
		velocity.y = jump_velocity


func sit_on_seat(seat_pos: Vector3, look_yaw: float, return_aisle_pos: Vector3) -> void:
	is_seated = true
	_stand_return_pos = return_aisle_pos
	global_position = seat_pos
	velocity = Vector3.ZERO
	_yaw = look_yaw
	_pitch = -0.05
	_head_pivot.position.y = 1.18
	(_rig["l_leg"] as Node3D).rotation.x = 1.35
	(_rig["r_leg"] as Node3D).rotation.x = 1.35
	_apply_look_rotation()
	action_feedback.emit("Seated at Window! Press [Space] or [E] to Stand Up")


func stand_up_from_seat() -> void:
	if not is_seated:
		return
	is_seated = false
	global_position = _stand_return_pos
	_head_pivot.position.y = 1.56
	(_rig["l_leg"] as Node3D).rotation.x = 0.0
	(_rig["r_leg"] as Node3D).rotation.x = 0.0
	action_feedback.emit("Stood up in aisle")


func lie_on_bed(bed_pos: Vector3, look_yaw: float, return_pos: Vector3) -> void:
	is_lying = true
	_stand_return_pos = return_pos
	global_position = bed_pos
	velocity = Vector3.ZERO
	_yaw = look_yaw
	_pitch = 0.18
	_visual_root.rotation.x = -PI * 0.5
	_head_pivot.position = Vector3(0.0, 0.42, 0.25)
	_apply_look_rotation()
	action_feedback.emit("Lying on Bed! Press [Space] or [E] to Stand Up")


func stand_up_from_bed() -> void:
	if not is_lying:
		return
	is_lying = false
	_visual_root.rotation.x = 0.0
	_head_pivot.position = Vector3(0.0, 1.56, 0.0)
	_pitch = -0.10
	global_position = _stand_return_pos
	_apply_look_rotation()
	action_feedback.emit("Got up from bed")


func toggle_foot_chappal() -> void:
	if _chappal_anim_mode != "":
		return
	if active_weapon == "chappal":
		_start_chappal_anim("putting_on", "fist")
	else:
		_start_chappal_anim("taking_off", "chappal")


func switch_weapon(weapon_id: String) -> void:
	if _chappal_anim_mode != "":
		return
	if weapon_id == active_weapon:
		return
	if active_weapon == "chappal" and (weapon_id == "fist" or StoryState.inventory_weapons.has(weapon_id)):
		_start_chappal_anim("putting_on", weapon_id)
		return
	if weapon_id == "fist" or StoryState.inventory_weapons.has(weapon_id):
		active_weapon = weapon_id
		_sync_weapon_meshes()
		weapon_changed.emit(active_weapon)


func _start_chappal_anim(mode: String, target_weapon: String) -> void:
	_chappal_anim_mode = mode
	_chappal_anim_t = 0.0
	_chappal_swapped = false
	_after_chappal_weapon = target_weapon
	action_feedback.emit("Taking off Chappal..." if mode == "taking_off" else "Wearing Chappal back on foot...")


func cycle_weapon(step: int) -> void:
	var list: Array[String] = ["fist"]
	if StoryState.inventory_weapons.has("cricket_bat"):
		list.append("cricket_bat")
	list.append("chappal")
	var idx: int = list.find(active_weapon)
	if idx == -1:
		idx = 0
	else:
		idx = (idx + step + list.size()) % list.size()
	active_weapon = list[idx]
	_sync_weapon_meshes()
	weapon_changed.emit(active_weapon)


func _sync_weapon_meshes() -> void:
	var is_bat := active_weapon == "cricket_bat"
	var is_chappal := active_weapon == "chappal"
	var is_fist := active_weapon == "fist"
	if _fpp_fist != null:
		_fpp_fist.visible = is_fist
	if _fpp_bat != null:
		_fpp_bat.visible = is_bat
	if _fpp_chappal != null:
		_fpp_chappal.visible = is_chappal
	if _tpp_bat != null:
		_tpp_bat.visible = is_bat
	if _tpp_chappal != null:
		_tpp_chappal.visible = is_chappal
	# Show bare foot on right leg when player took chappal off foot!
	var r_shoe := _rig.get("r_shoe") as Node3D
	var r_bare := _rig.get("r_barefoot") as Node3D
	if r_shoe != null:
		r_shoe.visible = not is_chappal
	if r_bare != null:
		r_bare.visible = is_chappal


func _unhandled_input(event: InputEvent) -> void:
	if ui_blocked:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _look_touch_id == -1:
			_look_touch_id = st.index
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1
		return
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			_yaw -= sd.relative.x * 0.0045
			_pitch = clampf(_pitch - sd.relative.y * 0.0038, -0.95, 0.75)
			_apply_look_rotation()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if not DisplayServer.is_touchscreen_available() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				trigger_attack()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_weapon(-1)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_weapon(1)
	elif event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			_yaw -= mm.relative.x * 0.0028
			_pitch = clampf(_pitch - mm.relative.y * 0.0026, -0.95, 0.75)
			_apply_look_rotation()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_V:
				toggle_camera_mode()
			elif k.keycode == KEY_E:
				trigger_interact()
			elif k.keycode == KEY_1:
				switch_weapon("fist")
			elif k.keycode == KEY_2:
				switch_weapon("cricket_bat")
			elif k.keycode == KEY_3 or k.keycode == KEY_C:
				toggle_foot_chappal()
			elif k.keycode == KEY_ESCAPE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _apply_look_rotation() -> void:
	_yaw = wrapf(_yaw, -PI, PI)
	if is_fpp:
		_visual_root.rotation.y = _yaw
	_head_pivot.rotation.y = _yaw
	_head_pivot.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if ui_blocked:
		velocity = Vector3.ZERO
		return

	if _chappal_anim_mode != "":
		velocity = Vector3.ZERO
		_step_chappal_anim(delta)
		_update_nearest_interactable()
		return

	if is_seated:
		velocity = Vector3.ZERO
		if Input.is_key_pressed(KEY_SPACE):
			stand_up_from_seat()
		_update_nearest_interactable()
		return

	if is_lying:
		velocity = Vector3.ZERO
		if Input.is_key_pressed(KEY_SPACE):
			stand_up_from_bed()
		_update_nearest_interactable()
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_2d := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_2d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_2d.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_2d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_2d.x += 1.0

	if input_2d.length_squared() < 0.01 and _touch_move.length_squared() > 0.01:
		input_2d = _touch_move

	# Rotate camera gently with J/L or if mouse isn't captured
	var turn_axis: float = 0.0
	if Input.is_key_pressed(KEY_Q):
		turn_axis += 1.0
	if turn_axis != 0.0:
		_yaw += turn_axis * 1.8 * delta
		_apply_look_rotation()

	var is_sprinting: bool = Input.is_key_pressed(KEY_SHIFT) or _touch_sprint
	var spd: float = sprint_speed if is_sprinting else walk_speed
	var forward_3d := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right_3d := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var move_dir := (right_3d * input_2d.x - forward_3d * input_2d.y)
	if move_dir.length_squared() > 0.01:
		move_dir = move_dir.normalized()
		if not is_fpp and not is_seated and not is_lying:
			var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
			_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_yaw, minf(1.0, delta * 14.0))

	velocity.x = lerpf(velocity.x, move_dir.x * spd, minf(1.0, delta * 12.0))
	velocity.z = lerpf(velocity.z, move_dir.z * spd, minf(1.0, delta * 12.0))

	if is_on_floor() and Input.is_key_pressed(KEY_SPACE):
		velocity.y = jump_velocity

	move_and_slide()
	_animate_body(delta, Vector2(velocity.x, velocity.z).length())
	_update_nearest_interactable()


func _animate_body(delta: float, horiz_speed: float) -> void:
	if horiz_speed > 0.35:
		_walk_phase = fmod(_walk_phase + delta * horiz_speed * 1.9, TAU)
		var sw := sin(_walk_phase) * 0.45
		(_rig["l_leg"] as Node3D).rotation.x = sw
		(_rig["r_leg"] as Node3D).rotation.x = -sw
		(_rig["l_arm"] as Node3D).rotation.x = -sw * 0.7
		if _swing_timer <= 0.0:
			(_rig["r_arm"] as Node3D).rotation.x = sw * 0.7
	else:
		(_rig["l_leg"] as Node3D).rotation.x = lerpf((_rig["l_leg"] as Node3D).rotation.x, 0.0, minf(1.0, delta * 10.0))
		(_rig["r_leg"] as Node3D).rotation.x = lerpf((_rig["r_leg"] as Node3D).rotation.x, 0.0, minf(1.0, delta * 10.0))

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
		var p: float = 1.0 - (_swing_timer / 0.26)
		var swing_ang: float = sin(p * PI) * 1.35
		(_rig["r_arm"] as Node3D).rotation.x = swing_ang
		_fpp_weapon_pivot.rotation.x = -swing_ang * 0.85
		_fpp_weapon_pivot.rotation.y = swing_ang * 0.45
	else:
		_fpp_weapon_pivot.rotation.x = lerpf(_fpp_weapon_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		_fpp_weapon_pivot.rotation.y = lerpf(_fpp_weapon_pivot.rotation.y, 0.0, minf(1.0, delta * 12.0))


func _step_chappal_anim(delta: float) -> void:
	_chappal_anim_t = minf(1.0, _chappal_anim_t + delta / 0.62)
	var bend: float = sin(_chappal_anim_t * PI)
	(_rig["torso"] as Node3D).rotation.x = -0.44 * bend
	(_rig["r_leg"] as Node3D).rotation.x = (1.35 if is_seated else 0.0) + 0.82 * bend
	(_rig["r_arm"] as Node3D).rotation.x = 1.18 * bend

	var base_head_y: float = 1.18 if is_seated else 1.56
	_head_pivot.position.y = lerpf(base_head_y, base_head_y - 0.34, bend)
	_head_pivot.rotation.x = _pitch - 0.38 * bend
	_fpp_weapon_pivot.position = Vector3(0.36, -0.28 - 0.34 * bend, -0.52 + 0.10 * bend)

	if _chappal_anim_t >= 0.5 and not _chappal_swapped:
		_chappal_swapped = true
		if _chappal_anim_mode == "taking_off":
			active_weapon = "chappal"
			_sync_weapon_meshes()
			weapon_changed.emit(active_weapon)
			SfxSynth.play_throw(get_parent())
			action_feedback.emit("Chappal in Hand! Press [C] to Wear Back")
		else:
			active_weapon = _after_chappal_weapon
			_sync_weapon_meshes()
			weapon_changed.emit(active_weapon)
			SfxSynth.play_throw(get_parent())
			action_feedback.emit("Chappal Worn Back on Foot!")

	if _chappal_anim_t >= 1.0:
		_chappal_anim_mode = ""
		(_rig["torso"] as Node3D).rotation.x = 0.0
		(_rig["r_arm"] as Node3D).rotation.x = 0.0
		(_rig["r_leg"] as Node3D).rotation.x = 1.35 if is_seated else 0.0
		_head_pivot.position.y = base_head_y
		_head_pivot.rotation.x = _pitch
		_fpp_weapon_pivot.position = Vector3(0.36, -0.28, -0.52)


func trigger_attack() -> void:
	if _swing_timer > 0.0 or ui_blocked:
		return
	_swing_timer = 0.26
	var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()
	var hit_any := false

	for node in get_tree().get_nodes_in_group("street_fighters"):
		if node is Node3D and is_instance_valid(node):
			var fighter := node as Node3D
			var to_f: Vector3 = fighter.global_position - global_position
			to_f.y = 0.0
			if to_f.length() <= 3.0 and (to_f.length() < 0.6 or forward.dot(to_f.normalized()) > 0.25):
				if fighter.has_method("on_beaten_by_player"):
					fighter.on_beaten_by_player(forward, active_weapon)
					hit_any = true

	if hit_any:
		if active_weapon == "cricket_bat":
			SfxSynth.play_bat_hit(get_parent())
			action_feedback.emit("Sixer! (Cricket Bat)")
		elif active_weapon == "chappal":
			SfxSynth.play_chappal_slap(get_parent())
			action_feedback.emit("Phat! (Foot Chappal)")
		else:
			SfxSynth.play_hit(get_parent())
			action_feedback.emit("Dhishum! (Fist)")
	else:
		SfxSynth.play_throw(get_parent())


func trigger_interact() -> void:
	if ui_blocked or _nearest_interactable == null or not is_instance_valid(_nearest_interactable):
		return
	interact_pressed_with_target.emit(_nearest_interactable)


func _update_nearest_interactable() -> void:
	var best: Node3D = null
	var best_d := 3.6
	for node in get_tree().get_nodes_in_group("story_interactable"):
		if node is Node3D and is_instance_valid(node):
			var n := node as Node3D
			var d := Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()
			if d < best_d:
				best_d = d
				best = n
	if best != _nearest_interactable:
		_nearest_interactable = best
		if _nearest_interactable != null:
			var label_str: String = String(_nearest_interactable.get("prompt_label"))
			nearby_prompt_changed.emit(label_str)
		else:
			nearby_prompt_changed.emit("")
