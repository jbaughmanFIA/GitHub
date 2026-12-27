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
const DOUBLE_LMB_WINDOW: float = 0.28

var accel := AccelerationEngine.new()
var aim_dir: Vector3 = Vector3(1, 0, 0)
var is_charging: bool = false
var charge_time: float = 0.0
var kick_anim_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var dash_dir: Vector3 = Vector3(1, 0, 0)
var controls_enabled: bool = true

# Mouse & controller tracking state
var _mouse_move_held: bool = false
var _mouse_kick_held: bool = false
var _has_mouse_target: bool = false
var _mouse_move_target: Vector3 = Vector3.ZERO
var _mouse_cursor_world: Vector3 = Vector3.ZERO
var _has_mouse_cursor: bool = false
var _pending_phone_call: bool = false
var _last_lmb_time_sec: float = -10.0
var _waypoint_pulse: float = 0.0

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
var _waypoint_ring: MeshInstance3D
var _waypoint_mat: StandardMaterial3D

var _anim_time: float = 0.0
var _dust_timer: float = 0.0
var _skid_dust_timer: float = 0.0
var _squash: Vector3 = Vector3.ONE


func _ready() -> void:
	collision_layer = 8  # Layer 4: player
	collision_mask = 1 | 2 | 16  # walls + window_blocker + sofa_stand (never snags on clutter!)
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
	_mouse_move_held = false
	_mouse_kick_held = false
	_has_mouse_target = false
	_pending_phone_call = false
	_squash = Vector3.ONE
	if _waypoint_ring != null:
		_waypoint_ring.visible = false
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

	# World-space glowing floor waypoint ring for mouse click-to-move!
	_waypoint_ring = MeshInstance3D.new()
	_waypoint_ring.top_level = true
	var wt := TorusMesh.new()
	wt.inner_radius = 0.32
	wt.outer_radius = 0.44
	wt.rings = 24
	wt.ring_segments = 10
	_waypoint_ring.mesh = wt
	_waypoint_mat = N64MeshFactory.make_mat(Color(0.28, 0.96, 0.90, 0.85), "", 0.2, 0.0, Color(0.20, 0.90, 0.85), true, Vector3.ONE, false)
	_waypoint_ring.material_override = _waypoint_mat
	_waypoint_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waypoint_ring.visible = false
	add_child(_waypoint_ring)


func project_mouse_to_floor(screen_pos: Vector2) -> Variant:
	if DisplayServer.get_name() == "headless":
		return null
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam == null:
		return null
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, dir)


func set_mouse_cursor_world(world_pos: Vector3) -> void:
	_mouse_cursor_world = Vector3(world_pos.x, 0.0, world_pos.z)
	_has_mouse_cursor = true
	var diff: Vector3 = _mouse_cursor_world - global_position
	diff.y = 0.0
	if diff.length() > 0.25:
		aim_dir = diff.normalized()


func set_mouse_move_target(world_pos: Vector3, pending_phone: bool = false) -> void:
	_mouse_move_target = Vector3(world_pos.x, 0.0, world_pos.z)
	_has_mouse_target = true
	_pending_phone_call = pending_phone
	_mouse_cursor_world = _mouse_move_target
	_has_mouse_cursor = true
	if _waypoint_ring != null:
		_waypoint_ring.global_position = Vector3(_mouse_move_target.x, 0.05, _mouse_move_target.z)
		_waypoint_ring.visible = true
		if _waypoint_mat != null:
			var col: Color = Color(1.0, 0.88, 0.24, 0.90) if pending_phone else Color(0.28, 0.96, 0.90, 0.85)
			_waypoint_mat.albedo_color = col
			_waypoint_mat.emission = col


func handle_world_left_click(world_pos: Vector3) -> String:
	var click_xz := Vector3(world_pos.x, 0.0, world_pos.z)
	var tree: SceneTree = get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("portable_phones"):
			if node is PortablePhone3D:
				var ppos := Vector3(node.global_position.x, 0.0, node.global_position.z)
				if ppos.distance_to(click_xz) <= 1.2:
					if ppos.distance_to(Vector3(global_position.x, 0.0, global_position.z)) <= PortablePhone3D.INTERACT_RANGE:
						node.try_call_mom()
						return "phone_called"
					set_mouse_move_target(ppos, true)
					return "phone_walking"

	if GameState.mouse_move_mode == "follow":
		set_mouse_cursor_world(click_xz)
		trigger_dash(click_xz - global_position)
		return "dash"

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if (now_sec - _last_lmb_time_sec) <= DOUBLE_LMB_WINDOW:
		trigger_dash(click_xz - global_position)
	_last_lmb_time_sec = now_sec
	_mouse_move_held = true
	set_mouse_move_target(click_xz, false)
	return "move"


func release_world_left_click() -> void:
	_mouse_move_held = false


func handle_world_right_click(world_pos: Vector3) -> String:
	var click_xz := Vector3(world_pos.x, 0.0, world_pos.z)
	set_mouse_cursor_world(click_xz)
	_mouse_kick_held = true
	is_charging = true
	charge_time = 0.0
	AudioManager.start_charge_hum()
	return "kick_charge"


func release_world_right_click() -> int:
	if _mouse_kick_held:
		_mouse_kick_held = false
		if is_charging:
			return perform_kick(charge_time / MAX_CHARGE)
	return 0


func request_call_mom_from_ui() -> String:
	var tree: SceneTree = get_tree()
	if tree == null:
		return ""
	for node in tree.get_nodes_in_group("portable_phones"):
		if node is PortablePhone3D:
			return handle_world_left_click(node.global_position)
	return ""


func trigger_dash(dir_xz: Vector3) -> bool:
	if dash_cooldown > 0.0 or dash_timer > 0.0:
		return false
	var flat := Vector3(dir_xz.x, 0.0, dir_xz.z)
	dash_dir = flat.normalized() if flat.length() > 0.1 else aim_dir
	dash_timer = DASH_DURATION
	dash_cooldown = DASH_COOLDOWN
	accel.apply_impulse(dash_dir * DASH_IMPULSE)
	_squash = Vector3(1.22, 0.78, 1.22)
	AudioManager.play_sfx("dash", randf_range(0.95, 1.15), -5.0)
	_spawn_dust(global_position + Vector3(0, 0.15, 0))
	return true


func _is_mouse_over_gui() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	return vp.gui_get_hovered_control() != null


func _unhandled_input(event: InputEvent) -> void:
	# Device auto-detection for adaptive HUD/phone prompts
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.25):
		GameState.set_active_input_device("gamepad")
		_has_mouse_target = false
		_mouse_move_held = false
		_pending_phone_call = false
	elif event is InputEventKey and not (event as InputEventKey).echo:
		GameState.set_active_input_device("keyboard")
	elif event is InputEventMouseMotion:
		GameState.set_active_input_device("mouse")
		if controls_enabled and not GameState.paused and GameState.stage_active:
			var hit = project_mouse_to_floor(event.position)
			if hit != null:
				set_mouse_cursor_world(hit as Vector3)

	if not controls_enabled or GameState.paused or not GameState.stage_active:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		GameState.set_active_input_device("mouse")
		# Always honor button releases even if cursor drifted onto a HUD element!
		if not mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				release_world_left_click()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				release_world_right_click()
			return

		# Ignore presses hovering over clickable UI buttons
		if _is_mouse_over_gui():
			return

		var hit = project_mouse_to_floor(mb.position)
		if hit == null:
			return
		var hit_pos: Vector3 = hit as Vector3

		if mb.button_index == MOUSE_BUTTON_LEFT:
			handle_world_left_click(hit_pos)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			handle_world_right_click(hit_pos)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			set_mouse_cursor_world(hit_pos)
			trigger_dash(hit_pos - global_position)


func _physics_process(delta: float) -> void:
	if not controls_enabled or GameState.paused or not GameState.stage_active:
		if is_charging:
			_cancel_charge()
		return

	# Read gamepad left stick / D-Pad / WASD / Arrows
	var stick_2d: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_xz := Vector3.ZERO

	if stick_2d.length() > 0.1:
		_has_mouse_target = false
		_pending_phone_call = false
		_mouse_move_held = false
		move_xz = Vector3(stick_2d.x, 0.0, stick_2d.y)
		if GameState.active_input_device != "mouse":
			aim_dir = move_xz.normalized()
	else:
		# Live cursor refresh while holding LMB or in Follow Cursor mode
		if DisplayServer.get_name() != "headless" and (_mouse_move_held or (GameState.mouse_move_mode == "follow" and GameState.active_input_device == "mouse")):
			var vp: Viewport = get_viewport()
			if vp != null:
				var live_hit = project_mouse_to_floor(vp.get_mouse_position())
				if live_hit != null:
					set_mouse_cursor_world(live_hit as Vector3)

		if _pending_phone_call and _has_mouse_target:
			var pdiff: Vector3 = _mouse_move_target - global_position
			pdiff.y = 0.0
			if pdiff.length() <= PortablePhone3D.INTERACT_RANGE * 0.88:
				call_nearby_phone()
				_pending_phone_call = false
				_has_mouse_target = false
			else:
				move_xz = pdiff.normalized()
		elif GameState.mouse_move_mode == "click" and (_mouse_move_held or _has_mouse_target):
			var target: Vector3 = _mouse_cursor_world if _mouse_move_held else _mouse_move_target
			var diff: Vector3 = target - global_position
			diff.y = 0.0
			var dist: float = diff.length()
			if dist > 0.42:
				move_xz = diff.normalized() * clampf(dist / 1.1, 0.35, 1.0)
				if not is_charging:
					aim_dir = diff.normalized()
			elif not _mouse_move_held:
				_has_mouse_target = false
		elif GameState.mouse_move_mode == "follow" and _has_mouse_cursor and GameState.active_input_device == "mouse":
			var fdiff: Vector3 = _mouse_cursor_world - global_position
			fdiff.y = 0.0
			var fdist: float = fdiff.length()
			if not is_charging and fdist > 0.95:
				move_xz = fdiff.normalized() * clampf((fdist - 0.95) / 1.4, 0.25, 1.0)

	# Optional twin-stick Right Analog Stick aiming!
	var joypads: Array[int] = Input.get_connected_joypads()
	if not joypads.is_empty():
		var jid: int = joypads[0]
		var rx: float = Input.get_joy_axis(jid, JOY_AXIS_RIGHT_X)
		var ry: float = Input.get_joy_axis(jid, JOY_AXIS_RIGHT_Y)
		var rstick := Vector2(rx, ry)
		if rstick.length() > 0.28:
			aim_dir = Vector3(rstick.x, 0.0, rstick.y).normalized()
			GameState.set_active_input_device("gamepad")

	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if kick_anim_timer > 0.0:
		kick_anim_timer = maxf(0.0, kick_anim_timer - delta)
	if _skid_dust_timer > 0.0:
		_skid_dust_timer = maxf(0.0, _skid_dust_timer - delta)

	# Interact (Keyboard E/F or Controller X/Y)
	if Input.is_action_just_pressed("interact"):
		call_nearby_phone()

	# Dash (Keyboard Shift/K/X or Controller B/LB/LT)
	if Input.is_action_just_pressed("dash"):
		trigger_dash(move_xz if move_xz.length() > 0.1 else aim_dir)

	# Charge / Release Spring Mega-Kick (Mouse RMB OR Keyboard/Controller kick action)
	if Input.is_action_just_pressed("kick") and not _mouse_kick_held:
		is_charging = true
		charge_time = 0.0
		AudioManager.start_charge_hum()
	if is_charging:
		if _mouse_kick_held or Input.is_action_pressed("kick"):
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
	_update_waypoint_ring(delta)


func _update_waypoint_ring(delta: float) -> void:
	if _waypoint_ring == null:
		return
	var show_ring: bool = _has_mouse_target or (_mouse_move_held and GameState.mouse_move_mode == "click")
	_waypoint_ring.visible = show_ring
	if show_ring:
		_waypoint_pulse += delta * 6.5
		var pos: Vector3 = _mouse_cursor_world if (_mouse_move_held and not _pending_phone_call) else _mouse_move_target
		_waypoint_ring.global_position = Vector3(pos.x, 0.05, pos.z)
		var s: float = 0.92 + sin(_waypoint_pulse) * 0.14
		_waypoint_ring.scale = Vector3(s, 1.0, s)


func call_nearby_phone() -> String:
	var tree: SceneTree = get_tree()
	if tree == null:
		return ""
	for node in tree.get_nodes_in_group("portable_phones"):
		if node is PortablePhone3D and node.global_position.distance_to(global_position) <= PortablePhone3D.INTERACT_RANGE:
			return node.try_call_mom()
	return ""


func _cancel_charge() -> void:
	is_charging = false
	_mouse_kick_held = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()


func perform_kick(charge_ratio: float, forced_dir: Vector3 = Vector3.ZERO) -> int:
	is_charging = false
	_mouse_kick_held = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()

	var ratio: float = clampf(charge_ratio, 0.0, 1.0)
	var flat := Vector3(forced_dir.x, 0.0, forced_dir.z)
	var dir: Vector3 = flat.normalized() if flat.length() > 0.01 else aim_dir
	aim_dir = dir
	var is_charged: bool = ratio >= 0.25
	var base_power: float = lerpf(CHARGE_POWER_MIN, CHARGE_POWER_MAX, ratio) if is_charged else TAP_POWER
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
		if obj.state != KickableObject3D.State.INSIDE or obj.was_kicked_timer > 0.2 or obj.is_vase_on_stand():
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
