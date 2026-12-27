class_name HouseLevel
extends Node3D

signal return_to_title_requested

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/player.tscn")
const OBJECT_SCENE: PackedScene = preload("res://scenes/entities/kickable_object.tscn")
const WINDOW_SCENE: PackedScene = preload("res://scenes/entities/house_window.tscn")
const PHONE_SCENE: PackedScene = preload("res://scenes/entities/portable_phone.tscn")

const CAM_OFFSET := Vector3(0.0, 12.6, 11.2)
const CAM_FOV: float = 42.0
const GOLDEN_EGG_SPAWN_CHANCE: float = 0.55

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
var sofa_stands: Array[Node3D] = []
var forced_golden_egg_outcome: int = -1  # -1=random(55%), 1=always spawn, 0=never spawn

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
var _golden_waves: Array[Dictionary] = []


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
	_build_sofa_stands()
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
	sofa_stands.clear()
	_spinning_carts.clear()
	_golden_waves.clear()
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
		body.add_to_group("house_walls")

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


func _build_sofa_stands() -> void:
	for sdef in stage_data.get("sofa_stands", []):
		var built: Dictionary = N64MeshFactory.build_sofa_stand(int(sdef.get("sofa_side", -1)))
		var root: Node3D = built["root"]
		root.position = sdef["pos"]

		# Solid sofa body on Layer 1 (NOT house_walls, so vases only shatter on real house walls)
		var sofa_body := StaticBody3D.new()
		sofa_body.collision_layer = 1
		sofa_body.collision_mask = 0
		sofa_body.add_to_group("sofa_props")
		var sofa_col := CollisionShape3D.new()
		var sofa_box := BoxShape3D.new()
		sofa_box.size = Vector3(1.56, 2.0, 0.78)
		sofa_col.shape = sofa_box
		sofa_col.position = (built["sofa_offset"] as Vector3) + Vector3(0, 1.0, 0)
		sofa_body.add_child(sofa_col)
		root.add_child(sofa_body)

		# Stand body on Layer 5 (16) so player collides solidly while perched vase never snags on it!
		var stand_body := StaticBody3D.new()
		stand_body.collision_layer = 16
		stand_body.collision_mask = 0
		stand_body.add_to_group("sofa_stands")
		var stand_col := CollisionShape3D.new()
		var stand_box := BoxShape3D.new()
		stand_box.size = Vector3(0.70, 1.0, 0.70)
		stand_col.shape = stand_box
		stand_col.position = Vector3(0, 0.5, 0)
		stand_body.add_child(stand_col)
		root.add_child(stand_body)

		world_layer.add_child(root)
		sofa_stands.append(root)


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
		obj.setup(str(odef["type"]), false, bool(odef.get("on_stand", false)))
		obj.reset_physics_interpolation()
		_connect_object_signals(obj)
		objects.append(obj)


func _connect_object_signals(obj: KickableObject3D) -> void:
	obj.cleaned_through_window.connect(_on_object_cleaned)
	obj.bowling_impact.connect(_on_bowling_impact)
	obj.kitten_launched.connect(_on_kitten_launched)
	obj.golden_cart_popped.connect(_on_golden_cart_popped)
	obj.vase_knocked_off_stand.connect(_on_vase_knocked_off_stand)
	obj.vase_broken.connect(_on_vase_broken)
	obj.golden_egg_kicked.connect(_on_golden_egg_kicked)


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

	# Animate expanding Golden Egg shockwave rings!
	for i in range(_golden_waves.size() - 1, -1, -1):
		var we: Dictionary = _golden_waves[i]
		var wlife: float = float(we["life"]) + delta
		we["life"] = wlife
		var wave_node: MeshInstance3D = we["node"]
		var wmat: StandardMaterial3D = we["mat"]
		var wt: float = clampf(wlife / 0.55, 0.0, 1.0)
		var wscale: float = lerpf(0.5, 11.0, wt)
		wave_node.scale = Vector3(wscale, 1.0, wscale)
		if wmat != null:
			wmat.albedo_color.a = (1.0 - wt) * 0.88
		if wlife >= 0.55:
			wave_node.queue_free()
			_golden_waves.remove_at(i)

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
	kitten.reset_physics_interpolation()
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


func _on_vase_knocked_off_stand(world_pos: Vector3) -> void:
	AudioManager.play_sfx("glass_crack", 1.32, -4.0)
	_spawn_floating_text(world_pos + Vector3(0, 0.7, 0), "OFF THE STAND! SMASH ON WALL!", Color(0.68, 0.92, 1.0), 40, 1.35)


func _on_vase_broken(vase: KickableObject3D, smash_pos: Vector3, wall_normal: Vector3) -> void:
	var shard_colors: Array[Color] = [
		Color(0.22, 0.44, 0.92, 0.96),
		Color(0.98, 0.97, 0.93, 0.96),
		Color(1.0, 0.84, 0.20, 0.96),
	]
	_spawn_colored_shards(smash_pos, wall_normal, 14, 7.6, shard_colors)
	AudioManager.play_sfx("glass_shatter", randf_range(1.16, 1.30), -2.5)
	_add_shake(0.52, -wall_normal)
	_hitstop_timer = 0.02

	if not GameState.stage_active:
		return

	GameState.register_object_cleaned(vase.points, false)
	if GameState.objects_cleaned >= GameState.objects_total:
		_trigger_stage_victory()
		return

	var spawn_egg: bool = (forced_golden_egg_outcome == 1) if forced_golden_egg_outcome >= 0 else (randf() < GOLDEN_EGG_SPAWN_CHANCE)
	if spawn_egg:
		var egg_pos := Vector3(vase.global_position.x, 0.0, vase.global_position.z) + wall_normal * 0.55
		var egg: KickableObject3D = OBJECT_SCENE.instantiate()
		egg.position = egg_pos
		entities_layer.add_child(egg)
		egg.setup("golden_egg", true, false)
		_connect_object_signals(egg)
		egg.vel_xz = wall_normal * 3.4
		egg.vel_y = 6.6
		egg.height_y = 0.42
		egg.reset_physics_interpolation()
		objects.append(egg)

		AudioManager.play_sfx("easter_egg", 1.05, -2.0)
		_spawn_floating_text(smash_pos + Vector3(0, 0.95, 0), "GOLDEN EGG!! KICK TO CLEAR ROOM!", Color(1.0, 0.90, 0.20), 50, 1.7)
		hud.show_mom_banner("SECRET: Golden Egg popped out! Kick it to clear the room!", 4.2)
	else:
		_spawn_floating_text(smash_pos + Vector3(0, 0.65, 0), "SMASH! +%d (NO EGG)" % vase.points, Color(0.75, 0.88, 1.0), 44, 1.25)
		hud.show_mom_banner("Vase smashed! No golden egg this time!", 2.8)


func _on_golden_egg_kicked(egg: KickableObject3D, origin_pos: Vector3, _kick_dir: Vector3) -> void:
	egg.consume_golden_egg()
	if not GameState.stage_active:
		return

	# Award bonus & record Easter egg BEFORE launching objects so victory summary includes both!
	GameState.add_bonus_score(500)
	GameState.register_easter_egg("golden_egg", "Golden Egg Room Clear!")

	_spawn_golden_wave(origin_pos)
	var gold_colors: Array[Color] = [Color(1.0, 0.88, 0.22, 0.95)]
	_spawn_colored_shards(origin_pos + Vector3(0, 0.55, 0), Vector3.FORWARD, 18, 9.2, gold_colors, true)
	AudioManager.play_sfx("easter_egg", 1.0, -1.5)
	AudioManager.play_sfx("kick_heavy", 1.08, -2.0)
	_add_shake(0.85)
	_hitstop_timer = 0.035
	_spawn_floating_text(origin_pos + Vector3(0, 1.15, 0), "GOLDEN EGG BLAST! ROOM CLEARED! +500", Color(1.0, 0.92, 0.22), 52, 1.8)
	hud.show_mom_banner("GOLDEN EGG!! ENTIRE ROOM BLASTED CLEAN!", 4.2)

	var target_room_idx: int = _get_room_index_for_pos(origin_pos)
	var bonus_objs: Array[KickableObject3D] = []
	var main_objs: Array[KickableObject3D] = []
	for obj in objects:
		if obj == egg or obj.state != KickableObject3D.State.INSIDE:
			continue
		if _get_room_index_for_pos(obj.global_position) == target_room_idx:
			if obj.is_bonus_only:
				bonus_objs.append(obj)
			else:
				main_objs.append(obj)

	# Launch bonus-only objects first so last mandatory object victory doesn't skip bonus points!
	for obj in bonus_objs:
		var bwin: HouseWindow3D = _find_best_window_for_room(target_room_idx, obj.global_position)
		if bwin != null:
			bwin.force_shatter()
			obj.launch_through_window(bwin.position, bwin.outward_normal)
	for obj in main_objs:
		var mwin: HouseWindow3D = _find_best_window_for_room(target_room_idx, obj.global_position)
		if mwin != null:
			mwin.force_shatter()
			obj.launch_through_window(mwin.position, mwin.outward_normal)


func _spawn_colored_shards(origin: Vector3, normal: Vector3, count: int, max_speed: float, colors: Array[Color], full_circle: bool = false) -> void:
	var base_dir: Vector3 = Vector3(normal.x, 0.0, normal.z)
	if base_dir.length() < 0.01:
		base_dir = Vector3.FORWARD
	base_dir = base_dir.normalized()
	for i in range(count):
		var shard := GlassShard3D.new()
		var spread: float = randf_range(-PI, PI) if full_circle else randf_range(-1.1, 1.1)
		var dir: Vector3 = base_dir.rotated(Vector3.UP, spread)
		var col: Color = colors[i % colors.size()]
		shard.position = origin + Vector3(randf_range(-0.18, 0.18), randf_range(-0.08, 0.24), randf_range(-0.18, 0.18))
		shard.setup(dir, randf_range(max_speed * 0.35, max_speed), col)
		fx_layer.add_child(shard)


func _spawn_golden_wave(origin_pos: Vector3) -> void:
	var wave := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.92
	torus.rings = 32
	torus.ring_segments = 10
	wave.mesh = torus
	var wmat := N64MeshFactory.make_mat(Color(1.0, 0.90, 0.24, 0.88), "", 0.15, 0.4, Color(1.0, 0.78, 0.12), true, Vector3.ONE, false)
	wave.material_override = wmat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(origin_pos.x, 0.25, origin_pos.z)
	wave.scale = Vector3(0.5, 1.0, 0.5)
	fx_layer.add_child(wave)
	_golden_waves.append({"node": wave, "mat": wmat, "life": 0.0})


func _get_room_index_for_pos(pos: Vector3) -> int:
	var rooms: Array = stage_data.get("rooms", [])
	if rooms.is_empty():
		return 0
	var p2 := Vector2(pos.x, pos.z)
	for i in range(rooms.size()):
		if (rooms[i]["rect"] as Rect2).has_point(p2):
			return i
	for i in range(rooms.size()):
		if (rooms[i]["rect"] as Rect2).grow(0.4).has_point(p2):
			return i
	var best_idx: int = 0
	var best_dist: float = INF
	for i in range(rooms.size()):
		var d: float = p2.distance_squared_to((rooms[i]["rect"] as Rect2).get_center())
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func _find_best_window_for_room(room_idx: int, obj_pos: Vector3) -> HouseWindow3D:
	if windows.is_empty():
		return null
	var rooms: Array = stage_data.get("rooms", [])
	var candidates: Array[HouseWindow3D] = []
	if room_idx >= 0 and room_idx < rooms.size():
		var room_rect: Rect2 = (rooms[room_idx]["rect"] as Rect2).grow(0.85)
		for w in windows:
			if room_rect.has_point(Vector2(w.position.x, w.position.z)):
				candidates.append(w)
	if candidates.is_empty():
		candidates = windows
	var best_win: HouseWindow3D = candidates[0]
	var best_d: float = INF
	for w in candidates:
		var d: float = obj_pos.distance_squared_to(w.position)
		if d < best_d:
			best_d = d
			best_win = w
	return best_win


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

	# Victory check ignores bonus-only kittens & golden eggs!
	if GameState.objects_cleaned >= GameState.objects_total and GameState.stage_active:
		_trigger_stage_victory()


func _trigger_stage_victory() -> void:
	if not GameState.stage_active:
		return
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
