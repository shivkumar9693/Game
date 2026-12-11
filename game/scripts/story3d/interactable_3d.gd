extends Node3D
## Reusable 3D interactable marker with compact distance-culled Label3D overhead.

var prompt_label: String = "Interact [E]"
var interact_type: String = ""
var payload: Dictionary = {}
var _lbl: Label3D = null
var _max_vis_dist: float = 10.0


func setup(pos: Vector3, prompt_txt: String, type_id: String, data: Dictionary = {}, overhead_title: String = "", max_dist: float = 10.0) -> void:
	position = pos
	prompt_label = prompt_txt
	interact_type = type_id
	payload = data
	_max_vis_dist = max_dist
	add_to_group("story_interactable")

	if overhead_title != "":
		_lbl = Label3D.new()
		_lbl.text = overhead_title
		_lbl.position = Vector3(0.0, 1.78, 0.0)
		_lbl.font_size = 24
		_lbl.pixel_size = 0.0052
		_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_lbl.modulate = Color(1.0, 0.96, 0.80)
		_lbl.outline_size = 6
		add_child(_lbl)


func _process(_delta: float) -> void:
	if _lbl == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d: float = global_position.distance_to(cam.global_position)
	_lbl.visible = d <= _max_vis_dist and d >= 0.7
