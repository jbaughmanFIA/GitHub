extends Node

const TITLE_SCENE: PackedScene = preload("res://scenes/ui/title_screen.tscn")
const HOUSE_SCENE: PackedScene = preload("res://scenes/game/house_level.tscn")

var _current_view: Node = null


func _ready() -> void:
	show_title()


func show_title() -> void:
	_clear_view()
	AudioManager.stop_bgm()
	AudioManager.stop_charge_hum()
	GameState.stage_active = false
	GameState.paused = false
	var title: Node = TITLE_SCENE.instantiate()
	title.start_stage_requested.connect(start_game)
	add_child(title)
	_current_view = title


func start_game(stage_idx: int) -> void:
	_clear_view()
	GameState.current_stage = stage_idx
	var level: HouseLevel = HOUSE_SCENE.instantiate()
	level.return_to_title_requested.connect(show_title)
	add_child(level)
	_current_view = level


func _clear_view() -> void:
	if _current_view != null:
		_current_view.queue_free()
		_current_view = null
