class_name LevelData
extends RefCounted

# 3D world units = meters on the XZ ground plane (Y is up!)
const WALL_THICKNESS: float = 0.65
const WALL_HEIGHT_FULL: float = 2.35
const WALL_HEIGHT_CUTAWAY: float = 1.15

const OBJECT_CATALOG: Dictionary = {
	# Heavy furniture
	"coffee_table": {
		"name": "Coffee Table",
		"category": "furniture",
		"mass": 2.8,
		"radius": 0.68,
		"friction": 10.5,
		"restitution": 0.42,
		"points": 200,
		"is_pet": false,
		"kick_resist": 0.90,
		"scale_y": 0.62,
	},
	"dining_table": {
		"name": "Dining Table",
		"category": "furniture",
		"mass": 3.6,
		"radius": 0.85,
		"friction": 11.5,
		"restitution": 0.36,
		"points": 300,
		"is_pet": false,
		"kick_resist": 0.98,
		"scale_y": 0.86,
	},
	"lamp_table": {
		"name": "Lamp Table",
		"category": "furniture",
		"mass": 1.8,
		"radius": 0.50,
		"friction": 8.6,
		"restitution": 0.45,
		"points": 160,
		"is_pet": false,
		"kick_resist": 0.72,
		"scale_y": 1.15,
	},
	"tv_crt": {
		"name": "CRT TV",
		"category": "furniture",
		"mass": 2.5,
		"radius": 0.58,
		"friction": 9.8,
		"restitution": 0.38,
		"points": 240,
		"is_pet": false,
		"kick_resist": 0.86,
		"scale_y": 1.0,
	},
	# Bouncy balls
	"soccer_ball": {
		"name": "Soccer Ball",
		"category": "ball",
		"mass": 0.65,
		"radius": 0.38,
		"friction": 4.2,
		"restitution": 0.86,
		"points": 100,
		"is_pet": false,
		"kick_resist": 0.25,
		"scale_y": 0.72,
	},
	"basketball": {
		"name": "Basketball",
		"category": "ball",
		"mass": 0.75,
		"radius": 0.39,
		"friction": 4.5,
		"restitution": 0.88,
		"points": 100,
		"is_pet": false,
		"kick_resist": 0.28,
		"scale_y": 0.74,
	},
	"beach_ball": {
		"name": "Beach Ball",
		"category": "ball",
		"mass": 0.45,
		"radius": 0.45,
		"friction": 3.6,
		"restitution": 0.90,
		"points": 110,
		"is_pet": false,
		"kick_resist": 0.20,
		"scale_y": 0.88,
	},
	# Toys
	"teddy_bear": {
		"name": "Teddy Bear",
		"category": "toy",
		"mass": 0.6,
		"radius": 0.38,
		"friction": 6.2,
		"restitution": 0.56,
		"points": 120,
		"is_pet": false,
		"kick_resist": 0.30,
		"scale_y": 0.92,
	},
	"toy_robot": {
		"name": "Toy Robot",
		"category": "toy",
		"mass": 1.0,
		"radius": 0.40,
		"friction": 6.6,
		"restitution": 0.52,
		"points": 140,
		"is_pet": false,
		"kick_resist": 0.42,
		"scale_y": 1.25,
	},
	"toy_truck": {
		"name": "Toy Truck",
		"category": "toy",
		"mass": 1.15,
		"radius": 0.46,
		"friction": 5.0,
		"restitution": 0.55,
		"points": 135,
		"is_pet": false,
		"kick_resist": 0.45,
		"scale_y": 0.6,
	},
	"skateboard": {
		"name": "Skateboard",
		"category": "toy",
		"mass": 0.9,
		"radius": 0.44,
		"friction": 3.2,
		"restitution": 0.62,
		"points": 145,
		"is_pet": false,
		"kick_resist": 0.35,
		"scale_y": 0.28,
	},
	# Small animals (cartoon slapstick safety parachutes!)
	"cat": {
		"name": "Tabby Cat",
		"category": "animal",
		"mass": 0.95,
		"radius": 0.42,
		"friction": 5.6,
		"restitution": 0.60,
		"points": 180,
		"is_pet": true,
		"kick_resist": 0.38,
		"scale_y": 0.82,
	},
	"kitten": {
		"name": "Secret Kitten",
		"category": "animal",
		"mass": 0.45,
		"radius": 0.28,
		"friction": 4.4,
		"restitution": 0.78,
		"points": 200,
		"is_pet": true,
		"kick_resist": 0.22,
		"scale_y": 0.55,
	},
	"hamster_ball": {
		"name": "Hamster Ball",
		"category": "animal",
		"mass": 0.55,
		"radius": 0.42,
		"friction": 2.9,
		"restitution": 0.85,
		"points": 165,
		"is_pet": true,
		"kick_resist": 0.25,
		"scale_y": 0.80,
	},
	"corgi": {
		"name": "Corgi Pup",
		"category": "animal",
		"mass": 1.1,
		"radius": 0.46,
		"friction": 5.8,
		"restitution": 0.58,
		"points": 190,
		"is_pet": true,
		"kick_resist": 0.42,
		"scale_y": 0.85,
	},
	"bunny": {
		"name": "Floppy Bunny",
		"category": "animal",
		"mass": 0.7,
		"radius": 0.38,
		"friction": 5.2,
		"restitution": 0.72,
		"points": 175,
		"is_pet": true,
		"kick_resist": 0.32,
		"scale_y": 0.96,
	},
	# Decorative breakable vase & Golden Egg room-clear!
	"vase": {
		"name": "Porcelain Vase",
		"category": "decor",
		"mass": 0.85,
		"radius": 0.34,
		"friction": 5.2,
		"restitution": 0.45,
		"points": 180,
		"is_pet": false,
		"kick_resist": 0.30,
		"scale_y": 1.05,
	},
	"golden_egg": {
		"name": "Golden Egg",
		"category": "special",
		"mass": 0.55,
		"radius": 0.36,
		"friction": 4.2,
		"restitution": 0.72,
		"points": 500,
		"is_pet": false,
		"kick_resist": 0.15,
		"scale_y": 0.85,
	},
}


static func get_stage_count() -> int:
	return 3


static func get_stage(index: int) -> Dictionary:
	match clampi(index, 0, 2):
		0:
			return _build_stage_1()
		1:
			return _build_stage_2()
		_:
			return _build_stage_3()


static func build_wall_segments_for_edge(
	is_horizontal: bool,
	fixed_coord: float,
	start_coord: float,
	end_coord: float,
	openings: Array,
	is_cutaway: bool = false,
	thickness: float = WALL_THICKNESS
) -> Array[Dictionary]:
	"""Subtracts opening intervals [center, span] from a wall edge on the XZ plane."""
	var sorted_openings: Array = openings.duplicate()
	sorted_openings.sort_custom(func(a, b): return float(a["center"]) < float(b["center"]))

	var segs: Array[Dictionary] = []
	var cursor: float = start_coord
	var half_t: float = thickness * 0.5

	for op in sorted_openings:
		var c: float = float(op["center"])
		var half_span: float = float(op["span"]) * 0.5
		var gap_start: float = c - half_span
		var gap_end: float = c + half_span
		if gap_start > cursor + 0.02:
			var rect: Rect2
			if is_horizontal:
				rect = Rect2(cursor, fixed_coord - half_t, gap_start - cursor, thickness)
			else:
				rect = Rect2(fixed_coord - half_t, cursor, thickness, gap_start - cursor)
			segs.append({"rect": rect, "cutaway": is_cutaway})
		cursor = maxf(cursor, gap_end)

	if end_coord > cursor + 0.02:
		var rect_end: Rect2
		if is_horizontal:
			rect_end = Rect2(cursor, fixed_coord - half_t, end_coord - cursor, thickness)
		else:
			rect_end = Rect2(fixed_coord - half_t, cursor, thickness, end_coord - cursor)
		segs.append({"rect": rect_end, "cutaway": is_cutaway})

	return segs


static func _make_exterior_walls(house_rect: Rect2, windows: Array) -> Array[Dictionary]:
	var x0: float = house_rect.position.x
	var z0: float = house_rect.position.y
	var x1: float = house_rect.end.x
	var z1: float = house_rect.end.y
	var half_t: float = WALL_THICKNESS * 0.5

	var north_ops: Array = []
	var south_ops: Array = []
	var west_ops: Array = []
	var east_ops: Array = []

	for w in windows:
		var p: Vector3 = w["pos"]
		match str(w["side"]):
			"north":
				north_ops.append({"center": p.x, "span": w["span"]})
			"south":
				south_ops.append({"center": p.x, "span": w["span"]})
			"west":
				west_ops.append({"center": p.z, "span": w["span"]})
			"east":
				east_ops.append({"center": p.z, "span": w["span"]})

	var walls: Array[Dictionary] = []
	# North, West, East full height; South cutaway so 3/4 overhead camera always sees clearly!
	walls.append_array(build_wall_segments_for_edge(true, z0, x0 - half_t, x1 + half_t, north_ops, false))
	walls.append_array(build_wall_segments_for_edge(true, z1, x0 - half_t, x1 + half_t, south_ops, true))
	walls.append_array(build_wall_segments_for_edge(false, x0, z0 + half_t, z1 - half_t, west_ops, false))
	walls.append_array(build_wall_segments_for_edge(false, x1, z0 + half_t, z1 - half_t, east_ops, false))
	return walls


static func _build_stage_1() -> Dictionary:
	# Living Room Blitz: DOUBLED TIMER (65s -> 130s = 2:10!)
	# House center around (0, 0), 13m x 8m
	var house_rect := Rect2(-6.5, -4.0, 13.0, 8.0)
	var world_rect := Rect2(-12.0, -9.0, 24.0, 19.0)
	var windows: Array = [
		{"side": "north", "pos": Vector3(0.0, 0.0, -4.0), "span": 2.2},
		{"side": "west", "pos": Vector3(-6.5, 0.0, 0.0), "span": 2.2},
		{"side": "east", "pos": Vector3(6.5, 0.0, 0.0), "span": 2.2},
		{"side": "south", "pos": Vector3(0.0, 0.0, 4.0), "span": 3.2}, # Wide bay window!
	]
	var walls: Array[Dictionary] = _make_exterior_walls(house_rect, windows)

	return {
		"index": 0,
		"title": "The Living Room Blitz",
		"subtitle": "Doubled time! Call Mom on the phone before she leaves Grandma's!",
		"time_limit": 130.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(2.6, 4.3, 4.4, 5.2),
		"rooms": [
			{"rect": Rect2(-6.18, -3.68, 12.36, 7.36), "floor": "res://assets/textures/wood_planks.png"},
		],
		"rugs": [
			{"pos": Vector3(0.0, 0.015, 0.0), "size": Vector2(4.6, 3.2), "tex": "res://assets/textures/rug_64.png"},
		],
		"bushes": [
			Vector3(-8.2, 0.0, -3.4), Vector3(8.2, 0.0, -3.2), Vector3(-8.0, 0.0, 3.5), Vector3(8.2, 0.0, 2.8),
		],
		"walls": walls,
		"windows": windows,
		"phone_pos": Vector3(-5.1, 0.0, -2.7),
		"player_spawn": Vector3(-3.0, 0.0, 0.0),
		"sofa_stands": [
			{"pos": Vector3(3.45, 0.0, -3.12), "sofa_side": -1},
		],
		"objects": [
			{"type": "coffee_table", "pos": Vector3(0.0, 0.0, 0.0)},
			{"type": "lamp_table", "pos": Vector3(-3.8, 0.0, -2.2)},
			{"type": "tv_crt", "pos": Vector3(5.0, 0.0, -2.2)},
			{"type": "soccer_ball", "pos": Vector3(-1.8, 0.0, 1.8)},
			{"type": "basketball", "pos": Vector3(2.2, 0.0, 1.9)},
			{"type": "beach_ball", "pos": Vector3(0.2, 0.0, -2.1)},
			{"type": "teddy_bear", "pos": Vector3(-4.2, 0.0, 2.1)},
			{"type": "toy_robot", "pos": Vector3(4.2, 0.0, 1.8)},
			{"type": "toy_truck", "pos": Vector3(-1.7, 0.0, -1.6)},
			{"type": "skateboard", "pos": Vector3(2.1, 0.0, -1.5)},
			{"type": "cat", "pos": Vector3(0.0, 0.0, 2.3)},
			{"type": "hamster_ball", "pos": Vector3(-2.3, 0.0, 0.3)},
			{"type": "vase", "pos": Vector3(3.45, 0.0, -3.12), "on_stand": true},
		],
	}


static func _build_stage_2() -> Dictionary:
	# Playroom & Kitchen Chaos: DOUBLED TIMER (85s -> 170s = 2:50!)
	var house_rect := Rect2(-8.0, -4.5, 16.0, 9.0)
	var world_rect := Rect2(-13.5, -9.5, 27.0, 20.0)
	var windows: Array = [
		{"side": "north", "pos": Vector3(-4.0, 0.0, -4.5), "span": 2.2},
		{"side": "north", "pos": Vector3(4.0, 0.0, -4.5), "span": 2.2},
		{"side": "west", "pos": Vector3(-8.0, 0.0, 0.0), "span": 2.2},
		{"side": "east", "pos": Vector3(8.0, 0.0, 0.0), "span": 2.2},
		{"side": "south", "pos": Vector3(-4.0, 0.0, 4.5), "span": 2.2},
		{"side": "south", "pos": Vector3(4.0, 0.0, 4.5), "span": 2.2},
	]
	var walls: Array[Dictionary] = _make_exterior_walls(house_rect, windows)
	# Interior divider at x=0 with wide 2.8m center doorway
	walls.append_array(build_wall_segments_for_edge(false, 0.0, -4.18, 4.18, [
		{"center": 0.0, "span": 2.8},
	], true))

	return {
		"index": 1,
		"title": "Playroom & Kitchen Chaos",
		"subtitle": "Two rooms, six windows, and secret kittens!",
		"time_limit": 170.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(3.6, 4.8, 4.8, 5.2),
		"rooms": [
			{"rect": Rect2(-7.68, -4.18, 7.36, 8.36), "floor": "res://assets/textures/carpet_play.png"},
			{"rect": Rect2(0.32, -4.18, 7.36, 8.36), "floor": "res://assets/textures/kitchen_tile.png"},
		],
		"rugs": [],
		"bushes": [
			Vector3(-9.6, 0.0, -3.5), Vector3(9.6, 0.0, -3.5), Vector3(-9.5, 0.0, 3.8),
			Vector3(9.6, 0.0, 3.0), Vector3(0.0, 0.0, -6.2),
		],
		"walls": walls,
		"windows": windows,
		"phone_pos": Vector3(-6.4, 0.0, -3.1),
		"player_spawn": Vector3(-1.8, 0.0, 0.0),
		"sofa_stands": [
			{"pos": Vector3(-0.82, 0.0, -3.62), "sofa_side": -1},
			{"pos": Vector3(0.82, 0.0, -3.62), "sofa_side": 1},
		],
		"objects": [
			# Playroom (x: -7.2..-0.8, z: -3.6..3.6)
			{"type": "coffee_table", "pos": Vector3(-4.2, 0.0, 0.0)},
			{"type": "tv_crt", "pos": Vector3(-6.2, 0.0, -1.6)},
			{"type": "soccer_ball", "pos": Vector3(-3.2, 0.0, -2.3)},
			{"type": "basketball", "pos": Vector3(-5.0, 0.0, 2.3)},
			{"type": "beach_ball", "pos": Vector3(-1.9, 0.0, 2.4)},
			{"type": "teddy_bear", "pos": Vector3(-6.2, 0.0, 1.5)},
			{"type": "toy_robot", "pos": Vector3(-1.8, 0.0, -2.2)},
			{"type": "toy_truck", "pos": Vector3(-3.8, 0.0, 2.7)},
			{"type": "skateboard", "pos": Vector3(-4.6, 0.0, -2.3)},
			{"type": "bunny", "pos": Vector3(-5.8, 0.0, 0.0)},
			{"type": "hamster_ball", "pos": Vector3(-2.8, 0.0, -1.0)},
			{"type": "vase", "pos": Vector3(-0.82, 0.0, -3.62), "on_stand": true},
			# Kitchen (x: 0.8..7.2, z: -3.6..3.6)
			{"type": "dining_table", "pos": Vector3(4.0, 0.0, 0.0)},
			{"type": "lamp_table", "pos": Vector3(6.4, 0.0, -2.6)},
			{"type": "lamp_table", "pos": Vector3(2.0, 0.0, -2.1)},
			{"type": "soccer_ball", "pos": Vector3(2.2, 0.0, 2.4)},
			{"type": "toy_truck", "pos": Vector3(6.1, 0.0, 2.5)},
			{"type": "toy_robot", "pos": Vector3(4.1, 0.0, -2.4)},
			{"type": "skateboard", "pos": Vector3(4.1, 0.0, 2.7)},
			{"type": "cat", "pos": Vector3(1.9, 0.0, 0.0)},
			{"type": "corgi", "pos": Vector3(6.4, 0.0, 0.0)},
			{"type": "vase", "pos": Vector3(0.82, 0.0, -3.62), "on_stand": true},
		],
	}


static func _build_stage_3() -> Dictionary:
	# Full House Mega-Clean: DOUBLED TIMER (110s -> 220s = 3:40!)
	var house_rect := Rect2(-9.0, -6.0, 18.0, 12.0)
	var world_rect := Rect2(-14.5, -11.0, 29.0, 23.0)
	var windows: Array = [
		{"side": "north", "pos": Vector3(-4.8, 0.0, -6.0), "span": 2.2},
		{"side": "north", "pos": Vector3(0.0, 0.0, -6.0), "span": 2.2},
		{"side": "north", "pos": Vector3(4.8, 0.0, -6.0), "span": 2.2},
		{"side": "west", "pos": Vector3(-9.0, 0.0, -3.0), "span": 2.2},
		{"side": "west", "pos": Vector3(-9.0, 0.0, 3.0), "span": 2.2},
		{"side": "east", "pos": Vector3(9.0, 0.0, -3.0), "span": 2.2},
		{"side": "east", "pos": Vector3(9.0, 0.0, 3.0), "span": 2.2},
		{"side": "south", "pos": Vector3(-4.5, 0.0, 6.0), "span": 2.2},
		{"side": "south", "pos": Vector3(4.5, 0.0, 6.0), "span": 3.2}, # Living room bay window
	]
	var walls: Array[Dictionary] = _make_exterior_walls(house_rect, windows)

	# Interior vertical divider (x=0) with north & south doorways (2.6m)
	walls.append_array(build_wall_segments_for_edge(false, 0.0, -4.4, 5.68, [
		{"center": -2.5, "span": 2.6},
		{"center": 2.8, "span": 2.6},
	], true))
	# Interior horizontal divider (z=0) cutaway with west & east doorways (2.8m)
	walls.append_array(build_wall_segments_for_edge(true, 0.0, -8.68, 8.68, [
		{"center": -4.5, "span": 2.8},
		{"center": 4.5, "span": 2.8},
	], true))

	return {
		"index": 2,
		"title": "Full House Mega-Clean!",
		"subtitle": "Four rooms, four pets, golden carts, and Mom is almost home!",
		"time_limit": 220.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(4.2, 6.3, 5.0, 5.2),
		"rooms": [
			{"rect": Rect2(-8.68, -5.68, 8.36, 5.36), "floor": "res://assets/textures/carpet_bed.png"},
			{"rect": Rect2(0.32, -5.68, 8.36, 5.36), "floor": "res://assets/textures/kitchen_tile.png"},
			{"rect": Rect2(-8.68, 0.32, 8.36, 5.36), "floor": "res://assets/textures/carpet_play.png"},
			{"rect": Rect2(0.32, 0.32, 8.36, 5.36), "floor": "res://assets/textures/wood_planks.png"},
		],
		"rugs": [
			{"pos": Vector3(4.5, 0.015, 3.0), "size": Vector2(4.2, 2.8), "tex": "res://assets/textures/rug_64.png"},
		],
		"bushes": [
			Vector3(-10.6, 0.0, -5.5), Vector3(10.6, 0.0, -5.4), Vector3(-10.6, 0.0, 0.0),
			Vector3(10.6, 0.0, 0.0), Vector3(-10.5, 0.0, 5.5), Vector3(10.6, 0.0, 4.8),
			Vector3(-2.6, 0.0, -7.8), Vector3(2.6, 0.0, -7.8),
		],
		"walls": walls,
		"windows": windows,
		"phone_pos": Vector3(1.5, 0.0, 4.6),
		"player_spawn": Vector3(2.2, 0.0, 2.4),
		"sofa_stands": [
			{"pos": Vector3(-1.55, 0.0, -5.12), "sofa_side": -1},
			{"pos": Vector3(1.55, 0.0, -5.12), "sofa_side": 1},
			{"pos": Vector3(-0.85, 0.0, 0.90), "sofa_side": -1},
			{"pos": Vector3(0.85, 0.0, 0.90), "sofa_side": 1},
		],
		"objects": [
			# NW Bedroom
			{"type": "lamp_table", "pos": Vector3(-7.0, 0.0, -4.2)},
			{"type": "tv_crt", "pos": Vector3(-2.2, 0.0, -3.7)},
			{"type": "teddy_bear", "pos": Vector3(-5.0, 0.0, -4.0)},
			{"type": "soccer_ball", "pos": Vector3(-6.2, 0.0, -1.9)},
			{"type": "skateboard", "pos": Vector3(-3.4, 0.0, -1.7)},
			{"type": "bunny", "pos": Vector3(-4.5, 0.0, -2.9)},
			{"type": "beach_ball", "pos": Vector3(-1.8, 0.0, -2.0)},
			{"type": "vase", "pos": Vector3(-1.55, 0.0, -5.12), "on_stand": true},
			# NE Kitchen
			{"type": "dining_table", "pos": Vector3(4.5, 0.0, -2.9)},
			{"type": "lamp_table", "pos": Vector3(7.3, 0.0, -4.2)},
			{"type": "basketball", "pos": Vector3(2.1, 0.0, -3.8)},
			{"type": "toy_truck", "pos": Vector3(2.2, 0.0, -1.7)},
			{"type": "toy_robot", "pos": Vector3(7.2, 0.0, -1.6)},
			{"type": "hamster_ball", "pos": Vector3(4.6, 0.0, -4.5)},
			{"type": "soccer_ball", "pos": Vector3(7.0, 0.0, -3.0)},
			{"type": "vase", "pos": Vector3(1.55, 0.0, -5.12), "on_stand": true},
			# SW Playroom
			{"type": "coffee_table", "pos": Vector3(-4.5, 0.0, 3.0)},
			{"type": "teddy_bear", "pos": Vector3(-7.2, 0.0, 1.7)},
			{"type": "toy_robot", "pos": Vector3(-1.9, 0.0, 2.2)},
			{"type": "toy_truck", "pos": Vector3(-7.0, 0.0, 4.4)},
			{"type": "basketball", "pos": Vector3(-1.9, 0.0, 4.4)},
			{"type": "skateboard", "pos": Vector3(-4.5, 0.0, 1.4)},
			{"type": "beach_ball", "pos": Vector3(-4.5, 0.0, 4.6)},
			{"type": "corgi", "pos": Vector3(-6.8, 0.0, 3.0)},
			{"type": "vase", "pos": Vector3(-0.85, 0.0, 0.90), "on_stand": true},
			# SE Living Room
			{"type": "coffee_table", "pos": Vector3(4.5, 0.0, 3.0)},
			{"type": "tv_crt", "pos": Vector3(7.3, 0.0, 1.8)},
			{"type": "lamp_table", "pos": Vector3(7.3, 0.0, 4.4)},
			{"type": "soccer_ball", "pos": Vector3(2.6, 0.0, 4.2)},
			{"type": "basketball", "pos": Vector3(4.5, 0.0, 1.4)},
			{"type": "toy_robot", "pos": Vector3(2.6, 0.0, 3.1)},
			{"type": "teddy_bear", "pos": Vector3(6.4, 0.0, 3.0)},
			{"type": "cat", "pos": Vector3(4.5, 0.0, 4.5)},
			{"type": "vase", "pos": Vector3(0.85, 0.0, 0.90), "on_stand": true},
		],
	}
