class_name HouseWindow
extends Area2D

signal window_shattered(world_pos: Vector2)
signal window_cracked(world_pos: Vector2)

enum WindowState { INTACT, CRACKED, BROKEN }

const TEX_H_INTACT: Texture2D = preload("res://assets/sprites/environment/window_h_intact.png")
const TEX_H_CRACKED: Texture2D = preload("res://assets/sprites/environment/window_h_cracked.png")
const TEX_H_BROKEN: Texture2D = preload("res://assets/sprites/environment/window_h_broken.png")
const TEX_V_INTACT: Texture2D = preload("res://assets/sprites/environment/window_v_intact.png")
const TEX_V_CRACKED: Texture2D = preload("res://assets/sprites/environment/window_v_cracked.png")
const TEX_V_BROKEN: Texture2D = preload("res://assets/sprites/environment/window_v_broken.png")

const IMPACT_INTACT_BREAK: float = 155.0
const IMPACT_CRACKED_BREAK: float = 80.0

var window_state: WindowState = WindowState.INTACT
var side: String = "north"
var span: float = 48.0
var outward_normal: Vector2 = Vector2.UP
var is_horizontal: bool = true

@onready var sprite: Sprite2D = $Sprite2D
@onready var area_shape: CollisionShape2D = $CollisionShape2D
@onready var blocker_body: StaticBody2D = $WindowBlocker
@onready var blocker_shape: CollisionShape2D = $WindowBlocker/CollisionShape2D

var _cooldowns: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4  # Layer 3: kickables
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	add_to_group("house_windows")


func setup(win_side: String, win_span: float = 48.0) -> void:
	side = win_side
	span = win_span
	match side:
		"north":
			outward_normal = Vector2.UP
			is_horizontal = true
		"south":
			outward_normal = Vector2.DOWN
			is_horizontal = true
		"west":
			outward_normal = Vector2.LEFT
			is_horizontal = false
		"east":
			outward_normal = Vector2.RIGHT
			is_horizontal = false

	_apply_geometry()
	_update_visual()


func _apply_geometry() -> void:
	if sprite == null:
		sprite = $Sprite2D
	if area_shape == null:
		area_shape = $CollisionShape2D
	if blocker_body == null:
		blocker_body = $WindowBlocker
	if blocker_shape == null:
		blocker_shape = $WindowBlocker/CollisionShape2D

	blocker_body.collision_layer = 2  # Layer 2: window_blocker
	blocker_body.collision_mask = 0

	var rect_area := RectangleShape2D.new()
	var rect_block := RectangleShape2D.new()
	if is_horizontal:
		sprite.scale = Vector2(span / 48.0, 1.0)
		# Funnel slightly inward (8px) so kicked objects catch the sill reliably
		rect_area.size = Vector2(span - 4.0, 30.0)
		area_shape.position = -outward_normal * 6.0
		rect_block.size = Vector2(span, 16.0)
		blocker_shape.position = Vector2.ZERO
	else:
		sprite.scale = Vector2(1.0, span / 48.0)
		rect_area.size = Vector2(30.0, span - 4.0)
		area_shape.position = -outward_normal * 6.0
		rect_block.size = Vector2(16.0, span)
		blocker_shape.position = Vector2.ZERO

	area_shape.shape = rect_area
	blocker_shape.shape = rect_block
	z_index = 12


func _update_visual() -> void:
	if sprite == null:
		return
	if is_horizontal:
		match window_state:
			WindowState.INTACT:
				sprite.texture = TEX_H_INTACT
			WindowState.CRACKED:
				sprite.texture = TEX_H_CRACKED
			WindowState.BROKEN:
				sprite.texture = TEX_H_BROKEN
	else:
		match window_state:
			WindowState.INTACT:
				sprite.texture = TEX_V_INTACT
			WindowState.CRACKED:
				sprite.texture = TEX_V_CRACKED
			WindowState.BROKEN:
				sprite.texture = TEX_V_BROKEN


func _physics_process(delta: float) -> void:
	if not _cooldowns.is_empty():
		var expired: Array = []
		for k in _cooldowns.keys():
			_cooldowns[k] = float(_cooldowns[k]) - delta
			if float(_cooldowns[k]) <= 0.0:
				expired.append(k)
		for k in expired:
			_cooldowns.erase(k)

	# Check overlapping bodies continuously so objects already near the sill catch on kick!
	for body in get_overlapping_bodies():
		if body is KickableObject:
			try_object_impact(body)


func _on_body_entered(body: Node2D) -> void:
	if body is KickableObject:
		try_object_impact(body)


func try_object_impact(obj: KickableObject) -> void:
	if obj.state != KickableObject.State.INSIDE:
		return
	var oid: int = obj.get_instance_id()
	if _cooldowns.has(oid):
		return

	var is_moving_fast: bool = obj.was_kicked_timer > 0.0 or obj.vel_xy.length() > 110.0
	if not is_moving_fast:
		return

	var toward_speed: float = obj.vel_xy.dot(outward_normal)
	if toward_speed <= 35.0:
		return

	if window_state == WindowState.BROKEN:
		_cooldowns[oid] = 0.25
		obj.launch_through_window(global_position, outward_normal)
		return

	var impact: float = toward_speed * sqrt(maxf(0.2, obj.mass))
	if window_state == WindowState.INTACT:
		if impact >= IMPACT_INTACT_BREAK or obj.charged_kick_flag:
			_shatter()
			_cooldowns[oid] = 0.25
			obj.launch_through_window(global_position, outward_normal)
		else:
			window_state = WindowState.CRACKED
			_update_visual()
			_spawn_shards(4, 95.0)
			AudioManager.play_sfx("glass_crack", randf_range(0.95, 1.12), -3.0)
			_cooldowns[oid] = 0.22
			obj.bounce_off_window(outward_normal)
			window_cracked.emit(global_position)
	elif window_state == WindowState.CRACKED:
		if impact >= IMPACT_CRACKED_BREAK or obj.charged_kick_flag:
			_shatter()
			_cooldowns[oid] = 0.25
			obj.launch_through_window(global_position, outward_normal)
		else:
			_spawn_shards(2, 65.0)
			AudioManager.play_sfx("glass_crack", randf_range(1.05, 1.2), -5.0)
			_cooldowns[oid] = 0.22
			obj.bounce_off_window(outward_normal)


func _shatter() -> void:
	window_state = WindowState.BROKEN
	_update_visual()
	_spawn_shards(14, 185.0)
	AudioManager.play_sfx("glass_shatter", randf_range(0.94, 1.08), -2.0)
	GameState.register_window_smash()
	window_shattered.emit(global_position)


func _spawn_shards(count: int, max_speed: float) -> void:
	var fx_parent: Node = get_parent()
	if fx_parent == null:
		return
	for _i in range(count):
		var shard := GlassShard.new()
		var spread: float = randf_range(-0.95, 0.95)
		var dir: Vector2 = outward_normal.rotated(spread)
		shard.position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0))
		shard.setup(dir, randf_range(max_speed * 0.35, max_speed))
		fx_parent.add_child(shard)
