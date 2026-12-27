class_name KickableObject3D
extends CharacterBody3D

signal cleaned_through_window(obj: KickableObject3D, window_pos: Vector3)
signal bowling_impact(world_pos: Vector3, intensity: float)
signal kitten_launched(origin_pos: Vector3, launch_dir: Vector3)
signal golden_cart_popped(world_pos: Vector3)
signal vase_knocked_off_stand(world_pos: Vector3)
signal vase_broken(vase: KickableObject3D, smash_pos: Vector3, wall_normal: Vector3)
signal golden_egg_kicked(egg: KickableObject3D, origin_pos: Vector3, kick_dir: Vector3)

enum State { INSIDE, EXITING, OUTSIDE }
enum VaseState { NONE, ON_STAND, KNOCKING_OFF, ON_FLOOR, BROKEN }

const GRAVITY: float = 28.0
const PARACHUTE_GRAVITY: float = 6.5
const STAND_TOP_Y: float = 0.74
const TV_CHANNELS: Array[String] = [
	"res://assets/textures/tv_screen_0.png",
	"res://assets/textures/tv_screen_1.png",
	"res://assets/textures/tv_screen_2.png",
	"res://assets/textures/tv_screen_3.png",
]

var type_id: String = "soccer_ball"
var display_name: String = "Soccer Ball"
var category: String = "ball"
var mass: float = 1.0
var radius: float = 0.4
var friction: float = 4.5
var restitution: float = 0.7
var points: int = 100
var is_pet: bool = false
var is_bonus_only: bool = false
var kick_resist: float = 0.3

var state: State = State.INSIDE
var vase_state: VaseState = VaseState.NONE
var vase_armed_to_break: bool = false
var vel_xz: Vector3 = Vector3.ZERO
var height_y: float = 0.0
var vel_y: float = 0.0
var spin_vel: Vector3 = Vector3.ZERO
var was_kicked_timer: float = 0.0
var charged_kick_flag: bool = false
var kittens_spawned: int = 0
var tv_channel: int = 0
var tv_cart_popped: bool = false
var kick_origin_pos: Vector3 = Vector3.ZERO
var bounced_wall_count: int = 0

var _exit_elapsed: float = 0.0
var _bounce_sfx_cd: float = 0.0
var _wander_timer: float = 0.0
var _wander_dir: Vector3 = Vector3.ZERO
var _home_yard_pos: Vector3 = Vector3.ZERO
var _squash: Vector3 = Vector3.ONE
var _last_hit_id: int = 0
var _last_hit_cd: float = 0.0
var _screen_mat: StandardMaterial3D = null
var _shadow_mesh: MeshInstance3D = null
var _egg_halo: Node3D = null
var _prompt_label: Label3D = null
var _egg_pulse_t: float = 0.0
var _vase_off_stand_timer: float = 0.0
var _golden_egg_activated: bool = false
var _anim_t: float = 0.0
var _pet_accel := AccelerationEngine.new()

@onready var model_pivot: Node3D = $ModelPivot
@onready var parachute_node: Node3D = $ParachuteNode
@onready var col_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("kickables")
	_pet_accel.accel_rate = 9.0
	_pet_accel.decel_rate = 8.0
	_pet_accel.turn_traction = 6.5
	_build_shadow()
	_update_collision_layers()


func _build_shadow() -> void:
	if _shadow_mesh != null:
		return
	_shadow_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 1.08
	cyl.bottom_radius = radius * 1.08
	cyl.height = 0.02
	cyl.radial_segments = 20
	_shadow_mesh.mesh = cyl
	_shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.04, 0.12, 0.34)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mesh.material_override = mat
	_shadow_mesh.position = Vector3(0, 0.02, 0)
	add_child(_shadow_mesh)


func _ensure_prompt_label() -> void:
	if _prompt_label != null:
		return
	_prompt_label = Label3D.new()
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.font_size = 30
	_prompt_label.pixel_size = 0.0068
	_prompt_label.position = Vector3(0, 1.55, 0)
	_prompt_label.outline_modulate = Color(0.10, 0.06, 0.18)
	_prompt_label.outline_size = 9
	_prompt_label.visible = false
	add_child(_prompt_label)


func is_vase_on_stand() -> bool:
	return type_id == "vase" and vase_state == VaseState.ON_STAND


func consume_golden_egg() -> void:
	_golden_egg_activated = true
	state = State.OUTSIDE
	vel_xz = Vector3.ZERO
	vel_y = 0.0
	visible = false
	if _prompt_label != null:
		_prompt_label.visible = false
	_update_collision_layers()


func setup(obj_type: String, bonus_only: bool = false, starts_on_stand: bool = false) -> void:
	type_id = obj_type
	is_bonus_only = bonus_only
	var def: Dictionary = LevelData.OBJECT_CATALOG.get(obj_type, LevelData.OBJECT_CATALOG["soccer_ball"])
	display_name = str(def.get("name", obj_type))
	category = str(def.get("category", "toy"))
	mass = float(def.get("mass", 1.0))
	radius = float(def.get("radius", 0.4))
	friction = float(def.get("friction", 4.5))
	restitution = float(def.get("restitution", 0.6))
	points = int(def.get("points", 100))
	is_pet = bool(def.get("is_pet", false))
	kick_resist = float(def.get("kick_resist", 0.3))

	vase_state = VaseState.NONE
	vase_armed_to_break = false
	_vase_off_stand_timer = 0.0
	_golden_egg_activated = false
	_egg_pulse_t = 0.0
	height_y = 0.0
	vel_y = 0.0
	if type_id == "vase":
		vase_state = VaseState.ON_STAND if starts_on_stand else VaseState.ON_FLOOR
		if starts_on_stand:
			height_y = STAND_TOP_Y

	if model_pivot == null:
		model_pivot = $ModelPivot
	if parachute_node == null:
		parachute_node = $ParachuteNode
	if col_shape == null:
		col_shape = $CollisionShape3D

	for c in model_pivot.get_children():
		c.queue_free()
	var built: Dictionary = N64MeshFactory.build_object_mesh(type_id)
	model_pivot.add_child(built["root"])
	_screen_mat = built.get("screen_mat", null)
	_egg_halo = built.get("halo", null)

	for c in parachute_node.get_children():
		c.queue_free()
	parachute_node.add_child(N64MeshFactory.build_parachute())
	parachute_node.visible = false

	var sph := SphereShape3D.new()
	sph.radius = radius
	col_shape.shape = sph
	col_shape.position = Vector3(0, radius, 0)

	_build_shadow()
	if _shadow_mesh:
		(_shadow_mesh.mesh as CylinderMesh).top_radius = radius * 1.08
		(_shadow_mesh.mesh as CylinderMesh).bottom_radius = radius * 1.08
		_shadow_mesh.position.y = (STAND_TOP_Y + 0.008) if is_vase_on_stand() else 0.02

	if type_id == "vase" or type_id == "golden_egg":
		_ensure_prompt_label()
		_prompt_label.visible = (type_id == "golden_egg")
	elif _prompt_label != null:
		_prompt_label.visible = false

	_wander_timer = randf_range(0.4, 1.8)
	_update_collision_layers()


func _update_collision_layers() -> void:
	if state != State.INSIDE:
		collision_layer = 0
		collision_mask = 0
		return
	collision_layer = 4  # Layer 3: kickables
	if was_kicked_timer > 0.0 and vase_state != VaseState.ON_STAND and vase_state != VaseState.KNOCKING_OFF and type_id != "golden_egg":
		# Bypass Layer 2 (window_blocker) so kicked objects hit HouseWindow3D Area3D!
		collision_mask = 1 | 4
	else:
		# Calm objects, knocking vases, golden eggs & wandering pets cannot slip out broken windows on their own
		collision_mask = 1 | 2 | 4


func receive_kick(dir_xz: Vector3, power: float, is_charged: bool) -> void:
	if state != State.INSIDE:
		return
	var flat := Vector3(dir_xz.x, 0.0, dir_xz.z)
	var norm_dir: Vector3 = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var eff_power: float = power / sqrt(maxf(0.35, mass))
	if not is_charged and mass >= 2.2:
		eff_power *= 0.56
	elif is_charged and mass >= 2.0:
		eff_power *= 1.18

	if type_id == "golden_egg":
		if _golden_egg_activated:
			return
		_golden_egg_activated = true
		golden_egg_kicked.emit(self, global_position, norm_dir)
		return

	if type_id == "vase" and vase_state == VaseState.ON_STAND:
		_knock_vase_off_stand(norm_dir, eff_power)
		return

	if type_id == "vase" and (vase_state == VaseState.ON_FLOOR or (vase_state == VaseState.KNOCKING_OFF and _vase_off_stand_timer >= 0.22)):
		vase_state = VaseState.ON_FLOOR
		vase_armed_to_break = true

	kick_origin_pos = global_position
	bounced_wall_count = 0
	vel_xz = norm_dir * maxf(eff_power, vel_xz.length() * 0.45)
	vel_y = (8.8 if is_charged else 5.8) / pow(maxf(0.4, mass), 0.35)
	spin_vel = Vector3(
		randf_range(-5.0, 5.0),
		(8.5 if norm_dir.x >= 0 else -8.5) / sqrt(maxf(0.5, mass)),
		randf_range(-5.0, 5.0)
	)
	if category == "furniture":
		spin_vel *= 0.35
	was_kicked_timer = 2.6
	charged_kick_flag = is_charged
	_squash = Vector3(1.28, 0.72, 1.28)
	_update_collision_layers()

	if is_pet:
		AudioManager.play_sfx("pet_boing", randf_range(0.94, 1.18), -3.0)

	# EASTER EGG: Kick the cat -> kitten shoots out of its behind!
	if type_id == "cat" and kittens_spawned < 3:
		kittens_spawned += 1
		var back_origin: Vector3 = global_position - norm_dir * 0.78
		back_origin.y = 0.0
		kitten_launched.emit(back_origin, -norm_dir)

	# EASTER EGG: Kick CRT TV -> cycles retro channel & pops Golden 64-Bit Cart on charged kick!
	if type_id == "tv_crt":
		tv_channel = (tv_channel + 1) % TV_CHANNELS.size()
		if _screen_mat != null and ResourceLoader.exists(TV_CHANNELS[tv_channel]):
			_screen_mat.albedo_texture = load(TV_CHANNELS[tv_channel])
		if is_charged and not tv_cart_popped:
			tv_cart_popped = true
			golden_cart_popped.emit(global_position + Vector3(0, 1.1, 0))


func _knock_vase_off_stand(norm_dir: Vector3, eff_power: float) -> void:
	vase_state = VaseState.KNOCKING_OFF
	_vase_off_stand_timer = 0.0
	vase_armed_to_break = false
	vel_xz = norm_dir * clampf(eff_power * 0.52, 4.4, 6.8)
	vel_y = 4.6
	spin_vel = Vector3(randf_range(-5.5, 5.5), randf_range(-7.5, 7.5), randf_range(-5.5, 5.5))
	was_kicked_timer = 1.4
	_squash = Vector3(1.22, 0.78, 1.22)
	_update_collision_layers()
	vase_knocked_off_stand.emit(global_position + Vector3(0, STAND_TOP_Y, 0))


func bounce_off_window(outward_normal: Vector3) -> void:
	vel_xz = vel_xz.bounce(outward_normal) * maxf(0.45, restitution * 0.72)
	vel_xz -= outward_normal * 1.1
	vel_y = maxf(vel_y, 3.8)
	charged_kick_flag = false
	bounced_wall_count += 1
	_squash = Vector3(0.76, 1.28, 0.76)


func launch_through_window(win_pos: Vector3, outward_normal: Vector3) -> void:
	if state != State.INSIDE:
		return
	if type_id == "vase":
		vase_state = VaseState.NONE
		vase_armed_to_break = false
	if _prompt_label != null:
		_prompt_label.visible = false
	state = State.EXITING
	_exit_elapsed = 0.0
	_update_collision_layers()
	global_position = Vector3(win_pos.x, 0.0, win_pos.z) + outward_normal * 0.35
	reset_physics_interpolation()
	var out_speed: float = clampf(vel_xz.length() * 0.52, 4.4, 7.6)
	var scatter: float = randf_range(-0.32, 0.32)
	vel_xz = outward_normal.rotated(Vector3.UP, scatter) * out_speed
	height_y = maxf(height_y, 0.9)
	if is_pet:
		vel_y = 7.4 if type_id != "kitten" else 8.2
		parachute_node.visible = true
		spin_vel = Vector3.ZERO
		model_pivot.rotation = Vector3(0, atan2(outward_normal.x, outward_normal.z), 0)
	else:
		vel_y = 6.2
		spin_vel = Vector3(randf_range(-7.0, 7.0), randf_range(-9.0, 9.0), randf_range(-6.0, 6.0))
	cleaned_through_window.emit(self, win_pos + Vector3(0, 1.1, 0))


func nudge_by_player(push_dir_xz: Vector3, amount: float) -> void:
	if state != State.INSIDE:
		return
	var resist_scale: float = 1.0 - clampf(kick_resist * 0.65, 0.0, 0.85)
	vel_xz += Vector3(push_dir_xz.x, 0.0, push_dir_xz.z) * amount * resist_scale


func _physics_process(delta: float) -> void:
	if _bounce_sfx_cd > 0.0:
		_bounce_sfx_cd -= delta
	if _last_hit_cd > 0.0:
		_last_hit_cd -= delta

	_squash = AccelerationEngine.exp_damp_vec3(_squash, Vector3.ONE, 14.0, delta)

	if state == State.INSIDE:
		_process_inside(delta)
	elif state == State.EXITING:
		_process_exiting(delta)
	else:
		_process_outside(delta)

	_update_visuals(delta)


func _process_inside(delta: float) -> void:
	if vase_state == VaseState.ON_STAND:
		height_y = STAND_TOP_Y
		vel_y = 0.0
		vel_xz = Vector3.ZERO
		return

	if vase_state == VaseState.KNOCKING_OFF:
		_vase_off_stand_timer += delta
		if (_vase_off_stand_timer >= 0.14 and height_y <= 0.05) or _vase_off_stand_timer >= 0.40:
			vase_state = VaseState.ON_FLOOR
			_update_collision_layers()

	if was_kicked_timer > 0.0:
		was_kicked_timer = maxf(0.0, was_kicked_timer - delta)
		if was_kicked_timer <= 0.0:
			charged_kick_flag = false
			vase_armed_to_break = false
			_update_collision_layers()
	else:
		_update_collision_layers()

	if is_pet and was_kicked_timer <= 0.0 and height_y <= 0.05:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			if randf() < 0.35:
				_wander_dir = Vector3.ZERO
				_wander_timer = randf_range(0.5, 1.2)
			else:
				_wander_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
				_wander_timer = randf_range(0.9, 2.0)
		var spd: float = 1.65 if type_id != "hamster_ball" else 2.55
		if type_id == "kitten":
			spd = 2.1
		_pet_accel.max_speed = spd
		_pet_accel.velocity = vel_xz
		vel_xz = _pet_accel.step_xz(_wander_dir, delta, 1.0)
	else:
		var fric: float = friction * (0.35 if height_y > 0.12 else 1.0)
		var speed: float = vel_xz.length()
		if speed > 0.0:
			var drop: float = fric * delta
			vel_xz = Vector3.ZERO if speed <= drop else vel_xz * ((speed - drop) / speed)

	if height_y > 0.0 or vel_y > 0.0:
		vel_y -= GRAVITY * delta
		height_y += vel_y * delta
		if height_y <= 0.0:
			height_y = 0.0
			if vel_y < -2.2:
				vel_y = -vel_y * restitution * 0.62
				_squash = Vector3(1.22, 0.78, 1.22)
				_play_bounce(0.9 + restitution * 0.2, -9.0)
			else:
				vel_y = 0.0
				spin_vel *= 0.25

	# Swept XZ collision against walls & bowling collisions with other objects!
	var motion := Vector3(vel_xz.x, 0.0, vel_xz.z) * delta
	var col: KinematicCollision3D = move_and_collide(motion)
	global_position.y = 0.0
	if col != null:
		var n: Vector3 = col.get_normal()
		n.y = 0.0
		if n.length() > 0.01:
			n = n.normalized()
			var collider: Object = col.get_collider()
			if collider is KickableObject3D and collider != self:
				_handle_object_collision(collider as KickableObject3D, n)
			else:
				var hit_house_wall: bool = (collider is Node) and (collider as Node).is_in_group("house_walls")
				if type_id == "vase" and vase_state == VaseState.ON_FLOOR and vase_armed_to_break and hit_house_wall and vel_xz.length() >= 3.0:
					_shatter_vase_on_wall(n)
					return
				elif type_id == "vase" and vase_state == VaseState.KNOCKING_OFF:
					_play_bounce(1.32, -6.5)
					_squash = Vector3(0.84, 1.20, 0.84)
					vel_xz = vel_xz.bounce(n) * maxf(0.72, restitution)
					vel_xz.y = 0.0
				else:
					if vel_xz.length() > 3.6:
						_play_bounce(randf_range(0.85, 1.15), -8.0)
						_squash = Vector3(0.82, 1.22, 0.82)
						bounced_wall_count += 1
					vel_xz = vel_xz.bounce(n) * restitution
					vel_xz.y = 0.0


func _shatter_vase_on_wall(wall_normal: Vector3) -> void:
	vase_state = VaseState.BROKEN
	vase_armed_to_break = false
	state = State.OUTSIDE
	vel_xz = Vector3.ZERO
	vel_y = 0.0
	visible = false
	if _prompt_label != null:
		_prompt_label.visible = false
	_update_collision_layers()
	vase_broken.emit(self, global_position + Vector3(0, maxf(0.45, height_y + 0.35), 0), wall_normal)


func _handle_object_collision(other: KickableObject3D, normal: Vector3) -> void:
	if other.state != State.INSIDE:
		return
	if vel_xz.dot(normal) >= 0.0:
		return
	var oid: int = other.get_instance_id()
	if _last_hit_cd > 0.0 and _last_hit_id == oid:
		vel_xz = vel_xz.bounce(normal) * 0.6
		return
	_last_hit_id = oid
	_last_hit_cd = 0.08

	var my_speed: float = vel_xz.length()
	var impact_dir: Vector3 = -normal
	if my_speed > 2.5:
		if other.is_vase_on_stand():
			other._knock_vase_off_stand(impact_dir, my_speed * 0.8)
		else:
			var mass_ratio: float = clampf(mass / maxf(0.3, other.mass), 0.35, 3.2)
			var transfer: float = my_speed * (0.72 + 0.22 * mass_ratio)
			other.vel_xz += impact_dir * transfer
			other.vel_y = maxf(other.vel_y, 4.2)
			other.was_kicked_timer = 1.9
			if other.type_id == "vase" and other.vase_state == VaseState.ON_FLOOR and transfer >= 4.0:
				other.vase_armed_to_break = true
			if charged_kick_flag and mass >= 1.5:
				other.charged_kick_flag = true
			other._update_collision_layers()
			other._squash = Vector3(1.24, 0.78, 1.24)
		var retain: float = clampf(mass / (mass + other.mass * 0.85), 0.22, 0.86)
		vel_xz = vel_xz.slide(normal) * retain + normal * my_speed * 0.14
		vel_xz.y = 0.0
		bowling_impact.emit(global_position.lerp(other.global_position, 0.5) + Vector3(0, 0.4, 0), clampf(my_speed / 12.0, 0.2, 1.0))
		_play_bounce(randf_range(0.75, 1.08), -6.0)
	else:
		vel_xz = vel_xz.bounce(normal) * 0.65
		vel_xz.y = 0.0
		if not other.is_vase_on_stand():
			other.vel_xz += impact_dir * 1.4


func _process_exiting(delta: float) -> void:
	_exit_elapsed += delta
	global_position += Vector3(vel_xz.x, 0.0, vel_xz.z) * delta
	vel_xz *= pow(0.45 if is_pet else 0.55, delta)
	var grav: float = PARACHUTE_GRAVITY if (is_pet and vel_y < 0.8) else GRAVITY * 0.85
	vel_y -= grav * delta
	height_y += vel_y * delta
	if is_pet and parachute_node.visible:
		model_pivot.rotation.z = sin(_exit_elapsed * 6.5) * 0.22
		parachute_node.rotation.z = sin(_exit_elapsed * 6.5) * 0.16
	if height_y <= 0.0 and _exit_elapsed >= 0.40:
		height_y = 0.0
		vel_y = 0.0
		vel_xz = Vector3.ZERO
		spin_vel = Vector3.ZERO
		state = State.OUTSIDE
		parachute_node.visible = false
		model_pivot.rotation = Vector3(0, model_pivot.rotation.y, 0)
		_squash = Vector3(1.3, 0.72, 1.3)
		_home_yard_pos = global_position
		_spawn_landing_dust()


func _process_outside(delta: float) -> void:
	if is_pet:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			var target: Vector3 = _home_yard_pos + Vector3(randf_range(-0.9, 0.9), 0.0, randf_range(-0.9, 0.9))
			var diff: Vector3 = target - global_position
			_wander_dir = diff.normalized() if diff.length() > 0.2 else Vector3.ZERO
			_wander_timer = randf_range(0.8, 1.8)
		vel_xz = _wander_dir * 0.85
		global_position += vel_xz * delta


func _update_visuals(delta: float) -> void:
	model_pivot.position = Vector3(0, height_y, 0)
	model_pivot.scale = _squash
	if type_id == "golden_egg" and state == State.INSIDE:
		_egg_pulse_t += delta
		model_pivot.position.y = height_y + 0.10 + sin(_egg_pulse_t * 5.2) * 0.08
		model_pivot.rotation.y += delta * 2.6
		if _egg_halo != null:
			var hs: float = 0.95 + sin(_egg_pulse_t * 6.5) * 0.18
			_egg_halo.scale = Vector3(hs, 1.0, hs)
		if _prompt_label != null:
			_prompt_label.visible = true
			_prompt_label.text = "KICK GOLDEN EGG!"
			_prompt_label.modulate = Color(1.0, 0.92, 0.24)
			_prompt_label.position.y = 1.48 + sin(_egg_pulse_t * 5.2) * 0.08
	elif spin_vel.length() > 0.15 and not (is_pet and state == State.EXITING):
		model_pivot.rotation += spin_vel * delta
		if height_y <= 0.05 and vel_xz.length() < 1.2:
			spin_vel = Vector3.ZERO
			model_pivot.rotation.x = lerpf(model_pivot.rotation.x, 0.0, minf(1.0, delta * 10.0))
			model_pivot.rotation.z = lerpf(model_pivot.rotation.z, 0.0, minf(1.0, delta * 10.0))
	elif is_pet and state != State.EXITING and vel_xz.length() > 0.3:
		_anim_t += delta * (12.0 if type_id == "kitten" else 8.0)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(vel_xz.x, vel_xz.z), minf(1.0, delta * 8.0))
		model_pivot.position.y = height_y + absf(sin(_anim_t)) * 0.09

	if type_id == "vase" and _prompt_label != null:
		if state == State.INSIDE and (vase_state == VaseState.ON_STAND or vase_state == VaseState.ON_FLOOR):
			var player_near: bool = false
			var tree: SceneTree = get_tree()
			if tree != null:
				for n in tree.get_nodes_in_group("player"):
					if n is Node3D and n.global_position.distance_to(global_position) <= 3.0:
						player_near = true
						break
			if player_near:
				_egg_pulse_t += delta
				_prompt_label.visible = true
				if vase_state == VaseState.ON_STAND:
					_prompt_label.text = "KICK VASE OFF STAND!"
					_prompt_label.modulate = Color(0.68, 0.90, 1.0)
					_prompt_label.position.y = STAND_TOP_Y + 1.28 + sin(_egg_pulse_t * 5.0) * 0.06
				else:
					_prompt_label.text = "KICK INTO WALL!"
					_prompt_label.modulate = Color(1.0, 0.86, 0.36)
					_prompt_label.position.y = 1.38 + sin(_egg_pulse_t * 5.0) * 0.06
			else:
				_prompt_label.visible = false
		else:
			_prompt_label.visible = false

	if parachute_node.visible:
		parachute_node.position = Vector3(0, height_y + (0.68 if type_id != "kitten" else 0.48), 0)

	if _shadow_mesh:
		_shadow_mesh.position.y = (STAND_TOP_Y + 0.008) if is_vase_on_stand() else 0.02
		var eff_h: float = 0.0 if is_vase_on_stand() else height_y
		var s: float = clampf(1.0 - eff_h * 0.16, 0.4, 1.0)
		_shadow_mesh.scale = Vector3(s, 1.0, s)


func _spawn_landing_dust() -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var dust := DustPuff3D.new()
	dust.position = global_position + Vector3(0, 0.15, 0)
	dust.setup(Vector3(0, 0.8, 0), 0.34)
	p.add_child(dust)


func _play_bounce(pitch: float, vol_db: float) -> void:
	if _bounce_sfx_cd <= 0.0:
		_bounce_sfx_cd = 0.09
		AudioManager.play_sfx("bounce", pitch, vol_db)
