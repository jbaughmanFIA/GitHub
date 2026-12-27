class_name KickableObject
extends CharacterBody2D

signal cleaned_through_window(obj: KickableObject, window_pos: Vector2)
signal bowling_impact(world_pos: Vector2, intensity: float)

enum State { INSIDE, EXITING, OUTSIDE }

const PARACHUTE_TEX: Texture2D = preload("res://assets/sprites/objects/parachute.png")
const GRAVITY: float = 680.0
const PARACHUTE_GRAVITY: float = 155.0

var type_id: String = "soccer_ball"
var display_name: String = "Soccer Ball"
var category: String = "ball"
var mass: float = 1.0
var radius: float = 8.0
var friction: float = 120.0
var restitution: float = 0.7
var points: int = 100
var is_pet: bool = false
var kick_resist: float = 0.3

var state: State = State.INSIDE
var vel_xy: Vector2 = Vector2.ZERO
var z_height: float = 0.0
var vel_z: float = 0.0
var spin_speed: float = 0.0
var was_kicked_timer: float = 0.0
var charged_kick_flag: bool = false

var _exit_elapsed: float = 0.0
var _bounce_sfx_cd: float = 0.0
var _wander_timer: float = 0.0
var _wander_dir: Vector2 = Vector2.ZERO
var _anim_timer: float = 0.0
var _home_yard_pos: Vector2 = Vector2.ZERO
var _squash: Vector2 = Vector2.ONE
var _hframes: int = 1
var _last_hit_body_id: int = 0
var _last_hit_cd: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var parachute_sprite: Sprite2D = $ParachuteSprite
@onready var col_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("kickables")
	if parachute_sprite:
		parachute_sprite.texture = PARACHUTE_TEX
		parachute_sprite.visible = false
	_update_collision_layers()


func setup(obj_type: String) -> void:
	type_id = obj_type
	var def: Dictionary = LevelData.OBJECT_CATALOG.get(obj_type, LevelData.OBJECT_CATALOG["soccer_ball"])
	display_name = str(def.get("name", obj_type))
	category = str(def.get("category", "toy"))
	mass = float(def.get("mass", 1.0))
	radius = float(def.get("radius", 8.0))
	friction = float(def.get("friction", 120.0))
	restitution = float(def.get("restitution", 0.6))
	points = int(def.get("points", 100))
	is_pet = bool(def.get("is_pet", false))
	kick_resist = float(def.get("kick_resist", 0.3))
	_hframes = int(def.get("hframes", 1))

	if sprite == null:
		sprite = $Sprite2D
	if parachute_sprite == null:
		parachute_sprite = $ParachuteSprite
	if col_shape == null:
		col_shape = $CollisionShape2D

	var tex_path: String = str(def.get("sprite", ""))
	if tex_path != "" and ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	sprite.hframes = _hframes
	sprite.frame = 0

	var circle := CircleShape2D.new()
	circle.radius = radius
	col_shape.shape = circle

	parachute_sprite.texture = PARACHUTE_TEX
	parachute_sprite.visible = false

	_wander_timer = randf_range(0.4, 1.8)
	_update_collision_layers()
	queue_redraw()


func _update_collision_layers() -> void:
	if state != State.INSIDE:
		collision_layer = 0
		collision_mask = 0
		return
	collision_layer = 4  # Layer 3: kickables
	if was_kicked_timer > 0.0:
		# Kicked objects bypass Layer 2 (window_blocker) so they hit the HouseWindow Area2D!
		collision_mask = 1 | 4
	else:
		# Wandering pets / resting clutter cannot slip out broken windows on their own
		collision_mask = 1 | 2 | 4


func receive_kick(dir: Vector2, power: float, is_charged: bool) -> void:
	if state != State.INSIDE:
		return
	var norm_dir: Vector2 = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var effective_power: float = power / sqrt(maxf(0.35, mass))
	if not is_charged and mass >= 2.2:
		# Heavy furniture slides only a bit on a quick tap — charge up to rocket it!
		effective_power *= 0.58
	elif is_charged and mass >= 2.0:
		effective_power *= 1.18

	vel_xy = norm_dir * maxf(effective_power, vel_xy.length() * 0.45)
	vel_z = (210.0 if is_charged else 135.0) / pow(maxf(0.4, mass), 0.35)
	spin_speed = (10.0 if norm_dir.x >= 0 else -10.0) / sqrt(maxf(0.5, mass))
	if category == "furniture":
		spin_speed *= 0.4
	was_kicked_timer = 2.4
	charged_kick_flag = is_charged
	_squash = Vector2(1.32, 0.72)
	_update_collision_layers()

	if is_pet:
		AudioManager.play_sfx("pet_boing", randf_range(0.95, 1.18), -3.0)
		if _hframes >= 3:
			sprite.frame = 2


func bounce_off_window(outward_normal: Vector2) -> void:
	vel_xy = vel_xy.bounce(outward_normal) * maxf(0.45, restitution * 0.75)
	vel_xy -= outward_normal * 24.0
	vel_z = maxf(vel_z, 85.0)
	charged_kick_flag = false
	_squash = Vector2(0.75, 1.28)


func launch_through_window(win_pos: Vector2, outward_normal: Vector2) -> void:
	if state != State.INSIDE:
		return
	state = State.EXITING
	_exit_elapsed = 0.0
	z_index = 18
	_update_collision_layers()
	global_position = win_pos + outward_normal * 6.0
	var out_speed: float = clampf(vel_xy.length() * 0.65, 115.0, 175.0)
	var scatter: float = randf_range(-0.34, 0.34)
	vel_xy = outward_normal.rotated(scatter) * out_speed
	z_height = maxf(z_height, 14.0)
	if is_pet:
		vel_z = 165.0
		parachute_sprite.visible = true
		spin_speed = 0.0
		sprite.rotation = 0.0
		if _hframes >= 3:
			sprite.frame = 2
	else:
		vel_z = 145.0
		spin_speed = randf_range(-11.0, 11.0)
	cleaned_through_window.emit(self, win_pos)


func nudge_by_player(push_dir: Vector2, amount: float) -> void:
	if state != State.INSIDE:
		return
	var resist_scale: float = 1.0 - clampf(kick_resist * 0.65, 0.0, 0.85)
	vel_xy += push_dir * amount * resist_scale


func _physics_process(delta: float) -> void:
	if _bounce_sfx_cd > 0.0:
		_bounce_sfx_cd -= delta
	if _last_hit_cd > 0.0:
		_last_hit_cd -= delta

	# Smooth squash-and-stretch recovery
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	if state == State.INSIDE:
		_process_inside(delta)
	elif state == State.EXITING:
		_process_exiting(delta)
	else:
		_process_outside(delta)

	_update_visuals(delta)
	queue_redraw()


func _process_inside(delta: float) -> void:
	if was_kicked_timer > 0.0:
		was_kicked_timer = maxf(0.0, was_kicked_timer - delta)
		if was_kicked_timer <= 0.0:
			charged_kick_flag = false
			_update_collision_layers()
	else:
		_update_collision_layers()

	# Cute wandering AI for pets when calm on the floor
	if is_pet and was_kicked_timer <= 0.0 and z_height <= 1.0:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			if randf() < 0.35:
				_wander_dir = Vector2.ZERO
				_wander_timer = randf_range(0.5, 1.2)
			else:
				_wander_dir = Vector2.RIGHT.rotated(randf() * TAU)
				_wander_timer = randf_range(0.9, 2.0)
		var target_speed: float = 34.0 if type_id != "hamster_ball" else 52.0
		vel_xy = vel_xy.lerp(_wander_dir * target_speed, minf(1.0, delta * 4.0))
	else:
		# Friction (less friction while flying high above the floor!)
		var fric: float = friction * (0.35 if z_height > 2.0 else 1.0)
		var speed: float = vel_xy.length()
		if speed > 0.0:
			var drop: float = fric * delta
			vel_xy = Vector2.ZERO if speed <= drop else vel_xy * ((speed - drop) / speed)

	# Vertical bounce physics
	if z_height > 0.0 or vel_z > 0.0:
		vel_z -= GRAVITY * delta
		z_height += vel_z * delta
		if z_height <= 0.0:
			z_height = 0.0
			if vel_z < -42.0:
				vel_z = -vel_z * restitution * 0.62
				_squash = Vector2(1.24, 0.78)
				_play_bounce(0.9 + restitution * 0.2, -9.0)
			else:
				vel_z = 0.0
				spin_speed *= 0.25

	# Swept collision against walls & bowling collisions with other objects!
	var col: KinematicCollision2D = move_and_collide(vel_xy * delta)
	if col != null:
		var normal: Vector2 = col.get_normal()
		var collider: Object = col.get_collider()
		if collider is KickableObject and collider != self:
			_handle_object_collision(collider as KickableObject, normal)
		else:
			if vel_xy.length() > 85.0:
				_play_bounce(randf_range(0.85, 1.15), -8.0)
				_squash = Vector2(0.82, 1.2)
			vel_xy = vel_xy.bounce(normal) * restitution


func _handle_object_collision(other: KickableObject, normal: Vector2) -> void:
	if other.state != State.INSIDE:
		return
	var oid: int = other.get_instance_id()
	if _last_hit_cd > 0.0 and _last_hit_body_id == oid:
		vel_xy = vel_xy.bounce(normal) * 0.6
		return
	_last_hit_body_id = oid
	_last_hit_cd = 0.08

	var my_speed: float = vel_xy.length()
	var impact_dir: Vector2 = -normal
	if my_speed > 55.0:
		var mass_ratio: float = clampf(mass / maxf(0.3, other.mass), 0.35, 3.2)
		var transfer: float = my_speed * (0.72 + 0.22 * mass_ratio)
		other.vel_xy += impact_dir * transfer
		other.vel_z = maxf(other.vel_z, 95.0)
		other.was_kicked_timer = 1.9
		if charged_kick_flag and mass >= 1.5:
			other.charged_kick_flag = true
		other._update_collision_layers()
		other._squash = Vector2(1.25, 0.78)
		# Heavy bowling furniture plows right through lighter objects!
		var retain: float = clampf(mass / (mass + other.mass * 0.85), 0.22, 0.86)
		vel_xy = vel_xy.slide(normal) * retain + normal * my_speed * 0.14
		bowling_impact.emit(global_position.lerp(other.global_position, 0.5), clampf(my_speed / 260.0, 0.2, 1.0))
		_play_bounce(randf_range(0.75, 1.08), -6.0)
	else:
		# Gentle separation so wandering pets don't tangle
		vel_xy = vel_xy.bounce(normal) * 0.65
		other.vel_xy += impact_dir * 28.0


func _process_exiting(delta: float) -> void:
	_exit_elapsed += delta
	position += vel_xy * delta
	vel_xy *= pow(0.45 if is_pet else 0.55, delta)
	var grav: float = PARACHUTE_GRAVITY if (is_pet and vel_z < 20.0) else GRAVITY * 0.85
	vel_z -= grav * delta
	z_height += vel_z * delta
	if is_pet and parachute_sprite.visible:
		# Gentle playful parachute sway
		sprite.rotation = sin(_exit_elapsed * 7.5) * 0.18
		parachute_sprite.rotation = sin(_exit_elapsed * 7.5) * 0.15
	if z_height <= 0.0 and _exit_elapsed >= 0.35:
		z_height = 0.0
		vel_z = 0.0
		vel_xy = Vector2.ZERO
		spin_speed = 0.0
		state = State.OUTSIDE
		z_index = 2
		parachute_sprite.visible = false
		sprite.rotation = 0.0
		_squash = Vector2(1.3, 0.72)
		_home_yard_pos = global_position
		_spawn_landing_dust()
		if is_pet and _hframes >= 2:
			sprite.frame = 0


func _process_outside(delta: float) -> void:
	if is_pet:
		# Happy rescued pets trot gently near their lawn landing spot!
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			var offset: Vector2 = Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 14.0))
			var target: Vector2 = _home_yard_pos + offset
			_wander_dir = (target - global_position).normalized() if target.distance_to(global_position) > 4.0 else Vector2.ZERO
			_wander_timer = randf_range(0.8, 1.8)
		vel_xy = _wander_dir * 18.0
		position += vel_xy * delta
		if position.distance_to(_home_yard_pos) > 22.0:
			position = _home_yard_pos + (position - _home_yard_pos).normalized() * 22.0


func _update_visuals(delta: float) -> void:
	sprite.position = Vector2(0.0, -z_height)
	sprite.scale = _squash
	if absf(spin_speed) > 0.1 and not (is_pet and state == State.EXITING):
		sprite.rotation += spin_speed * delta
		if z_height <= 0.0 and vel_xy.length() < 25.0:
			spin_speed = 0.0
			sprite.rotation = lerpf(sprite.rotation, 0.0, minf(1.0, delta * 10.0))

	if parachute_sprite.visible:
		parachute_sprite.position = Vector2(0.0, -z_height - 14.0)

	if is_pet:
		if absf(vel_xy.x) > 4.0:
			sprite.flip_h = vel_xy.x < 0.0
		if state != State.EXITING and vel_xy.length() > 8.0:
			_anim_timer += delta * (8.0 if type_id == "hamster_ball" else 6.0)
			if _hframes >= 2:
				sprite.frame = int(_anim_timer) % 2
		elif state != State.EXITING and z_height <= 1.0:
			sprite.frame = 0


func _spawn_landing_dust() -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var dust := DustPuff.new()
	dust.position = global_position + Vector2(0.0, 2.0)
	dust.setup(Vector2(0.0, -10.0), 0.9)
	p.add_child(dust)


func _play_bounce(pitch: float, vol_db: float) -> void:
	if _bounce_sfx_cd <= 0.0:
		_bounce_sfx_cd = 0.09
		AudioManager.play_sfx("bounce", pitch, vol_db)


func _draw() -> void:
	# Ground oval shadow shrinks softly as object flies higher!
	var scale_s: float = clampf(1.0 - z_height * 0.008, 0.45, 1.0)
	var rx: float = radius * 1.15 * scale_s
	var ry: float = maxf(3.0, radius * 0.52 * scale_s)
	var pts := PackedVector2Array()
	for i in range(14):
		var ang: float = i * TAU / 14.0
		pts.append(Vector2(cos(ang) * rx, 4.0 + sin(ang) * ry))
	draw_colored_polygon(pts, Color(0.08, 0.06, 0.14, 0.34))
