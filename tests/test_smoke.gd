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
	print("=== Crazy Leg 64 (Low-Poly 3D) Headless Smoke Tests ===")
	await _wait_frames(2)

	# 1. Main scene / 3D TitleScreen loads cleanly
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	_assert_true(main_packed != null, "Main scene resource loads")
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await _wait_frames(4)
	_assert_true(main_node.get_child_count() >= 1, "Main scene spawns 3D TitleScreen view")

	# 2. Validate 3D HouseLevel geometry & DOUBLED timers across all 3 stages
	var house_packed: PackedScene = load("res://scenes/game/house_level.tscn")
	_assert_true(house_packed != null, "3D HouseLevel scene loads")
	var level: HouseLevel = house_packed.instantiate()
	root.add_child(level)
	main_node.queue_free()
	await _wait_frames(4)

	var expected_timers: Array[float] = [130.0, 170.0, 220.0]
	for s_idx in range(LevelData.get_stage_count()):
		level.load_stage(s_idx)
		await _wait_frames(4)
		var data: Dictionary = LevelData.get_stage(s_idx)
		_assert_true(absf(float(data["time_limit"]) - expected_timers[s_idx]) < 0.01, "Stage %d doubled timer == %.0fs" % [s_idx + 1, expected_timers[s_idx]])

		var walls: Array = data["walls"]
		var wins: Array = data["windows"]
		var rooms: Array = data["rooms"]
		var house_rect: Rect2 = data["house_rect"]

		# Zero wall–window overlaps on XZ plane
		var wall_win_overlap: bool = false
		for wdef in walls:
			var wr: Rect2 = wdef["rect"]
			for w in wins:
				var wpos: Vector3 = w["pos"]
				var span: float = float(w["span"])
				var gap_rect: Rect2
				if str(w["side"]) == "north" or str(w["side"]) == "south":
					gap_rect = Rect2(wpos.x - span * 0.5 + 0.03, wpos.z - 0.30, span - 0.06, 0.60)
				else:
					gap_rect = Rect2(wpos.x - 0.30, wpos.z - span * 0.5 + 0.03, 0.60, span - 0.06)
				if wr.intersects(gap_rect):
					wall_win_overlap = true
					print("  OVERLAP wall=", wr, " win_gap=", gap_rect)
		_assert_true(not wall_win_overlap, "Stage %d: zero wall-window overlaps (3D XZ)" % [s_idx + 1])

		# Player & Phone inside valid house bounds and clear of walls
		var p2 := Vector2(level.player.position.x, level.player.position.z)
		var p_ok: bool = house_rect.grow(-0.3).has_point(p2)
		for wdef in walls:
			if (wdef["rect"] as Rect2).has_point(p2):
				p_ok = false
		_assert_true(p_ok, "Stage %d: player spawn inside house and clear of walls" % [s_idx + 1])

		_assert_true(level.phone != null, "Stage %d: PortablePhone3D spawned" % [s_idx + 1])
		var ph2 := Vector2(level.phone.position.x, level.phone.position.z)
		var ph_ok: bool = house_rect.grow(-0.3).has_point(ph2)
		for wdef in walls:
			if (wdef["rect"] as Rect2).has_point(ph2):
				ph_ok = false
		_assert_true(ph_ok, "Stage %d: PortablePhone3D inside house and clear of walls" % [s_idx + 1])

		# All objects inside valid rooms and clear of walls
		var objs_ok: bool = true
		for obj in level.objects:
			var o2 := Vector2(obj.position.x, obj.position.z)
			var in_room: bool = false
			for rm in rooms:
				if (rm["rect"] as Rect2).grow(0.1).has_point(o2):
					in_room = true
					break
			if not in_room:
				objs_ok = false
				print("  BAD OBJ (not in room): ", obj.type_id, " at ", o2)
			for wdef in walls:
				if (wdef["rect"] as Rect2).grow(0.02).has_point(o2):
					objs_ok = false
					print("  BAD OBJ (overlaps wall): ", obj.type_id, " at ", o2)
		_assert_true(objs_ok, "Stage %d: all %d objects inside valid rooms and clear of walls" % [s_idx + 1, level.objects.size()])

	# 3. Functional gameplay tests on Stage 1
	var gs: Node = root.get_node("GameState")

	# 3a. Quick tap kick launches 3D soccer_ball
	level.load_stage(0)
	await _wait_frames(3)
	var soccer: KickableObject3D = _find_obj_by_type(level, "soccer_ball")
	_assert_true(soccer != null, "Stage 1 contains 3D soccer_ball")
	level.player.position = soccer.position - Vector3(0.95, 0, 0)
	await _wait_frames(2)
	var tap_hits: int = level.player.perform_kick(0.0, Vector3(1, 0, 0))
	_assert_true(tap_hits >= 1, "Tap kick strikes nearby soccer_ball")
	_assert_true(soccer.vel_xz.length() > 4.0, "Tap kick launches soccer_ball > 4.0 m/s (got %.2f)" % soccer.vel_xz.length())

	# 3b. Charged spring-kick shatters intact 3D north window with heavy coffee_table!
	level.load_stage(0)
	await _wait_frames(3)
	var table: KickableObject3D = _find_obj_by_type(level, "coffee_table")
	var north_win: HouseWindow3D = _find_win_by_side(level, "north")
	_assert_true(table != null and north_win != null, "Stage 1 has 3D coffee_table and north window")
	_assert_true(north_win.window_state == HouseWindow3D.WindowState.INTACT, "North window starts INTACT")
	table.position = north_win.position + Vector3(0, 0, 1.55)
	level.player.position = table.position + Vector3(0, 0, 1.05)
	await _wait_frames(2)
	var thits: int = level.player.perform_kick(1.0, Vector3(0, 0, -1))
	_assert_true(thits >= 1, "Charged spring-kick hits 3D coffee_table")
	var saw_exiting: bool = false
	for _i in range(95):
		await physics_frame
		if table.state == KickableObject3D.State.EXITING:
			saw_exiting = true
	_assert_true(north_win.window_state == HouseWindow3D.WindowState.BROKEN, "Coffee table shatters intact 3D north window")
	_assert_true(int(gs.get("windows_smashed")) >= 1, "GameState.windows_smashed incremented")
	_assert_true(int(gs.get("objects_cleaned")) >= 1, "GameState.objects_cleaned incremented")
	_assert_true(int(gs.get("score")) > 0, "GameState.score incremented")
	_assert_true(saw_exiting or table.state == KickableObject3D.State.OUTSIDE, "Coffee table entered EXITING state")
	_assert_true(table.state == KickableObject3D.State.OUTSIDE, "Coffee table landed OUTSIDE in 3D yard")

	# 4. EASTER EGG: Portable Phone McDonald's (+60s YES, -30s NO, TOO LATE after 35s)
	level.load_stage(0)
	await _wait_frames(3)
	var t_before_yes: float = float(gs.get("time_remaining"))
	var res_yes: String = level.phone.try_call_mom(1)
	var t_after_yes: float = float(gs.get("time_remaining"))
	_assert_true(res_yes == "yes", "Phone call returns 'yes' when forced agree")
	_assert_true((t_after_yes - t_before_yes) > 58.0, "McDonald's YES adds +60s (delta=%.2fs)" % (t_after_yes - t_before_yes))
	_assert_true((gs.get("easter_eggs_found") as Array).has("mcdonalds"), "McDonald's Easter egg recorded")

	level.load_stage(0)
	await _wait_frames(3)
	var t_before_no: float = float(gs.get("time_remaining"))
	var res_no: String = level.phone.try_call_mom(0)
	var t_after_no: float = float(gs.get("time_remaining"))
	_assert_true(res_no == "no", "Phone call returns 'no' when forced refuse")
	_assert_true((t_before_no - t_after_no) > 28.0, "McDonald's NO deducts -30s (delta=%.2fs)" % (t_after_no - t_before_no))

	level.load_stage(0)
	await _wait_frames(3)
	gs.set("elapsed_time", 40.0)
	var t_before_late: float = float(gs.get("time_remaining"))
	var res_late: String = level.phone.try_call_mom(1)
	var t_after_late: float = float(gs.get("time_remaining"))
	_assert_true(res_late == "too_late", "Phone call returns 'too_late' after Mom leaves Grandma's (40s)")
	_assert_true(absf(t_after_late - t_before_late) < 1.0, "Late phone call leaves timer unchanged")

	# 5. EASTER EGG: Kick the cat -> kitten shoots out of its behind + parachutes!
	level.load_stage(0)
	await _wait_frames(3)
	var cat: KickableObject3D = _find_obj_by_type(level, "cat")
	north_win = _find_win_by_side(level, "north")
	var initial_total: int = int(gs.get("objects_total"))
	_assert_true(cat != null and cat.is_pet, "Stage 1 contains 3D pet cat")
	cat.position = Vector3(0.0, 0.0, 1.6)
	cat.reset_physics_interpolation()
	cat.was_kicked_timer = 0.0
	cat.vel_xz = Vector3.ZERO
	level.player.position = cat.position + Vector3(0, 0, 1.0)
	await physics_frame
	await physics_frame
	var kick_dir := Vector3(0, 0, -1)
	level.player.perform_kick(0.75, kick_dir)
	await physics_frame
	var kitten: KickableObject3D = _find_obj_by_type(level, "kitten")
	_assert_true(kitten != null, "Kicking cat spawns a secret kitten!")
	if kitten != null:
		_assert_true(kitten.is_bonus_only, "Secret kitten is marked is_bonus_only")
		_assert_true(int(gs.get("objects_total")) == initial_total, "Bonus kitten does NOT increase mandatory objects_total")
		_assert_true(kitten.vel_xz.dot(-kick_dir) > 2.0, "Kitten launches backward out of cat's behind (dot=%.2f)" % kitten.vel_xz.dot(-kick_dir))
		_assert_true((gs.get("easter_eggs_found") as Array).has("cat_kitten"), "Cat-butt kitten Easter egg recorded")

		# Now punt the kitten out a window and verify parachute deploys!
		kitten.position = north_win.position + Vector3(0, 0, 1.3)
		kitten.was_kicked_timer = 0.0
		kitten.vel_xz = Vector3.ZERO
		level.player.position = kitten.position + Vector3(0, 0, 0.9)
		await _wait_frames(2)
		level.player.perform_kick(0.85, Vector3(0, 0, -1))
		var saw_chute: bool = false
		for _i in range(200):
			await physics_frame
			if kitten.state == KickableObject3D.State.EXITING and kitten.parachute_node.visible:
				saw_chute = true
			if kitten.state == KickableObject3D.State.OUTSIDE:
				break
		_assert_true(saw_chute, "Bonus kitten deploys 3D safety parachute while EXITING")
		_assert_true(kitten.state == KickableObject3D.State.OUTSIDE, "Bonus kitten lands safely OUTSIDE on lawn")

	# 6. EASTER EGG: CRT TV channel surf & Golden 64-Bit Cart
	level.load_stage(0)
	await _wait_frames(3)
	north_win = _find_win_by_side(level, "north")
	var tv: KickableObject3D = _find_obj_by_type(level, "tv_crt")
	_assert_true(tv != null, "Stage 1 contains 3D tv_crt")
	var ch_before: int = tv.tv_channel
	tv.receive_kick(Vector3.LEFT, 16.0, true)
	await _wait_frames(2)
	_assert_true(tv.tv_channel != ch_before, "Kicking CRT TV cycles channel (%d -> %d)" % [ch_before, tv.tv_channel])
	_assert_true((gs.get("easter_eggs_found") as Array).has("golden_cart"), "Golden 64-Bit Cart Easter egg recorded")

	# 7. Clearing all mandatory objects triggers Victory overlay
	var cleared_flag := [false]
	gs.connect("stage_cleared", func(_summary): cleared_flag[0] = true)
	for obj in level.objects:
		if obj.state == KickableObject3D.State.INSIDE and not obj.is_bonus_only:
			obj.launch_through_window(north_win.position, north_win.outward_normal)
	await _wait_frames(3)
	_assert_true(cleared_flag[0], "Clearing all mandatory objects emits GameState.stage_cleared")
	_assert_true(level.overlay.visible and level.overlay.title_label.text.contains("CLEAR"), "Victory overlay shown on clear")

	# 8. Timer expiration triggers Mom Caught You overlay
	level.load_stage(0)
	await _wait_frames(3)
	var failed_flag := [false]
	gs.connect("stage_failed", func(_summary): failed_flag[0] = true)
	gs.set("time_remaining", 0.02)
	await _wait_frames(6)
	_assert_true(failed_flag[0], "Timer expiration emits GameState.stage_failed")
	_assert_true(level.overlay.visible and level.overlay.title_label.text.contains("MOM"), "Mom Caught You overlay shown on timeout")

	# 9. AccelerationEngine kinematics & frame-rate independence
	var ae := AccelerationEngine.new()
	ae.step_xz(Vector3.RIGHT, 0.016)
	var frame1_spd: float = ae.speed
	_assert_true(frame1_spd > 0.0 and frame1_spd < ae.max_speed, "AccelerationEngine ramps smoothly on frame 1 (got %.2f < %.2f)" % [frame1_spd, ae.max_speed])
	for _k in range(28):
		ae.step_xz(Vector3.RIGHT, 0.016)
	_assert_true(ae.speed > ae.max_speed * 0.9, "AccelerationEngine reaches near max_speed smoothly over ~0.45s (got %.2f)" % ae.speed)
	for _k in range(40):
		ae.step_xz(Vector3.RIGHT, 0.016)
	_assert_true(ae.sprint_ratio > 0.5, "Continuous run builds sprint_ratio > 0.5 (got %.2f)" % ae.sprint_ratio)
	_assert_true(ae.get_kick_momentum_mult() > 1.1, "Sprint boosts kick momentum multiplier > 1.1 (got %.2f)" % ae.get_kick_momentum_mult())
	ae.step_xz(Vector3.LEFT, 0.016)
	_assert_true(ae.is_skidding, "180-degree reversal at sprint triggers is_skidding")
	for _k in range(60):
		ae.step_xz(Vector3.ZERO, 0.016)
	_assert_true(ae.speed < 0.05, "Releasing input decelerates smoothly back near zero (got %.3f)" % ae.speed)
	var d_two: float = AccelerationEngine.exp_damp(AccelerationEngine.exp_damp(0.0, 10.0, 8.0, 0.016), 10.0, 8.0, 0.016)
	var d_one: float = AccelerationEngine.exp_damp(0.0, 10.0, 8.0, 0.032)
	_assert_true(absf(d_two - d_one) < 0.001, "exp_damp is frame-rate independent (diff=%.6f)" % absf(d_two - d_one))

	# 10. Full Mouse-Only & Optional Gamepad/Controller tests
	var joy_ok: bool = true
	for act in ["move_left", "move_right", "move_up", "move_down", "kick", "dash", "interact", "pause", "restart"]:
		var found_joy: bool = false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				found_joy = true
				break
		if not found_joy:
			joy_ok = false
			print("  MISSING JOY BINDING: ", act)
	_assert_true(joy_ok, "All 9 actions have gamepad InputMap bindings registered")

	# Confirm mouse button bindings were cleanly removed from kick/dash actions (no GUI leakage)
	var kick_has_mouse: bool = false
	for ev in InputMap.action_get_events("kick"):
		if ev is InputEventMouseButton:
			kick_has_mouse = true
	var dash_has_mouse: bool = false
	for ev in InputMap.action_get_events("dash"):
		if ev is InputEventMouseButton:
			dash_has_mouse = true
	_assert_true(not kick_has_mouse and not dash_has_mouse, "No mouse buttons bound in kick/dash InputMap (zero GUI click leakage)")

	# 10a. Mouse Left-Click run waypoint smoothly walks Crazy Leg toward waypoint
	level.load_stage(0)
	await _wait_frames(3)
	gs.call("set_mouse_move_mode", "click")
	gs.call("set_active_input_device", "mouse")
	var start_x: float = level.player.global_position.x
	var wp := Vector3(start_x + 2.6, 0.0, level.player.global_position.z)
	var move_res: String = level.player.handle_world_left_click(wp)
	_assert_true(move_res == "move", "Mouse left-click on floor starts run ('move')")
	level.player.release_world_left_click()
	for _i in range(60):
		await physics_frame
	_assert_true(level.player.global_position.x > start_x + 1.8, "Mouse left-click run advances Crazy Leg toward waypoint (dx=%.2fm)" % (level.player.global_position.x - start_x))

	# 10b. Mouse follow-cursor mode steers Crazy Leg smoothly toward cursor
	level.load_stage(0)
	await _wait_frames(3)
	gs.call("set_mouse_move_mode", "follow")
	gs.call("set_active_input_device", "mouse")
	var f_start_z: float = level.player.global_position.z
	level.player.set_mouse_cursor_world(Vector3(level.player.global_position.x, 0.0, f_start_z + 3.2))
	for _i in range(36):
		await physics_frame
	_assert_true(level.player.global_position.z > f_start_z + 1.0, "Mouse follow mode steers Crazy Leg toward cursor (dz=%.2fm)" % (level.player.global_position.z - f_start_z))

	# 10c. Left-clicking Portable Phone from across room walks over & calls Mom!
	level.load_stage(0)
	await _wait_frames(3)
	gs.call("set_mouse_move_mode", "click")
	gs.call("set_active_input_device", "mouse")
	level.player.position = level.phone.global_position + Vector3(3.2, 0.0, 1.0)
	level.player.reset_motion()
	await _wait_frames(2)
	var click_res: String = level.player.handle_world_left_click(level.phone.global_position)
	_assert_true(click_res == "phone_walking", "Clicking phone from afar starts auto-walk ('phone_walking')")
	for _i in range(110):
		await physics_frame
		if bool(gs.get("phone_used")):
			break
	_assert_true(bool(gs.get("phone_used")), "Crazy Leg walks to clicked phone and calls Mom automatically")

	# 10d. Mouse Right-Click charge & release kicks soccer_ball cleanly
	level.load_stage(0)
	await _wait_frames(3)
	var m_soccer: KickableObject3D = _find_obj_by_type(level, "soccer_ball")
	level.player.position = m_soccer.global_position - Vector3(1.0, 0.0, 0.0)
	level.player.reset_motion()
	await _wait_frames(2)
	var kick_start_res: String = level.player.handle_world_right_click(m_soccer.global_position)
	_assert_true(kick_start_res == "kick_charge", "Mouse right-click on floor starts kick charge")
	for _i in range(25):
		await physics_frame
	var m_hits: int = level.player.release_world_right_click()
	_assert_true(m_hits >= 1 and m_soccer.vel_xz.length() > 8.0, "Mouse right-click release launches soccer_ball (hits=%d, spd=%.2f)" % [m_hits, m_soccer.vel_xz.length()])

	# 10e. HUD Mouse Mode toggle button switches between click and follow modes
	var prev_mode: String = str(gs.get("mouse_move_mode"))
	level.hud.call("_on_toggle_mouse_mode")
	_assert_true(str(gs.get("mouse_move_mode")) != prev_mode, "HUD MouseModeBtn toggles mouse_move_mode cleanly")
	gs.call("set_mouse_move_mode", "click")

	# 11. Porcelain Vase on Sofa Stand -> Wall Break -> Random Golden Egg -> Room Clear
	_assert_true(level.forced_golden_egg_outcome == -1 and HouseLevel.GOLDEN_EGG_SPAWN_CHANCE > 0.0 and HouseLevel.GOLDEN_EGG_SPAWN_CHANCE < 1.0, "Golden Egg spawn uses random chance by default (%.2f)" % HouseLevel.GOLDEN_EGG_SPAWN_CHANCE)

	var expected_stands: Array[int] = [1, 2, 4]
	for s_idx in range(LevelData.get_stage_count()):
		level.load_stage(s_idx)
		await _wait_frames(3)
		var sdata: Dictionary = LevelData.get_stage(s_idx)
		var swalls: Array = sdata["walls"]
		var swins: Array = sdata["windows"]
		var srooms: Array = sdata["rooms"]
		var vase_count: int = 0
		var all_perched: bool = true
		for obj in level.objects:
			if obj.type_id == "vase":
				vase_count += 1
				if obj.vase_state != KickableObject3D.VaseState.ON_STAND or obj.height_y < 0.70:
					all_perched = false
					print("  BAD VASE: stage=", s_idx + 1, " state=", obj.vase_state, " h=", obj.height_y)
		_assert_true(level.sofa_stands.size() == expected_stands[s_idx], "Stage %d spawns %d sofa stand(s)" % [s_idx + 1, expected_stands[s_idx]])
		_assert_true(vase_count == expected_stands[s_idx] and all_perched, "Stage %d spawns %d vase(s) perched ON_STAND >= 0.70m" % [s_idx + 1, expected_stands[s_idx]])

		var stands_ok: bool = true
		for st in level.sofa_stands:
			var sdef_idx: int = level.sofa_stands.find(st)
			var sdef: Dictionary = (sdata["sofa_stands"] as Array)[sdef_idx]
			var sofa_side: float = -1.0 if int(sdef.get("sofa_side", -1)) < 0 else 1.0
			var stand_rect := Rect2(st.position.x - 0.35, st.position.z - 0.35, 0.70, 0.70)
			var sofa_center := Vector2(st.position.x + sofa_side * 1.18, st.position.z - 0.02)
			var sofa_rect := Rect2(sofa_center.x - 0.78, sofa_center.y - 0.39, 1.56, 0.78)
			var in_rm: bool = false
			for rm in srooms:
				if (rm["rect"] as Rect2).grow(0.05).encloses(stand_rect) and (rm["rect"] as Rect2).grow(0.05).encloses(sofa_rect):
					in_rm = true
					break
			if not in_rm:
				stands_ok = false
				print("  BAD STAND/SOFA BOUNDS: stage=", s_idx + 1, " stand=", stand_rect, " sofa=", sofa_rect)
			for wdef in swalls:
				var wr: Rect2 = wdef["rect"]
				if wr.intersects(stand_rect) or wr.intersects(sofa_rect):
					stands_ok = false
					print("  STAND/SOFA WALL OVERLAP: stage=", s_idx + 1, " wall=", wr, " stand=", stand_rect, " sofa=", sofa_rect)
			for w in swins:
				var wpos: Vector3 = w["pos"]
				var span: float = float(w["span"])
				var gap_r: Rect2 = Rect2(wpos.x - span * 0.5, wpos.z - 0.35, span, 0.70) if (str(w["side"]) == "north" or str(w["side"]) == "south") else Rect2(wpos.x - 0.35, wpos.z - span * 0.5, 0.70, span)
				if gap_r.intersects(stand_rect) or gap_r.intersects(sofa_rect):
					stands_ok = false
					print("  STAND/SOFA WINDOW OVERLAP: stage=", s_idx + 1, " win=", gap_r)
		_assert_true(stands_ok, "Stage %d: sofa stands and sofas clear of walls & windows" % [s_idx + 1])

	# 11a. Kick #1 knocks vase off stand WITHOUT breaking even toward North wall right behind it
	level.forced_golden_egg_outcome = 0
	level.load_stage(0)
	await _wait_frames(3)
	var v1: KickableObject3D = _find_obj_by_type(level, "vase")
	_assert_true(v1 != null and v1.is_vase_on_stand(), "Stage 1 vase starts ON_STAND")
	v1.receive_kick(Vector3(0, 0, -1), 16.0, true)
	_assert_true(v1.vase_state == KickableObject3D.VaseState.KNOCKING_OFF, "Kick #1 transitions vase to KNOCKING_OFF")
	var broke_on_first: bool = false
	for _i in range(60):
		await physics_frame
		if v1.vase_state == KickableObject3D.VaseState.BROKEN:
			broke_on_first = true
	_assert_true(not broke_on_first and v1.vase_state == KickableObject3D.VaseState.ON_FLOOR, "Vase survives Kick #1 off stand (even toward North wall) and settles ON_FLOOR")

	# 11b. Kick #2 into North wall with forced NO egg breaks vase and spawns NO golden_egg
	v1.position = Vector3(3.45, 0.0, -2.5)
	v1.vel_xz = Vector3.ZERO
	v1.height_y = 0.0
	v1.vel_y = 0.0
	v1.was_kicked_timer = 0.0
	v1.receive_kick(Vector3(0, 0, -1), 16.0, true)
	for _i in range(50):
		await physics_frame
		if v1.vase_state == KickableObject3D.VaseState.BROKEN:
			break
	_assert_true(v1.vase_state == KickableObject3D.VaseState.BROKEN, "Kick #2 into wall breaks the vase")
	_assert_true(int(gs.get("objects_cleaned")) >= 1, "Broken vase increments objects_cleaned")
	_assert_true(_find_obj_by_type(level, "golden_egg") == null, "forced_golden_egg_outcome=0 spawns NO golden_egg")

	# 11c. Kick #2 into wall with forced YES spawns Golden Egg; kicking it clears Stage 1 room completely!
	level.forced_golden_egg_outcome = 1
	level.load_stage(0)
	await _wait_frames(3)
	var v2: KickableObject3D = _find_obj_by_type(level, "vase")
	v2.receive_kick(Vector3(0, 0, -1), 15.0, false)
	for _i in range(45):
		await physics_frame
		if v2.vase_state == KickableObject3D.VaseState.ON_FLOOR:
			break
	v2.position = Vector3(3.45, 0.0, -2.5)
	v2.vel_xz = Vector3.ZERO
	v2.height_y = 0.0
	v2.vel_y = 0.0
	v2.receive_kick(Vector3(0, 0, -1), 16.0, true)
	for _i in range(50):
		await physics_frame
		if v2.vase_state == KickableObject3D.VaseState.BROKEN:
			break
	await _wait_frames(2)
	var egg1: KickableObject3D = _find_obj_by_type(level, "golden_egg")
	_assert_true(egg1 != null, "forced_golden_egg_outcome=1 spawns a golden_egg on wall shatter")
	if egg1 != null:
		var s1_room: Rect2 = (level.stage_data["rooms"] as Array)[0]["rect"]
		_assert_true(egg1.is_bonus_only and s1_room.has_point(Vector2(egg1.global_position.x, egg1.global_position.z)), "Spawned golden_egg is bonus-only and inside room bounds")
		var egg_cleared := [false]
		gs.connect("stage_cleared", func(_summary): egg_cleared[0] = true)
		var score_before_egg: int = int(gs.get("score"))
		egg1.receive_kick(Vector3(0, 0, 1), 12.0, false)
		await _wait_frames(4)
		_assert_true((gs.get("easter_eggs_found") as Array).has("golden_egg"), "Kicking golden_egg records 'golden_egg' Easter egg")
		_assert_true(int(gs.get("score")) >= score_before_egg + 500, "Kicking golden_egg awards +500 bonus score")
		_assert_true(egg_cleared[0] and level.overlay.visible and level.overlay.title_label.text.contains("CLEAR"), "Kicking golden_egg clears Stage 1 room completely and shows Victory overlay")

	# 11d. Multi-room isolation on Stage 2: Playroom golden egg clears Playroom ONLY, leaves Kitchen INSIDE!
	level.forced_golden_egg_outcome = 1
	level.load_stage(1)
	await _wait_frames(3)
	var playroom_rect: Rect2 = (level.stage_data["rooms"] as Array)[0]["rect"]
	var kitchen_rect: Rect2 = (level.stage_data["rooms"] as Array)[1]["rect"]
	var pvase: KickableObject3D = null
	for obj in level.objects:
		if obj.type_id == "vase" and playroom_rect.has_point(Vector2(obj.global_position.x, obj.global_position.z)):
			pvase = obj
			break
	_assert_true(pvase != null, "Stage 2 Playroom contains a vase on sofa stand")
	if pvase != null:
		pvase.receive_kick(Vector3(0, 0, 1), 14.0, false)
		for _i in range(45):
			await physics_frame
			if pvase.vase_state == KickableObject3D.VaseState.ON_FLOOR:
				break
		pvase.position = Vector3(-0.82, 0.0, -3.2)
		pvase.vel_xz = Vector3.ZERO
		pvase.height_y = 0.0
		pvase.vel_y = 0.0
		pvase.receive_kick(Vector3(-1, 0, 0), 16.0, true)
		# Kick North into the solid North wall beside the Playroom window (x=-0.82 is solid wall!)
		pvase.vel_xz = Vector3(0, 0, -14.0)
		for _i in range(50):
			await physics_frame
			if pvase.vase_state == KickableObject3D.VaseState.BROKEN:
				break
		await _wait_frames(2)
		var pegg: KickableObject3D = _find_obj_by_type(level, "golden_egg")
		_assert_true(pegg != null, "Stage 2 Playroom vase spawns golden_egg")
		if pegg != null:
			pegg.receive_kick(Vector3(0, 0, 1), 12.0, false)
			await _wait_frames(3)
			var playroom_left: int = 0
			var kitchen_inside: int = 0
			for obj in level.objects:
				if obj == pegg or obj.state != KickableObject3D.State.INSIDE:
					continue
				var o2 := Vector2(obj.global_position.x, obj.global_position.z)
				if playroom_rect.has_point(o2):
					playroom_left += 1
				elif kitchen_rect.has_point(o2):
					kitchen_inside += 1
			_assert_true(playroom_left == 0, "Stage 2 Playroom golden egg clears ALL Playroom objects (left=%d)" % playroom_left)
			_assert_true(kitchen_inside > 0 and bool(gs.get("stage_active")), "Stage 2 Kitchen objects remain INSIDE and stage stays active (kitchen=%d)" % kitchen_inside)

	level.forced_golden_egg_outcome = -1

	print("=== Crazy Leg 64 tests finished with %d failure(s) ===" % _failures)
	quit(0 if _failures == 0 else 1)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _find_obj_by_type(level: HouseLevel, t: String) -> KickableObject3D:
	for obj in level.objects:
		if obj.type_id == t:
			return obj
	return null


func _find_win_by_side(level: HouseLevel, s: String) -> HouseWindow3D:
	for w in level.windows:
		if w.side == s:
			return w
	return null
