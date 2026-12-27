class_name N64MeshFactory
extends RefCounted

# Authentic chunky N64-style low-poly procedural 3D builders!

static func make_mat(
	color: Color,
	tex_path: String = "",
	roughness: float = 0.82,
	metallic: float = 0.0,
	emission: Color = Color.BLACK,
	transparent: bool = false,
	uv_scale: Vector3 = Vector3.ONE
) -> StandardMaterial3D:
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
		m.emission_energy_multiplier = 1.2
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, radial_segs: int = 10, rings: int = 6, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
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
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, radial_segs: int = 10, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner_r
	torus.outer_radius = outer_r
	torus.rings = 10
	torus.ring_segments = 6
	mi.mesh = torus
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = size
	mi.mesh = pr
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


# ---------------- CRAZY LEG 64 HERO RIG ----------------

static func build_player_rig() -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var mat_skin := make_mat(Color(0.98, 0.78, 0.62))
	var mat_teal := make_mat(Color(0.15, 0.74, 0.70))
	var mat_gold := make_mat(Color(1.0, 0.84, 0.16), "", 0.4, 0.25)
	var mat_shorts := make_mat(Color(0.14, 0.34, 0.72))
	var mat_red := make_mat(Color(0.90, 0.20, 0.22))
	var mat_red_dark := make_mat(Color(0.65, 0.10, 0.14))
	var mat_white := make_mat(Color(0.98, 0.98, 0.96))
	var mat_blue := make_mat(Color(0.18, 0.48, 0.88))
	var mat_hair := make_mat(Color(0.45, 0.28, 0.14))
	var mat_eye := make_mat(Color(0.08, 0.06, 0.14))

	# Facing direction is +Z (or +X? Let's orient hero facing +Z forward for standard 3D look_at / yaw!)
	# Torso (teal tee + yellow lightning stripe)
	_add_box(body, Vector3(0.56, 0.56, 0.38), Vector3(0, 0.86, 0), mat_teal)
	_add_box(body, Vector3(0.22, 0.28, 0.04), Vector3(0, 0.88, 0.20), mat_gold, Vector3(0, 0, -0.35))
	# Denim shorts
	_add_box(body, Vector3(0.54, 0.26, 0.38), Vector3(0, 0.50, 0), mat_shorts)

	# Regular left leg (at -X)
	var left_leg := Node3D.new()
	left_leg.position = Vector3(-0.16, 0.44, 0)
	body.add_child(left_leg)
	_add_cyl(left_leg, 0.09, 0.08, 0.34, Vector3(0, -0.17, 0), mat_skin, 7)
	_add_box(left_leg, Vector3(0.22, 0.14, 0.34), Vector3(0, -0.36, 0.08), mat_blue)
	_add_box(left_leg, Vector3(0.23, 0.05, 0.35), Vector3(0, -0.41, 0.08), mat_white)

	# Arms
	var left_arm := Node3D.new()
	left_arm.position = Vector3(-0.34, 1.08, 0)
	body.add_child(left_arm)
	_add_cyl(left_arm, 0.08, 0.07, 0.36, Vector3(0, -0.16, 0.04), mat_skin, 7, Vector3(-0.25, 0, 0.15))
	_add_sphere(left_arm, 0.10, Vector3(-0.04, -0.34, 0.08), mat_skin, 7, 5)

	var right_arm := Node3D.new()
	right_arm.position = Vector3(0.34, 1.08, 0)
	body.add_child(right_arm)
	_add_cyl(right_arm, 0.08, 0.07, 0.36, Vector3(0, -0.16, 0.04), mat_skin, 7, Vector3(-0.25, 0, -0.15))
	_add_sphere(right_arm, 0.10, Vector3(0.04, -0.34, 0.08), mat_skin, 7, 5)

	# Oversized goofy N64 head
	var head := Node3D.new()
	head.position = Vector3(0, 1.40, 0)
	body.add_child(head)
	_add_sphere(head, 0.34, Vector3.ZERO, mat_skin, 10, 7, Vector3(1.0, 0.96, 1.0))
	# Eyes + grin facing +Z
	_add_sphere(head, 0.08, Vector3(-0.12, 0.03, 0.28), mat_white, 6, 5)
	_add_sphere(head, 0.08, Vector3(0.12, 0.03, 0.28), mat_white, 6, 5)
	_add_sphere(head, 0.04, Vector3(-0.12, 0.03, 0.34), mat_eye, 5, 4)
	_add_sphere(head, 0.04, Vector3(0.12, 0.03, 0.34), mat_eye, 5, 4)
	_add_box(head, Vector3(0.18, 0.06, 0.04), Vector3(0, -0.12, 0.31), mat_red_dark)
	# Spiky hair tuft in front
	_add_prism(head, Vector3(0.18, 0.16, 0.14), Vector3(0.08, 0.16, 0.26), mat_hair, Vector3(0.3, 0, -0.25))
	# Signature backwards red cap! (visor sticks out -Z!)
	_add_sphere(head, 0.36, Vector3(0, 0.08, -0.02), mat_red, 10, 6, Vector3(1.0, 0.72, 1.02))
	_add_box(head, Vector3(0.38, 0.07, 0.34), Vector3(0, 0.08, -0.32), mat_red_dark, Vector3(-0.08, 0, 0))
	_add_box(head, Vector3(0.18, 0.13, 0.05), Vector3(0, 0.21, 0.28), mat_white)

	# SIGNATURE OVERSIZED SPRING-LOADED RIGHT LEG (at +X)!
	var spring_pivot := Node3D.new()
	spring_pivot.position = Vector3(0.18, 0.44, 0.02)
	body.add_child(spring_pivot)

	var spring_coils := Node3D.new()
	spring_pivot.add_child(spring_coils)
	var spring_mats: Array[StandardMaterial3D] = []
	for i in range(4):
		var sm := make_mat(Color(0.84, 0.88, 0.94), "", 0.32, 0.75)
		spring_mats.append(sm)
		_add_torus(spring_coils, 0.065, 0.115, Vector3(0, -0.05 - i * 0.072, 0), sm, Vector3(0.12 if i % 2 == 0 else -0.12, 0, 0.08))

	# Giant chunky red-and-white high-top sneaker!
	var giant_shoe := Node3D.new()
	giant_shoe.position = Vector3(0.03, -0.34, 0.08)
	spring_pivot.add_child(giant_shoe)
	_add_box(giant_shoe, Vector3(0.32, 0.24, 0.34), Vector3(0, 0.02, -0.02), mat_red)
	_add_sphere(giant_shoe, 0.16, Vector3(0, -0.01, 0.19), mat_white, 8, 6, Vector3(1.0, 0.72, 1.15))
	_add_box(giant_shoe, Vector3(0.34, 0.07, 0.56), Vector3(0, -0.08, 0.08), mat_white)
	_add_box(giant_shoe, Vector3(0.35, 0.03, 0.57), Vector3(0, -0.11, 0.08), mat_gold)
	_add_box(giant_shoe, Vector3(0.03, 0.08, 0.22), Vector3(0.16, 0.02, 0.02), mat_white, Vector3(0.25, 0, 0))
	_add_box(giant_shoe, Vector3(0.03, 0.08, 0.22), Vector3(-0.16, 0.02, 0.02), mat_white, Vector3(0.25, 0, 0))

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


# ---------------- HOUSEHOLD OBJECTS & PETS ----------------

static func build_object_mesh(type_id: String) -> Dictionary:
	var root := Node3D.new()
	var result: Dictionary = {"root": root}

	var mat_wood := make_mat(Color.WHITE, "res://assets/textures/wood_furniture.png", 0.76)
	var mat_wood_d := make_mat(Color(0.45, 0.26, 0.12), "", 0.85)
	var mat_white := make_mat(Color(0.98, 0.98, 0.95))
	var mat_gold := make_mat(Color(0.98, 0.78, 0.18), "", 0.35, 0.5)
	var mat_red := make_mat(Color(0.90, 0.20, 0.22))
	var mat_blue := make_mat(Color(0.20, 0.52, 0.88))
	var mat_gray := make_mat(Color(0.50, 0.54, 0.62), "", 0.6, 0.2)
	var mat_gray_d := make_mat(Color(0.24, 0.26, 0.32), "", 0.65)
	var mat_pink := make_mat(Color(0.95, 0.44, 0.68))
	var mat_eye := make_mat(Color(0.08, 0.06, 0.14))

	match type_id:
		"coffee_table":
			_add_box(root, Vector3(1.55, 0.12, 0.95), Vector3(0, 0.48, 0), mat_wood)
			for sx in [-0.64, 0.64]:
				for sz in [-0.36, 0.36]:
					_add_box(root, Vector3(0.12, 0.46, 0.12), Vector3(sx, 0.23, sz), mat_wood_d)
			# Little coffee mug & magazine!
			_add_cyl(root, 0.08, 0.07, 0.15, Vector3(0.38, 0.61, 0.12), mat_white, 7)
			_add_box(root, Vector3(0.38, 0.03, 0.28), Vector3(-0.32, 0.555, -0.05), make_mat(Color(0.32, 0.76, 0.98)))

		"dining_table":
			_add_box(root, Vector3(2.05, 0.14, 1.18), Vector3(0, 0.72, 0), mat_wood)
			for sx in [-0.86, 0.86]:
				for sz in [-0.46, 0.46]:
					_add_box(root, Vector3(0.14, 0.70, 0.14), Vector3(sx, 0.35, sz), mat_wood_d)
			# Checkered runner & fruit bowl
			_add_box(root, Vector3(0.62, 0.02, 1.22), Vector3(0, 0.80, 0), make_mat(Color.WHITE, "res://assets/textures/table_runner.png"))
			_add_cyl(root, 0.22, 0.14, 0.12, Vector3(0, 0.86, 0), mat_gold, 8)
			_add_sphere(root, 0.09, Vector3(-0.06, 0.94, 0), mat_red, 6, 5)
			_add_sphere(root, 0.08, Vector3(0.08, 0.94, 0.04), make_mat(Color(0.45, 0.88, 0.32)), 6, 5)

		"lamp_table":
			_add_box(root, Vector3(0.86, 0.10, 0.86), Vector3(0, 0.58, 0), mat_wood)
			for sx in [-0.32, 0.32]:
				for sz in [-0.32, 0.32]:
					_add_box(root, Vector3(0.09, 0.56, 0.09), Vector3(sx, 0.28, sz), mat_wood_d)
			_add_cyl(root, 0.05, 0.14, 0.36, Vector3(0, 0.78, 0), mat_gold, 8)
			_add_cyl(root, 0.18, 0.32, 0.34, Vector3(0, 1.06, 0), make_mat(Color(1.0, 0.92, 0.54), "", 0.6, 0.0, Color(0.95, 0.76, 0.22)), 9)

		"tv_crt":
			# Chunky 90s CRT TV with glowing changeable screen!
			_add_box(root, Vector3(1.12, 0.94, 0.82), Vector3(0, 0.49, 0), mat_gray_d)
			_add_box(root, Vector3(1.06, 0.86, 0.06), Vector3(0, 0.50, 0.40), mat_gray)
			var screen_mat := make_mat(Color.WHITE, "res://assets/textures/tv_screen_0.png", 0.25, 0.0, Color(0.28, 0.52, 0.85))
			_add_box(root, Vector3(0.70, 0.56, 0.05), Vector3(-0.12, 0.53, 0.425), screen_mat)
			# Knobs & rabbit ears
			_add_cyl(root, 0.06, 0.06, 0.08, Vector3(0.38, 0.62, 0.43), mat_white, 7, Vector3(PI * 0.5, 0, 0))
			_add_cyl(root, 0.06, 0.06, 0.08, Vector3(0.38, 0.44, 0.43), mat_gold, 7, Vector3(PI * 0.5, 0, 0))
			_add_cyl(root, 0.02, 0.02, 0.52, Vector3(-0.16, 1.15, 0), mat_gray, 5, Vector3(0, 0, 0.42))
			_add_cyl(root, 0.02, 0.02, 0.52, Vector3(0.16, 1.15, 0), mat_gray, 5, Vector3(0, 0, -0.42))
			_add_sphere(root, 0.05, Vector3(-0.27, 1.38, 0), mat_red, 6, 4)
			_add_sphere(root, 0.05, Vector3(0.27, 1.38, 0), mat_red, 6, 4)
			result["screen_mat"] = screen_mat

		"soccer_ball":
			_add_sphere(root, 0.36, Vector3(0, 0.36, 0), make_mat(Color.WHITE, "res://assets/textures/soccer_tex.png", 0.45), 11, 7)

		"basketball":
			_add_sphere(root, 0.37, Vector3(0, 0.37, 0), make_mat(Color.WHITE, "res://assets/textures/basketball_tex.png", 0.62), 11, 7)

		"beach_ball":
			_add_sphere(root, 0.44, Vector3(0, 0.44, 0), make_mat(Color.WHITE, "res://assets/textures/beach_ball_tex.png", 0.25), 12, 7)

		"teddy_bear":
			var mat_br := make_mat(Color(0.56, 0.36, 0.20))
			var mat_sn := make_mat(Color(0.95, 0.85, 0.70))
			_add_sphere(root, 0.28, Vector3(0, 0.34, 0), mat_br, 8, 6, Vector3(1.0, 1.1, 0.9))
			_add_sphere(root, 0.16, Vector3(0, 0.32, 0.18), mat_sn, 7, 5, Vector3(1.0, 1.1, 0.5))
			_add_sphere(root, 0.24, Vector3(0, 0.72, 0), mat_br, 8, 6)
			_add_sphere(root, 0.09, Vector3(-0.19, 0.90, 0), mat_br, 6, 4)
			_add_sphere(root, 0.09, Vector3(0.19, 0.90, 0), mat_br, 6, 4)
			_add_sphere(root, 0.10, Vector3(0, 0.67, 0.20), mat_sn, 6, 4)
			_add_sphere(root, 0.04, Vector3(0, 0.69, 0.28), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(-0.09, 0.77, 0.21), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.09, 0.77, 0.21), mat_eye, 5, 4)
			_add_box(root, Vector3(0.22, 0.08, 0.06), Vector3(0, 0.52, 0.22), mat_red)
			for sx in [-0.26, 0.26]:
				_add_sphere(root, 0.10, Vector3(sx, 0.42, 0.05), mat_br, 6, 4)
			for sx in [-0.13, 0.13]:
				_add_sphere(root, 0.11, Vector3(sx, 0.11, 0.10), mat_br, 6, 4)

		"toy_robot":
			_add_box(root, Vector3(0.46, 0.48, 0.32), Vector3(0, 0.48, 0), mat_gray)
			_add_box(root, Vector3(0.32, 0.20, 0.04), Vector3(0, 0.52, 0.17), make_mat(Color(0.25, 0.3, 0.38)))
			_add_sphere(root, 0.04, Vector3(-0.08, 0.52, 0.20), mat_red, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.08, 0.52, 0.20), make_mat(Color(0.35, 0.96, 0.42)), 5, 4)
			_add_box(root, Vector3(0.40, 0.34, 0.34), Vector3(0, 0.90, 0), mat_blue)
			_add_sphere(root, 0.07, Vector3(-0.10, 0.91, 0.17), mat_gold, 6, 4)
			_add_sphere(root, 0.07, Vector3(0.10, 0.91, 0.17), mat_gold, 6, 4)
			_add_cyl(root, 0.02, 0.02, 0.22, Vector3(0, 1.15, 0), mat_gray, 5)
			_add_sphere(root, 0.06, Vector3(0, 1.27, 0), mat_red, 6, 4)
			for sx in [-0.13, 0.13]:
				_add_box(root, Vector3(0.14, 0.24, 0.22), Vector3(sx, 0.12, 0), mat_blue)
			for sx in [-0.30, 0.30]:
				_add_box(root, Vector3(0.12, 0.34, 0.12), Vector3(sx, 0.48, 0), mat_gray_d)

		"toy_truck":
			_add_box(root, Vector3(0.56, 0.36, 0.66), Vector3(0, 0.34, -0.18), mat_gold)
			_add_box(root, Vector3(0.50, 0.38, 0.40), Vector3(0, 0.31, 0.34), mat_red)
			_add_box(root, Vector3(0.42, 0.16, 0.04), Vector3(0, 0.38, 0.54), make_mat(Color(0.58, 0.86, 0.98)))
			for sx in [-0.28, 0.28]:
				for sz in [-0.30, 0.30]:
					_add_cyl(root, 0.14, 0.14, 0.10, Vector3(sx, 0.14, sz), mat_eye, 8, Vector3(0, 0, PI * 0.5))

		"skateboard":
			var deck_mat := make_mat(Color(0.18, 0.84, 0.78))
			_add_box(root, Vector3(0.36, 0.06, 0.98), Vector3(0, 0.14, 0), deck_mat)
			_add_box(root, Vector3(0.34, 0.05, 0.24), Vector3(0, 0.18, 0.52), mat_pink, Vector3(-0.35, 0, 0))
			_add_box(root, Vector3(0.34, 0.05, 0.24), Vector3(0, 0.18, -0.52), mat_pink, Vector3(0.35, 0, 0))
			for sx in [-0.15, 0.15]:
				for sz in [-0.32, 0.32]:
					_add_cyl(root, 0.07, 0.07, 0.06, Vector3(sx, 0.07, sz), mat_gold, 7, Vector3(0, 0, PI * 0.5))

		"cat":
			var mat_cat := make_mat(Color.WHITE, "res://assets/textures/cat_fur.png", 0.85)
			var mat_cr := make_mat(Color(0.98, 0.93, 0.82))
			_add_sphere(root, 0.30, Vector3(0, 0.34, 0), mat_cat, 9, 6, Vector3(0.9, 0.82, 1.32))
			_add_sphere(root, 0.24, Vector3(0, 0.54, 0.34), mat_cat, 9, 6)
			# Pointy ears
			_add_prism(root, Vector3(0.16, 0.22, 0.12), Vector3(-0.14, 0.76, 0.34), mat_cat)
			_add_prism(root, Vector3(0.16, 0.22, 0.12), Vector3(0.14, 0.76, 0.34), mat_cat)
			_add_sphere(root, 0.04, Vector3(-0.09, 0.57, 0.54), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.09, 0.57, 0.54), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0, 0.50, 0.56), mat_pink, 5, 4)
			# Tail curved upward!
			_add_cyl(root, 0.05, 0.07, 0.44, Vector3(0, 0.52, -0.44), mat_cat, 6, Vector3(-0.55, 0, 0))
			# Paws
			for sx in [-0.16, 0.16]:
				for sz in [-0.22, 0.22]:
					_add_cyl(root, 0.07, 0.07, 0.20, Vector3(sx, 0.10, sz), mat_cr, 6)

		"kitten":
			# Pint-sized adorable Easter-egg kitten shot from the cat's behind!
			var mat_k := make_mat(Color(1.0, 0.76, 0.42), "", 0.8)
			_add_sphere(root, 0.19, Vector3(0, 0.21, 0), mat_k, 8, 5, Vector3(0.95, 0.88, 1.15))
			_add_sphere(root, 0.18, Vector3(0, 0.34, 0.20), make_mat(Color(1.0, 0.90, 0.74)), 8, 5)
			_add_prism(root, Vector3(0.12, 0.16, 0.08), Vector3(-0.10, 0.51, 0.20), mat_k)
			_add_prism(root, Vector3(0.12, 0.16, 0.08), Vector3(0.10, 0.51, 0.20), mat_k)
			_add_sphere(root, 0.04, Vector3(-0.06, 0.36, 0.35), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.06, 0.36, 0.35), mat_eye, 5, 4)
			_add_sphere(root, 0.03, Vector3(0, 0.31, 0.37), mat_pink, 5, 4)
			_add_cyl(root, 0.035, 0.045, 0.26, Vector3(0, 0.33, -0.26), mat_k, 5, Vector3(-0.6, 0, 0))

		"hamster_ball":
			var ball_mat := make_mat(Color(0.68, 0.92, 1.0, 0.45), "", 0.12, 0.0, Color.BLACK, true)
			var ham_mat := make_mat(Color(0.98, 0.78, 0.32))
			_add_sphere(root, 0.20, Vector3(0, 0.34, 0), ham_mat, 7, 5, Vector3(1.0, 0.9, 1.2))
			_add_sphere(root, 0.04, Vector3(-0.07, 0.39, 0.20), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.07, 0.39, 0.20), mat_eye, 5, 4)
			_add_sphere(root, 0.40, Vector3(0, 0.40, 0), ball_mat, 10, 7)

		"corgi":
			var mat_cg := make_mat(Color(0.94, 0.56, 0.22))
			_add_box(root, Vector3(0.46, 0.34, 0.74), Vector3(0, 0.32, 0), mat_cg)
			_add_box(root, Vector3(0.42, 0.16, 0.70), Vector3(0, 0.22, 0.02), mat_white)
			_add_sphere(root, 0.25, Vector3(0, 0.52, 0.38), mat_cg, 8, 6)
			_add_sphere(root, 0.14, Vector3(0, 0.46, 0.56), mat_white, 7, 5)
			_add_sphere(root, 0.045, Vector3(0, 0.49, 0.68), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(-0.10, 0.56, 0.58), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0.10, 0.56, 0.58), mat_eye, 5, 4)
			# Giant corgi ears!
			_add_prism(root, Vector3(0.18, 0.28, 0.08), Vector3(-0.16, 0.76, 0.34), mat_cg, Vector3(0, 0, 0.2))
			_add_prism(root, Vector3(0.18, 0.28, 0.08), Vector3(0.16, 0.76, 0.34), mat_cg, Vector3(0, 0, -0.2))
			for sx in [-0.16, 0.16]:
				for sz in [-0.24, 0.24]:
					_add_cyl(root, 0.07, 0.07, 0.18, Vector3(sx, 0.09, sz), mat_white, 6)

		"bunny":
			_add_sphere(root, 0.27, Vector3(0, 0.30, 0), mat_white, 9, 6, Vector3(0.95, 0.95, 1.15))
			_add_sphere(root, 0.11, Vector3(0, 0.28, -0.30), mat_white, 6, 4)
			_add_sphere(root, 0.20, Vector3(0, 0.54, 0.20), mat_white, 8, 6)
			# Long floppy ears
			_add_cyl(root, 0.055, 0.065, 0.42, Vector3(-0.10, 0.84, 0.14), mat_white, 6, Vector3(-0.22, 0, 0.12))
			_add_cyl(root, 0.055, 0.065, 0.42, Vector3(0.10, 0.84, 0.14), mat_white, 6, Vector3(-0.22, 0, -0.12))
			_add_sphere(root, 0.035, Vector3(-0.08, 0.57, 0.38), mat_eye, 5, 4)
			_add_sphere(root, 0.035, Vector3(0.08, 0.57, 0.38), mat_eye, 5, 4)
			_add_sphere(root, 0.04, Vector3(0, 0.51, 0.39), mat_pink, 5, 4)

		_:
			_add_sphere(root, 0.36, Vector3(0, 0.36, 0), mat_gold, 8, 6)

	return result


# ---------------- PARACHUTE, PHONE, GOLDEN CART, YARD PROPS ----------------

static func build_parachute() -> Node3D:
	var root := Node3D.new()
	var canopy := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.68
	sph.height = 0.68
	sph.is_hemisphere = true
	sph.radial_segments = 10
	sph.rings = 5
	canopy.mesh = sph
	canopy.material_override = make_mat(Color.WHITE, "res://assets/textures/parachute_tex.png", 0.72)
	canopy.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.position = Vector3(0, 0.58, 0)
	root.add_child(canopy)

	var mat_str := make_mat(Color(0.96, 0.94, 0.88))
	for i in range(4):
		var a: float = i * PI * 0.5 + 0.4
		var p_top := Vector3(cos(a) * 0.55, 0.58, sin(a) * 0.55)
		var mid := p_top * 0.5
		var cyl := _add_cyl(root, 0.014, 0.014, p_top.length(), mid, mat_str, 4)
		cyl.look_at_from_position(mid, p_top, Vector3.RIGHT if absf(p_top.normalized().y) > 0.9 else Vector3.UP)
		cyl.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	return root


static func build_portable_phone() -> Dictionary:
	var root := Node3D.new()
	var mat_wood := make_mat(Color.WHITE, "res://assets/textures/wood_furniture.png")
	var mat_dark := make_mat(Color(0.24, 0.25, 0.34), "", 0.48)
	var mat_body := make_mat(Color(0.94, 0.92, 0.84), "", 0.45)
	var mat_led := make_mat(Color(1.0, 0.25, 0.22), "", 0.2, 0.0, Color(1.0, 0.28, 0.18))
	var mat_ant := make_mat(Color(0.14, 0.14, 0.18), "", 0.4, 0.6)
	var mat_btn := make_mat(Color(0.35, 0.86, 0.48))

	# Small cozy side stand
	_add_box(root, Vector3(0.72, 0.78, 0.72), Vector3(0, 0.39, 0), mat_wood)
	_add_box(root, Vector3(0.80, 0.08, 0.80), Vector3(0, 0.80, 0), make_mat(Color(0.54, 0.32, 0.16)))

	# 90s charging cradle
	var phone_rig := Node3D.new()
	phone_rig.position = Vector3(0, 0.86, 0)
	root.add_child(phone_rig)
	_add_box(phone_rig, Vector3(0.46, 0.14, 0.42), Vector3(0, 0.07, 0), mat_dark)
	# Upright chunky cordless handset with buttons + whip antenna!
	var handset := Node3D.new()
	handset.position = Vector3(0, 0.28, -0.02)
	handset.rotation = Vector3(-0.22, 0, 0)
	phone_rig.add_child(handset)
	_add_box(handset, Vector3(0.24, 0.48, 0.14), Vector3.ZERO, mat_body)
	_add_box(handset, Vector3(0.16, 0.18, 0.04), Vector3(0, -0.02, 0.08), mat_btn)
	_add_box(handset, Vector3(0.16, 0.08, 0.03), Vector3(0, 0.14, 0.08), mat_dark)
	_add_cyl(handset, 0.018, 0.026, 0.38, Vector3(0.06, 0.42, 0), mat_ant, 5)
	_add_sphere(phone_rig, 0.055, Vector3(-0.14, 0.16, 0.16), mat_led, 6, 4)

	return {
		"root": root,
		"handset": handset,
		"led_mat": mat_led,
	}


static func build_golden_cart() -> Node3D:
	var root := Node3D.new()
	var mat_gold := make_mat(Color(1.0, 0.84, 0.18), "", 0.2, 0.88, Color(0.85, 0.56, 0.05))
	var mat_lbl := make_mat(Color(0.92, 0.22, 0.24))
	_add_box(root, Vector3(0.56, 0.40, 0.14), Vector3.ZERO, mat_gold)
	_add_box(root, Vector3(0.42, 0.20, 0.16), Vector3(0, 0.02, 0), mat_lbl)
	return root


static func build_bush() -> Node3D:
	var root := Node3D.new()
	var g1 := make_mat(Color(0.22, 0.56, 0.22))
	var g2 := make_mat(Color(0.32, 0.70, 0.26))
	var berry := make_mat(Color(0.95, 0.28, 0.28))
	_add_sphere(root, 0.58, Vector3(-0.28, 0.42, 0), g1, 7, 5)
	_add_sphere(root, 0.56, Vector3(0.30, 0.40, 0.10), g1, 7, 5)
	_add_sphere(root, 0.62, Vector3(0, 0.64, -0.04), g2, 7, 5)
	for bp in [Vector3(-0.35, 0.78, 0.35), Vector3(0.28, 0.68, 0.44), Vector3(0.05, 0.98, 0.25)]:
		_add_sphere(root, 0.08, bp, berry, 5, 4)
	return root


static func build_picket_fence(length: float) -> Node3D:
	var root := Node3D.new()
	var mat_w := make_mat(Color(0.96, 0.95, 0.92))
	_add_box(root, Vector3(length, 0.10, 0.08), Vector3(0, 0.32, 0), mat_w)
	_add_box(root, Vector3(length, 0.10, 0.08), Vector3(0, 0.68, 0), mat_w)
	var count: int = maxi(2, int(length / 0.55))
	for i in range(count):
		var px: float = -length * 0.5 + (float(i) / maxf(1.0, float(count - 1))) * length
		_add_box(root, Vector3(0.18, 0.88, 0.09), Vector3(px, 0.44, 0.02), mat_w)
		_add_prism(root, Vector3(0.18, 0.18, 0.09), Vector3(px, 0.97, 0.02), mat_w)
	return root
