extends Control

const TEX_STORE: Texture2D = preload("res://assets/sprites/ui/store_icon.png")
const TEX_HOUSE: Texture2D = preload("res://assets/sprites/ui/house_icon.png")
const TEX_CAR: Texture2D = preload("res://assets/sprites/ui/mom_car.png")

@onready var cleaned_label: Label = $TopBar/HBox/LeftBox/CleanedLabel
@onready var cleaned_bar: ProgressBar = $TopBar/HBox/LeftBox/CleanedBar
@onready var timer_label: Label = $TopBar/HBox/CenterBox/TimerLabel
@onready var mom_car: TextureRect = $TopBar/HBox/CenterBox/RoadTrack/MomCar
@onready var road_track: Control = $TopBar/HBox/CenterBox/RoadTrack
@onready var score_label: Label = $TopBar/HBox/RightBox/ScoreLabel
@onready var combo_panel: PanelContainer = $TopBar/HBox/RightBox/ComboPanel
@onready var combo_label: Label = $TopBar/HBox/RightBox/ComboPanel/ComboVBox/ComboLabel
@onready var combo_bar: ProgressBar = $TopBar/HBox/RightBox/ComboPanel/ComboVBox/ComboBar
@onready var banner_panel: PanelContainer = $MomBanner
@onready var banner_label: Label = $MomBanner/BannerLabel
@onready var stage_tag: Label = $StageTag
@onready var controls_hint: Label = $ControlsHint

var _banner_timer: float = 0.0
var _hint_timer: float = 0.0
var _flash_time: float = 0.0


func _ready() -> void:
	banner_panel.visible = false
	combo_panel.visible = false
	GameState.score_changed.connect(_on_score_changed)
	GameState.combo_changed.connect(_on_combo_changed)
	GameState.cleaned_changed.connect(_on_cleaned_changed)
	_on_score_changed(GameState.score)
	_on_cleaned_changed(GameState.objects_cleaned, GameState.objects_total)


func set_stage_title(idx: int, title: String) -> void:
	stage_tag.text = "STAGE %d: %s" % [idx + 1, title.to_upper()]


func show_mom_banner(message: String, duration: float = 3.0) -> void:
	banner_label.text = message
	banner_panel.visible = true
	banner_panel.modulate.a = 1.0
	_banner_timer = duration


func update_timer(time_left: float, time_limit: float) -> void:
	var clamped: float = maxf(0.0, time_left)
	var secs_int: int = int(ceil(clamped))
	var mins: int = int(secs_int / 60)
	var secs: int = secs_int % 60
	timer_label.text = "%02d:%02d" % [mins, secs]

	var progress: float = 1.0 - (clamped / maxf(1.0, time_limit))
	progress = clampf(progress, 0.0, 1.0)
	var min_x: float = 14.0
	var max_x: float = maxf(min_x, road_track.size.x - 36.0)
	mom_car.position.x = lerpf(min_x, max_x, progress)

	if clamped <= 10.0:
		_flash_time += get_process_delta_time() * 11.0
		var col: Color = Color(1.0, 0.25, 0.22) if sin(_flash_time) > 0.0 else Color(1.0, 0.92, 0.45)
		timer_label.add_theme_color_override("font_color", col)
	elif clamped <= 25.0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.24))
	else:
		timer_label.add_theme_color_override("font_color", Color(0.55, 0.98, 0.56))


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_panel.visible = false
		elif _banner_timer < 0.5:
			banner_panel.modulate.a = clampf(_banner_timer / 0.5, 0.0, 1.0)

	_hint_timer += delta
	if _hint_timer > 5.0 and controls_hint.modulate.a > 0.42:
		controls_hint.modulate.a = maxf(0.42, controls_hint.modulate.a - delta * 0.2)


func _on_score_changed(new_score: int) -> void:
	score_label.text = "%05d" % new_score


func _on_combo_changed(new_combo: int, ratio: float) -> void:
	if new_combo >= 2:
		combo_panel.visible = true
		combo_label.text = "x%d COMBO!" % mini(new_combo, 5)
		combo_bar.value = clampf(ratio, 0.0, 1.0) * 100.0
	else:
		combo_panel.visible = false


func _on_cleaned_changed(cleaned: int, total: int) -> void:
	cleaned_label.text = "CLEANED %d/%d" % [cleaned, total]
	cleaned_bar.max_value = maxf(1.0, float(total))
	cleaned_bar.value = float(cleaned)
