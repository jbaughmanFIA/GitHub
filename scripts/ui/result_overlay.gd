extends Control

signal resume_requested
signal next_stage_requested
signal retry_requested
signal title_requested

const TEX_MOM_OK: Texture2D = preload("res://assets/sprites/ui/mom_surprised.png")
const TEX_MOM_MAD: Texture2D = preload("res://assets/sprites/ui/mom_mad.png")

const WIN_QUOTES: Array[String] = [
	"\"Spotless! Wait... did the cat just leave kittens on the lawn?!\"",
	"\"Grandma sends cookies, and I got McDonald's — wait WHERE'S THE TV?!\"",
	"\"Best cleaning job ever! Don't ask me about the missing windows!\"",
]

const LOSE_QUOTES: Array[String] = [
	"\"CRAZY LEG!! I LEFT GRANDMA'S EARLY AND YOU STILL DIDN'T CLEAN?!\"",
	"\"NO McDonald's AND NO TV! Wait why is there a kitten on the ceiling?!\"",
	"\"Don't look at me with those 64-bit spring sneakers — START OVER!\"",
]

@onready var title_label: Label = $Card/VBox/TitleLabel
@onready var portrait: TextureRect = $Card/VBox/TopRow/Portrait
@onready var rank_badge: Label = $Card/VBox/TopRow/StatsBox/RankLabel
@onready var stats_label: Label = $Card/VBox/TopRow/StatsBox/StatsLabel
@onready var quote_label: Label = $Card/VBox/QuoteLabel
@onready var btn_primary: Button = $Card/VBox/BtnRow/PrimaryBtn
@onready var btn_retry: Button = $Card/VBox/BtnRow/RetryBtn
@onready var btn_title: Button = $Card/VBox/BtnRow/TitleBtn

var _mode: String = "hidden"


func _ready() -> void:
	visible = false
	btn_primary.pressed.connect(_on_primary_pressed)
	btn_retry.pressed.connect(func(): retry_requested.emit())
	btn_title.pressed.connect(func(): title_requested.emit())


func hide_overlay() -> void:
	_mode = "hidden"
	visible = false


func show_pause() -> void:
	_mode = "pause"
	visible = true
	title_label.text = "PAUSED"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	portrait.texture = TEX_MOM_OK
	rank_badge.text = "HOLD ON!"
	stats_label.text = "Cleaned: %d / %d  |  Score: %d\nEaster Eggs Found: %d / %d\nTime Left: %ds" % [
		GameState.objects_cleaned,
		GameState.objects_total,
		GameState.score,
		GameState.easter_eggs_found.size(),
		GameState.TOTAL_EASTER_EGGS,
		int(ceil(maxf(0.0, GameState.time_remaining))),
	]
	quote_label.text = "Mom's still driving from Grandma's — catch your breath!"
	btn_primary.text = "RESUME"
	btn_primary.visible = true
	btn_retry.text = "RESTART"
	btn_retry.visible = true
	btn_title.visible = true
	_focus_button(btn_primary)


func show_victory(summary: Dictionary) -> void:
	_mode = "win"
	visible = true
	var stage_idx: int = int(summary.get("stage_index", 0))
	var has_next: bool = stage_idx < LevelData.get_stage_count() - 1
	title_label.text = "HOUSE CLEANED 64!" if not has_next else "STAGE %d CLEAR!" % [stage_idx + 1]
	title_label.add_theme_color_override("font_color", Color(0.52, 0.98, 0.56))
	portrait.texture = TEX_MOM_OK
	var rank: String = str(summary.get("rank", "B"))
	var best_tag: String = "  NEW BEST!" if bool(summary.get("is_new_best", false)) else ""
	rank_badge.text = "RANK: %s%s" % [rank, best_tag]
	stats_label.text = "Score: %d  (Time +%d)\nWindows Smashed: %d  |  Max Combo: x%d\nEaster Eggs Found: %d / %d" % [
		int(summary.get("score", 0)),
		int(summary.get("time_bonus", 0)),
		int(summary.get("windows_smashed", 0)),
		maxi(1, int(summary.get("max_combo", 1))),
		int(summary.get("easter_eggs_count", 0)),
		int(summary.get("easter_eggs_total", GameState.TOTAL_EASTER_EGGS)),
	]
	quote_label.text = WIN_QUOTES[stage_idx % WIN_QUOTES.size()]
	btn_primary.text = "NEXT STAGE" if has_next else "PLAY STAGE 1"
	btn_primary.visible = true
	btn_retry.text = "REPLAY"
	btn_retry.visible = true
	btn_title.visible = true
	_focus_button(btn_primary)


func show_failed(summary: Dictionary) -> void:
	_mode = "lose"
	visible = true
	var stage_idx: int = int(summary.get("stage_index", 0))
	title_label.text = "MOM'S HOME!"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
	portrait.texture = TEX_MOM_MAD
	rank_badge.text = "BUSTED!"
	stats_label.text = "Objects Left Inside: %d  (%d / %d)\nScore: %d\nEaster Eggs Found: %d / %d" % [
		int(summary.get("remaining", 0)),
		int(summary.get("cleaned", 0)),
		int(summary.get("total", 0)),
		int(summary.get("score", 0)),
		int(summary.get("easter_eggs_count", 0)),
		int(summary.get("easter_eggs_total", GameState.TOTAL_EASTER_EGGS)),
	]
	quote_label.text = LOSE_QUOTES[stage_idx % LOSE_QUOTES.size()]
	btn_primary.visible = false
	btn_retry.text = "TRY AGAIN"
	btn_retry.visible = true
	btn_title.visible = true
	_focus_button(btn_retry)


func _focus_button(btn: Button) -> void:
	if btn != null and btn.is_inside_tree() and DisplayServer.get_name() != "headless":
		btn.grab_focus()


func _on_primary_pressed() -> void:
	if _mode == "pause":
		resume_requested.emit()
	elif _mode == "win":
		next_stage_requested.emit()
