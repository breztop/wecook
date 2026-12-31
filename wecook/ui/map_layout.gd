extends RefCounted

const Order := preload("res://levels/world_order.gd")
const Progress := preload("res://game/campaign_progress.gd")
enum Biome { HILLS, CANYON, BASIN, DESERT, SNOW, VOLCANO }

const CENTERS := [
	Vector3(-24, 0, 10),
	Vector3(-24, 0, -10),
	Vector3(0, 0, -10),
	Vector3(0, 0, 10),
	Vector3(24, 0, 10),
]
const PAINT := ["f34c46", "ffbd24", "397ee8", "32c487"]
# Asset name, local X/Z, uniform scale, yaw and clearance including the van.
# The frontage follows each approach, with low stalls on the camera side.
const DISTRICTS := [
	[
		["Clockhouse", -7.04, -5.05, 0.72, 0.30, 2.08],
		["SP_ROCKET", -3.07, -5.15, 0.93, -0.29, 1.61],
		["SP_ANTENNA", -1.99, -3.58, 0.52, -0.61, 0.85],
		["SP_ROVER", -8.12, 0.7, 0.72, 0.55, 1.15],
		["Orchard", -8.26, 2.2, 0.84, 0, 0.88],
		["Bakery", 3.27, -3.81, 0.94, -0.09, 2.08],
		["NoodleBar", 6.65, -3.23, 0.84, -0.38, 1.94],
		["CS_VENDING", 1.86, -2.12, 0.73, -0.23, 0.94],
		["CS_SUSHI_CART", 5.45, -1.23, 0.92, 0.06, 1.03],
		["CS_RAMEN_STALL", 7.54, 0.55, 0.86, -0.85, 1.55],
		["PetalTree", 7.06, 2.73, 0.97, 0, 1],
		["PetalTree", 2.0, -5.66, 0.88, 0.4, 0.87],
		["PetalTree", -3.09, -3.13, 0.54, 0, 0.87],
		["CS_AWNING", -6.36, 3.54, 0.79, 0.19, 1.34],
		["FG_POPCORN_CART", -4.61, 4.21, 0.67, -0.18, 0.86],
		["Orchard", -2.88, 4.79, 0.73, 0, 0.91],
		["PetalTree", 5.2, 5.3, 0.83, 0, 0.98],
		["Planter", -1.46, 2.46, 0.88, -0.16, 1.08],
		["Planter", 1.51, 2.86, 0.88, -0.16, 1.08],
		["Planter", -6.72, -1.23, 0.96, 0.23, 1.11],
		["Bunting", 0.5, 5.5, 0.94, 0.13, 0],
		["DL_CMP_BENCH", 2.97, 4.54, 0.66, 0.13, 1.0],
	],
	[
		["MN_ENTRANCE", -5.19, -4.55, 1.13, 0.18, 2.23],
		["MN_HEADFRAME", -7.73, -3.1, 0.88, 0.33, 1.53],
		["MN_CART", -6.83, -1.22, 0.90, -0.36, 1.06],
		["SP_CRYSTAL", -2.3, -3.3, 0.88, -0.12, 1.12],
		["MN_ORE", -6.1, 2.32, 0.75, 0.02, 1.11],
		["MN_WATERWHEEL", -4.01, 5.15, 0.72, -0.42, 1.57],
		["FR_GIANT_TREE", 1.59, -5.05, 0.46, 0.11, 1.7],
		["FR_TREEHOUSE", 4.89, -4.12, 1.11, -0.31, 1.76],
		["Orchard", 7.27, -3.42, 0.89, -0.33, 1],
		["FR_MUSHROOM", 3.42, -2.05, 0.70, 0, 0.92],
		["FR_MUSHROOM", 1.94, 2.81, 0.82, 0.1, 0.98],
		["FR_LOG_FENCE", 3.04, 4.22, 0.83, -0.33, 0.97],
		["DL_CMP_RV", 5.98, 4.07, 0.79, 0.3, 1.46],
		["FR_CAMPFIRE", 4.32, 3.05, 0.69, 0, 0.80],
	],
	[
		["Beacon", -6.78, -4.13, 0.98, 0.3, 1.55],
		["Beacon", -3.98, -4.95, 0.71, -0.25, 1.24],
		["HOUSE_B", -1.09, -4.01, 0.89, 0.03, 1.82],
		["DL_BCH_PALM", -2.18, -2.28, 0.68, 0, 0.8],
		["DL_BCH_UMBRELLA", -5.94, 2.57, 0.67, 0.1, 1.09],
		["DL_BCH_CHAIR", -4.51, 3.16, 0.69, -0.33, 1],
		["DL_BCH_PALM", -7.52, 3.23, 0.96, 0, 1],
		["CS_SHOP_A", 2.37, -3.82, 0.96, 0.23, 1.92],
		["NoodleBar", 5.87, -3.13, 0.93, -0.21, 2.17],
		["CS_LANTERN_STRING", 4.74, -1.46, 0.82, -0.06, 0],
		["DL_SPR_DRAGON", 4.83, 4.86, 0.87, 0.14, 1.4],
		["DL_MOON_LANTERN", 2.04, 3.43, 0.64, 0, 0.82],
		["PetalTree", 7.36, 2.53, 0.91, 0, 0.88],
	],
	[
		["WINDMILL", -6.68, -3.93, 0.86, -0.66, 1.99],
		["DL_WIN_GINGER", -3.4, -4.55, 1.10, 0.06, 1.76],
		["DL_WIN_TREE", -2.22, -2.87, 0.67, -0.16, 0.92],
		["DL_WIN_SLED", -6.82, -0.39, 0.82, 0.19, 1.02],
		["DL_WIN_TREE", -6.29, 3.31, 0.77, 0, 1.0],
		["DL_WIN_TREE", -5.03, 4.8, 0.58, 0.32, 0.86],
		["Beacon", 6.43, -4.68, 0.97, -0.27, 1.54],
		["HOUSE_A", 3.47, -3.64, 1.10, -0.29, 2.08],
		["SP_CRYSTAL", 6.82, -2.4, 0.72, 0.13, 1],
		["DL_WIN_TREE", 0.53, 3.54, 0.77, 0, 1.08],
		["HOUSE_B", 3.74, 5.25, 0.68, -0.08, 1.59],
		["DL_WIN_SLED", 5.97, 3.24, 0.67, 0.28, 1],
	],
	[
		["SP_ROCKET", -5.65, -4.34, 1.18, 0.7, 1.87],
		["SP_DOME", -2.69, -4.04, 0.88, 0.04, 1.78],
		["SP_ANTENNA", -7.54, -2.82, 0.63, 0.33, 1.09],
		["SP_ROVER", -6.58, 2.23, 0.81, -0.33, 1.06],
		["SP_CRYSTAL", -4.46, 3.96, 0.72, 0.19, 1.12],
		["FERRIS", 1.7, -4.72, 0.77, 0.2, 2.18],
		["FG_BIG_TOP", 6.22, -4.13, 0.74, -0.36, 2.54],
		["FG_BALLOON_CART", 1.81, -1.98, 0.87, 0.15, 1.13],
		["FG_TICKET_BOOTH", 7.64, 2.15, 0.87, -0.33, 1.39],
		["FG_CAROUSEL", 6.4, 4.54, 0.86, -0.08, 1.91],
		["FG_POPCORN_CART", 2.44, 3.64, 0.84, -0.21, 0.96],
		["Bunting", -0.48, 5.44, 0.95, 0.15, 0],
		["Orchard", -2.41, 4.68, 0.75, -0.4, 0.94],
	]
]


static func direction(g: int) -> Vector3:
	return CENTERS[g].direction_to(CENTERS[g + 1])


static func pad(g: int) -> Vector3:
	return CENTERS[g] + direction(g) * (7 if direction(g).x else 4.7)


static func middle(g: int) -> Vector3:
	return CENTERS[g].lerp(CENTERS[g + 1], 0.5)


# World X/Z, one authored landing per flag. Links below use displayed numbers.
const LANDINGS := [
	Vector2(45,10), Vector2(55,4), Vector2(61,15), Vector2(72,10),
	Vector2(82,23), Vector2(72,31), Vector2(59,27), Vector2(51,39), Vector2(37,36), Vector2(44,26),
	Vector2(22,38), Vector2(12,29), Vector2(-3,31), Vector2(-14,40), Vector2(-4,50), Vector2(13,51),
	Vector2(-30,38), Vector2(-46,47), Vector2(-60,36), Vector2(-49,23), Vector2(-67,17), Vector2(-59,1),
	Vector2(-65,-16), Vector2(-54,-29), Vector2(-40,-36), Vector2(-24,-32), Vector2(-13,-44), Vector2(2,-37),
	Vector2(19,-39), Vector2(32,-48), Vector2(47,-41), Vector2(52,-26), Vector2(39,-17), Vector2(24,-22), Vector2(17,-17)
]
# From, to, signed curve offset, optional bridge.
const LINKS := [
	[10,11,0,true],[11,12,-2],[12,13,2],[13,14,2],[12,14,-3],
	[14,15,0,true],[15,16,-3],[16,17,2],[17,18,0,true],[18,19,-3],[19,20,-2],[20,17,-2],
	[19,21,0,true],[21,22,2],[22,23,2],[23,24,1],[24,25,2],[25,26,2],[26,21,2],
	[24,27,0,true],[27,28,-2],[28,29,2],[29,30,2],[30,31,-3],[31,32,2],
	[32,33,0,true],[33,34,-3],[34,35,2],[35,36,2],[36,37,-3],[37,38,3],
	[38,39,0,true],[39,40,-2],[40,41,-2],[41,42,-2],[42,43,-2],[43,44,-2],[44,39,0,true],[44,45,2],
	# Return roads share the destination district's entrance gate.
	[1,32,0,true], [3,36,0,true], [7,23,0,true], [9,44,0,true], [11,20,0,true]
]
const RETURN_COUNT := 5
static var paths: Array[PackedVector3Array] = []


static func stop(i: int) -> Vector3:
	if i < 10:
		return CENTERS[i / 2] + Vector3(4, 0, 0.7) * (-1 if i % 2 == 0 else 1)
	var point: Vector2 = LANDINGS[i - 10]
	return Vector3(point.x, 0, point.y)


static func campaign_stop(index: int) -> Vector3:
	var physical := Order.physical_stop(index)
	return CENTERS[-physical-1] if physical < 0 else stop(physical)


static func path(index: int) -> PackedVector3Array:
	if paths.is_empty():
		for link in LINKS:
			var a := stop(link[0] - 1)
			var b := stop(link[1] - 1)
			var bend := a.direction_to(b).cross(Vector3.UP) * float(link[2])
			var samples := PackedVector3Array()
			var count := ceili(a.distance_to(b) * 2)
			for j in count + 1:
				samples.append(a.bezier_interpolate(a.lerp(b, .33) + bend, a.lerp(b, .67) + bend, b, float(j) / count))
			paths.append(samples)
	return paths[index]


static func spans() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for i in LINKS.size():
		if LINKS[i].size() == 4:
			var points := path(i)
			var axis := points[0].direction_to(points[-1])
			result.append(Transform3D(Basis(Vector3.UP, atan2(-axis.z, axis.x)), points[0].lerp(points[-1], .5)))
	return result


static func span_groups() -> Array[int]:
	var result: Array[int] = []
	for link in LINKS:
		if link.size() == 4:
			var first := Progress.group_of(link[0] - 1)
			var last := Progress.group_of(link[1] - 1)
			result.append(-1 if first == last else last)
	return result
