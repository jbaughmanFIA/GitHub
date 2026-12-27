class_name N64MeshFactory
extends RefCounted

# Smooth, rounded Super Mario 64–inspired procedural 3D builders!
# Uses cached materials, high-segment curved primitives, rounded beveled slabs,
# and selective shadow casting for crisp, silky-smooth performance.

static var _mat_cache: Dictionary = {}


static func make_mat(
	color: Color,
	tex_path: String = "",
	roughness: float = 0.56,
	metallic: float = 0.0,
	emission: Color = Color.BLACK,
	transparent: bool = false,
	uv_scale: Vector3 = Vector3.ONE,
	cacheable: bool = true
) -> StandardMaterial3D:
	var key: String = ""
	if cacheable and emission == Color.BLACK and not transparent:
		key = "%s|%s|%.2f|%.2f|%s" % [color.to_html(), tex_path, roughness, metallic, str(uv_scale)]
		if _mat_cache.has(key):
			return _mat_cache[key]

	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_scale = uv_scale
	if tex_path != "" and ResourceLoader.exists(tex_path):
		m.albedo_texture = load(tex_path)
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.15
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED

	if key != "":
		_mat_cache[key] = m
	return m


static func _apply_shadow(mi: MeshInstance3D, cast_shadow: bool) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	_apply_shadow(mi, cast_shadow)
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, radial_segs: int = 24, rings: int = 14, scale_vec: Vector3 = Vector3.ONE, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = radial_segs
	sph.rings = rings
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_vec
	_apply_shadow(mi, cast_shadow)
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, radial_segs: int = 22, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = radial_segs
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	_apply_shadow(mi, cast_shadow)
	parent.add_child(mi)
	return mi


static func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = maxf(radius * 2.0 + 0.01, height)
	cap.radial_segments = 20
	cap.rings = 8
	mi.mesh = cap
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale_vec
	_apply_shadow(mi, cast_shadow)
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner_r
	torus.outer_radius = outer_r
	torus.rings = 24
	torus.ring_segments = 12
	mi.mesh = torus
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	_apply_shadow(mi, cast_shadow)
	parent.add_child(mi)
	return mi


static func _add_rounded_slab(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, bevel_r: float = 0.08, cast_shadow: bool = true) -> Node3D:
	"""Builds a silky beveled rounded slab with cylindrical edges and corner spheres (no sharp blocky corners!)."""
	var group := Node3D.new()
	group.position = pos
	parent.add_child(group)

	var r: float = minf(bevel_r, minf(size.x * 0.25, minf(size.y * 0.48, size.z * 0.25)))
	var ix: float = maxf(0.02, size.x - r * 2.0)
	var iz: float = maxf(0.02, size.z - r * 2.0)
	var iy: float = maxf(0.02, size.y - r * 2.0)

	# Core boxes + X/Z edge cylinders + rounded corner capsules
	_add_box(group, Vector3(ix, size.y, iz), Vector3.ZERO, mat, Vector3.ZERO, cast_shadow)
	_add_box(group, Vector3(size.x, iy, iz), Vector3.ZERO, mat, Vector3.ZERO, false)
	_add_box(group, Vector3(ix, iy, size.z), Vector3.ZERO, mat, Vector3.ZERO, false)

	for sx in [-ix * 0.5, ix * 0.5]:
		for sz in [-iz * 0.5, sz_val(iz)]:
			_add_cyl(group, r, r, size.y, Vector3(sx, 0, sz), mat, 14, Vector3.ZERO, cast_shadow)
	# Top/bottom rounded lip trims along edges for juicy Mario 64 highlights
	for sz in [-iz * 0.5, iz * 0.5]:
		_add_cyl(group, r, r, ix, Vector3(0, iy * 0.5, sz), mat, 12, Vector3(0, 0, PI * 0.5), false)
	for sx in [-ix * 0.5, ix * 0.5]:
		_add_cyl(group, r, r, iz, Vector3(sx, iy * 0.5, 0), mat, 12, Vector3(PI * 0.5, 0, 0), false)
	return group


static func sz_val(iz: float) -> float:
	return iz * 0.5


# ---------------- ROUNDED SUPER MARIO 64 HERO RIG ----------------

static func build_player_rig() -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var mat_skin := make_mat(Color(0.99, 0.80, 0.64), "", 0.52)
	var mat_teal := make_mat(Color(0.14, 0.76, 0.72), "", 0.50)
	var mat_gold := make_mat(Color(1.0, 0.85, 0.16), "", 0.28, 0.35)
	var mat_shorts := make_mat(Color(0.14, 0.36, 0.78), "", 0.58)
	var mat_red := make_mat(Color(0.92, 0.20, 0.22), "", 0.42)
	var mat_red_dark := make_mat(Color(0.68, 0.10, 0.14), "", 0.46)
	var mat_white := make_mat(Color(0.99, 0.99, 0.97), "", 0.45)
	var mat_blue := make_mat(Color(0.18, 0.52, 0.92), "", 0.42)
	var mat_hair := make_mat(Color(0.42, 0.24, 0.12), "", 0.65)
	var mat_eye := make_mat(Color(0.08, 0.06, 0.14), "", 0.12)
	var mat_glint := make_mat(Color(1.0, 1.0, 1.0), "", 0.1, 0.0, Color(0.9, 0.95, 1.0))

	# Plump rounded Mario-style torso & shorts
	_add_capsule(body, 0.29, 0.68, Vector3(0, 0.86, 0), mat_teal, Vector3.ZERO, true, Vector3(1.08, 1.0, 0.90))
	_add_sphere(body, 0.30, Vector3(0, 0.54, 0), mat_shorts, 22, 12, Vector3(1.04, 0.72, 0.90))
	# Rounded golden lightning emblem
	_add_capsule(body, 0.055, 0.24, Vector3(-0.02, 0.92, 0.255), mat_gold, Vector3(0, 0, -0.4), false)
	_add_capsule(body, 0.05, 0.22, Vector3(0.03, 0.80, 0.255), mat_gold, Vector3(0, 0, 0.42), false)

	# Normal rounded left leg + plump blue sneaker
	var left_leg := Node3D.new()
	left_leg.position = Vector3(-0.16, 0.46, 0)
	body.add_child(left_leg)
	_add_capsule(left_leg, 0.095, 0.36, Vector3(0, -0.17, 0), mat_skin)
	_add_sphere(left_leg, 0.14, Vector3(0, -0.35, 0.04), mat_blue, 20, 12, Vector3(0.95, 0.72, 1.25))
	_add_sphere(left_leg, 0.12, Vector3(0, -0.37, 0.16), mat_white, 18, 10, Vector3(0.95, 0.58, 0.88), false)
	_add_cyl(left_leg, 0.125, 0.125, 0.05, Vector3(0, -0.42, 0.09), mat_white, 18, Vector3.ZERO, false)

	# Plump rounded arms + Mario-style oversized rounded fists!
	var left_arm := Node3D.new()
	left_arm.position = Vector3(-0.34, 1.06, 0)
	body.add_child(left_arm)
	_add_capsule(left_arm, 0.088, 0.38, Vector3(-0.03, -0.16, 0.04), mat_skin, Vector3(-0.22, 0, 0.18))
	_add_sphere(left_arm, 0.125, Vector3(-0.07, -0.34, 0.09), mat_white, 18, 10)  # Cartoon glove!

	var right_arm := Node3D.new()
	right_arm.position = Vector3(0.34, 1.06, 0)
	body.add_child(right_arm)
	_add_capsule(right_arm, 0.088, 0.38, Vector3(0.03, -0.16, 0.04), mat_skin, Vector3(-0.22, 0, -0.18))
	_add_sphere(right_arm, 0.125, Vector3(0.07, -0.34, 0.09), mat_white, 18, 10)

	# Smooth high-segment joyful SM64-style head!
	var head := Node3D.new()
	head.position = Vector3(0, 1.42, 0)
	body.add_child(head)
	_add_sphere(head, 0.36, Vector3.ZERO, mat_skin, 26, 16, Vector3(1.02, 0.96, 1.0))
	# Cute rounded button nose + glossy cheeks
	_add_sphere(head, 0.095, Vector3(0, -0.02, 0.33), mat_skin, 16, 10, Vector3(1.0, 0.85, 1.1), false)
	# Glossy cartoon eyes facing +Z
	for sx in [-0.125, 0.125]:
		_add_sphere(head, 0.082, Vector3(sx, 0.055, 0.295), mat_white, 14, 10, Vector3(0.88, 1.12, 0.6), false)
		_add_sphere(head, 0.048, Vector3(sx, 0.05, 0.338), mat_eye, 12, 8, Vector3(0.9, 1.15, 0.55), false)
		_add_sphere(head, 0.018, Vector3(sx + 0.018, 0.078, 0.36), mat_glint, 8, 6, Vector3.ONE, false)
	# Expressive grin
	_add_torus(head, 0.055, 0.082, Vector3(0, -0.11, 0.305), mat_red_dark, Vector3(0.35, 0, 0), false)
	# Rounded hair tufts peeking out
	_add_sphere(head, 0.12, Vector3(-0.24, 0.08, 0.18), mat_hair, 12, 8, Vector3(0.9, 1.0, 0.8), false)
	_add_sphere(head, 0.12, Vector3(0.24, 0.08, 0.18), mat_hair, 12, 8, Vector3(0.9, 1.0, 0.8), false)
	_add_sphere(head, 0.11, Vector3(0.08, 0.19, 0.28), mat_hair, 12, 8, Vector3(1.1, 0.8, 0.8), false)

	# Smooth domed backwards red cap with curved rounded rear visor!
	_add_sphere(head, 0.385, Vector3(0, 0.09, -0.02), mat_red, 26, 14, Vector3(1.02, 0.72, 1.04))
	_add_sphere(head, 0.19, Vector3(0, 0.22, 0.24), mat_white, 16, 10, Vector3(1.05, 0.65, 0.45), false)
	# Curved rounded rear brim (-Z)
	_add_sphere(head, 0.27, Vector3(0, 0.075, -0.34), mat_red_dark, 20, 10, Vector3(0.92, 0.20, 1.08), true)

	# SIGNATURE OVERSIZED SMOOTH SPRING-LOADED RIGHT LEG (at +X)!
	var spring_pivot := Node3D.new()
	spring_pivot.position = Vector3(0.19, 0.46, 0.02)
	body.add_child(spring_pivot)

	var spring_coils := Node3D.new()
	spring_pivot.add_child(spring_coils)
	var spring_mats: Array[StandardMaterial3D] = []
	for i in range(4):
		var sm := make_mat(Color(0.86, 0.90, 0.96), "", 0.24, 0.82, Color.BLACK, false, Vector3.ONE, false)
		spring_mats.append(sm)
		_add_torus(spring_coils, 0.068, 0.122, Vector3(0, -0.055 - i * 0.072, 0), sm, Vector3(0.12 if i % 2 == 0 else -0.12, 0, 0.08))

	# Plump, rounded toy-like GIANT red-and-white high-top sneaker!
	var giant_shoe := Node3D.new()
	giant_shoe.position = Vector3(0.03, -0.34, 0.08)
	spring_pivot.add_child(giant_shoe)
	_add_cyl(giant_shoe, 0.16, 0.17, 0.20, Vector3(0, 0.08, -0.04), mat_red, 20)
	_add_sphere(giant_shoe, 0.195, Vector3(0, -0.02, -0.02), mat_red, 22, 12, Vector3(0.98, 0.78, 1.24))
	_add_sphere(giant_shoe, 0.185, Vector3(0, -0.02, 0.20), mat_white, 22, 12, Vector3(0.98, 0.72, 1.02))
	_add_capsule(giant_shoe, 0.185, 0.56, Vector3(0, -0.095, 0.08), mat_white, Vector3(PI * 0.5, 0, 0), true, Vector3(1.0, 1.0, 0.34))
	_add_capsule(giant_shoe, 0.188, 0.57, Vector3(0, -0.125, 0.08), mat_gold, Vector3(PI * 0.5, 0, 0), false, Vector3(1.0, 1.0, 0.16))
	# Rounded white speed stripes
	for sx in [-0.185, 0.185]:
		_add_capsule(giant_shoe, 0.025, 0.20, Vector3(sx, 0.0, 0.02), mat_white, Vector3(1.15, 0, 0), false)

	return {
		"root": root,
		"body": body,
		"left_leg": left_leg,
		"left_arm": left_arm,
		"right_arm": right_arm,
		"spring_pivot": spring_pivot,
		"spring_coils": spring_coils,
		"spring_mats": spring_mats,
		"giant_shoe": giant_shoe,
	}


# ---------------- SMOOTH ROUNDED HOUSEHOLD OBJECTS & PETS ----------------

static func build_object_mesh(type_id: String) -> Dictionary:
	var root := Node3D.new()
	var result: Dictionary = {"root": root}

	var mat_wood := make_mat(Color.WHITE, "res://assets/textures/wood_furniture.png", 0.48)
	var mat_wood_d := make_mat(Color(0.46, 0.26, 0.12), "", 0.55)
	var mat_white := make_mat(Color(0.99, 0.99, 0.96), "", 0.44)
	var mat_gold := make_mat(Color(0.99, 0.80, 0.18), "", 0.25, 0.62)
	var mat_red := make_mat(Color(0.92, 0.20, 0.22), "", 0.42)
	var mat_blue := make_mat(Color(0.18, 0.54, 0.92), "", 0.44)
	var mat_gray := make_mat(Color(0.56, 0.60, 0.68), "", 0.46, 0.25)
	var mat_gray_d := make_mat(Color(0.28, 0.31, 0.38), "", 0.52)
	var mat_pink := make_mat(Color(0.96, 0.46, 0.70), "", 0.46)
	var mat_eye := make_mat(Color(0.08, 0.06, 0.14), "", 0.12)
	var mat_glint := make_mat(Color(1.0, 1.0, 1.0), "", 0.1, 0.0, Color(0.9, 0.95, 1.0))

	match type_id:
		"coffee_table":
			_add_rounded_slab(root, Vector3(1.58, 0.16, 0.98), Vector3(0, 0.48, 0), mat_wood, 0.08)
			for sx in [-0.60, 0.60]:
				for sz in [-0.34, 0.34]:
					_add_capsule(root, 0.072, 0.48, Vector3(sx, 0.24, sz), mat_wood_d)
			_add_cyl(root, 0.085, 0.072, 0.16, Vector3(0.38, 0.63, 0.12), mat_white, 18, Vector3.ZERO, false)
			_add_rounded_slab(root, Vector3(0.38, 0.04, 0.28), Vector3(-0.32, 0.57, -0.05), make_mat(Color(0.32, 0.78, 0.98), "", 0.4), 0.015, false)

		"dining_table":
			_add_rounded_slab(root, Vector3(2.10, 0.17, 1.22), Vector3(0, 0.72, 0), mat_wood, 0.09)
			for sx in [-0.82, 0.82]:
				for sz in [-0.44, 0.44]:
					_add_capsule(root, 0.085, 0.72, Vector3(sx, 0.36, sz), mat_wood_d)
			_add_rounded_slab(root, Vector3(0.64, 0.03, 1.26), Vector3(0, 0.81, 0), make_mat(Color.WHITE, "res://assets/textures/table_runner.png", 0.72), 0.015, false)
			_add_sphere(root, 0.22, Vector3(0, 0.86, 0), mat_gold, 20, 10, Vector3(1.0, 0.45, 1.0), false)
			_add_sphere(root, 0.09, Vector3(-0.07, 0.96, 0), mat_red, 16, 10, Vector3.ONE, false)
			_add_sphere(root, 0.085, Vector3(0.08, 0.96, 0.04), make_mat(Color(0.42, 0.88, 0.32), "", 0.35), 16, 10, Vector3.ONE, false)

		"lamp_table":
			_add_rounded_slab(root, Vector3(0.90, 0.14, 0.90), Vector3(0, 0.58, 0), mat_wood, 0.07)
			for sx in [-0.30, 0.30]:
				for sz in [-0.30, 0.30]:
					_add_capsule(root, 0.055, 0.58, Vector3(sx, 0.29, sz), mat_wood_d)
			_add_cyl(root, 0.055, 0.16, 0.36, Vector3(0, 0.78, 0), mat_gold, 20, Vector3.ZERO, false)
			_add_cyl(root, 0.18, 0.34, 0.36, Vector3(0, 1.08, 0), make_mat(Color(1.0, 0.93, 0.58), "", 0.42, 0.0, Color(0.95, 0.76, 0.22)), 22)

		"tv_crt":
			# Chunky rounded retro TV with bulbous glass screen!
			_add_rounded_slab(root, Vector3(1.16, 0.96, 0.84), Vector3(0, 0.50, 0), mat_gray_d, 0.11)
			_add_rounded_slab(root, Vector3(1.08, 0.86, 0.14), Vector3(0, 0.50, 0.38), mat_gray, 0.06, false)
			var screen_mat := make_mat(Color.WHITE, "res://assets/textures/tv_screen_0.png", 0.18, 0.0, Color(0.28, 0.52, 0.85), false, Vector3.ONE, false)
			_add_sphere(root, 0.38, Vector3(-0.12, 0.52, 0.40), screen_mat, 22, 14, Vector3(0.96, 0.78, 0.22), false)
			# Rounded retro knobs + bunny ears
			_add_cyl(root, 0.065, 0.065, 0.09, Vector3(0.38, 0.62, 0.44), mat_white, 16, Vector3(PI * 0.5, 0, 0), false)
			_add_cyl(root, 0.065, 0.065, 0.09, Vector3(0.38, 0.44, 0.44), mat_gold, 16, Vector3(PI * 0.5, 0, 0), false)
			_add_cyl(root, 0.022, 0.022, 0.52, Vector3(-0.16, 1.15, 0), mat_gray, 10, Vector3(0, 0, 0.42), false)
			_add_cyl(root, 0.022, 0.022, 0.52, Vector3(0.16, 1.15, 0), mat_gray, 10, Vector3(0, 0, -0.42), false)
			_add_sphere(root, 0.058, Vector3(-0.27, 1.38, 0), mat_red, 12, 8, Vector3.ONE, false)
			_add_sphere(root, 0.058, Vector3(0.27, 1.38, 0), mat_red, 12, 8, Vector3.ONE, false)
			result["screen_mat"] = screen_mat

		"soccer_ball":
			_add_sphere(root, 0.38, Vector3(0, 0.38, 0), make_mat(Color.WHITE, "res://assets/textures/soccer_tex.png", 0.36), 28, 16)

		"basketball":
			_add_sphere(root, 0.39, Vector3(0, 0.39, 0), make_mat(Color.WHITE, "res://assets/textures/basketball_tex.png", 0.50), 28, 16)

		"beach_ball":
			_add_sphere(root, 0.45, Vector3(0, 0.45, 0), make_mat(Color.WHITE, "res://assets/textures/beach_ball_tex.png", 0.18), 28, 16)

		"teddy_bear":
			var mat_br := make_mat(Color(0.58, 0.36, 0.20), "", 0.80)
			var mat_sn := make_mat(Color(0.96, 0.86, 0.72), "", 0.78)
			_add_sphere(root, 0.29, Vector3(0, 0.34, 0), mat_br, 20, 14, Vector3(1.02, 1.12, 0.92))
			_add_sphere(root, 0.17, Vector3(0, 0.32, 0.18), mat_sn, 16, 10, Vector3(1.0, 1.1, 0.52), false)
			_add_sphere(root, 0.25, Vector3(0, 0.73, 0), mat_br, 22, 14)
			for sx in [-0.20, 0.20]:
				_add_sphere(root, 0.095, Vector3(sx, 0.91, 0), mat_br, 14, 10, Vector3.ONE, false)
				_add_sphere(root, 0.055, Vector3(sx, 0.91, 0.05), mat_pink, 12, 8, Vector3.ONE, false)
				_add_sphere(root, 0.105, Vector3(sx * 1.35, 0.42, 0.05), mat_br, 14, 10)
				_add_sphere(root, 0.115, Vector3(sx * 0.65, 0.11, 0.10), mat_br, 14, 10)
			_add_sphere(root, 0.105, Vector3(0, 0.67, 0.20), mat_sn, 16, 10, Vector3.ONE, false)
			_add_sphere(root, 0.045, Vector3(0, 0.69, 0.28), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.042, Vector3(-0.09, 0.78, 0.215), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.042, Vector3(0.09, 0.78, 0.215), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.06, Vector3(-0.06, 0.52, 0.23), mat_red, 12, 8, Vector3(1.2, 0.75, 0.7), false)
			_add_sphere(root, 0.06, Vector3(0.06, 0.52, 0.23), mat_red, 12, 8, Vector3(1.2, 0.75, 0.7), false)

		"toy_robot":
			_add_rounded_slab(root, Vector3(0.48, 0.50, 0.34), Vector3(0, 0.49, 0), mat_gray, 0.08)
			_add_rounded_slab(root, Vector3(0.32, 0.20, 0.06), Vector3(0, 0.52, 0.16), make_mat(Color(0.24, 0.30, 0.38), "", 0.35), 0.02, false)
			_add_sphere(root, 0.045, Vector3(-0.08, 0.52, 0.20), mat_red, 10, 8, Vector3.ONE, false)
			_add_sphere(root, 0.045, Vector3(0.08, 0.52, 0.20), make_mat(Color(0.35, 0.96, 0.42), "", 0.3), 10, 8, Vector3.ONE, false)
			_add_rounded_slab(root, Vector3(0.42, 0.35, 0.35), Vector3(0, 0.91, 0), mat_blue, 0.08)
			_add_sphere(root, 0.072, Vector3(-0.10, 0.92, 0.175), mat_gold, 14, 10, Vector3.ONE, false)
			_add_sphere(root, 0.072, Vector3(0.10, 0.92, 0.175), mat_gold, 14, 10, Vector3.ONE, false)
			_add_cyl(root, 0.022, 0.022, 0.22, Vector3(0, 1.15, 0), mat_gray, 10, Vector3.ZERO, false)
			_add_sphere(root, 0.068, Vector3(0, 1.28, 0), mat_red, 14, 10, Vector3.ONE, false)
			for sx in [-0.13, 0.13]:
				_add_capsule(root, 0.085, 0.26, Vector3(sx, 0.13, 0), mat_blue)
			for sx in [-0.31, 0.31]:
				_add_capsule(root, 0.065, 0.34, Vector3(sx, 0.48, 0), mat_gray_d)

		"toy_truck":
			_add_rounded_slab(root, Vector3(0.58, 0.36, 0.68), Vector3(0, 0.34, -0.18), mat_gold, 0.08)
			_add_rounded_slab(root, Vector3(0.52, 0.40, 0.42), Vector3(0, 0.32, 0.34), mat_red, 0.09)
			_add_rounded_slab(root, Vector3(0.42, 0.17, 0.06), Vector3(0, 0.39, 0.54), make_mat(Color(0.58, 0.88, 1.0), "", 0.15), 0.025, false)
			for sx in [-0.28, 0.28]:
				for sz in [-0.30, 0.30]:
					_add_cyl(root, 0.145, 0.145, 0.11, Vector3(sx, 0.145, sz), mat_eye, 20, Vector3(0, 0, PI * 0.5))
					_add_cyl(root, 0.065, 0.065, 0.125, Vector3(sx, 0.145, sz), mat_gray, 14, Vector3(0, 0, PI * 0.5), false)

		"skateboard":
			var deck_mat := make_mat(Color(0.16, 0.84, 0.78), "", 0.34)
			_add_rounded_slab(root, Vector3(0.40, 0.075, 1.02), Vector3(0, 0.15, 0), deck_mat, 0.03)
			_add_sphere(root, 0.18, Vector3(0, 0.185, 0.50), mat_pink, 18, 10, Vector3(1.1, 0.22, 0.85), false)
			_add_sphere(root, 0.18, Vector3(0, 0.185, -0.50), mat_pink, 18, 10, Vector3(1.1, 0.22, 0.85), false)
			for sx in [-0.15, 0.15]:
				for sz in [-0.32, 0.32]:
					_add_cyl(root, 0.075, 0.075, 0.07, Vector3(sx, 0.075, sz), mat_gold, 16, Vector3(0, 0, PI * 0.5), false)

		"cat":
			var mat_cat := make_mat(Color.WHITE, "res://assets/textures/cat_fur.png", 0.62)
			var mat_cr := make_mat(Color(0.98, 0.94, 0.84), "", 0.68)
			_add_capsule(root, 0.27, 0.78, Vector3(0, 0.33, 0), mat_cat, Vector3(PI * 0.5, 0, 0))
			_add_sphere(root, 0.25, Vector3(0, 0.55, 0.34), mat_cat, 24, 14)
			for sx in [-0.14, 0.14]:
				_add_sphere(root, 0.10, Vector3(sx, 0.77, 0.34), mat_cat, 14, 10, Vector3(0.65, 1.3, 0.5), false)
				_add_sphere(root, 0.055, Vector3(sx, 0.77, 0.375), mat_pink, 10, 6, Vector3(0.65, 1.1, 0.35), false)
				_add_sphere(root, 0.044, Vector3(sx * 0.66, 0.58, 0.555), mat_eye, 12, 8, Vector3.ONE, false)
				_add_sphere(root, 0.015, Vector3(sx * 0.66 + 0.014, 0.60, 0.588), mat_glint, 6, 4, Vector3.ONE, false)
			_add_sphere(root, 0.044, Vector3(0, 0.51, 0.575), mat_pink, 12, 8, Vector3.ONE, false)
			# Smooth curved fluffy segmented tail
			_add_capsule(root, 0.058, 0.44, Vector3(0, 0.52, -0.45), mat_cat, Vector3(-0.55, 0, 0))
			_add_sphere(root, 0.068, Vector3(0, 0.70, -0.57), mat_cat, 12, 8, Vector3.ONE, false)
			for sx in [-0.16, 0.16]:
				for sz in [-0.22, 0.22]:
					_add_capsule(root, 0.072, 0.22, Vector3(sx, 0.11, sz), mat_cr)

		"kitten":
			# Adorable plump rounded secret kitten shot from the cat's behind!
			var mat_k := make_mat(Color(1.0, 0.78, 0.44), "", 0.60)
			_add_capsule(root, 0.175, 0.48, Vector3(0, 0.21, 0), mat_k, Vector3(PI * 0.5, 0, 0))
			_add_sphere(root, 0.19, Vector3(0, 0.35, 0.20), make_mat(Color(1.0, 0.91, 0.76), "", 0.60), 22, 12)
			for sx in [-0.10, 0.10]:
				_add_sphere(root, 0.075, Vector3(sx, 0.51, 0.20), mat_k, 12, 8, Vector3(0.65, 1.3, 0.5), false)
				_add_sphere(root, 0.036, Vector3(sx * 0.62, 0.37, 0.365), mat_eye, 10, 8, Vector3.ONE, false)
				_add_sphere(root, 0.013, Vector3(sx * 0.62 + 0.01, 0.388, 0.39), mat_glint, 6, 4, Vector3.ONE, false)
			_add_sphere(root, 0.032, Vector3(0, 0.32, 0.38), mat_pink, 10, 6, Vector3.ONE, false)
			_add_capsule(root, 0.038, 0.26, Vector3(0, 0.34, -0.26), mat_k, Vector3(-0.6, 0, 0), false)

		"hamster_ball":
			var ball_mat := make_mat(Color(0.68, 0.93, 1.0, 0.38), "", 0.08, 0.1, Color.BLACK, true)
			var ham_mat := make_mat(Color(0.99, 0.78, 0.32), "", 0.65)
			_add_sphere(root, 0.21, Vector3(0, 0.36, 0), ham_mat, 18, 12, Vector3(1.0, 0.9, 1.2), false)
			_add_sphere(root, 0.04, Vector3(-0.07, 0.41, 0.205), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.04, Vector3(0.07, 0.41, 0.205), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.41, Vector3(0, 0.41, 0), ball_mat, 28, 16)

		"corgi":
			var mat_cg := make_mat(Color(0.95, 0.56, 0.22), "", 0.62)
			_add_capsule(root, 0.26, 0.80, Vector3(0, 0.32, 0), mat_cg, Vector3(PI * 0.5, 0, 0))
			_add_sphere(root, 0.23, Vector3(0, 0.23, 0.04), mat_white, 18, 12, Vector3(0.96, 0.68, 1.48), false)
			_add_sphere(root, 0.26, Vector3(0, 0.53, 0.38), mat_cg, 24, 14)
			_add_sphere(root, 0.145, Vector3(0, 0.47, 0.57), mat_white, 18, 10, Vector3(1.0, 0.85, 0.92), false)
			_add_sphere(root, 0.048, Vector3(0, 0.50, 0.69), mat_eye, 10, 6, Vector3.ONE, false)
			for sx in [-0.10, 0.10]:
				_add_sphere(root, 0.042, Vector3(sx, 0.575, 0.59), mat_eye, 10, 8, Vector3.ONE, false)
				_add_sphere(root, 0.115, Vector3(sx * 1.65, 0.77, 0.34), mat_cg, 14, 10, Vector3(0.65, 1.45, 0.48), false)
			for sx in [-0.16, 0.16]:
				for sz in [-0.24, 0.24]:
					_add_capsule(root, 0.074, 0.20, Vector3(sx, 0.10, sz), mat_white)

		"bunny":
			_add_sphere(root, 0.28, Vector3(0, 0.30, 0), mat_white, 24, 14, Vector3(0.96, 0.96, 1.16))
			_add_sphere(root, 0.12, Vector3(0, 0.28, -0.31), mat_white, 16, 10, Vector3.ONE, false)
			_add_sphere(root, 0.21, Vector3(0, 0.55, 0.20), mat_white, 22, 14)
			for sx in [-0.10, 0.10]:
				_add_capsule(root, 0.068, 0.44, Vector3(sx, 0.84, 0.14), mat_white, Vector3(-0.22, 0, -sx * 1.2))
				_add_sphere(root, 0.038, Vector3(sx * 0.8, 0.58, 0.385), mat_eye, 10, 6, Vector3.ONE, false)
			_add_sphere(root, 0.042, Vector3(0, 0.52, 0.398), mat_pink, 10, 6, Vector3.ONE, false)

		"vase":
			var mat_cobalt := make_mat(Color(0.16, 0.38, 0.88), "", 0.22, 0.12)
			var mat_porcelain := make_mat(Color(0.98, 0.97, 0.93), "", 0.20, 0.05)
			var mat_stem := make_mat(Color(0.24, 0.72, 0.28), "", 0.62)
			_add_cyl(root, 0.14, 0.17, 0.08, Vector3(0, 0.04, 0), mat_porcelain, 22)
			_add_sphere(root, 0.25, Vector3(0, 0.31, 0), mat_cobalt, 26, 16, Vector3(1.0, 1.15, 1.0))
			_add_cyl(root, 0.238, 0.238, 0.075, Vector3(0, 0.31, 0), mat_porcelain, 24, Vector3.ZERO, false)
			_add_torus(root, 0.21, 0.255, Vector3(0, 0.31, 0), mat_gold, Vector3.ZERO, false)
			_add_cyl(root, 0.11, 0.15, 0.24, Vector3(0, 0.61, 0), mat_cobalt, 22)
			_add_torus(root, 0.09, 0.14, Vector3(0, 0.73, 0), mat_gold, Vector3.ZERO, false)
			# Two cheerful rounded cartoon flowers peeking out of the neck!
			_add_cyl(root, 0.018, 0.022, 0.24, Vector3(-0.04, 0.78, 0.02), mat_stem, 10, Vector3(0.08, 0, 0.22), false)
			_add_sphere(root, 0.078, Vector3(-0.07, 0.90, 0.04), mat_gold, 14, 10, Vector3(1.1, 0.78, 1.1), false)
			_add_sphere(root, 0.036, Vector3(-0.07, 0.935, 0.05), mat_white, 10, 6, Vector3.ONE, false)
			_add_cyl(root, 0.018, 0.022, 0.28, Vector3(0.05, 0.80, -0.02), mat_stem, 10, Vector3(-0.10, 0, -0.24), false)
			_add_sphere(root, 0.082, Vector3(0.09, 0.94, -0.04), mat_pink, 14, 10, Vector3(1.1, 0.78, 1.1), false)
			_add_sphere(root, 0.038, Vector3(0.09, 0.975, -0.04), mat_gold, 10, 6, Vector3.ONE, false)

		"golden_egg":
			var mat_egg_gold := make_mat(Color(1.0, 0.86, 0.18), "", 0.16, 0.88, Color(0.85, 0.56, 0.06), false, Vector3.ONE, false)
			var mat_halo := make_mat(Color(1.0, 0.92, 0.30, 0.72), "", 0.12, 0.3, Color(1.0, 0.78, 0.12), true, Vector3.ONE, false)
			_add_sphere(root, 0.28, Vector3(0, 0.34, 0), mat_egg_gold, 28, 16, Vector3(0.88, 1.24, 0.88))
			_add_sphere(root, 0.19, Vector3(0, 0.50, 0), mat_egg_gold, 22, 12, Vector3(0.92, 1.05, 0.92), false)
			_add_sphere(root, 0.075, Vector3(0.0, 0.69, 0.04), mat_glint, 12, 8, Vector3(1.15, 0.85, 1.15), false)
			_add_sphere(root, 0.048, Vector3(-0.11, 0.50, 0.17), mat_glint, 10, 6, Vector3.ONE, false)
			var halo := _add_torus(root, 0.36, 0.44, Vector3(0, 0.08, 0), mat_halo, Vector3.ZERO, false)
			result["halo"] = halo

		_:
			_add_sphere(root, 0.36, Vector3(0, 0.36, 0), mat_gold, 24, 14)

	return result


# ---------------- PARACHUTE, PHONE, GOLDEN CART, YARD PROPS ----------------

static func build_parachute() -> Node3D:
	var root := Node3D.new()
	var canopy := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.72
	sph.height = 0.72
	sph.is_hemisphere = true
	sph.radial_segments = 24
	sph.rings = 10
	canopy.mesh = sph
	var mat := make_mat(Color.WHITE, "res://assets/textures/parachute_tex.png", 0.52, 0.0, Color.BLACK, false, Vector3.ONE, false)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.material_override = mat
	canopy.position = Vector3(0, 0.58, 0)
	_apply_shadow(canopy, false)
	root.add_child(canopy)

	var mat_str := make_mat(Color(0.98, 0.96, 0.90), "", 0.6)
	for i in range(4):
		var a: float = i * PI * 0.5 + 0.4
		var p_top := Vector3(cos(a) * 0.58, 0.58, sin(a) * 0.58)
		var mid := p_top * 0.5
		var cyl := _add_cyl(root, 0.014, 0.014, p_top.length(), mid, mat_str, 8, Vector3.ZERO, false)
		cyl.look_at_from_position(mid, p_top, Vector3.RIGHT if absf(p_top.normalized().y) > 0.9 else Vector3.UP)
		cyl.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	return root


static func build_portable_phone() -> Dictionary:
	var root := Node3D.new()
	var mat_wood := make_mat(Color.WHITE, "res://assets/textures/wood_furniture.png", 0.50)
	var mat_dark := make_mat(Color(0.24, 0.26, 0.36), "", 0.38)
	var mat_body := make_mat(Color(0.96, 0.94, 0.86), "", 0.38)
	var mat_led := make_mat(Color(1.0, 0.25, 0.22), "", 0.18, 0.0, Color(1.0, 0.28, 0.18), false, Vector3.ONE, false)
	var mat_ant := make_mat(Color(0.14, 0.14, 0.18), "", 0.32, 0.65)
	var mat_btn := make_mat(Color(0.32, 0.88, 0.48), "", 0.35)

	_add_rounded_slab(root, Vector3(0.76, 0.80, 0.76), Vector3(0, 0.40, 0), mat_wood, 0.08)
	_add_rounded_slab(root, Vector3(0.84, 0.09, 0.84), Vector3(0, 0.82, 0), make_mat(Color(0.54, 0.32, 0.16), "", 0.50), 0.04, false)

	var phone_rig := Node3D.new()
	phone_rig.position = Vector3(0, 0.88, 0)
	root.add_child(phone_rig)
	_add_rounded_slab(phone_rig, Vector3(0.48, 0.15, 0.44), Vector3(0, 0.075, 0), mat_dark, 0.05)

	var handset := Node3D.new()
	handset.position = Vector3(0, 0.29, -0.02)
	handset.rotation = Vector3(-0.22, 0, 0)
	phone_rig.add_child(handset)
	_add_capsule(handset, 0.115, 0.52, Vector3.ZERO, mat_body, Vector3.ZERO, true, Vector3(1.08, 1.0, 0.72))
	_add_rounded_slab(handset, Vector3(0.16, 0.18, 0.05), Vector3(0, -0.02, 0.078), mat_btn, 0.02, false)
	_add_rounded_slab(handset, Vector3(0.16, 0.08, 0.04), Vector3(0, 0.14, 0.078), mat_dark, 0.015, false)
	_add_cyl(handset, 0.018, 0.026, 0.38, Vector3(0.06, 0.42, 0), mat_ant, 10, Vector3.ZERO, false)
	_add_sphere(phone_rig, 0.06, Vector3(-0.14, 0.16, 0.16), mat_led, 12, 8, Vector3.ONE, false)

	return {
		"root": root,
		"handset": handset,
		"led_mat": mat_led,
	}


static func build_golden_cart() -> Node3D:
	var root := Node3D.new()
	var mat_gold := make_mat(Color(1.0, 0.85, 0.18), "", 0.18, 0.90, Color(0.85, 0.56, 0.05), false, Vector3.ONE, false)
	var mat_lbl := make_mat(Color(0.92, 0.22, 0.24), "", 0.32)
	_add_rounded_slab(root, Vector3(0.58, 0.42, 0.16), Vector3.ZERO, mat_gold, 0.04, false)
	_add_rounded_slab(root, Vector3(0.42, 0.20, 0.18), Vector3(0, 0.02, 0), mat_lbl, 0.02, false)
	return root


static func build_bush() -> Node3D:
	var root := Node3D.new()
	var g1 := make_mat(Color(0.22, 0.58, 0.22), "", 0.72)
	var g2 := make_mat(Color(0.32, 0.74, 0.26), "", 0.68)
	var berry := make_mat(Color(0.96, 0.28, 0.28), "", 0.32)
	_add_sphere(root, 0.60, Vector3(-0.28, 0.44, 0), g1, 20, 12)
	_add_sphere(root, 0.58, Vector3(0.30, 0.42, 0.10), g1, 20, 12)
	_add_sphere(root, 0.64, Vector3(0, 0.66, -0.04), g2, 22, 12)
	for bp in [Vector3(-0.35, 0.80, 0.35), Vector3(0.28, 0.70, 0.44), Vector3(0.05, 1.00, 0.25)]:
		_add_sphere(root, 0.085, bp, berry, 12, 8, Vector3.ONE, false)
	return root


static func build_picket_fence(length: float) -> Node3D:
	var root := Node3D.new()
	var mat_w := make_mat(Color(0.97, 0.96, 0.93), "", 0.52)
	_add_rounded_slab(root, Vector3(length, 0.11, 0.09), Vector3(0, 0.32, 0), mat_w, 0.03, false)
	_add_rounded_slab(root, Vector3(length, 0.11, 0.09), Vector3(0, 0.68, 0), mat_w, 0.03, false)
	var count: int = maxi(2, int(length / 0.58))
	for i in range(count):
		var px: float = -length * 0.5 + (float(i) / maxf(1.0, float(count - 1))) * length
		_add_capsule(root, 0.09, 1.02, Vector3(px, 0.51, 0.02), mat_w, Vector3.ZERO, false, Vector3(1.0, 1.0, 0.55))
	return root


static func build_sofa_stand(sofa_side: int = -1) -> Dictionary:
	"""Builds a rounded wooden sofa end-table stand centered at (0,0,0) (top y=0.72m) beside a plump crimson SM64 sofa."""
	var root := Node3D.new()
	var mat_wood := make_mat(Color.WHITE, "res://assets/textures/wood_furniture.png", 0.48)
	var mat_wood_d := make_mat(Color(0.46, 0.26, 0.12), "", 0.55)
	var mat_gold := make_mat(Color(1.0, 0.84, 0.20), "", 0.24, 0.68)
	var mat_doily := make_mat(Color(0.98, 0.96, 0.90), "", 0.82)
	var mat_plush := make_mat(Color(0.76, 0.18, 0.24), "", 0.68)
	var mat_plush_trim := make_mat(Color(0.94, 0.88, 0.78), "", 0.72)
	var mat_pillow := make_mat(Color(1.0, 0.82, 0.24), "", 0.66)

	# Rounded wooden sofa stand (centered at local 0,0,0; top y = 0.72m)
	_add_rounded_slab(root, Vector3(0.72, 0.10, 0.72), Vector3(0, 0.67, 0), mat_wood, 0.05)
	_add_rounded_slab(root, Vector3(0.58, 0.40, 0.58), Vector3(0, 0.40, 0), mat_wood, 0.06)
	for sx in [-0.24, 0.24]:
		for sz in [-0.24, 0.24]:
			_add_capsule(root, 0.052, 0.24, Vector3(sx, 0.12, sz), mat_wood_d)
	_add_sphere(root, 0.048, Vector3(0, 0.44, 0.31), mat_gold, 12, 8, Vector3.ONE, false)
	_add_cyl(root, 0.25, 0.25, 0.014, Vector3(0, 0.728, 0), mat_doily, 22, Vector3.ZERO, false)

	# Plump rounded crimson SM64 sofa beside the stand (facing +Z South toward camera)
	var side_sign: float = -1.0 if sofa_side < 0 else 1.0
	var sofa_x: float = side_sign * 1.18
	var sofa_offset := Vector3(sofa_x, 0.0, -0.02)
	var sofa := Node3D.new()
	sofa.position = sofa_offset
	root.add_child(sofa)

	_add_rounded_slab(sofa, Vector3(1.44, 0.28, 0.72), Vector3(0, 0.24, 0), mat_plush, 0.08)
	for cx in [-0.33, 0.33]:
		_add_rounded_slab(sofa, Vector3(0.60, 0.16, 0.58), Vector3(cx, 0.42, 0.06), mat_plush, 0.07)
	_add_rounded_slab(sofa, Vector3(1.46, 0.54, 0.22), Vector3(0, 0.66, -0.26), mat_plush, 0.09)
	_add_rounded_slab(sofa, Vector3(1.38, 0.06, 0.20), Vector3(0, 0.90, -0.26), mat_plush_trim, 0.025, false)
	for ax in [-0.70, 0.70]:
		_add_capsule(sofa, 0.115, 0.72, Vector3(ax, 0.50, 0.0), mat_plush, Vector3(PI * 0.5, 0, 0))
	for fx in [-0.58, 0.58]:
		for fz in [-0.24, 0.24]:
			_add_sphere(sofa, 0.068, Vector3(fx, 0.065, fz), mat_wood_d, 12, 8, Vector3(1.1, 0.85, 1.1))
	# Tilted golden throw pillow nestled against outer armrest
	var pillow_x: float = side_sign * 0.46
	var pillow := _add_rounded_slab(sofa, Vector3(0.30, 0.28, 0.14), Vector3(pillow_x, 0.56, -0.06), mat_pillow, 0.05, false)
	pillow.rotation = Vector3(-0.32, -side_sign * 0.38, side_sign * 0.22)

	return {
		"root": root,
		"sofa_offset": sofa_offset,
	}
