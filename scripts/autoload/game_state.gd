extends Node

signal score_changed(new_score: int)
signal combo_changed(new_combo: int, time_ratio: float)
signal cleaned_changed(cleaned: int, total: int)
signal window_smashed(total_smashed: int)
signal timer_adjusted(delta_sec: float, reason: String)
signal easter_egg_triggered(egg_id: String, label: String)
signal input_mode_changed(device: String, mouse_mode: String)
signal stage_cleared(summary: Dictionary)
signal stage_failed(summary: Dictionary)

const COMBO_WINDOW: float = 3.2
const GRANDMA_WINDOW: float = 35.0
const TOTAL_EASTER_EGGS: int = 4
const SAVE_PATH: String = "user://crazy_leg_64_save.cfg"

var current_stage: int = 0
var score: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var max_combo: int = 0
var windows_smashed: int = 0
var objects_total: int = 0
var objects_cleaned: int = 0
var time_limit: float = 130.0
var time_remaining: float = 130.0
var elapsed_time: float = 0.0
var grandma_left_early: bool = false
var phone_used: bool = false
var mcdonalds_result: String = ""
var easter_eggs_found: Array[String] = []
var stage_active: bool = false
var paused: bool = false

var mouse_move_mode: String = "click"  # "click" (R-Click/Hold Move) or "follow" (Cursor-Follow)
var active_input_device: String = "mouse"  # "mouse", "gamepad", or "keyboard"

var best_scores: Dictionary = {}
var best_ranks: Dictionary = {}


func _ready() -> void:
	_register_gamepad_inputs()
	load_progress()


func set_mouse_move_mode(mode: String) -> void:
	var norm: String = "follow" if mode == "follow" else "click"
	if mouse_move_mode == norm:
		return
	mouse_move_mode = norm
	input_mode_changed.emit(active_input_device, mouse_move_mode)


func set_active_input_device(device: String) -> void:
	var norm: String = device
	if norm != "mouse" and norm != "gamepad" and norm != "keyboard":
		norm = "mouse"
	if active_input_device == norm:
		return
	active_input_device = norm
	input_mode_changed.emit(active_input_device, mouse_move_mode)


func _register_gamepad_inputs() -> void:
	# Left Stick + D-Pad movement
	_ensure_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joy_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_ensure_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_ensure_joy_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_ensure_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_ensure_joy_button("move_up", JOY_BUTTON_DPAD_UP)
	_ensure_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_ensure_joy_button("move_down", JOY_BUTTON_DPAD_DOWN)

	# Kick / Charge: A (Cross), RB (R1), RT (R2)
	_ensure_joy_button("kick", JOY_BUTTON_A)
	_ensure_joy_button("kick", JOY_BUTTON_RIGHT_SHOULDER)
	_ensure_joy_axis("kick", JOY_AXIS_TRIGGER_RIGHT, 1.0)

	# Dash: B (Circle), LB (L1), LT (L2)
	_ensure_joy_button("dash", JOY_BUTTON_B)
	_ensure_joy_button("dash", JOY_BUTTON_LEFT_SHOULDER)
	_ensure_joy_axis("dash", JOY_AXIS_TRIGGER_LEFT, 1.0)

	# Call Mom (Portable Phone): X (Square) or Y (Triangle)
	_ensure_joy_button("interact", JOY_BUTTON_X)
	_ensure_joy_button("interact", JOY_BUTTON_Y)

	# Pause / Restart
	_ensure_joy_button("pause", JOY_BUTTON_START)
	_ensure_joy_button("restart", JOY_BUTTON_BACK)

	for act in ["move_left", "move_right", "move_up", "move_down", "kick", "dash"]:
		if InputMap.has_action(act):
			InputMap.action_set_deadzone(act, 0.2)


func _ensure_joy_button(action_name: String, button_index: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadButton and existing.button_index == button_index:
			return
	var ev := InputEventJoypadButton.new()
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)


func _ensure_joy_axis(action_name: String, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadMotion and existing.axis == axis and signf(existing.axis_value) == signf(axis_value):
			return
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = axis_value
	InputMap.action_add_event(action_name, ev)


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
	elapsed_time = 0.0
	grandma_left_early = false
	phone_used = false
	mcdonalds_result = ""
	easter_eggs_found.clear()
	stage_active = true
	paused = false
	score_changed.emit(score)
	combo_changed.emit(0, 0.0)
	cleaned_changed.emit(objects_cleaned, objects_total)


func is_mom_at_grandmas() -> bool:
	return stage_active and not grandma_left_early and elapsed_time < GRANDMA_WINDOW


func adjust_timer(delta_sec: float, reason: String) -> void:
	time_remaining = maxf(1.0, time_remaining + delta_sec)
	if delta_sec > 0.0:
		time_limit = maxf(time_limit, time_remaining)
	timer_adjusted.emit(delta_sec, reason)


func register_window_smash() -> int:
	windows_smashed += 1
	score += 50
	score_changed.emit(score)
	window_smashed.emit(windows_smashed)
	return windows_smashed


func add_bonus_score(points_amount: int) -> void:
	score += points_amount
	score_changed.emit(score)


func register_object_cleaned(base_points: int, is_pet: bool = false) -> Dictionary:
	objects_cleaned += 1
	var info: Dictionary = _award_cleaned_points(base_points, is_pet)
	cleaned_changed.emit(objects_cleaned, objects_total)
	return info


func register_bonus_cleaned(base_points: int, is_pet: bool = true) -> Dictionary:
	"""Awards combo + bonus points for bonus objects (e.g. kittens!) without altering objects_cleaned."""
	return _award_cleaned_points(base_points, is_pet)


func _award_cleaned_points(base_points: int, is_pet: bool) -> Dictionary:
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
	return {
		"awarded": awarded,
		"combo": combo,
		"multiplier": multiplier,
		"is_pet": is_pet,
	}


func register_easter_egg(egg_id: String, label: String) -> bool:
	var is_new: bool = not easter_eggs_found.has(egg_id)
	if is_new:
		easter_eggs_found.append(egg_id)
	easter_egg_triggered.emit(egg_id, label)
	return is_new


func finish_stage_clear() -> Dictionary:
	if not stage_active:
		return {}
	stage_active = false
	paused = false
	var time_bonus: int = int(ceil(maxf(0.0, time_remaining))) * 10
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
		"easter_eggs_count": easter_eggs_found.size(),
		"easter_eggs_total": TOTAL_EASTER_EGGS,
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
		"easter_eggs_count": easter_eggs_found.size(),
		"easter_eggs_total": TOTAL_EASTER_EGGS,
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
