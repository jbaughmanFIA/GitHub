class_name LevelData
extends RefCounted

const WALL_THICKNESS: float = 16.0

const OBJECT_CATALOG: Dictionary = {
	# Heavy furniture
	"coffee_table": {
		"name": "Coffee Table",
		"category": "furniture",
		"mass": 2.8,
		"radius": 13.0,
		"friction": 240.0,
		"restitution": 0.42,
		"points": 200,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/coffee_table.png",
		"hframes": 1,
		"kick_resist": 0.92,
	},
	"dining_table": {
		"name": "Dining Table",
		"category": "furniture",
		"mass": 3.6,
		"radius": 16.0,
		"friction": 270.0,
		"restitution": 0.36,
		"points": 300,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/dining_table.png",
		"hframes": 1,
		"kick_resist": 1.0,
	},
	"lamp_table": {
		"name": "Lamp Table",
		"category": "furniture",
		"mass": 1.8,
		"radius": 10.0,
		"friction": 195.0,
		"restitution": 0.45,
		"points": 160,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/lamp_table.png",
		"hframes": 1,
		"kick_resist": 0.72,
	},
	"tv_crt": {
		"name": "CRT TV",
		"category": "furniture",
		"mass": 2.5,
		"radius": 12.0,
		"friction": 225.0,
		"restitution": 0.38,
		"points": 240,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/tv_crt.png",
		"hframes": 1,
		"kick_resist": 0.88,
	},
	# Bouncy balls
	"soccer_ball": {
		"name": "Soccer Ball",
		"category": "ball",
		"mass": 0.65,
		"radius": 7.5,
		"friction": 95.0,
		"restitution": 0.86,
		"points": 100,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/soccer_ball.png",
		"hframes": 1,
		"kick_resist": 0.25,
	},
	"basketball": {
		"name": "Basketball",
		"category": "ball",
		"mass": 0.75,
		"radius": 7.5,
		"friction": 105.0,
		"restitution": 0.88,
		"points": 100,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/basketball.png",
		"hframes": 1,
		"kick_resist": 0.28,
	},
	"beach_ball": {
		"name": "Beach Ball",
		"category": "ball",
		"mass": 0.45,
		"radius": 9.0,
		"friction": 85.0,
		"restitution": 0.90,
		"points": 110,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/beach_ball.png",
		"hframes": 1,
		"kick_resist": 0.20,
	},
	# Toys
	"teddy_bear": {
		"name": "Teddy Bear",
		"category": "toy",
		"mass": 0.6,
		"radius": 8.0,
		"friction": 145.0,
		"restitution": 0.56,
		"points": 120,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/teddy_bear.png",
		"hframes": 1,
		"kick_resist": 0.30,
	},
	"toy_robot": {
		"name": "Toy Robot",
		"category": "toy",
		"mass": 1.0,
		"radius": 8.5,
		"friction": 155.0,
		"restitution": 0.52,
		"points": 140,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/toy_robot.png",
		"hframes": 1,
		"kick_resist": 0.42,
	},
	"toy_truck": {
		"name": "Toy Truck",
		"category": "toy",
		"mass": 1.15,
		"radius": 9.0,
		"friction": 115.0,
		"restitution": 0.55,
		"points": 135,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/toy_truck.png",
		"hframes": 1,
		"kick_resist": 0.45,
	},
	"skateboard": {
		"name": "Skateboard",
		"category": "toy",
		"mass": 0.9,
		"radius": 8.5,
		"friction": 75.0,
		"restitution": 0.62,
		"points": 145,
		"is_pet": false,
		"sprite": "res://assets/sprites/objects/skateboard.png",
		"hframes": 1,
		"kick_resist": 0.35,
	},
	# Small animals (cartoon slapstick safety parachutes!)
	"cat": {
		"name": "Tabby Cat",
		"category": "animal",
		"mass": 0.95,
		"radius": 9.0,
		"friction": 130.0,
		"restitution": 0.60,
		"points": 180,
		"is_pet": true,
		"sprite": "res://assets/sprites/objects/cat_sheet.png",
		"hframes": 3,
		"kick_resist": 0.38,
	},
	"hamster_ball": {
		"name": "Hamster Ball",
		"category": "animal",
		"mass": 0.55,
		"radius": 8.5,
		"friction": 65.0,
		"restitution": 0.85,
		"points": 165,
		"is_pet": true,
		"sprite": "res://assets/sprites/objects/hamster_ball_sheet.png",
		"hframes": 2,
		"kick_resist": 0.25,
	},
	"corgi": {
		"name": "Corgi Pup",
		"category": "animal",
		"mass": 1.1,
		"radius": 9.5,
		"friction": 135.0,
		"restitution": 0.58,
		"points": 190,
		"is_pet": true,
		"sprite": "res://assets/sprites/objects/corgi_sheet.png",
		"hframes": 3,
		"kick_resist": 0.42,
	},
	"bunny": {
		"name": "Floppy Bunny",
		"category": "animal",
		"mass": 0.7,
		"radius": 8.0,
		"friction": 120.0,
		"restitution": 0.72,
		"points": 175,
		"is_pet": true,
		"sprite": "res://assets/sprites/objects/bunny_sheet.png",
		"hframes": 3,
		"kick_resist": 0.32,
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
	fixed_pos: float,
	start_coord: float,
	end_coord: float,
	openings: Array,
	thickness: float = WALL_THICKNESS
) -> Array[Rect2]:
	"""Subtracts sorted non-overlapping opening intervals [center, span] from a wall edge."""
	var sorted_openings: Array = openings.duplicate()
	sorted_openings.sort_custom(func(a, b): return float(a["center"]) < float(b["center"]))

	var segs: Array[Rect2] = []
	var cursor: float = start_coord
	var half_t: float = thickness * 0.5

	for op in sorted_openings:
		var c: float = float(op["center"])
		var half_span: float = float(op["span"]) * 0.5
		var gap_start: float = c - half_span
		var gap_end: float = c + half_span
		if gap_start > cursor + 0.5:
			if is_horizontal:
				segs.append(Rect2(cursor, fixed_pos - half_t, gap_start - cursor, thickness))
			else:
				segs.append(Rect2(fixed_pos - half_t, cursor, thickness, gap_start - cursor))
		cursor = maxf(cursor, gap_end)

	if end_coord > cursor + 0.5:
		if is_horizontal:
			segs.append(Rect2(cursor, fixed_pos - half_t, end_coord - cursor, thickness))
		else:
			segs.append(Rect2(fixed_pos - half_t, cursor, thickness, end_coord - cursor))

	return segs


static func _make_exterior_walls(house_rect: Rect2, windows: Array) -> Array[Rect2]:
	var x0: float = house_rect.position.x
	var y0: float = house_rect.position.y
	var x1: float = house_rect.end.x
	var y1: float = house_rect.end.y
	var half_t: float = WALL_THICKNESS * 0.5

	var north_ops: Array = []
	var south_ops: Array = []
	var west_ops: Array = []
	var east_ops: Array = []

	for w in windows:
		match str(w["side"]):
			"north":
				north_ops.append({"center": w["pos"].x, "span": w["span"]})
			"south":
				south_ops.append({"center": w["pos"].x, "span": w["span"]})
			"west":
				west_ops.append({"center": w["pos"].y, "span": w["span"]})
			"east":
				east_ops.append({"center": w["pos"].y, "span": w["span"]})

	var walls: Array[Rect2] = []
	walls.append_array(build_wall_segments_for_edge(true, y0, x0 - half_t, x1 + half_t, north_ops))
	walls.append_array(build_wall_segments_for_edge(true, y1, x0 - half_t, x1 + half_t, south_ops))
	walls.append_array(build_wall_segments_for_edge(false, x0, y0 + half_t, y1 - half_t, west_ops))
	walls.append_array(build_wall_segments_for_edge(false, x1, y0 + half_t, y1 - half_t, east_ops))
	return walls


static func _build_stage_1() -> Dictionary:
	# Living Room Blitz: 1 big bright room, 4 windows (south bay window), 12 objects, 65s
	var house_rect := Rect2(88, 72, 304, 184)
	var world_rect := Rect2(0, 0, 480, 328)
	var windows: Array = [
		{"side": "north", "pos": Vector2(240, 72), "span": 48.0},
		{"side": "west", "pos": Vector2(88, 164), "span": 48.0},
		{"side": "east", "pos": Vector2(392, 164), "span": 48.0},
		{"side": "south", "pos": Vector2(240, 256), "span": 72.0}, # Wide bay window!
	]
	var walls: Array[Rect2] = _make_exterior_walls(house_rect, windows)

	return {
		"index": 0,
		"title": "The Living Room Blitz",
		"subtitle": "Warm-up! Kick everything out before Mom parks!",
		"time_limit": 65.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(312, 264, 96, 64),
		"rooms": [
			{"rect": Rect2(96, 80, 288, 168), "floor": "res://assets/sprites/environment/floor_wood.png"},
		],
		"rugs": [
			{"pos": Vector2(240, 164), "tex": "res://assets/sprites/environment/rug_living.png"},
		],
		"bushes": [
			Vector2(54, 72), Vector2(428, 74), Vector2(54, 248), Vector2(428, 232),
		],
		"walls": walls,
		"windows": windows,
		"player_spawn": Vector2(160, 164),
		"objects": [
			{"type": "coffee_table", "pos": Vector2(242, 164)},
			{"type": "lamp_table", "pos": Vector2(138, 114)},
			{"type": "tv_crt", "pos": Vector2(342, 116)},
			{"type": "soccer_ball", "pos": Vector2(198, 206)},
			{"type": "basketball", "pos": Vector2(292, 208)},
			{"type": "beach_ball", "pos": Vector2(246, 112)},
			{"type": "teddy_bear", "pos": Vector2(142, 212)},
			{"type": "toy_robot", "pos": Vector2(338, 206)},
			{"type": "toy_truck", "pos": Vector2(204, 126)},
			{"type": "skateboard", "pos": Vector2(288, 128)},
			{"type": "cat", "pos": Vector2(240, 224)},
			{"type": "hamster_ball", "pos": Vector2(182, 164)},
		],
	}


static func _build_stage_2() -> Dictionary:
	# Playroom & Kitchen Chaos: 2 rooms with wide center doorway, 6 windows, 20 objects, 85s
	var house_rect := Rect2(72, 72, 384, 216)
	var world_rect := Rect2(0, 0, 528, 360)
	var windows: Array = [
		{"side": "north", "pos": Vector2(168, 72), "span": 48.0},
		{"side": "north", "pos": Vector2(360, 72), "span": 48.0},
		{"side": "west", "pos": Vector2(72, 180), "span": 48.0},
		{"side": "east", "pos": Vector2(456, 180), "span": 48.0},
		{"side": "south", "pos": Vector2(168, 288), "span": 48.0},
		{"side": "south", "pos": Vector2(360, 288), "span": 48.0},
	]
	var walls: Array[Rect2] = _make_exterior_walls(house_rect, windows)
	# Interior wall dividing Playroom (west) and Kitchen (east) with generous 64px doorway
	walls.append_array(build_wall_segments_for_edge(false, 264.0, 80.0, 280.0, [
		{"center": 180.0, "span": 64.0},
	]))

	return {
		"index": 1,
		"title": "Playroom & Kitchen Chaos",
		"subtitle": "Two rooms, six windows, and way too many toys!",
		"time_limit": 85.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(360, 296, 108, 64),
		"rooms": [
			{"rect": Rect2(80, 80, 176, 200), "floor": "res://assets/sprites/environment/floor_carpet_play.png"},
			{"rect": Rect2(272, 80, 176, 200), "floor": "res://assets/sprites/environment/floor_kitchen.png"},
		],
		"rugs": [],
		"bushes": [
			Vector2(38, 86), Vector2(490, 86), Vector2(42, 274), Vector2(490, 250), Vector2(264, 38),
		],
		"walls": walls,
		"windows": windows,
		"player_spawn": Vector2(226, 180),
		"objects": [
			# Playroom (x: 108..236, y: 108..252)
			{"type": "coffee_table", "pos": Vector2(158, 176)},
			{"type": "tv_crt", "pos": Vector2(118, 122)},
			{"type": "soccer_ball", "pos": Vector2(198, 128)},
			{"type": "basketball", "pos": Vector2(142, 232)},
			{"type": "beach_ball", "pos": Vector2(216, 236)},
			{"type": "teddy_bear", "pos": Vector2(116, 214)},
			{"type": "toy_robot", "pos": Vector2(222, 118)},
			{"type": "toy_truck", "pos": Vector2(174, 240)},
			{"type": "skateboard", "pos": Vector2(154, 126)},
			{"type": "bunny", "pos": Vector2(124, 168)},
			{"type": "hamster_ball", "pos": Vector2(204, 152)},
			# Kitchen (x: 298..428, y: 108..252)
			{"type": "dining_table", "pos": Vector2(362, 180)},
			{"type": "lamp_table", "pos": Vector2(416, 122)},
			{"type": "lamp_table", "pos": Vector2(314, 124)},
			{"type": "soccer_ball", "pos": Vector2(320, 232)},
			{"type": "toy_truck", "pos": Vector2(408, 236)},
			{"type": "toy_robot", "pos": Vector2(364, 126)},
			{"type": "skateboard", "pos": Vector2(364, 242)},
			{"type": "cat", "pos": Vector2(310, 180)},
			{"type": "corgi", "pos": Vector2(418, 180)},
		],
	}


static func _build_stage_3() -> Dictionary:
	# Full House Mega-Clean: 4 rooms + wide cross doorways, 9 windows, 30 objects, 110s
	var house_rect := Rect2(72, 72, 432, 288)
	var world_rect := Rect2(0, 0, 576, 432)
	var windows: Array = [
		{"side": "north", "pos": Vector2(168, 72), "span": 48.0},
		{"side": "north", "pos": Vector2(288, 72), "span": 48.0},
		{"side": "north", "pos": Vector2(416, 72), "span": 48.0},
		{"side": "west", "pos": Vector2(72, 148), "span": 48.0},
		{"side": "west", "pos": Vector2(72, 284), "span": 48.0},
		{"side": "east", "pos": Vector2(504, 148), "span": 48.0},
		{"side": "east", "pos": Vector2(504, 284), "span": 48.0},
		{"side": "south", "pos": Vector2(180, 360), "span": 48.0},
		{"side": "south", "pos": Vector2(396, 360), "span": 72.0}, # Living room bay window
	]
	var walls: Array[Rect2] = _make_exterior_walls(house_rect, windows)

	# Interior vertical divider (x=288) with north & south doorways (span 60px)
	walls.append_array(build_wall_segments_for_edge(false, 288.0, 108.0, 352.0, [
		{"center": 156.0, "span": 60.0},
		{"center": 284.0, "span": 60.0},
	]))
	# Interior horizontal divider (y=216) with west & east doorways (span 64px)
	walls.append_array(build_wall_segments_for_edge(true, 216.0, 80.0, 496.0, [
		{"center": 180.0, "span": 64.0},
		{"center": 396.0, "span": 64.0},
	]))

	return {
		"index": 2,
		"title": "Full House Mega-Clean!",
		"subtitle": "Four rooms, four pets, and Mom is around the corner!",
		"time_limit": 110.0,
		"world_rect": world_rect,
		"house_rect": house_rect,
		"driveway_rect": Rect2(404, 368, 120, 64),
		"rooms": [
			{"rect": Rect2(80, 80, 200, 128), "floor": "res://assets/sprites/environment/floor_carpet_bed.png"},
			{"rect": Rect2(296, 80, 200, 128), "floor": "res://assets/sprites/environment/floor_kitchen.png"},
			{"rect": Rect2(80, 224, 200, 128), "floor": "res://assets/sprites/environment/floor_carpet_play.png"},
			{"rect": Rect2(296, 224, 200, 128), "floor": "res://assets/sprites/environment/floor_wood.png"},
		],
		"rugs": [
			{"pos": Vector2(396, 288), "tex": "res://assets/sprites/environment/rug_living.png"},
		],
		"bushes": [
			Vector2(38, 76), Vector2(538, 78), Vector2(38, 216), Vector2(538, 216),
			Vector2(40, 356), Vector2(538, 344), Vector2(228, 38), Vector2(356, 38),
		],
		"walls": walls,
		"windows": windows,
		"player_spawn": Vector2(332, 260),
		"objects": [
			# NW Bedroom (x: 108..260, y: 108..188)
			{"type": "lamp_table", "pos": Vector2(120, 114)},
			{"type": "tv_crt", "pos": Vector2(236, 116)},
			{"type": "teddy_bear", "pos": Vector2(168, 118)},
			{"type": "soccer_ball", "pos": Vector2(142, 168)},
			{"type": "skateboard", "pos": Vector2(204, 174)},
			{"type": "bunny", "pos": Vector2(180, 148)},
			{"type": "beach_ball", "pos": Vector2(248, 164)},
			# NE Kitchen (x: 320..470, y: 108..188)
			{"type": "dining_table", "pos": Vector2(396, 148)},
			{"type": "lamp_table", "pos": Vector2(464, 116)},
			{"type": "basketball", "pos": Vector2(334, 120)},
			{"type": "toy_truck", "pos": Vector2(338, 176)},
			{"type": "toy_robot", "pos": Vector2(458, 178)},
			{"type": "hamster_ball", "pos": Vector2(396, 110)},
			{"type": "soccer_ball", "pos": Vector2(452, 146)},
			# SW Playroom (x: 108..260, y: 248..326)
			{"type": "coffee_table", "pos": Vector2(180, 286)},
			{"type": "teddy_bear", "pos": Vector2(120, 256)},
			{"type": "toy_robot", "pos": Vector2(246, 258)},
			{"type": "toy_truck", "pos": Vector2(124, 322)},
			{"type": "basketball", "pos": Vector2(240, 322)},
			{"type": "skateboard", "pos": Vector2(180, 248)},
			{"type": "beach_ball", "pos": Vector2(178, 326)},
			{"type": "corgi", "pos": Vector2(130, 286)},
			# SE Living Room (x: 320..470, y: 248..326)
			{"type": "coffee_table", "pos": Vector2(396, 288)},
			{"type": "tv_crt", "pos": Vector2(462, 258)},
			{"type": "lamp_table", "pos": Vector2(462, 320)},
			{"type": "soccer_ball", "pos": Vector2(342, 318)},
			{"type": "basketball", "pos": Vector2(396, 250)},
			{"type": "toy_robot", "pos": Vector2(348, 286)},
			{"type": "teddy_bear", "pos": Vector2(442, 288)},
			{"type": "cat", "pos": Vector2(398, 324)},
		],
	}
