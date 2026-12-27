class_name PortablePhone3D
extends Node3D

signal call_resolved(outcome: String, delta_sec: float, banner_msg: String, popup_text: String)

const INTERACT_RANGE: float = 2.4

var _handset: Node3D
var _led_mat: StandardMaterial3D
var _prompt_label: Label3D
var _blink_t: float = 0.0
var _player_near: bool = false


func _ready() -> void:
	var rig: Dictionary = N64MeshFactory.build_portable_phone()
	add_child(rig["root"])
	_handset = rig["handset"]
	_led_mat = rig["led_mat"]

	_prompt_label = Label3D.new()
	_prompt_label.text = "E: CALL MOM (McD?)"
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.font_size = 34
	_prompt_label.pixel_size = 0.0072
	_prompt_label.position = Vector3(0, 1.92, 0)
	_prompt_label.modulate = Color(1.0, 0.92, 0.28)
	_prompt_label.outline_modulate = Color(0.10, 0.06, 0.18)
	_prompt_label.outline_size = 10
	_prompt_label.visible = false
	add_child(_prompt_label)

	# Small solid stand base on Layer 1 so player doesn't clip straight through table
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.75, 1.0, 0.75)
	col.shape = bs
	col.position = Vector3(0, 0.5, 0)
	body.add_child(col)
	add_child(body)

	add_to_group("portable_phones")


func _process(delta: float) -> void:
	_blink_t += delta
	var available: bool = GameState.is_mom_at_grandmas() and not GameState.phone_used

	if available:
		# Blink LED & playfully jiggle handset to hint it's clickable!
		var glow: float = 0.5 + 0.5 * sin(_blink_t * 9.0)
		_led_mat.emission = Color(1.0, 0.22 + glow * 0.45, 0.15)
		_led_mat.albedo_color = Color(1.0, 0.2 + glow * 0.4, 0.15)
		_handset.rotation.z = sin(_blink_t * 16.0) * 0.09 if fmod(_blink_t, 2.2) < 0.45 else 0.0
	else:
		_led_mat.emission = Color(0.12, 0.14, 0.12)
		_led_mat.albedo_color = Color(0.32, 0.36, 0.34)
		_handset.rotation.z = 0.0

	# Show contextual prompt based on active input device
	var prompt_range: float = 4.5 if (GameState.active_input_device == "mouse" and available) else INTERACT_RANGE
	_player_near = false
	var tree: SceneTree = get_tree()
	if tree != null:
		for n in tree.get_nodes_in_group("player"):
			if n is Node3D and n.global_position.distance_to(global_position) <= prompt_range:
				_player_near = true
				break

	if _player_near and not GameState.phone_used:
		_prompt_label.visible = true
		var is_grandma: bool = GameState.is_mom_at_grandmas()
		match GameState.active_input_device:
			"mouse":
				_prompt_label.text = "CLICK PHONE: CALL MOM!" if is_grandma else "CLICK: CALL MOM (LEFT!)"
			"gamepad":
				_prompt_label.text = "X / Y: CALL MOM (McD?)" if is_grandma else "X / Y: CALL MOM (LEFT!)"
			_:
				_prompt_label.text = "E: CALL MOM (McD?)" if is_grandma else "E: CALL MOM (LEFT!)"
		_prompt_label.modulate = Color(1.0, 0.92, 0.28) if is_grandma else Color(0.95, 0.62, 0.52)
		_prompt_label.position.y = 1.92 + sin(_blink_t * 5.0) * 0.08
	else:
		_prompt_label.visible = false


func try_call_mom(forced_outcome: int = -1) -> String:
	"""Calls Mom on the cordless phone. forced_outcome: -1=random(55% yes), 1=yes, 0=no."""
	if GameState.phone_used:
		call_resolved.emit("already_used", 0.0, "MOM: Already hung up — keep cleaning!", "")
		return "already_used"

	if not GameState.is_mom_at_grandmas():
		AudioManager.play_sfx("phone_busy", 1.0, -3.0)
		call_resolved.emit(
			"too_late",
			0.0,
			"MOM: Too late, I already left Grandma's house!",
			"BUSY! LEFT GRANDMA'S!"
		)
		return "too_late"

	GameState.phone_used = true
	AudioManager.play_sfx("phone_ring", 1.0, -4.0)
	var agreed: bool = (forced_outcome == 1) if forced_outcome >= 0 else (randf() < 0.55)
	if agreed:
		GameState.mcdonalds_result = "yes"
		GameState.adjust_timer(60.0, "mcdonalds_yes")
		GameState.add_bonus_score(250)
		GameState.register_easter_egg("mcdonalds", "McDonald's Run! (+1:00)")
		AudioManager.play_sfx("mcd_yes", 1.0, -2.0)
		call_resolved.emit(
			"yes",
			60.0,
			"MOM: Stopping at McDonald's! (+1:00!)",
			"McD's YES! +1:00!"
		)
		return "yes"
	else:
		GameState.mcdonalds_result = "no"
		GameState.grandma_left_early = true
		GameState.adjust_timer(-30.0, "mcdonalds_no")
		GameState.register_easter_egg("mcdonalds", "Food At Home! (-0:30)")
		AudioManager.play_sfx("mcd_no", 1.0, -2.0)
		call_resolved.emit(
			"no",
			-30.0,
			"MOM: WE HAVE FOOD AT HOME! (-0:30!)",
			"NO McD's! -0:30!"
		)
		return "no"
