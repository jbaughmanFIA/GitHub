class_name HouseWindow3D
extends Area3D

signal window_shattered(world_pos: Vector3)
signal window_cracked(world_pos: Vector3)

enum WindowState { INTACT, CRACKED, BROKEN }

const IMPACT_INTACT_BREAK: float = 7.2
const IMPACT_CRACKED_BREAK: float = 3.6

var window_state: WindowState = WindowState.INTACT
var side: String = "north"
var span: float = 2.2
var outward_normal: Vector3 = Vector3.FORWARD
var is_horizontal: bool = true

@onready var visual_root: Node3D = $VisualRoot
@onready var area_shape: CollisionShape3D = $CollisionShape2D
@onready var blocker_body: StaticBody3D = $WindowBlocker
@onready var blocker_shape: CollisionShape3D = $WindowBlocker/CollisionShape2D

var _pane_mesh: MeshInstance3D
var _mullion_mesh: MeshInstance3D
var _teeth_root: Node3D
var _mat_intact: StandardMaterial3D
var _mat_cracked: StandardMaterial3D
var _cooldowns: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4  # Layer 3: kickables
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	add_to_group("house_windows")


func setup(win_side: String, win_span: float = 2.2) -> void:
	side = win_side
	span = win_span
	match side:
		"north":
			outward_normal = Vector3(0, 0, -1)
			is_horizontal = true
		"south":
			outward_normal = Vector3(0, 0, 1)
			is_horizontal = true
		"west":
			outward_normal = Vector3(-1, 0, 0)
			is_horizontal = false
		"east":
			outward_normal = Vector3(1, 0, 0)
			is_horizontal = false

	_build_visuals()
	_apply_geometry()
	_update_visual_state()


func _build_visuals() -> void:
	if visual_root == null:
		visual_root = $VisualRoot
	for child in visual_root.get_children():
		child.queue_free()

	# Rotate local +Z outward so frame builder is identical for all 4 sides!
	visual_root.rotation.y = atan2(outward_normal.x, outward_normal.z)

	var is_cutaway: bool = (side == "south")
	var sill_y: float = 0.28 if is_cutaway else 0.56
	var top_y: float = 1.12 if is_cutaway else 2.02
	var h: float = top_y - sill_y
	var mid_y: float = (sill_y + top_y) * 0.5

	var mat_frame := N64MeshFactory.make_mat(Color(0.96, 0.94, 0.88), "", 0.65)
	var mat_sill := N64MeshFactory.make_mat(Color(0.56, 0.34, 0.18), "", 0.78)
	_mat_intact = N64MeshFactory.make_mat(Color(0.56, 0.84, 1.0, 0.42), "", 0.08, 0.15, Color(0.1, 0.2, 0.3), true)
	_mat_cracked = N64MeshFactory.make_mat(Color(0.92, 0.98, 1.0, 0.72), "res://assets/textures/glass_cracked.png", 0.15, 0.05, Color.BLACK, true)

	# Bottom sill & top header + side jambs
	_add_box(visual_root, Vector3(span + 0.12, 0.14, 0.74), Vector3(0, sill_y, 0), mat_sill)
	_add_box(visual_root, Vector3(span + 0.08, 0.12, 0.70), Vector3(0, top_y, 0), mat_frame)
	_add_box(visual_root, Vector3(0.14, h, 0.68), Vector3(-span * 0.5 + 0.07, mid_y, 0), mat_frame)
	_add_box(visual_root, Vector3(0.14, h, 0.68), Vector3(span * 0.5 - 0.07, mid_y, 0), mat_frame)

	# Center mullion bar
	_mullion_mesh = _add_box(visual_root, Vector3(0.08, h - 0.12, 0.12), Vector3(0, mid_y, 0), mat_frame)

	# Translucent glass pane
	_pane_mesh = _add_box(visual_root, Vector3(span - 0.22, h - 0.14, 0.06), Vector3(0, mid_y, 0), _mat_intact)

	# Jagged glass teeth shown when BROKEN
	_teeth_root = Node3D.new()
	visual_root.add_child(_teeth_root)
	var mat_tooth := N64MeshFactory.make_mat(Color(0.84, 0.96, 1.0, 0.78), "", 0.1, 0.2, Color.BLACK, true)
	var count: int = maxi(4, int(span * 2.2))
	for i in range(count):
		var tx: float = lerpf(-span * 0.38, span * 0.38, float(i) / float(count - 1))
		var tooth := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.24, randf_range(0.16, 0.28), 0.05)
		tooth.mesh = pr
		tooth.material_override = mat_tooth
		tooth.position = Vector3(tx, sill_y + 0.14, 0)
		_teeth_root.add_child(tooth)

		var tooth_t := MeshInstance3D.new()
		var pr2 := PrismMesh.new()
		pr2.size = Vector3(0.22, randf_range(0.14, 0.24), 0.05)
		tooth_t.mesh = pr2
		tooth_t.material_override = mat_tooth
		tooth_t.position = Vector3(tx + 0.08, top_y - 0.14, 0)
		tooth_t.rotation.z = PI
		_teeth_root.add_child(tooth_t)
	_teeth_root.visible = false


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _apply_geometry() -> void:
	if area_shape == null:
		area_shape = $CollisionShape2D
	if blocker_body == null:
		blocker_body = $WindowBlocker
	if blocker_shape == null:
		blocker_shape = $WindowBlocker/CollisionShape2D

	blocker_body.collision_layer = 2  # Layer 2: window_blocker
	blocker_body.collision_mask = 0

	var box_area := BoxShape3D.new()
	var box_block := BoxShape3D.new()
	if is_horizontal:
		box_area.size = Vector3(span - 0.15, 2.2, 1.45)
		area_shape.position = -outward_normal * 0.30 + Vector3(0, 1.0, 0)
		box_block.size = Vector3(span, 2.4, LevelData.WALL_THICKNESS)
		blocker_shape.position = Vector3(0, 1.2, 0)
	else:
		box_area.size = Vector3(1.45, 2.2, span - 0.15)
		area_shape.position = -outward_normal * 0.30 + Vector3(0, 1.0, 0)
		box_block.size = Vector3(LevelData.WALL_THICKNESS, 2.4, span)
		blocker_shape.position = Vector3(0, 1.2, 0)

	area_shape.shape = box_area
	blocker_shape.shape = box_block


func _update_visual_state() -> void:
	if _pane_mesh == null:
		return
	match window_state:
		WindowState.INTACT:
			_pane_mesh.visible = true
			_pane_mesh.material_override = _mat_intact
			_mullion_mesh.visible = true
			_teeth_root.visible = false
		WindowState.CRACKED:
			_pane_mesh.visible = true
			_pane_mesh.material_override = _mat_cracked
			_mullion_mesh.visible = true
			_teeth_root.visible = false
		WindowState.BROKEN:
			_pane_mesh.visible = false
			_mullion_mesh.visible = false
			_teeth_root.visible = true


func _physics_process(delta: float) -> void:
	if not _cooldowns.is_empty():
		var expired: Array = []
		for k in _cooldowns.keys():
			_cooldowns[k] = float(_cooldowns[k]) - delta
			if float(_cooldowns[k]) <= 0.0:
				expired.append(k)
		for k in expired:
			_cooldowns.erase(k)

	for body in get_overlapping_bodies():
		if body is KickableObject3D:
			try_object_impact(body)


func _on_body_entered(body: Node3D) -> void:
	if body is KickableObject3D:
		try_object_impact(body)


func try_object_impact(obj: KickableObject3D) -> void:
	if obj.state != KickableObject3D.State.INSIDE or obj.type_id == "golden_egg":
		return
	var oid: int = obj.get_instance_id()
	if _cooldowns.has(oid):
		return

	var is_moving_fast: bool = obj.was_kicked_timer > 0.0 or obj.vel_xz.length() > 4.8
	if not is_moving_fast:
		return

	var toward_speed: float = obj.vel_xz.dot(outward_normal)
	if toward_speed <= 1.8:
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
			_update_visual_state()
			_spawn_shards(5, 4.5)
			AudioManager.play_sfx("glass_crack", randf_range(0.95, 1.12), -3.0)
			_cooldowns[oid] = 0.22
			obj.bounce_off_window(outward_normal)
			window_cracked.emit(global_position + Vector3(0, 1.1, 0))
	elif window_state == WindowState.CRACKED:
		if impact >= IMPACT_CRACKED_BREAK or obj.charged_kick_flag:
			_shatter()
			_cooldowns[oid] = 0.25
			obj.launch_through_window(global_position, outward_normal)
		else:
			_spawn_shards(3, 3.0)
			AudioManager.play_sfx("glass_crack", randf_range(1.05, 1.2), -5.0)
			_cooldowns[oid] = 0.22
			obj.bounce_off_window(outward_normal)


func force_shatter() -> void:
	if window_state != WindowState.BROKEN:
		_shatter()


func _shatter() -> void:
	window_state = WindowState.BROKEN
	_update_visual_state()
	_spawn_shards(16, 8.2)
	AudioManager.play_sfx("glass_shatter", randf_range(0.94, 1.08), -2.0)
	GameState.register_window_smash()
	window_shattered.emit(global_position + Vector3(0, 1.1, 0))


func _spawn_shards(count: int, max_speed: float) -> void:
	var fx_parent: Node = get_parent()
	if fx_parent == null:
		return
	for _i in range(count):
		var shard := GlassShard3D.new()
		var spread: float = randf_range(-0.85, 0.85)
		var dir: Vector3 = outward_normal.rotated(Vector3.UP, spread)
		shard.position = global_position + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.3), randf_range(-0.3, 0.3))
		shard.setup(dir, randf_range(max_speed * 0.38, max_speed))
		fx_parent.add_child(shard)
