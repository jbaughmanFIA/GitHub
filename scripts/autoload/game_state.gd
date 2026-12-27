extends Node

signal score_changed(new_score: int)
signal combo_changed(new_combo: int, time_ratio: float)
signal cleaned_changed(cleaned: int, total: int)
signal window_smashed(total_smashed: int)
signal stage_cleared(summary: Dictionary)
signal stage_failed(summary: Dictionary)

const COMBO_WINDOW: float = 3.2
const SAVE_PATH: String = "user://crazy_leg_save.cfg"

var current_stage: int = 0
var score: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var max_combo: int = 0
var windows_smashed: int = 0
var objects_total: int = 0
var objects_cleaned: int = 0
var time_limit: float = 65.0
var time_remaining: float = 65.0
var stage_active: bool = false
var paused: bool = false

var best_scores: Dictionary = {}
var best_ranks: Dictionary = {}


func _ready() -> void:
	load_progress()


func _process(delta: float) -> void:
	if not stage_active or paused:
		return
	if combo > 0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo = 0
			combo_changed.emit(0, 0.0)
		else:
			combo_changed.emit(combo, combo_timer / COMBO_WINDOW)


func start_stage(stage_idx: int, total_objects: int, stage_time_limit: float) -> void:
	current_stage = stage_idx
	score = 0
	combo = 0
	combo_timer = 0.0
	max_combo = 0
	windows_smashed = 0
	objects_total = total_objects
	objects_cleaned = 0
	time_limit = stage_time_limit
	time_remaining = stage_time_limit
	stage_active = true
	paused = false
	score_changed.emit(score)
	combo_changed.emit(0, 0.0)
	cleaned_changed.emit(objects_cleaned, objects_total)


func register_window_smash() -> int:
	windows_smashed += 1
	score += 50
	score_changed.emit(score)
	window_smashed.emit(windows_smashed)
	return windows_smashed


func register_object_cleaned(base_points: int, is_pet: bool = false) -> Dictionary:
	objects_cleaned += 1
	if combo_timer > 0.0:
		combo += 1
	else:
		combo = 1
	combo_timer = COMBO_WINDOW
	if combo > max_combo:
		max_combo = combo

	var multiplier: int = mini(combo, 5)
	var awarded: int = base_points * multiplier
	if is_pet:
		awarded += 50
	score += awarded

	score_changed.emit(score)
	combo_changed.emit(combo, 1.0)
	cleaned_changed.emit(objects_cleaned, objects_total)

	return {
		"awarded": awarded,
		"combo": combo,
		"multiplier": multiplier,
		"is_pet": is_pet,
	}


func finish_stage_clear() -> Dictionary:
	if not stage_active:
		return {}
	stage_active = false
	paused = false
	var time_bonus: int = int(ceil(maxf(0.0, time_remaining))) * 15
	score += time_bonus
	score_changed.emit(score)

	var rank: String = compute_rank(time_remaining, time_limit, max_combo)
	var prev_best: int = int(best_scores.get(current_stage, 0))
	var is_new_best: bool = score > prev_best
	if is_new_best:
		best_scores[current_stage] = score
	var prev_rank: String = str(best_ranks.get(current_stage, ""))
	if _rank_value(rank) >= _rank_value(prev_rank):
		best_ranks[current_stage] = rank
	save_progress()

	var summary: Dictionary = {
		"stage_index": current_stage,
		"score": score,
		"time_bonus": time_bonus,
		"time_left": time_remaining,
		"time_limit": time_limit,
		"windows_smashed": windows_smashed,
		"max_combo": max_combo,
		"rank": rank,
		"is_new_best": is_new_best,
		"cleaned": objects_cleaned,
		"total": objects_total,
	}
	stage_cleared.emit(summary)
	return summary


func finish_stage_fail() -> Dictionary:
	if not stage_active:
		return {}
	stage_active = false
	paused = false
	var summary: Dictionary = {
		"stage_index": current_stage,
		"score": score,
		"windows_smashed": windows_smashed,
		"max_combo": max_combo,
		"cleaned": objects_cleaned,
		"total": objects_total,
		"remaining": maxi(0, objects_total - objects_cleaned),
	}
	stage_failed.emit(summary)
	return summary


func compute_rank(time_left: float, limit: float, combo_peak: int) -> String:
	var ratio: float = 0.0 if limit <= 0.0 else time_left / limit
	if ratio >= 0.42 or (ratio >= 0.32 and combo_peak >= 4):
		return "S"
	if ratio >= 0.25 or combo_peak >= 3:
		return "A"
	if ratio >= 0.10:
		return "B"
	return "C"


func _rank_value(rank: String) -> int:
	match rank:
		"S":
			return 4
		"A":
			return 3
		"B":
			return 2
		"C":
			return 1
		_:
			return 0


func save_progress() -> void:
	var cfg := ConfigFile.new()
	for idx in best_scores.keys():
		cfg.set_value("best_scores", str(idx), int(best_scores[idx]))
	for idx in best_ranks.keys():
		cfg.set_value("best_ranks", str(idx), str(best_ranks[idx]))
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	if cfg.has_section("best_scores"):
		for key in cfg.get_section_keys("best_scores"):
			best_scores[int(key)] = int(cfg.get_value("best_scores", key, 0))
	if cfg.has_section("best_ranks"):
		for key in cfg.get_section_keys("best_ranks"):
			best_ranks[int(key)] = str(cfg.get_value("best_ranks", key, ""))


func get_best_score(stage_idx: int) -> int:
	return int(best_scores.get(stage_idx, 0))


func get_best_rank(stage_idx: int) -> String:
	return str(best_ranks.get(stage_idx, ""))
