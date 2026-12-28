extends RefCounted

const PITCH = 1.2
const DOOR = Vector2i(0, 4)
const BOUNDS = Rect2i(-6, -4, 13, 9)
const DIRECTIONS = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const INITIAL = [
	["raw", -4, -4],
	["grill", -3, -4],
	["bun", -2, -4],
	["counter", -1, -4],
	["cheese", 0, -4],
	["counter", 1, -4],
	["rack", 2, -4],
	["sink", 3, -4],
	["trash", 4, -4],
	["counter", -2, -1],
	["counter", -1, -1],
	["counter", 1, -1],
	["counter", 2, -1],
	["table", -3, 2, 3],
	["table", 3, 2, 1]
]


static func world(cell: Vector2) -> Vector3:
	return Vector3(cell.x, 0, cell.y) * PITCH


static func grid(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / PITCH), roundi(pos.z / PITCH))


static func chair(m: Dictionary) -> Vector2i:
	return m.cell + DIRECTIONS[m.rot]


static func blocks(m: Dictionary) -> Array:
	if m.kind == "pass":
		return [m.cell, m.cell + DIRECTIONS[(m.rot + 1) % 4]]
	return [m.cell, chair(m)] if m.kind == "table" and not m.get("detached", false) else [m.cell]


static func occupied(stations: Array, skip := -1) -> Dictionary:
	var result = {}
	for i in stations.size():
		if i != skip:
			for c in blocks(stations[i]):
				result[c] = i
	return result


static func fits(stations: Array, m: Dictionary, skip := -1) -> bool:
	var taken = occupied(stations, skip)
	for c in blocks(m):
		if not BOUNDS.has_point(c) or c == DOOR or taken.has(c):
			return false
	return true


# The same flood fill validates furniture placement and routes guests.
static func routes(stations: Array) -> Dictionary:
	var taken = occupied(stations)
	var queue = [DOOR]
	var parent = {DOOR: DOOR}
	var index = 0
	while index < queue.size():
		var c = queue[index]
		index += 1
		for d in DIRECTIONS:
			var n = c + d
			if BOUNDS.has_point(n) and not taken.has(n) and not parent.has(n):
				parent[n] = c
				queue.append(n)
	return parent


static func path(parent: Dictionary, seat: Vector2i) -> Array:
	for d in DIRECTIONS:
		var n = seat + d
		if parent.has(n):
			var points = [seat, n]
			while n != DOOR:
				n = parent[n]
				points.append(n)
			points.reverse()
			return points
	return []


static func accessible(stations: Array, players: Array) -> bool:
	var parent = routes(stations)
	for p in players:
		if not parent.has(p):
			return false
	for m in stations:
		if m.kind in ["wall", "window"]:
			continue
		for c in blocks(m):
			if path(parent, c).is_empty():
				return false
	return true
