extends RefCounted
## Builds both the Fancy UPSC PG Room (AC, TV with Cartoon, Bed, Attached Bath) and Dirty Budget PG Room.

const Props3D := preload("res://scripts/story3d/props_3d.gd")
const InteractableScript := preload("res://scripts/story3d/interactable_3d.gd")

const FANCY_ORIGIN := Vector3(125.0, 0.0, -125.0)
const DIRTY_ORIGIN := Vector3(175.0, 0.0, -125.0)


static func build_fancy_room(parent: Node3D) -> Dictionary:
	var o := FANCY_ORIGIN
	var root := Node3D.new()
	parent.add_child(root)

	# Polished wooden/tile floor, clean pastel cream walls, ceiling, window
	Props3D.add_box(root, o + Vector3(0.0, -0.2, 0.0), Vector3(9.0, 0.4, 8.6), Color(0.76, 0.66, 0.52), true)
	Props3D.add_box(root, o + Vector3(0.0, 3.5, 0.0), Vector3(9.0, 0.2, 8.6), Color(0.96, 0.95, 0.92), false)
	Props3D.add_box(root, o + Vector3(0.0, 1.65, -4.3), Vector3(9.0, 3.3, 0.2), Color(0.96, 0.93, 0.86), true)
	Props3D.add_box(root, o + Vector3(0.0, 1.65, 4.3), Vector3(9.0, 3.3, 0.2), Color(0.96, 0.93, 0.86), true)
	Props3D.add_box(root, o + Vector3(-4.5, 1.65, 0.0), Vector3(0.2, 3.3, 8.6), Color(0.93, 0.90, 0.82), true)
	Props3D.add_box(root, o + Vector3(4.5, 1.65, 0.0), Vector3(0.2, 3.3, 8.6), Color(0.93, 0.90, 0.82), true)
	# Window with curtains on left wall
	Props3D.add_box(root, o + Vector3(-4.36, 1.85, -0.6), Vector3(0.08, 1.25, 1.8), Color(0.56, 0.82, 0.96), false)

	# Ceiling Light + Spinning Fan
	Props3D.add_sphere(root, o + Vector3(-0.8, 3.25, 0.0), 0.16, Color(1.0, 0.96, 0.82), Vector3.ONE, 2.0)
	var fan := Node3D.new()
	fan.position = o + Vector3(-0.8, 3.12, 0.0)
	Props3D.add_box(fan, Vector3.ZERO, Vector3(1.5, 0.04, 0.14), Color(0.90, 0.90, 0.92), false)
	Props3D.add_box(fan, Vector3.ZERO, Vector3(0.14, 0.04, 1.5), Color(0.90, 0.90, 0.92), false)
	root.add_child(fan)

	# Clean Wooden Bed + Blue Bedsheet + Pillow (Facing TV on -Z wall!)
	Props3D.add_box(root, o + Vector3(-2.2, 0.26, 1.4), Vector3(1.85, 0.42, 2.3), Color(0.45, 0.26, 0.14), true)
	Props3D.add_box(root, o + Vector3(-2.2, 0.54, 1.4), Vector3(1.72, 0.14, 2.15), Color(0.16, 0.48, 0.78), false)
	Props3D.add_box(root, o + Vector3(-2.2, 0.66, 2.15), Vector3(0.95, 0.12, 0.46), Color(0.98, 0.97, 0.94), false)
	var bed_inter := InteractableScript.new()
	root.add_child(bed_inter)
	bed_inter.setup(o + Vector3(-1.0, 0.0, 1.4), "Press [E] Lay on Bed", "fancy_bed", {}, "BED [E]", 4.2)

	# Bedside Nightstand + 3D TV/AC Remote Control
	Props3D.add_box(root, o + Vector3(-1.05, 0.24, 2.15), Vector3(0.46, 0.48, 0.46), Color(0.42, 0.25, 0.14), true)
	Props3D.add_box(root, o + Vector3(-1.05, 0.50, 2.15), Vector3(0.08, 0.03, 0.20), Color(0.14, 0.15, 0.18), false)
	Props3D.add_sphere(root, o + Vector3(-1.05, 0.52, 2.08), 0.015, Color(0.90, 0.20, 0.16))
	var rem_inter := InteractableScript.new()
	root.add_child(rem_inter)
	rem_inter.setup(o + Vector3(-1.05, 0.0, 2.15), "Press [E] Use TV & AC Remote (or click Remote UI)", "fancy_remote", {}, "REMOTE [E]", 3.8)

	# Study Table + Laptop + Chair + Almirah
	Props3D.add_box(root, o + Vector3(0.4, 0.44, -3.4), Vector3(1.6, 0.88, 0.8), Color(0.48, 0.30, 0.16), true)
	Props3D.add_box(root, o + Vector3(0.4, 0.93, -3.4), Vector3(0.48, 0.04, 0.34), Color(0.18, 0.20, 0.24), false)
	Props3D.add_box(root, o + Vector3(0.8, 1.15, 2.9), Vector3(1.1, 2.3, 0.8), Color(0.24, 0.38, 0.48), true)

	# Wall-mounted Smart TV on -Z wall (controlled via Remote!)
	Props3D.add_box(root, o + Vector3(-2.2, 1.82, -4.12), Vector3(2.2, 1.28, 0.10), Color(0.08, 0.09, 0.11), false)
	var tv_screen := Props3D.add_box(root, o + Vector3(-2.2, 1.82, -4.05), Vector3(2.04, 1.12, 0.03), Color(0.05, 0.06, 0.08), false)
	var tv_cartoon_lbl := Label3D.new()
	tv_cartoon_lbl.text = "TV OFF"
	tv_cartoon_lbl.position = o + Vector3(-2.2, 1.82, -4.00)
	tv_cartoon_lbl.font_size = 28
	tv_cartoon_lbl.pixel_size = 0.0055
	tv_cartoon_lbl.modulate = Color(0.55, 0.60, 0.68)
	root.add_child(tv_cartoon_lbl)

	# Split AC Unit above TV with LED & Cool Breeze strips (controlled via Remote!)
	Props3D.add_box(root, o + Vector3(-2.2, 2.86, -4.02), Vector3(1.65, 0.42, 0.36), Color(0.95, 0.96, 0.98), false)
	var ac_led := Props3D.add_sphere(root, o + Vector3(-1.52, 2.84, -3.82), 0.035, Color(0.35, 0.35, 0.38), Vector3.ONE, 0.0)
	var ac_breeze := Props3D.add_box(root, o + Vector3(-2.2, 2.52, -3.72), Vector3(1.35, 0.25, 0.35), Color(0.55, 0.88, 1.0, 0.28), false)
	ac_breeze.visible = false

	# Attached Clean Tiled Washroom Partition (+X side) + Shower Head + Water Droplets + Sink
	Props3D.add_box(root, o + Vector3(1.9, 1.45, -0.4), Vector3(0.16, 2.9, 4.4), Color(0.84, 0.91, 0.94), true)
	Props3D.add_box(root, o + Vector3(3.2, 0.02, -0.6), Vector3(2.4, 0.04, 4.0), Color(0.76, 0.88, 0.92), false)
	# Shower & Sink
	Props3D.add_cylinder(root, o + Vector3(3.8, 2.35, -1.6), 0.16, 0.08, Color(0.82, 0.84, 0.88), false)
	Props3D.add_box(root, o + Vector3(4.1, 0.92, 0.6), Vector3(0.55, 0.22, 0.72), Color(0.96, 0.97, 0.99), false)
	var shower_fx := _build_shower_fx(root, o + Vector3(3.8, 1.35, -1.6))
	var bath_inter := InteractableScript.new()
	root.add_child(bath_inter)
	bath_inter.setup(o + Vector3(3.2, 0.0, -1.4), "Press [E] Take Bath in Attached Washroom", "fancy_bath", {}, "SHOWER [E]", 3.8)

	# Room Exit Door on +Z wall
	Props3D.add_box(root, o + Vector3(0.0, 1.15, 4.16), Vector3(1.25, 2.3, 0.10), Color(0.36, 0.20, 0.12), false)
	var exit_inter := InteractableScript.new()
	root.add_child(exit_inter)
	exit_inter.setup(o + Vector3(0.0, 0.0, 3.4), "Press [E] Open Door & Step Outside", "pg_room_exit", {}, "EXIT [E]", 3.8)

	return {
		"fan": fan,
		"tv_screen": tv_screen,
		"tv_label": tv_cartoon_lbl,
		"ac_led": ac_led,
		"ac_breeze": ac_breeze,
		"shower_fx": shower_fx,
	}


static func build_dirty_room(parent: Node3D) -> Dictionary:
	var o := DIRTY_ORIGIN
	var root := Node3D.new()
	parent.add_child(root)

	# Dingy dusty floor + stained peeling damp walls + dim bulb (NO AC, NO TV!)
	Props3D.add_box(root, o + Vector3(0.0, -0.2, 0.0), Vector3(6.6, 0.4, 6.4), Color(0.46, 0.43, 0.38), true)
	Props3D.add_box(root, o + Vector3(0.0, 3.2, 0.0), Vector3(6.6, 0.2, 6.4), Color(0.58, 0.56, 0.50), false)
	Props3D.add_box(root, o + Vector3(0.0, 1.5, -3.2), Vector3(6.6, 3.0, 0.2), Color(0.68, 0.64, 0.52), true)
	Props3D.add_box(root, o + Vector3(0.0, 1.5, 3.2), Vector3(6.6, 3.0, 0.2), Color(0.68, 0.64, 0.52), true)
	Props3D.add_box(root, o + Vector3(-3.3, 1.5, 0.0), Vector3(0.2, 3.0, 6.4), Color(0.64, 0.60, 0.48), true)
	Props3D.add_box(root, o + Vector3(3.3, 1.5, 0.0), Vector3(0.2, 3.0, 6.4), Color(0.64, 0.60, 0.48), true)

	# Damp water stains & cracks on walls + dusty floor trash
	Props3D.add_box(root, o + Vector3(-1.4, 1.1, -3.07), Vector3(1.6, 1.3, 0.04), Color(0.44, 0.39, 0.28), false)
	Props3D.add_box(root, o + Vector3(0.8, 0.7, -3.07), Vector3(1.1, 0.9, 0.04), Color(0.38, 0.42, 0.30), false)
	Props3D.add_box(root, o + Vector3(-3.17, 1.3, 0.5), Vector3(0.04, 1.5, 1.8), Color(0.42, 0.36, 0.26), false)
	Props3D.add_box(root, o + Vector3(0.2, 0.03, 0.4), Vector3(0.32, 0.06, 0.25), Color(0.75, 0.70, 0.55), false, 0.4)
	Props3D.add_box(root, o + Vector3(-0.4, 0.03, -0.6), Vector3(0.24, 0.05, 0.28), Color(0.55, 0.28, 0.22), false, -0.3)

	# Dim yellow hanging bulb
	Props3D.add_sphere(root, o + Vector3(0.0, 2.85, 0.0), 0.12, Color(0.95, 0.80, 0.36), Vector3.ONE, 1.1)

	# Old creaky cot Bed + faded wrinkled sheet
	Props3D.add_box(root, o + Vector3(-1.6, 0.24, 0.8), Vector3(1.55, 0.36, 2.1), Color(0.34, 0.24, 0.16), true)
	Props3D.add_box(root, o + Vector3(-1.6, 0.46, 0.8), Vector3(1.45, 0.10, 1.98), Color(0.62, 0.56, 0.42), false)
	Props3D.add_box(root, o + Vector3(-1.6, 0.55, 1.55), Vector3(0.75, 0.10, 0.38), Color(0.78, 0.72, 0.58), false)
	var bed_inter := InteractableScript.new()
	root.add_child(bed_inter)
	bed_inter.setup(o + Vector3(-0.5, 0.0, 0.8), "Press [E] Lay on Old Bed", "dirty_bed", {}, "BED [E]", 3.8)

	# Dirty Cramped Bathroom Corner (+X side) + Bucket + Shower Tap
	Props3D.add_box(root, o + Vector3(1.1, 1.35, -0.9), Vector3(0.16, 2.7, 2.6), Color(0.54, 0.56, 0.44), true)
	Props3D.add_box(root, o + Vector3(2.15, 0.02, -1.2), Vector3(1.9, 0.04, 2.4), Color(0.42, 0.46, 0.38), false)
	Props3D.add_cylinder(root, o + Vector3(2.4, 0.22, -0.8), 0.22, 0.42, Color(0.82, 0.24, 0.18), false)
	Props3D.add_cylinder(root, o + Vector3(2.6, 2.15, -1.8), 0.12, 0.08, Color(0.45, 0.42, 0.38), false)
	var shower_fx := _build_shower_fx(root, o + Vector3(2.6, 1.25, -1.8))
	var bath_inter := InteractableScript.new()
	root.add_child(bath_inter)
	bath_inter.setup(o + Vector3(2.1, 0.0, -1.4), "Press [E] Take Bath in Bathroom", "dirty_bath", {}, "BATH [E]", 3.8)

	# Exit Door on +Z wall
	Props3D.add_box(root, o + Vector3(0.0, 1.15, 3.06), Vector3(1.2, 2.3, 0.10), Color(0.32, 0.22, 0.14), false)
	var exit_inter := InteractableScript.new()
	root.add_child(exit_inter)
	exit_inter.setup(o + Vector3(0.0, 0.0, 2.4), "Press [E] Step Outside to City", "pg_room_exit", {}, "EXIT [E]", 3.8)

	return {
		"shower_fx": shower_fx,
	}


static func _build_shower_fx(parent: Node3D, center: Vector3) -> Node3D:
	var fx := Node3D.new()
	fx.position = center
	fx.visible = false
	parent.add_child(fx)
	for dx: float in [-0.14, 0.0, 0.14]:
		for dz: float in [-0.12, 0.12]:
			Props3D.add_cylinder(fx, Vector3(dx, 0.0, dz), 0.014, 1.55, Color(0.45, 0.82, 0.98, 0.72), false)
	return fx
