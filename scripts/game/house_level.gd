class_name HouseLevel
extends Node2D

signal return_to_title_requested

const TEX_GRASS: Texture2D = preload("res://assets/sprites/environment/grass_yard.png")
const TEX_DRIVEWAY: Texture2D = preload("res://assets/sprites/environment/driveway.png")
const TEX_WALL: Texture2D = preload("res://assets/sprites/environment/wall_top.png")
const TEX_WOOD: Texture2D = preload("res://assets/sprites/environment/floor_wood.png")
const TEX_BUSH: Texture2D = preload("res://assets/sprites/environment/bush.png")
const TEX_FENCE: Texture2D = preload("res://assets/sprites/environment/fence_h.png")

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/player.tscn")
const OBJECT_SCENE: PackedScene = preload("res://scenes/entities/kickable_object.tscn")
const WINDOW_SCENE: PackedScene = preload("res://scenes/entities/house_window.tscn")

@onready var world_layer: Node2D = $WorldLayer
@onready var entities_layer: Node2D = $EntitiesLayer
@onready var fx_layer: Node2D = $FXLayer
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $CanvasLayer/HUD
@onready var overlay: Control = $CanvasLayer/ResultOverlay

var stage_data: Dictionary = {}
var player: Player
var windows: Array[HouseWindow] = []
var objects: Array[KickableObject] = []

var _hitstop_timer: float = 0.0
var _shake_trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _warned_25: bool = false
var _warned_10: bool = false
var _last_tick_sec: int = -1
var _urgency_level: int = 0
var _world_rect: Rect2 = Rect2(0, 0, 480, 328)


func _ready() -> void:
	overlay.resume_requested.connect(_on_resume)
	overlay.next_stage_requested.connect(_on_next_stage)
	overlay.retry_requested.connect(_on_retry)
	overlay.title_requested.connect(_on_title)
	load_stage(GameState.current_stage)


func load_stage(stage_idx: int) -> void:
	_clear_stage()
	stage_data = LevelData.get_stage(stage_idx)
	_world_rect = stage_data["world_rect"]

	_build_environment()
	_build_walls()
	_build_windows()
	_spawn_player_and_objects()

	_hitstop_timer = 0.0
	_shake_trauma = 0.0
	_warned_25 = false
	_warned_10 = false
	_last_tick_sec = -1
	_urgency_level = 0

	GameState.start_stage(stage_idx, objects.size(), float(stage_data["time_limit"]))
	hud.set_stage_title(stage_idx, str(stage_data["title"]))
	hud.update_timer(GameState.time_remaining, GameState.time_limit)
	hud.show_mom_banner("MOM: Just left the store — CLEAN THE HOUSE!", 3.2)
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
	player = null


func _make_tiled_sprite(tex: Texture2D, rect: Rect2, z: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_enabled = true
	sp.region_rect = Rect2(Vector2.ZERO, rect.size)
	sp.centered = false
	sp.position = rect.position
	sp.z_index = z
	return sp


func _build_environment() -> void:
	# Lush grass yard covering whole world + small buffer for camera shake
	var yard_rect := _world_rect.grow(40.0)
	world_layer.add_child(_make_tiled_sprite(TEX_GRASS, yard_rect, -10))

	# Concrete driveway leading out from house
	if stage_data.has("driveway_rect"):
		world_layer.add_child(_make_tiled_sprite(TEX_DRIVEWAY, stage_data["driveway_rect"], -9))

	# White picket fence along north yard border
	var fence_rect := Rect2(8.0, 12.0, _world_rect.size.x - 16.0, 16.0)
	world_layer.add_child(_make_tiled_sprite(TEX_FENCE, fence_rect, -6))

	# Base hardwood fill across entire house footprint so doorway seams never show grass!
	var hr: Rect2 = stage_data["house_rect"]
	world_layer.add_child(_make_tiled_sprite(TEX_WOOD, hr.grow(-4.0), -5))

	# Outer foundation drop shadow around house
	var shadow := ColorRect.new()
	shadow.position = hr.position + Vector2(6.0, 6.0)
	shadow.size = hr.size
	shadow.color = Color(0.06, 0.14, 0.06, 0.38)
	shadow.z_index = -8
	world_layer.add_child(shadow)

	# Room floor textures
	for room in stage_data["rooms"]:
		var r_rect: Rect2 = room["rect"]
		var tex_path: String = str(room["floor"])
		if ResourceLoader.exists(tex_path):
			world_layer.add_child(_make_tiled_sprite(load(tex_path), r_rect, -4))

	# Decorative rugs
	for rug in stage_data.get("rugs", []):
		var r_tex_path: String = str(rug["tex"])
		if ResourceLoader.exists(r_tex_path):
			var rsp := Sprite2D.new()
			rsp.texture = load(r_tex_path)
			rsp.position = rug["pos"]
			rsp.z_index = -2
			world_layer.add_child(rsp)

	# Yard shrubs
	for bpos in stage_data.get("bushes", []):
		var bush := Sprite2D.new()
		bush.texture = TEX_BUSH
		bush.position = bpos
		bush.z_index = 4
		world_layer.add_child(bush)


func _build_walls() -> void:
	for rect_var in stage_data["walls"]:
		var rect: Rect2 = rect_var
		var body := StaticBody2D.new()
		body.collision_layer = 1  # Layer 1: walls
		body.collision_mask = 0
		body.position = rect.get_center()

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		col.shape = shape
		body.add_child(col)

		var visual := _make_tiled_sprite(TEX_WALL, Rect2(-rect.size * 0.5, rect.size), 8)
		body.add_child(visual)

		world_layer.add_child(body)


func _build_windows() -> void:
	for wdef in stage_data["windows"]:
		var win: HouseWindow = WINDOW_SCENE.instantiate()
		win.position = wdef["pos"]
		world_layer.add_child(win)
		win.setup(str(wdef["side"]), float(wdef["span"]))
		win.window_shattered.connect(_on_window_shattered)
		win.window_cracked.connect(_on_window_cracked)
		windows.append(win)


func _spawn_player_and_objects() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = stage_data["player_spawn"]
	entities_layer.add_child(player)
	player.kicked.connect(_on_player_kicked)

	for odef in stage_data["objects"]:
		var obj: KickableObject = OBJECT_SCENE.instantiate()
		obj.position = odef["pos"]
		entities_layer.add_child(obj)
		obj.setup(str(odef["type"]))
		obj.cleaned_through_window.connect(_on_object_cleaned)
		obj.bowling_impact.connect(_on_bowling_impact)
		objects.append(obj)


func _configure_camera() -> void:
	camera.limit_left = int(_world_rect.position.x) - 16
	camera.limit_top = int(_world_rect.position.y) - 38
	camera.limit_right = int(_world_rect.end.x) + 16
	camera.limit_bottom = int(_world_rect.end.y) + 18
	camera.position = player.position if player else _world_rect.get_center()
	camera.reset_smoothing()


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
	# Manual hitstop skips gameplay updates cleanly without mutating Engine.time_scale
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	_update_camera(delta)

	if not GameState.stage_active or GameState.paused:
		return

	GameState.time_remaining = maxf(0.0, GameState.time_remaining - delta)
	hud.update_timer(GameState.time_remaining, GameState.time_limit)

	# Mom urgency callouts & escalating tempo!
	if GameState.time_remaining <= 25.0 and not _warned_25:
		_warned_25 = true
		_urgency_level = 1
		AudioManager.set_bgm_urgency(1)
		hud.show_mom_banner("MOM: Passing the park — almost home!", 3.0)
	if GameState.time_remaining <= 10.0 and not _warned_10:
		_warned_10 = true
		_urgency_level = 2
		AudioManager.set_bgm_urgency(2)
		hud.show_mom_banner("MOM: Turning onto our street!! HURRY!", 3.2)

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
	_add_shake(0.85, Vector2.DOWN)
	overlay.show_failed(summary)


func _update_camera(delta: float) -> void:
	if player != null:
		var target: Vector2 = player.position + player.aim_dir * 16.0
		camera.position = camera.position.lerp(target, minf(1.0, delta * 7.5))
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.8)
		var amt: float = _shake_trauma * _shake_trauma * 8.0
		camera.offset = Vector2(randf_range(-amt, amt), randf_range(-amt, amt)) + _shake_dir * (amt * 0.45)
	else:
		camera.offset = Vector2.ZERO


func _add_shake(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + amount)
	if dir.length() > 0.01:
		_shake_dir = dir.normalized()


func _spawn_floating_text(pos: Vector2, text: String, col: Color, size: int = 11) -> void:
	var ft := FloatingText.new()
	ft.position = pos
	ft.setup(text, col, size)
	fx_layer.add_child(ft)


func _on_player_kicked(is_charged: bool, _power: float, hit_count: int, aim_dir: Vector2) -> void:
	if is_charged and hit_count > 0:
		_hitstop_timer = 0.045
		_add_shake(0.5, aim_dir)
	elif hit_count > 0:
		_add_shake(0.22, aim_dir)


func _on_bowling_impact(world_pos: Vector2, intensity: float) -> void:
	_add_shake(0.2 * intensity)
	var dust := DustPuff.new()
	dust.position = world_pos
	dust.setup(Vector2(0.0, -10.0), 0.65)
	fx_layer.add_child(dust)


func _on_window_cracked(world_pos: Vector2) -> void:
	_add_shake(0.28)
	_spawn_floating_text(world_pos + Vector2(0, -14), "CRACK!", Color(0.75, 0.94, 1.0), 9)


func _on_window_shattered(world_pos: Vector2) -> void:
	_hitstop_timer = 0.04
	_add_shake(0.68)
	_spawn_floating_text(world_pos + Vector2(0, -18), "CRASH! +50", Color(0.72, 0.96, 1.0), 11)


func _on_object_cleaned(obj: KickableObject, win_pos: Vector2) -> void:
	var info: Dictionary = GameState.register_object_cleaned(obj.points, obj.is_pet)
	var awarded: int = int(info["awarded"])
	var combo: int = int(info["combo"])
	if obj.is_pet:
		_spawn_floating_text(win_pos + Vector2(0, -8), "SAFE! +%d" % awarded, Color(0.65, 1.0, 0.62), 11)
	elif combo >= 2:
		_spawn_floating_text(win_pos + Vector2(0, -8), "+%d x%d!" % [awarded, mini(combo, 5)], Color(1.0, 0.9, 0.25), 12)
	else:
		_spawn_floating_text(win_pos + Vector2(0, -8), "+%d" % awarded, Color(1.0, 0.95, 0.55), 10)
	AudioManager.play_sfx("score_pop", 1.0 + minf(0.4, (combo - 1) * 0.08), -5.0)

	# Check if all household objects have been launched out!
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
