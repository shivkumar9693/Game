extends RefCounted
## Realistic 3D Indian buildings, railway coaches, street props, and articulated human rigs.


static func make_mat(col: Color, rough: float = 0.85, metallic: float = 0.0, emission_strength: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_strength > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission_strength
	return m


static func add_box(parent: Node3D, pos: Vector3, size_v: Vector3, col: Color, with_col: bool = true, rot_y: float = 0.0, rough: float = 0.85, metallic: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_v
	mi.mesh = box
	mi.material_override = make_mat(col, rough, metallic)
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)

	if with_col:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size_v
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi


static func add_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, col: Color, with_col: bool = false, rot_z: float = 0.0, rot_x: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = make_mat(col)
	mi.position = pos
	mi.rotation.z = rot_z
	mi.rotation.x = rot_x
	parent.add_child(mi)
	if with_col:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi


static func add_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, col: Color, rot_x: float = 0.0, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 16
	cap.rings = 6
	mi.mesh = cap
	mi.material_override = make_mat(col, 0.88)
	mi.position = pos
	mi.rotation.x = rot_x
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


static func add_tapered_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, col: Color, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = 20
	mi.mesh = cyl
	mi.material_override = make_mat(col, 0.88)
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


static func add_sphere(parent: Node3D, pos: Vector3, radius: float, col: Color, scale_v: Vector3 = Vector3.ONE, emission: float = 0.0, rough: float = 0.86) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 18
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = make_mat(col, rough, 0.0, emission)
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


static func add_indian_house(parent: Node3D, pos: Vector3, size_xz: Vector2, height: float, wall_col: Color, with_tank: bool = true) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Concrete plinth & building body
	add_box(root, Vector3(0.0, 0.2, 0.0), Vector3(size_xz.x + 0.3, 0.4, size_xz.y + 0.3), wall_col.darkened(0.28), false)
	add_box(root, Vector3(0.0, height * 0.5, 0.0), Vector3(size_xz.x, height, size_xz.y), wall_col, true)
	# Parapet wall + terracotta coping
	add_box(root, Vector3(0.0, height + 0.38, 0.0), Vector3(size_xz.x + 0.25, 0.75, size_xz.y + 0.25), wall_col.darkened(0.14), false)
	add_box(root, Vector3(0.0, height + 0.78, 0.0), Vector3(size_xz.x + 0.30, 0.12, size_xz.y + 0.30), Color(0.58, 0.32, 0.22), false)
	# Rooftop mumty room & Dish TV
	add_box(root, Vector3(-size_xz.x * 0.24, height + 1.25, -size_xz.y * 0.24), Vector3(2.4, 2.3, 2.4), wall_col.darkened(0.08), false)
	add_cylinder(root, Vector3(size_xz.x * 0.32, height + 1.0, size_xz.y * 0.35), 0.38, 0.12, Color(0.88, 0.89, 0.91), false, 0.5, 0.4)
	# Front teak door, chajja overhang, and barred windows
	add_box(root, Vector3(0.0, 1.15, size_xz.y * 0.5 + 0.04), Vector3(1.25, 2.3, 0.08), Color(0.32, 0.19, 0.11), false)
	add_box(root, Vector3(0.0, 2.42, size_xz.y * 0.5 + 0.28), Vector3(1.6, 0.14, 0.55), Color(0.66, 0.64, 0.60), false)
	for wx: float in [-size_xz.x * 0.28, size_xz.x * 0.28]:
		add_box(root, Vector3(wx, 2.0, size_xz.y * 0.5 + 0.04), Vector3(1.3, 1.05, 0.08), Color(0.16, 0.22, 0.28), false)
		add_box(root, Vector3(wx, 2.62, size_xz.y * 0.5 + 0.24), Vector3(1.5, 0.12, 0.45), Color(0.66, 0.64, 0.60), false)
	if with_tank:
		add_box(root, Vector3(size_xz.x * 0.22, height + 0.55, size_xz.y * 0.15), Vector3(1.4, 0.4, 1.4), Color(0.55, 0.32, 0.24), false)
		add_cylinder(root, Vector3(size_xz.x * 0.22, height + 1.35, size_xz.y * 0.15), 0.65, 1.3, Color(0.08, 0.45, 0.78), false)


static func add_tree(parent: Node3D, pos: Vector3, scale_f: float = 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 1.6 * scale_f, 0.0), 0.24 * scale_f, 3.2 * scale_f, Color(0.34, 0.23, 0.15), true)
	add_cylinder(root, Vector3(0.0, 0.75 * scale_f, 0.0), 0.27 * scale_f, 0.5 * scale_f, Color(0.92, 0.90, 0.86), false)
	add_cylinder(root, Vector3(0.0, 0.30 * scale_f, 0.0), 0.27 * scale_f, 0.45 * scale_f, Color(0.74, 0.28, 0.18), false)
	var leaves: Array[Vector4] = [
		Vector4(0.0, 3.8, 0.0, 1.75),
		Vector4(-1.05, 3.35, 0.65, 1.3),
		Vector4(1.05, 3.45, -0.55, 1.3),
		Vector4(0.15, 4.4, 0.25, 1.25),
	]
	for lv: Vector4 in leaves:
		add_sphere(root, Vector3(lv.x, lv.y, lv.z) * scale_f, lv.w * scale_f, Color(0.20, 0.48, 0.19), Vector3(1.05, 0.82, 1.05))


static func add_street_lamp(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 2.5, 0.0), 0.08, 5.0, Color(0.22, 0.24, 0.28), true)
	add_box(root, Vector3(0.45, 4.95, 0.0), Vector3(1.0, 0.1, 0.12), Color(0.22, 0.24, 0.28), false)
	add_sphere(root, Vector3(0.9, 4.86, 0.0), 0.18, Color(1.0, 0.88, 0.55), Vector3(1.0, 0.6, 1.0), 1.6)


static func add_auto_rickshaw(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	# Wheels
	add_cylinder(root, Vector3(0.0, 0.28, 0.92), 0.28, 0.18, Color(0.12, 0.12, 0.14), false, PI * 0.5)
	add_cylinder(root, Vector3(-0.66, 0.28, -0.78), 0.28, 0.18, Color(0.12, 0.12, 0.14), false, PI * 0.5)
	add_cylinder(root, Vector3(0.66, 0.28, -0.78), 0.28, 0.18, Color(0.12, 0.12, 0.14), false, PI * 0.5)
	# Green body, yellow cowl, black rexine canopy
	add_box(root, Vector3(0.0, 0.66, -0.05), Vector3(1.36, 0.62, 2.25), Color(0.09, 0.46, 0.22), true)
	add_box(root, Vector3(0.0, 0.52, 0.95), Vector3(1.20, 0.42, 0.58), Color(0.96, 0.74, 0.10), false)
	add_box(root, Vector3(0.0, 1.44, -0.15), Vector3(1.32, 0.92, 1.75), Color(0.14, 0.15, 0.17), false)
	add_box(root, Vector3(0.0, 1.28, 0.74), Vector3(1.12, 0.54, 0.06), Color(0.60, 0.80, 0.90), false)


static func add_bazaar_stall(parent: Node3D, pos: Vector3, awning_col: Color, rot_y: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(3.2, 1.04, 1.4), Color(0.46, 0.30, 0.18), true)
	# Jute bori sacks beside counter
	add_cylinder(root, Vector3(-1.9, 0.38, 0.25), 0.32, 0.76, Color(0.62, 0.50, 0.34), true)
	add_cylinder(root, Vector3(-1.45, 0.32, 0.52), 0.28, 0.64, Color(0.58, 0.46, 0.31), false)
	# Sabzi crates
	add_box(root, Vector3(-0.9, 1.15, 0.28), Vector3(0.68, 0.26, 0.56), Color(0.84, 0.22, 0.16), false)
	add_box(root, Vector3(0.0, 1.15, 0.28), Vector3(0.68, 0.26, 0.56), Color(0.22, 0.56, 0.22), false)
	add_box(root, Vector3(0.9, 1.15, 0.28), Vector3(0.68, 0.26, 0.56), Color(0.94, 0.62, 0.16), false)
	for px: float in [-1.5, 1.5]:
		for pz: float in [-0.65, 0.65]:
			add_cylinder(root, Vector3(px, 1.35, pz), 0.05, 2.7, Color(0.55, 0.42, 0.24), false)
	add_box(root, Vector3(0.0, 2.66, 0.0), Vector3(3.5, 0.12, 1.9), awning_col, false)


static func add_railway_track(parent: Node3D, pos: Vector3, length_x: float) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Granite ballast bed
	add_box(root, Vector3(0.0, 0.05, 0.0), Vector3(length_x, 0.14, 3.6), Color(0.42, 0.39, 0.36), false)
	# Concrete sleepers
	var x_pos: float = -length_x * 0.5 + 0.6
	while x_pos < length_x * 0.5:
		add_box(root, Vector3(x_pos, 0.14, 0.0), Vector3(0.24, 0.10, 2.4), Color(0.32, 0.29, 0.26), false)
		x_pos += 0.9
	# Twin steel rails
	add_box(root, Vector3(0.0, 0.22, -0.78), Vector3(length_x, 0.10, 0.10), Color(0.72, 0.75, 0.80), false, 0.0, 0.35, 0.7)
	add_box(root, Vector3(0.0, 0.22, 0.78), Vector3(length_x, 0.10, 0.10), Color(0.72, 0.75, 0.80), false, 0.0, 0.35, 0.7)


static func add_indian_train(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# WAP-7 Red-and-Cream Electric Locomotive at front (-X)
	add_box(root, Vector3(-16.5, 1.85, 0.0), Vector3(11.5, 3.1, 3.1), Color(0.76, 0.14, 0.14), true)
	add_box(root, Vector3(-16.5, 2.0, 0.0), Vector3(11.55, 0.52, 3.14), Color(0.96, 0.93, 0.85), false)
	add_box(root, Vector3(-22.1, 1.85, 0.0), Vector3(0.4, 1.2, 2.4), Color(0.96, 0.76, 0.14), false)
	add_sphere(root, Vector3(-22.3, 2.4, 0.0), 0.26, Color(1.0, 0.94, 0.72), Vector3.ONE, 2.0)
	add_box(root, Vector3(-16.5, 3.65, 0.0), Vector3(1.8, 0.5, 1.4), Color(0.28, 0.30, 0.34), false)
	# Pantograph arms on loco roof
	add_box(root, Vector3(-15.5, 4.15, 0.0), Vector3(1.6, 0.08, 0.9), Color(0.68, 0.22, 0.16), false)

	# Blue ICF/LHB Sleeper Coaches (Coach S3 aligned around x = -4.0 so doorway at x = -4.0 + 0.0 faces platform!)
	for c_idx in range(2):
		var cx: float = -2.0 + float(c_idx) * 16.5
		if c_idx == 0:
			# Coach S3 with open boarding doorway at x = -4.0 (world x = 0.0 when train pos.x = 4.0)
			add_box(root, Vector3(cx, 0.45, 0.0), Vector3(15.6, 0.30, 3.08), Color(0.16, 0.18, 0.22), true)
			add_box(root, Vector3(cx, 3.22, 0.0), Vector3(15.6, 0.32, 3.08), Color(0.10, 0.32, 0.62), false)
			add_box(root, Vector3(cx, 1.85, -1.46), Vector3(15.6, 2.55, 0.16), Color(0.10, 0.32, 0.62), true)
			# Platform-facing side split around doorway at x = -4.0
			add_box(root, Vector3(-7.4, 1.85, 1.46), Vector3(4.8, 2.55, 0.16), Color(0.10, 0.32, 0.62), true)
			add_box(root, Vector3(1.4, 1.85, 1.46), Vector3(8.8, 2.55, 0.16), Color(0.10, 0.32, 0.62), true)
			add_box(root, Vector3(-4.0, 2.85, 1.46), Vector3(2.0, 0.60, 0.16), Color(0.10, 0.32, 0.62), false)
			# Dark interior cabin behind open doorway
			add_box(root, Vector3(-4.0, 1.65, 0.6), Vector3(2.6, 2.2, 1.2), Color(0.12, 0.14, 0.18), false)
			# Yellow boarding grab poles & steel footboard steps
			add_cylinder(root, Vector3(-4.95, 1.55, 1.56), 0.04, 2.0, Color(0.96, 0.78, 0.14), false)
			add_cylinder(root, Vector3(-3.05, 1.55, 1.56), 0.04, 2.0, Color(0.96, 0.78, 0.14), false)
			add_box(root, Vector3(-4.0, 0.22, 1.64), Vector3(1.9, 0.10, 0.32), Color(0.76, 0.78, 0.82), false)
			# Coach S3 Board next to doorway
			add_box(root, Vector3(-2.1, 2.35, 1.57), Vector3(0.95, 0.48, 0.06), Color(0.96, 0.78, 0.12), false)
			var s3_lbl := Label3D.new()
			s3_lbl.text = "S3\n12309"
			s3_lbl.position = Vector3(-2.1, 2.35, 1.62)
			s3_lbl.font_size = 30
			s3_lbl.pixel_size = 0.007
			s3_lbl.modulate = Color(0.08, 0.08, 0.10)
			root.add_child(s3_lbl)
			for wx: float in [-8.2, -6.2, -1.0, 1.2, 3.4, 5.2]:
				add_box(root, Vector3(wx, 2.05, 1.56), Vector3(1.30, 0.85, 0.06), Color(0.18, 0.24, 0.32), false)
		else:
			add_box(root, Vector3(cx, 1.85, 0.0), Vector3(15.6, 3.05, 3.08), Color(0.10, 0.32, 0.62), true)
			for wx: float in [-5.6, -3.4, -1.2, 1.2, 3.4, 5.6]:
				add_box(root, Vector3(cx + wx, 2.05, 1.56), Vector3(1.35, 0.85, 0.06), Color(0.18, 0.24, 0.32), false)
		add_box(root, Vector3(cx, 1.20, 1.54), Vector3(15.62, 0.22, 0.06), Color(0.90, 0.76, 0.20), false)
		# Coach wheels
		for bx: float in [-5.5, -4.2, 4.2, 5.5]:
			add_cylinder(root, Vector3(cx + bx, 0.42, 0.9), 0.42, 0.22, Color(0.16, 0.17, 0.19), false, 0.0, PI * 0.5)
			add_cylinder(root, Vector3(cx + bx, 0.42, -0.9), 0.42, 0.22, Color(0.16, 0.17, 0.19), false, 0.0, PI * 0.5)


static func build_chappal_mesh() -> Node3D:
	var n := Node3D.new()
	# Dark blue rubber outer sole + cream/white Hawaii footbed + blue V-strap & toe post
	add_capsule(n, Vector3(0.0, 0.0, -0.05), 0.056, 0.24, Color(0.10, 0.32, 0.62), PI * 0.5, Vector3(1.06, 1.0, 0.28))
	add_capsule(n, Vector3(0.0, 0.015, -0.05), 0.050, 0.22, Color(0.95, 0.94, 0.90), PI * 0.5, Vector3(0.98, 1.0, 0.20))
	# Toe post + V-straps
	add_cylinder(n, Vector3(0.0, 0.032, -0.105), 0.010, 0.026, Color(0.12, 0.38, 0.72), false)
	var l_strap := add_capsule(n, Vector3(-0.026, 0.034, -0.045), 0.011, 0.13, Color(0.12, 0.38, 0.72), PI * 0.5, Vector3(0.9, 1.0, 0.6))
	l_strap.rotation.y = -0.40
	var r_strap := add_capsule(n, Vector3(0.026, 0.034, -0.045), 0.011, 0.13, Color(0.12, 0.38, 0.72), PI * 0.5, Vector3(0.9, 1.0, 0.6))
	r_strap.rotation.y = 0.40
	return n


static func build_human_rig(shirt_col: Color, has_gamchha: bool = false, has_glasses: bool = false, grey_hair: bool = false) -> Dictionary:
	var root := Node3D.new()
	var skin := Color(0.76, 0.54, 0.39)
	var skin_sh := Color(0.62, 0.42, 0.29)
	var pants := Color(0.16, 0.19, 0.25)
	var hair_col := Color(0.68, 0.70, 0.74) if grey_hair else Color(0.10, 0.09, 0.09)

	# Soft unshaded translucent ground contact shadow
	var shadow := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.36
	scyl.bottom_radius = 0.36
	scyl.height = 0.01
	scyl.radial_segments = 24
	shadow.mesh = scyl
	shadow.material_override = make_mat(Color(0.02, 0.02, 0.04, 0.28), 1.0, 0.0, 0.0, true)
	shadow.position = Vector3(0.0, 0.015, 0.0)
	root.add_child(shadow)

	# Smooth organic pelvis & waist belt (zero boxes!)
	add_sphere(root, Vector3(0.0, 0.84, 0.0), 0.175, pants.darkened(0.06), Vector3(1.14, 0.65, 0.72))
	add_tapered_cyl(root, Vector3(0.0, 0.91, 0.0), 0.185, 0.190, 0.055, Color(0.18, 0.12, 0.08), Vector3(1.05, 1.0, 0.68))

	# Seamless thigh + knee + calf legs + Indian Hawaii Chappals!
	var l_leg := Node3D.new()
	l_leg.position = Vector3(-0.105, 0.82, 0.0)
	root.add_child(l_leg)
	add_capsule(l_leg, Vector3(0.0, -0.20, 0.0), 0.084, 0.42, pants)
	add_sphere(l_leg, Vector3(0.0, -0.38, -0.01), 0.074, pants)
	add_capsule(l_leg, Vector3(0.0, -0.54, 0.01), 0.070, 0.40, pants.darkened(0.06))
	add_capsule(l_leg, Vector3(0.0, -0.74, -0.04), 0.052, 0.19, skin_sh, PI * 0.5, Vector3(0.94, 1.0, 0.56))
	var l_foot_chappal := build_chappal_mesh()
	l_foot_chappal.position = Vector3(0.0, -0.775, 0.01)
	l_leg.add_child(l_foot_chappal)

	var r_leg := Node3D.new()
	r_leg.position = Vector3(0.105, 0.82, 0.0)
	root.add_child(r_leg)
	add_capsule(r_leg, Vector3(0.0, -0.20, 0.0), 0.084, 0.42, pants)
	add_sphere(r_leg, Vector3(0.0, -0.38, -0.01), 0.074, pants)
	add_capsule(r_leg, Vector3(0.0, -0.54, 0.01), 0.070, 0.40, pants.darkened(0.06))
	var r_barefoot := Node3D.new()
	r_barefoot.visible = false
	r_leg.add_child(r_barefoot)
	add_capsule(r_barefoot, Vector3(0.0, -0.745, -0.04), 0.052, 0.20, skin_sh, PI * 0.5, Vector3(0.95, 1.0, 0.58))
	add_sphere(r_barefoot, Vector3(0.0, -0.755, -0.14), 0.042, skin_sh, Vector3(1.1, 0.45, 0.85))
	var r_foot_chappal := Node3D.new()
	r_leg.add_child(r_foot_chappal)
	add_capsule(r_foot_chappal, Vector3(0.0, -0.74, -0.04), 0.052, 0.19, skin_sh, PI * 0.5, Vector3(0.94, 1.0, 0.56))
	var r_chappal_mesh := build_chappal_mesh()
	r_chappal_mesh.position = Vector3(0.0, -0.775, 0.01)
	r_foot_chappal.add_child(r_chappal_mesh)

	# Smooth anatomical tapered torso, rounded chest & shoulders (no square box!)
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 1.18, 0.0)
	root.add_child(torso)
	add_tapered_cyl(torso, Vector3(0.0, 0.0, 0.0), 0.215, 0.180, 0.56, shirt_col, Vector3(1.04, 1.0, 0.66))
	add_sphere(torso, Vector3(0.0, 0.24, 0.0), 0.185, shirt_col, Vector3(1.14, 0.36, 0.70))
	add_sphere(torso, Vector3(-0.205, 0.20, 0.0), 0.080, shirt_col)
	add_sphere(torso, Vector3(0.205, 0.20, 0.0), 0.080, shirt_col)
	add_tapered_cyl(torso, Vector3(0.0, 0.29, 0.0), 0.084, 0.102, 0.07, shirt_col.darkened(0.16), Vector3(1.0, 1.0, 0.92))
	if has_gamchha:
		add_capsule(torso, Vector3(0.14, 0.04, 0.0), 0.052, 0.54, Color(0.94, 0.42, 0.14), 0.0, Vector3(1.05, 1.0, 2.2))

	# Seamless arms with sleeves, elbow joint, natural bend, watch & smooth hands
	var l_arm_pivot := Node3D.new()
	l_arm_pivot.position = Vector3(-0.235, 1.38, 0.0)
	root.add_child(l_arm_pivot)
	add_capsule(l_arm_pivot, Vector3(0.0, -0.13, 0.0), 0.062, 0.28, shirt_col)
	add_sphere(l_arm_pivot, Vector3(0.0, -0.25, 0.0), 0.054, skin)
	var l_fore := Node3D.new()
	l_fore.position = Vector3(0.0, -0.25, 0.0)
	l_fore.rotation.x = 0.26
	l_arm_pivot.add_child(l_fore)
	add_capsule(l_fore, Vector3(0.0, -0.14, 0.0), 0.050, 0.28, skin)
	add_cylinder(l_fore, Vector3(0.0, -0.23, 0.0), 0.054, 0.030, Color(0.15, 0.16, 0.18), false)
	add_sphere(l_fore, Vector3(0.0, -0.28, -0.01), 0.052, skin_sh, Vector3(0.85, 1.1, 0.95))

	var r_arm_pivot := Node3D.new()
	r_arm_pivot.position = Vector3(0.235, 1.38, 0.0)
	root.add_child(r_arm_pivot)
	add_capsule(r_arm_pivot, Vector3(0.0, -0.13, 0.0), 0.062, 0.28, shirt_col)
	add_sphere(r_arm_pivot, Vector3(0.0, -0.25, 0.0), 0.056, skin)
	var r_fore := Node3D.new()
	r_fore.position = Vector3(0.0, -0.25, 0.0)
	r_fore.rotation.x = 0.26
	r_arm_pivot.add_child(r_fore)
	add_capsule(r_fore, Vector3(0.0, -0.14, 0.0), 0.052, 0.28, skin)
	add_sphere(r_fore, Vector3(0.0, -0.28, -0.01), 0.055, skin_sh, Vector3(0.85, 1.1, 0.95))

	# Smooth sculpted head, natural hair (ZERO boxes!), eyes facing -Z
	var head_pivot := Node3D.new()
	head_pivot.position = Vector3(0.0, 1.63, 0.0)
	root.add_child(head_pivot)
	add_cylinder(head_pivot, Vector3(0.0, -0.13, 0.0), 0.062, 0.14, skin_sh, false)
	add_sphere(head_pivot, Vector3.ZERO, 0.142, skin, Vector3(0.90, 1.12, 0.98))
	add_sphere(head_pivot, Vector3(-0.128, -0.01, 0.0), 0.030, skin_sh)
	add_sphere(head_pivot, Vector3(0.128, -0.01, 0.0), 0.030, skin_sh)
	# Smooth nose, sclera/iris eyes, brows, mustache & smile on -Z face
	add_sphere(head_pivot, Vector3(0.0, -0.01, -0.138), 0.022, skin_sh, Vector3(0.75, 1.35, 1.0))
	for ex: float in [-0.045, 0.045]:
		add_sphere(head_pivot, Vector3(ex, 0.024, -0.122), 0.022, Color(0.97, 0.97, 0.97), Vector3.ONE, 0.0, 0.3)
		add_sphere(head_pivot, Vector3(ex, 0.024, -0.138), 0.012, Color(0.10, 0.09, 0.09), Vector3.ONE, 0.0, 0.2)
		add_sphere(head_pivot, Vector3(ex, 0.052, -0.130), 0.014, hair_col, Vector3(2.0, 0.48, 0.65))
	add_sphere(head_pivot, Vector3(0.0, -0.048, -0.132), 0.016, hair_col, Vector3(2.8, 0.55, 0.7))
	add_sphere(head_pivot, Vector3(0.0, -0.072, -0.126), 0.018, Color(0.58, 0.28, 0.24), Vector3(1.6, 0.55, 0.7))
	# Smooth sculpted hair (ellipsoids only — zero boxy shapes!)
	add_sphere(head_pivot, Vector3(0.0, 0.065, 0.018), 0.142, hair_col, Vector3(0.92, 0.78, 0.96))
	add_sphere(head_pivot, Vector3(0.0, 0.010, 0.045), 0.132, hair_col, Vector3(0.92, 0.88, 0.78))
	if has_glasses:
		add_box(head_pivot, Vector3(-0.045, 0.024, -0.148), Vector3(0.058, 0.036, 0.006), Color(0.76, 0.88, 0.96, 0.30), false)
		add_box(head_pivot, Vector3(0.045, 0.024, -0.148), Vector3(0.058, 0.036, 0.006), Color(0.76, 0.88, 0.96, 0.30), false)
		add_box(head_pivot, Vector3(-0.045, 0.042, -0.150), Vector3(0.062, 0.008, 0.008), Color(0.16, 0.18, 0.22), false)
		add_box(head_pivot, Vector3(0.045, 0.042, -0.150), Vector3(0.062, 0.008, 0.008), Color(0.16, 0.18, 0.22), false)
		add_box(head_pivot, Vector3(0.0, 0.030, -0.150), Vector3(0.030, 0.008, 0.008), Color(0.16, 0.18, 0.22), false)

	return {
		"root": root,
		"l_leg": l_leg,
		"r_leg": r_leg,
		"l_foot_chappal": l_foot_chappal,
		"r_foot_chappal": r_foot_chappal,
		"r_shoe": r_foot_chappal,
		"r_barefoot": r_barefoot,
		"torso": torso,
		"l_arm": l_arm_pivot,
		"r_arm": r_arm_pivot,
		"head": head_pivot,
	}
