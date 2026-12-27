extends Control

signal start_stage_requested(stage_idx: int)

@onready var logo: TextureRect = $CenterVBox/Logo
@onready var play_btn: Button = $CenterVBox/PlayBtn
@onready var mouse_mode_btn: Button = $CenterVBox/MouseModeBtn
@onready var stage_buttons: Array[Button] = [
	$CenterVBox/StagesRow/Stage1Btn,
	$CenterVBox/StagesRow/Stage2Btn,
	$CenterVBox/StagesRow/Stage3Btn,
]
@onready var viewport_3d: SubViewport = $SubViewportContainer/SubViewport

var _t: float = 0.0
var _selected_stage: int = 0
var _logo_base_y: float = 0.0
var _demo_turntable: Node3D
var _demo_spring: Node3D
var _demo_coils: Node3D
var _demo_ball: Node3D


func _ready() -> void:
	play_btn.pressed.connect(func(): start_stage_requested.emit(_selected_stage))
	mouse_mode_btn.pressed.connect(_on_toggle_mouse_mode)
	GameState.input_mode_changed.connect(func(_d, _m): _refresh_mouse_mode_btn())
	for i in range(stage_buttons.size()):
		var idx: int = i
		stage_buttons[i].pressed.connect(func(): _on_stage_selected(idx))
	refresh_stage_labels()
	_refresh_mouse_mode_btn()
	_build_3d_diorama()
	if DisplayServer.get_name() != "headless":
		play_btn.grab_focus()


func _on_toggle_mouse_mode() -> void:
	var next_mode: String = "follow" if GameState.mouse_move_mode == "click" else "click"
	GameState.set_mouse_move_mode(next_mode)
	_refresh_mouse_mode_btn()


func _refresh_mouse_mode_btn() -> void:
	if mouse_mode_btn == null:
		return
	if GameState.mouse_move_mode == "follow":
		mouse_mode_btn.text = "Mouse Mode: Follow Cursor"
	else:
		mouse_mode_btn.text = "Mouse Mode: Right-Click Move"


func refresh_stage_labels() -> void:
	var labels: Array[String] = [
		"1: Living Room (2:10)",
		"2: Play & Kitchen (2:50)",
		"3: Full House (3:40)",
	]
	for i in range(stage_buttons.size()):
		var best_s: int = GameState.get_best_score(i)
		var best_r: String = GameState.get_best_rank(i)
		var txt: String = labels[i]
		if best_s > 0:
			txt += "\n[%s] %d" % [best_r if best_r != "" else "C", best_s]
		else:
			txt += "\nNEW"
		stage_buttons[i].text = txt
		stage_buttons[i].button_pressed = (i == _selected_stage)


func _on_stage_selected(idx: int) -> void:
	_selected_stage = idx
	refresh_stage_labels()
	start_stage_requested.emit(idx)


func _build_3d_diorama() -> void:
	if viewport_3d == null or DisplayServer.get_name() == "headless":
		return
	var stage := Node3D.new()
	viewport_3d.add_child(stage)

	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.56, 0.94)
	sky_mat.sky_horizon_color = Color(0.72, 0.88, 0.99)
	sky_mat.ground_bottom_color = Color(0.28, 0.56, 0.24)
	sky_mat.ground_horizon_color = Color(0.58, 0.84, 0.50)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.91, 0.97)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.78, 0.55, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.18
	stage.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.55, -2.35, 0.0)
	fill.light_color = Color(0.76, 0.88, 1.0)
	fill.light_energy = 0.42
	stage.add_child(fill)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 3.0, 6.2)
	cam.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)
	cam.fov = 38.0
	cam.current = true
	stage.add_child(cam)

	_demo_turntable = Node3D.new()
	stage.add_child(_demo_turntable)

	# Smooth rounded floating SM64 hardwood island slice!
	var slab := N64MeshFactory._add_rounded_slab(
		_demo_turntable,
		Vector3(6.8, 0.44, 4.6),
		Vector3(0, -0.22, 0),
		N64MeshFactory.make_mat(Color.WHITE, "res://assets/textures/wood_planks.png", 0.56, 0.0, Color.BLACK, false, Vector3(3, 2, 1)),
		0.14,
		false
	)
	slab.name = "IslandSlab"

	# Smooth rounded Crazy Leg hero rig posing & kicking a high-segment soccer ball!
	var rig: Dictionary = N64MeshFactory.build_player_rig()
	var hero: Node3D = rig["root"]
	hero.position = Vector3(-1.25, 0, 0.3)
	hero.rotation.y = PI * 0.48
	_demo_turntable.add_child(hero)
	_demo_spring = rig["spring_pivot"]
	_demo_coils = rig["spring_coils"]

	var ball_built: Dictionary = N64MeshFactory.build_object_mesh("soccer_ball")
	_demo_ball = ball_built["root"]
	_demo_ball.position = Vector3(0.15, 0, 0.3)
	_demo_turntable.add_child(_demo_ball)

	var cat_built: Dictionary = N64MeshFactory.build_object_mesh("cat")
	var cat_n: Node3D = cat_built["root"]
	cat_n.position = Vector3(1.55, 0, -0.85)
	cat_n.rotation.y = -0.6
	_demo_turntable.add_child(cat_n)

	var tv_built: Dictionary = N64MeshFactory.build_object_mesh("tv_crt")
	var tv_n: Node3D = tv_built["root"]
	tv_n.position = Vector3(-1.85, 0, -1.2)
	tv_n.rotation.y = 0.5
	_demo_turntable.add_child(tv_n)


func _process(delta: float) -> void:
	_t += delta
	if _logo_base_y == 0.0:
		_logo_base_y = logo.position.y
	logo.position.y = _logo_base_y + sin(_t * 2.8) * 5.0

	if _demo_turntable != null:
		_demo_turntable.rotation.y = sin(_t * 0.45) * 0.38
		var cycle: float = fmod(_t, 2.4)
		if cycle < 0.7:
			var r: float = cycle / 0.7
			_demo_spring.rotation.x = 0.85 * r
			_demo_coils.scale.y = maxf(0.45, 1.0 - 0.52 * r)
			_demo_ball.position = Vector3(0.15, 0.0, 0.3)
		elif cycle < 1.1:
			var k: float = (cycle - 0.7) / 0.4
			_demo_spring.rotation.x = -1.25 * sin(k * PI)
			_demo_coils.scale.y = 1.0 + 0.9 * sin(k * PI)
			_demo_ball.position = Vector3(lerpf(0.15, 2.6, k), sin(k * PI) * 1.15, 0.3)
			_demo_ball.rotation.z = -k * 9.0
		else:
			_demo_spring.rotation.x = AccelerationEngine.exp_damp(_demo_spring.rotation.x, 0.0, 10.0, delta)
			_demo_coils.scale.y = AccelerationEngine.exp_damp(_demo_coils.scale.y, 1.0, 10.0, delta)
			_demo_ball.position = Vector3(lerpf(2.6, 0.15, minf(1.0, (cycle - 1.1) * 1.4)), 0.0, 0.3)
