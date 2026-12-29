extends RefCounted

const PITCH = 1.2
const DOOR = Vector2i(0, 4)
const BOUNDS = Rect2i(-6, -4, 13, 9)
const DIRECTIONS = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
# Three-day tutorial: a single dish, accessible workspace, two tables.
const INITIAL = [
	["lettuce", -3, -4], ["board", -2, -4], ["counter", -1, -4],
	["rack", 0, -4], ["sink", 1, -4], ["trash", 3, -4],
	["counter", -2, -1], ["counter", 2, -1],
	["table", -3, 2, 3], ["table", 3, 2, 1], ["decor", -5, 3]
]


static func world(cell: Vector2) -> Vector3:
	return Vector3(cell.x, 0, cell.y) * PITCH


static func grid(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / PITCH), roundi(pos.z / PITCH))


static func chair(m: Dictionary) -> Vector2i:
	return m.cell + DIRECTIONS[m.rot]


static func blocks(m: Dictionary) -> Array:
	if m.kind in ["pass","sink"]:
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

# Walk to a free square next to a pickup counter, not inside its collision.
# Route selection is deterministic and uses the same flood-fill as seating.
static func pickup_route(parent: Dictionary, counter: Dictionary) -> Array:
	var best: Array = []
	for blocked in blocks(counter):
		for direction in DIRECTIONS:
			var cell: Vector2i = blocked + direction
			if cell == DOOR or not parent.has(cell):
				continue
			var route := [cell]
			while cell != DOOR:
				cell = parent[cell]
				route.append(cell)
			route.reverse()
			if best.is_empty() or route.size() < best.size():
				best = route
	return best


static func accessible(stations: Array, players: Array) -> bool:
	var parent = routes(stations)
	for p in players:
		if not parent.has(p):
			return false
	for m in stations:
		if m.kind in ["wall", "window"]:
			continue
		for c in blocks(m):
			var reachable := false
			for d in DIRECTIONS:
				if parent.has(c+d):
					reachable = true
					break
			if not reachable: return false
	return true
