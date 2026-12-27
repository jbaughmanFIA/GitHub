class_name HouseLevel
extends Node3D

signal return_to_title_requested

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/player.tscn")
const OBJECT_SCENE: PackedScene = preload("res://scenes/entities/kickable_object.tscn")
const WINDOW_SCENE: PackedScene = preload("res://scenes/entities/house_window.tscn")
const PHONE_SCENE: PackedScene = preload("res://scenes/entities/portable_phone.tscn")

const CAM_OFFSET := Vector3(0.0, 12.6, 11.2)
const CAM_FOV: float = 42.0

@onready var world_layer: Node3D = $WorldLayer
@onready var entities_layer: Node3D = $EntitiesLayer
@onready var fx_layer: Node3D = $FXLayer
@onready var camera: Camera3D = $Camera3D
@onready var hud: Control = $CanvasLayer/HUD
@onready var overlay: Control = $CanvasLayer/ResultOverlay

var stage_data: Dictionary = {}
var player: Player3D
var phone: PortablePhone3D
var windows: Array[HouseWindow3D] = []
var objects: Array[KickableObject3D] = []

var _hitstop_timer: float = 0.0
var _shake_trauma: float = 0.0
var _shake_dir: Vector3 = Vector3.ZERO
var _warned_grandma_left: bool = false
var _warned_40: bool = false
var _warned_15: bool = false
var _last_tick_sec: int = -1
var _world_rect: Rect2 = Rect2(-12, -9, 24, 19)
var _cam_look_target: Vector3 = Vector3.ZERO
var _spinning_carts: Array[Dictionary] = []


func _ready() -> void:
	overlay.resume_requested.connect(_on_resume)
	overlay.next_stage_requested.connect(_on_next_stage)
	overlay.retry_requested.connect(_on_retry)
	overlay.title_requested.connect(_on_title)
	hud.pause_clicked.connect(func():
		if GameState.stage_active:
			_toggle_pause()
	)
	hud.retry_clicked.connect(_on_retry)
	hud.call_mom_clicked.connect(func():
		if player != null and GameState.stage_active and not GameState.paused:
			player.request_call_mom_from_ui()
	)
	camera.fov = CAM_FOV
	load_stage(GameState.current_stage)


func load_stage(stage_idx: int) -> void:
	_clear_stage()
	stage_data = LevelData.get_stage(stage_idx)
	_world_rect = stage_data["world_rect"]

	_build_environment()
	_build_walls()
	_build_windows()
	_spawn_phone_player_and_objects()

	_hitstop_timer = 0.0
	_shake_trauma = 0.0
	_warned_grandma_left = false
	_warned_40 = false
	_warned_15 = false
	_last_tick_sec = -1

	GameState.start_stage(stage_idx, objects.size(), float(stage_data["time_limit"]))
	hud.set_stage_title(stage_idx, str(stage_data["title"]))
	hud.update_timer(GameState.time_remaining, GameState.time_limit, true)
	hud.show_mom_banner("MOM: Visiting Grandma — call phone (E) for McDonald's!", 4.2)
	overlay.hide_overlay()

	_configure_camera()
	AudioManager.play_bgm()
	AudioManager.set_bgm_urgency(0)


func _clear_stage() -> void:
	AudioManager.stop_charge_hum()
	for child in world_layer.get_children():
		child.queue_free()
	for child in entities_layer.get_children():
		child.queue_free()
	for child in fx_layer.get_children():
		child.queue_free()
	windows.clear()
	objects.clear()
	_spinning_carts.clear()
	player = null
	phone = null


func _make_plane(rect: Rect2, y: float, tex_path: String, tile_scale: float = 2.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = rect.size
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var uv_s := Vector3(maxf(1.0, rect.size.x / tile_scale), maxf(1.0, rect.size.y / tile_scale), 1.0)
	mi.material_override = N64MeshFactory.make_mat(Color.WHITE, tex_path, 0.66, 0.0, Color.BLACK, false, uv_s)
	mi.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	return mi


func _build_environment() -> void:
	# Vibrant SM64 lawn grass
	world_layer.add_child(_make_plane(_world_rect.grow(10.0), -0.04, "res://assets/textures/grass_64.png", 2.4))

	# Concrete driveway leading out south from house
	if stage_data.has("driveway_rect"):
		world_layer.add_child(_make_plane(stage_data["driveway_rect"], -0.02, "res://assets/textures/driveway_64.png", 2.2))

	# White picket fence along north yard border
	var fence_len: float = _world_rect.size.x - 1.5
	var fence := N64MeshFactory.build_picket_fence(fence_len)
	fence.position = Vector3(_world_rect.get_center().x, 0.0, _world_rect.position.y + 0.8)
	world_layer.add_child(fence)

	# Solid wood foundation floor across entire house footprint so doorway seams never show grass!
	var hr: Rect2 = stage_data["house_rect"]
	world_layer.add_child(_make_plane(hr.grow(-0.15), -0.005, "res://assets/textures/wood_planks.png", 2.2))

	# Individual room textured floors
	for room in stage_data["rooms"]:
		world_layer.add_child(_make_plane(room["rect"], 0.004, str(room["floor"]), 2.2))

	# Cozy rugs
	for rug in stage_data.get("rugs", []):
		var rmi := MeshInstance3D.new()
		var rpm := PlaneMesh.new()
		rpm.size = rug["size"]
		rmi.mesh = rpm
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rmi.material_override = N64MeshFactory.make_mat(Color.WHITE, str(rug["tex"]), 0.86)
		rmi.position = rug["pos"]
		world_layer.add_child(rmi)

	# Smooth rounded yard bushes
	for bpos in stage_data.get("bushes", []):
		var bush := N64MeshFactory.build_bush()
		bush.position = bpos
		world_layer.add_child(bush)


func _build_walls() -> void:
	var mat_wall_tex := N64MeshFactory.make_mat(Color.WHITE, "res://assets/textures/wall_wallpaper.png", 0.88)
	var mat_cap := N64MeshFactory.make_mat(Color(0.28, 0.24, 0.36), "", 0.85)

	for wdef in stage_data["walls"]:
		var rect: Rect2 = wdef["rect"]
		var is_cutaway: bool = bool(wdef["cutaway"])
		var h: float = LevelData.WALL_HEIGHT_CUTAWAY if is_cutaway else LevelData.WALL_HEIGHT_FULL

		var body := StaticBody3D.new()
		body.collision_layer = 1  # Layer 1: walls
		body.collision_mask = 0
		body.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)

		var col := CollisionShape3D.new()
		var box_s := BoxShape3D.new()
		# Physics wall always tall enough so bounced objects can't jump over cutaway walls!
		box_s.size = Vector3(rect.size.x, LevelData.WALL_HEIGHT_FULL + 1.0, rect.size.y)
		col.shape = box_s
		col.position = Vector3(0.0, (LevelData.WALL_HEIGHT_FULL + 1.0) * 0.5, 0.0)
		body.add_child(col)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rect.size.x, h, rect.size.y)
		mi.mesh = bm
		var wall_m: StandardMaterial3D = mat_wall_tex.duplicate()
		wall_m.uv1_scale = Vector3(maxf(1.0, maxf(rect.size.x, rect.size.y) / 1.8), 1.0, 1.0)
		mi.material_override = wall_m
		mi.position = Vector3(0.0, h * 0.5, 0.0)
		body.add_child(mi)

		# Sleek dark N64 architectural cutaway top trim!
		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(rect.size.x + 0.04, 0.10, rect.size.y + 0.04)
		cap.mesh = cm
		cap.material_override = mat_cap
		cap.position = Vector3(0.0, h + 0.05, 0.0)
		body.add_child(cap)

		world_layer.add_child(body)


func _build_windows() -> void:
	for wdef in stage_data["windows"]:
		var win: HouseWindow3D = WINDOW_SCENE.instantiate()
		win.position = wdef["pos"]
		world_layer.add_child(win)
		win.setup(str(wdef["side"]), float(wdef["span"]))
		win.window_shattered.connect(_on_window_shattered)
		win.window_cracked.connect(_on_window_cracked)
		windows.append(win)


func _spawn_phone_player_and_objects() -> void:
	if stage_data.has("phone_pos"):
		phone = PHONE_SCENE.instantiate()
		phone.position = stage_data["phone_pos"]
		entities_layer.add_child(phone)
		phone.call_resolved.connect(_on_phone_call_resolved)

	player = PLAYER_SCENE.instantiate()
	player.position = stage_data["player_spawn"]
	entities_layer.add_child(player)
	player.reset_motion()
	player.kicked.connect(_on_player_kicked)

	for odef in stage_data["objects"]:
		var obj: KickableObject3D = OBJECT_SCENE.instantiate()
		obj.position = odef["pos"]
		entities_layer.add_child(obj)
		obj.setup(str(odef["type"]), false)
		obj.reset_physics_interpolation()
		_connect_object_signals(obj)
		objects.append(obj)


func _connect_object_signals(obj: KickableObject3D) -> void:
	obj.cleaned_through_window.connect(_on_object_cleaned)
	obj.bowling_impact.connect(_on_bowling_impact)
	obj.kitten_launched.connect(_on_kitten_launched)
	obj.golden_cart_popped.connect(_on_golden_cart_popped)


func _configure_camera() -> void:
	var focus: Vector3 = player.position if player else Vector3.ZERO
	_cam_look_target = focus
	camera.position = focus + CAM_OFFSET
	camera.look_at(focus + Vector3(0, 0.35, 0), Vector3.UP)
	camera.reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.stage_active:
			_toggle_pause()
	elif event.is_action_pressed("restart"):
		if not GameState.paused:
			load_stage(GameState.current_stage)


func _toggle_pause() -> void:
	GameState.paused = not GameState.paused
	if GameState.paused:
		AudioManager.stop_charge_hum()
		overlay.show_pause()
	else:
		overlay.hide_overlay()


func _process(delta: float) -> void:
	# Animate popped spinning 3D Golden 64-Bit Cartridges!
	for i in range(_spinning_carts.size() - 1, -1, -1):
		var entry: Dictionary = _spinning_carts[i]
		entry["life"] = float(entry["life"]) + delta
		var cart: Node3D = entry["node"]
		cart.position.y += delta * lerpf(2.8, 0.3, minf(1.0, float(entry["life"]) / 1.4))
		cart.rotation.y += delta * 9.0
		if float(entry["life"]) >= 1.8:
			cart.queue_free()
			_spinning_carts.remove_at(i)

	_update_camera(delta)

	# Ultra-crisp brief hitstop only pauses gameplay timer without freezing camera smoothing
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	if not GameState.stage_active or GameState.paused:
		return

	GameState.elapsed_time += delta
	GameState.time_remaining = maxf(0.0, GameState.time_remaining - delta)
	hud.update_timer(GameState.time_remaining, GameState.time_limit, GameState.is_mom_at_grandmas())

	# Notify when Mom finally leaves Grandma's house!
	if not GameState.is_mom_at_grandmas() and not _warned_grandma_left and not GameState.grandma_left_early:
		_warned_grandma_left = true
		if not GameState.phone_used:
			hud.show_mom_banner("MOM: Just left Grandma's house! On my way!", 3.2)

	if GameState.time_remaining <= 40.0 and not _warned_40:
		_warned_40 = true
		AudioManager.set_bgm_urgency(1)
		hud.show_mom_banner("MOM: Passing the park — almost home!", 3.2)
	if GameState.time_remaining <= 15.0 and not _warned_15:
		_warned_15 = true
		AudioManager.set_bgm_urgency(2)
		hud.show_mom_banner("MOM: Turning onto our street!! HURRY!", 3.4)

	if GameState.time_remaining <= 10.0 and GameState.time_remaining > 0.0:
		var sec_i: int = int(ceil(GameState.time_remaining))
		if sec_i != _last_tick_sec:
			_last_tick_sec = sec_i
			AudioManager.play_sfx("timer_tick", 1.0 + (10 - sec_i) * 0.04, -5.0)

	if GameState.time_remaining <= 0.0:
		trigger_time_up()


func trigger_time_up() -> void:
	if not GameState.stage_active:
		return
	var summary: Dictionary = GameState.finish_stage_fail()
	if player:
		player.controls_enabled = false
	AudioManager.stop_charge_hum()
	AudioManager.stop_bgm()
	AudioManager.play_sfx("lose", 1.0, -2.0)
	_add_shake(0.85, Vector3(0, 0, 1))
	overlay.show_failed(summary)


func _update_camera(delta: float) -> void:
	if player != null and player.is_inside_tree():
		var p_pos: Vector3 = player.get_global_transform_interpolated().origin
		var target_look: Vector3 = p_pos + player.aim_dir * 0.85
		target_look.x = clampf(target_look.x, _world_rect.position.x + 5.0, _world_rect.end.x - 5.0)
		target_look.z = clampf(target_look.z, _world_rect.position.y + 4.0, _world_rect.end.y - 4.0)
		_cam_look_target = AccelerationEngine.exp_damp_vec3(_cam_look_target, target_look, 8.5, delta)
		var desired_pos: Vector3 = _cam_look_target + CAM_OFFSET
		camera.position = AccelerationEngine.exp_damp_vec3(camera.position, desired_pos, 9.0, delta)
		camera.look_at(_cam_look_target + Vector3(0, 0.35, 0), Vector3.UP)
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.8)
		var amt: float = _shake_trauma * _shake_trauma * 0.55
		camera.h_offset = randf_range(-amt, amt) + _shake_dir.x * amt * 0.4
		camera.v_offset = randf_range(-amt, amt)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _add_shake(amount: float, dir: Vector3 = Vector3.ZERO) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + amount)
	if dir.length() > 0.01:
		_shake_dir = dir.normalized()


func _spawn_floating_text(pos: Vector3, text: String, col: Color, size: int = 44, duration: float = 1.05) -> void:
	var ft := FloatingText3D.new()
	ft.position = pos
	ft.setup(text, col, size, duration)
	fx_layer.add_child(ft)


func _on_player_kicked(is_charged: bool, _power: float, hit_count: int, aim_dir: Vector3) -> void:
	if is_charged and hit_count > 0:
		_add_shake(0.45, aim_dir)
	elif hit_count > 0:
		_add_shake(0.22, aim_dir)


func _on_bowling_impact(world_pos: Vector3, intensity: float) -> void:
	_add_shake(0.2 * intensity)
	var dust := DustPuff3D.new()
	dust.position = world_pos
	dust.setup(Vector3(0, 0.9, 0), 0.25)
	fx_layer.add_child(dust)


func _on_window_cracked(world_pos: Vector3) -> void:
	_add_shake(0.28)
	_spawn_floating_text(world_pos + Vector3(0, 0.5, 0), "CRACK!", Color(0.75, 0.94, 1.0), 38)


func _on_window_shattered(world_pos: Vector3) -> void:
	_hitstop_timer = 0.022
	_add_shake(0.62)
	_spawn_floating_text(world_pos + Vector3(0, 0.65, 0), "CRASH! +50", Color(0.72, 0.96, 1.0), 46)


func _on_phone_call_resolved(outcome: String, _delta_sec: float, banner_msg: String, popup_text: String) -> void:
	hud.show_mom_banner(banner_msg, 4.2)
	if phone != null and popup_text != "":
		var col: Color = Color(0.55, 1.0, 0.58) if outcome == "yes" else (Color(1.0, 0.36, 0.30) if outcome == "no" else Color(1.0, 0.8, 0.35))
		_spawn_floating_text(phone.global_position + Vector3(0, 1.9, 0), popup_text, col, 48, 1.35)
	if outcome == "no":
		_add_shake(0.55)
	elif outcome == "yes":
		hud.update_timer(GameState.time_remaining, GameState.time_limit, GameState.is_mom_at_grandmas())


func _on_kitten_launched(origin_pos: Vector3, launch_dir: Vector3) -> void:
	var kitten: KickableObject3D = OBJECT_SCENE.instantiate()
	kitten.position = origin_pos
	entities_layer.add_child(kitten)
	kitten.setup("kitten", true)  # Bonus only — does NOT block stage clear!
	_connect_object_signals(kitten)

	var flat_dir: Vector3 = Vector3(launch_dir.x, 0.0, launch_dir.z).normalized()
	if flat_dir.length() < 0.05:
		flat_dir = Vector3.BACK
	kitten.vel_xz = flat_dir * 7.8
	kitten.vel_y = 6.2
	kitten.height_y = 0.35
	kitten.was_kicked_timer = 2.0
	kitten._update_collision_layers()
	objects.append(kitten)

	AudioManager.play_sfx("kitten_pop", randf_range(0.95, 1.12), -2.0)
	_spawn_floating_text(origin_pos + Vector3(0, 1.2, 0), "MEW-POP! KITTEN!", Color(1.0, 0.78, 0.92), 48, 1.25)
	GameState.register_easter_egg("cat_kitten", "Cat-Butt Kitten!")


func _on_golden_cart_popped(world_pos: Vector3) -> void:
	var cart := N64MeshFactory.build_golden_cart()
	cart.position = world_pos
	fx_layer.add_child(cart)
	_spinning_carts.append({"node": cart, "life": 0.0})
	GameState.add_bonus_score(500)
	GameState.register_easter_egg("golden_cart", "Golden 64-Bit Cart!")
	AudioManager.play_sfx("easter_egg", 1.0, -2.0)
	_spawn_floating_text(world_pos + Vector3(0, 0.9, 0), "GOLDEN CART! +500", Color(1.0, 0.88, 0.22), 48, 1.45)
	hud.show_mom_banner("SECRET: Found the Golden 64-Bit Cartridge! (+500!)", 3.5)


func _on_object_cleaned(obj: KickableObject3D, win_pos: Vector3) -> void:
	# EASTER EGG: Basketball long-shot (> 4.5m) or bank shot off wall!
	if obj.type_id == "basketball" and (obj.kick_origin_pos.distance_to(win_pos) >= 4.5 or obj.bounced_wall_count >= 1):
		GameState.add_bonus_score(300)
		GameState.register_easter_egg("boomshakalaka", "Boomshakalaka Shot!")
		AudioManager.play_sfx("easter_egg", 1.1, -3.0)
		_spawn_floating_text(win_pos + Vector3(0, 1.2, 0), "BOOMSHAKALAKA! +300", Color(1.0, 0.62, 0.16), 50, 1.35)

	var info: Dictionary
	if obj.is_bonus_only:
		info = GameState.register_bonus_cleaned(obj.points, obj.is_pet)
		_spawn_floating_text(win_pos + Vector3(0, 0.45, 0), "BONUS KITTEN! +%d" % int(info["awarded"]), Color(1.0, 0.72, 0.95), 44)
	else:
		info = GameState.register_object_cleaned(obj.points, obj.is_pet)
		var awarded: int = int(info["awarded"])
		var combo: int = int(info["combo"])
		if obj.is_pet:
			_spawn_floating_text(win_pos + Vector3(0, 0.45, 0), "SAFE! +%d" % awarded, Color(0.62, 1.0, 0.62), 44)
		elif combo >= 2:
			_spawn_floating_text(win_pos + Vector3(0, 0.45, 0), "+%d x%d!" % [awarded, mini(combo, 5)], Color(1.0, 0.9, 0.25), 46)
		else:
			_spawn_floating_text(win_pos + Vector3(0, 0.45, 0), "+%d" % awarded, Color(1.0, 0.95, 0.55), 42)
		AudioManager.play_sfx("score_pop", 1.0 + minf(0.4, (combo - 1) * 0.08), -5.0)

	# Victory check ignores bonus-only kittens!
	if GameState.objects_cleaned >= GameState.objects_total and GameState.stage_active:
		var summary: Dictionary = GameState.finish_stage_clear()
		if player:
			player.controls_enabled = false
		AudioManager.stop_charge_hum()
		AudioManager.stop_bgm()
		AudioManager.play_sfx("win", 1.0, -2.0)
		overlay.show_victory(summary)


func _on_resume() -> void:
	if GameState.paused:
		_toggle_pause()


func _on_next_stage() -> void:
	var next_idx: int = GameState.current_stage + 1
	if next_idx >= LevelData.get_stage_count():
		next_idx = 0
	load_stage(next_idx)


func _on_retry() -> void:
	load_stage(GameState.current_stage)


func _on_title() -> void:
	AudioManager.stop_charge_hum()
	AudioManager.stop_bgm()
	return_to_title_requested.emit()
