class_name Player
extends CharacterBody2D

signal kicked(is_charged: bool, power: float, hit_count: int, aim_dir: Vector2)

const MOVE_SPEED: float = 148.0
const CHARGE_MOVE_MULT: float = 0.68
const MAX_CHARGE: float = 0.72
const TAP_POWER: float = 265.0
const CHARGE_POWER_MIN: float = 310.0
const CHARGE_POWER_MAX: float = 520.0
const KICK_REACH: float = 44.0
const DASH_SPEED: float = 320.0
const DASH_DURATION: float = 0.16
const DASH_COOLDOWN: float = 1.0

var aim_dir: Vector2 = Vector2.RIGHT
var is_charging: bool = false
var charge_time: float = 0.0
var kick_anim_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var dash_dir: Vector2 = Vector2.RIGHT
var controls_enabled: bool = true

var _anim_time: float = 0.0
var _using_mouse_aim: bool = false
var _last_mouse_pos: Vector2 = Vector2(-9999, -9999)
var _dust_timer: float = 0.0
var _squash: Vector2 = Vector2.ONE

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 8  # Layer 4: player
	collision_mask = 1 | 2  # walls + window_blocker (never snags on clutter!)
	z_index = 10
	add_to_group("player")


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

	var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_update_aim(move_vec)

	# Cooldowns
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if kick_anim_timer > 0.0:
		kick_anim_timer = maxf(0.0, kick_anim_timer - delta)

	# Hop-Dash trigger
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0 and dash_timer <= 0.0:
		dash_dir = move_vec.normalized() if move_vec.length() > 0.1 else aim_dir
		dash_timer = DASH_DURATION
		dash_cooldown = DASH_COOLDOWN
		_squash = Vector2(1.3, 0.75)
		AudioManager.play_sfx("dash", randf_range(0.95, 1.15), -5.0)
		_spawn_dust(global_position + Vector2(0.0, 8.0), -dash_dir * 25.0)

	# Kick charge / release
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

	# Movement velocity
	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = dash_dir * DASH_SPEED
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.045
			_spawn_dust(global_position + Vector2(0.0, 8.0), -dash_dir * 18.0)
	else:
		var spd: float = MOVE_SPEED * (CHARGE_MOVE_MULT if is_charging else 1.0)
		velocity = move_vec * spd

	move_and_slide()
	_soft_nudge_kickables(delta)
	_update_animation(delta, move_vec)
	queue_redraw()


func _update_aim(move_vec: Vector2) -> void:
	if _using_mouse_aim and DisplayServer.get_name() != "headless":
		var vp: Viewport = get_viewport()
		if vp != null:
			var mouse_world: Vector2 = get_global_mouse_position()
			var diff: Vector2 = mouse_world - global_position
			if diff.length() > 6.0:
				aim_dir = diff.normalized()
		if move_vec.length() > 0.35 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			# Switching back smoothly to keyboard movement when walking around
			_using_mouse_aim = false
			aim_dir = move_vec.normalized()
	elif move_vec.length() > 0.1:
		aim_dir = move_vec.normalized()


func _cancel_charge() -> void:
	is_charging = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()


func perform_kick(charge_ratio: float, forced_dir: Vector2 = Vector2.ZERO) -> int:
	"""Executes a tap or charged spring-kick. Returns count of objects struck."""
	is_charging = false
	charge_time = 0.0
	AudioManager.stop_charge_hum()

	var ratio: float = clampf(charge_ratio, 0.0, 1.0)
	var dir: Vector2 = forced_dir.normalized() if forced_dir.length() > 0.01 else aim_dir
	aim_dir = dir
	var is_charged: bool = ratio >= 0.25
	var power: float = lerpf(CHARGE_POWER_MIN, CHARGE_POWER_MAX, ratio) if is_charged else TAP_POWER

	kick_anim_timer = 0.24
	_squash = Vector2(1.26, 0.8) if is_charged else Vector2(1.12, 0.9)

	if is_charged:
		AudioManager.play_sfx("kick_heavy", randf_range(0.95, 1.08), -2.0)
	else:
		AudioManager.play_sfx("kick_light", randf_range(0.94, 1.12), -3.0)

	# Hit all nearby kickable objects in generous forward cone (or close overlap!)
	var hit_count: int = 0
	var tree: SceneTree = get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("kickables"):
			if not (node is KickableObject):
				continue
			var obj: KickableObject = node
			if obj.state != KickableObject.State.INSIDE:
				continue
			var offset: Vector2 = obj.global_position - global_position
			var dist: float = offset.length()
			if dist > KICK_REACH + obj.radius:
				continue
			var in_cone: bool = dist <= 20.0 or offset.normalized().dot(dir) >= 0.15
			if in_cone:
				var kick_vec: Vector2 = dir
				if dist > 4.0:
					# Slight natural steer toward offset blended with aim for crisp control
					kick_vec = (dir * 0.78 + offset.normalized() * 0.22).normalized()
				obj.receive_kick(kick_vec, power, is_charged)
				_spawn_kick_burst(global_position + kick_vec * minf(dist, 22.0), kick_vec, is_charged)
				hit_count += 1

	if hit_count == 0:
		_spawn_kick_burst(global_position + dir * 20.0, dir, is_charged)

	kicked.emit(is_charged, power, hit_count, dir)
	return hit_count


func _soft_nudge_kickables(delta: float) -> void:
	if velocity.length() < 15.0:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("kickables"):
		if not (node is KickableObject):
			continue
		var obj: KickableObject = node
		if obj.state != KickableObject.State.INSIDE or obj.was_kicked_timer > 0.2:
			continue
		var diff: Vector2 = obj.global_position - global_position
		var min_d: float = obj.radius + 11.0
		var dist: float = diff.length()
		if dist > 0.01 and dist < min_d:
			obj.nudge_by_player(diff.normalized(), 115.0 * delta * 6.0)


func _spawn_kick_burst(pos: Vector2, dir: Vector2, is_charged: bool) -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var burst := KickBurst.new()
	burst.position = pos
	burst.setup(dir, is_charged)
	p.add_child(burst)


func _spawn_dust(pos: Vector2, vel: Vector2) -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var d := DustPuff.new()
	d.position = pos
	d.setup(vel, 0.72)
	p.add_child(d)


func _update_animation(delta: float, move_vec: Vector2) -> void:
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
	sprite.scale = _squash
	sprite.flip_h = aim_dir.x < -0.05

	if kick_anim_timer > 0.0:
		var prog: float = 1.0 - (kick_anim_timer / 0.24)
		sprite.frame = 12 + clampi(int(prog * 4.0), 0, 3)  # Row 3: mega-kick
	elif is_charging:
		var ratio: float = charge_time / MAX_CHARGE
		sprite.frame = 8 + clampi(int(ratio * 4.0), 0, 3)  # Row 2: spring windup
	elif move_vec.length() > 0.1 or dash_timer > 0.0:
		_anim_time += delta * 11.0
		sprite.frame = 4 + (int(_anim_time) % 4)  # Row 1: bouncy run
	else:
		_anim_time += delta * 4.5
		sprite.frame = int(_anim_time) % 4  # Row 0: idle bob


func _draw() -> void:
	# Soft ground shadow
	var shadow_pts := PackedVector2Array()
	for i in range(14):
		var a: float = i * TAU / 14.0
		shadow_pts.append(Vector2(cos(a) * 10.0, 12.0 + sin(a) * 4.5))
	draw_colored_polygon(shadow_pts, Color(0.08, 0.06, 0.14, 0.36))

	# Crisp dotted 32-bit aim indicator line
	var dot_count: int = 5 if is_charging else 3
	var dot_color: Color = Color(1.0, 0.88, 0.25, 0.92) if is_charging else Color(1.0, 1.0, 1.0, 0.65)
	for i in range(1, dot_count + 1):
		var dist: float = 14.0 + i * 8.5
		var p: Vector2 = aim_dir * dist
		draw_circle(p, 2.2 if is_charging else 1.5, Color(0.11, 0.08, 0.19, 0.85))
		draw_circle(p, 1.5 if is_charging else 0.9, dot_color)

	# Glowing semicircular charge gauge beneath Crazy Leg!
	if is_charging:
		var ratio: float = clampf(charge_time / MAX_CHARGE, 0.0, 1.0)
		var bar_col: Color = Color(1.0, 0.92, 0.28) if ratio < 0.72 else Color(1.0, 0.32, 0.24)
		draw_arc(Vector2(0.0, 10.0), 17.0, 0.0, PI, 20, Color(0.11, 0.08, 0.19, 0.85), 5.0)
		draw_arc(Vector2(0.0, 10.0), 17.0, 0.0, PI * ratio, 20, bar_col, 3.0)
