extends SceneTree

var _failures: int = 0


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("FAIL: " + msg)
		print("FAIL: ", msg)


func _run_all_tests() -> void:
	print("=== Crazy Leg Headless Smoke Tests ===")
	await _wait_frames(2)

	# 1. Main scene / TitleScreen loads cleanly
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	_assert_true(main_packed != null, "Main scene resource loads")
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await _wait_frames(4)
	_assert_true(main_node.get_child_count() >= 1, "Main scene spawns TitleScreen view")

	# 2. Switch to HouseLevel and validate geometry for all 3 stages!
	var house_packed: PackedScene = load("res://scenes/game/house_level.tscn")
	_assert_true(house_packed != null, "HouseLevel scene loads")
	var level: HouseLevel = house_packed.instantiate()
	root.add_child(level)
	main_node.queue_free()
	await _wait_frames(4)

	for s_idx in range(LevelData.get_stage_count()):
		level.load_stage(s_idx)
		await _wait_frames(4)
		var data: Dictionary = LevelData.get_stage(s_idx)
		var walls: Array = data["walls"]
		var wins: Array = data["windows"]
		var rooms: Array = data["rooms"]
		var house_rect: Rect2 = data["house_rect"]

		# Verify ZERO wall segments overlap any window opening
		var wall_win_overlap: bool = false
		for wr_var in walls:
			var wr: Rect2 = wr_var
			for w in wins:
				var wpos: Vector2 = w["pos"]
				var span: float = float(w["span"])
				var gap_rect: Rect2
				if str(w["side"]) == "north" or str(w["side"]) == "south":
					gap_rect = Rect2(wpos.x - span * 0.5 + 0.5, wpos.y - 7.5, span - 1.0, 15.0)
				else:
					gap_rect = Rect2(wpos.x - 7.5, wpos.y - span * 0.5 + 0.5, 15.0, span - 1.0)
				if wr.intersects(gap_rect):
					wall_win_overlap = true
					print("  OVERLAP wall=", wr, " win_gap=", gap_rect)
		_assert_true(not wall_win_overlap, "Stage %d: zero wall-window overlaps" % [s_idx + 1])

		# Verify player & every spawned object lie inside house_rect and don't overlap walls
		var p_ok: bool = house_rect.grow(-8.0).has_point(level.player.position)
		for wr_var in walls:
			if (wr_var as Rect2).has_point(level.player.position):
				p_ok = false
		_assert_true(p_ok, "Stage %d: player spawn inside house and clear of walls" % [s_idx + 1])

		var objs_ok: bool = true
		for obj in level.objects:
			var pos: Vector2 = obj.position
			var in_room: bool = false
			for rm in rooms:
				if (rm["rect"] as Rect2).grow(2.0).has_point(pos):
					in_room = true
					break
			if not in_room:
				objs_ok = false
				print("  BAD OBJ (not in room): ", obj.type_id, " at ", pos)
			for wr_var in walls:
				if (wr_var as Rect2).grow(1.0).has_point(pos):
					objs_ok = false
					print("  BAD OBJ (overlaps wall): ", obj.type_id, " at ", pos)
		_assert_true(objs_ok, "Stage %d: all %d objects inside valid rooms and clear of walls" % [s_idx + 1, level.objects.size()])

	# 3. Functional gameplay tests on Stage 1
	level.load_stage(0)
	await _wait_frames(3)
	var gs: Node = root.get_node("GameState")

	# 3a. Quick tap kick launches a light ball!
	var soccer: KickableObject = _find_obj_by_type(level, "soccer_ball")
	_assert_true(soccer != null, "Stage 1 contains soccer_ball")
	level.player.position = soccer.position - Vector2(18, 0)
	await _wait_frames(2)
	var tap_hits: int = level.player.perform_kick(0.0, Vector2.RIGHT)
	_assert_true(tap_hits >= 1, "Tap kick strikes nearby soccer_ball")
	_assert_true(soccer.vel_xy.length() > 100.0, "Tap kick launches soccer_ball > 100 px/s (got %.1f)" % soccer.vel_xy.length())

	# 3b. Charged spring-kick launches heavy coffee_table into intact North Window!
	level.load_stage(0)
	await _wait_frames(3)
	var table: KickableObject = _find_obj_by_type(level, "coffee_table")
	var north_win: HouseWindow = _find_win_by_side(level, "north")
	_assert_true(table != null and north_win != null, "Stage 1 has coffee_table and north window")
	_assert_true(north_win.window_state == HouseWindow.WindowState.INTACT, "North window starts INTACT")
	table.position = north_win.position + Vector2(0, 34)
	level.player.position = table.position + Vector2(0, 20)
	await _wait_frames(2)
	var hits: int = level.player.perform_kick(1.0, Vector2.UP)
	_assert_true(hits >= 1, "Charged spring-kick hits coffee_table")
	var saw_exiting: bool = false
	for _i in range(85):
		await physics_frame
		if table.state == KickableObject.State.EXITING:
			saw_exiting = true
	_assert_true(north_win.window_state == HouseWindow.WindowState.BROKEN, "Coffee table shatters intact north window")
	_assert_true(int(gs.get("windows_smashed")) >= 1, "GameState.windows_smashed incremented")
	_assert_true(int(gs.get("objects_cleaned")) >= 1, "GameState.objects_cleaned incremented")
	_assert_true(int(gs.get("score")) > 0, "GameState.score incremented")
	_assert_true(saw_exiting or table.state == KickableObject.State.OUTSIDE, "Coffee table entered EXITING state")
	_assert_true(table.state == KickableObject.State.OUTSIDE, "Coffee table landed OUTSIDE in yard")

	# 3c. Kicking a pet (cat) through a window deploys safety parachute!
	var cat: KickableObject = _find_obj_by_type(level, "cat")
	_assert_true(cat != null and cat.is_pet, "Stage 1 contains pet cat")
	cat.position = north_win.position + Vector2(0, 30)
	cat.was_kicked_timer = 0.0
	cat.vel_xy = Vector2.ZERO
	level.player.position = cat.position + Vector2(0, 18)
	await _wait_frames(2)
	level.player.perform_kick(0.85, Vector2.UP)
	var saw_parachute: bool = false
	for _i in range(180):
		await physics_frame
		if cat.state == KickableObject.State.EXITING and cat.parachute_sprite.visible:
			saw_parachute = true
		if cat.state == KickableObject.State.OUTSIDE:
			break
	_assert_true(saw_parachute, "Cat deploys safety parachute while EXITING through window")
	_assert_true(cat.state == KickableObject.State.OUTSIDE, "Cat lands safely OUTSIDE on lawn")

	# 3d. Clearing all remaining objects emits stage_cleared and shows victory overlay!
	var cleared_flag := [false]
	gs.connect("stage_cleared", func(_summary): cleared_flag[0] = true)
	for obj in level.objects:
		if obj.state == KickableObject.State.INSIDE:
			obj.launch_through_window(north_win.position, north_win.outward_normal)
	await _wait_frames(3)
	_assert_true(cleared_flag[0], "Clearing all objects emits GameState.stage_cleared")
	_assert_true(level.overlay.visible and level.overlay.title_label.text.contains("CLEAR"), "Victory overlay shown on clear")

	# 3e. Expiring Mom timer emits stage_failed and shows Mom Caught You overlay!
	level.load_stage(0)
	await _wait_frames(3)
	var failed_flag := [false]
	gs.connect("stage_failed", func(_summary): failed_flag[0] = true)
	gs.set("time_remaining", 0.02)
	await _wait_frames(6)
	_assert_true(failed_flag[0], "Timer expiration emits GameState.stage_failed")
	_assert_true(level.overlay.visible and level.overlay.title_label.text.contains("MOM"), "Mom Caught You overlay shown on timeout")

	print("=== Tests finished with %d failure(s) ===" % _failures)
	quit(0 if _failures == 0 else 1)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _find_obj_by_type(level: HouseLevel, t: String) -> KickableObject:
	for obj in level.objects:
		if obj.type_id == t:
			return obj
	return null


func _find_win_by_side(level: HouseLevel, s: String) -> HouseWindow:
	for w in level.windows:
		if w.side == s:
			return w
	return null
