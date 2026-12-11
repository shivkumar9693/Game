extends Node
## Executes weapon attacks, item usage, slot switching, and ground loot pickups.

signal nearby_bhaiya_changed(bhaiya: Node2D)
signal talk_to_bhaiya_requested(bhaiya: Node2D)

const ItemDB := preload("res://scripts/items/item_database.gd")
const SfxSynth := preload("res://scripts/audio/sfx_synth.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")
const DamageNumScript := preload("res://scripts/combat/damage_number.gd")
const LootPickupScript := preload("res://scripts/items/loot_pickup.gd")
const HitEffectScript := preload("res://scripts/combat/hit_effect.gd")

const PICKUP_RADIUS: float = 72.0
const BHAIYA_RADIUS: float = 135.0

var _cooldown_timer: float = 0.0
var _nearest_pickup: Area2D = null
var _nearest_bhaiya: Node2D = null

@onready var _player: CharacterBody2D = get_parent()
@onready var _input: Node = get_parent().get_node("PlayerInput")
@onready var _inventory: Node = get_parent().get_node("PlayerInventory")
@onready var _visual: Node2D = get_parent().get_node("Visual")


func _ready() -> void:
	_input.attack_requested.connect(_on_attack_requested)
	_input.pickup_requested.connect(_on_pickup_requested)
	_inventory.inventory_changed.connect(_on_inventory_changed)
	_sync_visual_item()


func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	_update_nearest_pickup()
	_update_nearest_bhaiya()


func _unhandled_input(event: InputEvent) -> void:
	if _input.ui_blocked:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_1:
				_inventory.select_slot(0)
			elif k.keycode == KEY_2:
				_inventory.select_slot(1)
			elif k.keycode == KEY_3:
				_inventory.select_slot(2)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_inventory.cycle_slot(-1)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_inventory.cycle_slot(1)


func _update_nearest_pickup() -> void:
	var closest: Area2D = null
	var best_dist: float = PICKUP_RADIUS
	for node in get_tree().get_nodes_in_group("loot_pickups"):
		if node is Area2D and is_instance_valid(node):
			var area := node as Area2D
			var d: float = area.global_position.distance_to(_player.global_position)
			if d <= best_dist:
				best_dist = d
				closest = area

	if _nearest_pickup != null and is_instance_valid(_nearest_pickup) and _nearest_pickup != closest:
		if _nearest_pickup.has_method("set_highlighted"):
			_nearest_pickup.set_highlighted(false)

	_nearest_pickup = closest
	if _nearest_pickup != null and _nearest_pickup.has_method("set_highlighted"):
		_nearest_pickup.set_highlighted(true)


func _update_nearest_bhaiya() -> void:
	var closest: Node2D = null
	var best_dist: float = BHAIYA_RADIUS
	for node in get_tree().get_nodes_in_group("stall_bhaiyas"):
		if node is Node2D and is_instance_valid(node):
			var npc := node as Node2D
			var d: float = npc.global_position.distance_to(_player.global_position)
			if d <= best_dist:
				best_dist = d
				closest = npc

	if _nearest_bhaiya != closest:
		if _nearest_bhaiya != null and is_instance_valid(_nearest_bhaiya) and _nearest_bhaiya.has_method("set_near_player"):
			_nearest_bhaiya.set_near_player(false)
		_nearest_bhaiya = closest
		if _nearest_bhaiya != null and _nearest_bhaiya.has_method("set_near_player"):
			_nearest_bhaiya.set_near_player(true)
		nearby_bhaiya_changed.emit(_nearest_bhaiya)


func request_talk_if_near() -> void:
	if _nearest_bhaiya != null and is_instance_valid(_nearest_bhaiya):
		talk_to_bhaiya_requested.emit(_nearest_bhaiya)


func _on_pickup_requested() -> void:
	if _nearest_pickup == null or not is_instance_valid(_nearest_pickup):
		if _nearest_bhaiya != null and is_instance_valid(_nearest_bhaiya):
			talk_to_bhaiya_requested.emit(_nearest_bhaiya)
			return
		_player.action_feedback.emit("Nothing nearby to pick up")
		return

	var item_id: String = String(_nearest_pickup.get("item_id"))
	var amount: int = int(_nearest_pickup.get("amount"))
	var drop_pos: Vector2 = _nearest_pickup.global_position
	var res: Dictionary = _inventory.pickup_item(item_id, amount)
	if not bool(res.get("picked", false)):
		return

	var def: Dictionary = ItemDB.get_item(item_id)
	_player.action_feedback.emit("Picked up: %s" % String(def.get("name", item_id)))
	_nearest_pickup.queue_free()
	_nearest_pickup = null

	# If all 3 slots were full, drop the swapped item on the ground
	var swapped_id: String = String(res.get("swapped_id", ""))
	if swapped_id != "":
		var dropped := LootPickupScript.new()
		dropped.position = drop_pos
		_player.get_parent().add_child(dropped)
		dropped.setup(swapped_id, int(res.get("swapped_count", 1)))


func _on_attack_requested() -> void:
	if _cooldown_timer > 0.0:
		return

	var item_def: Dictionary = _inventory.get_active_item_def()
	if item_def.is_empty():
		_player.action_feedback.emit("Empty slot!")
		return

	var item_id: String = String(item_def.get("id", ""))
	var category: String = String(item_def.get("category", ""))
	var cd: float = float(item_def.get("cooldown", 0.45))

	match category:
		"melee":
			_use_melee(item_def)
			_cooldown_timer = cd
		"ranged":
			if _inventory.consume_stone():
				_spawn_projectile("stone", item_def)
				SfxSynth.play_gulel_shot(_player.get_parent())
				_cooldown_timer = cd
			else:
				_player.action_feedback.emit("No stones! Pick up Stones")
		"thrown":
			_spawn_projectile(item_id, item_def)
			SfxSynth.play_throw(_player.get_parent())
			_cooldown_timer = cd
		"grenade", "smoke_slow":
			_spawn_projectile(item_id, item_def)
			SfxSynth.play_throw(_player.get_parent())
			_inventory.consume_active_item()
			_cooldown_timer = cd
		"heal":
			if _player.health >= _player.max_health:
				_player.action_feedback.emit("Already at 100 HP!")
				return
			var heal_amt: int = int(item_def.get("heal_amount", 25))
			_player.heal(heal_amt)
			_inventory.consume_active_item()
			SfxSynth.play_heal(_player.get_parent())
			_spawn_hit_effect(_player.global_position, "heal_chai", 0.0)
			_spawn_popup(_player.global_position, "+%d HP" % heal_amt, Color(0.24, 0.90, 0.46, 1.0))
			_player.action_feedback.emit("Chai! +%d HP" % heal_amt)
			_cooldown_timer = cd


func _use_melee(item_def: Dictionary) -> void:
	var dmg: int = int(item_def.get("damage", 30))
	var reach: float = float(item_def.get("range", 86.0)) + 20.0
	var half_arc: float = deg_to_rad(float(item_def.get("arc_deg", 115.0)) * 0.5)
	var aim: Vector2 = (_input.aim_direction as Vector2).normalized()
	var weapon_id: String = String(item_def.get("id", "cricket_bat"))

	_spawn_hit_effect(_player.global_position, "bat_swing", aim.angle())

	var hit_any: bool = false
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Node2D and is_instance_valid(node) and node != _player:
			var target := node as Node2D
			var to_target: Vector2 = target.global_position - _player.global_position
			var dist: float = to_target.length()
			if dist <= reach:
				var ang: float = absf(aim.angle_to(to_target.normalized())) if dist > 1.0 else 0.0
				if ang <= half_arc:
					if target.has_method("take_damage"):
						target.take_damage(dmg, weapon_id, _player)
						if target.has_method("apply_knockback"):
							target.apply_knockback(to_target.normalized() * 340.0)
						_spawn_hit_effect(target.global_position, "bat_hit", aim.angle())
						_spawn_popup(target.global_position, "-%d" % dmg, Color(1.0, 0.92, 0.28, 1.0))
						hit_any = true

	if hit_any:
		SfxSynth.play_bat_hit(_player.get_parent())
		if _player.has_method("add_screen_shake"):
			_player.add_screen_shake(6.5)
	else:
		SfxSynth.play_throw(_player.get_parent())


func _spawn_projectile(proj_kind: String, item_def: Dictionary) -> void:
	var proj := ProjectileScript.new()
	_player.get_parent().add_child(proj)
	var aim: Vector2 = (_input.aim_direction as Vector2).normalized()
	proj.setup({
		"kind": proj_kind,
		"origin": _player.global_position + aim * 20.0,
		"direction": aim,
		"speed": float(item_def.get("projectile_speed", 460.0)),
		"range": float(item_def.get("range", item_def.get("throw_distance", 320.0))),
		"damage": int(item_def.get("damage", 12)),
		"self_damage": int(item_def.get("self_damage", 0)),
		"fuse_time": float(item_def.get("fuse_time", 1.35)),
		"blast_radius": float(item_def.get("blast_radius", item_def.get("cloud_radius", 175.0))),
		"slow_factor": float(item_def.get("slow_factor", 0.45)),
		"cloud_duration": float(item_def.get("cloud_duration", 5.0)),
		"shooter": _player,
	})


func _spawn_popup(pos: Vector2, text_str: String, col: Color) -> void:
	var dn := DamageNumScript.new()
	_player.get_parent().add_child(dn)
	dn.setup(pos, text_str, col)


func _spawn_hit_effect(pos: Vector2, effect_type: String, angle: float) -> void:
	var fx := HitEffectScript.new()
	_player.get_parent().add_child(fx)
	fx.setup(pos, effect_type, angle)


func _on_inventory_changed(_slots: Array, _active_slot: int, _stones: int) -> void:
	_sync_visual_item()


func _sync_visual_item() -> void:
	if _visual != null and _visual.has_method("set_held_item"):
		var slot_data: Dictionary = _inventory.get_active_slot_data()
		_visual.set_held_item(String(slot_data.get("id", "")))
