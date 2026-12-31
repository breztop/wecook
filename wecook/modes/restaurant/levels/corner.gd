extends RefCounted

const Core := preload("res://kitchen/layout/layout_core.gd")
const PITCH = 1.2
const DOOR = Vector2i(0, 4)
const BOUNDS = Rect2i(-6, -4, 13, 9)
const DIRECTIONS = Core.DIRECTIONS
# Three-day tutorial: a single dish, accessible workspace, two tables.
const INITIAL = [
	["lettuce", -3, -4], ["board", -2, -4], ["counter", -1, -4],
	["rack", 0, -4], ["sink", 1, -4], ["trash", 3, -4],
	["counter", -2, -1], ["counter", 2, -1],
	["table", -3, 2, 3], ["table", 3, 2, 1], ["decor", -5, 3]
]


static func world(cell: Vector2) -> Vector3:
	return Core.world(cell, PITCH)


static func grid(pos: Vector3) -> Vector2i:
	return Core.grid(pos, PITCH)


static func chair(m: Dictionary) -> Vector2i:
	return m.cell + DIRECTIONS[m.rot]


static func blocks(m: Dictionary) -> Array:
	if m.kind in ["pass","sink"]:
		return [m.cell, m.cell + DIRECTIONS[(m.rot + 1) % 4]]
	return [m.cell, chair(m)] if m.kind == "table" and not m.get("detached", false) else [m.cell]


static func occupied(stations: Array, skip := -1) -> Dictionary:
	return Core.occupied(stations, blocks, skip)


static func fits(stations: Array, m: Dictionary, skip := -1) -> bool:
	return Core.fits(blocks(m), occupied(stations, skip), BOUNDS, [DOOR])


static func placement(stations: Array, m: Dictionary, skip: int, people: Array) -> int:
	return Core.placement(blocks(m), occupied(stations, skip), BOUNDS, [DOOR], people)


static func edit_plan(stations: Array, held: int, target: int, cell: Vector2i, rotate: bool, people: Array) -> Dictionary:
	return Core.edit_plan(stations, held, target, cell, rotate, false, "rot", func(c): return c,
		func(id, next): return placement(stations, next, id, people))


static func proposal(m: Dictionary, cell: Vector2i, rotate: bool) -> Dictionary:
	return Core.proposal(m, cell, rotate, "rot", func(c): return c)


# The same flood fill validates furniture placement and routes guests.
static func routes(stations: Array) -> Dictionary:
	return Core.routes(BOUNDS, occupied(stations), DOOR)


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
			if not Core.adjacent_reachable(c, parent): return false
	return true
