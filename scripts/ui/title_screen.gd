extends Control

signal start_stage_requested(stage_idx: int)

@onready var logo: TextureRect = $CenterVBox/Logo
@onready var demo_player: Sprite2D = $DemoStage/DemoPlayer
@onready var demo_ball: Sprite2D = $DemoStage/DemoBall
@onready var demo_win: Sprite2D = $DemoStage/DemoWindow
@onready var play_btn: Button = $CenterVBox/PlayBtn
@onready var stage_buttons: Array[Button] = [
	$CenterVBox/StagesRow/Stage1Btn,
	$CenterVBox/StagesRow/Stage2Btn,
	$CenterVBox/StagesRow/Stage3Btn,
]

const TEX_WIN_INTACT: Texture2D = preload("res://assets/sprites/environment/window_v_intact.png")
const TEX_WIN_BROKEN: Texture2D = preload("res://assets/sprites/environment/window_v_broken.png")

var _t: float = 0.0
var _selected_stage: int = 0
var _logo_base_y: float = 0.0


func _ready() -> void:
	play_btn.pressed.connect(func(): start_stage_requested.emit(_selected_stage))
	for i in range(stage_buttons.size()):
		var idx: int = i
		stage_buttons[i].pressed.connect(func(): _on_stage_selected(idx))
	refresh_stage_labels()


func refresh_stage_labels() -> void:
	var short_names: Array[String] = ["1: Living Room", "2: Play & Kitchen", "3: Full House"]
	for i in range(stage_buttons.size()):
		var best_s: int = GameState.get_best_score(i)
		var best_r: String = GameState.get_best_rank(i)
		var txt: String = short_names[i]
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


func _process(delta: float) -> void:
	_t += delta
	# Gentle logo hover
	if _logo_base_y == 0.0:
		_logo_base_y = logo.position.y
	logo.position.y = _logo_base_y + sin(_t * 3.0) * 2.5

	# Looping slapstick title demo: windup -> kick -> ball blasts through window!
	var cycle: float = fmod(_t, 2.8)
	if cycle < 0.85:
		demo_player.frame = 8 + clampi(int((cycle / 0.85) * 4.0), 0, 3)  # Charge
		demo_ball.position = Vector2(394, 214)
		demo_ball.rotation = 0.0
		demo_ball.visible = true
		demo_win.texture = TEX_WIN_INTACT
	elif cycle < 1.15:
		var k: float = (cycle - 0.85) / 0.30
		demo_player.frame = 12 + clampi(int(k * 4.0), 0, 3)  # Kick!
		demo_ball.position = Vector2(lerpf(394.0, 444.0, k), 214.0 - sin(k * PI) * 18.0)
		demo_ball.rotation = k * 8.0
		demo_win.texture = TEX_WIN_BROKEN if k > 0.55 else TEX_WIN_INTACT
	else:
		var rest: float = (cycle - 1.15) / 1.65
		demo_player.frame = int(_t * 5.0) % 4
		demo_ball.visible = rest < 0.25
		demo_ball.position = Vector2(lerpf(444.0, 492.0, minf(1.0, rest * 4.0)), 212.0 - sin(minf(1.0, rest * 4.0) * PI) * 10.0)
		demo_win.texture = TEX_WIN_BROKEN
