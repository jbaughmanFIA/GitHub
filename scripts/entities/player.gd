class_name Player3D
extends CharacterBody3D

signal kicked(is_charged: bool, power: float, hit_count: int, aim_dir: Vector3)

const MAX_CHARGE: float = 0.72
const CHARGE_MOVE_MULT: float = 0.66
const TAP_POWER: float = 11.4
const CHARGE_POWER_MIN: float = 13.8
const CHARGE_POWER_MAX: float = 23.0
const KICK_REACH: float = 1.95
const DASH_IMPULSE: float = 14.5
const DASH_DURATION: float = 0.16
const DASH_COOLDOWN: float = 1.0

var accel := AccelerationEngine.new()
var aim_dir: Vector3 = Vector3(1, 0, 0)
var is_charging: bool = false
var charge_time: float = 0.0
var kick_anim_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var dash_dir: Vector3 = Vector3(1, 0, 0)
var controls_enabled: bool = true

var _rig: Dictionary = {}
var _body: Node3D
var _left_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _spring_pivot: Node3D
var _spring_coils: Node3D
var _spring_mats: Array = []
var _giant_shoe: Node3D
var _aim_dots: Array[MeshInstance3D] = []
var _charge_ring: MeshInstance3D
var _charge_mat: StandardMaterial3D

var _anim_time: float = 0.0
var _using_mouse_aim: bool = false
var _last_mouse_pos: Vector2 = Vector2(-9999, -9999)
var _dust_timer: float = 0.0
var _skid_dust_timer: float = 0.0
var _squash: Vector3 = Vector3.ONE


func _ready() -> void:
	collision_layer = 8  # Layer 4: player
	collision_mask = 1 | 2  # walls + window_blocker (never snags on clutter!)
	accel.max_speed = 6.8
	accel.sprint_bonus_mult = 1.24
	accel.sprint_ramp_time = 0.85
	accel.accel_rate = 22.0
	accel.decel_rate = 26.0
	accel.turn_traction = 14.5

	_rig = N64MeshFactory.build_player_rig()
	add_child(_rig["root"])
	_body = _rig["body"]
	_left_leg = _rig["left_leg"]
	_left_arm = _rig["left_arm"]
	_right_arm = _rig["right_arm"]
	_spring_pivot = _rig["spring_pivot"]
	_spring_coils = _rig["spring_coils"]
	_spring_mats = _rig["spring_mats"]
	_giant_shoe = _rig["giant_shoe"]
	_build_ground_gizmos()
	add_to_group("player")


func reset_motion() -> void:
	accel.reset()
	velocity = Vector3.ZERO
	dash_timer = 0.0
	dash_cooldown = 0.0
	is_charging = false
	charge_time = 0.0
	kick_anim_timer = 0.0
	_squash = Vector3.ONE
	reset_physics_interpolation()


func _build_ground_gizmos() -> void:
	var dot_mat := N64MeshFactory.make_mat(Color(1.0, 0.96, 0.72), "", 0.35, 0.0, Color(0.95, 0.85, 0.35), false, Vector3.ONE, false)
	for _i in range(4):
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.095
		sph.height = 0.13
		sph.radial_segments = 14
		sph.rings = 8
		mi.mesh = sph
		mi.material_override = dot_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, 0.06, 0)
		add_child(mi)
		_aim_dots.append(mi)

	_charge_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.56
	torus.outer_radius = 0.74
	torus.rings = 28
	torus.ring_segments = 12
	_charge_ring.mesh = torus
	_charge_mat = N64MeshFactory.make_mat(Color(1.0, 0.88, 0.22, 0.85), "", 0.2, 0.0, Color(1.0, 0.65, 0.12), true, Vector3.ONE, false)
	_charge_ring.material_override = _charge_mat
	_charge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charge_ring.position = Vector3(0, 0.06, 0)
	_charge_ring.visible = false
	add_child(_charge_ring)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or GameState.paused or not GameState.stage_active:
		return
	if event is InputEventMouseMotion:
		var mp: Vector2 = event.position
		if mp.distance_to(_last_mouse_pos) > 3.0:
			_last_mouse_pos = mp
			_using_mouse_aim = true


func _physics_process(delta: float) -> void:
	if not controls_enabled or GameState.paused or not GameState.stage_active:
		if is_charging:
			_cancel_charge()
		return

	var move_2d: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_xz := Vector3(move_2d.x, 0.0, move_2d.y)
	_update_aim(move_xz)

	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if kick_anim_timer > 0.0:
		kick_anim_timer = maxf(0.0, kick_anim_timer - delta)
	if _skid_dust_timer > 0.0:
		_skid_dust_timer = maxf(0.0, _skid_dust_timer - delta)

	# Interact with nearby portable phone (E / F)!
	if Input.is_action_just_pressed("interact"):
		call_nearby_phone()

	# Hop-Dash impulse blended smoothly into AccelerationEngine!
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0 and dash_timer <= 0.0:
		dash_dir = move_xz.normalized() if move_xz.length() > 0.1 else aim_dir
		dash_timer = DASH_DURATION
		dash_cooldown = DASH_COOLDOWN
		accel.apply_impulse(dash_dir * DASH_IMPULSE)
		_squash = Vector3(1.22, 0.78, 1.22)
		AudioManager.play_sfx("dash", randf_range(0.95, 1.15), -5.0)
		_spawn_dust(global_position + Vector3(0, 0.15, 0))

	# Charge / Release Spring Mega-Kick!
	if Input.is_action_just_pressed("kick"):
		is_charging = true
		charge_time = 0.0
		AudioManager.start_charge_hum()
	if is_charging:
		if Input.is_action_pressed("kick"):
			charge_time = minf(MAX_CHARGE, charge_time + delta)
			AudioManager.update_charge_hum(charge_time / MAX_CHARGE)
		else:
			perform_kick(charge_time / MAX_CHARGE)

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = accel.step_xz(dash_dir, delta, 1.65)
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.045
			_spawn_dust(global_position + Vector3(0, 0.14, 0))
	else:
		var spd_mult: float = CHARGE_MOVE_MULT if is_charging else 1.0
		velocity = accel.step_xz(move_xz, delta, spd_mult)

	if accel.is_skidding and _skid_dust_timer <= 0.0:
		_skid_dust_timer = 0.07
		_spawn_dust(global_position + Vector3(0, 0.12, 0))

	move_and_slide()
	global_position.y = 0.0
	_soft_nudge_kickables(delta)
	_update_animation(delta, move_xz)


func call_nearby_phone() -> String:
	var tree: SceneTree = get_tree()
	if tree == null:
		return ""
	for node in tree.get_nodes_in_group("portable_phones"):
		if node is PortablePhone3D and node.global_position.distance_to(global_position) <= PortablePhone3D.INTERACT_RANGE:
			return node.try_call_mom()
	return ""


func _update_aim(move_xz: Vector3) -> void:
	if _using_mouse_aim and DisplayServer.get_name() != "headless":
		var vp: Viewport = get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam != null:
			var mpos: Vector2 = vp.get_mouse_position()
			var origin: Vector3 = cam.project_ray_origin(mpos)
			var dir: Vector3 = cam.project_ray_normal(mpos)
			var hit = Plane(Vector3.UP, 0.0).intersects_ray(origin, dir)
			if hit != null:
				var diff: Vector3 = (hit as Vector3) - global_position
				diff.y = 0.0
				if diff.length() > 0.25:
					aim_dir = diff.normalized()
		if move_xz.length() > 0.35 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_using_mouse_aim = false
			aim_dir = move_xz.normalized()
	elif move_xz.length() > 0.1:
		aim_dir = move_xz.normalized()


func _cancel_charge() -> void:
	is_charging = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()


func perform_kick(charge_ratio: float, forced_dir: Vector3 = Vector3.ZERO) -> int:
	is_charging = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()

	var ratio: float = clampf(charge_ratio, 0.0, 1.0)
	var flat := Vector3(forced_dir.x, 0.0, forced_dir.z)
	var dir: Vector3 = flat.normalized() if flat.length() > 0.01 else aim_dir
	aim_dir = dir
	var is_charged: bool = ratio >= 0.25
	var base_power: float = lerpf(CHARGE_POWER_MIN, CHARGE_POWER_MAX, ratio) if is_charged else TAP_POWER
	# Running start momentum bonus from AccelerationEngine!
	var power: float = base_power * accel.get_kick_momentum_mult()

	kick_anim_timer = 0.26
	_squash = Vector3(1.2, 0.84, 1.2) if is_charged else Vector3(1.1, 0.92, 1.1)

	if is_charged:
		AudioManager.play_sfx("kick_heavy", randf_range(0.95, 1.08), -2.0)
	else:
		AudioManager.play_sfx("kick_light", randf_range(0.94, 1.12), -3.0)

	var hit_count: int = 0
	var tree: SceneTree = get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("kickables"):
			if not (node is KickableObject3D):
				continue
			var obj: KickableObject3D = node
			if obj.state != KickableObject3D.State.INSIDE:
				continue
			var offset: Vector3 = obj.global_position - global_position
			offset.y = 0.0
			var dist: float = offset.length()
			if dist > KICK_REACH + obj.radius:
				continue
			var in_cone: bool = dist <= 0.90 or offset.normalized().dot(dir) >= 0.15
			if in_cone:
				var kick_vec: Vector3 = dir
				if dist > 0.15:
					kick_vec = (dir * 0.80 + offset.normalized() * 0.20).normalized()
				obj.receive_kick(kick_vec, power, is_charged)
				_spawn_kick_burst(global_position + kick_vec * minf(dist, 0.95) + Vector3(0, 0.45, 0), kick_vec, is_charged)
				hit_count += 1

	if hit_count == 0:
		_spawn_kick_burst(global_position + dir * 0.95 + Vector3(0, 0.45, 0), dir, is_charged)

	kicked.emit(is_charged, power, hit_count, dir)
	return hit_count


func _soft_nudge_kickables(delta: float) -> void:
	if velocity.length() < 0.8:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("kickables"):
		if not (node is KickableObject3D):
			continue
		var obj: KickableObject3D = node
		if obj.state != KickableObject3D.State.INSIDE or obj.was_kicked_timer > 0.2:
			continue
		var diff: Vector3 = obj.global_position - global_position
		diff.y = 0.0
		var min_d: float = obj.radius + 0.50
		var dist: float = diff.length()
		if dist > 0.01 and dist < min_d:
			obj.nudge_by_player(diff.normalized(), 5.5 * delta * 5.0)


func _spawn_kick_burst(pos: Vector3, dir: Vector3, is_charged: bool) -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var burst := KickBurst3D.new()
	burst.position = pos
	burst.setup(dir, is_charged)
	p.add_child(burst)


func _spawn_dust(pos: Vector3) -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var d := DustPuff3D.new()
	d.position = pos
	d.setup(Vector3(0, 0.9, 0), 0.24)
	p.add_child(d)


func _update_animation(delta: float, _move_xz: Vector3) -> void:
	_squash = AccelerationEngine.exp_damp_vec3(_squash, Vector3.ONE, 14.0, delta)
	_body.scale = _squash
	_body.rotation.y = AccelerationEngine.exp_damp_angle(_body.rotation.y, atan2(aim_dir.x, aim_dir.z), 16.0, delta)
	# Organic SM64 sprint lean forward & corner banking!
	_body.rotation.x = accel.lean_forward
	_body.rotation.z = accel.bank_roll

	if kick_anim_timer > 0.0:
		var prog: float = 1.0 - (kick_anim_timer / 0.26)
		var ext: float = sin(prog * PI)
		_spring_pivot.rotation.x = -1.35 * ext
		_spring_coils.scale.y = 1.0 + 1.1 * ext
		_giant_shoe.position.y = -0.34 - 0.36 * ext
		_giant_shoe.scale = Vector3.ONE * (1.0 + 0.38 * ext)
		_left_arm.rotation.x = -0.8 * ext
		_right_arm.rotation.x = 0.7 * ext
		_set_spring_glow(ext * 0.9, Color(1.0, 0.85, 0.2))
	elif is_charging:
		var r: float = charge_time / MAX_CHARGE
		_spring_pivot.rotation.x = 0.95 * r
		_spring_coils.scale.y = maxf(0.42, 1.0 - 0.56 * r)
		_giant_shoe.position.y = -0.34 + 0.16 * r
		_giant_shoe.scale = Vector3.ONE * (1.0 + 0.18 * r)
		_body.position.y = -0.14 * r
		var glow_col: Color = Color(1.0, 0.88, 0.22) if r < 0.72 else Color(1.0, 0.28, 0.18)
		_set_spring_glow(r, glow_col)
		_charge_ring.visible = true
		_charge_ring.scale = Vector3.ONE * (0.65 + r * 0.8)
		_charge_mat.albedo_color = glow_col
		_charge_mat.emission = glow_col
	elif accel.speed > 0.28 or dash_timer > 0.0:
		_anim_time += delta * (9.5 + accel.speed_ratio * 6.5)
		var swing: float = sin(_anim_time) * minf(1.0, accel.speed_ratio + 0.2)
		_body.position.y = absf(swing) * 0.14
		_left_leg.rotation.x = swing * 0.65
		_spring_pivot.rotation.x = -swing * 0.55
		_spring_coils.scale.y = 1.0 + absf(swing) * 0.14
		_giant_shoe.position.y = -0.34
		_giant_shoe.scale = Vector3.ONE
		_left_arm.rotation.x = -swing * 0.6
		_right_arm.rotation.x = swing * 0.6
		_set_spring_glow(accel.sprint_ratio * 0.35, Color(1.0, 0.86, 0.25))
		_charge_ring.visible = false
	else:
		_anim_time += delta * 4.5
		_body.position.y = sin(_anim_time) * 0.045
		_left_leg.rotation.x = AccelerationEngine.exp_damp(_left_leg.rotation.x, 0.0, 12.0, delta)
		_spring_pivot.rotation.x = AccelerationEngine.exp_damp(_spring_pivot.rotation.x, 0.0, 12.0, delta)
		_spring_coils.scale.y = 1.0 + sin(_anim_time) * 0.06
		_giant_shoe.position.y = -0.34
		_giant_shoe.scale = Vector3.ONE
		_left_arm.rotation.x = AccelerationEngine.exp_damp(_left_arm.rotation.x, 0.0, 12.0, delta)
		_right_arm.rotation.x = AccelerationEngine.exp_damp(_right_arm.rotation.x, 0.0, 12.0, delta)
		_set_spring_glow(0.0, Color.BLACK)
		_charge_ring.visible = false

	for i in range(_aim_dots.size()):
		var dist: float = 0.82 + float(i) * 0.42
		_aim_dots[i].position = aim_dir * dist + Vector3(0, 0.06, 0)
		_aim_dots[i].scale = Vector3.ONE * (1.25 if is_charging else 0.9)


func _set_spring_glow(strength: float, col: Color) -> void:
	for sm in _spring_mats:
		var m: StandardMaterial3D = sm as StandardMaterial3D
		if m == null:
			continue
		if strength > 0.05:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = strength * 1.65
			m.albedo_color = col.lerp(Color.WHITE, 0.35)
		else:
			m.emission_enabled = false
			m.albedo_color = Color(0.86, 0.90, 0.96)
